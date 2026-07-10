import SwiftUI

/// Persistent player profile. Codable → UserDefaults so progress, class choice,
/// onboarding answers, and subscription cache survive relaunches. (SwiftData can
/// swap in later; this is the same data with less ceremony.)
struct Profile: Codable {
    var klass: AscendClass = .bastion
    var streak: Int = 0
    var bestStreak: Int = 0            // longest streak ever (achievements use this, so they never re-lock)
    var lastPlayedDate: String? = nil  // "yyyy-MM-dd" of the last cleared day (drives the daily streak)
    var xp: Int = 0
    var survivors: Int = 0
    var currentSector: Int = 1
    var currentDay: Int = 1
    var lastShownDay: Int = 1          // where the character sprite last stood on the map (for the walk animation)
    var clearedNodeIds: [String] = []
    var totalReps: Int = 0
    var raidsWon: Int = 0
    var playedDates: [String] = []     // "yyyy-MM-dd" of each completed day (for the week strip)

    // Endless (LA HORDA) — optionals so profiles saved before this feature still decode.
    var lastEndlessDate: String? = nil // "yyyy-MM-dd" of the last run; gates one run per day
    var endlessBest: Int? = nil        // best run score (total verified reps)
    var endlessRuns: Int? = nil        // lifetime run count
    var lastEndlessScore: Int? = nil   // most recent run's score (re-stamped on alias change)
    var hordaAlias: String? = nil      // display name on the global CloudKit board

    // Onboarding
    var onboardingDone: Bool = false
    var introSeen: Bool = false        // the campaign intro cinematic (plays once)
    var goal: String? = nil
    var fitnessLevel: String? = nil
    var daysPerWeek: Int? = nil
    var painPoints: [String] = []

    // Calibration (tuned squat depth range, degrees) — optional future use
    var calibratedStand: Double? = nil
    var calibratedBottom: Double? = nil
}

@MainActor
final class ProfileStore: ObservableObject {
    @Published var profile: Profile { didSet { save() } }

    private let key = "ascend.profile.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let p = try? JSONDecoder().decode(Profile.self, from: data) {
            profile = p
        } else {
            profile = Profile()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func reset() { profile = Profile() }
}
