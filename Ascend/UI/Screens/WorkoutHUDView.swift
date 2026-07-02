import SwiftUI
import UIKit

/// 04 · Live workout HUD with the story build-meter. Reuses the P0 camera +
/// squat-counter engine; each detected rep advances the "build" (1 rep = 1 stone).
struct WorkoutHUDView: View {
    @ObservedObject var game: GameState
    var demo: Bool = false
    var onFinish: (_ reps: Int) -> Void = { _ in }

    @StateObject private var counter = SquatCounter()
    @StateObject private var presenter = PosePresenter()
    @StateObject private var camera: CameraCoordinator

    init(game: GameState, demo: Bool = false, onFinish: @escaping (_ reps: Int) -> Void = { _ in }) {
        self.game = game
        self.demo = demo
        self.onFinish = onFinish
        let counter = SquatCounter()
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
            AudioManager.shared.playMusic("workout")
            if effectiveDemo { counter.debugSeed(reps: 7, feedback: .bottom, angle: 96); return }
            await camera.requestAccessAndConfigure(); camera.start()
        }
        .onChange(of: counter.reps) { old, new in
            if new > old {
                AudioManager.shared.sfx("rep", orElse: "impact", volume: 0.9, pitchVary: 0.94...1.06)  // stone placed
                UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1.0)  // punch
            }
            if new >= game.todayTarget { camera.stop(); onFinish(new) }
        }
        .onDisappear {
            if !effectiveDemo { camera.stop() }
            AudioManager.shared.stopMusic()
        }
    }

    private var hud: some View {
        VStack(spacing: 0) {
            FakeStatusBar()

            // top row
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

                Text("01:23").font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(AscendColor.amber)
                    .padding(.horizontal, 10).padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panelDeep))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.border, lineWidth: 2))
                    .compositingGroup().ascendHardShadow(offset: 3)
            }
            .padding(.horizontal, 16).padding(.top, 10)

            HStack { Spacer(); CrestChip(klass: game.klass) }
                .padding(.horizontal, 16).padding(.top, 12)

            Spacer()

            // build meter
            VStack(spacing: 0) {
                WorkoutAvatar(klass: game.klass, feedback: counter.feedback,
                              lastRepAt: counter.lastRepAt, size: 96)
                    .padding(.bottom, 14)
                Text(game.todayVerb)
                    .font(.system(size: 17, weight: .bold, design: .monospaced)).tracking(5)
                    .foregroundStyle(AscendColor.green)
                    .shadow(color: AscendColor.green.opacity(0.8), radius: 14)
                WallProgressView(reps: counter.reps, target: game.todayTarget, accent: game.klass.accent)
                    .frame(maxWidth: 230)
                    .padding(.top, 16)
                (Text(String(format: "%03d", counter.reps)).foregroundColor(AscendColor.textHi)
                    + Text(" / \(String(format: "%03d", game.todayTarget))").foregroundColor(AscendColor.textFaint))
                    .font(.system(size: 26, weight: .bold, design: .monospaced))
                    .padding(.top, 14)
                Text("1 SENTADILLA = 1 PIEDRA")
                    .font(.system(size: 10, design: .monospaced)).tracking(2)
                    .foregroundStyle(AscendColor.textLow).padding(.top, 6)
            }
            .padding(.horizontal, 16)

            Spacer()

            CoachBanner(text: LocalizedStringKey(cueText), bg: cueColor)
                .padding(.horizontal, 16).padding(.bottom, 12)

            // debug readout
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
            .padding(.horizontal, 16).padding(.bottom, 34)
        }
    }

    // MARK: derived
    private var cueText: String {
        switch counter.feedback {
        case .noBody: return "EN CUADRO"
        case .standing: return "¡BAJA!"
        case .descending: return "MÁS ABAJO"
        case .bottom: return "¡SUBE!"
        }
    }
    private var cueColor: Color {
        switch counter.feedback {
        case .noBody: return AscendColor.red
        case .standing: return AscendColor.cyan
        case .descending: return AscendColor.amber
        case .bottom: return AscendColor.green
        }
    }
    private var skeletonColor: Color {
        switch counter.feedback {
        case .bottom: return AscendColor.green
        case .noBody: return AscendColor.red
        default: return AscendColor.cyan
        }
    }
    private var stateLabel: String {
        switch counter.feedback {
        case .noBody: return String(localized: "SIN CUERPO")
        case .standing: return String(localized: "DE PIE")
        case .descending: return String(localized: "BAJANDO")
        case .bottom: return String(localized: "ABAJO")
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
