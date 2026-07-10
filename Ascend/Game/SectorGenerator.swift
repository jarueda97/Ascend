import Foundation

/// Procedurally generates sectors BEYOND the hand-authored ones so the campaign is
/// endless — the whole point is to keep people showing up, never "finish." Sector 1–3
/// are the authored arc (bundled JSON); sector 4+ are generated here with escalating
/// difficulty and rotating themes/rooftops/reskins. Bilingual (es/en).
enum SectorGenerator {
    private struct Pack {
        let theme: String
        let name, boss, squat, pushup, plank, intro, outro: (es: String, en: String)
    }

    private static let packs: [Pack] = [
        Pack(theme: "wall",
             name:  ("LA MURALLA", "THE RAMPARTS"),   boss: ("EL ARIETE", "THE BATTERING RAM"),
             squat: ("REFUERZA EL MURO", "REINFORCE THE WALL"), pushup: ("LEVANTA LA TORRE", "RAISE THE TOWER"),
             plank: ("SOSTÉN EL PORTÓN", "HOLD THE GATE"),
             intro: ("el perímetro está roto. levántalo.", "the perimeter is breached. rebuild it."),
             outro: ("la muralla resiste una noche más.", "the wall holds one more night.")),
        Pack(theme: "grid",
             name:  ("EL REACTOR", "THE REACTOR"),     boss: ("EL APAGÓN", "THE BLACKOUT"),
             squat: ("CARGA EL NÚCLEO", "CHARGE THE CORE"), pushup: ("CONECTA LA LÍNEA", "CONNECT THE LINE"),
             plank: ("ESTABILIZA EL FLUJO", "STABILIZE THE FLOW"),
             intro: ("la energía vuelve a fallar. restáurala.", "the power is failing again. restore it."),
             outro: ("las luces vuelven a encenderse.", "the lights come back on.")),
        Pack(theme: "fields",
             name:  ("EL VERGEL", "THE ORCHARD"),      boss: ("LA SEQUÍA", "THE DROUGHT"),
             squat: ("ARA LA TIERRA", "TILL THE SOIL"), pushup: ("CARGA LA COSECHA", "HAUL THE HARVEST"),
             plank: ("SOSTÉN EL CANAL", "HOLD THE CHANNEL"),
             intro: ("la tierra pide manos. trabájala.", "the land needs hands. work it."),
             outro: ("los campos dan fruto otra vez.", "the fields bear fruit again.")),
        Pack(theme: "water",
             name:  ("EL ACUEDUCTO", "THE AQUEDUCT"),  boss: ("LA CRECIDA", "THE FLOOD"),
             squat: ("ABRE EL CAUCE", "OPEN THE CHANNEL"), pushup: ("SELLA LA FUGA", "SEAL THE LEAK"),
             plank: ("CONTÉN LA PRESA", "HOLD THE DAM"),
             intro: ("el agua no llega al Refugio. tráela.", "water isn't reaching the Shelter. bring it."),
             outro: ("el agua corre limpia de nuevo.", "clean water runs again.")),
    ]

    // Each normal day is a circuit of (exercise, base amount).
    private static let circuits: [[(String, Int)]] = [
        [("squat", 16), ("squat", 14)],
        [("pushup", 12), ("squat", 16)],
        [("plank", 22), ("squat", 16)],
        [("squat", 18), ("squat", 16), ("squat", 14)],
        [("pushup", 14), ("plank", 22)],
        [("squat", 18), ("plank", 26)],
        [("squat", 20), ("pushup", 16)],
        [("squat", 18), ("pushup", 14), ("plank", 22)],
    ]

    static func make(index: Int, english: Bool) -> SectorDef {
        let pack = packs[(index - 1) % packs.count]
        let cycle = (index - 1) / packs.count + 1
        let scale = 1.0 + 0.05 * Double(index - 1)              // gentle escalation
        func amt(_ base: Int) -> Int { max(6, Int((Double(base) * scale).rounded())) }
        func L(_ p: (es: String, en: String)) -> String { english ? p.en : p.es }

        func move(_ ex: String, _ base: Int, last: Bool) -> MovementDef {
            let rest = last ? 0 : 20
            switch ex {
            case "pushup": return MovementDef(exercise: "pushup", targetReps: amt(base), holdSeconds: nil, restSeconds: rest, reskin: Reskin(verb: L(pack.pushup), meterStyle: "forge", sfx: "clang"))
            case "plank":  return MovementDef(exercise: "plank",  targetReps: nil, holdSeconds: amt(base), restSeconds: rest, reskin: Reskin(verb: L(pack.plank),  meterStyle: "hold",  sfx: "hum"))
            default:       return MovementDef(exercise: "squat",  targetReps: amt(base), holdSeconds: nil, restSeconds: rest, reskin: Reskin(verb: L(pack.squat),  meterStyle: "wall",  sfx: "clank"))
            }
        }

        var nodes: [LevelDef] = []
        for i in 1...8 {
            let circ = circuits[(i - 1) % circuits.count]
            let mvs = circ.enumerated().map { j, m in move(m.0, m.1, last: j == circ.count - 1) }
            nodes.append(LevelDef(id: "s\(index)-d\(i)", index: i, bossFlag: false,
                story: StoryDef(intro: [L(pack.intro)], outro: [L(pack.outro)], bossName: nil),
                movements: mvs,
                starThresholds: StarThresholds(form: 0.75, noStop: true)))
        }
        // Boss day
        let bossName = L(pack.boss) + (cycle > 1 ? " \(cycle)" : "")
        nodes.append(LevelDef(id: "s\(index)-d9", index: 9, bossFlag: true,
            story: StoryDef(
                intro: english ? ["\(bossName) descends on the sector —", "hold the line."]
                               : ["\(bossName) cae sobre el sector —", "aguanta la línea."],
                outro: english ? ["\(bossName) is broken. the sector survives."]
                               : ["\(bossName) queda roto. el sector sobrevive."],
                bossName: bossName),
            movements: [move("squat", 22, last: false), move("pushup", 18, last: false),
                        move("plank", 30, last: false), move("squat", 20, last: true)],
            starThresholds: StarThresholds(form: 0.85, noStop: true)))

        let name = L(pack.name) + (cycle > 1 ? " " + roman(cycle) : "")
        return SectorDef(id: "sector-\(index)", name: name, theme: pack.theme, nodes: nodes)
    }

    private static func roman(_ n: Int) -> String {
        let table: [(Int, String)] = [(10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")]
        var n = n, out = ""
        for (v, sym) in table { while n >= v { out += sym; n -= v } }
        return out
    }
}
