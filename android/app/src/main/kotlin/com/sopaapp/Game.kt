package com.sopaapp

import android.app.Application
import android.content.Intent
import android.media.AudioAttributes
import android.media.SoundPool
import android.net.Uri
import android.os.SystemClock
import androidx.compose.runtime.*
import androidx.core.content.edit
import androidx.core.net.toUri
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import java.time.LocalDate
import java.time.YearMonth
import java.time.ZoneOffset
import java.util.Locale
import kotlinx.coroutines.*
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock

fun t(de: String, en: String) = if (Locale.getDefault().language == "de") de else en

enum class Page {
    HOME,
    LEVELS,
    PLAY,
    SUCCESS,
    CHAPTER,
    DAILY,
    CALENDAR,
    PRACTICED,
    INTRO,
    COUNTDOWN,
    OVER,
    COLLECTION,
    SETTINGS,
    CREDITS,
    STATS,
}

enum class Filter {
    OVERVIEW,
    CHAPTER,
    MISSING,
    DRAFTS,
}

enum class Effect {
    SLIDE,
    SNAP,
    WIN,
    TICK,
}

class Game(val app: Application) : AndroidViewModel(app) {
    val catalog = Catalog { name -> app.assets.open(name).bufferedReader().use { it.readText() } }
    private val prefs = app.getSharedPreferences("sopa", 0)

    private fun saved(key: String) = prefs.getString(key, null)

    private fun store(key: String, value: String?) = prefs.edit { putString(key, value) }

    var progress by mutableStateOf(saved("progress")?.let(Progress::decode) ?: Progress())
        private set

    var style by mutableIntStateOf(prefs.getInt("style", 0))
        private set

    var sound by mutableStateOf(prefs.getBoolean("sound", true))
        private set

    var haptics by mutableStateOf(prefs.getBoolean("haptics", true))
        private set

    var reminder by mutableIntStateOf(prefs.getInt("reminder", -1))
        private set

    var page by mutableStateOf(Page.HOME)
        private set

    var filter by mutableStateOf(Filter.OVERVIEW)
    var chapter by mutableIntStateOf(0)
    var today by mutableIntStateOf(dayOf(LocalDate.now(ZoneOffset.UTC)))
        private set

    var month by mutableStateOf(YearMonth.from(dateOf(today)))
    var round by mutableStateOf(Round(Puzzle.tutorial, Mode.HELP, 0))
        private set

    var hintVisible by mutableStateOf(false)
    var potential by mutableIntStateOf(3)
    var draftIds by mutableStateOf(campaign.filter { saved("level.$it") != null }.toSet())
    var resume by mutableIntStateOf(prefs.getInt("resume", 0))
    val resumeLevel
        get() = resume.takeIf { it in 1..100 && campaign[it - 1] in draftIds }

    var blitz by mutableStateOf(Blitz())
    var record by mutableStateOf(false)
    var countdown by mutableIntStateOf(3)
    var unlocked by mutableStateOf(emptyList<String>())
    var active by mutableStateOf(false)
    var completedChapter by mutableIntStateOf(-1)
    var collectionOrigin = Page.HOME
    var helpOrigin = Page.HOME
    private var collecting = false
    private var replay = false
    private var started = 0L
    private var ratingJob: Job? = null
    private var advance: Job? = null
    private val audio =
        SoundPool.Builder()
            .setMaxStreams(4)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .build()
    private val sounds =
        listOf(R.raw.slide, R.raw.snap, R.raw.connected, R.raw.tick).map { audio.load(app, it, 1) }
    var vibrate: ((Effect) -> Unit)? = null

    fun feedback(effect: Effect) {
        if (sound) audio.play(sounds[effect.ordinal], 1f, 1f, 0, 0, 1f)
        if (haptics) vibrate?.invoke(effect)
    }

    fun toggleSound() {
        sound = !sound
        prefs.edit { putBoolean("sound", sound) }
        if (sound) feedback(Effect.SNAP)
    }

    fun toggleHaptics() {
        haptics = !haptics
        prefs.edit { putBoolean("haptics", haptics) }
        if (haptics) vibrate?.invoke(Effect.SNAP)
    }

    fun selectStyle(index: Int) {
        if (styles[index].threshold > progress.total) return
        style = index
        prefs.edit { putInt("style", index) }
    }

    fun scheduleReminder(minutes: Int) {
        reminder = minutes
        prefs.edit { putInt("reminder", minutes) }
        Reminder.schedule(app, minutes)
    }

    val hasDailyDraft
        get() = saved("daily.$today") != null

    private fun draftKey(r: Round) =
        when (r.mode) {
            Mode.LEVEL -> "level." + r.id
            Mode.DAILY -> "daily." + r.number
            else -> null
        }

    private fun saveDraft() {
        val key = draftKey(round) ?: return
        val keep = !round.solved && (round.count > 0 || round.hinted.isNotEmpty())
        store(key, if (keep) round.draft() else null)
        if (round.mode == Mode.LEVEL) {
            draftIds = if (keep) draftIds + round.id else draftIds - round.id
            if (keep || resume == round.number) {
                resume = if (keep) round.number else 0
                prefs.edit { putInt("resume", resume) }
            }
        }
    }

    fun metrics(id: Int) = Metrics.decode(saved("metrics.$id"))

    private fun log(update: Metrics.() -> Metrics) {
        val id =
            when (round.mode) {
                Mode.LEVEL -> round.id
                Mode.BLITZ -> -1
                Mode.DAILY -> -2
                Mode.PRACTICE -> -3
                Mode.HELP -> -4
            }
        store("metrics.$id", metrics(id).update().encode())
    }

    private fun stopWatch() {
        if (started == 0L) return
        val elapsed = SystemClock.elapsedRealtime() - started
        log { copy(millis = millis + elapsed) }
        started = 0
    }

    fun setForeground(value: Boolean) {
        if (active == value) return
        active = value
        if (!value) stopWatch()
        else {
            refreshDay()
            if (page == Page.PLAY && !round.solved) started = SystemClock.elapsedRealtime()
            sync()
        }
    }

    fun refreshDay() {
        val now = dayOf(LocalDate.now(ZoneOffset.UTC))
        if (today == now) return
        store("daily.$today", null)
        today = now
        unlocked = emptyList()
        if (page == Page.PLAY && round.mode == Mode.DAILY) go(Page.DAILY)
    }

    fun go(destination: Page) {
        if (page == Page.PLAY) {
            stopWatch()
            if (!round.solved) log { copy(exits = exits + 1) }
        }
        advance?.cancel()
        ratingJob?.cancel()
        hintVisible = false
        if (destination == Page.COLLECTION) collectionOrigin = page
        if (destination == Page.CALENDAR && page == Page.DAILY)
            month = YearMonth.from(dateOf(today))
        if (destination == Page.DAILY && page != Page.PLAY) unlocked = emptyList()
        if (destination == Page.HOME) filter = Filter.OVERVIEW
        if (destination == Page.COUNTDOWN) countdown = 3
        page = destination
    }

    fun back() {
        go(
            when (page) {
                Page.COLLECTION -> collectionOrigin
                Page.STATS,
                Page.CREDITS -> Page.SETTINGS
                Page.PLAY ->
                    when (round.mode) {
                        Mode.LEVEL -> Page.LEVELS
                        Mode.BLITZ -> Page.HOME
                        Mode.HELP -> helpOrigin
                        Mode.DAILY -> Page.DAILY
                        Mode.PRACTICE -> Page.CALENDAR
                    }
                Page.SUCCESS,
                Page.CHAPTER -> Page.LEVELS
                Page.PRACTICED -> Page.CALENDAR
                Page.CALENDAR -> Page.DAILY
                Page.LEVELS ->
                    if (filter != Filter.OVERVIEW) {
                        filter = Filter.OVERVIEW
                        Page.LEVELS
                    } else Page.HOME
                else -> Page.HOME
            }
        )
    }

    private fun open(r: Round) {
        go(Page.PLAY)
        round = r.restore(draftKey(r)?.let(::saved))
        log { copy(attempts = attempts + 1) }
        if (active) started = SystemClock.elapsedRealtime()
        unlocked = emptyList()
        rate()
    }

    fun level(number: Int) {
        if (!progress.unlocked(number)) return
        val id = campaign[number - 1]
        chapter = chapters.indexOfFirst { id in it }
        replay = id in progress.levels
        collecting = filter == Filter.MISSING && id in progress.missing
        if (!collecting && (filter != Filter.DRAFTS || id !in draftIds)) filter = Filter.CHAPTER
        open(Round(catalog.levels.getValue(id), Mode.LEVEL, number))
    }

    fun nextLevel(): Int? {
        val n = round.number
        if (collecting) {
            val others = progress.missing.map { campaign.indexOf(it) + 1 }.filter { it != n }
            return others.firstOrNull { it > n }
                ?: others.firstOrNull()
                ?: progress.next.takeIf { progress.levels.size < 100 }
        }
        if (replay && progress.unlocked(n + 1)) return n + 1
        return progress.next.takeIf { progress.levels.size < 100 }
    }

    fun help() {
        helpOrigin = page
        open(Round(Puzzle.tutorial, Mode.HELP, 0))
    }

    fun daily(day: Int = today) {
        refreshDay()
        if (day !in 1..today || (day == today && day in progress.daily)) return
        open(Round(catalog.daily(day), if (day == today) Mode.DAILY else Mode.PRACTICE, day))
    }

    private fun rate() {
        ratingJob?.cancel()
        val r = round
        if (r.mode != Mode.LEVEL) return
        potential = r.stars
        if (r.count == 0 || r.solved || r.limit == 1) return
        ratingJob =
            viewModelScope.launch {
                val value = withContext(Dispatchers.Default) { catalog.potential(r) }
                if (round === r) potential = value
            }
    }

    val isLesson
        get() =
            round.mode == Mode.LEVEL &&
                round.number <= 3 &&
                round.id !in progress.levels &&
                round.count == 0

    fun hint() {
        if (round.solved || round.mode != Mode.LEVEL || isLesson) return
        hintVisible = !hintVisible
        if (!hintVisible || round.board in round.hinted) return
        round = round.withHint()
        log { copy(hints = hints + 1) }
        saveDraft()
        rate()
    }

    fun restart() {
        if (page != Page.PLAY || (round.solved && round.mode != Mode.HELP)) return
        log { copy(attempts = attempts + 1, restarts = restarts + 1) }
        if (round.mode == Mode.BLITZ) blitz = blitz.copy(combo = 0)
        round = round.restart()
        hintVisible = false
        saveDraft()
        rate()
        feedback(Effect.SNAP)
    }

    fun undo() {
        val previous = round.undo()
        if (previous === round) return
        round = previous
        hintVisible = false
        log { copy(undos = undos + 1) }
        saveDraft()
        rate()
        feedback(Effect.SLIDE)
    }

    fun move(shift: Move) {
        refreshDay()
        if (page != Page.PLAY || !active) return
        val next = round.shift(shift)
        if (next === round) {
            if (!round.solved) feedback(Effect.SNAP)
            return
        }
        round = next
        hintVisible = false
        log { copy(moves = moves + 1) }
        saveDraft()
        rate()
        feedback(if (round.solved) Effect.WIN else Effect.SLIDE)
        if (!next.solved) return
        stopWatch()
        if (next.mode != Mode.LEVEL) log { copy(wins = wins + 1) }
        when (next.mode) {
            Mode.HELP -> return
            Mode.PRACTICE -> finish(Page.PRACTICED)
            Mode.DAILY -> {
                update(Progress(daily = mapOf(today to next.count)))
                finish(Page.DAILY)
            }
            Mode.LEVEL -> {
                log {
                    copy(
                        wins = wins + 1,
                        totalStars = totalStars + next.stars,
                        unassisted = unassisted + if (next.hinted.isEmpty()) 1 else 0,
                    )
                }
                val prev = progress
                update(Progress(levels = mapOf(next.id to Best(next.count, next.stars))))
                completedChapter =
                    if (
                        (!prev.completeChapter(chapter) && progress.completeChapter(chapter)) ||
                            (!prev.perfectChapter(chapter) && progress.perfectChapter(chapter))
                    )
                        chapter
                    else -1
                finish(if (completedChapter >= 0) Page.CHAPTER else Page.SUCCESS)
            }
            Mode.BLITZ -> {
                blitz = blitz.finish(next.count)
                advance =
                    viewModelScope.launch {
                        delay(780)
                        if (page == Page.PLAY && round === next) nextBlitz()
                    }
            }
        }
    }

    private fun finish(result: Page) {
        advance =
            viewModelScope.launch {
                delay(1050)
                go(result)
            }
    }

    private fun update(new: Progress) {
        val old = progress
        progress = old.merge(new)
        store("progress", progress.encode())
        val oldGoals = old.milestones(today)
        unlocked =
            styles
                .filter { it.threshold > old.total && it.threshold <= progress.total }
                .map { it.name } +
                progress.milestones(today).mapIndexedNotNull { i, (n, goal) ->
                    achievementNames()[i].takeIf { oldGoals[i].first < goal && n >= goal }
                }
        sync()
    }

    fun prepareBlitz() = go(if (prefs.getBoolean("intro", false)) Page.COUNTDOWN else Page.INTRO)

    fun countdown() {
        prefs.edit { putBoolean("intro", true) }
        go(Page.COUNTDOWN)
    }

    fun beginBlitz() {
        blitz = Blitz()
        nextBlitz()
    }

    private fun nextBlitz() {
        open(Round(generateBlitz(blitz.difficulty), Mode.BLITZ, blitz.solved + 1))
    }

    fun tick() {
        if (page != Page.PLAY || round.mode != Mode.BLITZ || !active) return
        blitz = blitz.copy(seconds = blitz.seconds - 1)
        if (blitz.seconds in 1..5) feedback(Effect.TICK)
        if (blitz.seconds == 0) {
            record = blitz.points > progress.high
            update(Progress(high = blitz.points, blitzBoards = blitz.solved))
            go(Page.OVER)
        }
    }

    var syncPath by mutableStateOf(saved("sync"))
        private set

    var syncMessage by mutableStateOf("")
    private val syncLock = Mutex()

    fun disconnect() {
        val uri = syncPath
        syncPath = null
        store("sync", null)
        syncMessage = ""
        if (uri != null)
            runCatching {
                app.contentResolver.releasePersistableUriPermission(
                    uri.toUri(),
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
                )
            }
    }

    fun sync(chosen: Uri? = null, create: Boolean = false) {
        val path = chosen?.toString() ?: syncPath ?: return
        viewModelScope.launch {
            syncLock.withLock {
                if (chosen == null && syncPath != path) return@withLock
                syncMessage = t("Abgleich läuft …", "Syncing…")
                try {
                    val uri = path.toUri()
                    val local = progress
                    val merged =
                        withContext(Dispatchers.IO) { mergeDocument(app, uri, local, create) }
                    if (chosen == null && syncPath != path) return@withLock
                    if (chosen != null) {
                        app.contentResolver.takePersistableUriPermission(
                            uri,
                            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
                        )
                        syncPath = path
                        store("sync", path)
                    }
                    val previous = progress
                    progress = previous.merge(merged)
                    store("progress", progress.encode())
                    if (
                        today in progress.daily &&
                            page == Page.PLAY &&
                            round.mode == Mode.DAILY &&
                            !round.solved
                    )
                        go(Page.DAILY)
                    syncMessage = t("Abgeglichen", "Up to date")
                    if (merged != progress) sync()
                } catch (e: Exception) {
                    if (e is CancellationException) throw e
                    syncMessage =
                        t(
                            "Abgleich fehlgeschlagen. Lokaler Stand bleibt erhalten.",
                            "Sync failed. Local progress kept.",
                        )
                }
            }
        }
    }

    override fun onCleared() {
        audio.release()
    }
}
