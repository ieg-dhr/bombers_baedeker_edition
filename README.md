# The Bomber's Baedeker: Online-Edition (Prototyp)

Diese Website zeigt „The Bomber's Baedeker. Guide to the Economic Importance of German Towns and Cities“ (2. Ausgabe, 1944) als Scan und Transkription nebeneinander. Dazu kommen Volltextsuche, Firmenseiten und Karten.

Die Edition entsteht aus der TEI-Datei in [ieg-dhr/bombers_baedeker](https://github.com/ieg-dhr/bombers_baedeker), zurzeit aus Version v3 ([10.5281/zenodo.25521563](https://doi.org/10.5281/zenodo.25521563), Tag `v3`). Der Text wird nur dort gepflegt. Hier liegen das Firmenregister, die Normdaten, die Scans und der Code der Website.

## Veröffentlichen

1. In den Einstellungen des Repositorys unter *Pages* als Quelle *GitHub Actions* wählen.
2. Auf `main` pushen. Der Workflow holt die TEI-Datei, baut die Seiten und veröffentlicht sie.

Um einen anderen Stand der TEI-Datei zu verwenden, den Workflow von Hand starten und Tag oder Commit angeben. Dauerhaft steht der Stand in `.github/workflows/build.yml` und `shellscripts/fetch_data.sh`. DOI und Versionsnummer für die Website stehen in `xslt/partials/rahmen.xsl` und `register/ueber.xml`.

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
| `register/ueber.xml` | Text der Seite „Über die Edition“ |
| `register/karten/grundlage.json` | Küsten, Flüsse und Seen für die Karten |
| `html/scans/` | Scans, benannt nach der Bildnummer der UB Mainz |
| `pyscripts/` | zerlegt die TEI-Datei, berechnet Karten, baut den Suchindex |
| `xslt/` | macht aus TEI die HTML-Seiten |
| `html/css`, `html/js` | Gestaltung und Bedienung |

`data/` und die HTML-Seiten entstehen beim Bauen und gehören nicht ins Repository.

## Druck und Ergänzungen

Die Ortsseiten zeigen den Wortlaut des Drucks in Schwarz. Ergänzungen und Berichtigungen des DH Lab (`resp="#DHLab"`) folgen in Blau und in eckigen Klammern. In Listen, Karte und Suche stehen die Namen in der ergänzten Form, ebenfalls mit Klammern; die Suche findet auch die Form des Drucks.

| TEI | Ortsseite |
| --- | --- |
| `choice` mit `orig` und `reg` | `" " " [Focke Wulf G.m.b.H.] Hastedt` |
| `choice` mit `sic` und `corr` | `Ashaffenburg [Aschaffenburg]` |
| `supplied` | `[Reinickendorf West Waldstr.]`, Priorität `[2]` statt `(2)` |
| `label/@n` mit `orig` und `reg` | Überschrift wie im Druck, einheitliche Bezeichnung als Tooltip |

## Scans ergänzen

Das Bild als `html/scans/<Nummer>.jpg` ablegen. Die Nummer steht in der TEI-Datei am Ende von `pb/@facs`, etwa `454521` für Seite 381. Mehr ist nicht nötig. Vorhanden sind 34 Seiten mit 1200 Pixeln Breite. Alle 842 Seiten wären in dieser Größe etwa 210 MB groß; GitHub Pages erlaubt 1 GB.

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
