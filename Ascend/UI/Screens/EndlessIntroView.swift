import SwiftUI

/// LA HORDA — gate + briefing for the endless run. One run per day: if today's
/// run is already spent, this screen shows the best score + leaderboard instead
/// of the start button.
struct EndlessIntroView: View {
    @ObservedObject var game: GameState
    var onStart: () -> Void = {}
    var onBack: () -> Void = {}

    @State private var showBoard = false

    private var locked: Bool { game.endlessPlayedToday }

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            ZStack {
                Color.clear
                    .overlay(Image("horda_intro").resizable().scaledToFill())
                    .clipped()
                    .overlay(AscendColor.screen.opacity(0.62))
                    .ignoresSafeArea()

            VStack(spacing: 0) {
                FakeStatusBar()

                VStack(spacing: 8) {
                    Text("∞ MODO INFINITO ∞")
                        .font(.system(size: 11, design: .monospaced)).tracking(3)
                        .foregroundStyle(AscendColor.textMid)
                    Text("LA HORDA")
                        .font(.system(size: 40, weight: .bold, design: .monospaced)).tracking(4)
                        .foregroundStyle(AscendColor.red)
                        .shadow(color: AscendColor.red.opacity(0.9), radius: 14)
                }
                .padding(.top, 40)

                ClassAvatar(klass: game.klass, size: 96, glow: true).padding(.top, 18)

                // Rules
                VStack(alignment: .leading, spacing: 12) {
                    ruleRow("▸", "OLEADAS SIN FIN · CADA VEZ MÁS DURAS")
                    ruleRow("▸", "1 REP VERIFICADA = 1 PUNTO")
                    ruleRow("▸", "RETÍRATE CUANDO NO PUEDAS MÁS")
                    ruleRow("▸", "SOLO 1 INTENTO POR DÍA")
                }
                .padding(.horizontal, 18).padding(.vertical, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
                .compositingGroup().ascendHardShadow(offset: 5)
                .padding(.horizontal, 24).padding(.top, 24)

                // Best score
                HStack(spacing: 12) {
                    gainTile("TU RÉCORD", String(format: "%03d", game.endlessBest), AscendColor.amber)
                    gainTile("HOY", locked ? String(localized: "USADO") : String(localized: "LISTO"),
                             locked ? AscendColor.red : AscendColor.green)
                }
                .padding(.horizontal, 24).padding(.top, 14)

                Spacer(minLength: 12)

                VStack(spacing: 12) {
                    if locked {
                        Text("YA LUCHASTE HOY · VUELVE MAÑANA")
                            .font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2)
                            .foregroundStyle(AscendColor.amber)
                    } else {
                        ArcadePrimaryButton(title: "ENFRENTAR LA HORDA ►", action: onStart)
                    }
                    Button { showBoard = true } label: {
                        Text("CLASIFICACIÓN 🏆")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .tracking(4).foregroundStyle(AscendColor.cyan)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panelDeep))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.cyan, lineWidth: 2))
                            .compositingGroup().ascendHardShadow(offset: 4)
                    }.buttonStyle(.plain)
                    Button(action: onBack) {
                        Text("volver al mapa").font(.system(size: 11, design: .monospaced))
                            .tracking(2).foregroundStyle(AscendColor.textLow)
                    }.buttonStyle(.plain)
                }
                .padding(.horizontal, 24).padding(.bottom, 26)
            }
            }
        }
        .sheet(isPresented: $showBoard) {
            HordaBoardView(game: game) { showBoard = false }
        }
    }

    private func ruleRow(_ bullet: String, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(bullet).font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(AscendColor.red)
            Text(text).font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(1)
                .foregroundStyle(AscendColor.textHi)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func gainTile(_ l: LocalizedStringKey, _ v: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(l).font(.system(size: 9, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textLow)
            Text(v).font(.system(size: 22, weight: .bold, design: .monospaced)).foregroundStyle(c)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panelDeep))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
        .compositingGroup().ascendHardShadow(offset: 4)
    }
}

#Preview { EndlessIntroView(game: GameState()).preferredColorScheme(.dark) }
