import Foundation
import QuartzCore

/// Form-gated squat rep counter driven by knee angle.
///
/// A rep only counts when the user goes from standing → below the depth
/// threshold (a genuinely deep squat) → back to standing. Shallow squats never
/// cross the depth gate, so they never count — this is what makes the rep
/// "earned" and lets us coach depth.
///
/// Thresholds are tuned for a front-facing camera and are intentionally exposed
/// as constants: the whole point of the P0 spike is to calibrate these against
/// real bodies/angles/lighting. Side-on framing reads depth more accurately than
/// head-on, so expect to nudge `depthThreshold` after testing.
@MainActor
final class SquatCounter: ObservableObject {

    enum Feedback {
        case noBody       // can't see a full leg — user out of frame
        case standing     // upright and ready to descend
        case descending   // moving but not yet deep enough to count
        case bottom       // reached depth — good rep in progress, stand back up
    }

    @Published private(set) var reps: Int = 0
    @Published private(set) var feedback: Feedback = .noBody
    @Published private(set) var smoothedAngle: Double? = nil   // for the debug HUD
    @Published private(set) var lastRepAt: TimeInterval? = nil  // drives the count flash

    // MARK: Tunables
    private let depthThreshold: Double = 110    // must dip below to count a rep
    private let standThreshold: Double = 155    // must rise above to complete the rep
    private let minRepInterval: TimeInterval = 0.4
    private let smoothingWeight: Double = 0.6   // EMA weight on the newest sample

    // MARK: State
    private var smoothed: Double?
    private var isDown = false
    private var reachedDepth = false

    func ingest(_ snap: PoseSnapshot) {
        guard let raw = Self.kneeAngle(snap) else {
            feedback = .noBody
            return  // keep rep count; we simply can't read this frame
        }

        let s = smoothed.map { $0 * (1 - smoothingWeight) + raw * smoothingWeight } ?? raw
        smoothed = s
        smoothedAngle = s

        if !isDown {
            if s < depthThreshold {
                isDown = true
                reachedDepth = true
                feedback = .bottom
            } else if s < standThreshold {
                feedback = .descending
            } else {
                feedback = .standing
            }
        } else {
            if s > standThreshold {
                if reachedDepth, allowRep(at: snap.timestamp) {
                    reps += 1
                    lastRepAt = snap.timestamp
                }
                isDown = false
                reachedDepth = false
                feedback = .standing
            } else if s < depthThreshold {
                reachedDepth = true
                feedback = .bottom
            } else {
                feedback = .descending   // on the way back up, not yet standing
            }
        }
    }

    func reset() {
        reps = 0
        feedback = .noBody
        smoothedAngle = nil
        smoothed = nil
        isDown = false
        reachedDepth = false
        lastRepAt = nil
    }

    private func allowRep(at now: TimeInterval) -> Bool {
        guard let last = lastRepAt else { return true }
        return now - last >= minRepInterval
    }

    #if DEBUG
    /// Seeds a fixed state so the HUD can be screenshotted without a live camera.
    func debugSeed(reps: Int, feedback: Feedback, angle: Double) {
        self.reps = reps
        self.feedback = feedback
        self.smoothedAngle = angle
    }
    #endif

    /// Average knee angle across whichever legs are fully visible.
    static func kneeAngle(_ s: PoseSnapshot) -> Double? {
        var angles: [Double] = []
        if let h = s.leftHip, let k = s.leftKnee, let a = s.leftAnkle {
            let ang = angleDeg(h, k, a)
            if ang.isFinite { angles.append(ang) }
        }
        if let h = s.rightHip, let k = s.rightKnee, let a = s.rightAnkle {
            let ang = angleDeg(h, k, a)
            if ang.isFinite { angles.append(ang) }
        }
        guard !angles.isEmpty else { return nil }
        return angles.reduce(0, +) / Double(angles.count)
    }
}
