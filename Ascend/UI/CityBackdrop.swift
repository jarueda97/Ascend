import SwiftUI

/// Code-drawn city skyline that visibly REBUILDS as the player clears a sector.
/// Cleared days light up buildings (whole, windows glowing, accent outline); the
/// rest stay ruins (jagged, dark). Per-sector rooftops sell the theme:
/// walls → battlements, grid → antennas, fields → rooftop greenery.
/// Deliberately low-contrast so the node trail + character read on top.
struct CityBackdrop: View {
    let theme: String       // SectorDef.theme
    let cleared: Int        // days cleared in this sector
    let total: Int          // days in the sector
    let accent: Color

    private struct B { let x, w, h: CGFloat }   // fractions of the canvas
    private let buildings: [B] = [
        B(x: 0.02, w: 0.085, h: 0.34), B(x: 0.115, w: 0.06, h: 0.54), B(x: 0.185, w: 0.09, h: 0.40),
        B(x: 0.285, w: 0.07, h: 0.64), B(x: 0.365, w: 0.06, h: 0.46), B(x: 0.435, w: 0.10, h: 0.56),
        B(x: 0.545, w: 0.07, h: 0.38), B(x: 0.625, w: 0.085, h: 0.66), B(x: 0.72, w: 0.06, h: 0.48),
        B(x: 0.79, w: 0.095, h: 0.58), B(x: 0.895, w: 0.075, h: 0.42),
    ]

    private var frac: CGFloat { total > 0 ? min(1, max(0, CGFloat(cleared) / CGFloat(total))) : 0 }

    var body: some View {
        Canvas { ctx, size in
            sky(ctx, size)
            skyline(ctx, size)
            ground(ctx, size)
        }
        .drawingGroup()
        .allowsHitTesting(false)
    }

    // MARK: sky

    private func sky(_ ctx: GraphicsContext, _ s: CGSize) {
        // moon
        let m = CGRect(x: s.width * 0.80, y: s.height * 0.09, width: 26, height: 26)
        ctx.fill(Path(ellipseIn: m), with: .color(AscendColor.slot.opacity(0.45)))
        ctx.stroke(Path(ellipseIn: m), with: .color(accent.opacity(0.22)), lineWidth: 1)
        // stars
        let stars: [(CGFloat, CGFloat)] = [(0.10,0.07),(0.22,0.14),(0.35,0.05),(0.50,0.11),
            (0.63,0.05),(0.70,0.17),(0.90,0.20),(0.15,0.22),(0.45,0.19),(0.57,0.23)]
        for (fx, fy) in stars {
            ctx.fill(Path(ellipseIn: CGRect(x: fx*s.width, y: fy*s.height, width: 2, height: 2)),
                     with: .color(AscendColor.textFaint.opacity(0.45)))
        }
    }

    // MARK: skyline

    private func skyline(_ ctx: GraphicsContext, _ s: CGSize) {
        let baseY = s.height * 0.945
        let maxH = s.height * 0.5
        let n = buildings.count
        for (i, b) in buildings.enumerated() {
            let rebuilt = (CGFloat(i) + 0.5) / CGFloat(n) <= frac
            let rect = CGRect(x: b.x * s.width, y: baseY - b.h * maxH, width: b.w * s.width, height: b.h * maxH)
            rebuilt ? drawRebuilt(ctx, rect) : drawRuin(ctx, rect)
        }
    }

    private func drawRebuilt(_ ctx: GraphicsContext, _ r: CGRect) {
        ctx.fill(Path(r), with: .color(AscendColor.panelDeep))
        ctx.stroke(Path(r), with: .color(accent.opacity(0.7)), lineWidth: 1.5)
        // lit windows
        let cols = max(2, Int(r.width / 11)), rows = max(3, Int(r.height / 16))
        let pad: CGFloat = 4
        let cw = (r.width - pad * 2) / CGFloat(cols), ch = (r.height - pad * 2) / CGFloat(rows)
        for cx in 0..<cols {
            for cy in 0..<rows {
                guard ((cx * 7 + cy * 13 + Int(r.minX)) % 5) != 0 else { continue }   // some dark
                let col: Color = ((cx + cy) % 4 == 0) ? AscendColor.amber : accent
                let w = CGRect(x: r.minX + pad + CGFloat(cx) * cw + cw * 0.18,
                               y: r.minY + pad + CGFloat(cy) * ch + ch * 0.18,
                               width: cw * 0.55, height: ch * 0.5)
                ctx.fill(Path(w), with: .color(col.opacity(0.85)))
            }
        }
        rooftop(ctx, r)
    }

    private func drawRuin(_ ctx: GraphicsContext, _ r: CGRect) {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.22))
        let teeth = 4
        for t in 0...teeth {
            let fx = r.minX + r.width * CGFloat(t) / CGFloat(teeth)
            let jitter = (t % 2 == 0) ? r.height * 0.13 : -r.height * 0.05
            p.addLine(to: CGPoint(x: fx, y: r.minY + r.height * 0.16 + jitter))
        }
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        ctx.fill(p, with: .color(AscendColor.slot.opacity(0.6)))
        ctx.stroke(p, with: .color(AscendColor.border.opacity(0.55)), lineWidth: 1)
    }

    private func rooftop(_ ctx: GraphicsContext, _ r: CGRect) {
        switch theme {
        case "grid":
            var a = Path(); a.move(to: CGPoint(x: r.midX, y: r.minY)); a.addLine(to: CGPoint(x: r.midX, y: r.minY - 11))
            ctx.stroke(a, with: .color(accent.opacity(0.6)), lineWidth: 1)
            ctx.fill(Path(ellipseIn: CGRect(x: r.midX - 1.5, y: r.minY - 14, width: 3, height: 3)), with: .color(AscendColor.red))
        case "fields":
            ctx.fill(Path(ellipseIn: CGRect(x: r.midX - 5, y: r.minY - 8, width: 10, height: 10)), with: .color(AscendColor.green.opacity(0.85)))
        default:   // walls → battlements
            let teeth = max(2, Int(r.width / 9)); let tw = r.width / CGFloat(teeth)
            for t in stride(from: 0, to: teeth, by: 2) {
                ctx.fill(Path(CGRect(x: r.minX + CGFloat(t) * tw, y: r.minY - 4, width: tw, height: 4)),
                         with: .color(accent.opacity(0.7)))
            }
        }
    }

    // MARK: ground

    private func ground(_ ctx: GraphicsContext, _ s: CGSize) {
        let y = s.height * 0.945
        var base = Path(); base.move(to: CGPoint(x: 0, y: y)); base.addLine(to: CGPoint(x: s.width, y: y))
        ctx.stroke(base, with: .color(AscendColor.border), lineWidth: 2)
        // rebuilt stretch of street glows
        var glow = Path(); glow.move(to: CGPoint(x: 0, y: y)); glow.addLine(to: CGPoint(x: s.width * frac, y: y))
        ctx.stroke(glow, with: .color(accent.opacity(0.65)), lineWidth: 2)
    }
}
