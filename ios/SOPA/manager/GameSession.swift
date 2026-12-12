import Foundation
import Observation

struct Shift: Equatable {
    let horizontal: Bool
    let index: Int
    let step: Int

    var inverse: Shift { Shift(horizontal: horizontal, index: index, step: -step) }

    static let tutorial = Shift(horizontal: true, index: 1, step: -1)
}

@Observable
final class Round {
    enum Mode { case level, tutorial, timed }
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
    private var history: [Shift] = []
    var canUndo: Bool { mode == .level && !solved && !history.isEmpty }
    let number: Int
    let replay: Bool
    let seconds: Int

    var level: Level { game.getLevel() }
    var target: Int { level.minimumMovesToSolve ?? 0 }

    init(_ level: Level, mode: Mode, number: Int? = nil, seconds: Int = 0) {
        self.number = number ?? level.id ?? 1
        replay = (level.levelInfo?.fewestMoves ?? -1) >= 0
        flow = FlowPath(level)
        self.mode = mode
        self.seconds = seconds
        original = Level(level: level)
        game = GameServiceImpl(level: level)
    }

    func restart() {
        game = GameServiceImpl(level: Level(level: original))
        startedAt = Date()
        moves = 0
        solved = false
        lastShift = nil
        history.removeAll()
        updateBoard()
    }

    private func updateBoard() {
        moves = level.movesCounter
        flow = FlowPath(level)
        changedAt = Date()
        revision += 1
    }

    func canSlide(horizontal: Bool, index: Int) -> Bool {
        let grid = level.tiles
        let range = 1..<(grid.count - 1)
        guard !solved, range.contains(index + 1) else { return false }
        let line = range.map { horizontal ? grid[$0][index + 1] : grid[index + 1][$0] }
        return line.dropFirst().contains { $0 != line[0] }
    }

    @discardableResult
    func undo() -> Bool {
        guard canUndo, let shift = history.popLast()?.inverse else { return false }
        game.shiftLine(horizontal: shift.horizontal, row: shift.index, steps: shift.step)
        level.movesCounter = history.count
        lastShift = shift
        updateBoard()
        return true
    }

    @discardableResult
    func move(_ shift: Shift) -> Bool {
        guard (shift.step == 1 || shift.step == -1),
              canSlide(horizontal: shift.horizontal, index: shift.index) else { return false }
        game.shiftLine(horizontal: shift.horizontal, row: shift.index, steps: shift.step)
        guard moves != level.movesCounter else { return false }
        lastShift = shift
        if mode == .level { history.append(shift) }
        solved = game.solvedPuzzle()
        updateBoard()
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
        case menu, settings, credits, levels
        case play(Round)
        case completed(Round, LevelResult)
        case bonus(JustPlayResult)
        case gameOver(JustPlayResult, record: Bool)
    }

    private(set) var screen: Screen = .menu
    private(set) var infos: [LevelInfo]
    private(set) var seconds = 0
    private(set) var points = 0
    private let levels: LevelService
    private var timed = JustPlayServiceImpl()
    private var clock: TimeBasedGameService?
    private var returnToLevels = false
    var page = 0

    var latest: Int { Campaign.nextNumber(in: infos) }
    var solvedCount: Int { infos.filter { $0.fewestMoves >= 0 }.count }

    init(levels: LevelService) {
        self.levels = levels
        infos = levels.getLevelInfos()
        page = Campaign.page(for: latest)
    }

    func home() {
        stopClock()
        screen = .menu
    }

    func showSettings() { screen = .settings }
    func showCredits() { screen = .credits }
    func showLevels() { screen = .levels }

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
        screen = .play(Round(level, mode: .level, number: number))
    }

    func nextLevel(after round: Round) -> Int? {
        // On replay, keep walking through unlocked puzzles in display order.
        if round.replay, infos.indices.contains(round.number), !infos[round.number].locked {
            return round.number + 1
        }
        return solvedCount == infos.count ? nil : latest
    }

    func startTimed() {
        timed = JustPlayServiceImpl()
        points = 0
        nextTimed()
    }

    func nextTimed() {
        stopClock()
        let next = timed.getNextLevel()
        seconds = next.leftTime
        let timer = TimeBasedGameServiceImpl(remainingTime: seconds)
        clock = timer
        timer.attach(observer: self)
        screen = .play(Round(next.level, mode: .timed, seconds: seconds))
        timer.start()
    }

    func setActive(_ active: Bool) {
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
        guard case let .play(round) = screen, round.mode == .timed, !round.solved else { return }
        seconds = remainingTime
        guard remainingTime == 0 else { return }
        stopClock()
        let result = timed.calculateResult(justPlayLevelResult: JustPlayLevelResult(
            leftTime: -1, moves: round.moves, minLevelMoves: round.target))
        let previous = levels.getBestJustPlayScore()
        let record = result.score > (previous?.points ?? 0)
        levels.submitJustPlayScore(score: JustPlayScore(points: result.score, solvedLevels: result.levelCount))
        screen = .gameOver(result, record: record)
    }

    func move(_ shift: Shift) {
        guard case let .play(round) = screen, round.move(shift), round.solved else { return }
        switch round.mode {
        case .tutorial:
            return
        case .level:
            let result = levels.calculateLevelResult(level: round.level)
            result.time = Date().timeIntervalSince(round.startedAt)
            _ = levels.persistLevelResult(levelResult: result)
            infos = levels.getLevelInfos()
            if let next = infos.first(where: { $0.fewestMoves < 0 }), next.locked {
                levels.unlockLevel(levelId: next.levelId)
                next.locked = false
            }
            finish(round, with: .completed(round, result))
        case .timed:
            stopClock()
            let result = timed.calculateResult(justPlayLevelResult: JustPlayLevelResult(
                leftTime: seconds, moves: round.moves, minLevelMoves: round.target))
            points = result.score
            finish(round, with: .bonus(result))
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
