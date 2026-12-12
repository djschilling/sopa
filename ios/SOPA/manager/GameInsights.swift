import Foundation
import Observation

struct PlayMetrics: Codable {
    var attempts = 0, solved = 0, unassisted = 0, moves = 0, hints = 0
    var restarts = 0, undos = 0, exits = 0, stars = 0
    var seconds: TimeInterval = 0
}

struct BlitzStats {
    var perfect = 0, bonus = 0, peak = 1

    mutating func add(_ result: JustPlayResult, perfect solvedAtTarget: Bool) {
        if solvedAtTarget { perfect += 1 }
        bonus += result.extraTime
        peak = max(peak, result.multiplier)
    }
}

@Observable final class GameInsights {
    enum Event { case move, undo, hint, restart }
    private let defaults: UserDefaults
    private let key = "sopa.metrics.v1"
    private let now: () -> Date
    private var since: Date?
    private weak var activeRound: Round?
    private(set) var totals: [Int: PlayMetrics]
    // Positive keys are stable campaign IDs. Other modes only contribute to device totals.
    private func key(for round: Round) -> Int {
        switch round.mode {
        case .level: round.level.id ?? 0
        case .timed: -1
        case .daily: -2
        case .practice: -3
        case .tutorial: -4
        }
    }

    init(defaults: UserDefaults, now: @escaping () -> Date) {
        self.defaults = defaults
        self.now = now
        totals = defaults.data(forKey: key).flatMap { try? JSONDecoder().decode([Int: PlayMetrics].self, from: $0) } ?? [:]
    }

    var summary: PlayMetrics {
        totals.values.reduce(into: PlayMetrics()) { sum, level in
            sum.solved += level.solved
            sum.moves += level.moves
            sum.hints += level.hints
            sum.seconds += level.seconds
        }
    }

    var campaign: PlayMetrics {
        totals.filter { $0.key > 0 }.values.reduce(into: PlayMetrics()) { sum, level in
            sum.solved += level.solved
            sum.unassisted += level.unassisted
        }
    }

    private func record(_ round: Round, _ update: (inout PlayMetrics) -> Void) {
        let id = key(for: round)
        var row = totals[id] ?? PlayMetrics()
        if let since {
            let time = now()
            row.seconds += max(0, time.timeIntervalSince(since))
            self.since = time
        }
        update(&row)
        totals[id] = row
        if let data = try? JSONEncoder().encode(totals) { defaults.set(data, forKey: key) }
    }

    func begin(_ round: Round, active: Bool) {
        guard round.mode != .tutorial else { return }
        activeRound = round
        since = active ? now() : nil
        record(round) { $0.attempts += 1 }
        round.onAction = { [weak self, weak round] event in
            guard let self, let round, activeRound === round else { return }
            record(round) { row in
                switch event {
                case .move:
                    row.moves += 1
                    if round.solved {
                        row.solved += 1
                        if round.hintedPositions.isEmpty { row.unassisted += 1 }
                        if round.mode == .level { row.stars += round.availableStars }
                    }
                case .hint: row.hints += 1
                case .restart: row.restarts += 1; row.attempts += 1
                case .undo: row.undos += 1
                }
            }
            if round.solved { self.activeRound = nil; self.since = nil }
        }
    }

    func setActive(_ active: Bool) {
        guard let round = activeRound else { return }
        if !active { record(round) { _ in }; since = nil }
        else if since == nil { since = now() }
    }

    func leave() {
        guard let round = activeRound else { return }
        record(round) { $0.exits += 1 }
        activeRound = nil
        since = nil
    }

    func csv(infos: [LevelInfo]) -> String {
        var lines = ["level,file_id,attempts,seconds,moves,hints,restarts,undos,exits,solves,unassisted,stars_total,best_stars"]
        for (index, info) in infos.enumerated() {
            let r = totals[info.levelId] ?? PlayMetrics()
            let fields = [index + 1, info.levelId, r.attempts, Int(r.seconds), r.moves, r.hints,
                          r.restarts, r.undos, r.exits, r.solved, r.unassisted, r.stars, info.stars]
            lines.append(fields.map(String.init).joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }
}

enum LevelScope: Hashable {
    case overview, chapter(Int), missing, drafts
}

struct ChapterProgress {
    let index: Int
    let solved: Int
    let stars: Int
    var chapter: Campaign.Chapter { Campaign.chapters[index] }
    var finished: Bool { solved == chapter.ids.count }
    var perfect: Bool { stars == chapter.ids.count * 3 }
    init(index: Int, infos: [LevelInfo]) {
        self.index = index
        let ids = Set(Campaign.chapters[index].ids)
        let levels = infos.filter { ids.contains($0.levelId) && $0.fewestMoves >= 0 }
        solved = levels.count
        stars = levels.reduce(0) { $0 + $1.stars }
    }
}
