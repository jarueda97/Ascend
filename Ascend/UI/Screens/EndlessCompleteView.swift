import SwiftUI

/// LA HORDA — run over. Final score, record, waves survived, leaderboard.
struct EndlessCompleteView: View {
    @ObservedObject var game: GameState
    var score: Int
    var waves: Int
    var isRecord: Bool
    var onMap: () -> Void = {}

    @State private var showBoard = false
    @ObservedObject private var board = HordaBoard.shared

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            ZStack {
                Color.clear
                    .overlay(Image("horda_over").resizable().scaledToFill())
                    .clipped()
                    .overlay(AscendColor.screen.opacity(0.62))
                    .ignoresSafeArea()

            VStack(spacing: 0) {
                FakeStatusBar()

                VStack(spacing: 8) {
                    Text("∞ LA HORDA ∞")
                        .font(.system(size: 11, design: .monospaced)).tracking(3)
                        .foregroundStyle(AscendColor.textMid)
                    Text(isRecord ? "¡NUEVO RÉCORD!" : "RETIRADA")
                        .font(.system(size: isRecord ? 34 : 40, weight: .bold, design: .monospaced)).tracking(3)
                        .foregroundStyle(isRecord ? AscendColor.amber : AscendColor.red)
                        .shadow(color: (isRecord ? AscendColor.amber : AscendColor.red).opacity(0.9), radius: 14)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)

                ClassAvatar(klass: game.klass, size: 96, glow: true).padding(.top, 16)

                // Final score
                VStack(spacing: 2) {
                    Text("PUNTUACIÓN").font(.system(size: 10, design: .monospaced)).tracking(3)
                        .foregroundStyle(AscendColor.textLow)
                    Text(String(format: "%03d", score))
                        .font(.system(size: 56, weight: .black, design: .monospaced))
                        .foregroundStyle(AscendColor.amber)
                        .shadow(color: AscendColor.amber.opacity(0.7), radius: 12)
                }
                .padding(.top, 18)

                // Stats
                VStack(spacing: 12) {
                    statRow("OLEADAS", String(format: "%02d", waves))
                    statRow("TU RÉCORD", String(format: "%03d", game.endlessBest))
                    statRow("XP GANADA", "+\(min(300, score))")
                }
                .padding(.horizontal, 18).padding(.vertical, 16)
                .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
                .compositingGroup().ascendHardShadow(offset: 5)
                .padding(.horizontal, 24).padding(.top, 22)

                if board.lastSubmitOK {
                    Text("PUNTUACIÓN ENVIADA A LA CLASIFICACIÓN")
                        .font(.system(size: 9, design: .monospaced)).tracking(2)
                        .foregroundStyle(AscendColor.green)
                        .padding(.top, 12)
                }

                Spacer(minLength: 12)

                VStack(spacing: 12) {
                    Button { showBoard = true } label: {
                        Text("CLASIFICACIÓN 🏆")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .tracking(4).foregroundStyle(AscendColor.ink)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.cyan))
                            .compositingGroup().ascendHardShadow(offset: 4)
                    }.buttonStyle(.plain)
                    Button(action: onMap) {
                        Text("volver al mapa").font(.system(size: 11, design: .monospaced))
                            .tracking(2).foregroundStyle(AscendColor.textLow)
                    }.buttonStyle(.plain)
                }
                .padding(.horizontal, 24).padding(.bottom, 26)
            }
            }
        }
        .onAppear {
            if isRecord { AudioManager.shared.sfx("fanfare", orElse: "clear") }
            else { AudioManager.shared.sfx("clear") }
        }
        .sheet(isPresented: $showBoard) {
            HordaBoardView(game: game) { showBoard = false }
        }
    }

    private func statRow(_ l: LocalizedStringKey, _ v: String) -> some View {
        HStack {
            Text(l).font(.system(size: 12, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textMid)
            Spacer()
            Text(v).font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundStyle(AscendColor.green)
        }
    }
}

#Preview {
    EndlessCompleteView(game: GameState(), score: 87, waves: 7, isRecord: true)
        .preferredColorScheme(.dark)
}
