# Sopa #


* [Overview](#overview)
* [Gamemodes](#gamemodes)
* [Development](#development)
* [License](#license)

## Overview ##

SOPA is an iOS puzzle game.

Slide a row or column to connect both gates in one continuous path through
every pipe. A drag shifts the line by one tile and wraps at the opposite edge.
The inlet fills connected pipes as you play. A short drag springs back without
counting as a move.

## Gamemodes ##

* [Levelmode](#levelmode)
* [SOPA Blitz](#sopa-blitz)
* [Daily Puzzle](#daily-puzzle)

### Levelmode ###

The 100 puzzles are grouped into six chapters. Each puzzle awards up to three
stars. Undo reverses a move and restores its cost. Hint shows a next move on an
optimal path or suggests undoing a detour. The first manual hint caps this
attempt at two stars, the second at one. Viewing a hint for the same board
position again is free. Automatic lessons and Undo are free. The move rating
still applies when it is lower than the cap. Best stars and fewest moves are
saved independently.

The order in `SOPA/manager/Campaign.swift` determines the displayed numbers.
File IDs are permanent keys for results. Existing solved boards stay playable
and Continue opens the first unsolved puzzle. File 49 duplicated 42, so its
better result is retained on 42. File 101 is a new puzzle at position 97.

After editing any puzzle, run `python3 Tools/BuildHints.py` from `ios/`.
It verifies the minimum move counts by a bidirectional search and generates
both `hints.json` and `goals.json` in `SOPA/levels/` for offline use.
`StarPotential` searches from the current board and the valid goals to show
the best achievable rating after a move. Undo recalculates that rating while
preserving the hint cap. The level test plays all 100 boards
with the generated hints and checks completion, water flow and star awards.

The first three puzzles teach sliding a row, sliding a column and wrapping a
pipe across the board edge. Completed levels hide these prompts on replay.
Local drafts store moves and hinted positions per puzzle ID, even if a hint
was used before the first move. Undo and hint limits survive relaunch.
Restarting or finishing clears the draft and the next attempt starts with all
three stars available.

### SOPA Blitz ###

The first launch explains the rules. A 3–2–1 countdown precedes each run.
The result includes perfect boards, peak combo and seconds actually awarded.
Blitz starts with 20 seconds. The clock continues across boards, pauses when
the app leaves the foreground and caps time bonuses at 35 seconds total.
Solving at the target move count builds a multiplier up to ×5. A longer solution
or restart breaks the combo. The final five seconds use the player's existing
sound and haptics preferences. The former Just Play record is retained.

### Daily Puzzle ###

All players share one puzzle per UTC date. Puzzle #1 starts at 2026-01-01
00:00 UTC. For other clients, compute `day = floor(unixSeconds / 86400) - 20454 + 1`.
Use the positive remainder of `day - 1` modulo 1092 as a zero-based index
into `SOPA/levels/daily.json`. Each entry is one digit for the three-star target
followed by six rows of six characters, including the gates. The encoding is
the same as the board section of a level file. The 156-week sequence repeats.
Run `python3 -B Tools/BuildDaily.py` to reproduce and verify the schedule.
Keep the published catalogue stable so saved games and shared results agree.

The daily board has Undo and Restart, with no hints. The first solved result is
final for the day on that device. The UTC calendar awards a medal for every
complete month. Replaying a past day in Practice leaves results, drafts and
streaks intact. Players can schedule a repeating local notification for their
preferred local time. The share image omits the solution.

## Progress and statistics ##

Levels opens a six-chapter overview. Missing stars filters solved boards below
three stars. In progress uses the saved drafts, including hints before move one.
A chapter celebrates its first completion and its first perfect score.

Settings → Statistics shows local activity since recording began. The optional
CSV export has one row per campaign level and no player identifier. Attempts
count visits (including resumes) and restarts. Exits count leaving an unfinished
board. Time excludes periods when the app is inactive. Moves include shifts that
were later undone. Stars total sums ratings on completed attempts, while best
stars shows the persisted best, including pre-existing or synced results.

iCloud sync is opt-in. The app uses the signed iCloud key-value store with
one key per installation. It merges the fewest moves and best stars independently,
the highest Blitz score and the better result for a day solved offline on two
devices. Streaks, achievements, medals and available designs follow the results.
Drafts, the selected style, local reminders and play metrics stay on the device.
Turning sync off stops the exchange and retains both copies. Verify on two
devices with the same iCloud account before distribution.

## Baukasten UI ##

Tap the star meter on the main menu to see designs and achievements. The
campaign total counts the best result per level. Pastel, Night blocks, Wooden
toys, Transit map and Golden edition unlock at 30, 75, 150, 225 and 300 stars.
The selected style is stored locally. Existing saves qualify automatically.
The perfect run counts adjacent levels in campaign order. The daily achievement
uses the longest streak, so missing a day preserves the achievement.

The app follows the iOS language preference for English and German. Maintain
both translations in `SOPA/Localizable.xcstrings`, including dynamic keys.
The animated logo in `LetterBlocks.swift` and screen transitions respect
Reduce Motion.

The SwiftUI root is `SOPA/view/SopaView.swift`. The storyboard hosts it through
`GameViewController`. Navigation and round state live in `SOPA/manager/GameSession.swift`.
`PuzzleBoard.swift` draws the board from level data. The gameplay and persistence
services handle moves, scoring, unlocks and records.

The app uses `SOPA/Baukasten.xcassets`. Run `swift Tools/RenderBrand.swift` from
`ios/` on macOS to regenerate the logo and app icon. The original neon assets
remain in the repository as references and are excluded from the build.

## Development ##

Run the following commands from `ios/`.

### Tests ###

Open `SOPA.xcodeproj` in Xcode or use an installed simulator from the command line.

```bash
xcodebuild -project SOPA.xcodeproj -scheme SOPA -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

## License ##

SOPA is licensed under the [Apache License, Version 2.0](LICENSE).
