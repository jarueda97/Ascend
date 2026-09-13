import SwiftUI
import RevenueCat

@main
struct AscendApp: App {
    init() {
        AudioManager.shared.configure()
        Purchases.logLevel = .info
        Purchases.configure(withAPIKey: RCConfig.apiKey)
        // After RevenueCat, so the app user id joins client events to rc_* events.
        // See Analytics.swift for exactly what leaves the device.
        Analytics.configure()
    }

    var body: some Scene {
        WindowGroup {
            // Gated entry: onboarding → hard paywall → game.
            // DEBUG args: -onboarding, -paywall, -screen <name>, -reset, -rep-spike.
            RootView()
        }
    }
}
