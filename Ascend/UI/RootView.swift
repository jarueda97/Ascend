import SwiftUI
import RevenueCat

/// Top-level router. Hard gate:
///   onboarding not done  → OnboardingView
///   done but not subscribed → PaywallView (no dismiss)
///   subscribed → the game
///
/// DEBUG launch args: -onboarding, -paywall, -screen <name>, -reset, -rep-spike.
struct RootView: View {
    @StateObject private var store = ProfileStore()
    @StateObject private var rc = RCEntitlements()
    @StateObject private var game: GameState

    @State private var onboardingDone: Bool
    @State private var introSeen: Bool
    @State private var paywallDismissed = false   // user closed the paywall → locked lobby
    #if DEBUG
    @AppStorage("ascend.devUnlock") private var devUnlock = false
    #endif

    private var unlocked: Bool {
        #if DEBUG
        return rc.isSubscribed || devUnlock
        #else
        return rc.isSubscribed
        #endif
    }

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
        if args.contains("-profile") {   // seed demo stats so badges show a real mix
            var p = s.profile
            p.onboardingDone = true; p.introSeen = true
            p.streak = 5; p.bestStreak = 5; p.lastPlayedDate = GameState.dayString()
            p.totalReps = 340; p.raidsWon = 1; p.xp = 420
            p.currentDay = 6; p.clearedNodeIds = ["s1-1", "s1-2", "s1-3", "s1-4", "s1-5"]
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
            .animation(.easeInOut(duration: 0.3), value: unlocked)
            .task {
                StreakNotifier.refresh(
                    streak: game.currentStreak,
                    completedToday: store.profile.playedDates.contains(GameState.dayString()))
            }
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
            if unlocked { MainView(game: game) } else { gatedPaywall }
        } else if CommandLine.arguments.contains("-legacypaywall") {
            // For generating App Store subscription review screenshots (real plans + prices).
            LegacyPaywallView(store: StoreManager(), klass: game.klass)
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
                Analytics.track("intro_seen")
                introSeen = true
            }
        } else if unlocked {
            MainView(game: game)
        } else if !rc.ready {
            splashView                      // wait for the entitlement check → no paywall flash for subscribers
        } else {
            gatedPaywall
        }
    }

    private var splashView: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 16) {
                Text("ASCEND").font(.system(size: 26, weight: .bold, design: .monospaced)).tracking(5)
                    .foregroundStyle(AscendColor.green)
                ProgressView().tint(AscendColor.green)
            }
        }
    }

    @ViewBuilder private var gatedPaywall: some View {
        if paywallDismissed {
            lockedLobby
        } else {
            paywall
        }
    }

    @ViewBuilder private var paywall: some View {
        let view = AscendPaywall(
            klass: game.klass,
            onPurchased: { info in rc.apply(info); Task { await rc.refresh() } },
            onDismiss: { withAnimation { paywallDismissed = true } })
        #if DEBUG
        view
            .overlay(alignment: .top) { paywallDebugOverlay }
            .overlay(alignment: .bottom) { devUnlockButton }
        #else
        view
        #endif
    }

    /// Shown after the user closes the paywall. The app stays fully gated, but the
    /// payment screen is genuinely dismissable (Guideline 2.1(a)) and reopenable.
    private var lockedLobby: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: "lock.fill")
                    .font(.system(size: 40)).foregroundStyle(AscendColor.green).ascendGlow()
                Text("SECTOR 1 · EL MURO")
                    .font(.system(size: 20, weight: .bold, design: .monospaced)).tracking(1)
                    .foregroundStyle(AscendColor.textHi)
                Text("desbloquea la campaña para empezar a reconstruir la ciudad.")
                    .font(.system(size: 12, design: .monospaced)).lineSpacing(4)
                    .foregroundStyle(AscendColor.textMid).multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                ArcadePrimaryButton(title: "SUSCRÍBETE PARA JUGAR") {
                    withAnimation { paywallDismissed = false }
                }
                .padding(.horizontal, 30).padding(.top, 6)
                Spacer()
            }
        }
    }

    #if DEBUG
    @ViewBuilder private var paywallDebugOverlay: some View {
        Text("sub: \(rc.isSubscribed ? "YES" : "no")   ready: \(rc.ready ? "1" : "0")\n\(rc.debugSummary)")
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .foregroundStyle(.green)
            .multilineTextAlignment(.center)
            .padding(6)
            .background(Color.black.opacity(0.85))
            .padding(.top, 56)
    }

    @ViewBuilder private var devUnlockButton: some View {
        Button { devUnlock = true } label: {
            Text("DEV UNLOCK →")
                .font(.system(size: 13, weight: .bold, design: .monospaced)).tracking(1)
                .foregroundStyle(.yellow)
                .padding(.horizontal, 18).padding(.vertical, 11)
                .background(Color.black.opacity(0.85))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .padding(.bottom, 46)
    }

    private var debugScreen: AscendFlowView.Screen? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-screen"), i + 1 < args.count else { return nil }
        switch args[i + 1] {
        case "map": return .map
        case "story", "boss": return .story
        case "briefing": return .briefing
        case "hud": return .workout
        case "complete": return .complete
        case "endless": return .endlessIntro
        case "endless-hud": return .endlessRun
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
