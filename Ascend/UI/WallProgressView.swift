import SwiftUI

/// The story build-meter: a wall that rises brick-by-brick as reps count. Fills
/// bottom-up; the newest stone glows white and the whole wall "settles" (pops) on
/// each rep. One brick = one rep = one stone.
struct WallProgressView: View {
    let reps: Int
    let target: Int
    var accent: Color = AscendColor.green
    var cols: Int = 5

    private var rows: Int { max(1, Int((Double(target) / Double(cols)).rounded(.up))) }

    @State private var pop = false

    var body: some View {
        VStack(spacing: 3) {
            ForEach(Array((0..<rows).reversed()), id: \.self) { row in
                HStack(spacing: 3) {
                    ForEach(0..<cols, id: \.self) { col in
                        brick(row * cols + col)
                    }
                }
            }
        }
        .scaleEffect(pop ? 1.035 : 1.0)
        .animation(.spring(response: 0.2, dampingFraction: 0.45), value: pop)
        .onChange(of: reps) { _, _ in
            pop = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { pop = false }
        }
    }

    @ViewBuilder
    private func brick(_ idx: Int) -> some View {
        if idx >= target {
            Color.clear.frame(height: 13)          // ragged top row when target isn't a multiple of cols
        } else {
            let filled = idx < reps
            let newest = idx == reps - 1
            RoundedRectangle(cornerRadius: 2)
                .fill(filled ? (newest ? Color.white : accent) : AscendColor.slot)
                .overlay(RoundedRectangle(cornerRadius: 2).stroke(AscendColor.ink, lineWidth: 1))
                .frame(height: 13)
                .shadow(color: newest ? accent : (filled ? accent.opacity(0.4) : .clear),
                        radius: newest ? 7 : (filled ? 3 : 0))
                .animation(.spring(response: 0.28, dampingFraction: 0.6), value: filled)
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        WallProgressView(reps: 7, target: 15)
        WallProgressView(reps: 22, target: 40, accent: AscendColor.amber)
    }
    .padding(40).frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(AscendColor.ink).preferredColorScheme(.dark)
}
