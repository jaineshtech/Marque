import CoreVideo
import Foundation

/// Incremental outcome for one camera frame.
enum CarIdentifyStep: Sendable, Equatable {
    /// Still searching; optional live detection box (Vision-normalized, bottom-left origin).
    case scanning(box: CGRect?)
    /// Stable detection classified into a result.
    case identified(IdentificationResult, box: CGRect)
}

protocol CarIdentifier: Sendable {
    func process(frame: CVPixelBuffer) async -> CarIdentifyStep
    func reset() async
}
