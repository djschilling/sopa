import XCTest
@testable import SOPA

final class JustPlayServiceTest: XCTestCase {
    func testScoreAndDifficultyProgressionAtBoundaries() {
        let service = JustPlayServiceImpl()

        // Level 1 -> difficulty 0 (maxScore 5)
        var result = service.calculateResult(
            justPlayLevelResult: JustPlayLevelResult(leftTime: 10, moves: 1, minLevelMoves: 1)
        )
        XCTAssertEqual(result.lastScore, 0)
        XCTAssertEqual(result.score, 5)
        XCTAssertEqual(result.extraTime, 5)
        XCTAssertEqual(result.levelCount, 1)

        // Level 2 -> difficulty 0 again
        result = service.calculateResult(
            justPlayLevelResult: JustPlayLevelResult(leftTime: 10, moves: 1, minLevelMoves: 1)
        )
        XCTAssertEqual(result.lastScore, 5)
        XCTAssertEqual(result.score, 15)
        XCTAssertEqual(result.multiplier, 2)
        XCTAssertEqual(result.levelCount, 2)

        // Level 3 -> difficulty 1 (maxScore 10)
        result = service.calculateResult(
            justPlayLevelResult: JustPlayLevelResult(leftTime: 10, moves: 1, minLevelMoves: 1)
        )
        XCTAssertEqual(result.lastScore, 15)
        XCTAssertEqual(result.score, 45)
        XCTAssertEqual(result.multiplier, 3)
        XCTAssertEqual(result.levelCount, 3)
    }

    func testLostRoundDoesNotIncreaseScore() {
        let service = JustPlayServiceImpl()

        _ = service.calculateResult(
            justPlayLevelResult: JustPlayLevelResult(leftTime: 10, moves: 1, minLevelMoves: 1)
        )
        let resultAfterLoss = service.calculateResult(
            justPlayLevelResult: JustPlayLevelResult(leftTime: -1, moves: 99, minLevelMoves: 1)
        )

        XCTAssertEqual(resultAfterLoss.lastScore, 5)
        XCTAssertEqual(resultAfterLoss.score, 5)
    }

    func testExtraTimeIsCappedAtThirtyFive() {
        let service = JustPlayServiceImpl()

        let result = service.calculateResult(
            justPlayLevelResult: JustPlayLevelResult(leftTime: 34, moves: 1, minLevelMoves: 1)
        )

        XCTAssertEqual(result.extraTime, 1)
        XCTAssertEqual(result.leftTime, 34)
    }
}

extension JustPlayServiceTest {
    func testPerfectComboCapsAtFiveAndResetsOnDetourOrRestart() {
        let service = JustPlayServiceImpl()
        func multiplier(_ moves: Int) -> Int {
            service.calculateResult(justPlayLevelResult:
                JustPlayLevelResult(leftTime: 20, moves: moves, minLevelMoves: 2)).multiplier
        }
        XCTAssertEqual((0..<6).map { _ in multiplier(2) }, [1, 2, 3, 4, 5, 5])
        XCTAssertEqual(multiplier(3), 1)
        XCTAssertEqual(multiplier(2), 1)
        XCTAssertEqual(multiplier(2), 2)
        service.breakCombo()
        XCTAssertEqual(multiplier(2), 1)
    }
}

final class DailyPuzzleTests: XCTestCase {
    func testSameUTCDayProducesSamePuzzleAndCatalogHasNoDuplicates() {
        let boundary = Date(timeIntervalSince1970: 1_767_225_600) // 2026-01-01 UTC
        XCTAssertEqual(DailyPuzzle.number(at: boundary), 1)
        XCTAssertEqual(DailyPuzzle.number(at: boundary.addingTimeInterval(86_399)), 1)
        XCTAssertEqual(DailyPuzzle.number(at: boundary.addingTimeInterval(86_400)), 2)
        XCTAssertEqual(Set(DailyPuzzle.catalog.map { $0.dropFirst() }).count, 1092)
        for day in 1...DailyPuzzle.catalog.count {
            let level = DailyPuzzle.level(for: day)
            XCTAssertTrue((3...5).contains(level.minimumMovesToSolve ?? 0))
            XCTAssertFalse(GameFieldService().solvedPuzzle(level: level))
            XCTAssertEqual(level.tiles, DailyPuzzle.level(for: day + DailyPuzzle.catalog.count).tiles)
        }
    }

    func testStreakRemainsUntilDayIsMissedAndLongestIsRetained() {
        let result = DailyResult(moves: 5, target: 4)
        let history = [1: result, 2: result, 3: result, 6: result, 7: result]
        XCTAssertEqual(DailyStats(results: history, today: 7).streak, 2)
        XCTAssertEqual(DailyStats(results: history, today: 8).streak, 2)
        XCTAssertEqual(DailyStats(results: history, today: 9).streak, 0)
        XCTAssertEqual(DailyStats(results: history, today: 9).longest, 3)
        XCTAssertEqual(DailyStats(results: history, today: 9).solved, 5)
    }
}
