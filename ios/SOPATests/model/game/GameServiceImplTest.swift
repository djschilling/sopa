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
    func testBaukastenResourcesAreBundled() {
        XCTAssertNotNil(UIImage(named: "Blocks"))
        XCTAssertNotNil(NSDataAsset(name: "Slide"))
        XCTAssertNotNil(NSDataAsset(name: "Connected"))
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
