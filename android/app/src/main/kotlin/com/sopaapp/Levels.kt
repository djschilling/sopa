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
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.*
import androidx.compose.ui.text.style.*
import androidx.compose.ui.unit.*

private fun Progress.chapterScore(i: Int) =
    chapters[i].sumOf { levels[it]?.stars ?: 0 }.toString() + " / " + chapters[i].size * 3 + " ★"

@Composable
fun Game.Levels() {
    val missing = t("Fehlende Sterne", "Missing stars")
    val drafts = t("Angefangen", "In progress")
    key(filter, chapter) {
        Sheet(
            when (filter) {
                Filter.OVERVIEW -> "Levels"
                Filter.CHAPTER -> chapterName(chapter)
                Filter.MISSING -> missing
                Filter.DRAFTS -> drafts
            }
        ) {
            if (filter == Filter.OVERVIEW) {
                val n = resumeLevel ?: progress.next
                Key(
                    if (resumeLevel == null) t("Spielen", "Play") else t("Fortsetzen", "Resume"),
                    icons.PlayArrow,
                    palette.orange,
                    "Level $n",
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
                                Label(chapterName(index), 18, align = TextAlign.Start)
                                Label(
                                    "Level $first–" + (first + ids.size - 1),
                                    14,
                                    palette.secondary,
                                )
                            }
                            Label(progress.chapterScore(index), 15)
                        }
                    }
                }
                Key(t("Anleitung", "How to play"), Icons.AutoMirrored.Filled.HelpOutline) { help() }
            } else {
                val ids =
                    when (filter) {
                        Filter.DRAFTS -> campaign.filter { it in draftIds }
                        Filter.MISSING -> progress.missing
                        else -> chapters[chapter]
                    }
                if (filter == Filter.CHAPTER) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        RoundKey(icons.ChevronLeft, t("Zurückblättern", "Previous")) {
                            chapter = (chapter + 5) % 6
                        }
                        Column(
                            Modifier.weight(1f),
                            horizontalAlignment = Alignment.CenterHorizontally,
                        ) {
                            Label(t("Kapitel ", "Chapter ") + (chapter + 1), 17)
                            Label(progress.chapterScore(chapter), 21, palette.tint)
                        }
                        RoundKey(icons.ChevronRight, t("Weiterblättern", "Next")) {
                            chapter = (chapter + 1) % 6
                        }
                    }
                }
                if (ids.isEmpty())
                    Key(t("Zur Übersicht", "All chapters"), icons.CheckCircle, palette.mint) {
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
                                    else Symbol(icons.Lock, 16, t("Gesperrt", "Locked"))
                                }
                            }
                        }
                        repeat(4 - row.size) { Spacer(Modifier.weight(1f)) }
                    }
                }
                if (ids.any { it in draftIds })
                    Label(
                        t(
                            "Lila markierte Level kannst du fortsetzen.",
                            "Resume the levels marked in purple.",
                        ),
                        15,
                        palette.secondary,
                    )
                if (ids.none { progress.unlocked(campaign.indexOf(it) + 1) })
                    Key(
                        t("Weiterspielen", "Continue"),
                        icons.PlayArrow,
                        palette.orange,
                        "Level " + progress.next,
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
            Label(t("Freigeschaltet", "Unlocked"), 17, palette.tint)
            unlocked.forEach { Label(it, 19) }
            Key(t("Sammlung", "Collection"), icons.Palette, palette.purple) { go(Page.COLLECTION) }
        }
}

@Composable
fun Game.Result(screen: Page) {
    val r = round
    val practice = screen == Page.PRACTICED
    val context = LocalContext.current
    val index = completedChapter
    Sheet(if (practice) t("Übung beendet", "Practice complete") else "Level " + r.number) {
        if (screen == Page.CHAPTER && index >= 0) {
            Symbol(icons.EmojiEvents, 68, color = palette.gold)
            Label(chapterName(index), 28)
            Label(
                if (progress.perfectChapter(index)) t("Perfektes Kapitel!", "Perfect chapter!")
                else t("Kapitel geschafft!", "Chapter complete!"),
                22,
                palette.tint,
            )
            Label(progress.chapterScore(index), 20)
        }
        CardBody {
            Label(if (r.stars == 3) t("Perfekt!", "Perfect!") else t("Geschafft!", "Solved!"), 30)
            Stars(r.stars, 48, true)
            Row {
                Stat(t("Züge", "Moves"), r.count)
                Stat(t("Ziel", "Goal"), r.puzzle.target)
                if (!practice) Stat(t("Tipps", "Hints"), r.hinted.size)
            }
            if (r.hinted.isNotEmpty())
                Label(
                    t("Mit Tipps waren höchstens ", "Hints capped this run at ") + r.limit + " ★",
                    16,
                    palette.secondary,
                )
            val extra = r.count - r.puzzle.target
            if (extra > 0)
                Label(
                    if (extra == 1) t("Ein Zug weniger für 3 Sterne", "One fewer move for 3 stars")
                    else t("$extra Züge weniger für 3 Sterne", "$extra fewer moves for 3 stars"),
                    16,
                    palette.tint,
                )
            if (r.hinted.isNotEmpty())
                Label(t("Versuche es noch einmal ohne Tipps.", "Try again without hints."), 16)
            if (practice)
                Label(
                    t("Üben ändert deine Serie nicht.", "Practice does not change your streak."),
                    16,
                )
        }
        if (practice) {
            Key(t("Zum Kalender", "Calendar"), icons.CalendarMonth, palette.mint) {
                go(Page.CALENDAR)
            }
            Key(t("Erneut üben", "Practice again"), icons.Refresh) { daily(r.number) }
        } else {
            val next = nextLevel()
            if (next != null)
                Key(t("Weiter", "Next"), icons.PlayArrow, palette.orange, "Level $next") {
                    level(next)
                }
            else
                Key(
                    t("Alle Level geschafft!", "All levels complete!"),
                    icons.EmojiEvents,
                    palette.mint,
                ) {
                    go(Page.HOME)
                }
            Unlocks()
            Key(t("Erneut spielen", "Try again"), icons.Refresh) { level(r.number) }
            Key("Levels", icons.GridView) { go(Page.LEVELS) }
            if (progress.missing.isNotEmpty())
                Key(t("Fehlende Sterne", "Missing stars"), icons.Star) {
                    filter = Filter.MISSING
                    go(Page.LEVELS)
                }
            Key(t("Ergebnis teilen", "Share result"), icons.Share) {
                context.share(
                    "SOPA · Level " +
                        r.number +
                        "\n" +
                        "⭐".repeat(r.stars) +
                        " · " +
                        r.count +
                        t(" Züge", " moves") +
                        "\nhttps://sopaapp.com/"
                )
            }
        }
    }
}

@Composable
fun Game.BlitzIntro() {
    Sheet("SOPA Blitz") {
        Symbol(icons.Bolt, 76, color = palette.gold)
        Label(t("20 Sekunden. Los geht’s!", "Ready for 20 seconds?"), 26)
        CardBody {
            Label(
                t(
                    "Verbinde alle Rohre. Jedes gelöste Rätsel schenkt dir Zeit, bis zu 35 Sekunden auf der Uhr.",
                    "Connect all pipes. Each solved board adds time, up to 35 seconds on the clock.",
                ),
                18,
                lines = 6,
            )
            Label(
                t(
                    "Erreichst du das Zugziel, wächst deine Combo bis ×5. Zusätzliche Züge oder ein Neustart unterbrechen die Serie.",
                    "Hit the move target to build a combo up to ×5. Extra moves or a restart break the streak.",
                ),
                17,
                palette.secondary,
                lines = 7,
            )
        }
        Key(t("Starten", "Start"), icons.PlayArrow, palette.orange) { countdown() }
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
                if (countdown == 0) t("Los!", "Go!") else countdown.toString(),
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
    Sheet("SOPA Blitz") {
        Symbol(if (record) icons.EmojiEvents else icons.Bolt, 70, color = palette.gold)
        Label(if (record) t("Neuer Rekord!", "New record!") else t("Zeit um!", "Time’s up!"), 28)
        CardBody {
            Row {
                Stat(t("Punkte", "Score"), blitz.points)
                Stat(t("Rekord", "Best"), progress.high)
            }
            if (!record) {
                val gap = progress.high - blitz.points + 1
                Label(
                    if (gap == 1) t("Noch 1 Punkt zum Rekord", "1 point to a new record")
                    else t("Noch $gap Punkte zum Rekord", "$gap points to a new record"),
                    16,
                    palette.tint,
                )
            }
            DataLine(t("Gelöst", "Solved"), blitz.solved.toString())
            DataLine(t("Perfekt", "Perfect"), blitz.perfect.toString())
            DataLine(t("Beste Combo", "Peak combo"), "×" + blitz.peak)
            DataLine(t("Zeitbonus", "Time bonus"), "+" + blitz.bonus + " s")
        }
        Key(t("Noch einmal", "Play again"), icons.Refresh, palette.orange) { countdown() }
        Key(t("Ergebnis teilen", "Share result"), icons.Share) {
            context.share(
                "SOPA Blitz · " +
                    blitz.solved +
                    t(" Rätsel · ", " puzzles · ") +
                    blitz.points +
                    t(" Punkte", " points") +
                    "\nhttps://sopaapp.com/"
            )
        }
        Key(t("Spielregeln", "Rules"), icons.Info) { go(Page.INTRO) }
    }
}
