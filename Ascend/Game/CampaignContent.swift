import Foundation

// Codable models for the bundled campaign JSON (Ascend/Content/sectorN.json).
// Content is data so the whole story/program can be tuned without a build.

struct SectorDef: Decodable, Identifiable {
    let id: String
    let name: String
    let theme: String
    let nodes: [LevelDef]
}

struct LevelDef: Decodable, Identifiable {
    let id: String
    let index: Int
    let bossFlag: Bool
    let story: StoryDef
    let movements: [MovementDef]
    let starThresholds: StarThresholds?

    var primary: MovementDef? { movements.first }
    /// Reps to clear (rep target, or hold seconds for holds).
    var target: Int { primary?.targetReps ?? primary?.holdSeconds ?? 0 }
}

struct StoryDef: Decodable {
    let intro: [String]
    let outro: [String]
    let bossName: String?

    var introText: String { intro.joined(separator: " ") }
    var outroText: String { outro.joined(separator: " ") }
}

struct MovementDef: Decodable {
    let exercise: String
    let targetReps: Int?
    let holdSeconds: Int?
    let restSeconds: Int
    let reskin: Reskin
}

struct Reskin: Decodable {
    let verb: String
    let meterStyle: String
    let sfx: String
}

struct StarThresholds: Decodable {
    let form: Double?
    let noStop: Bool?
}

enum CampaignLoader {
    /// Loads Sector 1 from the bundle, picking the localized content file for the
    /// current language (English → sector1_en, otherwise Spanish sector1). Falls
    /// back to a tiny built-in sector if the resource is missing.
    static func loadSector1() -> SectorDef {
        let english = Locale.current.language.languageCode?.identifier == "en"
        let names = english ? ["sector1_en", "sector1"] : ["sector1", "sector1_en"]
        for name in names {
            if let url = Bundle.main.url(forResource: name, withExtension: "json"),
               let data = try? Data(contentsOf: url),
               let sector = try? JSONDecoder().decode(SectorDef.self, from: data) {
                return sector
            }
        }
        return fallback
    }

    private static let fallback = SectorDef(
        id: "sector-1", name: "EL MURO", theme: "wall",
        nodes: [
            LevelDef(id: "s1-d1", index: 1, bossFlag: false,
                     story: StoryDef(intro: ["afianza el muro."], outro: ["el muro aguanta."], bossName: nil),
                     movements: [MovementDef(exercise: "squat", targetReps: 15, holdSeconds: nil, restSeconds: 0,
                                             reskin: Reskin(verb: "AFIANZA EL MURO", meterStyle: "wall", sfx: "clank"))],
                     starThresholds: nil)
        ])
}
