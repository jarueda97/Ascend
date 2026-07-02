import SwiftUI

/// P0 spike screen: live camera + skeleton + a big, form-gated squat rep counter.
/// This exists to answer one question — does rep detection feel reliable and fair
/// enough to build a game on top of? Everything here is throwaway scaffolding for
/// the real workout screen.
struct RepCounterView: View {
    @StateObject private var counter = SquatCounter()
    @StateObject private var presenter = PosePresenter()
    @StateObject private var camera: CameraCoordinator

    @State private var showSkeleton = true

    init() {
        let counter = SquatCounter()
        let presenter = PosePresenter()
        _counter = StateObject(wrappedValue: counter)
        _presenter = StateObject(wrappedValue: presenter)
        _camera = StateObject(wrappedValue: CameraCoordinator(counter: counter, presenter: presenter))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if camera.hasPermission && !camera.configurationFailed {
                CameraView(session: camera.session).ignoresSafeArea()
                if showSkeleton {
                    PoseOverlay(snapshot: presenter.snapshot, color: skeletonColor)
                        .ignoresSafeArea()
                }
            } else {
                permissionPlaceholder
            }

            overlayHUD
        }
        .task { await camera.requestAccessAndConfigure(); camera.start() }
        .onDisappear { camera.stop() }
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
            VStack(alignment: .leading, spacing: 2) {
                Text("SENTADILLAS")
                    .font(.caption).fontWeight(.semibold)
                    .foregroundStyle(.white.opacity(0.7))
                Text("\(counter.reps)")
                    .font(.system(size: 88, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .scaleEffect(repPulse ? 1.15 : 1.0)
                    .animation(.spring(response: 0.25, dampingFraction: 0.5), value: counter.reps)
            }
            Spacer()
            debugBadge
        }
    }

    /// Live knee angle + state — the calibration readout for tuning thresholds.
    private var debugBadge: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(counter.smoothedAngle.map { String(format: "%.0f°", $0) } ?? "—°")
                .font(.system(.title3, design: .monospaced)).bold()
                .foregroundStyle(.white)
            Text(stateLabel)
                .font(.caption2).fontWeight(.medium)
                .foregroundStyle(.white.opacity(0.8))
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 12))
    }

    private var coachingCue: some View {
        Text(cueText)
            .font(.title2).fontWeight(.bold)
            .foregroundStyle(.white)
            .padding(.horizontal, 20).padding(.vertical, 12)
            .background(cueColor.opacity(0.85), in: Capsule())
            .shadow(radius: 8)
            .animation(.easeInOut(duration: 0.2), value: counter.feedback)
    }

    private var bottomControls: some View {
        HStack {
            Button {
                counter.reset()
            } label: {
                Label("Reiniciar", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(.white.opacity(0.15), in: Capsule())
                    .foregroundStyle(.white)
            }
            Spacer()
            Toggle(isOn: $showSkeleton) {
                Image(systemName: "figure.walk")
            }
            .toggleStyle(.button)
            .tint(.white.opacity(0.2))
            .foregroundStyle(.white)
        }
    }

    private var permissionPlaceholder: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.metering.none")
                .font(.system(size: 48)).foregroundStyle(.white.opacity(0.6))
            Text("Necesitamos la cámara para contar tus repeticiones.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .padding(.horizontal, 40)
            if let url = URL(string: UIApplication.openSettingsURLString) {
                Link("Abrir Ajustes", destination: url)
                    .buttonStyle(.borderedProminent)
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
        case .noBody:     return "Ponte en cuadro 📷"
        case .standing:   return "Baja despacio ⬇️"
        case .descending: return "Más abajo…"
        case .bottom:     return "¡Sube! ⬆️"
        }
    }

    private var cueColor: Color {
        switch counter.feedback {
        case .noBody:     return .gray
        case .standing:   return .blue
        case .descending: return .orange
        case .bottom:     return .green
        }
    }

    private var skeletonColor: Color {
        switch counter.feedback {
        case .bottom: return .green
        case .noBody: return .red
        default:      return .cyan
        }
    }

    private var stateLabel: String {
        switch counter.feedback {
        case .noBody:     return "sin cuerpo"
        case .standing:   return "de pie"
        case .descending: return "bajando"
        case .bottom:     return "abajo"
        }
    }
}

#Preview {
    RepCounterView()
}
