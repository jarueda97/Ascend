import SwiftUI

/// 05 · Mapa del sector — the hero screen. Winding path of nodes over a ruined
/// skyline; cleared nodes filled, today's node pulses, rest locked, boss at top.
struct SectorMapView: View {
    @ObservedObject var game: GameState
    var onPlayToday: () -> Void = {}

    // Node layout in the mockup's 390×520 coordinate space (center points),
    // one per day (index). Kind is derived from live progress at render time.
    private struct Node { let x, y: CGFloat; let index: Int }

    private let nodes: [Node] = [
        .init(x: 68,  y: 468, index: 1),
        .init(x: 182, y: 442, index: 2),
        .init(x: 300, y: 412, index: 3),
        .init(x: 250, y: 330, index: 4),
        .init(x: 115, y: 300, index: 5),
        .init(x: 85,  y: 205, index: 6),
        .init(x: 215, y: 185, index: 7),
        .init(x: 315, y: 140, index: 8),
        .init(x: 190, y: 70,  index: 9),
    ]
    private var fullPath: [CGPoint] { nodes.map { CGPoint(x: $0.x, y: $0.y) } }
    /// Green path connects cleared nodes and reaches today's node.
    private var clearedPath: [CGPoint] {
        let count = min(max(game.currentDay, 1), nodes.count)   // through today
        return Array(fullPath.prefix(count))
    }

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                FakeStatusBar()

                HStack(spacing: 10) {
                    StatTile(label: "RACHA", value: String(format: "%03d", game.streak), valueColor: AscendColor.amber)
                    StatTile(label: "XP", value: String(format: "%05d", game.xp), valueColor: AscendColor.cyan)
                    StatTile(label: "SUPERV.", value: String(format: "%03d", game.survivors), valueColor: AscendColor.green)
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 4)

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SECTOR \(String(format: "%02d", game.sectorIndex)) · \(String(format: "%02d", game.currentDay))/\(String(format: "%02d", game.totalDays)) DÍAS")
                            .font(.system(size: 10, weight: .regular, design: .monospaced))
                            .tracking(3).foregroundStyle(AscendColor.green)
                        Text(game.sectorName)
                            .font(.system(size: 26, weight: .bold, design: .monospaced))
                            .tracking(2).foregroundStyle(AscendColor.textHi)
                    }
                    Spacer()
                    CrestChip(klass: game.klass)
                }
                .padding(.horizontal, 16).padding(.top, 10)

                mapRegion

                AscendTabBar(tabs: ["SECTOR", "REFUGIO", "PERFIL"], activeIndex: 0)
            }
        }
        .onAppear { AudioManager.shared.playMusic("map") }
    }

    private var mapRegion: some View {
        GeometryReader { geo in
            mapContent(size: geo.size)
        }
        .padding(.top, 6)
    }

    private func scale(_ p: CGPoint, _ size: CGSize) -> CGPoint {
        CGPoint(x: p.x * size.width / 390, y: p.y * size.height / 520)
    }

    private func mapContent(size: CGSize) -> some View {
        ZStack {
            Canvas { ctx, _ in
                ctx.stroke(poly(fullPath.map { scale($0, size) }), with: .color(AscendColor.border),
                           style: .init(lineWidth: 4, dash: [7, 7]))
                ctx.stroke(poly(clearedPath.map { scale($0, size) }), with: .color(AscendColor.greenDeep),
                           style: .init(lineWidth: 4, dash: [7, 7]))
            }
            ForEach(Array(nodes.enumerated()), id: \.offset) { _, n in
                nodeView(n).position(scale(CGPoint(x: n.x, y: n.y), size))
            }
        }
    }

    private func poly(_ pts: [CGPoint]) -> Path {
        var p = Path()
        guard let first = pts.first else { return p }
        p.move(to: first); pts.dropFirst().forEach { p.addLine(to: $0) }
        return p
    }

    @ViewBuilder
    private func nodeView(_ n: Node) -> some View {
        let label = String(format: "%02d", n.index)
        switch game.nodeState(index: n.index) {
        case .cleared:
            nodeBox(size: 60, fill: AscendColor.greenDeep, border: AscendColor.green, borderW: 2) {
                VStack(spacing: 0) {
                    Text("✓").font(.system(size: 18, weight: .bold))
                    Text(label).font(.system(size: 10, weight: .bold, design: .monospaced))
                }.foregroundStyle(AscendColor.ink)
            }
        case .today:
            ZStack {
                nodeBox(size: 64, fill: AscendColor.green, border: AscendColor.greenDeep, borderW: 2) {
                    VStack(spacing: 0) {
                        Text(label).font(.system(size: 20, weight: .bold, design: .monospaced))
                        Text("DÍA").font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1)
                    }.foregroundStyle(AscendColor.ink)
                }
                .modifier(PulseRing())
                .onTapGesture(perform: onPlayToday)

                Text("▼ HOY")
                    .font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(2)
                    .foregroundStyle(AscendColor.ink)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 6).fill(AscendColor.green))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(AscendColor.ink, lineWidth: 2))
                    .compositingGroup()
                    .ascendHardShadow(offset: 3)
                    .offset(y: -64)
                    .zIndex(2)
            }
        case .locked:
            nodeBox(size: 60, fill: AscendColor.slot, border: AscendColor.border, borderW: 2) {
                Text(label).font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(AscendColor.textFaint)
            }
        case .boss:
            nodeBox(size: 84, fill: AscendColor.slot, border: AscendColor.red, borderW: 3) {
                VStack(spacing: 2) {
                    Text("▓ INCURSIÓN ▓").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1)
                        .foregroundStyle(AscendColor.red)
                    Text(label).font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(AscendColor.textFaint)
                }
            }
        }
    }

    private func nodeBox<C: View>(size: CGFloat, fill: Color, border: Color, borderW: CGFloat,
                                  @ViewBuilder content: () -> C) -> some View {
        content()
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: 10).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(border, lineWidth: borderW))
            .compositingGroup().ascendHardShadow(offset: 4)
    }
}

/// Pulsing neon ring on today's node.
private struct PulseRing: ViewModifier {
    @State private var on = false
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(AscendColor.green.opacity(on ? 0 : 0.5), lineWidth: 10)
                    .scaleEffect(on ? 1.28 : 1.0)
            )
            .onAppear { withAnimation(.easeOut(duration: 1.8).repeatForever(autoreverses: false)) { on = true } }
    }
}

#Preview {
    SectorMapView(game: GameState()).preferredColorScheme(.dark)
}
