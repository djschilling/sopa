import XCTest
@testable import SOPA

final class LevelServiceImplUnlockingTest: XCTestCase {
    func testFreshStateStartsAtOne() {
        let availableIds = Campaign.ids
        let levelInfos = availableIds.map {
            LevelInfo(levelId: $0, locked: ($0 != 1), fewestMoves: -1, stars: 0, time: .nan)
        }
        let nextNumber = Campaign.nextNumber(in: Campaign.ordered(levelInfos))

        XCTAssertEqual(nextNumber, 1)
    }

    func testNextNumberFollowsCompletedPrefix() {
        let availableIds = Campaign.ids
        let levelInfos = availableIds.map {
            LevelInfo(levelId: $0, locked: false, fewestMoves: (availableIds.prefix(3).contains($0) ? 10 : -1), stars: 0, time: .nan)
        }
        let nextNumber = Campaign.nextNumber(in: Campaign.ordered(levelInfos))

        XCTAssertEqual(nextNumber, 4)
    }

    func testCompleteCampaignOffersLastPuzzle() {
        let availableIds = Campaign.ids
        let levelInfos = availableIds.map {
            LevelInfo(levelId: $0, locked: false, fewestMoves: 1, stars: 3, time: 1.0)
        }
        let nextNumber = Campaign.nextNumber(in: Campaign.ordered(levelInfos))

        XCTAssertEqual(nextNumber, 100)
    }
}
