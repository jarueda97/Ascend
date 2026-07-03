import SwiftUI
import StoreKit

/// Hard paywall shown after onboarding. No dismiss — the only ways forward are
/// subscribing or restoring a purchase. Three plans (semanal / mensual / anual
/// con prueba), annual highlighted.
struct PaywallView: View {
    @ObservedObject var store: StoreManager
    var klass: AscendClass

    @State private var selectedID = StoreManager.annualID
    @State private var working = false

    // Static display metadata (used for labels + as fallback when products
    // haven't loaded, e.g. sim without a StoreKit config attached).
    private struct PlanMeta { let id, title, period, fallbackPrice, badge: String; let trial: String? }
    private let metas: [PlanMeta] = [
        .init(id: StoreManager.annualID,  title: "ANUAL",   period: "/año",    fallbackPrice: "$49.99", badge: "MÁS POPULAR", trial: "7 días gratis"),
        .init(id: StoreManager.monthlyID, title: "MENSUAL",  period: "/mes",    fallbackPrice: "$9.99",  badge: "",           trial: nil),
        .init(id: StoreManager.weeklyID,  title: "SEMANAL",  period: "/semana", fallbackPrice: "$6.99",  badge: "",           trial: nil),
    ]

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                FakeStatusBar()
                ScrollView {
                    VStack(spacing: 18) {
                        header
                        testimonial
                        VStack(spacing: 12) { ForEach(metas, id: \.id) { planRow($0) } }
                            .padding(.horizontal, 20)
                        cta
                        footer
                    }
                    .padding(.bottom, 30)
                }
            }
        }
    }

    // MARK: sections

    private var header: some View {
        VStack(spacing: 10) {
            ClassAvatar(klass: klass, size: 104, glow: true)
                .padding(.top, 4)
            Text("DESBLOQUEA LA CAMPAÑA")
                .font(.system(size: 24, weight: .bold, design: .monospaced)).tracking(1)
                .foregroundStyle(AscendColor.textHi).multilineTextAlignment(.center)
            Text("reconstruye la ciudad, un día a la vez.\nla cámara no te deja hacer trampa.")
                .font(.system(size: 12, design: .monospaced)).lineSpacing(4)
                .foregroundStyle(AscendColor.textMid).multilineTextAlignment(.center)
        }
        .padding(.horizontal, 24)
    }

    private var testimonial: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("★★★★★").font(.system(size: 14)).foregroundStyle(AscendColor.amber)
            Text("\"la única app de ejercicio que no abandoné. quiero terminar el mapa.\"")
                .font(.system(size: 12, design: .monospaced)).lineSpacing(4)
                .foregroundStyle(AscendColor.textHi)
            Text("— DIEGO R. · principiante")
                .font(.system(size: 10, design: .monospaced)).tracking(1)
                .foregroundStyle(AscendColor.textLow)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
        .padding(.horizontal, 20)
    }

    private func planRow(_ m: PlanMeta) -> some View {
        let sel = m.id == selectedID
        let priceText = store.product(id: m.id)?.displayPrice ?? m.fallbackPrice
        return Button { selectedID = m.id } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(sel ? AscendColor.green : AscendColor.border, lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if sel { Circle().fill(AscendColor.green).frame(width: 12, height: 12) }
                }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(LocalizedStringKey(m.title)).font(.system(size: 15, weight: .bold, design: .monospaced)).tracking(1)
                            .foregroundStyle(AscendColor.textHi)
                        if !m.badge.isEmpty {
                            Text(LocalizedStringKey(m.badge)).font(.system(size: 8, weight: .bold, design: .monospaced)).tracking(1)
                                .foregroundStyle(AscendColor.ink)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Capsule().fill(AscendColor.green))
                        }
                    }
                    if let trial = m.trial {
                        Text(LocalizedStringKey(trial)).font(.system(size: 10, design: .monospaced)).foregroundStyle(AscendColor.amber)
                    }
                }
                Spacer()
                HStack(spacing: 0) {
                    Text(priceText).font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundStyle(sel ? AscendColor.green : AscendColor.textHi)
                    Text(LocalizedStringKey(m.period)).font(.system(size: 10, design: .monospaced)).foregroundStyle(AscendColor.textLow)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 16)
            .background(RoundedRectangle(cornerRadius: 10).fill(sel ? AscendColor.cardSelBg : AscendColor.panel))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(sel ? AscendColor.green : AscendColor.border, lineWidth: sel ? 3 : 2))
        }
        .buttonStyle(.plain)
    }

    private var cta: some View {
        VStack(spacing: 8) {
            ArcadePrimaryButton(title: LocalizedStringKey(ctaTitle)) { Task { await buy() } }
                .padding(.horizontal, 20)
            Text(selectedID == StoreManager.annualID
                 ? "7 días gratis, luego se renueva. cancela cuando quieras."
                 : "se renueva automáticamente. cancela cuando quieras.")
                .font(.system(size: 10, design: .monospaced)).lineSpacing(3)
                .foregroundStyle(AscendColor.textLow).multilineTextAlignment(.center)
                .padding(.horizontal, 30)
        }
    }

    private var ctaTitle: String {
        if working { return "..." }
        return selectedID == StoreManager.annualID ? "EMPEZAR PRUEBA GRATIS" : "DESBLOQUEAR"
    }

    private var footer: some View {
        VStack(spacing: 14) {
            Button { Task { working = true; await store.restore(); working = false } } label: {
                Text("RESTAURAR COMPRA").font(.system(size: 12, weight: .bold, design: .monospaced))
                    .tracking(2).foregroundStyle(AscendColor.cyan)
            }.buttonStyle(.plain)

            HStack(spacing: 18) {
                Text("Términos").underline()
                Text("Privacidad").underline()
            }
            .font(.system(size: 10, design: .monospaced)).foregroundStyle(AscendColor.textLow)

            if let err = store.lastError {
                Text(err).font(.system(size: 9, design: .monospaced)).foregroundStyle(AscendColor.red)
                    .multilineTextAlignment(.center).padding(.horizontal, 24)
            }

            // Beta/TestFlight escape hatch (hidden on the real App Store).
            if AppEnv.isBeta {
                Button { store.grantBetaAccess() } label: {
                    Text("CONTINUAR (BETA) →").font(.system(size: 11, weight: .bold, design: .monospaced))
                        .tracking(2).foregroundStyle(AscendColor.textLow)
                }.buttonStyle(.plain)
            }
        }
        .padding(.top, 4)
    }

    private func buy() async {
        guard let product = store.product(id: selectedID) else {
            store.lastError = "Producto no disponible (¿falta configurar StoreKit?)."
            return
        }
        working = true
        await store.purchase(product)
        working = false
    }
}

#Preview {
    PaywallView(store: StoreManager(), klass: .bastion).preferredColorScheme(.dark)
}
