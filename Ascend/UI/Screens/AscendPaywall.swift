import SwiftUI
import RevenueCat

/// Native, fully-controlled hard paywall. Replaces RevenueCatUI's remote PaywallView
/// (the black-box template that kept getting rejected for a dead close button and for
/// showing the trial more prominently than the price). Purchases still flow through the
/// RevenueCat SDK, so entitlement resolution is unchanged from build 5's fix.
///
/// Two App Review rules are baked into the layout so they can't regress:
///   • Guideline 2.1(a): a real, wired close button — the payment screen is dismissable.
///   • Guideline 3.1.2(c): the billed PRICE is the single largest, boldest element; any
///     free-trial disclosure is small and subordinate beneath it.
struct AscendPaywall: View {
    var klass: AscendClass
    var onPurchased: (CustomerInfo) -> Void
    var onDismiss: () -> Void

    @State private var packages: [Package] = []
    @State private var selected: Package?
    @State private var working = false
    @State private var loadError: String?

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            ZStack(alignment: .topTrailing) {
                ScrollView {
                    VStack(spacing: 20) {
                        header
                        planList
                        cta
                        footer
                    }
                    .padding(.top, 60)
                    .padding(.bottom, 30)
                }
                closeButton
            }
        }
        .task {
            Analytics.paywallShown()
            await load()
        }
    }

    // MARK: Close (Guideline 2.1(a) — dismissable payment screen)

    private var closeButton: some View {
        Button(action: {
            Analytics.paywallDismissed()
            onDismiss()
        }) {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(AscendColor.textMid)
                .padding(11)
                .background(Circle().fill(AscendColor.panel))
                .overlay(Circle().stroke(AscendColor.border, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .padding(.top, 14)
        .padding(.trailing, 16)
        .accessibilityLabel(Text("Cerrar"))
    }

    // MARK: Header

    private var header: some View {
        VStack(spacing: 10) {
            ClassAvatar(klass: klass, size: 96, glow: true).padding(.top, 4)
            Text("DESBLOQUEA LA CAMPAÑA")
                .font(.system(size: 22, weight: .bold, design: .monospaced)).tracking(1)
                .foregroundStyle(AscendColor.textHi).multilineTextAlignment(.center)
            Text("reconstruye la ciudad, un día a la vez.\nla cámara no te deja hacer trampa.")
                .font(.system(size: 12, design: .monospaced)).lineSpacing(4)
                .foregroundStyle(AscendColor.textMid).multilineTextAlignment(.center)
        }
        .padding(.horizontal, 24)
    }

    // MARK: Plans

    private var planList: some View {
        VStack(spacing: 12) {
            if packages.isEmpty && loadError == nil {
                ProgressView().tint(AscendColor.green).padding(24)
            }
            ForEach(packages, id: \.identifier) { pkg in planRow(pkg) }
            if let loadError {
                Text(loadError).font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(AscendColor.red).multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
        }
        .padding(.horizontal, 20)
    }

    private func planRow(_ pkg: Package) -> some View {
        let sel = pkg.identifier == selected?.identifier
        let p = pkg.storeProduct
        return Button {
            if selected?.identifier != pkg.identifier {
                selected = pkg
                Analytics.paywallPlanSelected(pkg)
            }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(sel ? AscendColor.green : AscendColor.border, lineWidth: 2).frame(width: 22, height: 22)
                    if sel { Circle().fill(AscendColor.green).frame(width: 12, height: 12) }
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(periodLabel(p))
                        .font(.system(size: 13, weight: .bold, design: .monospaced)).tracking(1)
                        .foregroundStyle(AscendColor.textMid)
                    // Trial disclosure — deliberately small + subordinate to the price.
                    if let trial = trialLabel(p) {
                        Text(trial).font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(AscendColor.textLow)
                    }
                }
                Spacer()
                // PRICE = the single largest, boldest element (Guideline 3.1.2(c)).
                Text(p.localizedPriceString)
                    .font(.system(size: 22, weight: .heavy, design: .monospaced))
                    .foregroundStyle(sel ? AscendColor.green : AscendColor.textHi)
            }
            .padding(.horizontal, 16).padding(.vertical, 18)
            .background(RoundedRectangle(cornerRadius: 10).fill(sel ? AscendColor.cardSelBg : AscendColor.panel))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(sel ? AscendColor.green : AscendColor.border, lineWidth: sel ? 3 : 2))
        }.buttonStyle(.plain)
    }

    private func periodLabel(_ p: StoreProduct) -> String {
        switch p.subscriptionPeriod?.unit {
        case .week:  return "SEMANAL"
        case .month: return "MENSUAL"
        case .year:  return "ANUAL"
        default:     return p.localizedTitle.uppercased()
        }
    }

    /// Small, accurate free-trial disclosure (nil when the product has no intro offer).
    private func trialLabel(_ p: StoreProduct) -> String? {
        guard let intro = p.introductoryDiscount, intro.price == 0 else { return nil }
        let n = intro.subscriptionPeriod.value
        switch intro.subscriptionPeriod.unit {
        case .day:   return "incluye \(n) días gratis"
        case .week:  return "incluye \(n * 7) días gratis"
        case .month: return n == 1 ? "incluye 1 mes gratis" : "incluye \(n) meses gratis"
        case .year:  return "incluye 1 año gratis"
        @unknown default: return "incluye prueba gratis"
        }
    }

    // MARK: CTA + footer

    private var cta: some View {
        VStack(spacing: 8) {
            ArcadePrimaryButton(title: LocalizedStringKey(working ? "..." : "DESBLOQUEAR")) {
                Task { await buy() }
            }
            .padding(.horizontal, 20)
            .disabled(working || selected == nil)
            Text(selectedHasTrial
                 ? "prueba gratis, luego se renueva. cancela cuando quieras."
                 : "se renueva automáticamente. cancela cuando quieras.")
                .font(.system(size: 10, design: .monospaced)).lineSpacing(3)
                .foregroundStyle(AscendColor.textLow).multilineTextAlignment(.center).padding(.horizontal, 30)
        }
    }

    private var footer: some View {
        VStack(spacing: 14) {
            Button { Task { await restore() } } label: {
                Text("RESTAURAR COMPRA").font(.system(size: 12, weight: .bold, design: .monospaced))
                    .tracking(2).foregroundStyle(AscendColor.cyan)
            }.buttonStyle(.plain)

            HStack(spacing: 18) {
                Link("Términos", destination: URL(string: "https://ascend-regrowth.vercel.app/#terms")!).underline()
                Link("Privacidad", destination: URL(string: "https://ascend-regrowth.vercel.app/#privacy")!).underline()
            }
            .font(.system(size: 10, design: .monospaced)).foregroundStyle(AscendColor.textLow)
        }
        .padding(.top, 4)
    }

    private var selectedHasTrial: Bool {
        guard let d = selected?.storeProduct.introductoryDiscount else { return false }
        return d.price == 0
    }

    // MARK: Actions

    private func load() async {
        do {
            let offerings = try await Purchases.shared.offerings()
            let pkgs = offerings.current?.availablePackages ?? []
            self.packages = pkgs
            self.selected = pkgs.first { $0.packageType == .annual } ?? pkgs.first
        } catch {
            self.loadError = "No se pudieron cargar los planes. Revisa tu conexión e inténtalo de nuevo."
        }
    }

    private func buy() async {
        guard let pkg = selected else { return }
        working = true
        defer { working = false }
        // The CTA commits the current selection, default included, so a buyer who
        // never tapped a row still passes the plan stage.
        Analytics.paywallPlanSelected(pkg)
        do {
            let result = try await Purchases.shared.purchase(package: pkg)
            if !result.userCancelled {
                Analytics.paywallPurchased(pkg)
                onPurchased(result.customerInfo)
            }
        } catch {
            loadError = error.localizedDescription
        }
    }

    private func restore() async {
        working = true
        defer { working = false }
        do {
            let info = try await Purchases.shared.restorePurchases()
            Analytics.paywallRestored(hadAccess: !info.entitlements.active.isEmpty || !info.activeSubscriptions.isEmpty)
            onPurchased(info)
        } catch {
            loadError = error.localizedDescription
        }
    }
}
