import SwiftUI

/// Code-drawn class logo/emblem (no image assets). Chunky, hard-edged marks in the
/// arcade style, tinted with each class accent. Replaces the glyph crests.
///
/// - Bastión: battlement wall (shield of the muro)
/// - Demoledor: sledgehammer
/// - Mensajero: forward chevrons (speed)
/// - Ingeniero: reactor diamond
struct ClassEmblem: View {
    let klass: AscendClass
    var size: CGFloat = 24
    /// When true, adds a soft accent glow (for hero placements).
    var glow: Bool = false

    var body: some View {
        Canvas { ctx, sz in
            let s = min(sz.width, sz.height)
            let a = klass.accent
            let ink = AscendColor.ink
            switch klass {
            case .bastion:   drawBastion(ctx, s, a, ink)
            case .demoledor: drawDemoledor(ctx, s, a, ink)
            case .mensajero: drawMensajero(ctx, s, a)
            case .ingeniero: drawIngeniero(ctx, s, a, ink)
            }
        }
        .frame(width: size, height: size)
        .shadow(color: glow ? klass.accent.opacity(0.8) : .clear, radius: glow ? size * 0.35 : 0)
    }

    // Helpers
    private func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ s: CGFloat, r: CGFloat = 0) -> Path {
        Path(roundedRect: CGRect(x: x * s, y: y * s, width: w * s, height: h * s), cornerRadius: r * s)
    }
    private func line(_ ctx: GraphicsContext, _ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat,
                      _ s: CGFloat, _ c: Color, _ lw: CGFloat) {
        var p = Path(); p.move(to: CGPoint(x: x1 * s, y: y1 * s)); p.addLine(to: CGPoint(x: x2 * s, y: y2 * s))
        ctx.stroke(p, with: .color(c), style: .init(lineWidth: lw * s, lineCap: .round))
    }

    // MARK: Bastión — battlement wall
    private func drawBastion(_ ctx: GraphicsContext, _ s: CGFloat, _ a: Color, _ ink: Color) {
        // merlons
        for x in [0.16, 0.42, 0.68] { ctx.fill(rect(x, 0.20, 0.16, 0.16, s, r: 0.02), with: .color(a)) }
        // wall body
        ctx.fill(rect(0.14, 0.34, 0.72, 0.52, s, r: 0.05), with: .color(a))
        // brick mortar (ink)
        line(ctx, 0.14, 0.55, 0.86, 0.55, s, ink, 0.045)
        line(ctx, 0.14, 0.72, 0.86, 0.72, s, ink, 0.045)
        line(ctx, 0.42, 0.34, 0.42, 0.55, s, ink, 0.045)
        line(ctx, 0.60, 0.55, 0.60, 0.72, s, ink, 0.045)
        line(ctx, 0.32, 0.72, 0.32, 0.86, s, ink, 0.045)
    }

    // MARK: Demoledor — sledgehammer
    private func drawDemoledor(_ ctx: GraphicsContext, _ s: CGFloat, _ a: Color, _ ink: Color) {
        // head
        ctx.fill(rect(0.24, 0.16, 0.52, 0.22, s, r: 0.03), with: .color(a))
        line(ctx, 0.40, 0.16, 0.40, 0.38, s, ink, 0.04)   // head split
        // handle
        ctx.fill(rect(0.45, 0.38, 0.10, 0.46, s, r: 0.03), with: .color(a))
        // spark
        line(ctx, 0.80, 0.10, 0.88, 0.04, s, AscendColor.green, 0.04)
        line(ctx, 0.84, 0.14, 0.92, 0.14, s, AscendColor.green, 0.04)
    }

    // MARK: Mensajero — chevrons
    private func drawMensajero(_ ctx: GraphicsContext, _ s: CGFloat, _ a: Color) {
        func chevron(_ x: CGFloat, _ c: Color) {
            var p = Path()
            p.move(to: CGPoint(x: x * s, y: 0.24 * s))
            p.addLine(to: CGPoint(x: (x + 0.24) * s, y: 0.5 * s))
            p.addLine(to: CGPoint(x: x * s, y: 0.76 * s))
            ctx.stroke(p, with: .color(c), style: .init(lineWidth: 0.11 * s, lineCap: .round, lineJoin: .round))
        }
        chevron(0.24, a.opacity(0.55))
        chevron(0.46, a)
    }

    // MARK: Ingeniero — reactor diamond
    private func drawIngeniero(_ ctx: GraphicsContext, _ s: CGFloat, _ a: Color, _ ink: Color) {
        func diamond(_ inset: CGFloat) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: 0.5 * s, y: inset * s))
            p.addLine(to: CGPoint(x: (1 - inset) * s, y: 0.5 * s))
            p.addLine(to: CGPoint(x: 0.5 * s, y: (1 - inset) * s))
            p.addLine(to: CGPoint(x: inset * s, y: 0.5 * s))
            p.closeSubpath()
            return p
        }
        ctx.fill(diamond(0.14), with: .color(a))
        ctx.fill(diamond(0.30), with: .color(ink))
        ctx.fill(diamond(0.40), with: .color(AscendColor.green))
    }
}

#Preview {
    HStack(spacing: 20) {
        ForEach(AscendClass.allCases) { c in
            VStack { ClassEmblem(klass: c, size: 48, glow: true); Text(c.name).font(.caption2) }
        }
    }
    .padding(40).background(AscendColor.screen).preferredColorScheme(.dark)
}
