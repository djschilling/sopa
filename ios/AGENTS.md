# AGENTS.md - SOPA iOS

## Scope
Diese Datei gilt fuer `ios/`. Alle Projektbefehle von dort aus starten.

## Projektziel
SOPA iOS soll in der **Spiellogik** Android-Verhalten erreichen (UI darf abweichen).

## Repo-Setup
- iOS-Projekt: `SOPA.xcodeproj`
- Scheme: `SOPA`
- Test-Target: `SOPATests`
- Deployment Target: iOS 18.0

## Build und Test
- Build:
  - `xcodebuild -project SOPA.xcodeproj -scheme SOPA -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build`
- Voller Testlauf:
  - `xcodebuild -project SOPA.xcodeproj -scheme SOPA -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test`
- Hinweis: Simulator-Namen mit `xcrun simctl list devices available` prüfen (der Name variiert je nach installierter Xcode-Version; aktuell iOS 26.5, iPhone 17 Pro).

## App im Simulator ansehen (visuelle Verifikation mit idb)
Für UI-/Design-Arbeit lässt sich die App im Simulator fernsteuern (Taps/Swipes), um Screens
im Baukasten-Design zu prüfen. Setup ist installiert (siehe unten bei Problemen).

Ablauf (Beispiel iPhone 17 Pro):
```bash
export PATH="$HOME/.local/bin:$PATH"          # idb-CLI liegt in ~/.local/bin (pipx)
UDID=$(xcrun simctl list devices available | grep "iPhone 17 Pro (" | grep -oE '[0-9A-F-]{36}' | head -1)
BUNDLE=de.davidschilling.SOPA

xcrun simctl boot "$UDID" 2>/dev/null   # falls nicht gebootet
xcrun simctl install "$UDID" "$(find ~/Library/Developer/Xcode/DerivedData/SOPA-*/Build/Products/Debug-iphonesimulator -maxdepth 1 -name SOPA.app | head -1)"
xcrun simctl launch "$UDID" "$BUNDLE"

idb connect "$UDID"
idb ui tap  --udid "$UDID" <x> <y>              # Koordinaten in POINTS (iPhone 17 Pro = 402x874)
idb ui swipe --udid "$UDID" <x1> <y1> <x2> <y2> # z.B. Reihe/Spalte im Spielfeld schieben
xcrun simctl io "$UDID" screenshot out.png       # Screenshot zum Vergleich
```
Menü (iPhone 17 Pro, Hochformat, 402 × 874 Punkte): Spielen ≈ (201,510),
Daily Puzzle ≈ (201,615), SOPA Blitz ≈ (201,700), Levels ≈ (160,780), Hilfe ≈ (336,780),
Einstellungen ≈ (346,96). Dort liegen Credits, Teilen und Feedback-Optionen.

Tutorial und Level 1 lassen sich mit einem Wisch nach links auf der zweiten
Reihe lösen, z. B. von (240,445) nach (120,445). Der Tutorial-Spielstand ist
unabhängig vom Levelmodus. SOPA Blitz startet mit zwanzig Sekunden.

### idb-Setup (falls nicht vorhanden)
- `brew install facebook/fb/idb-companion`
- `pipx install --python /opt/homebrew/bin/python3.12 fb-idb`
  (**muss Python 3.12 sein**, nicht 3.14 – fb-idb 1.1.7 crasht auf 3.14 wegen entferntem
  `asyncio.get_event_loop()`).
- Die Meldung `objc[...] Class FBProcess is implemented in both ...` bei jedem Aufruf ist harmlos.

## Wichtige Dateien
- Produktplan: `IOS_PRODUCT_COMPLETION_PLAN.md`
- Navigation und Runden: `SOPA/manager/GameSession.swift`, `SOPA/view/SopaView.swift`
- SwiftUI, Spielbrett und Design: `SOPA/view/PuzzleBoard.swift`, `SOPA/view/LevelMode/`, `SOPA/Baukasten.xcassets`
- Tagesraetsel und Zwischenspeicher: `SOPA/manager/PlayRecords.swift`, `SOPA/levels/daily.json`
- SOPA Blitz: `SOPA/JustPlay/JustPlayService.swift`
- Level/Unlocking: `SOPA/helper/LevelServiceImp.swift`
- Level-Content: `SOPA/levels/`, Reihenfolge und Kapitel: `SOPA/manager/Campaign.swift`

## Bekannte Stolpersteine
- **Tests in Xcode-Projekt eintragen**: neue Testdateien muessen in `SOPA.xcodeproj/project.pbxproj` als FileReference + BuildFile + Sources-Phase enthalten sein.
- **Core Data im Testhost**: Das Testtarget importiert SOPA ueber `@testable`. App-Quellen und Datenmodell nur im App-Target kompilieren, damit die Klassen nicht doppelt geladen werden.

## Aktueller Teststatus (Stand)
- Erweiterte Tests vorhanden fuer:
  - JustPlay Score/Timer-Basislogik
  - JustPlay Highscore-Persistenz
  - Freischaltung und sortierte Spielstaende in einer In-Memory-Datenbank
  - StarCalculator Grenzwerte
  - GameService-Verhalten bei bereits geloestem Puzzle
  - Baukasten-Ressourcen, Tutorial, Neustart, Drag, Undo, Wasserfluss und alle 100 Level

## Arbeitsregeln fuer Aenderungen
- Keine unbeabsichtigten Aenderungen ausserhalb dieses iOS-Projekts.
- Vor groesseren Refactorings immer erst `xcodebuild test` laufen lassen.
- Bei UI-Flows immer Ruecknavigation pruefen (Startmenu <-> Mode <-> Level/JustPlay).
- Unlocking-Regel beibehalten: freigeschaltet = geloest + 1.

## Offene Schwerpunkte (naechste sinnvolle Schritte)
- Ton und Haptik auf einem echten Gerät prüfen
- Release-Haertung (Dev-Flags, Info.plist-Aufraeumen, Signing/Versionierung)
