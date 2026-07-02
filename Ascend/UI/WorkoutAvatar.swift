import SwiftUI

/// Unit 3 — the live workout avatar. Mirrors the user's squat by compressing the
/// pixel sprite with detection depth (standing → tall, bottom → crouched) and
/// fires a class-accent flourish each time a rep lands. Pure function of the
/// already-published ExerciseCounter state — no new engine work.
struct WorkoutAvatar: View {
    let klass: AscendClass
    let feedback: ExerciseCounter.Feedback
    let lastRepAt: TimeInterval?
    var size: CGFloat = 96

    // Rep-flourish state (explicit so the burst is a clean one-shot).
    @State private var ringScale: CGFloat = 1.6
    @State private var ringOpacity: Double = 0
    @State private var pop: CGFloat = 1.0

    /// 0 = standing, 1 = full depth.
    private var depth: CGFloat {
        switch feedback {
        case .noBody, .standing, .broken: return 0
        case .descending:                 return 0.55
        case .bottom:                     return 1
        case .holding:                    return 0.7   // braced plank hold
        }
    }

    var body: some View {
        ZStack {
            // rep flourish — expanding accent ring
            Circle()
                .stroke(klass.accent.opacity(ringOpacity), lineWidth: 5)
                .scaleEffect(ringScale)
                .frame(width: size * 0.86, height: size * 0.86)

            // accent floor glow at the bottom of the squat
            Ellipse()
                .fill(klass.accent.opacity(0.18 + depth * 0.22))
                .frame(width: size * (0.5 + depth * 0.25), height: size * 0.12)
                .blur(radius: 4)
                .offset(y: size * 0.42)

            ClassAvatar(klass: klass, size: size)
                .scaleEffect(x: 1 + depth * 0.05, y: 1 - depth * 0.20, anchor: .bottom)
                .scaleEffect(pop)
                .offset(y: depth * size * 0.04)
        }
        .frame(width: size, height: size)
        .animation(.spring(response: 0.26, dampingFraction: 0.72), value: depth)
        .onChange(of: lastRepAt) { _, newValue in
            guard newValue != nil else { return }
            // pop from bright+small to faded+large
            ringScale = 0.7; ringOpacity = 0.85; pop = 1.12
            withAnimation(.easeOut(duration: 0.45)) { ringScale = 1.7; ringOpacity = 0 }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { pop = 1.0 }
        }
    }
}
