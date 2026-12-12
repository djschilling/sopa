package com.sopaapp

import android.content.Intent
import android.os.Bundle
import android.view.HapticFeedbackConstants
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.animation.Crossfade
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat
import kotlinx.coroutines.delay

class GameActivity : ComponentActivity() {
    private val game: Game by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        if (savedInstanceState == null && intent.action == Reminder.ACTION) game.go(Page.DAILY)
        setContent {
            val palette = styles[game.style]
            val view = LocalView.current
            SideEffect {
                val bars = WindowCompat.getInsetsController(window, view)
                bars.isAppearanceLightStatusBars = !palette.dark
                bars.isAppearanceLightNavigationBars = !palette.dark
            }
            BackHandler(game.page != Page.HOME) { game.back() }
            LaunchedEffect(game.active) {
                while (game.active) {
                    game.refreshDay()
                    delay(86400000L - System.currentTimeMillis() % 86400000L + 50L)
                }
            }
            val running = game.page == Page.PLAY && game.round.mode == Mode.BLITZ && game.active
            LaunchedEffect(running) {
                if (running) {
                    var next = android.os.SystemClock.elapsedRealtime() + 1000
                    while (true) {
                        delay((next - android.os.SystemClock.elapsedRealtime()).coerceAtLeast(1))
                        game.tick()
                        next += 1000
                    }
                }
            }
            LaunchedEffect(game.page, game.active) {
                if (game.page == Page.COUNTDOWN && game.active) {
                    for (n in 3 downTo 0) {
                        game.countdown = n
                        game.feedback(if (n == 0) Effect.WIN else Effect.TICK)
                        delay(if (n == 0) 420L else 850L)
                    }
                    game.beginBlitz()
                }
            }
            CompositionLocalProvider(LocalStyle provides palette) {
                MaterialTheme(
                    colorScheme =
                        if (palette.dark) darkColorScheme(primary = palette.tint)
                        else lightColorScheme(primary = palette.tint)
                ) {
                    Box(Modifier.fillMaxSize().background(palette.cream).safeDrawingPadding()) {
                        Crossfade(game.page, animationSpec = tween(160), label = "screen") { screen
                            ->
                            with(game) {
                                when (screen) {
                                    Page.HOME -> Home()
                                    Page.PLAY -> key(round.mode, round.number) { Play() }
                                    Page.LEVELS -> Levels()
                                    Page.SETTINGS -> Settings()
                                    Page.CREDITS -> Credits()
                                    Page.COLLECTION -> Collection()
                                    Page.STATS -> Statistics()
                                    Page.DAILY -> Daily()
                                    Page.CALENDAR -> Calendar()
                                    Page.SUCCESS,
                                    Page.CHAPTER,
                                    Page.PRACTICED -> Result(screen)
                                    Page.INTRO -> BlitzIntro()
                                    Page.COUNTDOWN -> Countdown()
                                    Page.OVER -> BlitzResult()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == Reminder.ACTION) game.go(Page.DAILY)
    }

    override fun onResume() {
        super.onResume()
        game.vibrate = { effect ->
            window.decorView.performHapticFeedback(
                when (effect) {
                    Effect.WIN -> HapticFeedbackConstants.LONG_PRESS
                    Effect.TICK -> HapticFeedbackConstants.CLOCK_TICK
                    else -> HapticFeedbackConstants.KEYBOARD_TAP
                }
            )
        }
        game.setForeground(true)
    }

    override fun onPause() {
        game.setForeground(false)
        game.vibrate = null
        super.onPause()
    }
}
