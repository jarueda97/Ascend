import SwiftUI

/// The "brag card" — a shareable summary of a cleared level. Designed at 360×450
/// pt so ImageRenderer at scale 3 exports a 1080×1350 image.
struct BragCard: View {
    let klass: AscendClass
    let level: Int
    let stars: Int
    let reps: Int
    let time: String
    let streak: Int
    let day: Int

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                (Text("ASCEND").foregroundColor(AscendColor.textHi)
                    + Text("▲").foregroundColor(AscendColor.green))
                    .font(.system(size: 15, weight: .bold, design: .monospaced)).tracking(4)
                Spacer()
                HStack(spacing: 5) {
                    Text("✓").font(.system(size: 9)).foregroundStyle(AscendColor.green)
                    Text("VERIFICADO POR CÁMARA").font(.system(size: 8, weight: .bold, design: .monospaced)).tracking(1)
                        .foregroundStyle(AscendColor.greenDeep)
                }
                .padding(.horizontal, 7).padding(.vertical, 3)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(AscendColor.greenDeep, lineWidth: 2))
            }

            VStack(spacing: 6) {
                Text("SECTOR 01 · NIVEL \(String(format: "%02d", day))")
                    .font(.system(size: 10, design: .monospaced)).tracking(3).foregroundStyle(AscendColor.textMid)
                Text("¡SUPERADO!")
                    .font(.system(size: 30, weight: .bold, design: .monospaced)).tracking(2)
                    .foregroundStyle(AscendColor.green).shadow(color: AscendColor.green.opacity(0.9), radius: 14)
                Text(String(repeating: "★", count: max(1, stars)))
                    .font(.system(size: 26)).tracking(6).foregroundStyle(AscendColor.amber)
            }
            .padding(.top, 26)

            HStack(spacing: 10) {
                bragStat(String(format: "%03d", reps), "REPS", AscendColor.green)
                bragStat(time, "TIEMPO", AscendColor.green)
                bragStat(String(format: "%03d", streak), "RACHA", AscendColor.amber)
            }
            .padding(.top, 16)

            Spacer()

            HStack {
                HStack(spacing: 7) {
                    ClassEmblem(klass: klass, size: 14)
                    Text("\(klass.name) · NV \(String(format: "%02d", level))")
                        .font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1).foregroundStyle(AscendColor.textMid)
                }
                Spacer()
                Text("el rebrote · día \(String(format: "%03d", streak))")
                    .font(.system(size: 9, design: .monospaced)).tracking(1).foregroundStyle(AscendColor.textFaint)
            }
            .padding(.top, 12)
            .overlay(Rectangle().fill(AscendColor.border).frame(height: 2), alignment: .top)
        }
        .padding(20)
        .frame(width: 360, height: 450)
        .background(AscendColor.ink)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.green, lineWidth: 3))
        .overlay(Scanlines().opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func bragStat(_ v: String, _ l: LocalizedStringKey, _ c: Color) -> some View {
        VStack(spacing: 2) {
            Text(v).font(.system(size: 16, weight: .bold, design: .monospaced)).foregroundStyle(c)
            Text(l).font(.system(size: 8, design: .monospaced)).tracking(1).foregroundStyle(AscendColor.textLow)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.border, lineWidth: 2))
    }
}

/// Share sheet: the brag card + destinations + system share of the rendered image.
struct ShareView: View {
    @ObservedObject var game: GameState
    var stars: Int
    var reps: Int
    var time: String = "03:12"
    @Environment(\.dismiss) private var dismiss

    @State private var shareImage: Image?

    private var card: BragCard {
        BragCard(klass: game.klass, level: game.level, stars: stars, reps: reps,
                 time: time, streak: game.streak, day: max(1, game.currentDay - 1))
    }

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                FakeStatusBar()
                HStack {
                    Button { dismiss() } label: {
                        Text("✕ CERRAR").font(.system(size: 12, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textLow)
                    }.buttonStyle(.plain)
                    Spacer()
                    Text("COMPARTIR").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(3).foregroundStyle(AscendColor.textMid)
                    Spacer()
                    Text("✕ CERRAR").font(.system(size: 12, design: .monospaced)).opacity(0)
                }
                .padding(.horizontal, 20).padding(.top, 4)

                Spacer()
                card.scaleEffect(0.82).frame(height: 380)
                    .compositingGroup().ascendHardShadow(offset: 7)
                Text("la tarjeta se genera como imagen 1080×1350")
                    .font(.system(size: 10, design: .monospaced)).tracking(1).foregroundStyle(AscendColor.textLow)
                    .padding(.top, 10)
                Spacer()

                if let shareImage {
                    ShareLink(item: shareImage, preview: SharePreview("Ascend", image: shareImage)) {
                        Text("COMPARTIR ►")
                            .font(.system(size: 18, weight: .bold, design: .monospaced)).tracking(4)
                            .foregroundStyle(AscendColor.ink).frame(maxWidth: .infinity).padding(.vertical, 18)
                            .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.green))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.greenDeep, lineWidth: 3))
                            .compositingGroup().ascendHardShadow(offset: 6)
                    }
                    .padding(.horizontal, 20)
                }
                Text("reta a un amigo — duelo de sector")
                    .font(.system(size: 11, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textLow)
                    .padding(.top, 12).padding(.bottom, 24)
            }
        }
        .task { renderCard() }
    }

    @MainActor private func renderCard() {
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        if let ui = renderer.uiImage { shareImage = Image(uiImage: ui) }
    }
}

#Preview { ShareView(game: GameState(), stars: 3, reps: 40).preferredColorScheme(.dark) }
