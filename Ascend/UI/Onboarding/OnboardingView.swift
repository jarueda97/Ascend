import SwiftUI
import AVFoundation
import UserNotifications

/// 14-step onboarding funnel: welcome → goal → level → pains → class → commitment
/// → social proof → relate → solution → camera → notifications → processing →
/// calibration → value delivery. Finishing hands off to the hard paywall.
struct OnboardingView: View {
    @ObservedObject var store: ProfileStore
    var onComplete: () -> Void

    @State private var step = 0
    private let lastStep = 13

    // Answers
    @State private var goal: String?
    @State private var level: String?
    @State private var pains: Set<String> = []
    @State private var klass: AscendClass = .bastion
    @State private var days: Int?
    @State private var relateIndex = 0

    private var progress: Double { Double(step) / Double(lastStep) }

    var body: some View {
        content.transition(.opacity)
            .onAppear { Analytics.onboardingStep(step) }
            .onChange(of: step) { oldStep, newStep in
                if newStep > oldStep { reportAnswers(leaving: oldStep) }
                Analytics.onboardingStep(newStep)
            }
    }

    /// Question screens report their answer when the person moves forward. Same
    /// step and index as the impression, so the funnel row does not double
    /// (unique installs); the answer splits it. Option ids, never label text.
    private func reportAnswers(leaving step: Int) {
        switch step {
        case 1: if let goal { Analytics.onboardingStep(1, answer: goal) }
        case 2: if let level { Analytics.onboardingStep(2, answer: level) }
        case 3: for pain in pains { Analytics.onboardingStep(3, answer: pain) }
        case 4: Analytics.onboardingStep(4, answer: klass.rawValue)
        case 5: if let days { Analytics.onboardingStep(5, answer: "\(days)") }
        default: break
        }
    }

    private func next() { withAnimation(.easeInOut(duration: 0.25)) { step = min(step + 1, lastStep) } }
    private func back() { withAnimation(.easeInOut(duration: 0.25)) { step = max(step - 1, 0) } }

    @ViewBuilder private var content: some View {
        switch step {
        case 0:  welcome
        case 1:  goalStep
        case 2:  levelStep
        case 3:  painsStep
        case 4:  classStep
        case 5:  commitmentStep
        case 6:  socialProof
        case 7:  relateStep
        case 8:  solutionStep
        case 9:  cameraPermission
        case 10: notifPermission
        case 11: processingStep
        case 12: calibrationStep
        default: valueDelivery
        }
    }

    // MARK: 0 · Welcome

    private var welcome: some View {
        OBScaffold(progress: progress, ctaTitle: "EMPEZAR ►", onCTA: next) {
            VStack(alignment: .leading, spacing: 20) {
                OBHeadline(eyebrow: "EL REBROTE · AÑO 15",
                           title: "RECONSTRUYE\nLA CIUDAD.\nUN DÍA A LA VEZ.",
                           subtitle: "un juego de calistenia. cada nivel es un día. la cámara cuenta tus reps y no te deja hacer trampa.")
                mapPreview
            }
        }
    }

    private var mapPreview: some View {
        VStack(spacing: 0) {
            ZStack {
                RoundedRectangle(cornerRadius: 10).fill(AscendColor.ink)
                Canvas { ctx, size in
                    let pts = [CGPoint(x: 0.15, y: 0.85), CGPoint(x: 0.4, y: 0.7),
                               CGPoint(x: 0.62, y: 0.5), CGPoint(x: 0.45, y: 0.3), CGPoint(x: 0.7, y: 0.15)]
                        .map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
                    var path = Path(); path.move(to: pts[0]); pts.dropFirst().forEach { path.addLine(to: $0) }
                    ctx.stroke(path, with: .color(AscendColor.greenDeep), style: .init(lineWidth: 3, dash: [5, 5]))
                    for (i, p) in pts.enumerated() {
                        let r = CGRect(x: p.x - 9, y: p.y - 9, width: 18, height: 18)
                        ctx.fill(Path(roundedRect: r, cornerRadius: 4),
                                 with: .color(i < 3 ? AscendColor.green : AscendColor.slot))
                    }
                }.padding(16)
            }
            .frame(height: 180)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.green, lineWidth: 2))
            .compositingGroup().ascendHardShadow(offset: 6)
        }
    }

    // MARK: 1 · Goal

    private let goals: [OBOption] = [
        .init(id: "grasa", emoji: "🔥", label: String(localized: "Perder grasa")),
        .init(id: "fuerza", emoji: "💪", label: String(localized: "Ganar fuerza")),
        .init(id: "habito", emoji: "📅", label: String(localized: "Crear el hábito")),
        .init(id: "energia", emoji: "⚡", label: String(localized: "Tener más energía")),
        .init(id: "activo", emoji: "🏃", label: String(localized: "Mantenerme activo")),
    ]
    private var goalStep: some View {
        OBScaffold(progress: progress, onBack: back, ctaTitle: "CONTINUAR", ctaEnabled: goal != nil, onCTA: {
            store.profile.goal = goal; next()
        }) {
            VStack(alignment: .leading, spacing: 16) {
                OBHeadline(title: "¿QUÉ QUIERES\nLOGRAR?", subtitle: "elige tu objetivo principal.")
                VStack(spacing: 12) {
                    ForEach(goals) { o in OBOptionRow(option: o, selected: goal == o.id) { goal = o.id } }
                }
            }
        }
    }

    // MARK: 2 · Level

    private let levels: [OBOption] = [
        .init(id: "principiante", emoji: "🌱", label: String(localized: "Principiante")),
        .init(id: "intermedio", emoji: "⚙️", label: String(localized: "Intermedio")),
        .init(id: "avanzado", emoji: "🔥", label: String(localized: "Avanzado")),
    ]
    private var levelStep: some View {
        OBScaffold(progress: progress, onBack: back, ctaTitle: "CONTINUAR", ctaEnabled: level != nil, onCTA: {
            store.profile.fitnessLevel = level; next()
        }) {
            VStack(alignment: .leading, spacing: 16) {
                OBHeadline(title: "¿TU NIVEL\nAHORA MISMO?", subtitle: "ajustamos la dificultad a ti.")
                VStack(spacing: 12) {
                    ForEach(levels) { o in OBOptionRow(option: o, selected: level == o.id) { level = o.id } }
                }
            }
        }
    }

    // MARK: 3 · Pain points (multi)

    private let painOptions: [OBOption] = [
        .init(id: "tiempo", emoji: "⏰", label: String(localized: "Falta de tiempo")),
        .init(id: "aburro", emoji: "😴", label: String(localized: "Me aburro y lo dejo")),
        .init(id: "motiv", emoji: "📉", label: String(localized: "No tengo motivación")),
        .init(id: "results", emoji: "🤷", label: String(localized: "No veo resultados")),
        .init(id: "caro", emoji: "💸", label: String(localized: "El gimnasio es caro")),
        .init(id: "nose", emoji: "❓", label: String(localized: "No sé qué hacer")),
    ]
    private var painsStep: some View {
        OBScaffold(progress: progress, onBack: back, ctaTitle: "CONTINUAR", ctaEnabled: !pains.isEmpty, onCTA: {
            store.profile.painPoints = Array(pains); next()
        }) {
            VStack(alignment: .leading, spacing: 16) {
                OBHeadline(title: "¿QUÉ TE HA\nFRENADO ANTES?", subtitle: "elige todas las que apliquen.")
                VStack(spacing: 12) {
                    ForEach(painOptions) { o in
                        OBOptionRow(option: o, selected: pains.contains(o.id), multi: true) {
                            if pains.contains(o.id) { pains.remove(o.id) } else { pains.insert(o.id) }
                        }
                    }
                }
            }
        }
    }

    // MARK: 4 · Class

    private var classStep: some View {
        OBScaffold(progress: progress, onBack: back, ctaTitle: "ELEGIR CLASE", onCTA: {
            store.profile.klass = klass; next()
        }) {
            VStack(alignment: .leading, spacing: 16) {
                OBHeadline(title: "ELIGE TU\nSUPERVIVIENTE", subtitle: "define tu estilo. podrás cambiar cada sector.")
                VStack(spacing: 12) {
                    ForEach(AscendClass.allCases) { c in classRow(c) }
                }
            }
        }
    }

    private func classRow(_ c: AscendClass) -> some View {
        let sel = c == klass
        return Button { klass = c } label: {
            HStack(spacing: 14) {
                ClassEmblem(klass: c, size: 28, glow: sel)
                VStack(alignment: .leading, spacing: 3) {
                    Text(c.name).font(.system(size: 15, weight: .bold, design: .monospaced)).tracking(1)
                        .foregroundStyle(sel ? c.accent : AscendColor.textHi)
                    Text(c.role).font(.system(size: 9, design: .monospaced)).tracking(1).foregroundStyle(AscendColor.textLow)
                }
                Spacer()
                Text(c.perk).font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1)
                    .foregroundStyle(AscendColor.amber)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(red: 0.227, green: 0.2, blue: 0.125), lineWidth: 2))
            }
            .padding(.horizontal, 16).padding(.vertical, 15)
            .background(RoundedRectangle(cornerRadius: 10).fill(sel ? AscendColor.cardSelBg : AscendColor.panel))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(sel ? c.accent : AscendColor.border, lineWidth: sel ? 3 : 2))
        }.buttonStyle(.plain)
    }

    // MARK: 5 · Commitment

    private let dayOptions: [OBOption] = [
        .init(id: "3", emoji: "🟩", label: String(localized: "3 días / semana")),
        .init(id: "4", emoji: "🟩", label: String(localized: "4 días / semana")),
        .init(id: "5", emoji: "🟩", label: String(localized: "5 días / semana")),
        .init(id: "7", emoji: "🔥", label: String(localized: "Todos los días")),
    ]
    private var commitmentStep: some View {
        OBScaffold(progress: progress, onBack: back, ctaTitle: "CONTINUAR", ctaEnabled: days != nil, onCTA: {
            store.profile.daysPerWeek = days; next()
        }) {
            VStack(alignment: .leading, spacing: 16) {
                OBHeadline(title: "¿CUÁNTO TE\nVAS A COMPROMETER?", subtitle: "la constancia gana la campaña.")
                VStack(spacing: 12) {
                    ForEach(dayOptions) { o in OBOptionRow(option: o, selected: days == Int(o.id)) { days = Int(o.id) } }
                }
            }
        }
    }

    // MARK: 6 · Why it works

    private var socialProof: some View {
        OBScaffold(progress: progress, onBack: back, ctaTitle: "CONTINUAR", onCTA: next) {
            VStack(alignment: .leading, spacing: 16) {
                OBHeadline(eyebrow: "POR QUÉ FUNCIONA", title: "HECHO PARA\nNO ABANDONAR", subtitle: "la mecánica que te hace volver mañana.")
                beliefCard("UN NIVEL AL DÍA", "sesiones de 4-6 min con principio y final. lo empiezas y lo terminas el mismo día.")
                beliefCard("LA CÁMARA NO MIENTE", "cuenta y corrige cada rep. no hay forma de engañarte a ti mismo.")
                beliefCard("UNA CAMPAÑA FINITA", "no es infinita. tiene un final que sí puedes alcanzar.")
            }
        }
    }

    private func beliefCard(_ title: LocalizedStringKey, _ text: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(1).foregroundStyle(AscendColor.green)
            Text(text).font(.system(size: 12, design: .monospaced)).lineSpacing(4).foregroundStyle(AscendColor.textHi)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
    }

    // MARK: 7 · Relate cards

    private let relateStatements = [
        String(localized: "empiezo con todo y a la semana lo dejo."),
        String(localized: "no tengo tiempo para ir a un gimnasio."),
        String(localized: "necesito que algo me obligue a ser constante."),
    ]
    private var relateStep: some View {
        OBScaffold(progress: progress, onBack: back) {
            VStack(alignment: .leading, spacing: 20) {
                OBHeadline(title: "¿TE IDENTIFICAS?", subtitle: "\(relateIndex + 1) de \(relateStatements.count)")
                Text("\"\(relateStatements[min(relateIndex, relateStatements.count - 1)])\"")
                    .font(.system(size: 22, weight: .bold, design: .monospaced)).lineSpacing(8)
                    .foregroundStyle(AscendColor.textHi)
                    .frame(maxWidth: .infinity, minHeight: 160, alignment: .leading)
                    .padding(20)
                    .background(RoundedRectangle(cornerRadius: 12).fill(AscendColor.panel))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AscendColor.green, lineWidth: 2))
                    .compositingGroup().ascendHardShadow(offset: 6)
                HStack(spacing: 12) {
                    relateButton("✗  NO", AscendColor.textLow)
                    relateButton("✓  YO", AscendColor.green)
                }
            }
        }
    }

    private func relateButton(_ label: LocalizedStringKey, _ color: Color) -> some View {
        Button {
            if relateIndex + 1 < relateStatements.count { withAnimation { relateIndex += 1 } } else { next() }
        } label: {
            Text(label).font(.system(size: 16, weight: .bold, design: .monospaced)).tracking(2)
                .foregroundStyle(color).frame(maxWidth: .infinity).padding(.vertical, 16)
                .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(color, lineWidth: 2))
                .compositingGroup().ascendHardShadow(offset: 4)
        }.buttonStyle(.plain)
    }

    // MARK: 8 · Personalized solution

    private var solutionStep: some View {
        OBScaffold(progress: progress, onBack: back, ctaTitle: "CONTINUAR", onCTA: next) {
            VStack(alignment: .leading, spacing: 16) {
                OBHeadline(title: "HECHO PARA\nCÓMO FALLAS", subtitle: "tomamos lo que te frena y lo convertimos en el juego.")
                solutionRow("no tengo tiempo", "sesiones de 4-6 min. un nivel al día.")
                solutionRow("me aburro y lo dejo", "una campaña finita con final. la terminas.")
                solutionRow("no veo resultados", "la cámara valida cada rep. progreso real, no honor.")
            }
        }
    }

    private func solutionRow(_ pain: LocalizedStringKey, _ fix: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("▸").font(.system(size: 16, weight: .bold)).foregroundStyle(AscendColor.green)
            VStack(alignment: .leading, spacing: 3) {
                Text(pain).font(.system(size: 10, design: .monospaced)).foregroundStyle(AscendColor.textLow)
                Text(fix).font(.system(size: 13, weight: .bold, design: .monospaced)).lineSpacing(3)
                    .foregroundStyle(AscendColor.textHi)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(14)
        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
    }

    // MARK: 9 · Camera permission

    private var cameraPermission: some View {
        permissionScreen(
            icon: "camera.fill",
            title: "LA CÁMARA ES\nTU ÁRBITRO",
            bullets: ["cuenta tus reps automáticamente", "valida tu técnica en tiempo real", "todo en tu dispositivo — nada se sube"],
            cta: "CONTINUAR",
            allowSkip: false,   // 5.1.1(iv): no exit button before the camera permission request
            allowBack: false,
            action: {
                AVCaptureDevice.requestAccess(for: .video) { granted in
                    DispatchQueue.main.async {
                        Analytics.onboardingStep(9, answer: granted ? "granted" : "denied")
                        next()
                    }
                }
            })
    }

    // MARK: 10 · Notifications permission

    private var notifPermission: some View {
        permissionScreen(
            icon: "bell.fill",
            title: "NO PIERDAS\nTU RACHA",
            bullets: ["te recordamos tu misión del día", "avisos de incursión antes de un jefe", "puedes apagarlas cuando quieras"],
            cta: "CONTINUAR",
            action: {
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                    DispatchQueue.main.async {
                        Analytics.onboardingStep(10, answer: granted ? "granted" : "denied")
                        next()
                    }
                }
            })
    }

    /// `allowSkip`/`allowBack` gate the "ahora no" and ◄ controls. For the CAMERA
    /// priming screen both are false: App Review 5.1.1(iv) requires that the message
    /// before a camera-permission request has NO exit button — the only action must
    /// proceed to the system permission prompt.
    private func permissionScreen(icon: String, title: LocalizedStringKey, bullets: [String], cta: LocalizedStringKey, allowSkip: Bool = true, allowBack: Bool = true, action: @escaping () -> Void) -> some View {
        OBScaffold(progress: progress, onBack: allowBack ? back : nil, ctaTitle: cta, onCTA: action,
                   secondary: allowSkip ? (title: "ahora no", action: {
                       Analytics.onboardingStep(step, answer: "skipped")
                       next()
                   }) : nil) {
            VStack(alignment: .leading, spacing: 22) {
                Image(systemName: icon).font(.system(size: 46)).foregroundStyle(AscendColor.green)
                    .ascendGlow().padding(.top, 8)
                OBHeadline(title: title)
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(bullets, id: \.self) { b in
                        HStack(alignment: .top, spacing: 10) {
                            Text("▸").foregroundStyle(AscendColor.green)
                            Text(LocalizedStringKey(b)).font(.system(size: 13, design: .monospaced)).lineSpacing(3).foregroundStyle(AscendColor.textHi)
                        }
                    }
                }
            }
        }
    }

    // MARK: 11 · Processing

    private var processingStep: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 22) {
                Spacer()
                ProgressView().controlSize(.large).tint(AscendColor.green)
                Text("CONSTRUYENDO TU CAMPAÑA…")
                    .font(.system(size: 16, weight: .bold, design: .monospaced)).tracking(2)
                    .foregroundStyle(AscendColor.green).shadow(color: AscendColor.green.opacity(0.7), radius: 12)
                Text("adaptando el Sector 1 a tu nivel")
                    .font(.system(size: 11, design: .monospaced)).foregroundStyle(AscendColor.textMid)
                Spacer()
            }
        }
        .task {
            try? await Task.sleep(nanoseconds: 1_900_000_000)
            next()
        }
    }

    // MARK: 12 · Calibration (live camera)

    private var calibrationStep: some View {
        CalibrationStep(progress: progress,
                        onDone: { bottom in
                            if let bottom { store.profile.calibratedBottom = bottom }
                            Analytics.onboardingStep(12, answer: bottom == nil ? "no_pose" : "done")
                            next()
                        },
                        onSkip: {
                            Analytics.onboardingStep(12, answer: "skipped")
                            next()
                        })
    }

    // MARK: 13 · Value delivery

    private var valueDelivery: some View {
        OBScaffold(progress: 1.0, ctaTitle: "VER MI PLAN ►", onCTA: {
            store.profile.onboardingDone = true
            Analytics.onboardingCompleted()
            onComplete()
        }) {
            VStack(alignment: .leading, spacing: 18) {
                OBHeadline(eyebrow: "TODO LISTO", title: "TU CAMPAÑA\nESTÁ LISTA", subtitle: "Sector 1 · El Muro te espera.")
                summaryRow("CLASE", klass.name)
                summaryRow("OBJETIVO", goals.first { $0.id == goal }?.label.uppercased() ?? "—")
                summaryRow("RITMO", days != nil ? String(localized: "\(days!) DÍAS / SEMANA") : "—")
                summaryRow("PRIMER RETO", String(localized: "AFIANZA EL MURO · 15 REPS"))
            }
        }
    }

    private func summaryRow(_ label: LocalizedStringKey, _ value: String) -> some View {
        HStack {
            Text(label).font(.system(size: 10, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textLow)
            Spacer()
            Text(value).font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundStyle(AscendColor.green)
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
    }
}

// MARK: - Calibration step (own camera lifecycle)

private struct CalibrationStep: View {
    let progress: Double
    let onDone: (Double?) -> Void
    let onSkip: () -> Void
    private let target = 3

    @StateObject private var counter = ExerciseCounter()
    @StateObject private var presenter = PosePresenter()
    @StateObject private var camera: CameraCoordinator

    init(progress: Double, onDone: @escaping (Double?) -> Void, onSkip: @escaping () -> Void) {
        self.progress = progress; self.onDone = onDone; self.onSkip = onSkip
        let c = ExerciseCounter(); let p = PosePresenter()
        _counter = StateObject(wrappedValue: c)
        _presenter = StateObject(wrappedValue: p)
        _camera = StateObject(wrappedValue: CameraCoordinator(counter: c, presenter: p))
    }

    var body: some View {
        ZStack {
            AscendColor.ink.ignoresSafeArea()
            if camera.hasPermission && !camera.configurationFailed {
                CameraView(session: camera.session).ignoresSafeArea()
                PoseOverlay(snapshot: presenter.snapshot, color: AscendColor.green).ignoresSafeArea()
            } else {
                RuinedCityBackdrop(caption: "[ activa la cámara para calibrar ]")
            }
            Scanlines()

            VStack(spacing: 0) {
                OBProgressBar(value: progress).padding(.horizontal, 20).padding(.top, 14)
                Spacer()
                VStack(spacing: 12) {
                    Text("CALIBRACIÓN").font(.system(size: 12, design: .monospaced)).tracking(3).foregroundStyle(AscendColor.textMid)
                    Text("HAZ \(target) SENTADILLAS\nA TU RITMO")
                        .font(.system(size: 22, weight: .bold, design: .monospaced)).tracking(1)
                        .multilineTextAlignment(.center).foregroundStyle(AscendColor.green)
                        .shadow(color: AscendColor.green.opacity(0.7), radius: 12)
                    BuildMeter(value: counter.reps, target: target, segments: target).frame(width: 160)
                    Text("\(min(counter.reps, target)) / \(target)")
                        .font(.system(size: 20, weight: .bold, design: .monospaced)).foregroundStyle(AscendColor.textHi)
                }
                .padding(20)
                .background(RoundedRectangle(cornerRadius: 12).fill(AscendColor.panelDeep.opacity(0.85)))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AscendColor.green, lineWidth: 2))
                .padding(.horizontal, 30)
                Spacer()
                Button(action: finish) {
                    Text("saltar calibración").font(.system(size: 11, design: .monospaced))
                        .tracking(2).foregroundStyle(AscendColor.textLow)
                }.buttonStyle(.plain).padding(.bottom, 26)
            }
        }
        .task { await camera.requestAccessAndConfigure(); camera.start() }
        .onChange(of: counter.reps) { _, new in if new >= target { finish() } }
        .onDisappear { camera.stop() }
    }

    private func finish() {
        camera.stop()
        onDone(counter.smoothedAngle)
    }
}
