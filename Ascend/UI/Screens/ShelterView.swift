import SwiftUI

/// Refugio — the settlement you're rebuilding. Facilities light up as you clear
/// days; survivors accumulate. The home-base payoff of your reps.
struct ShelterView: View {
    @ObservedObject var game: GameState
    var onTab: (Int) -> Void = { _ in }

    private struct Facility { let name: String; let unlockDay: Int; let accent: Color }
    private let facilities: [Facility] = [
        .init(name: "EL MURO", unlockDay: 1, accent: AscendColor.green),
        .init(name: "GENERADOR", unlockDay: 3, accent: AscendColor.amber),
        .init(name: "POZO DE AGUA", unlockDay: 5, accent: AscendColor.cyan),
        .init(name: "ENFERMERÍA", unlockDay: 7, accent: AscendColor.red),
        .init(name: "TORRE DE VIGÍA", unlockDay: 9, accent: AscendColor.violet),
    ]

    private var daysCleared: Int { max(0, game.currentDay - 1) }

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                FakeStatusBar()
                header
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        skyline
                        survivorsPanel
                        facilityList
                    }
                    .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 20)
                }
                AscendTabBar(tabs: ["SECTOR", "REFUGIO", "PERFIL"], activeIndex: 1, onTap: onTab)
            }
        }
        .onAppear { AudioManager.shared.playMusic("map") }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("TU HOGAR").font(.system(size: 10, design: .monospaced)).tracking(3).foregroundStyle(AscendColor.green)
                Text("REFUGIO").font(.system(size: 24, weight: .bold, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textHi)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 1) {
                Text("\(String(format: "%03d", game.survivors))").font(.system(size: 22, weight: .bold, design: .monospaced)).foregroundStyle(AscendColor.green)
                Text("SUPERVIVIENTES").font(.system(size: 8, design: .monospaced)).tracking(1).foregroundStyle(AscendColor.textLow)
            }
        }
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 4)
    }

    // Skyline of facility buildings, built ones lit.
    private var skyline: some View {
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(Array(facilities.enumerated()), id: \.offset) { i, f in
                building(built: daysCleared >= f.unlockDay, accent: f.accent, height: 70 + CGFloat((i % 3) * 26))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 14).padding(.bottom, 10)
        .overlay(Rectangle().fill(AscendColor.border).frame(height: 3), alignment: .bottom)  // ground
    }

    private func building(built: Bool, accent: Color, height: CGFloat) -> some View {
        VStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 3) {
                    ForEach(0..<2, id: \.self) { col in
                        Rectangle()
                            .fill(built ? (((row + col) % 2 == 0) ? accent : accent.opacity(0.4)) : AscendColor.slot)
                            .frame(height: 8)
                            .shadow(color: built ? accent.opacity(0.6) : .clear, radius: built ? 4 : 0)
                    }
                }
            }
        }
        .padding(6)
        .frame(width: 52, height: height, alignment: .bottom)
        .background(RoundedRectangle(cornerRadius: 6).fill(AscendColor.panelDeep))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(built ? accent : AscendColor.border, lineWidth: 2))
        .opacity(built ? 1 : 0.6)
        .compositingGroup().ascendHardShadow(offset: 3)
    }

    private var survivorsPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("POBLACIÓN").font(.system(size: 9, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textLow)
            HStack(spacing: 5) {
                ForEach(0..<12, id: \.self) { i in
                    Image(systemName: "person.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(i < min(12, game.survivors) ? AscendColor.green : AscendColor.slot)
                }
            }
            Text("cada nivel que superas rescata supervivientes.")
                .font(.system(size: 10, design: .monospaced)).foregroundStyle(AscendColor.textMid)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.border, lineWidth: 2))
    }

    private var facilityList: some View {
        VStack(spacing: 10) {
            ForEach(Array(facilities.enumerated()), id: \.offset) { _, f in
                let built = daysCleared >= f.unlockDay
                HStack {
                    Circle().fill(built ? f.accent : AscendColor.slot).frame(width: 10, height: 10)
                        .shadow(color: built ? f.accent : .clear, radius: 4)
                    Text(LocalizedStringKey(f.name)).font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(1)
                        .foregroundStyle(built ? AscendColor.textHi : AscendColor.textLow)
                    Spacer()
                    Text(built ? "CONSTRUIDO" : "DÍA \(String(format: "%02d", f.unlockDay))")
                        .font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1)
                        .foregroundStyle(built ? f.accent : AscendColor.textFaint)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.panel))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(built ? f.accent.opacity(0.6) : AscendColor.border, lineWidth: 2))
                .compositingGroup().ascendHardShadow(offset: 3)
            }
        }
    }
}

#Preview { ShelterView(game: GameState()).preferredColorScheme(.dark) }
