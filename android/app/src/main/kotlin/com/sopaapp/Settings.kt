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
    Sheet(t("Einstellungen", "Settings")) {
        CardBody {
            Toggle(t("Ton", "Sound"), sound) { toggleSound() }
            HorizontalDivider(color = palette.sand)
            Toggle(t("Haptik", "Haptics"), haptics) { toggleHaptics() }
        }
        Key(t("Designs & Erfolge", "Designs & achievements"), icons.EmojiEvents, palette.mint) {
            go(Page.COLLECTION)
        }
        Key(t("Statistik", "Statistics"), icons.BarChart, palette.orange) { go(Page.STATS) }
        CardBody {
            Label(t("Spielstände abgleichen", "Sync progress"), 20)
            Label(
                t(
                    "Erstelle eine Datei im Cloud-Speicher und öffne sie auf deinem anderen Android-Gerät. Bestwerte, Tagesrätsel und Blitz-Rekorde werden zusammengeführt. Statistik und laufende Spiele bleiben lokal.",
                    "Create a file in cloud storage and open it on your other Android device. Level records, daily results and Blitz scores merge. Statistics and unfinished puzzles stay local.",
                ),
                15,
                palette.secondary,
                lines = 10,
            )
            if (syncMessage.isNotEmpty()) Label(syncMessage, 16, palette.tint)
            if (syncPath == null) {
                Key(t("Datei anlegen", "Create file"), icons.Add, palette.mint) {
                    create.launch("SOPA.json")
                }
                Key(t("Datei verbinden", "Connect file"), icons.FolderOpen, palette.purple) {
                    open.launch(arrayOf("*/*"))
                }
            } else {
                Key(t("Jetzt abgleichen", "Sync now"), icons.Sync, palette.mint) { sync() }
                TextButton(onClick = { disconnect() }) {
                    Label(t("Verbindung trennen", "Disconnect"), 16)
                }
            }
        }
        Key("Credits", icons.People, palette.purple) { go(Page.CREDITS) }
        Key(t("SOPA teilen", "Share SOPA"), icons.Share) {
            context.share(t("Spiele SOPA!", "Play SOPA!") + " https://sopaapp.com/")
        }
        ExternalLink(t("Datenschutzerklärung", "Privacy policy"), "https://sopaapp.com/privacy/")
        ExternalLink(t("@sopagame folgen", "Follow @sopagame"), "https://twitter.com/sopagame")
    }
}

@Composable
fun Game.Credits() {
    val resources = LocalResources.current
    var license by remember { mutableStateOf(false) }
    Sheet("Credits") {
        Logo(Modifier.fillMaxWidth(.88f))
        CardBody {
            Label(t("Entwicklung", "Development"), 17, palette.secondary)
            Label("David Schilling · @schillda710\nRaphael Schilling · @ubuntius", 17)
            Label("Design", 17, palette.secondary)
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
        ExternalLink("sopaapp.com", "https://sopaapp.com/")
    }
}

@Composable
fun Game.Collection() {
    val count = progress.total
    Sheet(t("Sammlung", "Collection")) {
        Label("$count / 300 ★", 30, palette.tint)
        Label(t("Designs", "Designs"), 20)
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
                        Label(c.name, 18, c.ink, align = TextAlign.Start)
                        Label(
                            if (index == style) t("Ausgewählt", "Selected")
                            else if (available) t("Auswählen", "Select")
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
        Label(t("Erfolge", "Achievements"), 20)
        val titles = achievementNames()
        progress.milestones(today).forEachIndexed { i, (amount, goal) ->
            CardBody {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Symbol(
                        icons.EmojiEvents,
                        28,
                        color = if (amount >= goal) palette.gold else palette.sand,
                    )
                    Label(
                        titles[i],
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
    Sheet(t("Statistik", "Statistics")) {
        Row {
            Stat(t("Perfekt", "Perfect"), progress.levels.count { it.value.stars == 3 }, 25)
            Stat(t("Beste Serie", "Best streak"), progress.streaks(today).second, 25)
            Stat(t("Blitz-Rekord", "Best Blitz"), progress.high, 25)
        }
        CardBody {
            Label(t("Sterne je Kapitel", "Stars by chapter"), 20)
            for (i in chapters.indices) {
                val n = chapters[i].sumOf { progress.levels[it]?.stars ?: 0 }
                val max = chapters[i].size * 3
                DataLine(chapterName(i), "$n / $max")
                Meter(n, max)
            }
        }
        CardBody {
            Label(t("Auf diesem Gerät", "On this device"), 20)
            DataLine(t("Gelöste Rätsel", "Puzzles solved"), all.sumOf { it.wins }.toString())
            DataLine(t("Züge", "Moves"), all.sumOf { it.moves }.toString())
            DataLine(
                t("Spielzeit", "Play time"),
                "%d:%02d:%02d".format(seconds / 3600, seconds / 60 % 60, seconds % 60),
            )
            DataLine(t("Verwendete Tipps", "Hints used"), all.sumOf { it.hints }.toString())
            DataLine(
                t("Level ohne Tipps gelöst", "Level solves without hints"),
                if (wins == 0) "—"
                else (100.0 * levels.sumOf { it.unassisted } / wins).roundToInt().toString() + " %",
            )
        }
        Label(
            t(
                "Wiederholungen zählen mit. Der CSV-Bericht enthält deine lokalen Spieldaten pro Level.",
                "Includes replays. The CSV report contains local play statistics for each level.",
            ),
            15,
            palette.secondary,
        )
        Key(t("CSV exportieren", "Export CSV"), icons.Share, palette.mint) {
            context.report(this@Statistics)
        }
    }
}
