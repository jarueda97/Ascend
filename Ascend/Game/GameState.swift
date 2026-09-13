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
    var hasNextSector: Bool { true }   // endless — sectors 4+ generate procedurally, so there is always a next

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
        sector.nodes.first(where: { $0.index == currentDay }) ?? sector.nodes.last ?? Self.placeholderNode
    }
    private static let placeholderNode = LevelDef(id: "empty", index: 1, bossFlag: false,
        story: StoryDef(intro: [], outro: [], bossName: nil), movements: [], starThresholds: nil)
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
        let unlockedBefore = Achievements.unlockedCount(self)
        let levelBefore = level

        // Real daily streak: +1 on the first clear of a NEW calendar day, reset to 1
        // if a day was missed. Same-day extra clears don't inflate it.
        let today = Self.dayString()
        let yesterday = Self.dayString(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        let last = store?.profile.lastPlayedDate
        if last == today {           // already cleared today — streak unchanged
        } else if last == yesterday { streak += 1
        } else { streak = 1 }        // first ever, or a day was missed → reset

        Analytics.track("level_completed", ["sector": currentSector, "day": currentDay, "reps": reps, "boss": wasBoss, "streak": streak])
        xp += 150
        survivors += wasBoss ? 12 : 3
        currentDay = min(currentDay + 1, totalDays + 1)   // +1 past last = sector done

        guard let store else { return }
        var p = store.profile
        p.klass = klass; p.streak = streak; p.xp = xp; p.survivors = survivors
        p.bestStreak = max(p.bestStreak, streak)
        p.lastPlayedDate = today
        p.currentSector = currentSector; p.currentDay = currentDay
        if !p.clearedNodeIds.contains(id) { p.clearedNodeIds.append(id) }
        p.totalReps += reps
        if wasBoss { p.raidsWon += 1 }
        if !p.playedDates.contains(today) { p.playedDates.append(today) }
        store.profile = p

        // Refresh streak reminders now that today is cleared.
        StreakNotifier.refresh(streak: currentStreak, completedToday: true)

        // Reward sound for a newly-earned badge or level-up (silent until the SFX file exists).
        if Achievements.unlockedCount(self) > unlockedBefore {
            AudioManager.shared.sfx("unlock")
        } else if level > levelBefore {
            AudioManager.shared.sfx("levelup")
        }
    }

    // MARK: Endless (LA HORDA)

    var endlessBest: Int { store?.profile.endlessBest ?? 0 }
    var endlessPlayedToday: Bool { store?.profile.lastEndlessDate == Self.dayString() }

    /// Burn today's run the moment it starts — one run per day, no retry-scumming
    /// a better score (killing the app mid-run forfeits the day).
    func startEndlessRun() {
        Analytics.track("endless_started")
        guard let store else { return }
        var p = store.profile
        p.lastEndlessDate = Self.dayString()
        store.profile = p
    }

    /// Bank the run: local best + lifetime reps + a bit of XP, then the global board.
    func completeEndlessRun(score: Int) {
        Analytics.track("endless_completed", ["score": score])
        xp += min(300, score)
        if let store {
            var p = store.profile
            p.xp = xp
            p.endlessBest = max(p.endlessBest ?? 0, score)
            p.endlessRuns = (p.endlessRuns ?? 0) + 1
            p.lastEndlessScore = score
            p.totalReps += score
            store.profile = p
        }
        HordaBoard.shared.submit(score: score, alias: hordaAlias ?? String(localized: "SUPERVIVIENTE"),
                                 day: Self.dayString())
    }

    var hordaAlias: String? { store?.profile.hordaAlias }

    /// Save the player's board alias and re-stamp any scores already on the server.
    func setHordaAlias(_ alias: String) {
        guard let store else { return }
        let clean = String(alias.trimmingCharacters(in: .whitespacesAndNewlines).uppercased().prefix(12))
        guard !clean.isEmpty else { return }
        var p = store.profile
        p.hordaAlias = clean
        store.profile = p
        HordaBoard.shared.aliasChanged(clean, best: endlessBest,
                                       todayScore: endlessPlayedToday ? p.lastEndlessScore : nil,
                                       day: Self.dayString())
    }

    // MARK: Art (Kling-generated pixel sets in Assets.xcassets)

    /// Boss portrait for the current sector — bundled sectors have unique bosses,
    /// procedural sectors map by theme pack.
    var bossArtName: String {
        switch currentSector {
        case 1: return "boss_saqueadores"
        case 2: return "boss_centinela"
        case 3: return "boss_plaga"
        default:
            switch sector.theme {
            case "grid":   return "boss_apagon"
            case "fields": return "boss_sequia"
            case "water":  return "boss_crecida"
            default:       return "boss_ariete"   // wall
            }
        }
    }

    /// Story-card scene for the current sector's theme.
    var sceneArtName: String {
        switch sector.theme {
        case "grid":   return "scene_grid"
        case "fields": return "scene_fields"
        case "water":  return "scene_water"
        default:       return "scene_wall"
        }
    }

    // MARK: Profile-derived

    var totalReps: Int { store?.profile.totalReps ?? 0 }
    var raidsWon: Int { store?.profile.raidsWon ?? 0 }
    var playedDates: [String] { store?.profile.playedDates ?? [] }

    /// Live streak for display/notifications: the stored streak if the last cleared
    /// day was today or yesterday, else 0 (a missed day broke it).
    var currentStreak: Int {
        guard let last = store?.profile.lastPlayedDate else { return streak }
        let today = Self.dayString()
        let yesterday = Self.dayString(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        return (last == today || last == yesterday) ? streak : 0
    }
    /// Longest streak ever — achievements use this so a streak badge never re-locks.
    var bestStreak: Int { store?.profile.bestStreak ?? streak }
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
