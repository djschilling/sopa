package com.sopaapp

import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.*
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.*
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.*
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.*
import androidx.compose.ui.text.style.*
import androidx.compose.ui.unit.*
import kotlinx.coroutines.delay

val LocalStyle = staticCompositionLocalOf { styles.first() }
val palette: Style
    @Composable get() = LocalStyle.current
val rounded =
    FontFamily(
        Font(R.font.nunito_700, FontWeight.Bold),
        Font(R.font.nunito_900, FontWeight.ExtraBold),
        Font(R.font.nunito_1000, FontWeight.Black),
    )
val icons
    get() = Icons.Filled

fun Color.shaded(amount: Float = .2f) = lerp(this, Color.Black, amount)

@Composable
fun Label(
    text: String,
    size: Int = 18,
    color: Color = palette.ink,
    modifier: Modifier = Modifier,
    weight: FontWeight = FontWeight.ExtraBold,
    lines: Int = 4,
    align: TextAlign = TextAlign.Center,
) {
    Text(
        text,
        modifier,
        fontFamily = rounded,
        fontWeight = weight,
        color = color,
        fontSize = size.sp,
        lineHeight = (size * 1.17).sp,
        textAlign = align,
        maxLines = lines,
        overflow = TextOverflow.Ellipsis,
    )
}

@Composable
fun Block(
    modifier: Modifier = Modifier,
    color: Color = palette.paper,
    radius: Int = 20,
    depth: Int = 5,
    enabled: Boolean = true,
    click: (() -> Unit)? = null,
    content: @Composable BoxScope.() -> Unit,
) {
    val press = remember { MutableInteractionSource() }
    val held by press.collectIsPressedAsState()
    val shift by
        animateDpAsState(
            if (held) (depth - 1).coerceAtLeast(0).dp else 0.dp,
            tween(75),
            label = "key",
        )
    val shade = if (color == palette.paper) palette.sand else color.shaded(.23f)
    val shape = RoundedCornerShape(radius.dp)
    val touch =
        if (click == null) Modifier
        else Modifier.clickable(press, null, enabled, role = Role.Button, onClick = click)
    Box(modifier.alpha(if (enabled) 1f else .52f).then(touch)) {
        Box(Modifier.matchParentSize().padding(top = depth.dp).background(shade, shape))
        Box(
            Modifier.padding(bottom = depth.dp)
                .offset { IntOffset(0, shift.roundToPx()) }
                .clip(shape)
                .background(color),
            contentAlignment = Alignment.Center,
            content = content,
        )
    }
}

@Composable
fun Symbol(icon: ImageVector, size: Int = 24, label: String? = null, color: Color = palette.ink) =
    Icon(icon, label, Modifier.size(size.dp), tint = color)

@Composable
fun RoundKey(icon: ImageVector, desc: String, color: Color = palette.paper, click: () -> Unit) {
    Block(Modifier.size(50.dp, 54.dp), color, 30, 4, click = click) {
        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { Symbol(icon, 24, desc) }
    }
}

@Composable
fun Game.Sound() =
    RoundKey(
        if (sound) Icons.AutoMirrored.Filled.VolumeUp else Icons.AutoMirrored.Filled.VolumeOff,
        if (sound) stringResource(R.string.mute) else stringResource(R.string.unmute),
    ) {
        toggleSound()
    }

@Composable
fun Key(
    title: String,
    icon: ImageVector,
    color: Color = palette.paper,
    detail: String? = null,
    enabled: Boolean = true,
    onClick: () -> Unit,
) {
    Block(Modifier.fillMaxWidth(), color, 22, 6, enabled, onClick) {
        Row(
            Modifier.fillMaxWidth()
                .heightIn(min = 64.dp)
                .padding(horizontal = 19.dp, vertical = 9.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Symbol(icon, 25)
            Label(
                title,
                19,
                modifier = Modifier.weight(1f),
                weight = FontWeight.Black,
                align = TextAlign.Start,
                lines = 2,
            )
            if (detail != null) Label(detail, 15, lines = 1)
        }
    }
}

@Composable
fun Game.Header(
    title: String,
    onBack: () -> Unit = { back() },
    end: @Composable () -> Unit = { Sound() },
) {
    Row(
        Modifier.fillMaxWidth().padding(top = 8.dp, bottom = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        RoundKey(Icons.AutoMirrored.Filled.ArrowBack, stringResource(R.string.back), click = onBack)
        Label(
            title,
            20,
            modifier = Modifier.weight(1f).padding(horizontal = 5.dp),
            weight = FontWeight.Black,
            lines = 2,
        )
        Box(Modifier.widthIn(min = 50.dp)) { end() }
    }
}

@Composable
fun Game.Sheet(
    title: String,
    onBack: () -> Unit = { back() },
    end: @Composable () -> Unit = {
        RoundKey(icons.Home, stringResource(R.string.home)) { go(Page.HOME) }
    },
    body: @Composable ColumnScope.() -> Unit,
) {
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
        Column(
            Modifier.widthIn(max = 530.dp).fillMaxSize().padding(horizontal = 22.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Header(title, onBack, end)
            Column(
                Modifier.fillMaxWidth()
                    .weight(1f)
                    .verticalScroll(rememberScrollState())
                    .padding(vertical = 16.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(16.dp),
                content = body,
            )
        }
    }
}

@Composable
fun CardBody(content: @Composable ColumnScope.() -> Unit) {
    Block(Modifier.fillMaxWidth()) {
        Column(
            Modifier.fillMaxWidth().padding(18.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            content = content,
        )
    }
}

@Composable
fun DataLine(title: String, detail: String) {
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Label(title, 16, palette.secondary, Modifier.weight(1f), align = TextAlign.Start)
        Label(detail, 17)
    }
}

@Composable
fun RowScope.Stat(title: String, amount: Any, size: Int = 32) {
    Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
        Label(title, if (size < 30) 13 else 16, palette.secondary, lines = 2)
        Label(amount.toString(), size, weight = FontWeight.Black, lines = 1)
    }
}

@Composable
fun Stars(count: Int, size: Int = 29, celebrate: Boolean = false) {
    val desc = stringResource(R.string.star_count, count)
    Row(
        Modifier.semantics { contentDescription = desc },
        horizontalArrangement = Arrangement.spacedBy(3.dp),
    ) {
        repeat(3) { i ->
            var ready by remember { mutableStateOf(!celebrate) }
            LaunchedEffect(Unit) {
                if (celebrate) {
                    delay(100 + i * 135L)
                    ready = true
                }
            }
            val scale by
                animateFloatAsState(if (ready) 1f else .2f, spring(.42f, 360f), label = "star")
            Box(Modifier.scale(scale)) {
                Symbol(
                    icons.Star,
                    size,
                    color = if (i < count) palette.gold else palette.secondary.copy(alpha = .24f),
                )
            }
        }
    }
}

@Composable
fun Logo(modifier: Modifier = Modifier) {
    val c = palette
    val paints =
        when (c.threshold) {
            75 -> listOf(c.pipe, c.gold, c.water, c.violet)
            300 -> listOf(c.gold, Color(0xffe9a543), Color(0xffffe6a3), c.gold)
            150 -> listOf(c.tile, c.orange, c.mint, c.purple)
            else -> listOf(c.orange, Color(0xffffce4d), c.mint, c.purple)
        }
    val wave = rememberInfiniteTransition(label = "logo")
    val float by
        wave.animateFloat(
            -1f,
            1f,
            infiniteRepeatable(tween(1900), RepeatMode.Reverse),
            label = "float",
        )
    BoxWithConstraints(
        modifier.aspectRatio(500f / 372).clipToBounds().clearAndSetSemantics {
            contentDescription = "SOPA"
        }
    ) {
        val u = maxWidth / 500
        Canvas(Modifier.fillMaxSize()) {
            scale(size.width / 500f, pivot = Offset.Zero) {
                val dots =
                    listOf(
                        Offset(126f, 54f),
                        Offset(356f, 23f),
                        Offset(30f, 259f),
                        Offset(265f, 290f),
                    )
                dots.forEachIndexed { i, o ->
                    drawCircle(paints[listOf(2, 0, 3, 1)[i]], listOf(14f, 10f, 8f, 13f)[i], o)
                }
                val pieces =
                    listOf(
                        Offset(-12f, 86f),
                        Offset(502f, 69f),
                        Offset(113f, 303f),
                        Offset(390f, 293f),
                    )
                pieces.forEachIndexed { i, o ->
                    translate(o.x, o.y) {
                        rotate(listOf(11f, -77f, -115f, 120f)[i], Offset.Zero) {
                            drawRoundRect(
                                c.rim,
                                Offset(-42f, -35f),
                                Size(84f, 84f),
                                CornerRadius(18f),
                            )
                            drawRoundRect(
                                c.tile,
                                Offset(-42f, -42f),
                                Size(84f, 84f),
                                CornerRadius(18f),
                            )
                            val path =
                                Path().apply {
                                    moveTo(0f, -42f)
                                    quadraticTo(0f, 0f, 42f, 0f)
                                }
                            drawPath(path, c.rim, style = Stroke(27f))
                            drawPath(
                                path,
                                if (i == 2) c.water else paints[listOf(0, 3, 2, 0)[i]],
                                style = Stroke(21f),
                            )
                        }
                    }
                }
            }
        }
        repeat(4) { i ->
            val dir = if (i % 2 == 0) 1 else -1
            Box(
                Modifier.offset(
                        u * (listOf(85, 195, 307, 415)[i] - 53),
                        u * (listOf(157, 140, 162, 146)[i] - 53),
                    )
                    .graphicsLayer {
                        rotationZ = listOf(-8f, 3.2f, -3.2f, 6.3f)[i] + float * dir * 2.4f
                        translationY = u.toPx() * 4 * float * dir
                    }
            ) {
                val shape = RoundedCornerShape(u * 23)
                Box(Modifier.offset(y = u * 9).size(u * 106).background(paints[i].shaded(), shape))
                Box(
                    Modifier.size(u * 106).background(paints[i], shape),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        "SOPA"[i].toString(),
                        fontFamily = rounded,
                        fontWeight = FontWeight.Black,
                        fontSize =
                            with(androidx.compose.ui.platform.LocalDensity.current) {
                                (u * 82).toSp()
                            },
                        color = if (c.dark) c.cream else c.ink,
                    )
                }
            }
        }
    }
}

@Composable
fun Game.Home() {
    val c = palette
    BoxWithConstraints(Modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
        val availableHeight = maxHeight
        val wide = maxWidth > maxHeight * 1.15f
        val w = minOf(if (wide) maxWidth / 2 else maxWidth, 460.dp)
        Column(
            Modifier.width(if (wide) w * 2 else w)
                .fillMaxHeight()
                .verticalScroll(rememberScrollState()),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Row(
                Modifier.fillMaxWidth(.87f).padding(top = 10.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Sound()
                Block(radius = 30, depth = 4, click = { go(Page.COLLECTION) }) {
                    Row(
                        Modifier.height(48.dp).padding(horizontal = 16.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        Symbol(icons.Star, 23, stringResource(R.string.collection), c.gold)
                        Label(progress.total.toString() + " / 300", 17)
                    }
                }
                RoundKey(icons.Settings, stringResource(R.string.settings)) { go(Page.SETTINGS) }
            }
            if (wide)
                Row(
                    Modifier.fillMaxWidth().heightIn(min = availableHeight - 70.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Logo(Modifier.width(w))
                    HomeKeys(w)
                }
            else {
                val spare = (availableHeight - 68.dp - 335.dp - w * .744f).coerceAtLeast(0.dp)
                Spacer(Modifier.height(spare * .44f))
                Logo(Modifier.width(w))
                Spacer(Modifier.height(spare * .42f))
                HomeKeys(w)
            }
        }
    }
}

@Composable
private fun Game.HomeKeys(w: Dp) {
    val c = palette
    val n = resumeLevel ?: progress.next
    val streak = progress.streaks(today).first
    Column(
        Modifier.width(w).padding(horizontal = w * .067f).padding(bottom = 12.dp),
        verticalArrangement = Arrangement.spacedBy(13.dp),
    ) {
        Block(Modifier.fillMaxWidth(), c.orange, 24, 6, click = { level(n) }) {
            Row(
                Modifier.fillMaxWidth().height(83.dp).padding(horizontal = 23.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column(Modifier.weight(1f)) {
                    Label(
                        when {
                            resumeLevel != null -> stringResource(R.string.resume_game)
                            progress.levels.isEmpty() -> stringResource(R.string.start)
                            progress.levels.size == 100 -> stringResource(R.string.replay)
                            else -> stringResource(R.string.continue_game)
                        },
                        17,
                    )
                    Label(stringResource(R.string.level_number, n), 28, weight = FontWeight.Black)
                }
                Symbol(icons.PlayArrow, 35)
            }
        }
        Key(
            stringResource(R.string.daily_puzzle),
            if (today in progress.daily) icons.CheckCircle else icons.CalendarToday,
            c.mint,
            if (streak > 0) "🔥 $streak" else "#$today",
        ) {
            go(Page.DAILY)
        }
        Key(stringResource(R.string.blitz), icons.Bolt, c.purple, stringResource(R.string.best_score_value, progress.high)) {
            prepareBlitz()
        }
        Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
            Box(Modifier.weight(1f)) { Key(stringResource(R.string.levels), icons.GridView) { go(Page.LEVELS) } }
            Block(Modifier.size(66.dp, 70.dp), radius = 22, click = { help() }) {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Symbol(Icons.AutoMirrored.Filled.HelpOutline, 28, stringResource(R.string.help))
                }
            }
        }
    }
}
