import Foundation

class StarCalculator {
    // Two stars require target / moves > 0.6, strictly.
    func twoStarBudget(_ target: Int) -> Int { (5 * target - 1) / 3 }

    func getStars(neededMoves: Int, minimumMoves: Int) -> Int {
        if neededMoves <= minimumMoves { return 3 }
        return neededMoves <= twoStarBudget(minimumMoves) ? 2 : 1
    }
}
