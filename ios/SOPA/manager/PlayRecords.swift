import Foundation

enum DailyPuzzle {
    // #1 = 2026-01-01 UTC. Match this indexing and the published daily.json on every client.
    static let epoch = 20_454
    static let catalog: [String] = {
        guard let url = Bundle.main.url(forResource: "daily", withExtension: "json", subdirectory: "levels"),
              let data = try? Data(contentsOf: url),
              let entries = try? JSONDecoder().decode([String].self, from: data), !entries.isEmpty else {
            preconditionFailure("Missing daily puzzle catalog")
        }
        return entries
    }()

    static func number(at date: Date) -> Int {
        Int(floor(date.timeIntervalSince1970 / 86_400)) - epoch + 1
    }

    static func end(of day: Int) -> Date {
        Date(timeIntervalSince1970: Double(day + epoch) * 86_400)
    }

    static func level(for day: Int) -> Level {
        let n = catalog.count
        let entry = Array(catalog[((day - 1) % n + n) % n])
        let rows = stride(from: 1, through: 31, by: 6).map { String(entry[$0..<($0 + 6)]) }
        let count = entry.dropFirst().filter { "acuegi".contains($0) }.count
        let header = [String(day), String(entry[0]), String(count), "#"]
        return LevelTranslator().fromString(levelLines: header + rows)
    }
}

struct DailyResult: Codable, Equatable {
    let moves: Int
    let target: Int

    var stars: Int { StarCalculator().getStars(neededMoves: moves, minimumMoves: target) }

    func share(day: Int, streak: Int) -> String {
        let rating = String(repeating: "⭐", count: stars)
        let title = localized("SOPA Daily #%d", day)
        let score = localized("%d moves · Target %d", moves, target)
        let days = localized(streak == 1 ? "%d day" : "%d days", streak)
        return "🧩 \(title)\n\(rating)\n\(score)\n🔥 \(days)"
    }
}

struct DailyStats {
    let streak: Int
    let longest: Int
    let solved: Int

    init(results: [Int: DailyResult], today: Int) {
        let days = results.keys.filter { $0 <= today }.sorted()
        var run = 0, best = 0
        var previous: Int?
        for day in days {
            run = previous == day - 1 ? run + 1 : 1
            previous = day
            best = max(best, run)
        }
        streak = previous == today || previous == today - 1 ? run : 0
        longest = best
        solved = days.count
    }
}

// Save moves rather than duplicating the mutable board. Replaying restores Undo
// and the move count. Never replay a save on top of a changed level definition.
final class PlayRecords {
    let defaults: UserDefaults
    private let dailyKey = "sopa.daily.results.v1"
    private let resumeKey = "sopa.resume.id"
    private struct Draft: Codable {
        let original: String
        let moves: [Shift]
        let hintedPositions: Set<String>? // Absent in older drafts.
    }

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    var results: [Int: DailyResult] {
        get {
            guard let data = defaults.data(forKey: dailyKey) else { return [:] }
            return (try? JSONDecoder().decode([Int: DailyResult].self, from: data)) ?? [:]
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) { defaults.set(data, forKey: dailyKey) }
        }
    }

    var resumeID: Int? { defaults.object(forKey: resumeKey) as? Int }

    func hasDraft(_ id: Int) -> Bool {
        defaults.data(forKey: "sopa.level.draft.\(id)") != nil
    }

    func hasDailyDraft(for day: Int) -> Bool {
        guard let data = defaults.data(forKey: "sopa.daily.draft"),
              let draft = try? JSONDecoder().decode(Draft.self, from: data) else { return false }
        return draft.original == DailyPuzzle.level(for: day).description
    }

    func restore(_ round: Round) {
        guard round.mode == .level || round.mode == .daily, let id = round.level.id else { return }
        let key = round.mode == .daily ? "sopa.daily.draft" : "sopa.level.draft.\(id)"
        if let data = defaults.data(forKey: key), !replay(data, on: round) {
            round.restart()
            defaults.removeObject(forKey: key)
            if round.mode == .level && resumeID == id { defaults.removeObject(forKey: resumeKey) }
        }
        round.didChange = { [weak self] current in
            guard let self else { return }
            if current.solved || (current.moves == 0 && current.hintedPositions.isEmpty) {
                defaults.removeObject(forKey: key)
                if current.mode == .level && resumeID == id { defaults.removeObject(forKey: resumeKey) }
            } else {
                let draft = Draft(original: current.original.description, moves: current.history,
                                  hintedPositions: current.hintedPositions.isEmpty ? nil : current.hintedPositions)
                if let data = try? JSONEncoder().encode(draft) {
                    defaults.set(data, forKey: key)
                    if current.mode == .level { defaults.set(id, forKey: resumeKey) }
                }
            }
        }
    }

    private func replay(_ data: Data, on round: Round) -> Bool {
        guard let draft = try? JSONDecoder().decode(Draft.self, from: data),
              draft.original == round.original.description else { return false }
        round.restoreHints(draft.hintedPositions ?? [])
        guard !draft.moves.isEmpty || !round.hintedPositions.isEmpty else { return false }
        for shift in draft.moves {
            guard round.move(shift), !round.solved else { return false }
        }
        return true
    }
}
