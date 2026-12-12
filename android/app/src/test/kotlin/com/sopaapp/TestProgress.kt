package com.sopaapp

import java.time.YearMonth
import org.junit.Assert.*
import org.junit.Test

class TestProgress {
    @Test
    fun savesBeforeTheFirstMoveAndAfterUndo() {
        val r = Round(Puzzle.tutorial, Mode.LEVEL, 1)
        val hinted = r.withHint()
        assertEquals(hinted, r.restore(hinted.draft()))
        val moved = hinted.shift(Move(1, 0)).withHint()
        assertEquals(1, moved.limit)
        val restored = r.restore(moved.draft())
        assertEquals(moved.board, restored.board)
        assertEquals(moved.moves, restored.moves)
        assertEquals(1, restored.undo().withHint().limit)
        assertEquals(3, restored.restart().limit)
        assertEquals(r, r.restore("damaged"))
        assertEquals(r, r.restore(r.shift(Move(1, 2)).draft()))
    }

    @Test
    fun mergeKeepsIndependentRecords() {
        val local = Progress(mapOf(1 to Best(2, 1)), mapOf(12 to 3), 120, 5)
        val remote =
            Progress(mapOf(1 to Best(3, 3), 2 to Best(1, 2)), mapOf(12 to 4, 13 to 2), 99, 7)
        val merged = local.merge(remote)
        assertEquals(merged, remote.merge(local))
        assertEquals(merged, merged.merge(remote))
        assertEquals(Best(2, 3), merged.levels[1])
        assertEquals(5, merged.total)
        assertEquals(5, merged.blitzBoards)
        assertEquals(3, merged.daily[12])
        assertEquals(listOf(2), merged.missing)
        assertEquals(3, merged.next)
        assertTrue(merged.unlocked(3))
        assertFalse(merged.unlocked(4))
        assertEquals(merged, Progress.decode(merged.encode()))
        assertTrue(runCatching { Progress.decode("{}") }.isFailure)
    }

    @Test
    fun streaksMedalsAndAchievements() {
        val levels = chapters.first().associateWith { Best(1, 3) }
        val p = Progress(levels, (1..31).associateWith { 3 })
        assertEquals(31 to 31, p.streaks(32))
        assertEquals(0 to 31, p.streaks(33))
        assertTrue(p.medal(YearMonth.of(2026, 1)))
        assertFalse(p.medal(YearMonth.of(2026, 2)))
        assertTrue(p.perfectChapter(0))
        assertEquals(
            listOf(true, true, false, true, false),
            p.milestones(40).map { it.first >= it.second },
        )
        val all = Progress(campaign.associateWith { Best(1, 3) }, p.daily)
        assertEquals(300, all.total)
        assertTrue(all.milestones(40).all { it.first >= it.second })
        assertFalse(all.unlocked(101))
        assertTrue(all.missing.isEmpty())
    }
}
