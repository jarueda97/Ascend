import CloudKit
import SwiftUI

/// LA HORDA global leaderboard on CloudKit's public database — no Game Center,
/// no sign-in screen. Identity is an anonymous per-install ID; players pick an
/// alias for display. Two record types:
///   HordaScore — one per player per day (recordName "<pid>-<day>") → daily board
///   HordaBest  — one per player      (recordName "best-<pid>")    → all-time board
/// Writes upsert with .allKeys so re-submits and alias changes overwrite cleanly.
/// Reads work without an iCloud account (public DB); writes require one and
/// degrade silently — the score is always persisted locally first.
@MainActor
final class HordaBoard: ObservableObject {
    static let shared = HordaBoard()

    struct Entry: Identifiable {
        let id: String
        let alias: String
        let score: Int
        let isMe: Bool
    }

    enum Phase {
        case idle, loading
        case entries([Entry])
        case error(String)
    }

    @Published private(set) var daily: Phase = .idle
    @Published private(set) var allTime: Phase = .idle
    @Published private(set) var lastSubmitOK = false

    private static let containerID = "iCloud.com.chidorilabs.ascend"
    private var db: CKDatabase { CKContainer(identifier: Self.containerID).publicCloudDatabase }

    /// Anonymous, per-install player identity (survives relaunches, not reinstalls).
    static var playerID: String {
        let key = "ascend.horda.playerID"
        if let id = UserDefaults.standard.string(forKey: key) { return id }
        let id = UUID().uuidString
        UserDefaults.standard.set(id, forKey: key)
        return id
    }

    // MARK: - Submit

    /// Fire-and-forget: the run summary never blocks on the network.
    func submit(score: Int, alias: String, day: String) {
        guard score > 0 else { return }
        lastSubmitOK = false
        Task {
            do { try await upsert(score: score, alias: alias, day: day); lastSubmitOK = true }
            catch { lastSubmitOK = false }
        }
    }

    /// Re-stamp server records after an alias change so old scores show the new name.
    func aliasChanged(_ alias: String, best: Int, todayScore: Int?, day: String) {
        Task {
            if let todayScore, todayScore > 0 {
                try? await upsert(score: todayScore, alias: alias, day: day)
            } else if best > 0 {
                _ = try? await db.modifyRecords(saving: [Self.bestRecord(score: best, alias: alias)],
                                                deleting: [], savePolicy: .allKeys, atomically: false)
            }
        }
    }

    private func upsert(score: Int, alias: String, day: String) async throws {
        guard try await CKContainer(identifier: Self.containerID).accountStatus() == .available else {
            throw CKError(.notAuthenticated)
        }
        let pid = Self.playerID
        let rec = CKRecord(recordType: "HordaScore", recordID: .init(recordName: "\(pid)-\(day)"))
        rec["alias"] = alias
        rec["score"] = score
        rec["day"] = day
        rec["playerID"] = pid
        // All-time best: only ever raise the score, but always refresh the alias.
        let previous = (try? await db.record(for: Self.bestRecordID))?["score"] as? Int ?? 0
        let best = Self.bestRecord(score: max(score, previous), alias: alias)
        _ = try await db.modifyRecords(saving: [rec, best], deleting: [],
                                       savePolicy: .allKeys, atomically: false)
    }

    private static var bestRecordID: CKRecord.ID { .init(recordName: "best-\(playerID)") }

    private static func bestRecord(score: Int, alias: String) -> CKRecord {
        let rec = CKRecord(recordType: "HordaBest", recordID: bestRecordID)
        rec["alias"] = alias
        rec["score"] = score
        rec["playerID"] = playerID
        return rec
    }

    // MARK: - Boards

    func load(day: String) {
        daily = .loading
        allTime = .loading
        Task {
            daily = await fetch(type: "HordaScore", predicate: NSPredicate(format: "day == %@", day))
            allTime = await fetch(type: "HordaBest", predicate: NSPredicate(format: "score > 0"))
        }
    }

    private func fetch(type: String, predicate: NSPredicate) async -> Phase {
        let query = CKQuery(recordType: type, predicate: predicate)
        query.sortDescriptors = [NSSortDescriptor(key: "score", ascending: false)]
        do {
            let (results, _) = try await db.records(matching: query, inZoneWith: nil,
                                                    desiredKeys: nil, resultsLimit: 100)
            let me = Self.playerID
            let entries = results.compactMap { id, result -> Entry? in
                guard let r = try? result.get() else { return nil }
                return Entry(id: id.recordName,
                             alias: r["alias"] as? String ?? "???",
                             score: r["score"] as? Int ?? 0,
                             isMe: (r["playerID"] as? String) == me)
            }
            return .entries(entries)
        } catch let e as CKError where e.code == .unknownItem || e.code == .invalidArguments {
            return .entries([])   // record type not on the server yet — empty board, not an error
        } catch {
            return .error(String(localized: "SIN CONEXIÓN · REINTENTA"))
        }
    }
}
