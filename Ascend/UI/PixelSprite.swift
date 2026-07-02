import SwiftUI

/// Tiny in-code pixel-art engine (no image assets). A sprite is authored as ASCII
/// rows where each character maps to a palette color; `Canvas` fills each cell as
/// a square. Rows may differ in length (left-aligned; missing cells are clear).
struct PixelSprite: View {
    let rows: [String]
    let palette: [Character: Color]

    var body: some View {
        Canvas { ctx, size in
            let h = rows.count
            let w = rows.map(\.count).max() ?? 0
            guard w > 0, h > 0 else { return }
            let cell = min(size.width / CGFloat(w), size.height / CGFloat(h))
            let ox = (size.width - cell * CGFloat(w)) / 2
            let oy = (size.height - cell * CGFloat(h)) / 2
            for (y, row) in rows.enumerated() {
                for (x, ch) in row.enumerated() {
                    guard let color = palette[ch] else { continue }
                    let rect = CGRect(x: ox + CGFloat(x) * cell,
                                      y: oy + CGFloat(y) * cell,
                                      width: cell + 0.5, height: cell + 0.5)  // +0.5 hides seams
                    ctx.fill(Path(rect), with: .color(color))
                }
            }
        }
    }
}
