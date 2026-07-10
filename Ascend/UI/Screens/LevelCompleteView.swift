import SwiftUI

/// Level complete — ¡SUPERADO!, stars, stats, gains, next/share.
struct LevelCompleteView: View {
    @ObservedObject var game: GameState
    var stars: Int = 3
    var reps: Int
    var target: Int
    var onNext: () -> Void = {}
    var onShare: () -> Void = {}
    var onMap: () -> Void = {}

    @State private var showShare = false

    var body: some View {
        content
            .onAppear {
                if game.sectorCleared {
                    AudioManager.shared.playMusic("victory", volume: 0.5)
                    AudioManager.shared.sfx("fanfare", orElse: "clear")
                } else { AudioManager.shared.sfx("clear") }
            }
            .sheet(isPresented: $showShare) {
                ShareView(game: game, stars: stars, reps: reps)
            }
    }

    private var content: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                FakeStatusBar()

                VStack(spacing: 8) {
                    Text("SECTOR \(String(format: "%02d", game.sectorIndex)) · DÍA \(String(format: "%02d", max(1, min(game.currentDay - 1, game.totalDays))))")
                        .font(.system(size: 11, design: .monospaced)).tracking(3)
                        .foregroundStyle(AscendColor.textMid)
                    Text(game.sectorCleared ? "¡SECTOR SUPERADO!" : "¡SUPERADO!")
                        .font(.system(size: game.sectorCleared ? 32 : 40, weight: .bold, design: .monospaced)).tracking(3)
                        .foregroundStyle(AscendColor.green)
                        .shadow(color: AscendColor.green.opacity(0.9), radius: 14)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)

                ClassAvatar(klass: game.klass, size: 96, glow: true).padding(.top, 16)

                StarRow(earned: stars).padding(.top, 14)

                // Stats
                VStack(spacing: 12) {
                    statRow("REPS", "\(String(format: "%03d", reps)) / \(String(format: "%03d", target))")
                    statRow("TIEMPO", "03:12")
                    statRow("FORMA OK", "097%")
                }
                .padding(.horizontal, 18).padding(.vertical, 16)
                .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
                .compositingGroup().ascendHardShadow(offset: 5)
                .padding(.horizontal, 24).padding(.top, 30)

                // Gains
                HStack(spacing: 12) {
                    gainTile("GANASTE", "+150 XP", AscendColor.cyan)
                    gainTile("RACHA", String(format: "%03d", game.currentStreak), AscendColor.amber)
                }
                .padding(.horizontal, 24).padding(.top, 14)

                Spacer(minLength: 12)

                VStack(spacing: 12) {
                    ArcadePrimaryButton(title: (game.sectorCleared && game.hasNextSector) ? "SIGUIENTE SECTOR ►" : "SIGUIENTE ►", action: onNext)
                    Button { showShare = true } label: {
                        Text("COMPARTIR").font(.system(size: 14, weight: .bold, design: .monospaced))
                            .tracking(4).foregroundStyle(AscendColor.cyan)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 10).fill(.clear))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.cyan, lineWidth: 2))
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

    private func statRow(_ l: LocalizedStringKey, _ v: String) -> some View {
        HStack {
            Text(l).font(.system(size: 12, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textMid)
            Spacer()
            Text(v).font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundStyle(AscendColor.green)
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

#Preview { LevelCompleteView(game: GameState(), stars: 3, reps: 40, target: 40).preferredColorScheme(.dark) }
