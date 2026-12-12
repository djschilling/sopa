import Foundation

protocol JustPlaySceneObserver: AnyObject {
    func updateJustPlayScene(remainingTime: Int)
}

protocol TimeBasedGameService {
    func getRemainingTime() -> Int
    func addTime(_ seconds: Int)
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

    func addTime(_ seconds: Int) {
        remainingTime += seconds
        notifyObservers()
    }

    func start() {
        guard timer == nil, remainingTime > 0 else {
            notifyObservers()
            return
        }

        let countdown = Timer(timeInterval: 1.0, repeats: true) { [weak self] currentTimer in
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
        timer = countdown
        RunLoop.main.add(countdown, forMode: .common)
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
    let multiplier: Int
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
    static let startTime = 20
    static let timeLimit = 35
    private var perfectRun = 0
    private var lastScore = 0

    func breakCombo() { perfectRun = 0 }

    private let difficultyGameSize = [5, 5, 5, 5, 5, 6, 6, 6, 6]
    private let difficultyMoves = [2, 2, 2, 3, 3, 3, 3, 3, 3]
    private let difficultyTime = [5, 5, 7, 8, 8, 10, 8, 6, 6]
    private let difficultyScore = [5, 10, 20, 50, 200, 1000, 2000, 4000, 8000]
    private let difficultyTubesMin = [3, 3, 4, 3, 5, 6, 8, 8, 10]
    private let difficultyTubesMax = [3, 4, 9, 5, 9, 10, 12, 12, 16]

    func calculateResult(justPlayLevelResult: JustPlayLevelResult) -> JustPlayResult {
        let levelSetting = getCurrentLevelSetting()

        let won = justPlayLevelResult.leftTime >= 0
        let perfect = won && justPlayLevelResult.moves == justPlayLevelResult.minLevelMoves
        perfectRun = perfect ? min(5, perfectRun + 1) : 0
        let multiplier = max(1, perfectRun)
        let available = max(0, Self.timeLimit - justPlayLevelResult.leftTime)
        let extraTime = won ? min(available, levelSetting.extraTime) : 0
        let efficiency = min(1, Double(justPlayLevelResult.minLevelMoves) / Double(max(1, justPlayLevelResult.moves)))
        let award = won ? max(1, Int(Double(levelSetting.maxScore) * efficiency)) * multiplier : 0
        let currentScore = lastScore + award
        let justPlayResult = JustPlayResult(levelCount: levelCount, leftTime: justPlayLevelResult.leftTime,
                                            extraTime: extraTime, lastScore: lastScore,
                                            score: currentScore, multiplier: multiplier)

        lastScore = currentScore
        levelCount += 1

        return justPlayResult
    }

    func getNextLevel() -> JustPlayLevel {
        let currentLevelSetting = getCurrentLevelSetting()
        let level = levelCreator.generateLevel(size: currentLevelSetting.size, moves: currentLevelSetting.moves, minTubes: currentLevelSetting.minTubes, maxTubes: currentLevelSetting.maxTubes)
        level.id = levelCount
        return JustPlayLevel(level: level)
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
}
