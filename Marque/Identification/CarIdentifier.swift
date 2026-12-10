import CoreVideo
import Foundation

/// Which classifier names a car after the on-device detector locks a box.
enum ClassificationMode: String, CaseIterable, Sendable, Identifiable {
    case onDevice
    case online
    case hybrid

    var id: String { rawValue }

    var title: String {
        switch self {
        case .onDevice: "On device"
        case .online: "Online"
        case .hybrid: "Hybrid"
        }
    }
}

/// Why online naming has not produced a result yet.
enum ClassificationHold: Sendable, Equatable {
    /// Reachability has not reported a path yet.
    case resolvingNetwork
    /// Online-only was selected and the phone has no connection.
    case offline
    /// The cloud request failed. Another attempt waits out a short cooldown.
    case cloudFailed
    /// Online-only was selected and no API key is configured.
    case noCredentials
}

/// Incremental outcome for one camera frame.
enum CarIdentifyStep: Sendable, Equatable {
    /// Still searching; optional live detection box (Vision-normalized, bottom-left origin).
    case scanning(box: CGRect?)
    /// A car is framed, but the selected mode is waiting on the network path.
    case holding(box: CGRect?, reason: ClassificationHold)
    /// Stable detection classified into a result.
    case identified(IdentificationResult, box: CGRect)
}

protocol CarIdentifier: Sendable {
    func process(frame: CVPixelBuffer) async -> CarIdentifyStep
    func reset() async
    func setClassificationMode(_ mode: ClassificationMode) async
}
