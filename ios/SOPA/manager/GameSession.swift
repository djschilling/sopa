import Foundation
import Observation

struct Shift: Equatable, Codable {
    let horizontal: Bool
    let index: Int
    let step: Int

    var inverse: Shift { Shift(horizontal: horizontal, index: index, step: -step) }

    static let tutorial = Shift(horizontal: true, index: 1, step: -1)
}

@Observable
final class Round {
    enum Mode { case level, tutorial, timed, daily, practice }
    let mode: Mode
    let original: Level
    private(set) var game: GameService
    private(set) var moves = 0
    private(set) var solved = false
    private(set) var lastShift: Shift?
    private(set) var startedAt = Date()
    private(set) var revision = 0
    private(set) var changedAt = Date()
    private(set) var flow: FlowPath
    private(set) var history: [Shift] = []
    private(set) var hintedPositions: Set<String> = []
    var starLimit: Int { max(1, 3 - hintedPositions.count) }
    private(set) var moveRating = 3
    var availableStars: Int { min(starLimit, moveRating) }
    var onAction: ((GameInsights.Event) -> Void)?
    var didChange: ((Round) -> Void)?
    var canUndo: Bool { (mode == .level || mode == .daily || mode == .practice) && !solved && !history.isEmpty }
    let number: Int
    let replay: Bool

    var level: Level { game.getLevel() }
    var target: Int { level.minimumMovesToSolve ?? 0 }

    init(_ level: Level, mode: Mode, number: Int? = nil) {
        self.number = number ?? level.id ?? 1
        replay = (level.levelInfo?.fewestMoves ?? -1) >= 0
        flow = FlowPath(level)
        self.mode = mode
        original = Level(level: level)
        game = GameServiceImpl(level: level)
    }

    // Only explicit requests count. Undo and reopening a hint keep the same limit.
    func useHint() {
        guard mode == .level, !solved,
              hintedPositions.insert(PuzzleHints.position(level)).inserted else { return }
        onAction?(.hint)
        didChange?(self)
    }

    func restoreHints(_ positions: Set<String>) {
        if mode == .level { hintedPositions = positions }
    }

    func restart() {
        game = GameServiceImpl(level: Level(level: original))
        startedAt = Date()
        moves = 0
        solved = false
        lastShift = nil
        history.removeAll()
        hintedPositions.removeAll()
        updateBoard(.restart)
    }

    private func updateBoard(_ event: GameInsights.Event) {
        moves = level.movesCounter
        flow = FlowPath(level)
        changedAt = Date()
        revision += 1
        if mode == .level { moveRating = StarPotential.rating(level, solved: solved) }
        onAction?(event)
        didChange?(self)
    }

    func canSlide(horizontal: Bool, index: Int) -> Bool {
        let grid = level.tiles
        let range = 1..<(grid.count - 1)
        guard !solved, index >= 0, index < grid.count - 2 else { return false }
        let line = range.map { horizontal ? grid[$0][index + 1] : grid[index + 1][$0] }
        return line.dropFirst().contains { $0 != line[0] }
    }

    @discardableResult
    func undo() -> Bool {
        guard canUndo, let shift = history.popLast()?.inverse else { return false }
        game.shiftLine(horizontal: shift.horizontal, row: shift.index, steps: shift.step)
        level.movesCounter = history.count
        lastShift = shift
        updateBoard(.undo)
        return true
    }

    @discardableResult
    func move(_ shift: Shift) -> Bool {
        guard (shift.step == 1 || shift.step == -1),
              canSlide(horizontal: shift.horizontal, index: shift.index) else { return false }
        game.shiftLine(horizontal: shift.horizontal, row: shift.index, steps: shift.step)
        guard moves != level.movesCounter else { return false }
        lastShift = shift
        if mode == .level || mode == .daily || mode == .practice { history.append(shift) }
        solved = game.solvedPuzzle()
        updateBoard(.move)
        return true
    }

    static func tutorial() -> Round {
        let lines = ["1", "1", "5", "#", "nnnnnn", "noooon", "naoouf", "nooion", "nooeas", "nnnnnn"]
        return Round(LevelTranslator().fromString(levelLines: lines), mode: .tutorial)
    }
}

@Observable
final class GameSession: JustPlaySceneObserver {
    enum Screen {
        case menu, settings, credits, levels, statistics, calendar, blitzIntro
        case practiceDone(Round)
        case collection(fromSettings: Bool)
        case play(Round)
        case completed(Round, LevelResult)
        case daily
        case gameOver(JustPlayResult, record: Bool)
    }

    private(set) var screen: Screen = .menu {
        willSet { if case .play = screen { insights.leave() } }
        didSet { if case .play(let round) = screen { insights.begin(round, active: isActive) } }
    }
    let insights: GameInsights
    let cloud: CloudProgress
    private(set) var isActive = true
    var scope: LevelScope = .overview
    var calendarDay = 0
    private(set) var blitzStats = BlitzStats()
    private(set) var celebration: ChapterProgress?
    private var collecting = false
    private(set) var unlocks: [String] = []
    private(set) var infos: [LevelInfo]
    private(set) var seconds = 0
    private(set) var points = 0
    private(set) var bestScore: Int
    private(set) var award: JustPlayResult?
    private(set) var multiplier = 1
    private(set) var dailyResults: [Int: DailyResult]
    private(set) var today: Int
    private let records: PlayRecords
    private let now: () -> Date
    private let levels: LevelService
    private var timed = JustPlayServiceImpl()
    private var clock: TimeBasedGameService?
    private var returnToLevels = false
    var page = 0

    var rewards: Rewards { Rewards(infos: infos, longestDaily: dailyStats.longest) }

    var latest: Int { Campaign.nextNumber(in: infos) }
    var solvedCount: Int { infos.filter { $0.fewestMoves >= 0 }.count }

    var hasDailyDraft: Bool { records.hasDailyDraft(for: today) }
    var dailyResult: DailyResult? { dailyResults[today] }
    var dailyStats: DailyStats { DailyStats(results: dailyResults, today: today) }
    var resumeNumber: Int? {
        guard let id = records.resumeID, let index = infos.firstIndex(where: { $0.levelId == id && !$0.locked })
        else { return nil }
        return index + 1
    }

    init(levels: LevelService, records: PlayRecords = PlayRecords(), now: @escaping () -> Date = Date.init) {
        self.records = records
        insights = GameInsights(defaults: records.defaults, now: now)
        cloud = CloudProgress(defaults: records.defaults)
        self.now = now
        today = DailyPuzzle.number(at: now())
        dailyResults = records.results
        bestScore = levels.getBestJustPlayScore()?.points ?? 0
        self.levels = levels
        infos = levels.getLevelInfos()
        page = Campaign.page(for: latest)
    }

    func home() {
        stopClock()
        scope = .overview
        screen = .menu
    }

    func showCollection(fromSettings: Bool = false) { screen = .collection(fromSettings: fromSettings) }
    func showSettings() { screen = .settings }
    func showCredits() { screen = .credits }
    func showLevels() { screen = .levels }
    func openLevels() { scope = .overview; screen = .levels }
    func statistics() { screen = .statistics }
    func prepareBlitz() { screen = .blitzIntro }

    var missing: [Int] {
        infos.indices.filter { infos[$0].fewestMoves >= 0 && infos[$0].stars < 3 }.map { $0 + 1 }
    }

    var drafts: [Int] {
        infos.indices.filter { !infos[$0].locked && records.hasDraft(infos[$0].levelId) }.map { $0 + 1 }
    }

    func collectStars() {
        guard let next = missing.first else { return }
        scope = .missing
        play(next)
    }

    func openCalendar() {
        calendarDay = today
        screen = .calendar
    }

    func showCalendar() { screen = .calendar }

    func practice(_ day: Int) {
        guard day >= 1, day < today else { return }
        screen = .play(Round(DailyPuzzle.level(for: day), mode: .practice, number: day))
    }

    func tutorial(fromLevels: Bool = false) {
        returnToLevels = fromLevels
        screen = .play(.tutorial())
    }

    func leaveTutorial() {
        screen = returnToLevels ? .levels : .menu
    }

    func play(_ number: Int) {
        let index = number - 1
        guard infos.indices.contains(index), !infos[index].locked,
              let level = levels.getLevelById(id: infos[index].levelId) else { return }
        page = Campaign.page(for: number)
        collecting = scope == .missing && infos[index].stars < 3 && infos[index].fewestMoves >= 0
        if !collecting && (scope != .drafts || !records.hasDraft(infos[index].levelId)) {
            scope = .chapter(Campaign.pages[page].chapter)
        }
        celebration = nil
        let round = Round(level, mode: .level, number: number)
        records.restore(round)
        screen = .play(round)
    }

    func nextLevel(after round: Round) -> Int? {
        if collecting {
            let others = missing.filter { $0 != round.number }
            return others.first { $0 > round.number } ?? others.first ?? (solvedCount == infos.count ? nil : latest)
        }
        // On replay, keep walking through unlocked puzzles in display order.
        if round.replay, infos.indices.contains(round.number), !infos[round.number].locked {
            return round.number + 1
        }
        return solvedCount == infos.count ? nil : latest
    }

    func refreshDay() {
        let day = DailyPuzzle.number(at: now())
        guard day != today else { return }
        today = day
        if case .daily = screen { unlocks = [] }
        if case .play(let round) = screen, round.mode == .daily { screen = .daily }
    }

    func showDaily() {
        unlocks = []
        refreshDay()
        screen = .daily
    }

    func playDaily() {
        refreshDay()
        guard dailyResult == nil else { screen = .daily; return }
        let round = Round(DailyPuzzle.level(for: today), mode: .daily, number: today)
        records.restore(round)
        screen = .play(round)
    }

    func startTimed() {
        stopClock()
        timed = JustPlayServiceImpl()
        blitzStats = BlitzStats()
        points = 0
        multiplier = 1
        seconds = JustPlayServiceImpl.startTime
        nextTimed()
        let timer = TimeBasedGameServiceImpl(remainingTime: seconds)
        clock = timer
        timer.attach(observer: self)
        timer.start()
    }

    private func nextTimed() {
        award = nil
        let next = timed.getNextLevel()
        screen = .play(Round(next.level, mode: .timed))
    }

    func restartTimed() {
        guard case .play(let round) = screen, round.mode == .timed, !round.solved else { return }
        timed.breakCombo()
        multiplier = 1
        round.restart()
    }

    func setActive(_ active: Bool) {
        isActive = active
        insights.setActive(active)
        if active { refreshDay() }
        guard let clock else { return }
        if active && !clock.isRunning() { clock.start() }
        if !active { clock.stop() }
    }

    private func stopClock() {
        clock?.stop()
        clock?.detach(observer: self)
        clock = nil
    }

    func updateJustPlayScene(remainingTime: Int) {
        guard case let .play(round) = screen, round.mode == .timed else { return }
        seconds = remainingTime
        guard remainingTime == 0 else { return }
        stopClock()
        let result = timed.calculateResult(justPlayLevelResult: JustPlayLevelResult(
            leftTime: -1, moves: round.moves, minLevelMoves: round.target))
        let record = result.score > bestScore
        bestScore = max(bestScore, result.score)
        levels.submitJustPlayScore(score: JustPlayScore(points: result.score, solvedLevels: result.levelCount - 1))
        screen = .gameOver(result, record: record)
        cloud.synchronize(self)
    }

    func move(_ shift: Shift) {
        refreshDay()
        guard case let .play(round) = screen, round.move(shift), round.solved else { return }
        switch round.mode {
        case .tutorial:
            return
        case .practice:
            finish(round, with: .practiceDone(round))
        case .daily:
            let before = rewards
            if dailyResults[today] == nil {
                dailyResults[today] = DailyResult(moves: round.moves, target: round.target)
            }
            records.results = dailyResults
            unlocks = rewards.unlocks(since: before)
            finish(round, with: .daily)
            cloud.synchronize(self)
        case .level:
            let before = rewards
            let index = Campaign.pages[Campaign.page(for: round.number)].chapter
            let previous = ChapterProgress(index: index, infos: infos)
            let result = levels.calculateLevelResult(level: round.level, starLimit: round.starLimit)
            result.time = Date().timeIntervalSince(round.startedAt)
            _ = levels.persistLevelResult(levelResult: result)
            infos = levels.getLevelInfos()
            if let next = infos.first(where: { $0.fewestMoves < 0 }), next.locked {
                levels.unlockLevel(levelId: next.levelId)
                next.locked = false
            }
            unlocks = rewards.unlocks(since: before)
            let current = ChapterProgress(index: index, infos: infos)
            if (current.finished && !previous.finished) || (current.perfect && !previous.perfect) {
                celebration = current
            }
            finish(round, with: .completed(round, result))
            cloud.synchronize(self)
        case .timed:
            let result = timed.calculateResult(justPlayLevelResult: JustPlayLevelResult(
                leftTime: seconds, moves: round.moves, minLevelMoves: round.target))
            points = result.score
            award = result
            blitzStats.add(result, perfect: round.moves == round.target)
            multiplier = result.multiplier
            clock?.addTime(result.extraTime)
            // Keep the same countdown, including its fractional second, across boards.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.78) { [weak self] in
                guard let self, case .play(let current) = self.screen, current === round else { return }
                self.nextTimed()
            }
        }
    }

    // Leave the completed pipe visible while the final tile slides into place.
    private func finish(_ round: Round, with result: Screen) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.05) { [weak self] in
            guard let self, case let .play(current) = self.screen, current === round else { return }
            self.screen = result
        }
    }
}

extension GameSession {
    var snapshot: ProgressSnapshot {
        var progress = ProgressSnapshot()
        for info in infos where info.fewestMoves > 0 {
            progress.levels[info.levelId] = .init(moves: info.fewestMoves, stars: info.stars)
        }
        progress.days = dailyResults
        if let best = levels.getBestJustPlayScore() {
            progress.points = best.points
            progress.solved = best.solvedLevels
        }
        return progress
    }

    func apply(_ progress: ProgressSnapshot) {
        var changed = false
        for info in infos {
            guard let result = progress.levels[info.levelId],
                  info.fewestMoves < 0 || info.fewestMoves > result.moves || info.stars < result.stars else { continue }
            _ = levels.persistLevelResult(levelResult: LevelResult(levelId: info.levelId, moveCount: result.moves,
                                                                   stars: result.stars, time: info.time))
            changed = true
        }
        if changed {
            levels.updateLevelInfos()
            infos = levels.getLevelInfos()
        }
        if progress.points > bestScore {
            levels.submitJustPlayScore(score: JustPlayScore(points: progress.points, solvedLevels: progress.solved))
            bestScore = progress.points
        }
        if dailyResults != progress.days {
            dailyResults = progress.days
            records.results = dailyResults
        }
    }
}
