import SwiftUI

/// Minimal shared state for the El Rebrote prototype flow. Real persistence
/// (SwiftData) + JSON campaign loading come later; this is enough to wire the
/// screens into a navigable demo.
@MainActor
final class GameState: ObservableObject {
    @Published var klass: AscendClass = .bastion
    @Published var streak: Int = 12
    @Published var xp: Int = 4250
    @Published var survivors: Int = 12

    // Current sector / node context (Sector 1 · El Muro)
    let sectorIndex = 1
    let sectorName = "EL MURO"
    let totalDays = 9
    @Published var currentDay = 4

    // Today's node target (drives the workout + briefing)
    let todayVerb = "AFIANZA EL MURO"
    let todayExercise = "SENTADILLAS"
    let todayTarget = 40
}
