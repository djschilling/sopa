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
import androidx.compose.ui.res.stringResource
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
            timed && r.solved -> "+" + blitz.lastPoints + "   ·   " + stringResource(R.string.bonus_seconds, blitz.lastBonus)
            r.solved -> stringResource(R.string.connected)
            help && r.count == 0 ->
                stringResource(R.string.tutorial_start)
            help ->
                stringResource(R.string.tutorial_wrap)
            hintVisible && guide == null ->
                stringResource(R.string.detour)
            hintVisible && guide != null -> guide.description(app)
            lesson ->
                when (r.number) {
                    1 -> stringResource(R.string.slide_left)
                    2 -> stringResource(R.string.slide_up)
                    else ->
                        stringResource(R.string.slide_down)
                }
            r.flow.incomplete -> stringResource(R.string.almost)
            level && r.number <= 3 && r.id !in progress.levels ->
                stringResource(R.string.connect_gates)
            timed && r.number == 1 && r.count == 0 ->
                stringResource(R.string.combo_tip)
            level && r.hinted.isNotEmpty() ->
                stringResource(R.string.hints_used) + " · " + r.hinted.size
            else -> ""
        }
    var confirm by remember { mutableStateOf(false) }
    if (confirm) {
        AlertDialog(
            onDismissRequest = { confirm = false },
            containerColor = palette.paper,
            title = { Label(stringResource(R.string.show_hint_question), 22) },
            text = {
                Label(
                    stringResource(R.string.hint_cost),
                    16,
                    lines = 8,
                )
            },
            confirmButton = {
                TextButton({
                    confirm = false
                    hint()
                }) {
                    Label(stringResource(R.string.show_hint), 16, palette.tint)
                }
            },
            dismissButton = {
                TextButton({ confirm = false }) { Label(stringResource(R.string.cancel), 16) }
            },
        )
    }
    val head: @Composable () -> Unit = {
        Header(
            when (r.mode) {
                Mode.LEVEL -> stringResource(R.string.level_mode)
                Mode.DAILY -> stringResource(R.string.daily_puzzle)
                Mode.PRACTICE -> stringResource(R.string.practice)
                Mode.BLITZ -> stringResource(R.string.blitz)
                Mode.HELP -> stringResource(R.string.how_to_play)
            }
        )
    }
    val stats: @Composable (Boolean) -> Unit = { small ->
        if (!help) {
            val size = if (small) 24 else 35
            Row(Modifier.fillMaxWidth()) {
                if (timed) Stat(stringResource(R.string.score), blitz.points, size)
                else Stat(if (level) stringResource(R.string.level) else stringResource(R.string.puzzle), r.number, size)
                Stat(stringResource(R.string.moves), r.count, size)
                Stat(
                    if (level) stringResource(R.string.three_stars) else stringResource(R.string.goal),
                    r.puzzle.target,
                    size,
                )
            }
        }
        if (level) Stars(potential, if (small) 19 else 25)
        if (timed)
            Label(
                stringResource(R.string.blitz_clock, blitz.seconds, maxOf(1, blitz.combo)),
                if (small) 20 else 26,
                if (blitz.seconds <= 5) palette.orange else palette.tint,
            )
    }
    val actions: @Composable () -> Unit = {
        if (help) {
            val n = progress.next
            when {
                r.solved ->
                    Key(stringResource(R.string.play_level, n), icons.PlayArrow, palette.orange) {
                        level(n)
                    }
                r.count == 0 ->
                    Key(stringResource(R.string.show_move), icons.PlayArrow, palette.mint) {
                        move(Move(1, 2))
                    }
                else -> Key(stringResource(R.string.try_again), icons.Refresh) { restart() }
            }
        } else
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(9.dp)) {
                if (!timed)
                    PlayKey(
                        stringResource(R.string.undo),
                        Icons.AutoMirrored.Filled.Undo,
                        r.count > 0 && !r.solved,
                        if (hintVisible && guide == null) palette.purple else palette.paper,
                    ) {
                        undo()
                    }
                if (level)
                    PlayKey(
                        if (hintVisible) stringResource(R.string.hide) else stringResource(R.string.hint),
                        icons.Lightbulb,
                        !r.solved && !lesson,
                        if (hintVisible) palette.purple else palette.paper,
                    ) {
                        if (!hintVisible && r.limit == 3 && r.board !in r.hinted) confirm = true
                        else hint()
                    }
                PlayKey(stringResource(R.string.restart), icons.Refresh, !r.solved) { restart() }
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
