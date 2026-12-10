import CoreML
import CoreVideo
import Foundation
import Vision
import os

struct ClassifiedLabel: Sendable, Equatable {
    var identifier: String
    var confidence: Float
}

/// Classifies a cropped vehicle ROI with the Cars196 Core ML model.
final class CarClassificationService: @unchecked Sendable {
    private let visionModel: VNCoreMLModel

    init() throws {
        let model = try MLModelLoader.loadModel(named: "Cars196")
        visionModel = try VNCoreMLModel(for: model)
    }

   func classify(
    pixelBuffer: CVPixelBuffer,
    visionBox: CGRect
) async throws -> [ClassifiedLabel] {
    let signposter = Self.signposter
    let id = signposter.makeSignpostID()
    let total = signposter.beginInterval("OnDeviceClassify", id: id)

    let cropState = signposter.beginInterval("Crop", id: id)
    guard let cropped = VehicleImage.crop(pixelBuffer: pixelBuffer, visionBox: visionBox) else {
        signposter.endInterval("Crop", cropState, "empty")
        signposter.endInterval("OnDeviceClassify", total, "empty crop")
        return []
    }
    let width = CVPixelBufferGetWidth(cropped)
    let height = CVPixelBufferGetHeight(cropped)
    signposter.endInterval("Crop", cropState, "\(width)x\(height)")

    let labels: [ClassifiedLabel]
    do {
        labels = try await withCheckedThrowingContinuation { continuation in
            let request = VNCoreMLRequest(model: visionModel) { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let labels = Self.topLabels(from: request.results ?? [], limit: 3)
                continuation.resume(returning: labels)
            }
            request.imageCropAndScaleOption = .scaleFill

            let inference = signposter.beginInterval("Inference", id: id, "\(width)x\(height)")
            let handler = VNImageRequestHandler(cvPixelBuffer: cropped, orientation: .up, options: [:])
            do {
                try handler.perform([request])
                signposter.endInterval("Inference", inference)
            } catch {
                signposter.endInterval("Inference", inference, "failed")
                continuation.resume(throwing: error)
            }
        }
    } catch {
        signposter.endInterval("OnDeviceClassify", total, "failed")
        throw error
    }

    if let top = labels.first {
        signposter.emitEvent("TopLabel", id: id, "\(top.identifier) \(top.confidence)")
        signposter.endInterval("OnDeviceClassify", total, "\(top.identifier)")
    } else {
        signposter.endInterval("OnDeviceClassify", total, "no labels")
    }
    return labels
}

    private static func topLabels(from results: [Any], limit: Int) -> [ClassifiedLabel] {
        let classifications = results.compactMap { $0 as? VNClassificationObservation }
        if !classifications.isEmpty {
            return classifications.prefix(limit).map {
                ClassifiedLabel(identifier: $0.identifier, confidence: $0.confidence)
            }
        }
        return []
    }
}

extension CarClassificationService {
    static let signposter = OSSignposter(
        subsystem: "com.jainesh.marque",
        category: .pointsOfInterest
    )
}
