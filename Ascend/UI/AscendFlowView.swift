import SwiftUI

/// Root prototype flow for El Rebrote:
/// creator → mapa → carta(intro) → briefing → workout → completado → mapa.
/// Launch args jump straight to a screen for screenshots:
///   -screen creator|map|story|boss|briefing|hud|complete
struct AscendFlowView: View {
    enum Screen { case creator, map, storyIntro, storyBoss, briefing, workout, complete }

    @StateObject private var game = GameState()
    @State private var screen: Screen
    @State private var lastReps = 0

    init() {
        _screen = State(initialValue: Self.initialScreen())
    }

    var body: some View {
        content
            .transition(.opacity)
            .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var content: some View {
        switch screen {
        case .creator:
            CharacterCreatorView(klass: $game.klass) { go(.map) }

        case .map:
            SectorMapView(game: game) { go(.storyIntro) }

        case .storyIntro:
            StoryCardView(variant: .intro,
                          sectorLabel: "SECTOR \(game.sectorIndex) · \(game.sectorName)",
                          body_: "el muro sur volvió a agrietarse anoche. cada sentadilla afianza una piedra. los supervivientes cuentan contigo.") { go(.briefing) }

        case .storyBoss:
            StoryCardView(variant: .incursion,
                          sectorLabel: "▓ INCURSIÓN ▓ · SAQUEADORES DEL YERMO",
                          body_: "saqueadores al portón sur. aguanta la incursión: 060 reps sin rendirte o el sector cae esta noche.",
                          bossMeta: "JEFE · NIVEL 08") { go(.briefing) }

        case .briefing:
            LevelBriefingView(game: game, onStart: { go(.workout) }, onBack: { go(.map) })

        case .workout:
            WorkoutHUDView(game: game) { reps in lastReps = reps; go(.complete) }

        case .complete:
            LevelCompleteView(game: game, stars: 3, reps: max(lastReps, game.todayTarget), target: game.todayTarget,
                              onNext: { advanceDay() }, onShare: {}, onMap: { go(.map) })
        }
    }

    private func go(_ s: Screen) { withAnimation(.easeInOut(duration: 0.25)) { screen = s } }

    private func advanceDay() {
        game.currentDay = min(game.currentDay + 1, game.totalDays)
        game.streak += 1
        game.survivors += 3
        go(.map)
    }

    private static func initialScreen() -> Screen {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-screen"), i + 1 < args.count else { return .creator }
        switch args[i + 1] {
        case "map": return .map
        case "story": return .storyIntro
        case "boss": return .storyBoss
        case "briefing": return .briefing
        case "hud": return .workout
        case "complete": return .complete
        default: return .creator
        }
    }
}
