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
