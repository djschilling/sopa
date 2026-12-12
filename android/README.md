# SOPA for Android

Slide a row or column one tile at a time. Tiles wrap at the edges. Connect
both gates through every pipe to solve the puzzle.

## Build and test

Open `android/` in Android Studio with JDK 21 and Android SDK 36. The app
targets API 36 and supports API 24 and later. Its ID is `com.sopaapp`.

Run from this directory with the rest of the monorepo checked out.

```sh
./gradlew testDebugUnitTest :app:assembleDebug :app:lintDebug
./gradlew jacocoTestReport
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

Unit tests play all 100 campaign levels, check hint limits, the daily schedule,
Blitz generation and scoring, and exercise drafts, records and achievements.
For device testing, check swipes in both orientations, resume after a process
restart, pause Blitz in the background, and test the daily reminder, image
sharing and CSV export on Android.

## Architecture

The Android app uses Kotlin and Jetpack Compose. `Board.kt` handles gestures,
drawing, tile wrapping and water animation with Canvas. `Puzzle.kt` and
`Blitz.kt` contain the rules and puzzle generation. `Game.kt` coordinates
screens, timers and persistence. The old AndEngine sources remain in the
repository, outside the Gradle build.

Gradle packages `../ios/SOPA/levels/` directly. This includes the level files,
optimal hints, valid goals and the 1,092 daily puzzles. Keep the six chapters
in `Puzzle.kt` aligned with `ios/SOPA/manager/Campaign.swift`. See the
[iOS notes](../ios/README.md) for catalog generation and verification.

## Modes and progress

* **Levels** awards up to three stars per level. Undo restores the move cost.
  The first requested hint limits this attempt to two stars, the second to one.
  Reopening a hint on the same board is free. Restart clears the limit.
  The first three lessons show free guidance. Unfinished attempts resume
  with their move history and hint limits.
* **Daily Puzzle** changes at midnight UTC. The first solution counts. Past
  days can be practiced without changing results, medals or streaks. Local
  reminders use the device time zone and Android may delay them.
* **SOPA Blitz** starts with 20 seconds. Perfect solutions build a combo up to
  ×5. Time bonuses can extend the clock to 35 seconds. The clock pauses
  while the app is in the background.

The star meter opens the six designs and achievements. Settings includes
sound and haptics, statistics and a local CSV report with one row per level.
The UI supports German and English.

### Optional progress file

In Settings, create a JSON file in a writable location selected with Android's
document picker. A local file stays on that device. For Android devices sharing
a cloud provider, open the same document on the second device. The provider
must allow persistent read and write access. Best stars, fewest moves, daily
results and Blitz records merge on resume, after results and on manual sync.
Wait for the provider to finish uploading before switching devices. Concurrent
offline edits can conflict. This file is separate from the iOS iCloud store.

Drafts, reminders, statistics and preferences stay on the device. Disconnecting
retains the local results and the file. The app starts with a fresh profile
and contains no migration for unpublished AndEngine builds.

## Release


```sh
./gradlew clean :app:bundleRelease
```

The release bundle is generated at:
`app/build/outputs/bundle/release/app-release.aab`

The release build is configured for signing via `keystore.properties` in the `android/` directory.

```properties
storeFile=/absolute/path/to/your/keystore.jks
keyAlias=your_alias
storePassword=...
keyPassword=...
```

Notes:
- `keystore.properties` is local-only and must not be committed.
- If your keystore is in iCloud (`/Users/<user>/Library/Mobile Documents/...`) and signing fails with
  "Operation not permitted", copy it to a local path (e.g. `/Users/<user>/keys/...`) and use that path.
- Increment `versionCode` for every Play upload.

## License

SOPA is licensed under the [Apache License, Version 2.0](LICENSE.txt).
Nunito is distributed under the [SIL Open Font License](app/src/main/res/raw/nunito_license.txt).
