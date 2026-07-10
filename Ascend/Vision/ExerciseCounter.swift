import Foundation
import QuartzCore
import CoreGraphics

/// Form-gated tracker for the three shipped exercises. Squats & push-ups are
/// counted reps (a joint-angle state machine: down past a depth gate → back up =
/// 1 rep). Plank is a HOLD: while the body is straight and horizontal, seconds
/// accumulate into `reps` (so the circuit/wall treat "1 second = 1 stone").
/// Detector-agnostic angle math, so preview mirroring/rotation don't affect it.
@MainActor
final class ExerciseCounter: ObservableObject {
    enum Kind { case squat, pushup, plank }
    enum Feedback { case noBody, standing, descending, bottom, holding, broken }

    @Published private(set) var reps: Int = 0            // plank: whole seconds held
    @Published private(set) var feedback: Feedback = .noBody
    @Published private(set) var smoothedAngle: Double? = nil
    @Published private(set) var lastRepAt: TimeInterval? = nil

    private(set) var kind: Kind = .squat
    var isHold: Bool { kind == .plank }

    // Tunables (rep exercises). Exposed for calibration.
    private var depthThreshold: Double = 110    // dip below to count depth
    private var standThreshold: Double = 155    // rise above to complete a rep
    private let minRepInterval: TimeInterval = 0.4
    private let smoothingWeight: Double = 0.6

    // Rep state
    private var smoothed: Double?
    private var isDown = false
    private var reachedDepth = false

    // Plank state
    private var held: TimeInterval = 0
    private var lastTS: TimeInterval?

    /// Point the counter at the right exercise for the current set.
    func configure(for exercise: String) {
        switch exercise {
        case "pushup": kind = .pushup; depthThreshold = 100; standThreshold = 150
        case "plank":  kind = .plank
        default:       kind = .squat;  depthThreshold = 110; standThreshold = 155
        }
        reset()
    }

    func reset() {
        reps = 0; feedback = .noBody; smoothedAngle = nil; smoothed = nil
        isDown = false; reachedDepth = false; lastRepAt = nil
        held = 0; lastTS = nil
    }

    func ingest(_ snap: PoseSnapshot) {
        switch kind {
        case .squat:  ingestRep(Self.kneeAngle(snap), snap.timestamp)
        case .pushup: ingestRep(Self.elbowAngle(snap), snap.timestamp)
        case .plank:  ingestPlank(snap)
        }
    }

    private func ingestRep(_ raw: Double?, _ ts: TimeInterval) {
        guard let raw else { feedback = .noBody; return }
        let s = smoothed.map { $0 * (1 - smoothingWeight) + raw * smoothingWeight } ?? raw
        smoothed = s; smoothedAngle = s
        if !isDown {
            if s < depthThreshold { isDown = true; reachedDepth = true; feedback = .bottom }
            else if s < standThreshold { feedback = .descending }
            else { feedback = .standing }
        } else {
            if s > standThreshold {
                if reachedDepth, allowRep(at: ts) { reps += 1; lastRepAt = ts }
                isDown = false; reachedDepth = false; feedback = .standing
            } else if s < depthThreshold { reachedDepth = true; feedback = .bottom }
            else { feedback = .descending }
        }
    }

    private func ingestPlank(_ snap: PoseSnapshot) {
        guard let straight = Self.plankStraightness(snap) else { feedback = .noBody; lastTS = nil; return }
        smoothedAngle = straight.angle
        if straight.inPosition {
            let now = snap.timestamp
            if let last = lastTS { held += min(0.35, now - last) }   // cap per-frame delta
            lastTS = now
            let secs = Int(held)
            if secs > reps { reps = secs; lastRepAt = now }          // one "stone" per second
            feedback = .holding
        } else {
            lastTS = nil                                              // pause the hold, keep banked time
            feedback = .broken
        }
    }

    private func allowRep(at now: TimeInterval) -> Bool {
        guard let last = lastRepAt else { return true }
        return now - last >= minRepInterval
    }

    /// Seeds a fixed state for screenshots/previews. Only invoked behind runtime
    /// demo flags, so it's inert in production (kept out of #if DEBUG so the demo
    /// call sites still compile in Release).
    func debugSeed(reps: Int, feedback: Feedback, angle: Double) {
        self.reps = reps; self.feedback = feedback; self.smoothedAngle = angle
    }

    // MARK: joint angles

    static func kneeAngle(_ s: PoseSnapshot) -> Double? {
        avg([(s.leftHip, s.leftKnee, s.leftAnkle), (s.rightHip, s.rightKnee, s.rightAnkle)])
    }
    static func elbowAngle(_ s: PoseSnapshot) -> Double? {
        avg([(s.leftShoulder, s.leftElbow, s.leftWrist), (s.rightShoulder, s.rightElbow, s.rightWrist)])
    }

    private static func avg(_ triples: [(CGPoint?, CGPoint?, CGPoint?)]) -> Double? {
        var angles: [Double] = []
        for (a, b, c) in triples {
            if let a, let b, let c {
                let ang = angleDeg(a, b, c)
                if ang.isFinite { angles.append(ang) }
            }
        }
        guard !angles.isEmpty else { return nil }
        return angles.reduce(0, +) / Double(angles.count)
    }

    /// Plank: body straight (shoulder–hip–ankle ≈ 180°) AND more horizontal than
    /// vertical (rules out a standing pose).
    static func plankStraightness(_ s: PoseSnapshot) -> (angle: Double, inPosition: Bool)? {
        func mid(_ a: CGPoint?, _ b: CGPoint?) -> CGPoint? {
            guard let a, let b else { return a ?? b }
            return CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        }
        // Ankles are frequently out of frame / undetected in a plank — fall back to
        // knees so the pose still resolves.
        let lower = mid(s.leftAnkle, s.rightAnkle) ?? mid(s.leftKnee, s.rightKnee)
        guard let sh = mid(s.leftShoulder, s.rightShoulder),
              let hp = mid(s.leftHip, s.rightHip),
              let lo = lower else { return nil }
        let angle = angleDeg(sh, hp, lo)
        guard angle.isFinite else { return nil }
        let straight = angle > 140                              // a bit more forgiving than 150
        let horizontal = abs(sh.x - lo.x) >= abs(sh.y - lo.y)   // torso spans wider than tall
        return (angle, straight && horizontal)
    }
}
