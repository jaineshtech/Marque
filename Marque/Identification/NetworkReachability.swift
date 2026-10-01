import Foundation
import Network

/// Tracks whether the device has a usable network path.
nonisolated final class NetworkReachability: @unchecked Sendable {
    static let shared = NetworkReachability()

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "marque.reachability")
    private var online = false
    private var hasStatus = false

    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            self?.online = path.status == .satisfied
            self?.hasStatus = true
        }
        monitor.start(queue: queue)
    }

    var isOnline: Bool {
        queue.sync { online }
    }

    /// False until the first path update arrives, so a scan doesn't lock an offline guess early.
    var hasResolved: Bool {
        queue.sync { hasStatus }
    }
}
