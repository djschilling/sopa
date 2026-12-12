package com.sopaapp

import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Undo
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.*
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.*
import androidx.compose.ui.text.style.*
import androidx.compose.ui.unit.*

@Composable
fun Game.Play() {
    val r = round
    val level = r.mode == Mode.LEVEL
    val timed = r.mode == Mode.BLITZ
    val help = r.mode == Mode.HELP
    val lesson = isLesson
    val guide =
        when {
            r.solved -> null
            help && r.count == 0 -> Move(1, 2)
            lesson || hintVisible -> catalog.hint(r.id, r.board)
            else -> null
        }
    val message =
        when {
            timed && r.solved -> "+" + blitz.lastPoints + "   ·   +" + blitz.lastBonus + " s"
            r.solved -> t("Verbunden!", "Connected!")
            help && r.count == 0 ->
                t(
                    "Wische die zweite Reihe nach links. Verbinde alle Rohre vom Pfeil bis zum Ziel.",
                    "Slide the second row left. Connect every pipe from the arrow to the target.",
                )
            help ->
                t(
                    "Nutze alle Rohre. Am Rand kommen sie gegenüber wieder ins Spiel.",
                    "Use every pipe. Tiles wrap around to the opposite side.",
                )
            hintVisible && guide == null ->
                t("Umweg! Nimm den letzten Zug zurück.", "Detour! Undo your last move.")
            hintVisible && guide != null -> guide.description()
            lesson ->
                when (r.number) {
                    1 -> t("Wische die Reihe nach links.", "Slide the row left.")
                    2 -> t("Wische die Spalte nach oben.", "Slide the column up.")
                    else ->
                        t(
                            "Wische nach unten. Das Rohr erscheint oben.",
                            "Slide down. The pipe wraps to the top.",
                        )
                }
            r.flow.incomplete -> t("Fast! Verbinde alle Rohre.", "Almost! Use every pipe.")
            level && r.number <= 3 && r.id !in progress.levels ->
                t("Verbinde beide Tore mit allen Rohren.", "Connect both gates using every pipe.")
            timed && r.number == 1 && r.count == 0 ->
                t("Erreiche das Zugziel für die Combo.", "Hit the target to build a combo.")
            level && r.hinted.isNotEmpty() ->
                t("Tipps genutzt", "Hints used") + " · " + r.hinted.size
            else -> ""
        }
    var confirm by remember { mutableStateOf(false) }
    if (confirm) {
        AlertDialog(
            onDismissRequest = { confirm = false },
            containerColor = palette.paper,
            title = { Label(t("Tipp anzeigen?", "Show a hint?"), 22) },
            text = {
                Label(
                    t(
                        "Ein Tipp begrenzt diesen Versuch auf zwei Sterne, der nächste auf einen. Derselbe Tipp ist kostenlos. Ein Neustart setzt das Limit zurück.",
                        "One hint limits this attempt to two stars, the next to one. Repeating a hint is free. Restart to reset the limit.",
                    ),
                    16,
                    lines = 8,
                )
            },
            confirmButton = {
                TextButton({
                    confirm = false
                    hint()
                }) {
                    Label(t("Tipp zeigen", "Show hint"), 16, palette.tint)
                }
            },
            dismissButton = {
                TextButton({ confirm = false }) { Label(t("Abbrechen", "Cancel"), 16) }
            },
        )
    }
    val head: @Composable () -> Unit = {
        Header(
            when (r.mode) {
                Mode.LEVEL -> t("Levelmodus", "Level mode")
                Mode.DAILY -> t("Tagesrätsel", "Daily puzzle")
                Mode.PRACTICE -> t("Üben", "Practice")
                Mode.BLITZ -> "SOPA Blitz"
                Mode.HELP -> t("Anleitung", "How to play")
            }
        )
    }
    val stats: @Composable (Boolean) -> Unit = { small ->
        if (!help) {
            val size = if (small) 24 else 35
            Row(Modifier.fillMaxWidth()) {
                if (timed) Stat(t("Punkte", "Score"), blitz.points, size)
                else Stat(if (level) "Level" else t("Rätsel", "Puzzle"), r.number, size)
                Stat(t("Züge", "Moves"), r.count, size)
                Stat(
                    if (level) t("Für 3 Sterne", "For 3 stars") else t("Ziel", "Goal"),
                    r.puzzle.target,
                    size,
                )
            }
        }
        if (level) Stars(potential, if (small) 19 else 25)
        if (timed)
            Label(
                blitz.seconds.toString() + " s    ·    Combo ×" + maxOf(1, blitz.combo),
                if (small) 20 else 26,
                if (blitz.seconds <= 5) palette.orange else palette.tint,
            )
    }
    val actions: @Composable () -> Unit = {
        if (help) {
            val n = progress.next
            when {
                r.solved ->
                    Key(t("Level $n spielen", "Play level $n"), icons.PlayArrow, palette.orange) {
                        level(n)
                    }
                r.count == 0 ->
                    Key(t("Zug zeigen", "Show move"), icons.PlayArrow, palette.mint) {
                        move(Move(1, 2))
                    }
                else -> Key(t("Erneut versuchen", "Try again"), icons.Refresh) { restart() }
            }
        } else
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(9.dp)) {
                if (!timed)
                    PlayKey(
                        t("Rückgängig", "Undo"),
                        Icons.AutoMirrored.Filled.Undo,
                        r.count > 0 && !r.solved,
                        if (hintVisible && guide == null) palette.purple else palette.paper,
                    ) {
                        undo()
                    }
                if (level)
                    PlayKey(
                        if (hintVisible) t("Ausblenden", "Hide") else t("Tipp", "Hint"),
                        icons.Lightbulb,
                        !r.solved && !lesson,
                        if (hintVisible) palette.purple else palette.paper,
                    ) {
                        if (!hintVisible && r.limit == 3 && r.board !in r.hinted) confirm = true
                        else hint()
                    }
                PlayKey(t("Neustart", "Restart"), icons.Refresh, !r.solved) { restart() }
            }
    }
    BoxWithConstraints(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        val wide = maxWidth > maxHeight * 1.1f
        val compact = maxHeight < 680.dp || maxWidth < 365.dp
        val width = minOf(maxWidth, 570.dp)
        if (wide) {
            val side = minOf(maxHeight, maxWidth * .55f, 600.dp)
            Row(verticalAlignment = Alignment.CenterVertically) {
                Board(Modifier.size(side), guide)
                Column(
                    Modifier.widthIn(max = 425.dp)
                        .fillMaxHeight()
                        .verticalScroll(rememberScrollState())
                        .padding(12.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.SpaceEvenly,
                ) {
                    head()
                    stats(true)
                    Label(message, 15, palette.tint)
                    actions()
                }
            }
        } else
            Column(
                Modifier.width(width).fillMaxHeight().padding(bottom = 12.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                val inset = width * .065f
                Box(Modifier.padding(horizontal = inset)) { head() }
                Spacer(Modifier.weight(.28f))
                Column(
                    Modifier.padding(horizontal = inset),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    stats(compact)
                }
                Box(Modifier.weight(5f).fillMaxWidth(), contentAlignment = Alignment.Center) {
                    Board(Modifier.aspectRatio(1f, matchHeightConstraintsFirst = true), guide)
                }
                Box(
                    Modifier.height(if (help) 82.dp else if (compact) 36.dp else 48.dp)
                        .padding(horizontal = inset),
                    contentAlignment = Alignment.Center,
                ) {
                    Label(message, if (compact) 14 else 17, palette.tint)
                }
                Box(Modifier.padding(horizontal = inset)) { actions() }
                Spacer(Modifier.weight(.17f))
            }
    }
}

@Composable
private fun RowScope.PlayKey(
    title: String,
    icon: ImageVector,
    enabled: Boolean,
    color: Color = palette.paper,
    action: () -> Unit,
) {
    Block(Modifier.weight(1f), color, 18, 5, enabled, action) {
        Column(
            Modifier.fillMaxWidth().padding(vertical = 9.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Symbol(icon, 25)
            Label(title, 14, lines = 1)
        }
    }
}
