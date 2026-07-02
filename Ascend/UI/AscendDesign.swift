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
    static let violet    = Color(red: 0.725, green: 0.549, blue: 1.0)     // #B98CFF (Ingeniero accent)

    // Surfaces & neutrals (from the El Rebrote handoff mockup)
    static let screen    = Color(red: 0.067, green: 0.067, blue: 0.086)   // #111116 screen bg
    static let panel     = Color(red: 0.086, green: 0.086, blue: 0.106)   // #16161B card
    static let panelDeep = Color(red: 0.063, green: 0.063, blue: 0.078)   // #101014 inner panel
    static let slot      = Color(red: 0.082, green: 0.082, blue: 0.102)   // #15151A empty slot/locked
    static let border    = Color(red: 0.149, green: 0.149, blue: 0.180)   // #26262E hairline border
    static let textHi    = Color(red: 0.929, green: 0.929, blue: 0.949)   // #EDEDF2
    static let textMid   = Color(red: 0.604, green: 0.604, blue: 0.647)   // #9A9AA5
    static let textLow   = Color(red: 0.416, green: 0.416, blue: 0.459)   // #6A6A75
    static let textFaint = Color(red: 0.290, green: 0.290, blue: 0.333)   // #4A4A55
    static let cardSelBg = Color(red: 0.059, green: 0.102, blue: 0.075)   // #0F1A13 selected class card
}

// MARK: - Class crest glyphs (also used on HUD/map)

enum AscendClass: String, CaseIterable, Identifiable, Codable {
    case bastion, demoledor, mensajero, ingeniero
    var id: String { rawValue }

    var name: String {
        switch self {
        case .bastion:   return String(localized: "BASTIÓN")
        case .demoledor: return String(localized: "DEMOLEDOR")
        case .mensajero: return String(localized: "MENSAJERO")
        case .ingeniero: return String(localized: "INGENIERO")
        }
    }
    var role: String {
        switch self {
        case .bastion:   return String(localized: "FUERZA · PIERNAS")
        case .demoledor: return String(localized: "POTENCIA · EMPUJE")
        case .mensajero: return String(localized: "CARDIO")
        case .ingeniero: return String(localized: "CORE · HOLDS")
        }
    }
    var phrase: String {
        switch self {
        case .bastion:   return String(localized: "\"el muro que no cae\"")
        case .demoledor: return String(localized: "\"rompe concreto a mano limpia\"")
        case .mensajero: return String(localized: "\"nunca deja de correr\"")
        case .ingeniero: return String(localized: "\"mantiene las luces encendidas\"")
        }
    }
    var perk: String {
        switch self {
        case .bastion:   return String(localized: "AGUANTE")
        case .demoledor: return String(localized: "COMBO")
        case .mensajero: return String(localized: "RACHA")
        case .ingeniero: return String(localized: "PRECISIÓN")
        }
    }
    var crest: String {
        switch self {
        case .bastion:   return "▦"
        case .demoledor: return "▲"
        case .mensajero: return "»"
        case .ingeniero: return "◈"
        }
    }

    /// Per-class secondary accent. Green stays the app primary; these tint the
    /// emblem detail, avatar visor, and selection glow so the 4 read as distinct.
    var accent: Color {
        switch self {
        case .bastion:   return AscendColor.green
        case .demoledor: return AscendColor.amber
        case .mensajero: return AscendColor.cyan
        case .ingeniero: return AscendColor.violet
        }
    }

    var tagline: String {
        switch self {
        case .bastion:   return String(localized: "el muro no cae.")
        case .demoledor: return String(localized: "a mano limpia.")
        case .mensajero: return String(localized: "no me alcanzas.")
        case .ingeniero: return String(localized: "todo bajo control.")
        }
    }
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
