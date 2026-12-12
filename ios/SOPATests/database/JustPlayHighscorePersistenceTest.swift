import CoreData
import XCTest
@testable import SOPA

final class JustPlayHighscorePersistenceTest: XCTestCase {
    private var sut: LevelServiceImpl!

    override func setUp() {
        super.setUp()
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
        let session = GameSession(levels: sut)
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
        let session = GameSession(levels: sut)
        for number in 1...100 {
            XCTAssertEqual(session.latest, number)
            session.play(number)
            guard case .play(let round) = session.screen else { return XCTFail("Missing level") }
            XCTAssertEqual(round.number, number)
            XCTAssertTrue(Campaign.pages[session.page].indices.contains(number - 1))
            for _ in 0..<round.target { session.move(try XCTUnwrap(PuzzleHints.next(round.level))) }
            XCTAssertEqual(session.solvedCount, number)
            XCTAssertEqual(session.nextLevel(after: round), number == 100 ? nil : number + 1)
        }
        sut.updateLevelInfos()
        XCTAssertEqual(sut.getLevelInfos().reduce(0) { $0 + $1.stars }, 300)
    }
}
