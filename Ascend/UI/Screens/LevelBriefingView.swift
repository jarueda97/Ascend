import SwiftUI

/// Level briefing — today's challenge, star thresholds, referee note, reward.
struct LevelBriefingView: View {
    @ObservedObject var game: GameState
    var onStart: () -> Void = {}
    var onBack: () -> Void = {}

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(alignment: .leading, spacing: 0) {
                FakeStatusBar()

                Button(action: onBack) {
                    Text("◄ MAPA").font(.system(size: 12, weight: .regular, design: .monospaced))
                        .tracking(2).foregroundStyle(AscendColor.textLow)
                }
                .buttonStyle(.plain).padding(.horizontal, 20).padding(.top, 6)

                VStack(alignment: .leading, spacing: 2) {
                    Text("SECTOR \(String(format: "%02d", game.sectorIndex)) · \(game.sectorName)")
                        .font(.system(size: 10, design: .monospaced)).tracking(3)
                        .foregroundStyle(AscendColor.green)
                    Text("DÍA \(String(format: "%02d", game.currentDay))")
                        .font(.system(size: 38, weight: .bold, design: .monospaced))
                        .tracking(2).foregroundStyle(AscendColor.textHi)
                }
                .padding(.horizontal, 20).padding(.top, 18)

                // Challenge card — the day's circuit
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("RETO DE HOY:").font(.system(size: 10, design: .monospaced))
                            .tracking(3).foregroundStyle(AscendColor.textLow)
                        Spacer()
                        Text("\(game.todaySetCount) SETS · \(game.todayTotalReps) REPS")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .tracking(1).foregroundStyle(AscendColor.amber)
                    }
                    ForEach(Array(game.todayMovements.enumerated()), id: \.offset) { i, m in
                        challengeLine(String(format: "%02d", m.targetReps ?? m.holdSeconds ?? 0),
                                      GameState.label(for: m.exercise), set: i + 1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.green, lineWidth: 2))
                .compositingGroup().ascendHardShadow(offset: 6)
                .padding(.horizontal, 20).padding(.top, 18)

                // Stars
                VStack(alignment: .leading, spacing: 10) {
                    starThreshold("★", "completa el reto")
                    starThreshold("★★", "en menos de 04:00")
                    starThreshold("★★★", "sin pausas de +10s")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panelDeep))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
                .compositingGroup().ascendHardShadow(offset: 4)
                .padding(.horizontal, 20).padding(.top, 14)

                // Referee note
                HStack(alignment: .top, spacing: 10) {
                    RoundedRectangle(cornerRadius: 2).fill(AscendColor.red)
                        .frame(width: 10, height: 10).padding(.top, 3)
                    Text("la cámara es el árbitro. colócala a 2m y que se vea tu cuerpo completo.")
                        .font(.system(size: 11, design: .monospaced)).lineSpacing(6)
                        .foregroundStyle(AscendColor.textMid)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(style: .init(lineWidth: 2, dash: [4, 4])).foregroundStyle(AscendColor.border))
                .padding(.horizontal, 20).padding(.top, 14)

                Text("RECOMPENSA: +150 XP · RACHA +1")
                    .font(.system(size: 12, design: .monospaced)).tracking(2)
                    .foregroundStyle(AscendColor.cyan)
                    .padding(.horizontal, 20).padding(.top, 14)

                Spacer(minLength: 12)

                VStack(spacing: 12) {
                    ArcadePrimaryButton(title: "EMPEZAR ►", action: onStart)
                    Text("hoy no puedo — congelar racha (1)")
                        .font(.system(size: 11, design: .monospaced)).tracking(2)
                        .foregroundStyle(AscendColor.textLow)
                }
                .padding(.horizontal, 20).padding(.bottom, 26)
            }
        }
    }

    private func challengeLine(_ num: String, _ label: String, set: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(set)").font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(AscendColor.textLow).frame(width: 14)
            Text(num).font(.system(size: 34, weight: .bold, design: .monospaced))
                .foregroundStyle(AscendColor.green)
                .shadow(color: AscendColor.green.opacity(0.8), radius: 10)
            Text(label).font(.system(size: 14, weight: .bold, design: .monospaced))
                .tracking(2).foregroundStyle(AscendColor.textHi)
        }
    }

    private func starThreshold(_ stars: String, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: 12) {
            Text(stars).font(.system(size: 14)).foregroundStyle(AscendColor.amber)
                .frame(width: 64, alignment: .leading)
            Text(text).font(.system(size: 12, design: .monospaced)).foregroundStyle(AscendColor.textMid)
        }
    }
}

#Preview { LevelBriefingView(game: GameState()).preferredColorScheme(.dark) }
