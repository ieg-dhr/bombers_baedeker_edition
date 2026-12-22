# /// script
# requires-python = ">=3.12"
# dependencies = ["pillow>=11"]
# ///
"""Erzeugt die Webfassungen der Scans aus den TIFF-Dateien der UB Mainz.

Aufruf:  uv run pyscripts/make_scans.py /Pfad/zu/den/TIFFs

Die TIFF-Dateien heißen <laufende Nummer>_<Bildnummer>.tif. Die Bildnummer steht in der
TEI-Datei am Ende von pb/@facs. Für jede Seite der TEI-Datei entstehen:

  html/scans/<Bildnummer>.webp        1200 Pixel breit, für die Parallelansicht
  html/scans/zoom/<Bildnummer>.webp   2400 Pixel breit, für den Zoom

Dazu kommen die beiden Karten des Drucks als Kacheln: html/scans/karten/<Name>/<Stufe>/<x>_<y>.webp

Vorhandene Dateien bleiben unberührt. Eine Zahl als zweites Argument begrenzt die Laufzeit in
Sekunden, der nächste Aufruf macht dann weiter. Das Skript läuft nur auf dem eigenen Rechner, nicht beim
Bauen der Website: Die TIFF-Dateien (rund 50 GB) gehören nicht ins Repository.
"""
import io
import json
import re
import sys
import time
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from PIL import Image, ImageCms

ROOT = Path(__file__).resolve().parent.parent
ZIEL = ROOT / "html/scans"
QUELLE = ROOT / "data/quelle/bombers_baedeker.xml"
BREITEN = {"": 1200, "zoom": 2400}
GUETE = 75
KACHEL = 512
Image.MAX_IMAGE_PIXELS = None


def lade(pfad):
    """Öffnet eine TIFF-Datei und rechnet die Farben von Adobe RGB nach sRGB um."""
    bild = Image.open(pfad)
    profil = bild.info.get("icc_profile")
    if profil:
        bild = ImageCms.profileToProfile(bild, ImageCms.ImageCmsProfile(io.BytesIO(profil)),
                                         ImageCms.createProfile("sRGB"), outputMode="RGB")
        bild.info.pop("icc_profile", None)
    return bild.convert("RGB")


def speichere(bild, ziel):
    ziel.parent.mkdir(parents=True, exist_ok=True)
    puffer = io.BytesIO()
    bild.save(puffer, "WEBP", quality=GUETE, method=4)
    ziel.write_bytes(puffer.getvalue())


def seite(auftrag):
    pfad, nummer = auftrag
    offen = {o: b for o, b in BREITEN.items() if not (ZIEL / o / f"{nummer}.webp").exists()}
    if offen:
        bild = lade(pfad)
        for ordner, breite in offen.items():
            klein = bild.resize((breite, round(bild.height * breite / bild.width)), Image.LANCZOS)
            speichere(klein, ZIEL / ordner / f"{nummer}.webp")
    return nummer


def karte(name, pfad):
    """Zerlegt eine Karte in Kacheln. Stufe 0 ist die kleinste, die höchste zeigt das Original."""
    ordner = ZIEL / "karten" / name
    if (ordner / "karte.json").exists():
        return
    bild = lade(pfad)
    stufen = 0
    while max(bild.size) > KACHEL * 2 ** stufen:
        stufen += 1
    for stufe in range(stufen + 1):
        teiler = 2 ** (stufen - stufe)
        # Auf ganze Bildpunkte aufrunden, damit alle Stufen übereinanderliegen
        breite, hoehe = -(-bild.width // teiler), -(-bild.height // teiler)
        klein = bild if teiler == 1 else bild.resize((breite, hoehe), Image.LANCZOS, box=(0, 0, min(bild.width, breite * teiler), min(bild.height, hoehe * teiler)))
        for y in range(0, klein.height, KACHEL):
            for x in range(0, klein.width, KACHEL):
                kachel = Image.new("RGB", (KACHEL, KACHEL), "#e9ebe4")
                kachel.paste(klein.crop((x, y, min(x + KACHEL, klein.width), min(y + KACHEL, klein.height))), (0, 0))
                speichere(kachel, ordner / str(stufe) / f"{x // KACHEL}_{y // KACHEL}.webp")
    (ordner / "karte.json").write_text(json.dumps({"breite": bild.width, "hoehe": bild.height, "stufen": stufen, "kachel": KACHEL}))


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    tiffs = {m[1]: p for p in sorted(Path(sys.argv[1]).rglob("*.tif")) if (m := re.fullmatch(r"\d+_(\d+)\.tif", p.name))}
    text = QUELLE.read_text(encoding="utf-8")
    seiten = sorted(set(re.findall(r"<pb\b[^>]*pageview/(\d+)", text)))
    fehlt = [n for n in seiten if n not in tiffs]
    if fehlt:
        raise SystemExit(f"Keine TIFF-Datei für: {', '.join(fehlt)}")

    for name, nummer in json.loads((ROOT / "register/karten/druck.json").read_text(encoding="utf-8"))["bilder"].items():
        karte(name, tiffs[nummer])

    offen = [(tiffs[n], n) for n in seiten if not all((ZIEL / o / f"{n}.webp").exists() for o in BREITEN)]
    print(f"{len(seiten)} Seiten, davon {len(offen)} zu erzeugen", flush=True)
    grenze = time.time() + float(sys.argv[2]) if len(sys.argv) > 2 else None  # höchstens so viele Sekunden
    with ProcessPoolExecutor() as arbeiter:
        for anfang in range(0, len(offen), 16):
            if grenze and time.time() > grenze:
                break
            list(arbeiter.map(seite, offen[anfang:anfang + 16]))
    fertig = sum(all((ZIEL / o / f"{n}.webp").exists() for o in BREITEN) for n in seiten)
    print(f"{fertig} von {len(seiten)} Seiten fertig")


if __name__ == "__main__":
    main()
