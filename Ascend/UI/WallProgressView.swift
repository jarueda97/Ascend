import SwiftUI

/// The story build-meter: a wall that rises brick-by-brick as reps count. Fills
/// bottom-up. Each rep the newest stone DROPS in from above, slams into place with
/// a white flash, the whole wall jolts, and a "+1" pops off the top. One brick =
/// one rep = one stone.
struct WallProgressView: View {
    let reps: Int
    let target: Int
    var accent: Color = AscendColor.green
    var cols: Int = 5

    private var rows: Int { max(1, Int((Double(target) / Double(cols)).rounded(.up))) }

    @State private var drop: CGFloat = 1     // 0 = mid-drop, 1 = settled
    @State private var flash: CGFloat = 0    // white flash on the newest stone
    @State private var jolt: CGFloat = 0     // whole-wall slam
    @State private var plusOpacity: Double = 0
    @State private var plusY: CGFloat = 0

    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 3) {
                ForEach(Array((0..<rows).reversed()), id: \.self) { row in
                    HStack(spacing: 3) {
                        ForEach(0..<cols, id: \.self) { col in brick(row * cols + col) }
                    }
                }
            }
            .scaleEffect(1 + jolt * 0.06)
            .offset(y: jolt * 5)

            Text("+1")
                .font(.system(size: 16, weight: .black, design: .monospaced))
                .foregroundStyle(accent)
                .shadow(color: accent, radius: 7)
                .opacity(plusOpacity)
                .offset(y: plusY - 20)
        }
        .onChange(of: reps) { old, new in
            guard new > old else { return }
            drop = 0; flash = 1
            withAnimation(.spring(response: 0.32, dampingFraction: 0.5)) { drop = 1 }
            withAnimation(.easeOut(duration: 0.45)) { flash = 0 }

            withAnimation(.spring(response: 0.12, dampingFraction: 0.4)) { jolt = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.spring(response: 0.22, dampingFraction: 0.6)) { jolt = 0 }
            }

            plusOpacity = 1; plusY = 0
            withAnimation(.easeOut(duration: 0.55)) { plusY = -26; plusOpacity = 0 }
        }
    }

    @ViewBuilder
    private func brick(_ idx: Int) -> some View {
        if idx >= target {
            Color.clear.frame(height: 13)
        } else {
            let filled = idx < reps
            let newest = idx == reps - 1
            RoundedRectangle(cornerRadius: 2)
                .fill(filled ? accent : AscendColor.slot)
                .overlay(
                    RoundedRectangle(cornerRadius: 2).fill(Color.white)
                        .opacity(newest ? Double(flash) : 0)     // white slam flash
                )
                .overlay(RoundedRectangle(cornerRadius: 2).stroke(AscendColor.ink, lineWidth: 1))
                .frame(height: 13)
                .scaleEffect(newest ? 1 + (1 - drop) * 0.45 : 1)
                .offset(y: newest ? (1 - drop) * -22 : 0)          // drop from above
                .shadow(color: filled ? accent.opacity(newest ? 0.95 : 0.4) : .clear,
                        radius: newest ? 6 + flash * 12 : (filled ? 3 : 0))
                .zIndex(newest ? 1 : 0)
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
