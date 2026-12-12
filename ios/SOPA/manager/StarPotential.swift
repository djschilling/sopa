import Foundation

// A four-bit cell makes a whole campaign board fit in one UInt64.
// Row and column shifts are reversible, so we can search from both ends.
enum StarPotential {
    private static let goals: [String: Set<UInt64>] = {
        guard let url = Bundle.main.url(forResource: "goals", withExtension: "json", subdirectory: "levels"),
              let data = try? Data(contentsOf: url),
              let all = try? JSONDecoder().decode([String: [String]].self, from: data) else { return [:] }
        return all.mapValues { Set($0.map(pack)) }
    }()

    private static func pack(_ board: String) -> UInt64 {
        // Map u to 4 to distinguish it from e (both end in hex 5).
        board.utf8.reduce(0) { ($0 << 4) | UInt64($1 == 117 ? 4 : $1 & 15) }
    }

    private static func reach(_ start: Set<UInt64>, steps: Int, meeting: Set<UInt64>) -> Set<UInt64> {
        var seen = start, frontier = start
        for _ in 0..<steps {
            var next = Set<UInt64>()
            for b in frontier {
                for i in 0..<4 {
                    let row = UInt64(0xffff) << (16 * i)
                    let column = UInt64(0x000f000f000f000f) << (4 * i)
                    let r = b & row, c = b & column
                    let a = (b ^ r) | (((r << 4) | (r >> 12)) & row)
                    let d = (b ^ r) | (((r >> 4) | (r << 12)) & row)
                    let e = (b ^ c) | ((c << 16) | (c >> 48))
                    let f = (b ^ c) | ((c >> 16) | (c << 48))
                    for candidate in [a, d, e, f] where seen.insert(candidate).inserted {
                        if meeting.contains(candidate) { return [candidate] }
                        next.insert(candidate)
                    }
                }
            }
            frontier = next
        }
        return seen
    }

    static func rating(_ level: Level, solved: Bool) -> Int {
        let moves = level.movesCounter, target = level.minimumMovesToSolve ?? 0
        if moves == 0 { return 3 }
        let calculator = StarCalculator()
        if solved { return calculator.getStars(neededMoves: moves, minimumMoves: target) }
        guard let id = level.id, let ends = goals[String(id)], level.tiles.count == 6, (1...6).contains(target)
        else { return calculator.getStars(neededMoves: moves + 1, minimumMoves: target) }
        let board = pack(PuzzleHints.position(level))
        func possible(_ budget: Int) -> Bool {
            guard budget > 0 else { return false }
            let backward = min(3, max(0, (budget - 1) / 2))
            let reverse = reach(ends, steps: backward, meeting: [board])
            if reverse.contains(board) { return true }
            return !reach([board], steps: budget - backward, meeting: reverse).isDisjoint(with: reverse)
        }
        if possible(target - moves) { return 3 }
        return possible(calculator.twoStarBudget(target) - moves) ? 2 : 1
    }
}
