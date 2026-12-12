import Foundation

// Ordered from the inlet so curved pieces can fill in either direction.
struct FlowPath {
    struct Segment {
        let index: Int
        let reversed: Bool
    }

    private(set) var pipes: [Int: Segment] = [:]
    private(set) var reachedGate = false
    private(set) var outlet: CGPoint?
    let total: Int
    var incomplete: Bool { reachedGate && pipes.count < total }

    init(_ level: Level) {
        total = level.tilesCount ?? 0
        let tiles = level.tiles
        guard var x = level.startX, var y = level.startY else { return }
        // Same order as the endpoints in BoardDrawing.
        let directions = [(0, -1), (0, 1), (-1, 0), (1, 0)]
        func ends(_ t: Tile) -> [Int] {
            [t.top, t.bottom, t.left, t.right].enumerated().compactMap { $0.element ? $0.offset : nil }
        }
        guard var direction = ends(tiles[x][y]).first else { return }
        while true {
            let (dx, dy) = directions[direction]
            let previous = CGPoint(x: CGFloat(x) - 0.5 + CGFloat(dx) / 2,
                                   y: CGFloat(y) - 0.5 + CGFloat(dy) / 2)
            x += dx
            y += dy
            guard tiles.indices.contains(x), tiles[x].indices.contains(y) else { return }
            let tile = tiles[x][y]
            let ports = ends(tile)
            let entry = direction ^ 1
            guard ports.contains(entry) else {
                if !pipes.isEmpty { outlet = previous }
                return
            }
            if tile.tileType == .FINISH {
                reachedGate = true
                return
            }
            let key = x * tiles.count + y
            guard ports.count == 2, pipes[key] == nil else { return }
            pipes[key] = Segment(index: pipes.count, reversed: entry == ports[1])
            direction = ports[0] == entry ? ports[1] : ports[0]
        }
    }
}

enum PuzzleHints {
    // All positions on an optimal route, keyed by stable file ID and live board.
    static let moves: [String: [String: String]] = {
        guard let url = Bundle.main.url(forResource: "hints", withExtension: "json", subdirectory: "levels"),
              let data = try? Data(contentsOf: url),
              let table = try? JSONDecoder().decode([String: [String: String]].self, from: data) else {
            assertionFailure("Missing level hints")
            return [:]
        }
        return table
    }()

    static func position(_ level: Level) -> String {
        let indices = 1..<(level.tiles.count - 1)
        return String(indices.flatMap { y in indices.map { x in level.tiles[x][y].shortcut } })
    }

    static func next(_ level: Level) -> Shift? {
        guard let id = level.id, let lookup = moves[String(id)] else { return nil }
        guard let code = lookup[position(level)], let line = code.first?.wholeNumberValue,
              let arrow = code.last else { return nil }
        return Shift(horizontal: arrow == "L" || arrow == "R", index: line - 1,
                     step: arrow == "L" || arrow == "U" ? -1 : 1)
    }
}
