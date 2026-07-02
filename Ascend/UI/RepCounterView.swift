import SwiftUI

/// P0 spike screen: live camera + skeleton + a big, form-gated squat rep counter.
/// This exists to answer one question — does rep detection feel reliable and fair
/// enough to build a game on top of? Styled in the Ascend arcade-brutalist HUD so
/// the spike already reads like the game it's going to become.
struct RepCounterView: View {
    @StateObject private var counter = ExerciseCounter()
    @StateObject private var presenter = PosePresenter()
    @StateObject private var camera: CameraCoordinator

    @State private var showSkeleton = true

    /// DEBUG screenshot mode: skip the (nonexistent-in-sim) camera and show the
    /// HUD over a placeholder backdrop with a seeded rep count. `-demo-hud`.
    private var demoMode: Bool {
        #if DEBUG
        return CommandLine.arguments.contains("-demo-hud")
        #else
        return false
        #endif
    }

    init() {
        let counter = ExerciseCounter()
        let presenter = PosePresenter()
        _counter = StateObject(wrappedValue: counter)
        _presenter = StateObject(wrappedValue: presenter)
        _camera = StateObject(wrappedValue: CameraCoordinator(counter: counter, presenter: presenter))
    }

    var body: some View {
        ZStack {
            AscendColor.ink.ignoresSafeArea()

            if demoMode {
                demoBackdrop
                Scanlines()
            } else if camera.hasPermission && !camera.configurationFailed {
                CameraView(session: camera.session).ignoresSafeArea()
                if showSkeleton {
                    PoseOverlay(snapshot: presenter.snapshot, color: skeletonColor)
                        .ignoresSafeArea()
                }
                Scanlines()   // CRT flavor over the live feed
            } else {
                permissionPlaceholder
            }

            if demoMode || (camera.hasPermission && !camera.configurationFailed) {
                overlayHUD
            }
        }
        .task {
            if demoMode {
                counter.debugSeed(reps: 7, feedback: .bottom, angle: 96)
                return
            }
            await camera.requestAccessAndConfigure(); camera.start()
        }
        .onDisappear { if !demoMode { camera.stop() } }
    }

    // MARK: HUD

    private var overlayHUD: some View {
        VStack {
            topBar
            Spacer()
            coachingCue
            Spacer()
            bottomControls
        }
        .padding()
    }

    private var topBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                ArcadeLabel(text: "Sentadillas")
                ArcadeScore(value: counter.reps, pulsing: repPulse)
            }
            .ascendPanel(padding: 12)

            Spacer()
            debugBadge
        }
    }

    /// Live knee angle + state — the calibration readout for tuning thresholds.
    private var debugBadge: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(counter.smoothedAngle.map { String(format: "%.0f°", $0) } ?? "—°")
                .font(.system(size: 20, weight: .heavy, design: .monospaced))
                .foregroundStyle(AscendColor.green)
            ArcadeLabel(text: stateLabel, size: 10)
        }
        .ascendPanel(tone: AscendColor.greenDim, corner: 8, border: 2, shadow: 3, padding: 10)
    }

    private var coachingCue: some View {
        Text(cueText)
            .font(.system(size: 20, weight: .heavy, design: .monospaced))
            .tracking(0.5)
            .textCase(.uppercase)
            .foregroundStyle(AscendColor.ink)
            .padding(.horizontal, 20).padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(cueColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(AscendColor.ink, lineWidth: 3)
            )
            .compositingGroup()
            .ascendHardShadow(offset: 5)
            .animation(.easeInOut(duration: 0.2), value: counter.feedback)
    }

    private var bottomControls: some View {
        HStack(spacing: 12) {
            Button {
                counter.reset()
            } label: {
                Label("Reiniciar", systemImage: "arrow.counterclockwise")
            }
            .buttonStyle(ArcadeButtonStyle(tone: .dark))

            Spacer()

            Button {
                showSkeleton.toggle()
            } label: {
                Label("Skeleton", systemImage: showSkeleton ? "figure.walk" : "figure.stand")
            }
            .buttonStyle(ArcadeButtonStyle(tone: showSkeleton ? .primary : .dark))
        }
    }

    /// Stand-in for the camera feed in screenshot mode.
    private var demoBackdrop: some View {
        LinearGradient(colors: [Color(red: 0.03, green: 0.09, blue: 0.06),
                                Color(red: 0.02, green: 0.04, blue: 0.03)],
                       startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
            .overlay(
                Image(systemName: "figure.strengthtraining.functional")
                    .font(.system(size: 220, weight: .black))
                    .foregroundStyle(AscendColor.green.opacity(0.06))
            )
    }

    private var permissionPlaceholder: some View {
        VStack(spacing: 18) {
            Image(systemName: "camera.metering.none")
                .font(.system(size: 48)).foregroundStyle(AscendColor.green)
                .ascendGlow()
            Text("Necesitamos la cámara para contar tus repeticiones.")
                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .padding(.horizontal, 40)
            if let url = URL(string: UIApplication.openSettingsURLString) {
                Button { UIApplication.shared.open(url) } label: {
                    Text("Abrir Ajustes")
                }
                .buttonStyle(ArcadeButtonStyle(tone: .primary))
            }
        }
    }

    // MARK: Derived UI state

    private var repPulse: Bool {
        // Pulse briefly right after a rep lands.
        guard let last = counter.lastRepAt else { return false }
        return CACurrentMediaTime() - last < 0.25
    }

    private var cueText: String {
        switch counter.feedback {
        case .standing:   return "Baja despacio"
        case .descending: return "Más abajo…"
        case .bottom:     return "¡Sube!"
        default:          return "Ponte en cuadro"
        }
    }

    private var cueColor: Color {
        switch counter.feedback {
        case .standing:   return AscendColor.cyan
        case .descending: return AscendColor.amber
        case .bottom:     return AscendColor.green
        default:          return AscendColor.red
        }
    }

    private var skeletonColor: Color {
        switch counter.feedback {
        case .bottom: return AscendColor.green
        case .noBody: return AscendColor.red
        default:      return AscendColor.cyan
        }
    }

    private var stateLabel: String {
        switch counter.feedback {
        case .standing:   return "de pie"
        case .descending: return "bajando"
        case .bottom:     return "abajo"
        default:          return "sin cuerpo"
        }
    }
}

#Preview {
    RepCounterView()
        .preferredColorScheme(.dark)
}
