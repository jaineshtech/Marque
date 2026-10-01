import CoreML
import CoreVideo
import Foundation
import Vision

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
        guard let cropped = VehicleImage.crop(pixelBuffer: pixelBuffer, visionBox: visionBox) else {
            return []
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNCoreMLRequest(model: visionModel) { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let labels = Self.topLabels(from: request.results ?? [], limit: 3)
                continuation.resume(returning: labels)
            }
            request.imageCropAndScaleOption = .centerCrop

            let handler = VNImageRequestHandler(cvPixelBuffer: cropped, orientation: .up, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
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
