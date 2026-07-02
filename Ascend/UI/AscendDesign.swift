import SwiftUI

// Ascend design language: brutalist "chunky-minimalism" (hard offset shadows,
// thick borders, no blur) pushed toward a retro-arcade / CRT videogame look —
// neon green on ink, monospaced scoreboard digits, squarer pixel-ish corners.
// Inherits the structure of Senbon's design tokens but recolors orange → green
// and swaps the friendly rounded font for a terminal/arcade monospaced voice.

enum AscendColor {
    static let ink       = Color(red: 0.043, green: 0.043, blue: 0.055)   // #0B0B0E near-black
    static let paper     = Color.white
    static let green     = Color(red: 0.180, green: 0.902, blue: 0.427)   // #2EE66D neon arcade
    static let greenDeep = Color(red: 0.055, green: 0.639, blue: 0.306)   // #0EA34E
    static let greenDim  = Color(red: 0.180, green: 0.902, blue: 0.427).opacity(0.45)
    static let amber     = Color(red: 1.0,   green: 0.773, blue: 0.231)   // #FFC53B
    static let red       = Color(red: 1.0,   green: 0.231, blue: 0.231)   // #FF3B3B
    static let cyan      = Color(red: 0.298, green: 0.851, blue: 1.0)     // #4CD9FF
}

// MARK: - Hard offset shadow (no blur — the brutalist signature)

extension View {
    func ascendHardShadow(offset: CGFloat = 4, color: Color = .black) -> some View {
        self.shadow(color: color, radius: 0, x: offset, y: offset)
    }

    /// Neon bloom used behind glowing green marks (score, active skeleton).
    func ascendGlow(_ color: Color = AscendColor.green, radius: CGFloat = 10) -> some View {
        self.shadow(color: color.opacity(0.75), radius: radius)
    }
}

// MARK: - HUD panel — dark ink slab with a neon border + hard black shadow

struct AscendPanel: ViewModifier {
    var tone: Color = AscendColor.green      // border / accent color
    var corner: CGFloat = 10                 // small = pixel/arcade, not soft
    var border: CGFloat = 3
    var shadow: CGFloat = 5
    var padding: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(AscendColor.ink.opacity(0.82))
            )
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .stroke(tone, lineWidth: border)
            )
            .compositingGroup()
            .ascendHardShadow(offset: shadow)
    }
}

extension View {
    func ascendPanel(tone: Color = AscendColor.green,
                     corner: CGFloat = 10,
                     border: CGFloat = 3,
                     shadow: CGFloat = 5,
                     padding: CGFloat = 14) -> some View {
        modifier(AscendPanel(tone: tone, corner: corner, border: border, shadow: shadow, padding: padding))
    }
}

// MARK: - Eyebrow (monospaced arcade label: "REPS", "SENTADILLAS")

struct ArcadeLabel: View {
    let text: String
    var size: CGFloat = 12
    var color: Color = AscendColor.greenDim

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .heavy, design: .monospaced))
            .tracking(2.5)
            .foregroundStyle(color)
            .textCase(.uppercase)
    }
}

// MARK: - Arcade score — big monospaced digits, leading zeros, neon glow + pulse

struct ArcadeScore: View {
    let value: Int
    var digits: Int = 3
    var size: CGFloat = 84
    var pulsing: Bool = false

    private var text: String { String(format: "%0\(digits)d", max(0, value)) }

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .black, design: .monospaced))
            .monospacedDigit()
            .foregroundStyle(AscendColor.green)
            .ascendGlow(radius: 12)
            .contentTransition(.numericText())
            .scaleEffect(pulsing ? 1.14 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: value)
    }
}

// MARK: - Chunk button — brutalist control, retro square corner + press offset

enum AscendButtonTone { case primary, dark }

struct ArcadeButtonStyle: ButtonStyle {
    var tone: AscendButtonTone = .dark
    var fullWidth: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let base: CGFloat = 4
        let off: CGFloat = pressed ? base : 0
        return configuration.label
            .font(.system(size: 15, weight: .heavy, design: .monospaced))
            .tracking(1.0)
            .textCase(.uppercase)
            .foregroundStyle(tone == .primary ? AscendColor.ink : AscendColor.green)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tone == .primary ? AscendColor.green : AscendColor.ink.opacity(0.9))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(tone == .primary ? AscendColor.ink : AscendColor.green, lineWidth: 3)
            )
            .compositingGroup()
            .shadow(color: .black, radius: 0, x: base - off, y: base - off)
            .offset(x: off, y: off)
            .animation(.spring(response: 0.22, dampingFraction: 0.7), value: pressed)
    }
}

// MARK: - CRT scanlines (subtle retro overlay)

struct Scanlines: View {
    var gap: CGFloat = 3
    var opacity: Double = 0.10

    var body: some View {
        GeometryReader { geo in
            Canvas { ctx, size in
                var y: CGFloat = 0
                while y < size.height {
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)),
                             with: .color(.black.opacity(opacity)))
                    y += gap
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
