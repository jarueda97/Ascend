import SwiftUI

/// Live game state, backed by the loaded campaign + the persistent profile.
/// Screens read the same surface as before, but values are now real & persisted.
@MainActor
final class GameState: ObservableObject {
    @Published var klass: AscendClass
    @Published var streak: Int
    @Published var xp: Int
    @Published var survivors: Int
    @Published var currentDay: Int
    @Published private(set) var currentSector: Int
    @Published private(set) var sector: SectorDef

    private let store: ProfileStore?

    init(store: ProfileStore? = nil) {
        self.store = store
        let p = store?.profile ?? Profile()
        let sec = max(1, p.currentSector)
        currentSector = sec
        sector = CampaignLoader.loadSector(sec)
        klass = p.klass
        streak = p.streak
        xp = p.xp
        survivors = p.survivors
        currentDay = min(max(1, p.currentDay), max(1, CampaignLoader.loadSector(sec).nodes.count) + 1)
    }

    // MARK: Sector-derived

    var sectorIndex: Int { currentSector }
    var sectorName: String { sector.name }
    var totalDays: Int { sector.nodes.count }
    var totalDaysCleared: Int { store?.profile.clearedNodeIds.count ?? (currentDay - 1) }
    var sectorCleared: Bool { currentDay > totalDays }
    var hasNextSector: Bool { currentSector < CampaignLoader.sectorCount() }

    /// After clearing a sector's boss, advance into the next sector (if any).
    func advanceSectorIfComplete() {
        guard sectorCleared, hasNextSector else { return }
        currentSector += 1
        currentDay = 1
        sector = CampaignLoader.loadSector(currentSector)
        guard let store else { return }
        var pr = store.profile
        pr.currentSector = currentSector
        pr.currentDay = 1
        pr.lastShownDay = 1
        store.profile = pr
    }

    var todayNode: LevelDef {
        sector.nodes.first(where: { $0.index == currentDay }) ?? sector.nodes.last ?? sector.nodes[0]
    }
    private var todayMovement: MovementDef? { todayNode.primary }

    var todayVerb: String { todayMovement?.reskin.verb ?? "AFIANZA EL MURO" }
    var todayExercise: String { Self.label(for: todayMovement?.exercise) }
    var todayTarget: Int { max(1, todayNode.target) }

    // Circuit (multi-set) helpers
    var todayMovements: [MovementDef] { todayNode.movements }
    var todaySetCount: Int { max(1, todayMovements.count) }
    var todayTotalReps: Int { todayMovements.reduce(0) { $0 + max(0, $1.targetReps ?? $1.holdSeconds ?? 0) } }
    var todayStory: StoryDef { todayNode.story }
    var todayIsBoss: Bool { todayNode.bossFlag }

    func nodeState(index: Int) -> NodeState {
        if store?.profile.clearedNodeIds.contains(where: { $0 == nodeId(index) }) == true || index < currentDay {
            return .cleared
        }
        if index == currentDay { return .today }
        if sector.nodes.first(where: { $0.index == index })?.bossFlag == true { return .boss }
        return .locked
    }

    enum NodeState { case cleared, today, locked, boss }

    private func nodeId(_ index: Int) -> String {
        sector.nodes.first(where: { $0.index == index })?.id ?? "d\(index)"
    }

    // MARK: Progression

    /// Called when today's workout hits its target. Clears the node, awards XP +
    /// streak, advances the day, and persists.
    func completeToday(reps: Int) {
        let id = todayNode.id
        let wasBoss = todayIsBoss
        streak += 1
        xp += 150
        survivors += wasBoss ? 12 : 3
        currentDay = min(currentDay + 1, totalDays + 1)   // +1 past last = sector done

        guard let store else { return }
        var p = store.profile
        p.klass = klass; p.streak = streak; p.xp = xp; p.survivors = survivors
        p.currentSector = currentSector; p.currentDay = currentDay
        if !p.clearedNodeIds.contains(id) { p.clearedNodeIds.append(id) }
        p.totalReps += reps
        if wasBoss { p.raidsWon += 1 }
        let today = Self.dayString()
        if !p.playedDates.contains(today) { p.playedDates.append(today) }
        store.profile = p
    }

    // MARK: Profile-derived

    var totalReps: Int { store?.profile.totalReps ?? 0 }
    var raidsWon: Int { store?.profile.raidsWon ?? 0 }
    var playedDates: [String] { store?.profile.playedDates ?? [] }
    /// Simple XP leveling: 700 XP per level.
    var level: Int { max(1, xp / 700 + 1) }
    var levelFloorXP: Int { (level - 1) * 700 }
    var levelCeilXP: Int { level * 700 }
    var levelProgress: Double {
        let span = Double(levelCeilXP - levelFloorXP)
        return span > 0 ? Double(xp - levelFloorXP) / span : 0
    }

    static func dayString(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    private func persist(cleared: String? = nil) {
        guard let store else { return }
        var p = store.profile
        p.klass = klass
        p.streak = streak
        p.xp = xp
        p.survivors = survivors
        p.currentSector = currentSector
        p.currentDay = currentDay
        if let cleared, !p.clearedNodeIds.contains(cleared) { p.clearedNodeIds.append(cleared) }
        store.profile = p
    }

    func syncClass(_ k: AscendClass) { klass = k; persist() }

    /// Where the character sprite last stood (drives the map walk animation).
    var lastShownDay: Int { store?.profile.lastShownDay ?? currentDay }
    func markMapSeen() {
        guard let store else { return }
        var p = store.profile
        p.lastShownDay = currentDay
        store.profile = p
    }

    static func label(for exercise: String?) -> String {
        switch exercise {
        case "squat":  return String(localized: "SENTADILLAS")
        case "pushup": return String(localized: "FLEXIONES")
        case "plank":  return String(localized: "PLANCHA")
        case "jack":   return "JUMPING JACKS"
        case "burpee": return "BURPEES"
        default:       return String(localized: "REPS")
        }
    }
}
