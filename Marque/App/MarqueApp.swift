import SwiftUI

@main
struct MarqueApp: App {
    @State private var launchState = AppLaunchState()

    var body: some Scene {
        WindowGroup {
            RootView(launchState: launchState)
                .preferredColorScheme(.light)
        }
    }
}
