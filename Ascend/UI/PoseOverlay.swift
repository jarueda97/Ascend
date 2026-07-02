import SwiftUI

/// Draws the detected skeleton over the camera preview so you can see exactly
/// what Vision is tracking — essential for debugging detection during the spike.
struct PoseOverlay: View {
    let snapshot: PoseSnapshot?
    var color: Color = .green

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            Canvas { ctx, _ in
                guard let snap = snapshot else { return }

                // Bones
                for (a, b) in PoseSnapshot.skeletonEdges {
                    guard let pa = snap[keyPath: a], let pb = snap[keyPath: b] else { continue }
                    var path = Path()
                    path.move(to: project(pa, in: size))
                    path.addLine(to: project(pb, in: size))
                    ctx.stroke(path, with: .color(color.opacity(0.85)), lineWidth: 4)
                }

                // Joints
                for joint in PoseSnapshot.allJoints {
                    guard let p = snap[keyPath: joint] else { continue }
                    let c = project(p, in: size)
                    let dot = CGRect(x: c.x - 5, y: c.y - 5, width: 10, height: 10)
                    ctx.fill(Path(ellipseIn: dot), with: .color(.white))
                }
            }
        }
        .allowsHitTesting(false)
    }

    /// Vision normalized (origin bottom-left, y-up) → view coordinates. Matches
    /// the mirrored/rotated preview, same mapping Senbon uses.
    private func project(_ p: CGPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: p.x * size.width, y: (1 - p.y) * size.height)
    }
}
