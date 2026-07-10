import SwiftUI

/// Sector map — a classic platformer overworld (Super Mario World / Crash / DK).
/// A winding trail across the ruined city; your character stands on today's node
/// and WALKS along the path to the next node when you clear a level.
struct SectorMapView: View {
    @ObservedObject var game: GameState
    var onPlayToday: () -> Void = {}
    var onEndless: () -> Void = {}
    var onTab: (Int) -> Void = { _ in }

    // Node centers in a 390×520 design space (day 1 bottom-left → boss top).
    private let pos: [Int: CGPoint] = [
        1: .init(x: 70, y: 470), 2: .init(x: 185, y: 444), 3: .init(x: 300, y: 414),
        4: .init(x: 250, y: 332), 5: .init(x: 118, y: 300), 6: .init(x: 88, y: 206),
        7: .init(x: 216, y: 186), 8: .init(x: 316, y: 140), 9: .init(x: 192, y: 66),
    ]
    private var days: [Int] { game.sector.nodes.map(\.index).sorted() }

    @State private var walk: CGPoint = .zero      // character position (design space)
    @State private var facing: CGFloat = 1
    @State private var bob: CGFloat = 0
    @State private var walking = false

    var body: some View {
        ArcadeScreen(background: AscendColor.screen) {
            VStack(spacing: 0) {
                FakeStatusBar()
                header
                GeometryReader { geo in mapContent(geo.size) }
                AscendTabBar(tabs: ["SECTOR", "REFUGIO", "PERFIL"], activeIndex: 0, onTap: onTab)
            }
        }
        .onAppear { startWalk(); AudioManager.shared.playMusic("map") }
    }

    // MARK: header

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("SECTOR \(String(format: "%02d", game.sectorIndex)) · \(String(format: "%02d", game.currentDay))/\(String(format: "%02d", game.totalDays))")
                    .font(.system(size: 10, design: .monospaced)).tracking(3).foregroundStyle(AscendColor.green)
                Text(game.sectorName)
                    .font(.system(size: 24, weight: .bold, design: .monospaced)).tracking(2).foregroundStyle(AscendColor.textHi)
            }
            Spacer()
            HStack(spacing: 8) {
                hordeChip
                miniStat("RACHA", String(format: "%03d", game.currentStreak), AscendColor.amber)
                miniStat("SUPERV.", String(format: "%03d", game.survivors), AscendColor.green)
            }
        }
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 4)
    }

    /// Daily endless-mode entry — dimmed once today's run is spent.
    private var hordeChip: some View {
        Button(action: onEndless) {
            VStack(spacing: 1) {
                Text("HORDA").font(.system(size: 8, design: .monospaced)).tracking(1)
                    .foregroundStyle(AscendColor.textLow)
                Text("∞").font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(game.endlessPlayedToday ? AscendColor.textFaint : AscendColor.red)
            }
            .padding(.horizontal, 9).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panel))
            .overlay(RoundedRectangle(cornerRadius: 8)
                .stroke(game.endlessPlayedToday ? AscendColor.border : AscendColor.red, lineWidth: 2))
            .compositingGroup().ascendHardShadow(offset: 3)
            .frame(minWidth: 44, minHeight: 44)   // HIG hit target; visual chip stays small
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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

    // MARK: map

    private func S(_ p: CGPoint, _ size: CGSize) -> CGPoint {
        CGPoint(x: p.x / 390 * size.width, y: p.y / 520 * size.height)
    }

    private func mapContent(_ size: CGSize) -> some View {
        ZStack {
            backdrop(size)
            paths(size)
            ForEach(days, id: \.self) { d in
                nodeMarker(d).position(S(pos[d] ?? .zero, size))
            }
            character(size)
        }
    }

    private func backdrop(_ size: CGSize) -> some View {
        // A city that visibly rebuilds as you clear the sector.
        CityBackdrop(theme: game.sector.theme,
                     cleared: max(0, game.currentDay - 1),
                     total: game.totalDays,
                     accent: game.klass.accent)
            .frame(width: size.width, height: size.height)
    }

    private func paths(_ size: CGSize) -> some View {
        Canvas { ctx, _ in
            let pts = days.compactMap { pos[$0] }.map { S($0, size) }
            guard pts.count > 1 else { return }
            var full = Path(); full.move(to: pts[0]); pts.dropFirst().forEach { full.addLine(to: $0) }
            ctx.stroke(full, with: .color(AscendColor.border), style: .init(lineWidth: 5, lineCap: .round, dash: [2, 10]))
            // walked (solid) up to current
            let cleared = days.filter { $0 <= game.currentDay }.compactMap { pos[$0] }.map { S($0, size) }
            if cleared.count > 1 {
                var solid = Path(); solid.move(to: cleared[0]); cleared.dropFirst().forEach { solid.addLine(to: $0) }
                ctx.stroke(solid, with: .color(AscendColor.greenDeep), style: .init(lineWidth: 5, lineCap: .round))
            }
        }
    }

    @ViewBuilder
    private func nodeMarker(_ day: Int) -> some View {
        let state = game.nodeState(index: day)
        let isBoss = game.sector.nodes.first { $0.index == day }?.bossFlag ?? false
        let size: CGFloat = isBoss ? 52 : 42
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(state == .cleared ? AscendColor.greenDeep : (state == .today ? AscendColor.green.opacity(0.25) : AscendColor.slot))
            RoundedRectangle(cornerRadius: 10)
                .stroke(isBoss ? AscendColor.red : (state == .cleared ? AscendColor.green : (state == .today ? AscendColor.green : AscendColor.border)),
                        lineWidth: isBoss || state == .today ? 3 : 2)
            content(state: state, day: day, isBoss: isBoss)
        }
        .frame(width: size, height: size)
        .compositingGroup().ascendHardShadow(offset: 4)
        .contentShape(Rectangle())
        .onTapGesture { if state == .today { onPlayToday() } }
        // stars above cleared nodes
        .overlay(alignment: .top) {
            if state == .cleared {
                Text("★★★").font(.system(size: 8)).foregroundStyle(AscendColor.amber).offset(y: -12)
            }
        }
    }

    @ViewBuilder
    private func content(state: GameState.NodeState, day: Int, isBoss: Bool) -> some View {
        if isBoss {
            VStack(spacing: 0) {
                Text("▓").font(.system(size: 12)).foregroundStyle(AscendColor.red)
                Text(String(format: "%02d", day)).font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(AscendColor.textFaint)
            }
        } else if state == .cleared {
            Text("✓").font(.system(size: 18, weight: .bold)).foregroundStyle(AscendColor.ink)
        } else if state == .today {
            Color.clear   // the character stands here
        } else {
            Text(String(format: "%02d", day)).font(.system(size: 14, weight: .bold, design: .monospaced)).foregroundStyle(AscendColor.textFaint)
        }
    }

    // MARK: character

    private func character(_ size: CGSize) -> some View {
        VStack(spacing: 2) {
            if !walking {
                Text("▼ HOY").font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1)
                    .foregroundStyle(AscendColor.green)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 5).fill(AscendColor.green.opacity(0.15)))
            }
            ClassAvatar(klass: game.klass, size: 54, glow: true)
                .scaleEffect(x: facing, y: 1)
        }
        .offset(y: bob)
        .position(S(CGPoint(x: walk.x, y: walk.y - 30), size))
        .onTapGesture { if !walking { onPlayToday() } }
        .allowsHitTesting(!walking)
    }

    // MARK: walk

    private func startWalk() {
        let to = game.currentDay
        let from = min(game.lastShownDay, to)
        walk = pos[from] ?? pos[to] ?? .zero
        let toP = pos[to] ?? walk
        facing = (toP.x >= (pos[from]?.x ?? toP.x)) ? 1 : -1
        guard from != to else { walk = toP; return }
        walking = true
        withAnimation(.easeInOut(duration: 0.3).repeatForever(autoreverses: true)) { bob = -6 }
        withAnimation(.easeInOut(duration: 1.1)) { walk = toP }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            walking = false
            withAnimation(.easeInOut(duration: 0.2)) { bob = 0 }
            game.markMapSeen()
        }
    }
}

#Preview { SectorMapView(game: GameState()).preferredColorScheme(.dark) }
