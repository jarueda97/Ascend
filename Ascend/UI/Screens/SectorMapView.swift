import SwiftUI

/// Sector map — "La Cuadrícula". A grid of city blocks (buildings); each cleared
/// block's windows light up green (with ✓ + stars), today's block pulses, locked
/// blocks are dim, and the boss (incursión) is a locked row at the bottom.
struct SectorMapView: View {
    @ObservedObject var game: GameState
    var onPlayToday: () -> Void = {}

    private var blocks: [LevelDef] {          // non-boss days, ascending (01…)
        game.sector.nodes.filter { !$0.bossFlag }.sorted { $0.index < $1.index }
    }
    private var boss: LevelDef? { game.sector.nodes.first { $0.bossFlag } }

    private let cols = [GridItem(.flexible(), spacing: 14),
                        GridItem(.flexible(), spacing: 14),
                        GridItem(.flexible(), spacing: 14)]

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                FakeStatusBar()
                header
                Spacer(minLength: 0)
                grid
                Spacer(minLength: 0)
                AscendTabBar(tabs: ["SECTOR", "REFUGIO", "PERFIL"], activeIndex: 0)
            }
        }
        .onAppear { AudioManager.shared.playMusic("map") }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("SECTOR \(String(format: "%02d", game.sectorIndex)) · \(String(format: "%02d", game.currentDay))/\(String(format: "%02d", game.totalDays)) MANZANAS")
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

    // MARK: Grid

    private var grid: some View {
        VStack(spacing: 14) {
            LazyVGrid(columns: cols, spacing: 14) {
                ForEach(blocks) { blockCard($0) }
            }
            if let boss { bossRow(boss) }
        }
        .padding(.horizontal, 20)
    }

    private func blockCard(_ node: LevelDef) -> some View {
        let state = game.nodeState(index: node.index)
        let active = state == .today
        let border: Color = state == .cleared ? AscendColor.greenDeep
                          : active ? AscendColor.green : AscendColor.border
        return VStack(spacing: 6) {
            windows(state: state, index: node.index)
            HStack {
                if state == .cleared {
                    Text("✓ \(String(format: "%02d", node.index))")
                        .font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(AscendColor.green)
                    Spacer()
                    Text("★★★").font(.system(size: 8)).foregroundStyle(AscendColor.amber)
                } else if active {
                    Text(String(format: "%02d", node.index))
                        .font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(AscendColor.green)
                    Spacer()
                    Text("▼ HOY").font(.system(size: 8, weight: .bold, design: .monospaced)).tracking(1).foregroundStyle(AscendColor.green)
                } else {
                    Text(String(format: "%02d", node.index))
                        .font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(AscendColor.textFaint)
                    Spacer()
                }
            }
        }
        .padding(10)
        .aspectRatio(1, contentMode: .fit)
        .background(RoundedRectangle(cornerRadius: 10).fill(active ? AscendColor.cardSelBg : AscendColor.panelDeep))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(border, lineWidth: active ? 3 : 2))
        .opacity(state == .locked ? 0.75 : 1)
        .compositingGroup().ascendHardShadow(offset: state == .locked ? 4 : 4)
        .modifier(CardPulse(active: active))
        .contentShape(Rectangle())
        .onTapGesture { if active { onPlayToday() } }
    }

    private func windows(state: GameState.NodeState, index: Int) -> some View {
        VStack(spacing: 5) {
            ForEach(0..<2, id: \.self) { row in
                HStack(spacing: 5) {
                    ForEach(0..<3, id: \.self) { c in window(state: state, index: index, i: row * 3 + c) }
                }
            }
        }
    }

    private func window(state: GameState.NodeState, index: Int, i: Int) -> some View {
        let lit: Bool
        let color: Color
        switch state {
        case .cleared: lit = (index + i) % 2 == 0; color = lit ? AscendColor.green : AscendColor.greenDeep
        case .today:   lit = i % 3 == 0; color = lit ? AscendColor.green : AscendColor.slot
        default:       lit = false; color = AscendColor.slot
        }
        return Rectangle().fill(color)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(state == .locked ? Rectangle().stroke(AscendColor.border, lineWidth: 1) : nil)
            .shadow(color: lit ? AscendColor.green.opacity(0.6) : .clear, radius: lit ? 5 : 0)
    }

    private func bossRow(_ node: LevelDef) -> some View {
        let state = game.nodeState(index: node.index)
        let active = state == .today
        return HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("▓ INCURSIÓN ▓")
                    .font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(2)
                    .foregroundStyle(active ? AscendColor.green : AscendColor.red)
                Text("\(node.story.bossName ?? "JEFE") · DÍA \(String(format: "%02d", node.index))")
                    .font(.system(size: 9, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textFaint)
            }
            Spacer()
            Text(active ? "▼ HOY" : (state == .cleared ? "★★★" : "BLOQUEADO"))
                .font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1)
                .foregroundStyle(active ? AscendColor.green : (state == .cleared ? AscendColor.amber : AscendColor.textFaint))
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.slot))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(active ? AscendColor.green : AscendColor.red, lineWidth: 3))
        .compositingGroup().ascendHardShadow(offset: 5)
        .modifier(CardPulse(active: active))
        .contentShape(Rectangle())
        .onTapGesture { if active { onPlayToday() } }
    }
}

/// Pulsing border for the active card.
private struct CardPulse: ViewModifier {
    let active: Bool
    @State private var on = false
    func body(content: Content) -> some View {
        content
            .overlay(active
                ? RoundedRectangle(cornerRadius: 10).stroke(AscendColor.green.opacity(on ? 0.15 : 0.85), lineWidth: 3)
                : nil)
            .onAppear { if active { withAnimation(.easeInOut(duration: 1.0).repeatForever()) { on = true } } }
    }
}

#Preview {
    SectorMapView(game: GameState()).preferredColorScheme(.dark)
}
