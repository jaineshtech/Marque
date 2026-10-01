import SwiftUI

struct RootView: View {
    @Bindable var launchState: AppLaunchState

    var body: some View {
        Group {
            if launchState.hasCompletedOnboarding {
                CameraView()
            } else {
                OnboardingView {
                    launchState.completeOnboarding()
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: launchState.hasCompletedOnboarding)
    }
}

#Preview("First launch") {
    RootView(launchState: {
        let state = AppLaunchState()
        state.hasCompletedOnboarding = false
        return state
    }())
}

#Preview("Returning") {
    RootView(launchState: {
        let state = AppLaunchState()
        state.hasCompletedOnboarding = true
        return state
    }())
}
