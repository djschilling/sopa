package com.sopaapp

import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.HelpOutline
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.*
import androidx.compose.ui.graphics.*
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.*
import androidx.compose.ui.text.style.*
import androidx.compose.ui.unit.*

private fun Progress.chapterScore(i: Int) =
    chapters[i].sumOf { levels[it]?.stars ?: 0 }.toString() + " / " + chapters[i].size * 3 + " ★"

@Composable
fun Game.Levels() {
    val missing = stringResource(R.string.missing_stars)
    val drafts = stringResource(R.string.levels_in_progress)
    key(filter, chapter) {
        Sheet(
            when (filter) {
                Filter.OVERVIEW -> stringResource(R.string.levels)
                Filter.CHAPTER -> stringResource(chapterNames[chapter])
                Filter.MISSING -> missing
                Filter.DRAFTS -> drafts
            }
        ) {
            if (filter == Filter.OVERVIEW) {
                val n = resumeLevel ?: progress.next
                Key(
                    if (resumeLevel == null) stringResource(R.string.play) else stringResource(R.string.resume_game),
                    icons.PlayArrow,
                    palette.orange,
                    stringResource(R.string.level_number, n),
                ) {
                    level(n)
                }
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    listOf(
                            Triple(missing, Filter.MISSING, progress.missing.size),
                            Triple(drafts, Filter.DRAFTS, draftIds.size),
                        )
                        .forEach { (text, type, count) ->
                            Block(
                                Modifier.weight(1f),
                                if (type == Filter.MISSING) palette.purple else palette.mint,
                                enabled = count > 0,
                                click = { filter = type },
                            ) {
                                Column(
                                    Modifier.fillMaxWidth().height(80.dp),
                                    horizontalAlignment = Alignment.CenterHorizontally,
                                    verticalArrangement = Arrangement.Center,
                                ) {
                                    Label(count.toString(), 23)
                                    Label(text, 15, lines = 2)
                                }
                            }
                        }
                }
                chapters.forEachIndexed { index, ids ->
                    val first = campaign.indexOf(ids.first()) + 1
                    val available = progress.unlocked(first)
                    Block(
                        Modifier.fillMaxWidth(),
                        click = {
                            chapter = index
                            filter = Filter.CHAPTER
                        },
                    ) {
                        Row(
                            Modifier.fillMaxWidth().padding(15.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(12.dp),
                        ) {
                            Symbol(
                                when {
                                    progress.perfectChapter(index) -> icons.EmojiEvents
                                    progress.completeChapter(index) -> icons.CheckCircle
                                    available -> icons.PlayCircle
                                    else -> icons.Lock
                                },
                                28,
                                color = if (available) palette.tint else palette.secondary,
                            )
                            Column(Modifier.weight(1f)) {
                                Label(stringResource(chapterNames[index]), 18, align = TextAlign.Start)
                                Label(
                                    stringResource(R.string.level_range, first, first + ids.size - 1),
                                    14,
                                    palette.secondary,
                                )
                            }
                            Label(progress.chapterScore(index), 15)
                        }
                    }
                }
                Key(stringResource(R.string.how_to_play), Icons.AutoMirrored.Filled.HelpOutline) { help() }
            } else {
                val ids =
                    when (filter) {
                        Filter.DRAFTS -> campaign.filter { it in draftIds }
                        Filter.MISSING -> progress.missing
                        else -> chapters[chapter]
                    }
                if (filter == Filter.CHAPTER) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        RoundKey(icons.ChevronLeft, stringResource(R.string.previous)) {
                            chapter = (chapter + 5) % 6
                        }
                        Column(
                            Modifier.weight(1f),
                            horizontalAlignment = Alignment.CenterHorizontally,
                        ) {
                            Label(stringResource(R.string.chapter, chapter + 1), 17)
                            Label(progress.chapterScore(chapter), 21, palette.tint)
                        }
                        RoundKey(icons.ChevronRight, stringResource(R.string.next_chapter)) {
                            chapter = (chapter + 1) % 6
                        }
                    }
                }
                if (ids.isEmpty())
                    Key(stringResource(R.string.chapters), icons.CheckCircle, palette.mint) {
                        back()
                    }
                ids.chunked(4).forEach { row ->
                    Row(horizontalArrangement = Arrangement.spacedBy(9.dp)) {
                        for (id in row) {
                            val n = campaign.indexOf(id) + 1
                            val open = progress.unlocked(n)
                            val color =
                                when {
                                    id in draftIds -> palette.purple
                                    n == progress.next && id !in progress.levels -> palette.orange
                                    else -> palette.paper
                                }
                            Block(Modifier.weight(1f), color, 16, 5, open, { level(n) }) {
                                Column(
                                    Modifier.fillMaxWidth().height(78.dp),
                                    verticalArrangement = Arrangement.Center,
                                    horizontalAlignment = Alignment.CenterHorizontally,
                                ) {
                                    Label(n.toString(), 22)
                                    if (open) Stars(progress.levels[id]?.stars ?: 0, 15)
                                    else Symbol(icons.Lock, 16, stringResource(R.string.locked))
                                }
                            }
                        }
                        repeat(4 - row.size) { Spacer(Modifier.weight(1f)) }
                    }
                }
                if (ids.any { it in draftIds })
                    Label(
                        stringResource(R.string.resume_purple),
                        15,
                        palette.secondary,
                    )
                if (ids.none { progress.unlocked(campaign.indexOf(it) + 1) })
                    Key(
                        stringResource(R.string.continue_game),
                        icons.PlayArrow,
                        palette.orange,
                        stringResource(R.string.level_number, progress.next),
                    ) {
                        level(progress.next)
                    }
            }
        }
    }
}

@Composable
fun Game.Unlocks() {
    if (unlocked.isNotEmpty())
        CardBody {
            Label(stringResource(R.string.unlocked), 17, palette.tint)
            unlocked.forEach { Label(stringResource(it), 19) }
            Key(stringResource(R.string.collection), icons.Palette, palette.purple) { go(Page.COLLECTION) }
        }
}

@Composable
fun Game.Result(screen: Page) {
    val r = round
    val practice = screen == Page.PRACTICED
    val context = LocalContext.current
    val index = completedChapter
    Sheet(if (practice) stringResource(R.string.practice_complete) else stringResource(R.string.level_number, r.number)) {
        if (screen == Page.CHAPTER && index >= 0) {
            Symbol(icons.EmojiEvents, 68, color = palette.gold)
            Label(stringResource(chapterNames[index]), 28)
            Label(
                if (progress.perfectChapter(index)) stringResource(R.string.perfect_chapter)
                else stringResource(R.string.chapter_complete),
                22,
                palette.tint,
            )
            Label(progress.chapterScore(index), 20)
        }
        CardBody {
            Label(if (r.stars == 3) stringResource(R.string.perfect_result) else stringResource(R.string.solved_result), 30)
            Stars(r.stars, 48, true)
            Row {
                Stat(stringResource(R.string.moves), r.count)
                Stat(stringResource(R.string.goal), r.puzzle.target)
                if (!practice) Stat(stringResource(R.string.hints), r.hinted.size)
            }
            if (r.hinted.isNotEmpty())
                Label(
                    stringResource(R.string.hint_limit, r.limit),
                    16,
                    palette.secondary,
                )
            val extra = r.count - r.puzzle.target
            if (extra > 0)
                Label(
                    pluralStringResource(R.plurals.fewer_moves, extra, extra),
                    16,
                    palette.tint,
                )
            if (r.hinted.isNotEmpty())
                Label(stringResource(R.string.try_no_hints), 16)
            if (practice)
                Label(
                    stringResource(R.string.practice_streak),
                    16,
                )
        }
        if (practice) {
            Key(stringResource(R.string.calendar), icons.CalendarMonth, palette.mint) {
                go(Page.CALENDAR)
            }
            Key(stringResource(R.string.practice_again), icons.Refresh) { daily(r.number) }
        } else {
            val next = nextLevel()
            if (next != null)
                Key(stringResource(R.string.next), icons.PlayArrow, palette.orange, stringResource(R.string.level_number, next)) {
                    level(next)
                }
            else
                Key(
                    stringResource(R.string.levels_complete),
                    icons.EmojiEvents,
                    palette.mint,
                ) {
                    go(Page.HOME)
                }
            Unlocks()
            Key(stringResource(R.string.try_again), icons.Refresh) { level(r.number) }
            Key(stringResource(R.string.levels), icons.GridView) { go(Page.LEVELS) }
            if (progress.missing.isNotEmpty())
                Key(stringResource(R.string.missing_stars), icons.Star) {
                    filter = Filter.MISSING
                    go(Page.LEVELS)
                }
            val number = stringResource(R.string.level_number, r.number)
            val moves = pluralStringResource(R.plurals.move_count, r.count, r.count)
            val website = stringResource(R.string.website)
            Key(stringResource(R.string.share_result), icons.Share) {
                context.share("SOPA · $number\n${"⭐".repeat(r.stars)} · $moves\n$website")
            }
        }
    }
}

@Composable
fun Game.BlitzIntro() {
    Sheet(stringResource(R.string.blitz)) {
        Symbol(icons.Bolt, 76, color = palette.gold)
        Label(stringResource(R.string.blitz_ready), 26)
        CardBody {
            Label(
                stringResource(R.string.blitz_rules),
                18,
                lines = 6,
            )
            Label(
                stringResource(R.string.blitz_combo),
                17,
                palette.secondary,
                lines = 7,
            )
        }
        Key(stringResource(R.string.start), icons.PlayArrow, palette.orange) { countdown() }
    }
}

@Composable
fun Game.Countdown() {
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        key(countdown) {
            var show by remember { mutableStateOf(false) }
            LaunchedEffect(Unit) { show = true }
            val scale by
                animateFloatAsState(if (show) 1f else .5f, spring(.48f, 250f), label = "countdown")
            Label(
                if (countdown == 0) stringResource(R.string.go) else countdown.toString(),
                116,
                palette.tint,
                Modifier.scale(scale),
            )
        }
    }
}

@Composable
fun Game.BlitzResult() {
    val context = LocalContext.current
    Sheet(stringResource(R.string.blitz)) {
        Symbol(if (record) icons.EmojiEvents else icons.Bolt, 70, color = palette.gold)
        Label(if (record) stringResource(R.string.new_record) else stringResource(R.string.time_up), 28)
        CardBody {
            Row {
                Stat(stringResource(R.string.score), blitz.points)
                Stat(stringResource(R.string.best), progress.high)
            }
            if (!record) {
                val gap = progress.high - blitz.points + 1
                Label(
                    pluralStringResource(R.plurals.points_to_record, gap, gap),
                    16,
                    palette.tint,
                )
            }
            DataLine(stringResource(R.string.solved), blitz.solved.toString())
            DataLine(stringResource(R.string.perfect), blitz.perfect.toString())
            DataLine(stringResource(R.string.peak_combo), "×" + blitz.peak)
            DataLine(stringResource(R.string.time_bonus), stringResource(R.string.bonus_seconds, blitz.bonus))
        }
        Key(stringResource(R.string.play_again), icons.Refresh, palette.orange) { countdown() }
        val score = pluralStringResource(R.plurals.blitz_share, blitz.solved, blitz.solved, blitz.points)
        val website = stringResource(R.string.website)
        Key(stringResource(R.string.share_result), icons.Share) {
            context.share("$score\n$website")
        }
        Key(stringResource(R.string.rules), icons.Info) { go(Page.INTRO) }
    }
}
