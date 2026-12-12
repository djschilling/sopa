package com.sopaapp

import android.Manifest
import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.graphics.*
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.FileProvider
import androidx.core.content.res.ResourcesCompat
import androidx.core.graphics.createBitmap
import java.io.File
import java.time.ZonedDateTime

// Only accept documents chosen through the Android picker. No cloud credentials,
// analytics, settings or local drafts are included in the shared snapshot.
fun mergeDocument(context: Context, uri: Uri, local: Progress, create: Boolean): Progress {
    require(uri.scheme == ContentResolver.SCHEME_CONTENT)
    val storage = context.contentResolver
    val existing =
        storage.openInputStream(uri)!!.bufferedReader().use { reader ->
            val text = StringBuilder()
            val buffer = CharArray(4096)
            while (true) {
                val n = reader.read(buffer)
                if (n < 0) break
                text.append(buffer, 0, n)
                require(text.length <= 2_000_000)
            }
            text.toString()
        }
    val remote = if (create && existing.isEmpty()) null else Progress.decode(existing)
    val merged = remote?.merge(local) ?: local
    if (remote != merged) {
        storage.openOutputStream(uri, "wt")!!.bufferedWriter().use { it.write(merged.encode()) }
    }
    return merged
}

class Reminder : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val minutes = context.getSharedPreferences("sopa", 0).getInt("reminder", -1)
        if (minutes < 0) return
        schedule(context, minutes)
        if (intent.action != ACTION) return
        if (
            Build.VERSION.SDK_INT >= 33 &&
                context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                    PackageManager.PERMISSION_GRANTED
        )
            return
        val nm = context.getSystemService(NotificationManager::class.java)
        val title = t("Tagesrätsel", "Daily Puzzle")
        if (Build.VERSION.SDK_INT >= 26)
            nm.createNotificationChannel(
                NotificationChannel("daily", title, NotificationManager.IMPORTANCE_DEFAULT)
            )
        val launch = Intent(context, GameActivity::class.java).setAction(ACTION)
        val tap =
            PendingIntent.getActivity(
                context,
                12,
                launch,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        nm.notify(
            12,
            NotificationCompat.Builder(context, "daily")
                .setSmallIcon(R.drawable.notice)
                .setContentTitle("SOPA · $title")
                .setContentIntent(tap)
                .setAutoCancel(true)
                .setContentText(
                    t("Dein tägliches Rätsel wartet auf dich.", "Your daily puzzle is ready.")
                )
                .build(),
        )
    }

    companion object {
        const val ACTION = "com.sopaapp.DAILY"

        fun schedule(context: Context, minutes: Int) {
            val service = context.getSystemService(AlarmManager::class.java)
            val operation =
                PendingIntent.getBroadcast(
                    context,
                    12,
                    Intent(context, Reminder::class.java).setAction(ACTION),
                    PendingIntent.FLAG_IMMUTABLE,
                )
            service.cancel(operation)
            if (minutes !in 0..1439) return
            val now = ZonedDateTime.now()
            var next = now.withHour(minutes / 60).withMinute(minutes % 60).withSecond(0).withNano(0)
            if (!next.isAfter(now)) next = next.plusDays(1)
            service.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                next.toInstant().toEpochMilli(),
                operation,
            )
        }
    }
}

fun Context.share(text: String, file: File? = null, mime: String = "text/plain") {
    val send = Intent(Intent.ACTION_SEND).setType(mime)
    if (text.isNotEmpty()) send.putExtra(Intent.EXTRA_TEXT, text)
    if (file != null) {
        val uri = FileProvider.getUriForFile(this, "com.sopaapp.share", file)
        send.putExtra(Intent.EXTRA_STREAM, uri)
        send.clipData = ClipData.newRawUri("SOPA", uri)
        send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }
    startActivity(Intent.createChooser(send, null))
}

private fun Context.shared(name: String) = File(File(cacheDir, "share").apply { mkdirs() }, name)

fun Context.report(game: Game) {
    val file = shared("SOPA.csv")
    file.bufferedWriter().use { w ->
        w.appendLine(
            "level,file_id,attempts,seconds,moves,hints,restarts,undos,exits,solves,stars_total,best_stars"
        )
        campaign.forEachIndexed { index, id ->
            with(game.metrics(id)) {
                w.appendLine(
                    listOf(
                            index + 1,
                            id,
                            attempts,
                            millis / 1000,
                            moves,
                            hints,
                            restarts,
                            undos,
                            exits,
                            wins,
                            totalStars,
                            game.progress.levels[id]?.stars ?: 0,
                        )
                        .joinToString(",")
                )
            }
        }
    }
    share("", file, "text/csv")
}

fun Context.shareDaily(day: Int, moves: Int, goal: Int, streak: Int) {
    val rating = stars(moves, goal)
    val title = t("Tagesrätsel", "Daily Puzzle") + " #$day"
    val result = t("$moves Züge · Ziel $goal", "$moves moves · Target $goal")
    val series = t("Serie: $streak", "Streak: $streak")
    val image = createBitmap(1080, 1080)
    val canvas = Canvas(image)
    val p =
        Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = ResourcesCompat.getFont(this@shareDaily, R.font.nunito_1000)
            textAlign = Paint.Align.CENTER
            color = 0xff3b2540.toInt()
        }
    fun line(s: String, y: Float, size: Float) {
        p.textSize = size
        canvas.drawText(s, 540f, y, p)
    }
    canvas.drawColor(0xfffff0d6.toInt())
    p.color = 0xffe6c6a9.toInt()
    canvas.drawRoundRect(74f, 94f, 1006f, 1014f, 80f, 80f, p)
    p.color = 0xfffffbef.toInt()
    canvas.drawRoundRect(74f, 74f, 1006f, 994f, 80f, 80f, p)
    p.color = 0xffdf5327.toInt()
    line("SOPA", 258f, 146f)
    p.color = 0xff3b2540.toInt()
    line(title, 375f, 72f)
    repeat(3) { i ->
        val path = Path()
        repeat(10) { j ->
            val theta = Math.PI * (j / 5.0 - 0.5)
            val r = if (j % 2 == 0) 92 else 48
            val x = 325f + i * 215 + r * kotlin.math.cos(theta).toFloat()
            val y = 535f + r * kotlin.math.sin(theta).toFloat()
            if (j == 0) path.moveTo(x, y) else path.lineTo(x, y)
        }
        path.close()
        p.color = if (i < rating) 0xffffb419.toInt() else 0xffe6c6a9.toInt()
        canvas.drawPath(path, p)
    }
    p.color = 0xff3b2540.toInt()
    line(result, 740f, 63f)
    line(series, 818f, 51f)
    p.color = 0xff007968.toInt()
    line("sopaapp.com", 928f, 48f)
    val file = shared("SOPA-$day.png")
    file.outputStream().use { image.compress(Bitmap.CompressFormat.PNG, 100, it) }
    share(
        "SOPA · $title\n" +
            "⭐".repeat(rating) +
            "\n$result\n$series\nhttps://sopaapp.com/#tagesraetsel",
        file,
        "image/png",
    )
}
