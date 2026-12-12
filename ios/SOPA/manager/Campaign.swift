import Foundation

// A level's file ID is permanent (including in Core Data). Only its position
// in this list determines its player-facing number.
enum Campaign {
    struct Chapter {
        let title: String
        let symbol: String
        let ids: [Int]
    }

    static let chapters = [
        Chapter(title: "First steps", symbol: "hand.draw.fill",
                ids: [1, 2, 4, 15, 8, 3, 13, 32, 9, 5]),
        Chapter(title: "Around the bend", symbol: "arrow.turn.down.right",
                ids: [14, 11, 19, 44, 17, 10, 24, 6, 35, 23, 12, 20, 40, 18, 41]),
        Chapter(title: "Wrap around", symbol: "arrow.triangle.2.circlepath",
                ids: [7, 16, 31, 22, 26, 30, 25, 33, 27, 36, 28, 34, 29, 21, 38]),
        Chapter(title: "Connections", symbol: "link",
                ids: [39, 86, 43, 88, 37, 45, 42, 46, 82, 48, 54, 84, 47, 52, 87, 79, 53, 89, 50, 80]),
        Chapter(title: "Think ahead", symbol: "lightbulb.fill",
                ids: [59, 90, 55, 97, 70, 56, 78, 58, 99, 77, 62, 51, 94, 61, 73, 83, 57, 60, 95, 63]),
        Chapter(title: "Masterworks", symbol: "crown.fill",
                ids: [85, 65, 72, 98, 74, 64, 76, 66, 69, 81, 71, 75, 96, 67, 68, 92, 101, 91, 93, 100])
    ]
    static let ids = chapters.flatMap(\.ids)

    struct Page {
        let chapter: Int
        let indices: Range<Int>
    }

    static let pages: [Page] = {
        var result = [Page]()
        var start = 0
        for (index, chapter) in chapters.enumerated() {
            let end = start + chapter.ids.count
            let size = chapter.ids.count == 15 ? 9 : 10
            while start < end {
                let limit = min(start + size, end)
                result.append(Page(chapter: index, indices: start..<limit))
                start = limit
            }
        }
        return result
    }()

    static func page(for number: Int) -> Int {
        pages.firstIndex { $0.indices.contains(number - 1) } ?? 0
    }

    static func ordered(_ infos: [LevelInfo]) -> [LevelInfo] {
        let records = Dictionary(infos.map { ($0.levelId, $0) }, uniquingKeysWith: { first, _ in first })
        return ids.compactMap { records[$0] }
    }

    // Reordering can leave completed puzzles beyond the first unsolved one.
    // Keep them playable without unlocking the entire gap between them.
    static func nextNumber(in ordered: [LevelInfo]) -> Int {
        ordered.firstIndex { $0.fewestMoves < 0 }.map { $0 + 1 } ?? max(1, ordered.count)
    }

    // File 49 was an exact duplicate of 42. Never credit the new puzzle
    // (file 101) with a result earned on a different board.
    static func mergeDuplicate(in infos: [LevelInfo]) -> LevelInfo? {
        guard let old = infos.first(where: { $0.levelId == 49 }), old.fewestMoves >= 0,
              let kept = infos.first(where: { $0.levelId == 42 }),
              kept.fewestMoves < 0 || old.fewestMoves < kept.fewestMoves else { return nil }
        kept.fewestMoves = old.fewestMoves
        kept.time = old.time
        kept.stars = old.stars
        return kept
    }
}
