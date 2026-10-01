import Foundation
import SwiftUI

/// Persists first-run completion. Camera permission itself is handled by the system.
enum AppLaunchKeys {
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
}

@Observable
final class AppLaunchState {
    var hasCompletedOnboarding: Bool {
        didSet {
            UserDefaults.standard.set(hasCompletedOnboarding, forKey: AppLaunchKeys.hasCompletedOnboarding)
        }
    }

    init() {
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: AppLaunchKeys.hasCompletedOnboarding)
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
    }
}
