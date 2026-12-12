package com.sopaapp

import kotlin.random.Random

data class Difficulty(
    val size: Int,
    val moves: Int,
    val bonus: Int,
    val points: Int,
    val pieces: IntRange,
)

private val stages =
    listOf(
        2 to Difficulty(3, 2, 5, 5, 3..3),
        5 to Difficulty(3, 2, 5, 10, 3..4),
        10 to Difficulty(3, 2, 7, 20, 4..9),
        20 to Difficulty(3, 3, 8, 50, 3..5),
        25 to Difficulty(3, 3, 8, 200, 5..9),
        35 to Difficulty(4, 3, 10, 1000, 6..10),
        40 to Difficulty(4, 3, 8, 2000, 8..12),
        Int.MAX_VALUE to Difficulty(4, 3, 6, 4000, 8..12),
    )

data class Blitz(
    val seconds: Int = 20,
    val points: Int = 0,
    val solved: Int = 0,
    val combo: Int = 0,
    val peak: Int = 0,
    val perfect: Int = 0,
    val bonus: Int = 0,
    val lastBonus: Int = 0,
    val lastPoints: Int = 0,
) {
    val difficulty
        get() = stages.first { solved < it.first }.second

    fun finish(moves: Int): Blitz {
        val d = difficulty
        val extra = minOf(d.bonus, 35 - seconds)
        val streak = if (moves == d.moves) minOf(5, combo + 1) else 0
        val score = maxOf(1, d.points * d.moves / maxOf(moves, d.moves)) * maxOf(1, streak)
        return Blitz(
            seconds + extra,
            points + score,
            solved + 1,
            streak,
            maxOf(peak, streak),
            perfect + if (streak > 0) 1 else 0,
            bonus + extra,
            extra,
            score,
        )
    }
}

// Build a simple edge-to-edge path. A reversible scramble gives an upper
// bound, then reject anything solvable in fewer than the requested 2/3 moves.
fun generateBlitz(d: Difficulty, random: Random = Random.Default): Puzzle {
    val n = d.size
    val moves = Move.all(n)
    fun neighbor(i: Int, side: Int): Int? {
        val x = i % n + dx[side]
        val y = i / n + dy[side]
        return if (x in 0 until n && y in 0 until n) y * n + x else null
    }
    val gates =
        (0 until n * n).flatMap { i ->
            (0..3).filter { neighbor(i, it) == null }.map { Gate(i, it) }
        }
    while (true) {
        val start = gates.random(random)
        val path = mutableListOf(start.cell)
        val count = d.pieces.random(random)
        while (path.size < count) {
            val next = (0..3).mapNotNull { neighbor(path.last(), it) }.filter { it !in path }
            if (next.isEmpty()) break
            path += next.random(random)
        }
        if (path.size != count) continue
        val end = gates.filter { it.cell == path.last() }.randomOrNull(random) ?: continue
        val cells = CharArray(n * n) { 'o' }
        var entry = start.side
        for ((k, cell) in path.withIndex()) {
            val exit =
                if (k == count - 1) end.side else (0..3).first { neighbor(cell, it) == path[k + 1] }
            cells[cell] =
                pipes.entries
                    .first { (_, ports) -> ports == (entry to exit) || ports == (exit to entry) }
                    .key
            entry = exit xor 2
        }
        var state = cells.concatToString()
        repeat(d.moves) {
            state = moves.shuffled(random).first { it.apply(state, n) != state }.apply(state, n)
        }
        val puzzle = Puzzle(n, d.moves, state, start, end)
        fun shorter(board: String, depth: Int): Boolean {
            if (puzzle.trace(board).solved) return true
            return depth > 0 &&
                moves.any {
                    val next = it.apply(board, n)
                    next != board && shorter(next, depth - 1)
                }
        }
        if (!shorter(state, d.moves - 1)) return puzzle
    }
}
