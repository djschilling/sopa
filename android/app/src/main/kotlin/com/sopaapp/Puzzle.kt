package com.sopaapp

import java.time.LocalDate
import org.json.JSONArray
import org.json.JSONObject

// Stable file IDs, not display numbers, index records, drafts and offline hints.
val chapters =
    listOf(
        listOf(1, 2, 4, 15, 8, 3, 13, 32, 9, 5),
        listOf(14, 11, 19, 44, 17, 10, 24, 6, 35, 23, 12, 20, 40, 18, 41),
        listOf(7, 16, 31, 22, 26, 30, 25, 33, 27, 36, 28, 34, 29, 21, 38),
        listOf(39, 86, 43, 88, 37, 45, 42, 46, 82, 48, 54, 84, 47, 52, 87, 79, 53, 89, 50, 80),
        listOf(59, 90, 55, 97, 70, 56, 78, 58, 99, 77, 62, 51, 94, 61, 73, 83, 57, 60, 95, 63),
        listOf(85, 65, 72, 98, 74, 64, 76, 66, 69, 81, 71, 75, 96, 67, 68, 92, 101, 91, 93, 100),
    )
val campaign = chapters.flatten()
val epoch: LocalDate = LocalDate.of(2026, 1, 1)

fun dayOf(date: LocalDate) = (date.toEpochDay() - epoch.toEpochDay()).toInt() + 1

fun dateOf(day: Int): LocalDate = epoch.plusDays(day.toLong() - 1)

enum class Mode {
    LEVEL,
    DAILY,
    PRACTICE,
    BLITZ,
    HELP,
}

val dx = intArrayOf(1, 0, -1, 0)
val dy = intArrayOf(0, 1, 0, -1)
val pipes =
    mapOf(
        'a' to (0 to 2),
        'c' to (1 to 2),
        'u' to (0 to 1),
        'i' to (1 to 3),
        'g' to (2 to 3),
        'e' to (0 to 3),
    )

data class Gate(val cell: Int, val side: Int)

data class Move(val line: Int, val dir: Int) {
    val horizontal
        get() = dir % 2 == 0

    val inverse
        get() = Move(line, dir xor 2)

    val code
        get() = (line + 1).toString() + "RDLU"[dir]

    fun includes(cell: Int, size: Int) = (if (horizontal) cell / size else cell % size) == line

    fun apply(board: String, size: Int): String {
        require(line in 0 until size && dir in 0..3)
        val out = board.toCharArray()
        for (i in 0 until size) {
            val x = if (horizontal) i else line
            val y = if (horizontal) line else i
            out[((y + dy[dir] + size) % size) * size + (x + dx[dir] + size) % size] =
                board[y * size + x]
        }
        return out.concatToString()
    }

    companion object {
        fun parse(code: String) = Move(code.first().digitToInt() - 1, "RDLU".indexOf(code.last()))

        fun all(size: Int) = List(size * 4) { Move(it / 4, it % 4) }
    }
}

data class Flow(
    val segments: Map<Int, Int>,
    val solved: Boolean,
    val reachedGate: Boolean = false,
) {
    val incomplete
        get() = reachedGate && !solved
}

data class Puzzle(
    val size: Int,
    val target: Int,
    val board: String,
    val start: Gate,
    val end: Gate,
) {
    fun trace(state: String): Flow {
        val path = linkedMapOf<Int, Int>()
        var (cell, entry) = start
        while (cell !in path) {
            val (a, b) = pipes[state[cell]] ?: break
            if (entry != a && entry != b) break
            path[cell] = entry
            val out = a + b - entry
            if (cell == end.cell && out == end.side)
                return Flow(path, path.size == state.count { it != 'o' }, true)
            val x = cell % size + dx[out]
            val y = cell / size + dy[out]
            if (x !in 0 until size || y !in 0 until size) break
            cell = y * size + x
            entry = out xor 2
        }
        return Flow(path, false)
    }

    companion object {
        fun parse(target: Int, field: String): Puzzle {
            val n = 4
            fun gate(letter: Char): Gate {
                val k = field.indexOf(letter)
                val x = k % 6 - 1
                val y = k / 6 - 1
                return when {
                    x < 0 -> Gate(y * n, 2)
                    x == n -> Gate(y * n + n - 1, 0)
                    y < 0 -> Gate(x, 3)
                    else -> Gate(n * (n - 1) + x, 1)
                }
            }
            val cells = field.filter { it in "oacugie" }
            require(cells.length == n * n && 's' in field && 'f' in field)
            return Puzzle(n, target, cells, gate('s'), gate('f'))
        }

        val tutorial =
            parse(
                1,
                listOf("nnnnnn", "noooon", "naoouf", "nooion", "nooeas", "nnnnnn").joinToString(""),
            )
    }
}

class Catalog(read: (String) -> String) {
    val levels =
        campaign.associateWith { id ->
            val rows = read("$id.lv").trim().lines()
            Puzzle.parse(rows[1].trim().toInt(), rows.drop(4).joinToString(""))
        }
    private val days = JSONArray(read("daily.json"))
    private val hints = JSONObject(read("hints.json"))
    private val goals = JSONObject(read("goals.json"))

    fun daily(day: Int): Puzzle {
        val item = days.getString(Math.floorMod(day - 1, days.length()))
        return Puzzle.parse(item[0].digitToInt(), item.drop(1))
    }

    fun hint(id: Int, board: String): Move? =
        hints
            .optJSONObject(id.toString())
            ?.optString(board)
            ?.takeIf { it.length == 2 }
            ?.let(Move::parse)

    // Hints contain every optimal position. For a detour, search from both ends
    // of the puzzle to decide whether two stars are still reachable.
    fun potential(round: Round): Int {
        val target = round.puzzle.target
        if (round.solved) return round.stars
        if (round.count == 0) return round.limit
        if (round.limit == 1) return 1
        val budget = (5 * target - 1) / 3 - round.count
        if (budget <= 0) return 1
        val ends = goals.getJSONArray(round.id.toString())
        val solutions = List(ends.length()) { pack(ends.getString(it)) }
        val origin = pack(round.board)
        fun possible(steps: Int): Boolean {
            if (steps <= 0) return false
            val reverse = minOf(3, (steps - 1) / 2)
            val near = reachable(solutions, reverse)
            return origin in near ||
                reachable(listOf(origin), steps - reverse, near).any { it in near }
        }
        if (round.limit == 3 && possible(target - round.count)) return 3
        return if (possible(budget)) 2 else 1
    }
}

// One nibble per cell. Rotating a row or column wraps the tile at the edge.
private fun pack(s: String) = s.fold(0L) { v, c -> (v shl 4) or "oacugie".indexOf(c).toLong() }

private fun reachable(seed: List<Long>, depth: Int, stop: Set<Long> = emptySet()): Set<Long> {
    val seen = seed.toHashSet()
    var layer = seed
    repeat(depth) {
        val next = ArrayList<Long>()
        for (v in layer) for (i in 0..3) {
            val row = v and (65535L shl (16 * i))
            val col = v and (0x000f000f000f000fL shl (4 * i))
            val across = (v xor row) or (((row shl 4) or (row ushr 12)) and (65535L shl (16 * i)))
            val down =
                (v xor col) or
                    (((col shl 16) or (col ushr 48)) and (0x000f000f000f000fL shl (4 * i)))
            val back = (v xor row) or (((row ushr 4) or (row shl 12)) and (65535L shl (16 * i)))
            val up =
                (v xor col) or
                    (((col ushr 16) or (col shl 48)) and (0x000f000f000f000fL shl (4 * i)))
            for (shifted in longArrayOf(across, down, back, up)) {
                if (shifted in stop) return setOf(shifted)
                if (seen.add(shifted)) next.add(shifted)
            }
        }
        layer = next
    }
    return seen
}

fun stars(moves: Int, target: Int) =
    when {
        moves <= target -> 3
        3 * moves < 5 * target -> 2
        else -> 1
    }

data class Round(
    val puzzle: Puzzle,
    val mode: Mode,
    val number: Int,
    val board: String = puzzle.board,
    val moves: List<Move> = emptyList(),
    val hinted: Set<String> = emptySet(),
    val last: Move? = null,
) {
    val id
        get() = campaign[number - 1]

    val count
        get() = moves.size

    val flow = puzzle.trace(board)
    val solved
        get() = flow.solved

    val limit
        get() = maxOf(1, 3 - hinted.size)

    val stars
        get() = minOf(limit, stars(count, puzzle.target))

    fun shift(move: Move): Round {
        if (solved) return this
        val next = move.apply(board, puzzle.size)
        if (next == board) return this
        return copy(board = next, moves = moves + move, last = move)
    }

    fun undo(): Round {
        if (solved || moves.isEmpty() || mode == Mode.BLITZ) return this
        val back = moves.last().inverse
        return copy(board = back.apply(board, puzzle.size), moves = moves.dropLast(1), last = back)
    }

    fun withHint() = if (mode == Mode.LEVEL && !solved) copy(hinted = hinted + board) else this

    fun restart() = Round(puzzle, mode, number)
}
