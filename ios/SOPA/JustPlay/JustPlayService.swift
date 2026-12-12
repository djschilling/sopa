import Foundation

protocol JustPlaySceneObserver: AnyObject {
    func updateJustPlayScene(remainingTime: Int)
}

protocol TimeBasedGameService {
    func getRemainingTime() -> Int
    func start()
    func stop()
    func isRunning() -> Bool
    func attach(observer: JustPlaySceneObserver)
    func detach(observer: JustPlaySceneObserver)
}

private class WeakJustPlayObserver {
    weak var value: JustPlaySceneObserver?

    init(value: JustPlaySceneObserver) {
        self.value = value
    }
}

class TimeBasedGameServiceImpl: TimeBasedGameService {
    private var remainingTime: Int
    private var timer: Timer?
    private var observers: [WeakJustPlayObserver] = []

    init(remainingTime: Int) {
        self.remainingTime = max(0, remainingTime)
    }

    func getRemainingTime() -> Int {
        return remainingTime
    }

    func isRunning() -> Bool {
        return timer != nil
    }

    func start() {
        guard timer == nil, remainingTime > 0 else {
            notifyObservers()
            return
        }

        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] currentTimer in
            guard let strongSelf = self else {
                currentTimer.invalidate()
                return
            }

            strongSelf.remainingTime -= 1
            if strongSelf.remainingTime <= 0 {
                strongSelf.remainingTime = 0
                strongSelf.stop()
            }
            strongSelf.notifyObservers()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func attach(observer: JustPlaySceneObserver) {
        observers.append(WeakJustPlayObserver(value: observer))
    }

    func detach(observer: JustPlaySceneObserver) {
        observers.removeAll { $0.value === observer || $0.value == nil }
    }

    private func notifyObservers() {
        observers = observers.filter { $0.value != nil }
        for observer in observers {
            observer.value?.updateJustPlayScene(remainingTime: remainingTime)
        }
    }
}

struct JustPlayLevel {
    let leftTime: Int
    let level: Level
}

struct JustPlayLevelResult {
    let leftTime: Int
    let moves: Int
    let minLevelMoves: Int
}

struct JustPlayResult {
    let levelCount: Int
    let leftTime: Int
    let extraTime: Int
    let lastScore: Int
    let score: Int
}

private struct LevelSetting {
    let size: Int
    let moves: Int
    let extraTime: Int
    let maxScore: Int
    let minTubes: Int
    let maxTubes: Int
}

protocol JustPlayService {
    func calculateResult(justPlayLevelResult: JustPlayLevelResult) -> JustPlayResult
    func getNextLevel() -> JustPlayLevel
}

class JustPlayServiceImpl: JustPlayService {
    private var levelCount: Int = 1
    private let levelCreator: LevelCreator = LevelCreator()
    private var leftTime: Int = 10
    private var lastScore: Int = 0

    private let difficultyGameSize = [5, 5, 5, 5, 5, 6, 6, 6, 6]
    private let difficultyMoves = [2, 2, 2, 3, 3, 3, 3, 3, 3]
    private let difficultyTime = [5, 5, 7, 8, 8, 10, 8, 6, 6]
    private let difficultyScore = [5, 10, 20, 50, 200, 1000, 2000, 4000, 8000]
    private let difficultyTubesMin = [3, 3, 4, 3, 5, 6, 8, 8, 10]
    private let difficultyTubesMax = [3, 4, 9, 5, 9, 10, 12, 12, 16]

    func calculateResult(justPlayLevelResult: JustPlayLevelResult) -> JustPlayResult {
        let levelSetting = getCurrentLevelSetting()

        leftTime = calculateLeftTime(leftTime: justPlayLevelResult.leftTime, extraTime: levelSetting.extraTime)
        let extraTime = calculateExtraTime(leftTime: justPlayLevelResult.leftTime, extraTime: levelSetting.extraTime)

        let currentScore = calculateNewScore(justPlayLevelResult: justPlayLevelResult, levelSetting: levelSetting)
        let justPlayResult = JustPlayResult(levelCount: levelCount, leftTime: justPlayLevelResult.leftTime, extraTime: extraTime, lastScore: lastScore, score: currentScore)

        lastScore = currentScore
        levelCount += 1

        return justPlayResult
    }

    func getNextLevel() -> JustPlayLevel {
        let currentLevelSetting = getCurrentLevelSetting()
        let level = levelCreator.generateLevel(size: currentLevelSetting.size, moves: currentLevelSetting.moves, minTubes: currentLevelSetting.minTubes, maxTubes: currentLevelSetting.maxTubes)
        level.id = levelCount
        return JustPlayLevel(leftTime: leftTime, level: level)
    }

    private func getCurrentLevelSetting() -> LevelSetting {
        if levelCount <= 2 {
            return buildLevelSetting(difficulty: 0)
        } else if levelCount <= 5 {
            return buildLevelSetting(difficulty: 1)
        } else if levelCount <= 10 {
            return buildLevelSetting(difficulty: 2)
        } else if levelCount <= 20 {
            return buildLevelSetting(difficulty: 3)
        } else if levelCount <= 25 {
            return buildLevelSetting(difficulty: 4)
        } else if levelCount <= 30 {
            return buildLevelSetting(difficulty: 5)
        } else if levelCount <= 35 {
            return buildLevelSetting(difficulty: 5)
        } else if levelCount <= 40 {
            return buildLevelSetting(difficulty: 6)
        } else {
            return buildLevelSetting(difficulty: 7)
        }
    }

    private func buildLevelSetting(difficulty: Int) -> LevelSetting {
        return LevelSetting(
            size: difficultyGameSize[difficulty],
            moves: difficultyMoves[difficulty],
            extraTime: difficultyTime[difficulty],
            maxScore: difficultyScore[difficulty],
            minTubes: difficultyTubesMin[difficulty],
            maxTubes: difficultyTubesMax[difficulty]
        )
    }

    private func calculateLeftTime(leftTime: Int, extraTime: Int) -> Int {
        let calculatedTime = extraTime + leftTime
        return min(35, calculatedTime)
    }

    private func calculateExtraTime(leftTime: Int, extraTime: Int) -> Int {
        let calculatedLeftTime = calculateLeftTime(leftTime: leftTime, extraTime: extraTime)
        if calculatedLeftTime == 35 {
            return 35 - leftTime
        }
        return extraTime
    }

    private func calculateNewScore(justPlayLevelResult: JustPlayLevelResult, levelSetting: LevelSetting) -> Int {
        if justPlayLevelResult.leftTime == -1 {
            return lastScore
        }

        let movesToMinMovesRatio = Double(justPlayLevelResult.minLevelMoves) / Double(max(1, justPlayLevelResult.moves))
        let additionalScore = Double(levelSetting.maxScore) * movesToMinMovesRatio

        return lastScore + Int(additionalScore)
    }
}
