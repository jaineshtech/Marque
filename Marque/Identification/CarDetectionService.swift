import CoreML
import CoreVideo
import Foundation
import Vision

struct CarDetection: Sendable, Equatable {
    /// Vision-normalized rect, origin bottom-left.
    var boundingBox: CGRect
    var confidence: Float
    var label: String
}

enum MLModelLoader {
    static func configuration() -> MLModelConfiguration {
        let config = MLModelConfiguration()
        config.computeUnits = .cpuAndNeuralEngine
        return config
    }

    static func url(forResource name: String, ext: String) -> URL? {
        if let url = Bundle.main.url(forResource: name, withExtension: ext) {
            return url
        }
        // Compiled models land as .mlmodelc
        if ext == "mlmodel" || ext == "mlpackage" {
            return Bundle.main.url(forResource: name, withExtension: "mlmodelc")
        }
        return nil
    }

    static func loadModel(named name: String) throws -> MLModel {
        let candidates: [(String, String)] = [
            (name, "mlmodelc"),
            (name, "mlpackage"),
            (name, "mlmodel"),
        ]
        for (resource, ext) in candidates {
            if let url = Bundle.main.url(forResource: resource, withExtension: ext) {
                return try MLModel(contentsOf: url, configuration: configuration())
            }
        }
        throw NSError(
            domain: "MarqueML",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Missing model \(name) in bundle"]
        )
    }

    static var hasYOLO: Bool {
        url(forResource: "YOLOv3TinyInt8LUT", ext: "mlmodel") != nil
            || Bundle.main.url(forResource: "YOLOv3TinyInt8LUT", withExtension: "mlmodelc") != nil
    }

    static var hasCars196: Bool {
        Bundle.main.url(forResource: "Cars196", withExtension: "mlmodelc") != nil
            || Bundle.main.url(forResource: "Cars196", withExtension: "mlpackage") != nil
            || Bundle.main.url(forResource: "Cars196", withExtension: "mlmodel") != nil
    }

    static var visionPipelineAvailable: Bool {
        hasYOLO && hasCars196
    }
}

/// Runs Apple YOLOv3Tiny and returns the best car/truck/bus box.
final class CarDetectionService: @unchecked Sendable {
    private let visionModel: VNCoreMLModel
    private let vehicleLabels: Set<String> = ["car", "truck", "bus"]
    private let minConfidence: Float = 0.35

    init() throws {
        let model = try MLModelLoader.loadModel(named: "YOLOv3TinyInt8LUT")
        visionModel = try VNCoreMLModel(for: model)
    }

    func detect(in pixelBuffer: CVPixelBuffer) async throws -> CarDetection? {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNCoreMLRequest(model: visionModel) { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let detection = Self.bestVehicle(
                    in: request.results ?? [],
                    labels: self.vehicleLabels,
                    minConfidence: self.minConfidence
                )
                continuation.resume(returning: detection)
            }
            request.imageCropAndScaleOption = .scaleFill

            let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    private static func bestVehicle(
        in results: [Any],
        labels: Set<String>,
        minConfidence: Float
    ) -> CarDetection? {
        let observations = results.compactMap { $0 as? VNRecognizedObjectObservation }

        var best: CarDetection?
        for observation in observations {
            guard let top = observation.labels.first else { continue }
            let name = top.identifier.lowercased()
            guard labels.contains(name) else { continue }
            let score = min(observation.confidence, top.confidence)
            guard score >= minConfidence else { continue }

            let candidate = CarDetection(
                boundingBox: observation.boundingBox,
                confidence: score,
                label: top.identifier
            )
            if best == nil || candidate.confidence > best!.confidence {
                best = candidate
            }
        }
        return best
    }
}
