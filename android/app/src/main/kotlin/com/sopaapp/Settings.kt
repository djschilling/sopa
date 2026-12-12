package com.sopaapp

import android.content.Intent
import android.widget.Toast
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.*
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalResources
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.*
import androidx.compose.ui.text.style.*
import androidx.compose.ui.unit.*
import androidx.core.net.toUri
import kotlin.math.roundToInt

@Composable
private fun ExternalLink(title: String, address: String) {
    val context = LocalContext.current
    TextButton(
        onClick = {
            try {
                context.startActivity(Intent(Intent.ACTION_VIEW, address.toUri()))
            } catch (_: android.content.ActivityNotFoundException) {
                Toast.makeText(context, address, Toast.LENGTH_LONG).show()
            }
        }
    ) {
        Label(title, 17, palette.tint)
    }
}

@Composable
private fun Toggle(title: String, value: Boolean, change: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().toggleable(value, role = Role.Switch) { change() },
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Label(title, 19, modifier = Modifier.weight(1f), align = TextAlign.Start)
        Switch(
            checked = value,
            onCheckedChange = null,
            colors = SwitchDefaults.colors(checkedTrackColor = palette.green),
        )
    }
}

@Composable
fun Game.Settings() {
    val context = LocalContext.current
    val create =
        rememberLauncherForActivityResult(
            ActivityResultContracts.CreateDocument("application/json")
        ) {
            it?.let { uri -> sync(uri, true) }
        }
    val open =
        rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) {
            it?.let { uri -> sync(uri) }
        }
    Sheet(stringResource(R.string.settings)) {
        CardBody {
            Toggle(stringResource(R.string.sound), sound) { toggleSound() }
            HorizontalDivider(color = palette.sand)
            Toggle(stringResource(R.string.haptics), haptics) { toggleHaptics() }
        }
        Key(stringResource(R.string.designs_achievements), icons.EmojiEvents, palette.mint) {
            go(Page.COLLECTION)
        }
        Key(stringResource(R.string.statistics), icons.BarChart, palette.orange) { go(Page.STATS) }
        CardBody {
            Label(stringResource(R.string.sync_progress), 20)
            Label(
                stringResource(R.string.sync_details),
                15,
                palette.secondary,
                lines = 10,
            )
            syncMessage?.let { Label(stringResource(it), 16, palette.tint) }
            if (syncPath == null) {
                Key(stringResource(R.string.create_file), icons.Add, palette.mint) {
                    create.launch("SOPA.json")
                }
                Key(stringResource(R.string.connect_file), icons.FolderOpen, palette.purple) {
                    open.launch(arrayOf("*/*"))
                }
            } else {
                Key(stringResource(R.string.sync_now), icons.Sync, palette.mint) { sync() }
                TextButton(onClick = { disconnect() }) {
                    Label(stringResource(R.string.disconnect), 16)
                }
            }
        }
        Key(stringResource(R.string.credits), icons.People, palette.purple) { go(Page.CREDITS) }
        Key(stringResource(R.string.share_sopa), icons.Share) {
            context.share(context.getString(R.string.play_sopa) + " " + context.getString(R.string.website))
        }
        ExternalLink(stringResource(R.string.privacy_policy), stringResource(R.string.privacy_url))
        ExternalLink(stringResource(R.string.follow), "https://twitter.com/sopagame")
    }
}

@Composable
fun Game.Credits() {
    val resources = LocalResources.current
    var license by remember { mutableStateOf(false) }
    Sheet(stringResource(R.string.credits)) {
        Logo(Modifier.fillMaxWidth(.88f))
        CardBody {
            Label(stringResource(R.string.development), 17, palette.secondary)
            Label("David Schilling · @schillda710\nRaphael Schilling · @ubuntius", 17)
            Label(stringResource(R.string.design), 17, palette.secondary)
            Label("Raphael Schilling · @ubuntius", 17)
            TextButton(onClick = { license = !license }) {
                Label("Nunito · SIL Open Font License", 15, palette.tint)
            }
            if (license)
                Label(
                    remember {
                        resources.openRawResource(R.raw.nunito_license).bufferedReader().use {
                            it.readText()
                        }
                    },
                    13,
                    lines = Int.MAX_VALUE,
                    align = TextAlign.Start,
                )
        }
        ExternalLink("sopaapp.com", stringResource(R.string.website))
    }
}

@Composable
fun Game.Collection() {
    val count = progress.total
    Sheet(stringResource(R.string.collection)) {
        Label("$count / 300 ★", 30, palette.tint)
        Label(stringResource(R.string.designs), 20)
        styles.forEachIndexed { index, c ->
            val available = count >= c.threshold
            Block(
                Modifier.fillMaxWidth(),
                color = c.paper,
                click = if (available) ({ selectStyle(index) }) else null,
            ) {
                Row(
                    Modifier.fillMaxWidth().heightIn(min = 82.dp).padding(14.dp),
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Box(
                        Modifier.size(54.dp).clip(RoundedCornerShape(14.dp)).background(c.tray),
                        contentAlignment = Alignment.Center,
                    ) {
                        Canvas(Modifier.size(48.dp)) {
                            withTransform({
                                translate(size.width / 2, size.height / 2)
                                scale(size.width, size.height, Offset.Zero)
                            }) {
                                drawTile(c, 'u', 0, .55f)
                            }
                        }
                    }
                    Column(Modifier.weight(1f)) {
                        Label(stringResource(c.nameRes), 18, c.ink, align = TextAlign.Start)
                        Label(
                            if (index == style) stringResource(R.string.style_selected)
                            else if (available) stringResource(R.string.select)
                            else c.threshold.toString() + " ★",
                            15,
                            c.secondary,
                        )
                    }
                    Symbol(
                        if (index == style) icons.CheckCircle
                        else if (available) icons.RadioButtonUnchecked else icons.Lock,
                        25,
                        color = c.ink,
                    )
                }
            }
        }
        Label(stringResource(R.string.achievements), 20)
        progress.milestones(today).forEachIndexed { i, (amount, goal) ->
            CardBody {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Symbol(
                        icons.EmojiEvents,
                        28,
                        color = if (amount >= goal) palette.gold else palette.sand,
                    )
                    Label(
                        stringResource(achievementNames[i]),
                        16,
                        modifier = Modifier.weight(1f).padding(horizontal = 8.dp),
                        align = TextAlign.Start,
                    )
                    Label(minOf(amount, goal).toString() + "/$goal", 14)
                }
                Meter(amount, goal)
            }
        }
    }
}

@Composable
private fun Meter(value: Int, goal: Int) {
    Box(
        Modifier.fillMaxWidth().height(8.dp).clip(RoundedCornerShape(4.dp)).background(palette.sand)
    ) {
        Box(
            Modifier.fillMaxWidth((value.toFloat() / goal).coerceIn(0f, 1f))
                .fillMaxHeight()
                .background(palette.tint)
        )
    }
}

@Composable
fun Game.Statistics() {
    val context = LocalContext.current
    val levels = campaign.map(::metrics)
    val all = levels + (-4..-1).map(::metrics)
    val wins = levels.sumOf { it.wins }
    val seconds = all.sumOf { it.millis } / 1000
    Sheet(stringResource(R.string.statistics)) {
        Row {
            Stat(stringResource(R.string.perfect), progress.levels.count { it.value.stars == 3 }, 25)
            Stat(stringResource(R.string.best_streak), progress.streaks(today).second, 25)
            Stat(stringResource(R.string.best_blitz), progress.high, 25)
        }
        CardBody {
            Label(stringResource(R.string.stars_by_chapter), 20)
            for (i in chapters.indices) {
                val n = chapters[i].sumOf { progress.levels[it]?.stars ?: 0 }
                val max = chapters[i].size * 3
                DataLine(stringResource(chapterNames[i]), "$n / $max")
                Meter(n, max)
            }
        }
        CardBody {
            Label(stringResource(R.string.local_stats), 20)
            DataLine(stringResource(R.string.puzzles_solved), all.sumOf { it.wins }.toString())
            DataLine(stringResource(R.string.moves), all.sumOf { it.moves }.toString())
            DataLine(
                stringResource(R.string.play_time),
                "%d:%02d:%02d".format(seconds / 3600, seconds / 60 % 60, seconds % 60),
            )
            DataLine(stringResource(R.string.hints_used), all.sumOf { it.hints }.toString())
            DataLine(
                stringResource(R.string.unassisted),
                if (wins == 0) "—"
                else (100.0 * levels.sumOf { it.unassisted } / wins).roundToInt().toString() + " %",
            )
        }
        Label(
            stringResource(R.string.report_info),
            15,
            palette.secondary,
        )
        Key(stringResource(R.string.export_csv), icons.Share, palette.mint) {
            context.report(this@Statistics)
        }
    }
}
