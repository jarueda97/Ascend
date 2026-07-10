import SwiftUI

/// LA HORDA — one endless run: waves of a single movement (squats) that
/// escalate forever, +15% volume per wave. Score = every verified rep in the
/// run (banked waves + the live wave). There is no final wave — the run ends
/// when the player retreats.
@MainActor
final class EndlessSession: ObservableObject {
    enum Phase { case exercise, rest, over }

    @Published private(set) var wave = 1            // 1-based
    @Published private(set) var banked = 0          // reps locked in from completed waves
    @Published private(set) var phase: Phase = .exercise
    @Published private(set) var restRemaining = 0

    private let restSeconds = 15

    var current: MovementDef { Self.movement(forWave: wave) }
    var next: MovementDef { Self.movement(forWave: wave + 1) }
    var currentTarget: Int { max(1, current.targetReps ?? current.holdSeconds ?? 1) }
    var currentVerb: String { current.reskin.verb }

    /// Run score so far, including the live wave's reps.
    func score(currentReps: Int) -> Int { banked + min(max(0, currentReps), currentTarget) }

    /// Feed the live rep count. Returns true when THIS wave just finished (the
    /// caller should reset its rep counter). Moves into rest before the next wave.
    @discardableResult
    func onReps(_ reps: Int) -> Bool {
        guard phase == .exercise, reps >= currentTarget else { return false }
        banked += currentTarget
        restRemaining = restSeconds
        phase = .rest
        return true
    }

    func tickRest() {
        guard phase == .rest else { return }
        restRemaining -= 1
        if restRemaining <= 0 { nextWave() }
    }

    func skipRest() { if phase == .rest { nextWave() } }

    /// Player retreats — bank the live wave's reps and end the run.
    func retreat(currentReps: Int) {
        guard phase != .over else { return }
        if phase == .exercise { banked += min(max(0, currentReps), currentTarget) }
        phase = .over
    }

    private func nextWave() {
        wave += 1
        phase = .exercise
    }

    /// Wave n: squats only — one movement for the whole run, +15% volume per wave.
    static func movement(forWave wave: Int) -> MovementDef {
        let scale = 1.0 + 0.15 * Double(wave - 1)
        let reps = max(6, Int((12.0 * scale).rounded()))
        return MovementDef(exercise: "squat", targetReps: reps, holdSeconds: nil, restSeconds: 15,
                           reskin: Reskin(verb: String(localized: "APLASTA LA HORDA"), meterStyle: "wall", sfx: "clank"))
    }
}
