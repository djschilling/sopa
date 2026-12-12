import XCTest
import UIKit
@testable import SOPA

final class GameServiceImplTest: XCTestCase {
    private let levelTranslator = LevelTranslator()

    private let solvedLevelStrings = [
        "21",
        "4",
        "4",
        "#",
        "nnnnnn",
        "noooon",
        "saaaaf",
        "noooon",
        "noooon",
        "nnnnnn"
    ]

    func testShiftLineDoesNothingWhenPuzzleIsAlreadySolved() {
        let level = levelTranslator.fromString(levelLines: solvedLevelStrings)
        let sut = GameServiceImpl(level: level)

        let beforeMoveCount = level.movesCounter
        let beforeRow = level.tiles.map { $0[2].shortcut }

        sut.shiftLine(horizontal: true, row: 1, steps: 1)

        let afterRow = level.tiles.map { $0[2].shortcut }
        XCTAssertEqual(level.movesCounter, beforeMoveCount)
        XCTAssertEqual(afterRow, beforeRow)
        XCTAssertTrue(sut.solvedPuzzle())
    }
}

final class RoundTests: XCTestCase {
    func testUsesSystemFontsWithoutLegacyFontFiles() {
        for name in ["Impact", "progbot"] {
            XCTAssertNil(Bundle.main.url(forResource: name, withExtension: "ttf"))
        }
        XCTAssertNil(Bundle.main.object(forInfoDictionaryKey: "UIAppFonts"))
    }

    func testBaukastenResourcesAreBundled() {
        XCTAssertNotNil(UIImage(named: "Blocks"))
        XCTAssertNotNil(NSDataAsset(name: "Slide"))
        XCTAssertNotNil(NSDataAsset(name: "Connected"))
        XCTAssertNotNil(NSDataAsset(name: "Tick"))
    }

    func testGuidedSwipeSolvesTutorialAndRestartRestoresInitialBoard() {
        let round = Round.tutorial()
        let tiles = round.level.tiles
        XCTAssertFalse(round.move(Shift(horizontal: true, index: 0, step: 1)))
        XCTAssertEqual(round.moves, 0)
        XCTAssertTrue(round.move(.tutorial))
        XCTAssertTrue(round.solved)
        XCTAssertEqual(round.moves, 1)
        XCTAssertEqual(round.level.tiles[4][2].shortcut, "a")
        XCTAssertFalse(round.move(.tutorial))
        round.restart()
        XCTAssertEqual(round.level.tiles, tiles)
        XCTAssertEqual(round.moves, 0)
        XCTAssertFalse(round.solved)
        XCTAssertNil(round.lastShift)
    }

    func testLevel93SwipesMatchDesignAndSolveInSixMoves() {
        let round = Round(LevelFileService().getLevel(id: 93), mode: .level)
        for (horizontal, index, step) in [
            (true, 1, 1), (false, 0, 1), (false, 3, -1), (true, 0, -1), (true, 3, 1), (true, 3, 1)
        ] {
            XCTAssertTrue(round.move(Shift(horizontal: horizontal, index: index, step: step)))
            if round.moves == 3 {
                XCTAssertEqual(round.level.description.components(separatedBy: "#\n").last,
                               "nnnnnn\nncouan\nfagugn\nnougon\nnoooin\nnnsnnn\n")
            }
        }
        XCTAssertEqual(round.moves, round.target)
        XCTAssertTrue(round.solved)
    }
}

final class CampaignPlayTests: XCTestCase {
    func testEveryPuzzleCanBePlayedOptimallyWithHintsAndWaterReachesItsGoal() throws {
        let files = LevelFileService()
        XCTAssertEqual(Campaign.ids.count, 100)
        XCTAssertEqual(Campaign.ids.sorted(), files.getAvailableLevelIds())
        XCTAssertEqual(Campaign.pages.flatMap(\.indices), Array(0..<100))
        let chapters = Campaign.chapters.map { chapter in
            chapter.ids.compactMap { files.getLevel(id: $0).minimumMovesToSolve }
        }
        let averages = chapters.map { Double($0.reduce(0, +)) / Double($0.count) }
        XCTAssertEqual(averages, averages.sorted())
        for (index, id) in Campaign.ids.enumerated() {
            let round = Round(files.getLevel(id: id), mode: .level, number: index + 1)
            for _ in 0..<round.target {
                let hint = try XCTUnwrap(PuzzleHints.next(round.level), "File \(id)")
                XCTAssertTrue(round.move(hint))
            }
            XCTAssertEqual(round.moves, round.target)
            XCTAssertTrue(round.solved, "File \(id)")
            XCTAssertTrue(round.flow.reachedGate)
            XCTAssertEqual(round.flow.pipes.count, round.level.tilesCount)
            XCTAssertFalse(round.canUndo)
        }
    }

    func testPartialConnectionAndUndoRestoreBoardFlowAndScore() throws {
        let round = Round(LevelFileService().getLevel(id: 9), mode: .level)
        let initial = round.level.tiles
        XCTAssertEqual(round.flow.pipes.count, 1)
        XCTAssertNotNil(round.flow.outlet)
        XCTAssertTrue(round.move(Shift(horizontal: false, index: 3, step: 1)))
        XCTAssertTrue(round.flow.incomplete)
        XCTAssertEqual(round.flow.pipes.count, 2)
        XCTAssertEqual(round.flow.total, 6)
        XCTAssertFalse(round.solved)
        XCTAssertNil(PuzzleHints.next(round.level))
        XCTAssertTrue(round.move(Shift(horizontal: true, index: 3, step: 1)))
        XCTAssertTrue(round.undo())
        XCTAssertTrue(round.flow.incomplete)
        XCTAssertTrue(round.undo())
        XCTAssertFalse(round.undo())
        XCTAssertEqual(round.moves, 0)
        XCTAssertEqual(round.level.tiles, initial)
        XCTAssertEqual(round.flow.pipes.count, 1)
        for _ in 0..<2 { round.move(try XCTUnwrap(PuzzleHints.next(round.level))) }
        XCTAssertTrue(round.solved)
        XCTAssertEqual(round.level.movesCounter, 2)
        XCTAssertEqual(StarCalculator().getStars(neededMoves: round.moves, minimumMoves: round.target), 3)
    }

    func testTimedAndTutorialRoundsCannotUndoAndRestartClearsHistory() {
        for mode in [Round.Mode.timed, .tutorial, .level] {
            let round = Round(LevelFileService().getLevel(id: 1), mode: mode)
            XCTAssertFalse(round.move(Shift(horizontal: true, index: 0, step: 1)))
            XCTAssertTrue(round.move(Shift.tutorial.inverse))
            XCTAssertEqual(round.canUndo, mode == .level)
            if mode != .level { XCTAssertFalse(round.undo()) }
            round.restart()
            XCTAssertFalse(round.undo())
            XCTAssertEqual(round.moves, 0)
        }
    }

    func testDragLocksAxisCancelsAndLimitsToOneTile() throws {
        var drag = try XCTUnwrap(BoardDrag(start: CGPoint(x: 200, y: 145),
                                           translation: CGSize(width: 14, height: 3), size: 400, count: 4))
        XCTAssertFalse(drag.commits)
        drag.update(CGSize(width: -46, height: 130), cell: 80)
        XCTAssertTrue(drag.commits)
        XCTAssertEqual(drag.shift, .tutorial)
        drag.update(CGSize(width: -200, height: 5), cell: 80)
        XCTAssertEqual(drag.fraction, 1)
        drag.update(.zero, cell: 80)
        XCTAssertFalse(drag.commits)
        XCTAssertNil(BoardDrag(start: .zero, translation: CGSize(width: 50, height: 0), size: 400, count: 4))
    }
}

extension CampaignPlayTests {
    func testOpeningGuidesTeachRowColumnAndWrap() throws {
        let expected = [Shift.tutorial, Shift(horizontal: false, index: 2, step: -1),
                        Shift(horizontal: false, index: 2, step: 1)]
        for (i, id) in Campaign.ids.prefix(3).enumerated() {
            let round = Round(LevelFileService().getLevel(id: id), mode: .level)
            let hint = try XCTUnwrap(PuzzleHints.next(round.level))
            XCTAssertEqual(hint, expected[i])
            let bottom = round.level.tiles[3][4]
            XCTAssertTrue(round.move(hint))
            if i == 2 {
                XCTAssertNotEqual(bottom.shortcut, "o")
                XCTAssertEqual(round.level.tiles[3][1], bottom)
                XCTAssertFalse(round.solved)
            } else {
                XCTAssertTrue(round.solved)
            }
        }
    }
}

final class RewardsTests: XCTestCase {
    func testStyleThresholdsAndUnavailableSavedStyle() {
        XCTAssertEqual(GameStyle.allCases.map(\.threshold), [0, 30, 75, 150, 225, 300])
        XCTAssertEqual(GameStyle.available("unknown", stars: 300), .classic)
        for style in GameStyle.allCases.dropFirst() {
            XCTAssertEqual(GameStyle.available(style.rawValue, stars: style.threshold - 1), .classic)
            XCTAssertEqual(GameStyle.available(style.rawValue, stars: style.threshold), style)
        }
        XCTAssertNotNil(NSDataAsset(name: "Snap"))
    }

    func testPerfectChapterUnlocksDesignAndTwoMilestonesOnlyOnce() {
        func rewards(last: Int) -> Rewards {
            let infos = Campaign.ids.enumerated().map { index, id in
                let stars = index < 9 ? 3 : (index == 9 ? last : 0)
                return LevelInfo(levelId: id, locked: false, fewestMoves: stars > 0 ? 2 : -1,
                                 stars: stars, time: 0)
            }
            return Rewards(infos: infos, longestDaily: 0)
        }
        let before = rewards(last: 0)
        XCTAssertEqual(before.nextStyle, .pastel)
        XCTAssertEqual(rewards(last: 2).earned, 1)
        let after = rewards(last: 3)
        XCTAssertEqual(after.stars, 30)
        XCTAssertEqual(after.earned, 2)
        XCTAssertEqual(after.nextStyle, .night)
        XCTAssertEqual(after.unlocks(since: before).count, 3)
        XCTAssertTrue(after.unlocks(since: after).isEmpty)
    }

    func testDailyStreakEarnsMilestoneWithoutCampaignStars() {
        let before = Rewards(infos: [], longestDaily: 6)
        let after = Rewards(infos: [], longestDaily: 7)
        XCTAssertEqual(before.earned, 0)
        XCTAssertEqual(after.earned, 1)
        XCTAssertEqual(after.unlocks(since: before).count, 1)
        XCTAssertEqual(after.stars, 0)
    }
}

extension GameServiceImplTest {
    func testTwoStarBudgetOnARecoverableDetour() throws {
        let round = Round(LevelFileService().getLevel(id: 86), mode: .level)
        XCTAssertEqual(round.target, 4)
        let first = try XCTUnwrap(PuzzleHints.next(round.level))
        XCTAssertTrue(round.move(first))
        XCTAssertTrue(round.move(first.inverse))
        XCTAssertEqual(round.availableStars, 2)
        XCTAssertTrue(round.undo())
        XCTAssertEqual(round.availableStars, 3)
        XCTAssertTrue(round.move(first.inverse))
        for _ in 0..<4 {
            XCTAssertTrue(round.move(try XCTUnwrap(PuzzleHints.next(round.level))))
            XCTAssertEqual(round.availableStars, 2)
        }
        XCTAssertTrue(round.solved)
    }
}
