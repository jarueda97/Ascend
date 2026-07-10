import SwiftUI
import RevenueCat

@main
struct AscendApp: App {
    init() {
        AudioManager.shared.configure()
        Purchases.logLevel = .info
        Purchases.configure(withAPIKey: RCConfig.apiKey)
    }

    var body: some Scene {
        WindowGroup {
            // Gated entry: onboarding → hard paywall → game.
            // DEBUG args: -onboarding, -paywall, -screen <name>, -reset, -rep-spike.
            RootView()
        }
    }
}
