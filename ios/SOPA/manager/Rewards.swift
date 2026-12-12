import Foundation

// Display strings with runtime-selected keys are not inferred by SwiftUI.
func localized(_ key: String, _ arguments: CVarArg...) -> String {
    let format = Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    return arguments.isEmpty ? format : String(format: format, arguments: arguments)
}

enum GameStyle: String, CaseIterable, Identifiable {
    case classic, pastel, night, wood, transit, gold
    var id: String { rawValue }
    var threshold: Int {
        switch self {
        case .classic: 0
        case .pastel: 30
        case .night: 75
        case .wood: 150
        case .transit: 225
        case .gold: 300
        }
    }
    var title: String {
        switch self {
        case .classic: "Baukasten"
        case .pastel: "Pastel"
        case .night: "Night blocks"
        case .wood: "Wooden toys"
        case .transit: "Transit map"
        case .gold: "Golden edition"
        }
    }
    var dark: Bool { self == .night || self == .gold }

    static func available(_ saved: String, stars: Int) -> GameStyle {
        guard let style = GameStyle(rawValue: saved), style.threshold <= stars else { return .classic }
        return style
    }
}

struct Milestone: Identifiable {
    let title: String
    let icon: String
    let amount: Int
    let goal: Int
    var id: String { title }
    var earned: Bool { amount >= goal }
}

struct Rewards {
    let stars: Int
    let achievements: [Milestone]
    var nextStyle: GameStyle? { GameStyle.allCases.first { $0.threshold > stars } }
    var earned: Int { achievements.filter(\.earned).count }

    init(infos: [LevelInfo], longestDaily: Int) {
        stars = infos.reduce(0) { $0 + min(3, max(0, $1.stars)) }
        let completed = Set(infos.filter { $0.fewestMoves >= 0 }.map(\.levelId))
        let chapter = Campaign.chapters.contains { completed.isSuperset(of: $0.ids) }
        var run = 0, longest = 0
        // Count adjacent perfect campaign boards, so replaying the same board
        // cannot farm a streak and progress also works for existing saves.
        for info in infos {
            run = info.stars == 3 ? run + 1 : 0
            longest = max(longest, run)
        }
        achievements = [
            Milestone(title: "Three stars on 10 consecutive levels", icon: "sparkles", amount: longest, goal: 10),
            Milestone(title: "Finish a chapter", icon: "book.closed.fill", amount: chapter ? 1 : 0, goal: 1),
            Milestone(title: "Collect 100 stars", icon: "star.fill", amount: stars, goal: 100),
            Milestone(title: "Solve 7 dailies in a row", icon: "flame.fill", amount: longestDaily, goal: 7),
            Milestone(title: "Collect all 300 stars", icon: "crown.fill", amount: stars, goal: 300)
        ]
    }

    func unlocks(since before: Rewards) -> [String] {
        let themes = GameStyle.allCases.filter { $0.threshold > before.stars && $0.threshold <= stars }
        let medals = achievements.filter { current in
            current.earned && !before.achievements.contains { $0.id == current.id && $0.earned }
        }
        return themes.map { localized("New design: %@", localized($0.title)) } + medals.map { localized($0.title) }
    }
}
