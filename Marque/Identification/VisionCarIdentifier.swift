import CoreGraphics
import CoreVideo
import Foundation
import os

/// Detect (YOLO) → stabilize box → name the car with the selected classification mode.
actor VisionCarIdentifier: CarIdentifier {
    private let detector: CarDetectionService
    private let classifier: CarClassificationService
    private let cloud: CloudCarClassifier?

    private struct VoteEntry {
        var count: Int
        var top: ClassifiedLabel
        var runners: [ClassifiedLabel]
    }

    private var mode: ClassificationMode
    private var lastBox: CGRect?
    private var stableSince: Date?
    private var lockedResult: IdentificationResult?
    private var lockedBox: CGRect?
    private var missCount = 0
    private var nextCloudAttempt: Date?
    private var cloudHold: ClassificationHold?
    private var onDeviceVotes: [String: VoteEntry] = [:]
    private var onDeviceSamples = 0
    private var lastOnDeviceLabels: [ClassifiedLabel] = []

    private let stabilityDuration: TimeInterval = 0.5
    private let minIoU: CGFloat = 0.55
    private let maxMisses = 8
    private let cloudRetryDelay: TimeInterval = 4
    private let minWinningVotes = 3
    private let maxOnDeviceSamples = 6

    static var isAvailable: Bool {
        MLModelLoader.visionPipelineAvailable
    }

    init(mode: ClassificationMode = .hybrid) throws {
        self.mode = mode
        let signposter = CarClassificationService.signposter
        let loadState = signposter.beginInterval("ModelLoad")
        defer { signposter.endInterval("ModelLoad", loadState) }
        detector = try CarDetectionService()
        classifier = try CarClassificationService()
        if let credentials = CloudCarCredentials.load() {
            cloud = CloudCarClassifier(credentials: credentials)
            _ = NetworkReachability.shared
        } else {
            cloud = nil
        }
    }

    func setClassificationMode(_ mode: ClassificationMode) async {
        self.mode = mode
        clearLock()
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
                resetOnDeviceVotes()
                return .scanning(box: box)
            }

            lastBox = box

            guard let stableSince,
                  Date.now.timeIntervalSince(stableSince) >= stabilityDuration
            else {
                return .scanning(box: box)
            }

            return await classifyStable(frame: frame, box: box)
        } catch {
            return handleMiss()
        }
    }

    func reset() async {
        clearLock()
    }

    private func classifyStable(frame: CVPixelBuffer, box: CGRect) async -> CarIdentifyStep {
        switch mode {
        case .onDevice:
            return await classifyOnDevice(frame: frame, box: box)
        case .online:
            return await classifyOnline(frame: frame, box: box, allowFallback: false)
        case .hybrid:
            return await classifyOnline(frame: frame, box: box, allowFallback: true)
        }
    }

    private func classifyOnline(
        frame: CVPixelBuffer,
        box: CGRect,
        allowFallback: Bool
    ) async -> CarIdentifyStep {
        guard let cloud else {
            if allowFallback {
                return await classifyOnDevice(frame: frame, box: box)
            }
            return .holding(box: box, reason: .noCredentials)
        }

        guard NetworkReachability.shared.hasResolved else {
            return .holding(box: box, reason: .resolvingNetwork)
        }

        guard NetworkReachability.shared.isOnline else {
            if allowFallback {
                return await classifyOnDevice(frame: frame, box: box)
            }
            return .holding(box: box, reason: .offline)
        }

        if let nextCloudAttempt, Date.now < nextCloudAttempt {
            return .holding(box: box, reason: cloudHold ?? .cloudFailed)
        }

        do {
            let result = try await cloud.classify(pixelBuffer: frame, visionBox: box)
            nextCloudAttempt = nil
            cloudHold = nil
            return lock(result, box: box)
        } catch {
            if allowFallback {
                nextCloudAttempt = nil
                cloudHold = nil
                return await classifyOnDevice(frame: frame, box: box)
            }
            nextCloudAttempt = Date.now.addingTimeInterval(cloudRetryDelay)
            cloudHold = .cloudFailed
            return .holding(box: box, reason: .cloudFailed)
        }
    }

    private func classifyOnDevice(frame: CVPixelBuffer, box: CGRect) async -> CarIdentifyStep {
        do {
            let labels = try await classifier.classify(pixelBuffer: frame, visionBox: box)
            guard let top = labels.first else {
                return .scanning(box: box)
            }

            onDeviceSamples += 1
            lastOnDeviceLabels = labels

            if LabelMapping.isAcceptableNamedMatch(labels: labels) {
                let runners = Array(labels.dropFirst())
                if var existing = onDeviceVotes[top.identifier] {
                    existing.count += 1
                    if top.confidence > existing.top.confidence {
                        existing.top = top
                        existing.runners = runners
                    }
                    onDeviceVotes[top.identifier] = existing
                } else {
                    onDeviceVotes[top.identifier] = VoteEntry(count: 1, top: top, runners: runners)
                }

                if let winner = onDeviceVotes[top.identifier], winner.count >= minWinningVotes {
                    resetOnDeviceVotes()
                    return lock(LabelMapping.makeResult(top: winner.top, runners: winner.runners), box: box)
                }
            }

            if onDeviceSamples >= maxOnDeviceSamples {
                let closest = lastOnDeviceLabels
                resetOnDeviceVotes()
                return lock(LabelMapping.makeUnknownResult(closest: closest), box: box)
            }

            return .scanning(box: box)
        } catch {
            return .scanning(box: box)
        }
    }

    private func lock(_ result: IdentificationResult, box: CGRect) -> CarIdentifyStep {
        lockedResult = result
        lockedBox = box
        return .identified(result, box: box)
    }

    private func clearLock() {
        lastBox = nil
        stableSince = nil
        lockedResult = nil
        lockedBox = nil
        missCount = 0
        nextCloudAttempt = nil
        cloudHold = nil
        resetOnDeviceVotes()
    }

    private func resetOnDeviceVotes() {
        onDeviceVotes.removeAll()
        onDeviceSamples = 0
        lastOnDeviceLabels.removeAll()
    }

    private func handleMiss() -> CarIdentifyStep {
        missCount += 1
        if missCount >= maxMisses {
            lastBox = nil
            stableSince = nil
            resetOnDeviceVotes()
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
