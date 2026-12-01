# See-Bilder erzeugen

Die 58 Abbildungen des See-Katalogs (`see_frage_NNN.svg` im Asset-Katalog) werden mit diesen beiden
Skripten gezeichnet:

- `see_ships.py`: Fahrzeuge mit Lichtern und Signalkörpern (Fragen 91–154)
- `see_signs.py`: Schallsignale, Tafel- und Sichtzeichen, Tonnen, Feuer, Wetterkarten und Flaggen

Zahlen und Wörter werden mit fontTools aus DejaVu Sans in Pfade umgewandelt, die SVGs enthalten
also keinen Text. Die Schrift wird in `/usr/share/fonts/truetype/dejavu` gesucht; ein anderer Ordner
lässt sich mit der Umgebungsvariable `DEJAVU_DIR` angeben.

```bash
pip install fonttools
python3 tools/see_images/see_ships.py /tmp/see_svg
python3 tools/see_images/see_signs.py /tmp/see_svg
for f in /tmp/see_svg/see_frage_*.svg; do n=$(basename "$f" .svg); cp "$f" "BoatLicence/Resources/Assets.xcassets/$n.imageset/$n.svg"; done
```
