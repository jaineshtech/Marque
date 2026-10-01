import CoreGraphics
import CoreVideo
import Foundation

/// Detect (YOLO) → stabilize box → classify online when connected, otherwise Cars196.
actor VisionCarIdentifier: CarIdentifier {
    private let detector: CarDetectionService
    private let classifier: CarClassificationService
    private let cloud: CloudCarClassifier?

    private var lastBox: CGRect?
    private var stableSince: Date?
    private var lockedResult: IdentificationResult?
    private var lockedBox: CGRect?
    private var missCount = 0

    private let stabilityDuration: TimeInterval = 0.5
    private let minIoU: CGFloat = 0.55
    private let maxMisses = 8

    static var isAvailable: Bool {
        MLModelLoader.visionPipelineAvailable
    }

    init() throws {
        detector = try CarDetectionService()
        classifier = try CarClassificationService()
        if let credentials = CloudCarCredentials.load() {
            cloud = CloudCarClassifier(credentials: credentials)
            _ = NetworkReachability.shared
        } else {
            cloud = nil
        }
    }

    func process(frame: CVPixelBuffer) async -> CarIdentifyStep {
        if let lockedResult, let lockedBox {
            return .identified(lockedResult, box: lockedBox)
        }

        do {
            guard let detection = try await detector.detect(in: frame) else {
                return handleMiss()
            }

            missCount = 0
            let box = detection.boundingBox

            if let lastBox, iou(lastBox, box) >= minIoU {
                if stableSince == nil {
                    stableSince = .now
                }
            } else {
                lastBox = box
                stableSince = .now
                return .scanning(box: box)
            }

            lastBox = box

            guard let stableSince,
                  Date.now.timeIntervalSince(stableSince) >= stabilityDuration
            else {
                return .scanning(box: box)
            }

            if let cloud {
                guard NetworkReachability.shared.hasResolved else {
                    return .scanning(box: box)
                }
                if NetworkReachability.shared.isOnline {
                    do {
                        let result = try await cloud.classify(pixelBuffer: frame, visionBox: box)
                        lockedResult = result
                        lockedBox = box
                        return .identified(result, box: box)
                    } catch {
                        // Request failed or timed out; the on-device catalogue is the fallback.
                    }
                }
            }

            let labels = try await classifier.classify(pixelBuffer: frame, visionBox: box)
            guard let top = labels.first else {
                return .scanning(box: box)
            }

            let runners = Array(labels.dropFirst())
            let result = LabelMapping.makeResult(top: top, runners: runners)
            lockedResult = result
            lockedBox = box
            return .identified(result, box: box)
        } catch {
            return handleMiss()
        }
    }

    func reset() async {
        lastBox = nil
        stableSince = nil
        lockedResult = nil
        lockedBox = nil
        missCount = 0
    }

    private func handleMiss() -> CarIdentifyStep {
        missCount += 1
        if missCount >= maxMisses {
            lastBox = nil
            stableSince = nil
            return .scanning(box: nil)
        }
        return .scanning(box: lastBox)
    }

    private func iou(_ a: CGRect, _ b: CGRect) -> CGFloat {
        let inter = a.intersection(b)
        if inter.isNull { return 0 }
        let interArea = inter.width * inter.height
        let union = a.width * a.height + b.width * b.height - interArea
        guard union > 0 else { return 0 }
        return interArea / union
    }
}
