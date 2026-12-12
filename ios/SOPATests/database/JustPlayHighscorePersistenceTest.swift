import CoreData
import XCTest
@testable import SOPA

final class JustPlayHighscorePersistenceTest: XCTestCase {
    private var sut: LevelServiceImpl!
    private let suite = "SOPA.tests." + UUID().uuidString
    private var defaults: UserDefaults!
    private var records: PlayRecords!

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suite)
        records = PlayRecords(defaults: defaults)
        let appDelegate = AppDelegate()
        // Keep the synthetic score out of the simulator's real game database.
        let container = NSPersistentContainer(name: "SOPA")
        let store = NSPersistentStoreDescription()
        store.type = NSInMemoryStoreType
        store.shouldAddStoreAsynchronously = false
        container.persistentStoreDescriptions = [store]
        container.loadPersistentStores { _, error in
            XCTAssertNil(error)
        }
        appDelegate.persistentContainer = container
        sut = LevelServiceImpl(appDelegate: appDelegate)
    }

    func testHighscoreOnlyIncreases() {
        let currentBest = sut.getBestJustPlayScore()?.points ?? 0
        let base = max(currentBest + 1000, 1_000_000)

        sut.submitJustPlayScore(score: JustPlayScore(points: base, solvedLevels: 4))
        XCTAssertEqual(sut.getBestJustPlayScore()?.points, base)

        sut.submitJustPlayScore(score: JustPlayScore(points: base - 200, solvedLevels: 2))
        XCTAssertEqual(sut.getBestJustPlayScore()?.points, base)

        sut.submitJustPlayScore(score: JustPlayScore(points: base + 350, solvedLevels: 9))
        XCTAssertEqual(sut.getBestJustPlayScore()?.points, base + 350)
        XCTAssertEqual(sut.getBestJustPlayScore()?.solvedLevels, 9)
    }
}

extension JustPlayHighscorePersistenceTest {
    func testReorderedCampaignRetainsRecordsAndUnlocksFirstGap() throws {
        // Simulate an existing player who finished three levels plus a later puzzle.
        for id in [1, 2, 3, 4, 42, 49] {
            let best = id == 49 ? 3 : 6
            _ = sut.levelInfoDataSource.createLevelInfo(levelInfo:
                LevelInfo(levelId: id, locked: false, fewestMoves: best, stars: id == 49 ? 3 : 1, time: 12))
        }
        sut.updateLevelInfos()
        sut.updateLevelInfos()
        let session = GameSession(levels: sut, records: records)
        XCTAssertEqual(session.infos.count, 100)
        XCTAssertEqual(session.solvedCount, 5)
        XCTAssertEqual(session.latest, 4)
        XCTAssertEqual(session.infos[3].levelId, 15)
        XCTAssertFalse(session.infos[3].locked)
        XCTAssertTrue(session.infos[4].locked)
        XCTAssertFalse(session.infos[5].locked)
        XCTAssertEqual(session.infos.first { $0.levelId == 42 }?.stars, 3)
        XCTAssertEqual(session.infos.first { $0.levelId == 101 }?.fewestMoves, -1)
        session.play(5)
        guard case .menu = session.screen else { return XCTFail("Locked puzzle opened") }
        for number in [4, 5] {
            session.play(number)
            guard case .play(let round) = session.screen else { return XCTFail("Expected puzzle") }
            XCTAssertEqual(round.number, number)
            XCTAssertEqual(round.level.id, Campaign.ids[number - 1])
            for _ in 0..<round.target { session.move(try XCTUnwrap(PuzzleHints.next(round.level))) }
        }
        XCTAssertEqual(session.latest, 7)
        XCTAssertFalse(session.infos[6].locked)
        XCTAssertEqual(session.infos[5].fewestMoves, 6)
        XCTAssertEqual(session.infos[4].stars, 3)
        guard case .play(let last) = session.screen else { return XCTFail("Expected pending result") }
        XCTAssertEqual(session.nextLevel(after: last), 7)
        session.play(1)
        guard case .play(let replay) = session.screen else { return XCTFail("Expected replay") }
        XCTAssertEqual(session.nextLevel(after: replay), 2)
    }

    func testFreshCampaignProgressFromStartToFinish() throws {
        sut.updateLevelInfos()
        let session = GameSession(levels: sut, records: records)
        for number in 1...100 {
            XCTAssertEqual(session.latest, number)
            session.play(number)
            guard case .play(let round) = session.screen else { return XCTFail("Missing level") }
            XCTAssertEqual(round.number, number)
            XCTAssertTrue(Campaign.pages[session.page].indices.contains(number - 1))
            for _ in 0..<round.target {
                session.move(try XCTUnwrap(PuzzleHints.next(round.level)))
                XCTAssertEqual(round.availableStars, 3, "Level \(number), move \(round.moves)")
            }
            XCTAssertEqual(session.solvedCount, number)
            XCTAssertEqual(session.nextLevel(after: round), number == 100 ? nil : number + 1)
        }
        sut.updateLevelInfos()
        XCTAssertEqual(sut.getLevelInfos().reduce(0) { $0 + $1.stars }, 300)
        let restored = GameSession(levels: sut, records: records)
        XCTAssertEqual(restored.rewards.stars, 300)
        XCTAssertEqual(restored.rewards.earned, 4)
        XCTAssertNil(restored.rewards.nextStyle)
        XCTAssertTrue(restored.unlocks.isEmpty)
    }
}

extension JustPlayHighscorePersistenceTest {
    func testResumeRebuildsMovesUndoAndFlowWithoutUnlockingAnything() throws {
        sut.updateLevelInfos()
        let game = GameSession(levels: sut, records: records)
        game.play(1)
        game.move(Shift.tutorial.inverse)
        guard case .play(let playing) = game.screen else { return XCTFail("Missing level") }
        let relaunched = GameSession(levels: sut, records: PlayRecords(defaults: defaults))
        relaunched.play(try XCTUnwrap(relaunched.resumeNumber))
        guard case .play(let resumed) = relaunched.screen else { return XCTFail("Missing save") }
        XCTAssertEqual(resumed.level.tiles, playing.level.tiles)
        XCTAssertEqual(resumed.flow.pipes.count, playing.flow.pipes.count)
        XCTAssertEqual(resumed.moves, 1)
        XCTAssertTrue(resumed.undo())
        XCTAssertNil(relaunched.resumeNumber)
        relaunched.move(Shift.tutorial.inverse)
        resumed.restart()
        XCTAssertNil(relaunched.resumeNumber)
        XCTAssertEqual(relaunched.solvedCount, 0)
        relaunched.move(.tutorial)
        XCTAssertEqual(relaunched.solvedCount, 1)
        XCTAssertNil(relaunched.resumeNumber)
    }

    func testDailyRestoresOnceAndKeepsCampaignProgressIndependent() throws {
        sut.updateLevelInfos()
        let date = DailyPuzzle.end(of: 1).addingTimeInterval(-60)
        let game = GameSession(levels: sut, records: records, now: { date })
        game.play(1)
        game.move(Shift.tutorial.inverse)
        game.home()
        game.playDaily()
        game.move(Shift(horizontal: false, index: 0, step: 1))
        game.showDaily()
        XCTAssertTrue(game.hasDailyDraft)
        let relaunched = GameSession(levels: sut, records: PlayRecords(defaults: defaults), now: { date })
        relaunched.playDaily()
        guard case .play(let round) = relaunched.screen else { return XCTFail("Missing daily") }
        XCTAssertEqual(round.moves, 1)
        for (index, step) in [(1, -1), (2, -1), (3, 1)] {
            relaunched.move(Shift(horizontal: false, index: index, step: step))
        }
        let result = try XCTUnwrap(relaunched.dailyResult)
        XCTAssertEqual(result, DailyResult(moves: 4, target: 4))
        XCTAssertEqual(result.stars, 3)
        XCTAssertEqual(relaunched.dailyStats.streak, 1)
        XCTAssertEqual(records.results[1], result)
        XCTAssertEqual(relaunched.solvedCount, 0)
        XCTAssertEqual(relaunched.resumeNumber, 1)
        XCTAssertFalse(relaunched.hasDailyDraft)
        relaunched.playDaily()
        guard case .daily = relaunched.screen else { return XCTFail("Duplicate attempt") }
        XCTAssertEqual(relaunched.dailyResults.count, 1)
        let expected = switch Bundle.main.preferredLocalizations.first {
        case "de": "🧩 SOPA Tagesrätsel #1\n⭐⭐⭐\n4 Züge · Ziel 4\n🔥 1 Tag"
        case "zh-Hans": "🧩 SOPA 每日一题 #1\n⭐⭐⭐\n4 步 · 目标 4 步\n🔥 1 天"
        case "zh-Hant": "🧩 SOPA 每日一題 #1\n⭐⭐⭐\n4 步 · 目標 4 步\n🔥 1 天"
        default: "🧩 SOPA Daily #1\n⭐⭐⭐\n4 moves · Target 4\n🔥 1 day"
        }
        XCTAssertEqual(result.share(day: 1, streak: 1), expected)
    }

    func testUTCRolloverExpiresAnUnfinishedDailyWithoutCreditingTomorrow() {
        var date = DailyPuzzle.end(of: 1).addingTimeInterval(-1)
        let game = GameSession(levels: sut, records: records, now: { date })
        game.playDaily()
        game.move(Shift(horizontal: false, index: 0, step: 1))
        XCTAssertTrue(game.hasDailyDraft)
        date = date.addingTimeInterval(1)
        game.setActive(true)
        XCTAssertEqual(game.today, 2)
        guard case .daily = game.screen else { return XCTFail("Yesterday still playable") }
        XCTAssertNil(game.dailyResult)
        XCTAssertFalse(game.hasDailyDraft)
        game.playDaily()
        guard case .play(let round) = game.screen else { return XCTFail("Missing new daily") }
        XCTAssertEqual(round.moves, 0)
        XCTAssertEqual(round.number, 2)
    }

    func testBlitzAutoAdvancesWithoutConfirmationAndEndsOnTimeout() {
        let session = GameSession(levels: sut, records: records)
        session.startTimed()
        XCTAssertEqual(session.seconds, 20)
        // Freeze ticks while exercising the automatic transition.
        session.setActive(false)
        guard case .play(let round) = session.screen else { return XCTFail("Missing Blitz") }
        let shifts = (0..<3).flatMap { line in
            [true, false].flatMap { horizontal in
                [-1, 1].map { Shift(horizontal: horizontal, index: line, step: $0) }
            }
        }
        search: for first in shifts {
            for second in shifts {
                let copy = Round(Level(level: round.level), mode: .timed)
                if copy.move(first), copy.move(second), copy.solved {
                    session.move(first)
                    session.move(second)
                    break search
                }
            }
        }
        XCTAssertTrue(round.solved)
        XCTAssertEqual(session.seconds, 25)
        XCTAssertEqual(session.points, 5)
        XCTAssertEqual(session.blitzStats.bonus, 5)
        XCTAssertEqual(session.blitzStats.peak, 1)
        XCTAssertEqual(session.blitzStats.perfect, 1)
        let advanced = expectation(description: "Next board appears automatically")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            if case .play(let next) = session.screen, next.number == 2, next.moves == 0 {
                advanced.fulfill()
            }
        }
        wait(for: [advanced], timeout: 2)
        session.updateJustPlayScene(remainingTime: 0)
        guard case .gameOver(_, let record) = session.screen else { return XCTFail("Expected game over") }
        XCTAssertTrue(record)
        XCTAssertEqual(session.bestScore, 5)
        XCTAssertEqual(sut.getBestJustPlayScore()?.solvedLevels, 1)
        XCTAssertEqual(GameSession(levels: sut, records: records).bestScore, 5)
    }
}

extension JustPlayHighscorePersistenceTest {
    func testHintCapsStarsAndUnassistedReplayImprovesSameMoveCount() throws {
        sut.updateLevelInfos()
        let game = GameSession(levels: sut, records: records)
        for (assisted, best) in [(true, 2), (false, 3), (true, 3)] {
            game.play(1)
            guard case .play(let round) = game.screen else { return XCTFail("Missing level") }
            XCTAssertEqual(round.starLimit, 3)
            if assisted { round.useHint() }
            game.move(.tutorial)
            XCTAssertTrue(round.solved)
            XCTAssertEqual(game.infos[0].fewestMoves, 1)
            XCTAssertEqual(game.rewards.stars, best)
            XCTAssertFalse(game.infos[1].locked)
            XCTAssertNil(game.resumeNumber)
        }
    }

    func testHintBeforeFirstMoveSurvivesRelaunchAndUndoUntilRestart() throws {
        sut.updateLevelInfos()
        let game = GameSession(levels: sut, records: records)
        game.play(1)
        guard case .play(let round) = game.screen else { return XCTFail("Missing level") }
        round.useHint()
        XCTAssertEqual(game.resumeNumber, 1)
        let resumed = GameSession(levels: sut, records: PlayRecords(defaults: defaults))
        resumed.play(try XCTUnwrap(resumed.resumeNumber))
        guard case .play(let restored) = resumed.screen else { return XCTFail("Missing draft") }
        XCTAssertEqual(restored.starLimit, 2)
        restored.useHint()
        XCTAssertEqual(restored.starLimit, 2)
        resumed.move(Shift.tutorial.inverse)
        XCTAssertTrue(restored.undo())
        XCTAssertEqual(restored.starLimit, 2)
        XCTAssertEqual(resumed.resumeNumber, 1)
        restored.restart()
        XCTAssertEqual(restored.starLimit, 3)
        XCTAssertNil(resumed.resumeNumber)
        resumed.move(.tutorial)
        XCTAssertEqual(resumed.rewards.stars, 3)
    }

    func testTwoDistinctHintsLimitOptimalSolutionToOneStar() throws {
        sut.updateLevelInfos()
        sut.unlockLevel(levelId: Campaign.ids[3])
        let game = GameSession(levels: sut, records: records)
        game.play(4)
        guard case .play(let round) = game.screen else { return XCTFail("Missing level") }
        round.useHint()
        game.move(try XCTUnwrap(PuzzleHints.next(round.level)))
        round.useHint()
        XCTAssertEqual(round.starLimit, 1)
        XCTAssertTrue(round.undo())
        round.useHint()
        XCTAssertEqual(round.hintedPositions.count, 2)
        game.play(4)
        guard case .play(let resumed) = game.screen else { return XCTFail("Missing draft") }
        XCTAssertEqual(resumed.starLimit, 1)
        for _ in 0..<resumed.target { game.move(try XCTUnwrap(PuzzleHints.next(resumed.level))) }
        XCTAssertTrue(resumed.solved)
        XCTAssertEqual(game.infos[3].stars, 1)
        XCTAssertEqual(game.infos[3].fewestMoves, resumed.target)
    }

    func testHintLimitCannotImproveMoveRatingOrLowerSavedStars() throws {
        sut.updateLevelInfos()
        let level = try XCTUnwrap(sut.getLevelById(id: 15))
        level.movesCounter = 4
        XCTAssertEqual(sut.calculateLevelResult(level: level, starLimit: 2).stars, 1)
        level.movesCounter = 3
        let unassisted = sut.calculateLevelResult(level: level, starLimit: 3)
        XCTAssertEqual(sut.persistLevelResult(levelResult: unassisted).stars, 2)
        level.movesCounter = 2
        let assisted = sut.calculateLevelResult(level: level, starLimit: 1)
        let best = sut.persistLevelResult(levelResult: assisted)
        XCTAssertEqual(best.fewestMoves, 2)
        XCTAssertEqual(best.stars, 2)
    }
}

extension JustPlayHighscorePersistenceTest {
    func testStarPotentialForDetourHintAndUndo() throws {
        sut.updateLevelInfos()
        let game = GameSession(levels: sut, records: records)
        game.play(1)
        guard case .play(let round) = game.screen else { return XCTFail("Missing level") }
        XCTAssertEqual(round.availableStars, 3)
        game.move(Shift.tutorial.inverse)
        XCTAssertEqual(round.availableStars, 1)
        XCTAssertTrue(round.undo())
        XCTAssertEqual(round.availableStars, 3)
        round.useHint()
        game.move(Shift.tutorial.inverse)
        XCTAssertTrue(round.undo())
        XCTAssertEqual(round.availableStars, 2)
        round.restart()
        XCTAssertEqual(round.availableStars, 3)
        game.move(.tutorial)
        XCTAssertEqual(round.availableStars, 3)
    }

    func testFiltersChapterProgressAndMedalAfterReplay() throws {
        sut.updateLevelInfos()
        let game = GameSession(levels: sut, records: records)
        for number in 1...10 {
            game.play(number)
            guard case .play(let round) = game.screen else { return XCTFail("Missing level") }
            if number == 1 { round.useHint() }
            XCTAssertEqual(game.drafts, number == 1 ? [1] : [])
            for _ in 0..<round.target {
                game.move(try XCTUnwrap(PuzzleHints.next(round.level)))
                XCTAssertEqual(round.moveRating, 3)
            }
        }
        XCTAssertEqual(game.celebration?.stars, 29)
        XCTAssertEqual(game.celebration?.perfect, false)
        XCTAssertEqual(game.missing, [1])
        XCTAssertTrue(game.drafts.isEmpty)
        game.collectStars()
        game.move(.tutorial)
        XCTAssertEqual(game.celebration?.perfect, true)
        XCTAssertTrue(game.missing.isEmpty)
        game.play(1)
        game.move(.tutorial)
        XCTAssertNil(game.celebration)
    }

    func testMetricsIgnoreBackgroundTimeAndExportLocalCampaign() throws {
        sut.updateLevelInfos()
        var now = Date()
        let session = GameSession(levels: sut, records: records, now: { now })
        session.play(1)
        guard case .play(let round) = session.screen else { return XCTFail("Missing level") }
        now.addTimeInterval(5)
        session.setActive(false)
        now.addTimeInterval(100)
        session.setActive(true)
        round.useHint()
        round.useHint()
        session.move(Shift.tutorial.inverse)
        XCTAssertTrue(round.undo())
        round.restart()
        now.addTimeInterval(3)
        session.showLevels()
        session.play(1)
        session.move(.tutorial)
        let log = GameSession(levels: sut, records: records).insights
        let row = try XCTUnwrap(log.totals[1])
        XCTAssertEqual(row.seconds, 8)
        XCTAssertEqual(row.exits, 1)
        XCTAssertEqual(row.attempts, 3)
        XCTAssertEqual(row.moves, 2)
        XCTAssertEqual(row.hints, 1)
        XCTAssertEqual(row.undos, 1)
        XCTAssertEqual(row.restarts, 1)
        XCTAssertEqual(row.solved, 1)
        XCTAssertEqual(row.unassisted, 1)
        let csv = log.csv(infos: session.infos)
        XCTAssertEqual(csv.split(separator: "\n").count, 101)
        XCTAssertTrue(csv.contains("\n1,1,3,8,2,1,1,1,1,1,1,3,3\n"))
    }

    func testMonthlyMedalAndPracticeCannotRewriteScores() throws {
        let month = PuzzleMonth(day: 1)
        XCTAssertEqual(month.days, 1..<32)
        XCTAssertEqual(month.leading, 3)
        let score = DailyResult(moves: 8, target: 4)
        var results = Dictionary(uniqueKeysWithValues: month.days.map { ($0, score) })
        XCTAssertTrue(month.complete(results))
        results[2] = nil
        XCTAssertFalse(month.complete(results))
        records.results = results
        let game = GameSession(levels: sut, records: records, now: { DailyPuzzle.end(of: 32) })
        game.openCalendar()
        game.practice(game.today)
        guard case .calendar = game.screen else { return XCTFail("Today must not be a practice board") }
        game.practice(1)
        guard case .play(let round) = game.screen else { return XCTFail("Missing practice") }
        for (index, step) in [(0, 1), (1, -1), (2, -1), (3, 1)] {
            game.move(Shift(horizontal: false, index: index, step: step))
        }
        XCTAssertTrue(round.solved)
        XCTAssertEqual(records.results, results)
        XCTAssertEqual(game.dailyResults, results)
        XCTAssertFalse(game.hasDailyDraft)
        XCTAssertEqual(game.rewards.stars, 0)
    }

    func testMergingOfflineDevicesKeepsBestsAndUnlocksWithoutMetrics() throws {
        sut.updateLevelInfos()
        let game = GameSession(levels: sut, records: records)
        XCTAssertFalse(game.cloud.enabled)
        let a = ProgressSnapshot(levels: [1: .init(moves: 1, stars: 2)],
                                 days: [1: DailyResult(moves: 6, target: 4)], points: 90, solved: 5)
        let b = ProgressSnapshot(levels: [1: .init(moves: 2, stars: 1), 2: .init(moves: 1, stars: 3)],
                                 days: [1: DailyResult(moves: 4, target: 4)], points: 60, solved: 4)
        var first = a, second = b
        first.merge(b)
        second.merge(a)
        XCTAssertEqual(first, second)
        game.apply(first)
        game.apply(first)
        XCTAssertEqual(game.snapshot, first)
        XCTAssertEqual(game.rewards.stars, 5)
        XCTAssertEqual(game.bestScore, 90)
        XCTAssertEqual(game.latest, 3)
        XCTAssertFalse(game.infos[2].locked)
        XCTAssertEqual(records.results[1]?.moves, 4)
        XCTAssertTrue(game.insights.totals.isEmpty)
    }
}
