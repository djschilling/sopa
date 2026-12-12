# SOPA – The Next Move

Der Export erzeugt `../SOPA-Release-4K.mp4`, `../SOPA-Release-HD.mp4` und `build/score.wav`.

Beide Filme dauern 48 Sekunden und enthalten 1.440 Bilder, acht Kapitel und dieselbe Stereospur. Die Ausgabe verwendet H.264, Rec. 709 und AAC mit 48 kHz. Die 3D-Szenen entstehen in 3840 × 2160 bei 30 fps. Die eingebetteten App-Aufnahmen behalten ihre jeweilige Quellauflösung.

## Szenen

| Zeit | Kapitel | Inhalt |
| --- | --- | --- |
| 00–05 | The Beginning | Die Android-Grafik von 2014 geht entlang einer leuchtenden Rohrkante in das heutige Spielbrett über. |
| 05–11 | Meet SOPA | Ein Wisch löst Level 1. Das Wasser zeigt den vollständigen Weg. |
| 11–18 | 100 Levels | Die Kamera fährt über 100 Level mit bis zu 300 Sternen. |
| 18–25 | Daily Puzzle | Der Kalender zählt bis zum 12. Dezember. iPhone, Browser und Android zeigen das Tagesrätsel 346 in verschiedenen Spielständen. |
| 25–32 | SOPA Blitz | Eine beschleunigte Spielaufnahme zeigt Zeitbonus und Dreierkombo. |
| 32–39 | Six Designs | Dieselbe Partie wechselt beim Schnitt zwischen sechs Designs. Die App lässt den Spieler selbst ein Design wählen. |
| 39–44 | The Final Move | Der sechste Zug löst Level 100. Die Kamera folgt dem Wasser bis zum Ziel. |
| 44–48 | SOPA | Logo, beide Geräte und sopaapp.com bleiben zum Lesen stehen. |

## Sprachfassung und Quellen

Die englische Browseraufnahme liegt in [assets/web.png](assets/web.png). Die sichtbaren Texte der Website wurden für die Filmaufnahme auf Englisch gesetzt. Das Datum ist für den Film auf den 12. Dezember 2026 festgelegt. Die veröffentlichte Website und die App bleiben unverändert. Die Dateien in assets enthalten auch die historischen Spielgrafiken und die bereits vorhandenen englischen Screenshots aus SOPA-Modi.png und google-play/Phone. Die Blitz-Sequenz stammt aus assets/Blitz.mp4.

Die Level und Lösungen kommen aus 1.lv, 100.lv und hints.json des SOPA-Projekts. Blender erzeugt die 3D-Szenen. Die Titel und die farbigen Übergänge stehen in titles.py. music.py verbindet die vorhandene Introspur mit der eigens synthetisierten Musik und den Spielgeräuschen.

## Export wiederholen

Im Ordner dieser Datei startet `./make.sh` den Ablauf. Benötigt werden die SOPA-Projektstruktur, Blender 5.2 mit Metal, FFmpeg mit FFprobe und die Python-Pakete aus ../intro/requirements.txt. Das Skript richtet die Python-Umgebung bei Bedarf ein.

- Nach einer Änderung an assets/web.png erstellt `../intro/build/venv/bin/python texture.py` den Browserrahmen neu.
- Bereits gerenderte Bilder in build/new und build/cg werden wiederverwendet. Mit `FORCE=1 ./run.sh daily` lässt sich eine Szene ersetzen. Weitere Szenen heißen shot, opening, levels, blitz, styles und end. Nach Änderungen an shot auch `../intro/build/venv/bin/python composite.py` ausführen.
- `./visual.sh` berechnet die Titel, kodiert die Szenen und verbindet sie in Schnittreihenfolge.
- `./mix.sh` mischt den Ton und schreibt beide MP4-Dateien mit englischen Kapiteln.
- `../intro/build/venv/bin/python check.py` prüft die Lösungen von Level 1 und 100 sowie Auflösung, Bildzahl, Dauer, Titel, Kapitel, Ton und vollständige Dekodierung beider Dateien.
