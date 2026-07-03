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
    @State private var introSeen: Bool

    init() {
        let s = ProfileStore()
        #if DEBUG
        let args = CommandLine.arguments
        if args.contains("-reset") { s.reset() }
        if let i = args.firstIndex(of: "-day"), i + 1 < args.count, let d = Int(args[i + 1]) {
            var p = s.profile
            p.currentDay = d; p.onboardingDone = true; p.introSeen = true
            p.lastShownDay = args.contains("-walk") ? max(1, d - 1) : d   // -walk demos the map walk
            if let j = args.firstIndex(of: "-sector"), j + 1 < args.count, let sec = Int(args[j + 1]) { p.currentSector = sec }
            s.profile = p
        }
        #endif
        _store = StateObject(wrappedValue: s)
        _game = StateObject(wrappedValue: GameState(store: s))
        _onboardingDone = State(initialValue: s.profile.onboardingDone)
        _introSeen = State(initialValue: s.profile.introSeen)
    }

    var body: some View {
        routed
            .preferredColorScheme(.dark)
            .animation(.easeInOut(duration: 0.3), value: onboardingDone)
            .animation(.easeInOut(duration: 0.3), value: introSeen)
            .animation(.easeInOut(duration: 0.3), value: storeKit.isSubscribed)
    }

    @ViewBuilder
    private var routed: some View {
        #if DEBUG
        if CommandLine.arguments.contains("-avatars") {
            AvatarGallery()
        } else if CommandLine.arguments.contains("-rep-spike") {
            RepCounterView()
        } else if CommandLine.arguments.contains("-onboarding") {
            OnboardingView(store: store) { onboardingDone = true }
        } else if CommandLine.arguments.contains("-paywall") {
            PaywallView(store: storeKit, klass: game.klass)
        } else if CommandLine.arguments.contains("-profile") {
            ProfileView(game: game)
        } else if CommandLine.arguments.contains("-share") {
            ShareView(game: game, stars: 3, reps: 40)
        } else if CommandLine.arguments.contains("-intro") {
            IntroStoryView(onDone: {})
        } else if CommandLine.arguments.contains("-shelter") {
            ShelterView(game: game)
        } else if CommandLine.arguments.contains("-main") {
            MainView(game: game)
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
        } else if !introSeen {
            IntroStoryView {
                store.profile.introSeen = true
                introSeen = true
            }
        } else if !storeKit.isSubscribed {
            PaywallView(store: storeKit, klass: game.klass)
        } else {
            MainView(game: game)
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

#if DEBUG
/// DEBUG-only visual check of all class emblems + avatars. `-avatars`.
struct AvatarGallery: View {
    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            ScrollView {
                VStack(spacing: 18) {
                    Text("EMBLEMS + AVATARS").font(.system(size: 14, weight: .bold, design: .monospaced))
                        .tracking(2).foregroundStyle(AscendColor.textHi).padding(.top, 60)
                    ForEach(AscendClass.allCases) { c in
                        HStack(spacing: 20) {
                            ClassEmblem(klass: c, size: 44, glow: true)
                            ClassAvatar(klass: c, size: 96, glow: true)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(c.name).font(.system(size: 15, weight: .bold, design: .monospaced))
                                    .foregroundStyle(c.accent)
                                Text(c.role).font(.system(size: 9, design: .monospaced)).foregroundStyle(AscendColor.textLow)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
                        .padding(.horizontal, 16)
                    }
                }
            }
        }
    }
}
#endif
