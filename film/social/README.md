# SOPA · Social Media

[Posttexte](../SOPA-Social) · [Vorschau](../overview.jpg)

Nach dem [Hauptfilm](../release/README.md) lassen sich mit `./make.sh` alle fünf Filme, Cover, die Kontaktübersicht und das Paket erneut erstellen. Die Textvorlagen liegen direkt im Ausgabeordner. Die Umgebung entspricht Phase 3 mit Blender, FFmpeg und dem Python-Environment in ../intro/build/venv.

- camera.py übernimmt die vorhandenen 3D-Objekte und Bewegungen aus release. Kamera, Geräte, Hintergrundelemente und Sterne werden für das hohe Bild neu positioniert. Die Ausgangsbilder unter build/cg haben 1440 × 1920 Pixel. Der horizontale Schnitt verwendet die 4K-Bilder der Phase 3 aus build/edit und build/cg des dortigen Verzeichnisses.
- Für einzelne 3D-Änderungen gibt es `FORCE=1 ./render.sh opening`. Der reguläre Render überspringt vorhandene Dateien. Die weiteren Szenen heißen levels, daily, styles, blitz und end.
- edit.py definiert die fünf Zeitachsen, Bildausschnitte, Titel und Übergänge. Jede Zeitangabe bezieht sich auf den 48-Sekunden-Film. Die Fassungen mit unterschiedlichen Bildformaten setzen Titel direkt im jeweils sichtbaren Bereich.
- sound.py schneidet die originale Stereomischung auf den Takt. Kurze Überblendungen halten die Anschläge an ihrem Platz.
- encode.py exportiert H.264 und AAC mit Faststart. check.py prüft Maße, Dauer, Bildzahl, Abspielbarkeit, Lautheit und auffällige Stand- oder Schwarzbilder. package.py baut die Übersicht und prüft das Archiv.
