package com.sopaapp

import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.*
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.*
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.*
import androidx.compose.ui.text.style.*
import androidx.compose.ui.unit.*
import kotlin.math.abs

fun Move.description(): String {
    val n = line + 1
    return when (dir) {
        0 -> t("Reihe $n nach rechts", "Row $n right")
        1 -> t("Spalte $n nach unten", "Column $n down")
        2 -> t("Reihe $n nach links", "Row $n left")
        else -> t("Spalte $n nach oben", "Column $n up")
    }
}

private data class Slide(val move: Move, val amount: Float)

@Composable
fun Game.Board(modifier: Modifier, guide: Move?) {
    val r = round
    val puzzle = r.puzzle
    val n = puzzle.size
    val colors = palette
    var drag by remember(puzzle) { mutableStateOf<Slide?>(null) }
    var release by remember(puzzle) { mutableStateOf<Slide?>(null) }
    val progress = remember { Animatable(0f) }
    val water = remember { Animatable(1f) }
    LaunchedEffect(release) {
        if (release != null) {
            progress.snapTo(1f)
            progress.animateTo(0f, tween(140))
            release = null
        }
    }
    LaunchedEffect(r.board) {
        water.snapTo(0f)
        water.animateTo(1f, tween(if (r.solved) 580 else 310))
    }
    val desc =
        t(
            "Spielfeld. Verbinde alle Rohre vom Pfeil zum Ziel.",
            "Board. Connect all pipes from the arrow to the target.",
        ) + (guide?.let { " " + it.description() } ?: "")
    Canvas(
        modifier
            .semantics {
                contentDescription = desc
                customActions =
                    if (r.solved) emptyList()
                    else
                        Move.all(n).map { m ->
                            CustomAccessibilityAction(m.description()) {
                                move(m)
                                true
                            }
                        }
            }
            .pointerInput(puzzle, r.solved) {
                if (r.solved) return@pointerInput
                val tile = size.width * .84f / n
                val inset = size.width * .08f
                var origin = Offset.Zero
                var delta = Offset.Zero
                fun line(v: Float) = ((v - inset) / tile).toInt().coerceIn(0, n - 1)
                detectDragGestures(
                    onDragStart = {
                        origin = it
                        delta = Offset.Zero
                        release = null
                    },
                    onDragCancel = {
                        release = drag
                        drag = null
                    },
                    onDragEnd = {
                        drag?.let { s ->
                            val before = round
                            if (abs(s.amount) >= .21f)
                                move(if (s.amount > 0) s.move else s.move.inverse)
                            release =
                                if (before.board == round.board) s
                                else s.copy(amount = s.amount - if (s.amount > 0) 1f else -1f)
                        }
                        drag = null
                    },
                ) { change, amount ->
                    change.consume()
                    delta += amount
                    val axis =
                        drag?.move
                            ?: if (abs(delta.x) > abs(delta.y)) Move(line(origin.y), 0)
                            else Move(line(origin.x), 1)
                    drag =
                        Slide(
                            axis,
                            ((if (axis.horizontal) delta.x else delta.y) / tile).coerceIn(-1f, 1f),
                        )
                }
            }
    ) {
        val w = size.minDimension
        val unit = w * .84f / n
        val start = w * .08f
        val end = w - start
        val slide = drag ?: release?.let { it.copy(amount = it.amount * progress.value) }
        val c = colors
        fun frame(color: Color, pad: Float, y: Float, radius: Float) {
            drawRoundRect(
                color,
                Offset(pad * w, (pad + y) * w),
                Size(w * (1 - 2 * pad), w * (1 - 2 * pad)),
                CornerRadius(radius * w),
            )
        }
        frame(c.tray, .048f, .017f, .074f)
        frame(c.rim, .048f, 0f, .074f)
        frame(c.tray, .066f, 0f, .045f)
        val flow = r.flow.segments
        val step = water.value * flow.size
        fun centerOf(k: Int) = Offset(start + (k % n + .5f) * unit, start + (k / n + .5f) * unit)
        clipRect(start, start, end, end) {
            for ((k, code) in r.board.withIndex()) {
                val shifted = slide != null && slide.move.includes(k, n)
                val entry = flow[k]
                val fill =
                    if (entry == null || drag != null) 0f
                    else (step - flow.keys.indexOf(k)).coerceIn(0f, 1f)
                fun tileAt(center: Offset) {
                    translate(center.x, center.y) {
                        scale(unit, unit, Offset.Zero) { drawTile(c, code, entry, fill) }
                    }
                }
                val pos = centerOf(k)
                if (shifted) {
                    val axis = if (slide.move.horizontal) Offset(unit, 0f) else Offset(0f, unit)
                    tileAt(pos + axis * slide.amount)
                    tileAt(
                        pos +
                            axis *
                                (slide.amount + if (slide.amount > 0) -n.toFloat() else n.toFloat())
                    )
                } else tileAt(pos)
            }
        }
        // The small droplet indicates exactly where the connected path stops.
        if (!r.flow.reachedGate && flow.isNotEmpty() && slide == null && water.value == 1f) {
            val (last, entry) = flow.entries.last()
            val (a, b) = pipes.getValue(r.board[last])
            val direction = a + b - entry
            val point =
                centerOf(last) +
                    Offset(dx[direction].toFloat(), dy[direction].toFloat()) * (unit / 2)
            drawCircle(c.water, unit * .10f, point)
            drawCircle(lerp(c.water, Color.White, .42f), unit * .077f, point)
        }
        fun gate(g: Gate, inlet: Boolean) {
            val p =
                centerOf(g.cell) + Offset(dx[g.side].toFloat(), dy[g.side].toFloat()) * (unit / 2)
            val color = if (inlet) c.green else c.violet
            drawCircle(Color.White, unit * .254f, p)
            drawCircle(color, unit * .218f, p)
            if (inlet) {
                rotate(180f + 90f * g.side, p) {
                    for (sign in listOf(-1, 1)) drawLine(
                        Color.White,
                        p + Offset(-.055f, .1f * sign) * unit,
                        p + Offset(.06f, 0f) * unit,
                        unit * .058f,
                        StrokeCap.Round,
                    )
                }
            } else drawCircle(Color.White, unit * .098f, p, style = Stroke(unit * .055f))
        }
        gate(puzzle.start, true)
        gate(puzzle.end, false)
        if (guide != null && slide == null && !r.solved) {
            val m = guide
            val line = start + (m.line + .5f) * unit
            val p = if (m.horizontal) Offset(w / 2, line) else Offset(line, w / 2)
            rotate(m.dir * 90f, p) {
                val top = p - Offset(unit * n * .46f, unit * .44f)
                val area = Size(unit * n * .92f, unit * .88f)
                drawRoundRect(c.violet.copy(alpha = .20f), top, area, CornerRadius(.15f * unit))
                drawRoundRect(
                    c.violet,
                    top,
                    area,
                    CornerRadius(.15f * unit),
                    style = Stroke(unit * .045f),
                )
                drawCircle(c.violet, unit * .34f, p)
                drawLine(
                    Color.White,
                    p - Offset(.18f * unit, 0f),
                    p + Offset(.18f * unit, 0f),
                    .062f * unit,
                    StrokeCap.Round,
                )
                for (s in listOf(-1, 1)) drawLine(
                    Color.White,
                    p + Offset(.18f * unit, 0f),
                    p + Offset(.025f, .15f * s) * unit,
                    .062f * unit,
                    StrokeCap.Round,
                )
            }
        }
    }
}

internal fun DrawScope.drawTile(c: Style, code: Char, entry: Int?, fraction: Float) {
    val ports = pipes[code]
    val transit = c.threshold == 225
    val corner = CornerRadius(if (transit) .04f else .135f)
    drawRoundRect(c.rim, Offset(-.487f, -.46f), Size(.974f, .947f), corner)
    drawRoundRect(
        if (ports == null) c.empty else c.tile,
        Offset(-.487f, -.49f),
        Size(.974f, .925f),
        corner,
    )
    if (c.threshold == 150)
        for (k in -2..2) {
            drawLine(
                c.tray.copy(alpha = .13f),
                Offset(-.44f, k * .14f),
                Offset(.44f, k * .14f - .042f),
                .014f,
            )
        }
    if (ports == null) {
        drawCircle(c.tray.copy(alpha = .26f), .052f, Offset.Zero)
        return
    }
    fun port(dir: Int) = Offset(dx[dir] * .5f, dy[dir] * .5f)
    val a = entry ?: ports.first
    val b = ports.first + ports.second - a
    val from = port(a)
    val to = port(b)
    val path =
        Path().apply {
            moveTo(from.x, from.y)
            if (a xor b == 2 || transit) lineTo(0f, 0f) else quadraticTo(0f, 0f, to.x, to.y)
            lineTo(to.x, to.y)
        }
    fun pipe(p: Path, color: Color) {
        val width = if (transit) .18f else .31f
        drawPath(p, lerp(color, Color.Black, .36f), style = Stroke(width, join = StrokeJoin.Round))
        drawPath(p, color, style = Stroke(width * .79f, join = StrokeJoin.Round))
        if (!transit) drawPath(p, lerp(color, Color.White, .42f), style = Stroke(width * .27f))
    }
    pipe(path, c.pipe)
    if (fraction > 0) {
        val measure = PathMeasure().apply { setPath(path, false) }
        val filled = Path()
        measure.getSegment(0f, measure.length * fraction, filled, true)
        pipe(filled, c.water)
    }
    if (transit) {
        drawCircle(c.ink, .115f, Offset.Zero)
        drawCircle(c.paper, .075f, Offset.Zero)
    }
}
