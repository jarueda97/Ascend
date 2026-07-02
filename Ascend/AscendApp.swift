import SwiftUI

@main
struct AscendApp: App {
    init() { AudioManager.shared.configure() }

    var body: some Scene {
        WindowGroup {
            // Gated entry: onboarding → hard paywall → game.
            // DEBUG args: -onboarding, -paywall, -screen <name>, -reset, -rep-spike.
            RootView()
        }
    }
}
