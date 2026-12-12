package com.sopaapp

import android.Manifest
import android.app.TimePickerDialog
import android.os.Build
import android.text.format.DateFormat
import android.widget.Toast
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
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
import androidx.core.app.NotificationManagerCompat
import java.time.*
import java.time.format.DateTimeFormatter
import java.time.format.TextStyle
import java.util.Locale
import kotlinx.coroutines.delay

@Composable
fun Game.Daily() {
    val context = LocalContext.current
    val puzzle = catalog.daily(today)
    val result = progress.daily[today]
    val (current, longest) = progress.streaks(today)
    Sheet(t("Tagesrätsel", "Daily puzzle")) {
        Label(
            "#$today   ·   " +
                dateOf(today)
                    .format(DateTimeFormatter.ofPattern(t("d. MMMM yyyy", "MMMM d, yyyy"))),
            20,
        )
        CardBody {
            if (result == null) {
                Symbol(icons.CalendarToday, 48, color = palette.tint)
                Label(t("Ein Rätsel für alle", "One puzzle for everyone"), 24)
                Label(
                    t("Ziel für 3 Sterne", "Three-star goal") +
                        " · " +
                        puzzle.target +
                        t(" Züge", " moves"),
                    17,
                )
                Label(
                    t(
                        "Ohne Tipps. Dein erstes Ergebnis zählt.",
                        "No hints. Your first result counts.",
                    ),
                    15,
                    palette.secondary,
                )
                Key(
                    if (hasDailyDraft) t("Fortsetzen", "Resume")
                    else t("Jetzt spielen", "Play now"),
                    icons.PlayArrow,
                    palette.orange,
                ) {
                    daily()
                }
            } else {
                Stars(stars(result, puzzle.target), 46, true)
                Row {
                    Stat(t("Züge", "Moves"), result)
                    Stat(t("Ziel", "Goal"), puzzle.target)
                }
                Key(t("Ergebnis teilen", "Share result"), icons.Share, palette.mint) {
                    context.shareDaily(today, result, puzzle.target, current)
                }
            }
            var left by remember { mutableLongStateOf(0) }
            LaunchedEffect(today, active) {
                while (active) {
                    left = 86400L - System.currentTimeMillis() / 1000 % 86400L
                    delay(1000)
                }
            }
            Label(
                t("Nächstes Rätsel in ", "Next puzzle in ") +
                    "%02d:%02d:%02d".format(left / 3600, left / 60 % 60, left % 60),
                15,
                palette.tint,
            )
        }
        Unlocks()
        CardBody {
            Row {
                Stat(t("Serie", "Streak"), current, 26)
                Stat(t("Beste Serie", "Best streak"), longest, 26)
                Stat(t("Gelöst", "Solved"), progress.daily.size, 26)
            }
            Row {
                for (day in today - 6..today) {
                    Column(
                        Modifier.weight(1f),
                        horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        Label(
                            dateOf(day)
                                .dayOfWeek
                                .getDisplayName(TextStyle.SHORT, Locale.getDefault())
                                .trimEnd('.'),
                            13,
                        )
                        Symbol(
                            if (day in progress.daily) icons.CheckCircle
                            else icons.RadioButtonUnchecked,
                            22,
                            color = if (day in progress.daily) palette.tint else palette.sand,
                        )
                    }
                }
            }
        }
        Key(t("Kalender & Üben", "Calendar & practice"), icons.CalendarMonth, palette.purple) {
            go(Page.CALENDAR)
        }
        ReminderPicker()
    }
}

@Composable
private fun Game.ReminderPicker() {
    val context = LocalContext.current
    var pending by rememberSaveable { mutableIntStateOf(0) }
    val request =
        rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { allowed ->
            if (allowed) scheduleReminder(pending)
            else
                Toast.makeText(
                        context,
                        t("Benachrichtigungen sind deaktiviert.", "Notifications are disabled."),
                        Toast.LENGTH_LONG,
                    )
                    .show()
        }
    fun pick() {
        val value = if (reminder < 0) 18 * 60 else reminder
        TimePickerDialog(
                context,
                { _, h, m ->
                    pending = h * 60 + m
                    if (NotificationManagerCompat.from(context).areNotificationsEnabled())
                        scheduleReminder(pending)
                    else if (Build.VERSION.SDK_INT >= 33)
                        request.launch(Manifest.permission.POST_NOTIFICATIONS)
                    else
                        Toast.makeText(
                                context,
                                t(
                                    "Bitte Benachrichtigungen aktivieren.",
                                    "Enable notifications in Settings.",
                                ),
                                Toast.LENGTH_LONG,
                            )
                            .show()
                },
                value / 60,
                value % 60,
                DateFormat.is24HourFormat(context),
            )
            .show()
    }
    Key(
        t("Erinnerung", "Reminder"),
        icons.Notifications,
        detail =
            if (reminder < 0) t("Aus", "Off") else "%02d:%02d".format(reminder / 60, reminder % 60),
    ) {
        pick()
    }
    if (reminder >= 0)
        TextButton({ scheduleReminder(-1) }) {
            Label(t("Erinnerung ausschalten", "Turn off reminder"), 16, palette.tint)
        }
}

@Composable
fun Game.Calendar() {
    val lang = Locale.getDefault()
    val maxMonth = YearMonth.from(dateOf(today))
    val earliest = YearMonth.from(epoch)
    Sheet(t("Kalender", "Calendar")) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            if (month > earliest)
                RoundKey(icons.ChevronLeft, t("Vormonat", "Previous month")) {
                    month = month.minusMonths(1)
                }
            else Spacer(Modifier.width(50.dp))
            Label(
                month.format(DateTimeFormatter.ofPattern("MMMM yyyy")),
                20,
                modifier = Modifier.weight(1f),
            )
            if (month < maxMonth)
                RoundKey(icons.ChevronRight, t("Folgemonat", "Next month")) {
                    month = month.plusMonths(1)
                }
            else Spacer(Modifier.width(50.dp))
        }
        Row {
            DayOfWeek.values().forEach { day ->
                Label(
                    day.getDisplayName(TextStyle.SHORT, lang).trimEnd('.'),
                    13,
                    palette.secondary,
                    Modifier.weight(1f),
                )
            }
        }
        val pad = month.atDay(1).dayOfWeek.value - 1
        for (week in 0 until (pad + month.lengthOfMonth() + 6) / 7) {
            Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                repeat(7) { col ->
                    val n = week * 7 + col - pad + 1
                    if (n !in 1..month.lengthOfMonth()) Spacer(Modifier.weight(1f))
                    else {
                        val day = dayOf(month.atDay(n))
                        val score = progress.daily[day]
                        val color =
                            when {
                                day == today -> palette.orange
                                score != null -> palette.mint
                                else -> palette.paper
                            }
                        Block(
                            Modifier.weight(1f),
                            color,
                            12,
                            4,
                            day <= today,
                            { if (day == today) go(Page.DAILY) else daily(day) },
                        ) {
                            Column(
                                Modifier.fillMaxWidth().height(51.dp),
                                horizontalAlignment = Alignment.CenterHorizontally,
                                verticalArrangement = Arrangement.Center,
                            ) {
                                Label(n.toString(), 16)
                                if (score != null)
                                    Label("★".repeat(stars(score, catalog.daily(day).target)), 10)
                                else if (day < today)
                                    Symbol(icons.PlayArrow, 14, t("Üben", "Practice"))
                            }
                        }
                    }
                }
            }
        }
        CardBody {
            val done = (1..month.lengthOfMonth()).count { dayOf(month.atDay(it)) in progress.daily }
            Symbol(
                icons.EmojiEvents,
                42,
                color = if (progress.medal(month)) palette.gold else palette.sand,
            )
            Label(t("Monatsmedaille", "Monthly medal") + "   $done / " + month.lengthOfMonth(), 19)
            Label(
                t(
                    "Tippe auf einen vergangenen Tag zum Üben. Deine Ergebnisse und Serien bleiben erhalten.",
                    "Tap any past day to practice. Results and streaks stay unchanged.",
                ),
                15,
                palette.secondary,
                lines = 6,
            )
        }
    }
}
