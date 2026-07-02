import SwiftUI

/// Sector map — "La Torre". You climb the tower floor by floor: P01 at the bottom
/// (cleared), today's floor pulses, locked floors above, the boss on the rooftop.
/// Each floor is a row of lit "windows"; cleared floors show earned stars.
struct SectorMapView: View {
    @ObservedObject var game: GameState
    var onPlayToday: () -> Void = {}

    private var floors: [LevelDef] {          // non-boss days, highest first (top of tower)
        game.sector.nodes.filter { !$0.bossFlag }.sorted { $0.index > $1.index }
    }
    private var boss: LevelDef? { game.sector.nodes.first { $0.bossFlag } }

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                FakeStatusBar()
                header
                tower
                AscendTabBar(tabs: ["SECTOR", "REFUGIO", "PERFIL"], activeIndex: 0)
            }
        }
        .onAppear { AudioManager.shared.playMusic("map") }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("SECTOR \(String(format: "%02d", game.sectorIndex)) · PISO \(String(format: "%02d", game.currentDay))/\(String(format: "%02d", game.totalDays))")
                    .font(.system(size: 10, weight: .regular, design: .monospaced))
                    .tracking(3).foregroundStyle(AscendColor.green)
                Text(game.sectorName)
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .tracking(2).foregroundStyle(AscendColor.textHi)
            }
            Spacer()
            HStack(spacing: 8) {
                miniStat("RACHA", String(format: "%03d", game.streak), AscendColor.amber)
                miniStat("SUPERV.", String(format: "%03d", game.survivors), AscendColor.green)
            }
        }
        .padding(.horizontal, 16).padding(.top, 8)
    }

    private func miniStat(_ label: LocalizedStringKey, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 1) {
            Text(label).font(.system(size: 8, design: .monospaced)).tracking(1).foregroundStyle(AscendColor.textLow)
            Text(value).font(.system(size: 14, weight: .bold, design: .monospaced)).foregroundStyle(color)
        }
        .padding(.horizontal, 9).padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.border, lineWidth: 2))
        .compositingGroup().ascendHardShadow(offset: 3)
    }

    // MARK: Tower

    private var tower: some View {
        // Bottom-aligned: the tower rises from the ground, boss on the rooftop.
        // Scrolls if a sector has too many floors to fit.
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                if let boss { roof(boss) }
                VStack(spacing: 0) {
                    ForEach(Array(floors.enumerated()), id: \.element.id) { i, node in
                        floorRow(node)
                        if i < floors.count - 1 {
                            Rectangle().fill(AscendColor.border.opacity(0.5)).frame(height: 2)
                        }
                    }
                }
                .background(AscendColor.panelDeep)
                .overlay(Rectangle().stroke(AscendColor.border, lineWidth: 3))
                Rectangle().fill(AscendColor.slot).frame(height: 12)
                    .overlay(Rectangle().fill(AscendColor.border).frame(height: 2), alignment: .top)
            }
            .frame(minHeight: 560)   // lets short towers bottom-align
            .padding(.horizontal, 40).padding(.top, 6).padding(.bottom, 8)
        }
    }

    private func roof(_ node: LevelDef) -> some View {
        let state = game.nodeState(index: node.index)
        let active = state == .today
        return VStack(spacing: 2) {
            Text("▓ INCURSIÓN ▓")
                .font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2)
                .foregroundStyle(active ? AscendColor.green : AscendColor.red)
            Text("AZOTEA · PISO \(String(format: "%02d", node.index))")
                .font(.system(size: 9, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textFaint)
        }
        .frame(maxWidth: .infinity).padding(12)
        .background(UnevenRoundedRectangle(topLeadingRadius: 10, topTrailingRadius: 10).fill(AscendColor.slot))
        .overlay(UnevenRoundedRectangle(topLeadingRadius: 10, topTrailingRadius: 10)
            .stroke(active ? AscendColor.green : AscendColor.red, lineWidth: 3))
        .modifier(ConditionalPulse(active: active))
        .contentShape(Rectangle())
        .onTapGesture { if active { onPlayToday() } }
        .id(node.index)
    }

    private func floorRow(_ node: LevelDef) -> some View {
        let state = game.nodeState(index: node.index)
        let active = state == .today
        return HStack(spacing: 10) {
            Text("P\(String(format: "%02d", node.index))")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(state == .locked ? AscendColor.textFaint : AscendColor.ink)
                .frame(width: 38, height: 20)
                .background(RoundedRectangle(cornerRadius: 4)
                    .fill(state == .locked ? Color.clear : (active ? AscendColor.green : AscendColor.greenDeep)))

            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { col in window(state: state, index: node.index, col: col) }
            }

            indicator(state)
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(active ? AscendColor.cardSelBg : Color.clear)
        .modifier(ConditionalPulse(active: active))
        .contentShape(Rectangle())
        .onTapGesture { if active { onPlayToday() } }
        .id(node.index)
    }

    @ViewBuilder
    private func indicator(_ state: GameState.NodeState) -> some View {
        switch state {
        case .today:   Text("▼ HOY").font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1).foregroundStyle(AscendColor.green)
        case .cleared: Text("★★★").font(.system(size: 9)).foregroundStyle(AscendColor.amber)
        default:       Text("···").font(.system(size: 10, design: .monospaced)).foregroundStyle(AscendColor.textFaint)
        }
    }

    private func window(state: GameState.NodeState, index: Int, col: Int) -> some View {
        let color: Color
        let lit: Bool
        switch state {
        case .cleared: lit = (index + col) % 2 == 0; color = lit ? AscendColor.green : AscendColor.greenDeep
        case .today:   lit = col < 2; color = lit ? AscendColor.green : AscendColor.slot
        default:       lit = false; color = AscendColor.slot
        }
        return Rectangle().fill(color)
            .frame(height: 18)
            .overlay(state == .locked ? Rectangle().stroke(AscendColor.border, lineWidth: 1) : nil)
            .shadow(color: lit ? AscendColor.green.opacity(0.6) : .clear, radius: lit ? 6 : 0)
    }
}

/// Pulsing green border for the active floor.
private struct ConditionalPulse: ViewModifier {
    let active: Bool
    @State private var on = false
    func body(content: Content) -> some View {
        content
            .overlay(active
                ? Rectangle().stroke(AscendColor.green.opacity(on ? 0.2 : 0.9), lineWidth: 3)
                : nil)
            .onAppear { if active { withAnimation(.easeInOut(duration: 1.0).repeatForever()) { on = true } } }
    }
}

#Preview {
    SectorMapView(game: GameState()).preferredColorScheme(.dark)
}
