import Foundation
import Observation

// Store only durable progress. No draft moves, play metrics or tester reports.
struct ProgressSnapshot: Codable, Equatable {
    struct Result: Codable, Equatable {
        var moves: Int
        var stars: Int
    }
    var levels: [Int: Result] = [:]
    var days: [Int: DailyResult] = [:]
    var points = 0
    var solved = 0

    mutating func merge(_ other: ProgressSnapshot) {
        for (id, result) in other.levels where Campaign.ids.contains(id) &&
            (1...32767).contains(result.moves) && (1...3).contains(result.stars) {
            let best = levels[id] ?? result
            levels[id] = Result(moves: min(best.moves, result.moves), stars: max(best.stars, result.stars))
        }
        for (day, result) in other.days where day > 0 && result.moves > 0 && result.target > 0 {
            if let old = days[day], old.moves <= result.moves { continue }
            days[day] = result
        }
        if other.points > points || (other.points == points && other.solved > solved) {
            points = other.points
            solved = other.solved
        }
    }
}

@Observable final class CloudProgress {
    private let prefix = "sopa.progress.v1."
    private let defaults: UserDefaults
    private(set) var enabled: Bool
    private(set) var message = "Off"
    private let slot: String

    init(defaults: UserDefaults) {
        self.defaults = defaults
        enabled = defaults.bool(forKey: "sopa.cloud")
        slot = defaults.string(forKey: "sopa.cloud.slot") ?? UUID().uuidString
    }

    func toggle(_ value: Bool, session: GameSession) {
        enabled = value
        defaults.set(value, forKey: "sopa.cloud")
        if value { synchronize(session) } else { message = "Off" }
    }

    func changed(_ note: Notification, session: GameSession) {
        guard enabled else { return }
        let reason = note.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int
        if reason == NSUbiquitousKeyValueStoreAccountChange {
            toggle(false, session: session)
            message = "Account changed. Enable sync again to merge progress."
        } else if reason == NSUbiquitousKeyValueStoreQuotaViolationChange {
            message = "iCloud storage limit reached"
        } else {
            synchronize(session)
        }
    }

    func synchronize(_ session: GameSession) {
        guard enabled else { return }
        guard FileManager.default.ubiquityIdentityToken != nil else {
            message = "iCloud unavailable. Progress stays on this device."
            return
        }
        let store = NSUbiquitousKeyValueStore.default
        guard store.synchronize() else { message = "Sync pending"; return }
        defaults.set(slot, forKey: "sopa.cloud.slot")
        // A separate key per installation protects offline progress from competing writers.
        let key = prefix + slot
        var combined = session.snapshot
        var previous: ProgressSnapshot?
        for (name, value) in store.dictionaryRepresentation where name.hasPrefix(prefix) {
            guard let data = value as? Data,
                  let progress = try? JSONDecoder().decode(ProgressSnapshot.self, from: data) else { continue }
            combined.merge(progress)
            if name == key { previous = progress }
        }
        session.apply(combined)
        if previous != combined {
            guard let data = try? JSONEncoder().encode(combined) else { message = "Sync pending"; return }
            store.set(data, forKey: key)
        }
        message = "iCloud sync enabled"
    }
}
