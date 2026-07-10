import SwiftUI
import UIKit

/// LA HORDA · live endless HUD. Runs escalating waves via EndlessSession:
/// oleada → descanso → siguiente oleada → … until the player retreats.
/// Score = every verified rep in the run.
struct EndlessHUDView: View {
    @ObservedObject var game: GameState
    var demo: Bool = false
    var onFinish: (_ score: Int, _ waves: Int) -> Void = { _, _ in }

    @StateObject private var counter = ExerciseCounter()
    @StateObject private var presenter = PosePresenter()
    @StateObject private var camera: CameraCoordinator
    @StateObject private var session = EndlessSession()

    private let restTick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(game: GameState, demo: Bool = false,
         onFinish: @escaping (_ score: Int, _ waves: Int) -> Void = { _, _ in }) {
        self.game = game
        self.demo = demo
        self.onFinish = onFinish
        let counter = ExerciseCounter()
        let presenter = PosePresenter()
        _counter = StateObject(wrappedValue: counter)
        _presenter = StateObject(wrappedValue: presenter)
        _camera = StateObject(wrappedValue: CameraCoordinator(counter: counter, presenter: presenter))
    }

    private var effectiveDemo: Bool {
        #if DEBUG
        return demo || CommandLine.arguments.contains("-demo-hud")
        #else
        return demo
        #endif
    }

    var body: some View {
        ZStack {
            AscendColor.ink.ignoresSafeArea()

            if effectiveDemo {
                RuinedCityBackdrop(caption: "[ cámara en vivo · silueta del jugador ]")
            } else if camera.hasPermission && !camera.configurationFailed {
                CameraView(session: camera.session).ignoresSafeArea()
                PoseOverlay(snapshot: presenter.snapshot, color: skeletonColor).ignoresSafeArea()
            } else {
                RuinedCityBackdrop(caption: "[ activa la cámara para empezar ]")
            }

            hud
            Scanlines()
        }
        .task {
            AudioManager.shared.playMusic("boss")
            if effectiveDemo { counter.debugSeed(reps: 7, feedback: .bottom, angle: 96); return }
            counter.configure(for: session.current.exercise)   // first wave
            await camera.requestAccessAndConfigure(); camera.start()
        }
        .onChange(of: session.wave) { _, _ in
            counter.configure(for: session.current.exercise)   // next wave rotates the exercise
        }
        .onReceive(restTick) { _ in if session.phase == .rest { session.tickRest() } }
        .onChange(of: counter.reps) { old, new in
            guard session.phase == .exercise, new > old else { return }
            AudioManager.shared.sfx("boss_hit", orElse: "impact", volume: 0.9, pitchVary: 0.94...1.06)
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1.0)
            if session.onReps(new) {            // this wave is done
                counter.reset()
                AudioManager.shared.sfx("clear")
            }
        }
        .onDisappear {
            if !effectiveDemo { camera.stop() }
            AudioManager.shared.stopMusic()
        }
    }

    private func retreat() {
        session.retreat(currentReps: counter.reps)
        camera.stop()
        onFinish(session.banked, session.wave)
    }

    private var hud: some View {
        VStack(spacing: 0) {
            FakeStatusBar()
            topBar
            HStack { Spacer(); CrestChip(klass: game.klass) }
                .padding(.horizontal, 16).padding(.top, 12)

            Spacer()

            VStack(spacing: 0) {
                WorkoutAvatar(klass: game.klass, feedback: counter.feedback,
                              lastRepAt: counter.lastRepAt, size: 96)
                    .padding(.bottom, 14)
                if session.phase == .rest { restCard } else { exerciseCenter }
            }
            .padding(.horizontal, 16)

            Spacer()

            if session.phase == .exercise {
                CoachBanner(text: LocalizedStringKey(cueText), bg: cueColor)
                    .padding(.horizontal, 16).padding(.bottom, 12)
            }
            retreatButton
        }
    }

    private var topBar: some View {
        HStack {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2).fill(AscendColor.red).frame(width: 8, height: 8)
                    .modifier(BlinkREC())
                Text("LA HORDA · OLEADA \(String(format: "%02d", session.wave))")
                    .font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2)
                    .foregroundStyle(AscendColor.textHi)
            }
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panelDeep))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.border, lineWidth: 2))
            .compositingGroup().ascendHardShadow(offset: 3)

            Spacer()

            // live run score
            Text("PTS \(String(format: "%03d", session.score(currentReps: session.phase == .exercise ? counter.reps : 0)))")
                .font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(1)
                .foregroundStyle(AscendColor.amber)
                .padding(.horizontal, 10).padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panelDeep))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.border, lineWidth: 2))
                .compositingGroup().ascendHardShadow(offset: 3)
        }
        .padding(.horizontal, 16).padding(.top, 10)
    }

    private var exerciseCenter: some View {
        VStack(spacing: 0) {
            Text(LocalizedStringKey(session.currentVerb))
                .font(.system(size: 17, weight: .bold, design: .monospaced)).tracking(5)
                .foregroundStyle(AscendColor.red)
                .shadow(color: AscendColor.red.opacity(0.8), radius: 14)
                .multilineTextAlignment(.center)
            WallProgressView(reps: min(counter.reps, session.currentTarget),
                             target: session.currentTarget, accent: AscendColor.red)
                .frame(maxWidth: 230).padding(.top, 16)
            (Text(String(format: "%03d", counter.reps)).foregroundColor(AscendColor.textHi)
                + Text(" / \(String(format: "%03d", session.currentTarget))").foregroundColor(AscendColor.textFaint))
                .font(.system(size: 26, weight: .bold, design: .monospaced))
                .padding(.top, 14)
            Text(LocalizedStringKey(hintText))
                .font(.system(size: 10, design: .monospaced)).tracking(2)
                .foregroundStyle(AscendColor.textLow).padding(.top, 6)
        }
    }

    private var restCard: some View {
        VStack(spacing: 10) {
            Text("OLEADA REPELIDA").font(.system(size: 14, design: .monospaced)).tracking(3)
                .foregroundStyle(AscendColor.textMid)
            Text("\(session.restRemaining)")
                .font(.system(size: 56, weight: .black, design: .monospaced))
                .foregroundStyle(AscendColor.amber)
                .shadow(color: AscendColor.amber.opacity(0.7), radius: 12)
                .contentTransition(.numericText())
            Text("SIGUIENTE · OLEADA \(String(format: "%02d", session.wave + 1)) · \(nextTarget) \(session.next.exercise == "plank" ? String(localized: "SEG") : "REPS")")
                .font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(1)
                .foregroundStyle(AscendColor.textHi)
            Button { session.skipRest() } label: {
                Text("SALTAR ▶").font(.system(size: 13, weight: .bold, design: .monospaced)).tracking(2)
                    .foregroundStyle(AscendColor.green)
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.green, lineWidth: 2))
            }.buttonStyle(.plain).padding(.top, 4)
        }
        .frame(maxWidth: 260)
        .padding(22)
        .background(RoundedRectangle(cornerRadius: 12).fill(AscendColor.panelDeep.opacity(0.9)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AscendColor.amber, lineWidth: 2))
        .compositingGroup().ascendHardShadow(offset: 6)
    }

    private var retreatButton: some View {
        Button(action: retreat) {
            Text("■ RETIRADA")
                .font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(3)
                .foregroundStyle(AscendColor.red)
                .frame(maxWidth: .infinity).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panelDeep))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.red, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16).padding(.bottom, 20)
    }

    private var nextTarget: Int {
        session.next.targetReps ?? session.next.holdSeconds ?? 0
    }

    // MARK: derived (same cues as the campaign HUD)
    private var hintText: String {
        switch counter.kind {
        case .squat:  return "1 SENTADILLA = 1 PUNTO"
        case .pushup: return "1 FLEXIÓN = 1 PUNTO"
        case .plank:  return "1 SEGUNDO = 1 PUNTO"
        }
    }
    private var cueText: String {
        if counter.kind == .plank {
            switch counter.feedback {
            case .holding: return "¡AGUANTA!"
            case .broken:  return "CUERPO RECTO"
            default:       return "EN CUADRO"
            }
        }
        switch counter.feedback {
        case .standing:   return "¡BAJA!"
        case .descending: return "MÁS ABAJO"
        case .bottom:     return "¡SUBE!"
        default:          return "EN CUADRO"
        }
    }
    private var cueColor: Color {
        switch counter.feedback {
        case .noBody, .broken: return AscendColor.red
        case .standing:        return AscendColor.cyan
        case .descending:      return AscendColor.amber
        case .bottom, .holding: return AscendColor.green
        }
    }
    private var skeletonColor: Color {
        switch counter.feedback {
        case .bottom, .holding: return AscendColor.green
        case .noBody, .broken:  return AscendColor.red
        default:                return AscendColor.cyan
        }
    }
}

#Preview { EndlessHUDView(game: GameState(), demo: true).preferredColorScheme(.dark) }
