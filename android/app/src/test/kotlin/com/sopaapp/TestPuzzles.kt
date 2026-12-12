package com.sopaapp

import java.io.File
import java.time.LocalDate
import kotlin.random.Random
import org.junit.Assert.*
import org.junit.Test

class TestPuzzles {
    private val catalog = Catalog { File("../../ios/SOPA/levels", it).readText() }

    @Test
    fun entireCampaign() {
        assertEquals(100, campaign.toSet().size)
        for ((i, id) in campaign.withIndex()) {
            val puzzle = catalog.levels.getValue(id)
            var round = Round(puzzle, Mode.LEVEL, i + 1)
            repeat(puzzle.target) {
                assertFalse(round.solved)
                val move = requireNotNull(catalog.hint(id, round.board)) { "No hint for $id" }
                val next = round.shift(move)
                assertEquals(round.board, move.inverse.apply(next.board, 4))
                round = next
                assertEquals("Potential for $id", 3, catalog.potential(round))
            }
            assertTrue("Unsolved: $id", round.solved)
            assertEquals(3, round.stars)
        }
    }

    @Test
    fun tutorialAndHintCap() {
        assertTrue(Round(Puzzle.tutorial, Mode.HELP, 0).shift(Move(1, 2)).solved)
        val id = campaign.last()
        val r = Round(catalog.levels.getValue(id), Mode.LEVEL, 100)
        val a = r.withHint().shift(catalog.hint(id, r.board)!!)
        assertEquals(2, a.limit)
        assertEquals(2, a.undo().withHint().limit)
        assertEquals(1, a.withHint().limit)
        assertEquals(3, a.withHint().restart().limit)
        assertEquals(2, stars(4, 3))
        assertEquals(1, stars(5, 3))
        val first = Round(catalog.levels.getValue(1), Mode.LEVEL, 1)
        assertEquals(1, catalog.potential(first.shift(Move(1, 0))))
    }

    @Test
    fun dailySchedule() {
        assertEquals(346, dayOf(LocalDate.of(2026, 12, 12)))
        assertEquals(catalog.daily(1), catalog.daily(1093))
        assertEquals("ieoooiacoooooioo", catalog.daily(346).board)
        val unique = (1..1092).map(catalog::daily).toSet()
        assertEquals(1092, unique.size)
        assertTrue(unique.all { it.target in 3..5 && !it.trace(it.board).solved })
    }

    @Test
    fun blitz() {
        val rng = Random(31)
        var run = Blitz()
        repeat(46) {
            val p = generateBlitz(run.difficulty, rng)
            fun distance(s: String, depth: Int): Int {
                if (p.trace(s).solved) return 0
                if (depth == 0) return 100
                return 1 + Move.all(p.size).minOf { distance(it.apply(s, p.size), depth - 1) }
            }
            assertEquals(p.target, distance(p.board, p.target))
            run = run.finish(p.target)
        }
        assertEquals(5, run.combo)
        assertEquals(35, run.seconds)
        assertEquals(15, run.bonus)
        assertEquals(0, run.finish(5).combo)
        assertEquals(15, Blitz().finish(2).finish(2).points)
    }
}
