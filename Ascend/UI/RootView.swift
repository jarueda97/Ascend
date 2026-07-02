import SwiftUI

/// Top-level router. Hard gate:
///   onboarding not done  → OnboardingView
///   done but not subscribed → PaywallView (no dismiss)
///   subscribed → the game
///
/// DEBUG launch args: -onboarding, -paywall, -screen <name>, -reset, -rep-spike.
struct RootView: View {
    @StateObject private var store = ProfileStore()
    @StateObject private var storeKit = StoreManager()
    @StateObject private var game: GameState

    @State private var onboardingDone: Bool

    init() {
        let s = ProfileStore()
        #if DEBUG
        if CommandLine.arguments.contains("-reset") { s.reset() }
        #endif
        _store = StateObject(wrappedValue: s)
        _game = StateObject(wrappedValue: GameState(store: s))
        _onboardingDone = State(initialValue: s.profile.onboardingDone)
    }

    var body: some View {
        routed
            .preferredColorScheme(.dark)
            .animation(.easeInOut(duration: 0.3), value: onboardingDone)
            .animation(.easeInOut(duration: 0.3), value: storeKit.isSubscribed)
    }

    @ViewBuilder
    private var routed: some View {
        #if DEBUG
        if CommandLine.arguments.contains("-rep-spike") {
            RepCounterView()
        } else if CommandLine.arguments.contains("-onboarding") {
            OnboardingView(store: store) { onboardingDone = true }
        } else if CommandLine.arguments.contains("-paywall") {
            PaywallView(store: storeKit, klass: game.klass)
        } else if let s = debugScreen {
            AscendFlowView(game: game, initial: s)
        } else {
            gated
        }
        #else
        gated
        #endif
    }

    @ViewBuilder
    private var gated: some View {
        if !onboardingDone {
            OnboardingView(store: store) {
                game.syncClass(store.profile.klass)
                onboardingDone = true
            }
        } else if !storeKit.isSubscribed {
            PaywallView(store: storeKit, klass: game.klass)
        } else {
            AscendFlowView(game: game)
        }
    }

    #if DEBUG
    private var debugScreen: AscendFlowView.Screen? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-screen"), i + 1 < args.count else { return nil }
        switch args[i + 1] {
        case "map": return .map
        case "story", "boss": return .story
        case "briefing": return .briefing
        case "hud": return .workout
        case "complete": return .complete
        default: return nil
        }
    }
    #endif
}
