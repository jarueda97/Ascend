import SwiftUI

/// Main game loop (post-onboarding, post-paywall):
/// mapa → carta de historia → briefing → workout → completado → mapa.
/// Content is driven by the loaded campaign + persisted progress via GameState.
struct AscendFlowView: View {
    enum Screen { case map, story, briefing, workout, complete, endlessIntro, endlessRun, endlessDone }

    @ObservedObject var game: GameState
    var onTab: (Int) -> Void = { _ in }
    @State private var screen: Screen
    @State private var lastReps = 0
    @State private var lastTarget = 0
    @State private var endlessScore = 0
    @State private var endlessWaves = 0
    @State private var endlessRecord = false

    init(game: GameState, initial: Screen = .map, onTab: @escaping (Int) -> Void = { _ in }) {
        self.game = game
        self.onTab = onTab
        _screen = State(initialValue: initial)
    }

    var body: some View {
        content.transition(.opacity).preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var content: some View {
        switch screen {
        case .map:
            SectorMapView(game: game, onPlayToday: { go(.story) },
                          onEndless: { go(.endlessIntro) }, onTab: onTab)

        case .story:
            StoryCardView(
                variant: game.todayIsBoss ? .incursion : .intro,
                sectorLabel: game.todayIsBoss
                    ? String(localized: "▓ INCURSIÓN ▓ · \(game.todayStory.bossName ?? String(localized: "JEFE"))")
                    : "SECTOR \(game.sectorIndex) · \(game.sectorName)",
                body_: game.todayStory.introText,
                bossMeta: game.todayIsBoss ? String(localized: "JEFE · DÍA \(game.currentDay)") : nil,
                artName: game.todayIsBoss ? game.bossArtName : game.sceneArtName
            ) { go(.briefing) }

        case .briefing:
            LevelBriefingView(game: game, onStart: { go(.workout) }, onBack: { go(.map) })

        case .workout:
            WorkoutHUDView(game: game) { reps in
                lastReps = reps
                lastTarget = game.todayTotalReps   // full day total across all sets
                game.completeToday(reps: reps)     // advances day + persists
                go(.complete)
            }

        case .endlessIntro:
            EndlessIntroView(game: game,
                             onStart: {
                                 game.startEndlessRun()   // burn today's attempt at launch
                                 go(.endlessRun)
                             },
                             onBack: { go(.map) })

        case .endlessRun:
            EndlessHUDView(game: game) { score, waves in
                endlessScore = score
                endlessWaves = waves
                endlessRecord = score > game.endlessBest
                game.completeEndlessRun(score: score)      // persists + submits to Game Center
                go(.endlessDone)
            }

        case .endlessDone:
            EndlessCompleteView(game: game, score: endlessScore, waves: endlessWaves,
                                isRecord: endlessRecord, onMap: { go(.map) })

        case .complete:
            LevelCompleteView(game: game, stars: 3,
                              reps: lastReps > 0 ? lastReps : lastTarget,
                              target: max(lastTarget, 1),
                              onNext: { game.advanceSectorIfComplete(); go(.map) },
                              onShare: {},
                              onMap: { game.advanceSectorIfComplete(); go(.map) })
        }
    }

    private func go(_ s: Screen) { withAnimation(.easeInOut(duration: 0.25)) { screen = s } }
}
