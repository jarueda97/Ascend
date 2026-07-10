import SwiftUI
import UIKit

/// 04 · Live workout HUD. Runs the day as a CIRCUIT of sets via WorkoutSession:
/// exercise → rest → next set → … → done. The wall builds across the whole day.
struct WorkoutHUDView: View {
    @ObservedObject var game: GameState
    var demo: Bool = false
    var onFinish: (_ reps: Int) -> Void = { _ in }

    @StateObject private var counter = ExerciseCounter()
    @StateObject private var presenter = PosePresenter()
    @StateObject private var camera: CameraCoordinator
    @StateObject private var session: WorkoutSession

    private let restTick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(game: GameState, demo: Bool = false, onFinish: @escaping (_ reps: Int) -> Void = { _ in }) {
        self.game = game
        self.demo = demo
        self.onFinish = onFinish
        let counter = ExerciseCounter()
        let presenter = PosePresenter()
        _counter = StateObject(wrappedValue: counter)
        _presenter = StateObject(wrappedValue: presenter)
        _camera = StateObject(wrappedValue: CameraCoordinator(counter: counter, presenter: presenter))
        _session = StateObject(wrappedValue: WorkoutSession(movements: game.todayNode.movements))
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
            AudioManager.shared.playMusic(game.todayIsBoss ? "boss" : "workout")
            if effectiveDemo { counter.debugSeed(reps: 7, feedback: .bottom, angle: 96); return }
            counter.configure(for: session.current.exercise)   // first set
            await camera.requestAccessAndConfigure(); camera.start()
        }
        .onChange(of: session.index) { _, _ in
            counter.configure(for: session.current.exercise)   // next set may be a different exercise
        }
        .onReceive(restTick) { _ in if session.phase == .rest { session.tickRest() } }
        .onChange(of: counter.reps) { old, new in
            guard session.phase == .exercise, new > old else { return }
            AudioManager.shared.sfx(game.todayIsBoss ? "boss_hit" : "rep", orElse: "impact", volume: 0.9, pitchVary: 0.94...1.06)
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1.0)
            if session.onReps(new) {            // this set is done
                counter.reset()
                if session.phase == .done {
                    AudioManager.shared.sfx("clear")
                    camera.stop()
                    onFinish(session.dayTotal)
                }
            }
        }
        .onDisappear {
            if !effectiveDemo { camera.stop() }
            AudioManager.shared.stopMusic()
        }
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
            debugReadout
        }
    }

    private var topBar: some View {
        HStack {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2).fill(AscendColor.red).frame(width: 8, height: 8)
                    .modifier(BlinkREC())
                Text("SECTOR \(game.sectorIndex) · DÍA \(String(format: "%02d", game.currentDay))")
                    .font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2)
                    .foregroundStyle(AscendColor.textHi)
            }
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panelDeep))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.border, lineWidth: 2))
            .compositingGroup().ascendHardShadow(offset: 3)

            Spacer()

            // set counter
            Text("SET \(session.setNumber)/\(session.setCount)")
                .font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(1)
                .foregroundStyle(AscendColor.green)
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
                .foregroundStyle(AscendColor.green)
                .shadow(color: AscendColor.green.opacity(0.8), radius: 14)
                .multilineTextAlignment(.center)
            WallProgressView(reps: session.dayProgress(currentSetReps: counter.reps),
                             target: session.dayTotal, accent: game.klass.accent)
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
            Text("DESCANSO").font(.system(size: 14, design: .monospaced)).tracking(3)
                .foregroundStyle(AscendColor.textMid)
            Text("\(session.restRemaining)")
                .font(.system(size: 56, weight: .black, design: .monospaced))
                .foregroundStyle(AscendColor.amber)
                .shadow(color: AscendColor.amber.opacity(0.7), radius: 12)
                .contentTransition(.numericText())
            Text("SIGUIENTE · SET \(min(session.setNumber + 1, session.setCount))/\(session.setCount) · \(nextTarget) REPS")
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

    private var debugReadout: some View {
        HStack {
            Text(counter.smoothedAngle.map { String(format: "rodilla:%03.0f°", $0) } ?? "rodilla:—")
            Spacer()
            Text("estado:\(stateLabel)")
            Spacer()
            Text("conf:0.93")
        }
        .font(.system(size: 10, design: .monospaced)).tracking(1)
        .foregroundStyle(AscendColor.cyan)
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panelDeep))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.border, lineWidth: 2))
        .padding(.horizontal, 16).padding(.bottom, 20)
    }

    private var nextTarget: Int {
        let m = session.movements
        let i = min(session.setNumber, m.count - 1)   // setNumber is 1-based == next index
        return m[i].targetReps ?? m[i].holdSeconds ?? 0
    }

    // MARK: derived
    private var hintText: String {
        switch counter.kind {
        case .squat:  return "1 SENTADILLA = 1 PIEDRA"
        case .pushup: return "1 FLEXIÓN = 1 PIEDRA"
        case .plank:  return "1 SEGUNDO = 1 PIEDRA"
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
    private var stateLabel: String {
        switch counter.feedback {
        case .noBody:     return String(localized: "SIN CUERPO")
        case .standing:   return String(localized: "DE PIE")
        case .descending: return String(localized: "BAJANDO")
        case .bottom:     return String(localized: "ABAJO")
        case .holding:    return String(localized: "AGUANTANDO")
        case .broken:     return String(localized: "ROTO")
        }
    }
}

/// Blinking recording dot.
struct BlinkREC: ViewModifier {
    @State private var on = true
    func body(content: Content) -> some View {
        content.opacity(on ? 1 : 0.15)
            .onAppear { withAnimation(.easeInOut(duration: 0.6).repeatForever()) { on.toggle() } }
    }
}

#Preview { WorkoutHUDView(game: GameState(), demo: true).preferredColorScheme(.dark) }
