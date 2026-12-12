package com.sopaapp

import java.time.YearMonth
import org.json.JSONArray
import org.json.JSONObject

data class Best(val moves: Int, val stars: Int) {
    fun merge(other: Best) = Best(minOf(moves, other.moves), maxOf(stars, other.stars))
}

data class Progress(
    val levels: Map<Int, Best> = emptyMap(),
    val daily: Map<Int, Int> = emptyMap(),
    val high: Int = 0,
    val blitzBoards: Int = 0,
) {
    val total
        get() = levels.values.sumOf { it.stars }

    val next
        get() = campaign.indexOfFirst { it !in levels }.let { if (it < 0) 100 else it + 1 }

    val missing
        get() = campaign.filter { (levels[it]?.stars ?: 0) in 1..2 }

    fun unlocked(number: Int) =
        number in 1..100 && (number <= next || campaign[number - 1] in levels)

    fun completeChapter(index: Int) = chapters[index].all { it in levels }

    fun perfectChapter(index: Int) = chapters[index].all { levels[it]?.stars == 3 }

    fun medal(month: YearMonth) = (1..month.lengthOfMonth()).all { dayOf(month.atDay(it)) in daily }

    fun streaks(today: Int): Pair<Int, Int> {
        var last = -1
        var run = 0
        var longest = 0
        for (day in daily.keys.filter { it <= today }.sorted()) {
            run = if (last == day - 1) run + 1 else 1
            longest = maxOf(run, longest)
            last = day
        }
        return (if (last >= today - 1) run else 0) to longest
    }

    fun milestones(today: Int): List<Pair<Int, Int>> {
        var consecutive = 0
        var longest = 0
        for (id in campaign) {
            consecutive = if (levels[id]?.stars == 3) consecutive + 1 else 0
            longest = maxOf(longest, consecutive)
        }
        return listOf(
            longest to 10,
            chapters.indices.count(::completeChapter) to 1,
            total to 100,
            streaks(today).second to 7,
            total to 300,
        )
    }

    fun merge(other: Progress): Progress {
        val records = levels.toMutableMap()
        other.levels.forEach { (id, best) -> records[id] = records[id]?.merge(best) ?: best }
        val days = daily.toMutableMap()
        other.daily.forEach { (day, moves) -> days[day] = minOf(days[day] ?: moves, moves) }
        return Progress(
            records,
            days,
            maxOf(high, other.high),
            if (high == other.high) maxOf(blitzBoards, other.blitzBoards)
            else if (high > other.high) blitzBoards else other.blitzBoards,
        )
    }

    fun encode(): String {
        val results = JSONObject()
        levels.forEach { (id, b) ->
            results.put(id.toString(), JSONArray().put(b.moves).put(b.stars))
        }
        val days = JSONObject()
        daily.forEach { (day, moves) -> days.put(day.toString(), moves) }
        return JSONObject()
            .put("sopa", 1)
            .put("levels", results)
            .put("days", days)
            .put("score", high)
            .put("boards", blitzBoards)
            .toString()
    }

    companion object {
        fun decode(raw: String): Progress {
            val obj = JSONObject(raw)
            require(obj.getInt("sopa") == 1)
            val levels = obj.getJSONObject("levels")
            val days = obj.getJSONObject("days")
            val scores =
                levels.keys().asSequence().associate { k ->
                    val row = levels.getJSONArray(k)
                    val best = Best(row.getInt(0), row.getInt(1))
                    require(k.toInt() in campaign && best.stars in 1..3 && best.moves > 0)
                    k.toInt() to best
                }
            val daily =
                days.keys().asSequence().associate { k ->
                    val moves = days.getInt(k)
                    require(k.toInt() in 1..1000000 && moves > 0)
                    k.toInt() to moves
                }
            return Progress(scores, daily, obj.getInt("score"), obj.getInt("boards"))
        }
    }
}

fun Round.draft(): String =
    JSONObject()
        .put("field", puzzle.board)
        .put("moves", moves.joinToString("") { it.code })
        .put("hints", JSONArray(hinted))
        .toString()

fun Round.restore(raw: String?): Round {
    if (raw == null) return this
    return runCatching {
            val obj = JSONObject(raw)
            require(obj.getString("field") == puzzle.board)
            val seen = obj.getJSONArray("hints")
            val history = obj.getString("moves").chunked(2).map(Move::parse)
            var state = puzzle.board
            for (m in history) state = m.apply(state, puzzle.size)
            require(!puzzle.trace(state).solved)
            copy(
                board = state,
                moves = history,
                hinted = (0 until seen.length()).map(seen::getString).toSet(),
            )
        }
        .getOrDefault(this)
}

data class Metrics(
    val attempts: Int = 0,
    val millis: Long = 0,
    val moves: Int = 0,
    val hints: Int = 0,
    val restarts: Int = 0,
    val undos: Int = 0,
    val exits: Int = 0,
    val wins: Int = 0,
    val totalStars: Int = 0,
    val unassisted: Int = 0,
) {
    fun encode() =
        listOf(attempts, millis, moves, hints, restarts, undos, exits, wins, totalStars, unassisted)
            .joinToString(",")

    companion object {
        fun decode(s: String?): Metrics {
            if (s == null) return Metrics()
            val v = s.split(",")
            return Metrics(
                v[0].toInt(),
                v[1].toLong(),
                v[2].toInt(),
                v[3].toInt(),
                v[4].toInt(),
                v[5].toInt(),
                v[6].toInt(),
                v[7].toInt(),
                v[8].toInt(),
                v[9].toInt(),
            )
        }
    }
}
