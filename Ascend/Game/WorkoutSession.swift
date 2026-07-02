import SwiftUI

/// Runs a day as a CIRCUIT of movements (sets): exercise → rest → next set → …
/// → done. The wall builds across the WHOLE day (banked reps from finished sets +
/// the current set's reps). Detector-agnostic: each movement names an `exercise`,
/// so push-up/plank detectors slot in later without changing this.
@MainActor
final class WorkoutSession: ObservableObject {
    enum Phase { case exercise, rest, done }

    let movements: [MovementDef]
    @Published private(set) var index = 0
    @Published private(set) var banked = 0          // reps locked in from completed sets
    @Published private(set) var phase: Phase = .exercise
    @Published private(set) var restRemaining = 0

    init(movements: [MovementDef]) {
        self.movements = movements.isEmpty
            ? [MovementDef(exercise: "squat", targetReps: 15, holdSeconds: nil, restSeconds: 0,
                           reskin: Reskin(verb: "AFIANZA EL MURO", meterStyle: "wall", sfx: "clank"))]
            : movements
    }

    var current: MovementDef { movements[min(index, movements.count - 1)] }
    var currentTarget: Int { max(1, current.targetReps ?? current.holdSeconds ?? 1) }
    var currentVerb: String { current.reskin.verb }
    var setCount: Int { movements.count }
    var setNumber: Int { min(index + 1, setCount) }
    var isLastSet: Bool { index >= movements.count - 1 }
    var dayTotal: Int { movements.reduce(0) { $0 + max(0, $1.targetReps ?? $1.holdSeconds ?? 0) } }

    /// Whole-day progress for the wall (finished sets + this set, clamped).
    func dayProgress(currentSetReps: Int) -> Int { banked + min(max(0, currentSetReps), currentTarget) }

    /// Feed the live rep count. Returns true when THIS set just finished (the caller
    /// should reset its rep counter). Advances to rest / next set / done.
    @discardableResult
    func onReps(_ reps: Int) -> Bool {
        guard phase == .exercise, reps >= currentTarget else { return false }
        banked += currentTarget
        if isLastSet {
            phase = .done
        } else if current.restSeconds > 0 {
            restRemaining = current.restSeconds
            phase = .rest
        } else {
            index += 1                 // no rest → straight into next set
        }
        return true
    }

    func tickRest() {
        guard phase == .rest else { return }
        restRemaining -= 1
        if restRemaining <= 0 { advanceAfterRest() }
    }

    func skipRest() { if phase == .rest { advanceAfterRest() } }

    private func advanceAfterRest() {
        index = min(index + 1, movements.count - 1)
        phase = .exercise
    }
}
