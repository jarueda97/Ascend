import SwiftUI

// Reusable arcade-brutalist components shared across the El Rebrote screens.
// Faithful to the Claude Design handoff (Ascend Core Screens): hard offset
// shadows, 2–3px borders, monospaced type, neon-green accents on ink.

// MARK: - Status-bar row (09:41 · LTE)

/// Small top breather below the *real* iOS status bar. (Formerly a faux status
/// bar with clock/signal — removed; the device already renders those.)
struct FakeStatusBar: View {
    var body: some View {
        Color.clear.frame(height: 6)
    }
}

// MARK: - Big primary button ("EMPEZAR ►")

struct ArcadePrimaryButton: View {
    let title: LocalizedStringKey
    var action: () -> Void = {}

    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .tracking(6)
                .foregroundStyle(AscendColor.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(RoundedRectangle(cornerRadius: 10).fill(AscendColor.green))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.greenDeep, lineWidth: 3))
                .compositingGroup()
                .shadow(color: .black, radius: 0, x: pressed ? 0 : 6, y: pressed ? 0 : 6)
                .offset(x: pressed ? 6 : 0, y: pressed ? 6 : 0)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in pressed = true }
            .onEnded { _ in pressed = false })
        .animation(.spring(response: 0.22, dampingFraction: 0.7), value: pressed)
    }
}

// MARK: - Stat tile (RACHA / XP / SUPERV.)

struct StatTile: View {
    let label: LocalizedStringKey
    let value: String
    var valueColor: Color = AscendColor.green

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .regular, design: .monospaced))
                .tracking(2).foregroundStyle(AscendColor.textLow)
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundStyle(valueColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.border, lineWidth: 2))
        .compositingGroup()
        .ascendHardShadow(offset: 3)
    }
}

// MARK: - Small crest chip (class badge)

struct CrestChip: View {
    let klass: AscendClass
    var body: some View {
        HStack(spacing: 7) {
            ClassEmblem(klass: klass, size: 15)
            Text(klass.name).font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(1).foregroundStyle(AscendColor.textLow)
        }
        .padding(.horizontal, 9).padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 8).fill(AscendColor.panelDeep))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AscendColor.border, lineWidth: 2))
        .compositingGroup().ascendHardShadow(offset: 3)
    }
}

// MARK: - Segmented build meter (workout HUD)

struct BuildMeter: View {
    let value: Int
    let target: Int
    var segments: Int = 20

    private var filled: Int {
        guard target > 0 else { return 0 }
        return Int((Double(value) / Double(target) * Double(segments)).rounded(.up))
    }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<segments, id: \.self) { i in
                RoundedRectangle(cornerRadius: 3)
                    .fill(i < filled ? AscendColor.green : AscendColor.slot)
                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(AscendColor.border, lineWidth: 2))
                    .shadow(color: i < filled ? AscendColor.green.opacity(0.45) : .clear, radius: 5)
            }
        }
        .frame(height: 36)
        .animation(.easeOut(duration: 0.15), value: filled)
    }
}

// MARK: - Coach banner (¡SUBE! / ¡BAJA! / ¡BUENA!)

struct CoachBanner: View {
    let text: LocalizedStringKey
    let bg: Color

    var body: some View {
        Text(text)
            .font(.system(size: 30, weight: .bold, design: .monospaced))
            .tracking(5)
            .foregroundStyle(AscendColor.ink)
            .frame(maxWidth: .infinity)
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 10).fill(bg))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AscendColor.ink, lineWidth: 3))
            .compositingGroup().ascendHardShadow(offset: 6)
            .animation(.easeInOut(duration: 0.2), value: text)
    }
}

// MARK: - Star row (level complete)

struct StarRow: View {
    let earned: Int          // 0...3
    var size: CGFloat = 56

    var body: some View {
        HStack(spacing: 18) {
            ForEach(1...3, id: \.self) { i in
                Text("★")
                    .font(.system(size: size))
                    .foregroundStyle(i <= earned ? AscendColor.green : AscendColor.border)
                    .shadow(color: i <= earned ? AscendColor.green.opacity(0.8) : .clear, radius: 16)
            }
        }
    }
}

// MARK: - CRT scene backdrop (ruined-city placeholder + diagonal weave)

struct RuinedCityBackdrop: View {
    var tint: Color = Color(red: 0.055, green: 0.055, blue: 0.075)  // #0E0E13
    var caption: String? = nil

    var body: some View {
        ZStack {
            // 45° weave, matches the mockup's repeating diagonal
            GeometryReader { geo in
                Canvas { ctx, size in
                    let step: CGFloat = 28
                    var x: CGFloat = -size.height
                    while x < size.width {
                        var p = Path()
                        p.move(to: CGPoint(x: x, y: 0))
                        p.addLine(to: CGPoint(x: x + size.height, y: size.height))
                        ctx.stroke(p, with: .color(tint), lineWidth: 14)
                        x += step * 2
                    }
                }
            }
            .background(AscendColor.ink)

            if let caption {
                Text(LocalizedStringKey(caption))
                    .font(.system(size: 11, design: .monospaced))
                    .tracking(1)
                    .foregroundStyle(AscendColor.textFaint)
            }
            Color.black.opacity(0.4)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Bottom tab bar + home indicator

struct AscendTabBar: View {
    let tabs: [String]
    var activeIndex: Int = 0
    var onTap: (Int) -> Void = { _ in }

    var body: some View {
        // Tab labels only — the real iOS home indicator sits in the bottom safe
        // area below this, so no faux indicator bar.
        HStack(spacing: 0) {
            ForEach(Array(tabs.enumerated()), id: \.offset) { idx, t in
                Button { onTap(idx) } label: {
                    Text(LocalizedStringKey(t))
                        .font(.system(size: 11, weight: idx == activeIndex ? .bold : .regular, design: .monospaced))
                        .tracking(2)
                        .foregroundStyle(idx == activeIndex ? AscendColor.green : AscendColor.textLow)
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 12).padding(.bottom, 10)
        .overlay(Rectangle().fill(AscendColor.border).frame(height: 2), alignment: .top)
        .background(AscendColor.panelDeep)
    }
}
