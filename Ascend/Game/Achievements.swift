import SwiftUI

/// Milestone badges, evaluated live against GameState progress. No extra
/// persistence — an achievement is "unlocked" when its stat crosses the goal,
/// derived from the same values already tracked in the profile.
struct Achievement: Identifiable {
    let id: String
    let title: LocalizedStringKey
    let glyph: String            // fallback if the patch image is missing
    let imageName: String        // patch art in Assets.xcassets
    let accent: Color
    let goal: Int
    let value: @MainActor (GameState) -> Int

    @MainActor func current(_ g: GameState) -> Int { value(g) }
    @MainActor func isUnlocked(_ g: GameState) -> Bool { value(g) >= goal }
}

enum Achievements {
    static let all: [Achievement] = [
        Achievement(id: "first_day", title: "PRIMER DÍA",         glyph: "◉", imageName: "patch_first_day", accent: AscendColor.green,  goal: 1,    value: { $0.totalDaysCleared }),
        Achievement(id: "builder5",  title: "ALBAÑIL",            glyph: "▦", imageName: "patch_builder",   accent: AscendColor.green,  goal: 5,    value: { $0.totalDaysCleared }),
        Achievement(id: "streak3",   title: "EN RACHA",           glyph: "▲", imageName: "patch_streak3",   accent: AscendColor.amber,  goal: 3,    value: { $0.bestStreak }),
        Achievement(id: "streak7",   title: "IMPARABLE",          glyph: "✦", imageName: "patch_streak7",   accent: AscendColor.amber,  goal: 7,    value: { $0.bestStreak }),
        Achievement(id: "raid1",     title: "1ª INCURSIÓN",       glyph: "▓", imageName: "patch_raid1",     accent: AscendColor.red,    goal: 1,    value: { $0.raidsWon }),
        Achievement(id: "raid2",     title: "SEÑOR DE LA GUERRA", glyph: "☰", imageName: "patch_raid2",     accent: AscendColor.red,    goal: 2,    value: { $0.raidsWon }),
        Achievement(id: "reps100",   title: "MURO x100",          glyph: "■", imageName: "patch_wall",      accent: AscendColor.green,  goal: 100,  value: { $0.totalReps }),
        Achievement(id: "reps500",   title: "CANTERA",            glyph: "◆", imageName: "patch_quarry",    accent: AscendColor.cyan,   goal: 500,  value: { $0.totalReps }),
        Achievement(id: "reps1000",  title: "LEYENDA",            glyph: "★", imageName: "patch_legend",    accent: AscendColor.violet, goal: 1000, value: { $0.totalReps }),
    ]

    @MainActor static func unlockedCount(_ g: GameState) -> Int { all.filter { $0.isUnlocked(g) }.count }
}
