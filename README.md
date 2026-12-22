# The Bomber's Baedeker: Online-Edition (Prototyp)

Diese Website zeigt „The Bomber's Baedeker. Guide to the Economic Importance of German Towns and Cities“ (2. Ausgabe, 1944) als Scan und Transkription nebeneinander. Dazu kommen Volltextsuche, Firmenseiten, Karten und die beiden Karten des Drucks. Die Oberfläche gibt es auf [Deutsch](https://ieg-dhr.github.io/bombers_baedeker_edition/) und [Englisch](https://ieg-dhr.github.io/bombers_baedeker_edition/en/).

Die Edition entsteht aus der TEI-Datei in [ieg-dhr/bombers_baedeker](https://github.com/ieg-dhr/bombers_baedeker), zurzeit aus Version v4 ([10.5281/zenodo.25542120](https://doi.org/10.5281/zenodo.25542120), Tag `v4`). Der Text wird nur dort gepflegt. Hier liegen das Firmenregister, die Normdaten, die Scans und der Code der Website.

## Veröffentlichen

1. In den Einstellungen des Repositorys unter *Pages* als Quelle *GitHub Actions* wählen.
2. Auf `main` pushen. Der Workflow holt die TEI-Datei, baut die Seiten und veröffentlicht sie.

Um einen anderen Stand der TEI-Datei zu verwenden, den Workflow von Hand starten und Tag oder Commit angeben. Dauerhaft steht der Stand in `.github/workflows/build.yml` und `shellscripts/fetch_data.sh`. DOI und Versionsnummer für die Website stehen in `xslt/partials/rahmen.xsl`, `register/ueber.xml` und `register/ueber_en.xml`.

## Auf dem eigenen Rechner bauen

Nötig sind Java, [Ant](https://ant.apache.org/) und [uv](https://docs.astral.sh/uv/).

```bash
uv run ./shellscripts/build.sh
python3 -m http.server --directory html
```

Danach ist die Website unter <http://localhost:8000> zu sehen. `build.sh` lädt die TEI-Datei nur, wenn sie fehlt; `fetch_data.sh` holt sie neu.

## Aufbau

| Pfad | Inhalt |
| --- | --- |
| `register/listorg.xml` | Firmenregister, von Hand gepflegt |
| `register/normdaten_orte.json` | GND, Wikidata und GeoNames zu Orten |
| `register/texte.xml` | alle Texte der Oberfläche, deutsch und englisch |
| `register/ueber.xml`, `register/ueber_en.xml` | Text der Seite „Über die Edition“ in beiden Sprachen |
| `register/karten/grundlage.json` | Küsten, Flüsse und Seen für die Karten |
| `register/karten/druck.json` | Verknüpfung der beiden Karten des Drucks mit den Orten |
| `html/scans/` | Scans und Karten des Drucks, benannt nach der Bildnummer der UB Mainz |
| `pyscripts/` | zerlegt die TEI-Datei, berechnet Karten, baut den Suchindex, erzeugt die Scans |
| `xslt/` | macht aus TEI die HTML-Seiten |
| `html/css`, `html/js` | Gestaltung und Bedienung |

`data/` und die HTML-Seiten entstehen beim Bauen und gehören nicht ins Repository.

## Zwei Sprachen

Beim Bauen entsteht jede Seite zweimal: deutsch in `html/`, englisch unter demselben Dateinamen in `html/en/`. Aus `ort-kassel.html#kassel.10` wird also `en/ort-kassel.html#kassel.10`. Scans, Karten, Skripte und Suchindex gibt es nur einmal. Der Text der Quelle ist englisch und in beiden Fassungen derselbe.

Texte ändern oder ergänzen:

- `register/texte.xml`: Jeder Text hat eine Kennung und die Fassungen `de` und `en`. `{1}`, `{2}` und `<w n="1"/>` sind Platzhalter für Zahlen, Namen und Links und müssen in beiden Sprachen vorkommen. Texte, die ein Skript braucht, nennen es in `js`. Fehlt eine Fassung, bricht der Bau mit einer Meldung ab.
- `register/ueber.xml` und `register/ueber_en.xml`: Änderungen in beiden Dateien vornehmen.
- `register/listorg.xml`: Hinweise zu Firmen stehen als `note type="hinweis"` je einmal mit `xml:lang="de"` und `xml:lang="en"`.

## Druck und Ergänzungen

Die Ortsseiten zeigen den Wortlaut des Drucks in Schwarz. Ergänzungen und Berichtigungen des DH Lab (`resp="#DHLab"`) folgen in Blau und in eckigen Klammern. In Listen, Karte und Suche stehen die Namen in der ergänzten Form, ebenfalls mit Klammern; die Suche findet auch die Form des Drucks.

| TEI | Ortsseite |
| --- | --- |
| `choice` mit `orig` und `reg` | `" " " [Focke Wulf G.m.b.H.] Hastedt` |
| `choice` mit `sic` und `corr` | `Ashaffenburg [Aschaffenburg]` |
| `supplied` | `[Reinickendorf West Waldstr.]`, Priorität `[2]` statt `(2)` |
| `choice` mit `sic` und leerem `corr` | `[im Druck doppelt]` hinter dem Text, den der Druck versehentlich zweimal hat |
| `region` mit `orig` und `reg` | wie im Druck, in Listen und Suche einheitlich |
| `note type="editorial"` | „Anmerkung des DH Lab“ unter dem Ortskopf |
| `label/@n` mit `orig` und `reg` | Überschrift wie im Druck, einheitliche Bezeichnung als Tooltip |

## Scans

Maßgeblich ist das Digitalisat der Universitätsbibliothek Mainz ([Gutenberg Capture](https://gutenberg-capture.ub.uni-mainz.de/histbuch/content/titleinfo/452051), im Katalog als gemeinfrei geführt). Jede Seite der Website verlinkt das zugehörige Bild dort.

| Pfad | Inhalt | Größe |
| --- | --- | --- |
| `html/scans/<Nummer>.webp` | alle 842 Seiten, 1200 Pixel breit, für die Parallelansicht | 108 MB |
| `html/scans/zoom/<Nummer>.webp` | alle 842 Seiten, 2400 Pixel breit, für den Zoom | 489 MB |
| `html/scans/karten/` | die beiden Karten des Drucks als Kacheln in voller Auflösung | 15 MB |

Die Nummer ist die Bildnummer der UB Mainz. Sie steht in der TEI-Datei am Ende von `pb/@facs`, etwa `454521` für Seite 381. GitHub Pages erlaubt höchstens 1 GB für die ganze Website.

Erzeugt werden die Dateien aus den TIFF-Dateien der UB Mainz (400 dpi, rund 50 GB). Diese gehören nicht ins Repository. Das Skript läuft nur auf dem eigenen Rechner und überspringt, was schon da ist:

```bash
./shellscripts/fetch_data.sh
uv run pyscripts/make_scans.py /Pfad/zu/den/TIFFs
```

Neu erzeugte Bilder vergrößern die Git-Historie dauerhaft. Deshalb nur einzelne Dateien löschen und neu erzeugen, wenn es nötig ist.

## Karten von 1944

`register/karten/druck.json` verknüpft die beiden Karten des Drucks mit den Orten:

- `staedte/gradnetz`: Schnittpunkte des gedruckten Gradnetzes als Länge, Breite, x und y (Bildpunkte des Originals). Daraus berechnet `make_maps.py` die Lage der Orte.
- `staedte/namen`: gedruckte Ortsnamen als Mittelpunkt (x, y), Breite, Höhe und Drehung in Grad. Fehlt ein Ort hier, zeigt die Karte einen Kreis nach den Koordinaten des Handbuchs.
- `ruhr`: Stadtflächen und Namen auf der Ruhrkarte.

## Firmen ergänzen

Jede Firma ist ein `<org>` in `register/listorg.xml`. Die Verweise zeigen auf Einträge und sind in drei Gruppen geordnet:

- `standort`: Der Eintrag beschreibt einen Betrieb der Firma.
- `eigentum`: Die Quelle nennt die Firma als Eigentümerin.
- `erwaehnung`: Die Firma kommt nur im Text vor, etwa als Abnehmerin.

`cert="medium"` kennzeichnet Vorschläge, die noch niemand bestätigt hat. Die Website weist darauf hin. Nach der Prüfung auf `cert="high"` setzen.

## IDs der Einträge

Die IDs kommen aus der TEI-Datei (`xml:id`, ab Version v3), zum Beispiel `kassel.10`. Sie bleiben unverändert, deshalb gelten auch die Adressen der Website und die Verweise im Firmenregister dauerhaft. Mit älteren Versionen der TEI-Datei lässt sich die Website nicht mehr bauen.

## Lizenzen

- Code: [GPL-3.0](LICENSE)
- Daten und Texte (`register/`, erzeugte Seiten): [CC BY-SA 4.0](LICENSE-DATA)
- Scans: gemeinfrei, Universitätsbibliothek Mainz, [Gutenberg Capture](https://gutenberg-capture.ub.uni-mainz.de/)
- Kartengrundlage: gemeinfrei, [Natural Earth](https://www.naturalearthdata.com/)

Übernommen und unter eigener Lizenz:

- [dse-static-cookiecutter](https://github.com/acdh-oeaw/dse-static-cookiecutter), Grundgerüst des Projekts: MIT, siehe `lizenzen/`
- Saxon-HE 9.9: MPL 2.0, siehe `saxon/notices/`
- Leaflet: BSD-2-Clause, OpenSeadragon: BSD-3-Clause, jeweils in `html/vendor/`
- Schriften Besley und Atkinson Hyperlegible Next: OFL 1.1, siehe `html/schriften/`
- Die Suche verwendet [Pagefind](https://pagefind.app/) (MIT).

DH Lab, Leibniz-Institut für Europäische Geschichte (IEG), Mainz
