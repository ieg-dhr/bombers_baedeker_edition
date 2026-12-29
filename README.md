# The Bomber's Baedeker: Online-Edition (Prototyp)

Diese Website zeigt „The Bomber's Baedeker. Guide to the Economic Importance of German Towns and Cities“ (2. Ausgabe, 1944) als Scan und Transkription nebeneinander. Dazu kommen Volltextsuche, Firmenseiten, Karten und die beiden Karten des Drucks. Die Oberfläche gibt es auf [Deutsch](https://ieg-dhr.github.io/bombers_baedeker_edition/) und [Englisch](https://ieg-dhr.github.io/bombers_baedeker_edition/en/).

Die Edition entsteht aus der TEI-Datei in [ieg-dhr/bombers_baedeker](https://github.com/ieg-dhr/bombers_baedeker), zurzeit aus Version v4 ([10.5281/zenodo.25542120](https://doi.org/10.5281/zenodo.25542120), Tag `v4`). Der Text wird nur dort gepflegt. Hier liegen das Firmenregister, die Normdaten, die Scans und der Code der Website.

## Aufbau

| Pfad | Inhalt |
| --- | --- |
| `register/listorg.xml` | Firmenregister, von Hand gepflegt |
| `register/normdaten_orte.json` | GND, Wikidata und GeoNames zu Orten |
| `register/heutige_namen.json` | heutige Namen der Orte, wo sie vom Druck abweichen |
| `register/texte.xml` | alle Texte der Oberfläche, deutsch und englisch |
| `register/ueber.xml`, `register/ueber_en.xml` | Text der Seite „Über die Edition“ in beiden Sprachen |
| `register/impressum.xml`, `register/datenschutz.xml` | Impressum und Datenschutzerklärung, englisch jeweils in der Datei mit `_en` |
| `register/karten/grundlage.json` | Küsten, Flüsse und Seen für die Karten |
| `register/karten/druck.json` | Verknüpfung der beiden Karten des Drucks mit den Orten |
| `html/scans/` | Scans und Karten des Drucks, benannt nach der Bildnummer der UB Mainz |
| `pyscripts/` | zerlegt die TEI-Datei, berechnet Karten, baut den Suchindex, erzeugt die Scans. `check_site.py` prüft am Ende die fertige Website und bricht bei Fehlern ab, dann wird nichts veröffentlicht |
| `xslt/` | macht aus TEI die HTML-Seiten |
| `html/css`, `html/js` | Gestaltung und Bedienung |

`data/`, `html/tei/` und die HTML-Seiten entstehen beim Bauen und gehören nicht ins Repository.

## Druck und Ergänzungen

Auf der ganzen Website gilt: Schwarz und mit Serifen (Besley) ist nur der Wortlaut des Drucks, wie ihn die Scans zeigen. Alles andere ist Ergänzung der Edition und steht in Blau und ohne Serifen (Atkinson). Der Unterschied in der Schrift bleibt auch bei Farbsehschwäche und im Schwarz-Weiß-Druck erkennbar. Blau und Atkinson sind die Grundeinstellung in `html/css/stil.css`. Schwarz werden nur die Druckseiten (Klasse `text`) und Stellen mit der Klasse `quelle`. In `register/ueber.xml` zeichnet `<quote>` solche Stellen aus. Wer neuen Text ergänzt, muss nichts tun, er ist von selbst blau.

`check_site.py` prüft das in beide Richtungen: Schwarzer Text muss wörtlich in der TEI-Datei oder auf den beiden Karten stehen, und auf den Druckseiten muss der ganze Text der Quelle schwarz sein. Außerdem muss jede Seite den Hinweis auf den Prototyp tragen (`prototyp` in `register/texte.xml`).

Ergänzungen und Berichtigungen der Edition (in der TEI-Datei `resp="#DHLab"`) folgen in Blau und in eckigen Klammern. In Listen, Karte und Suche stehen Namen, Regionen und Prioritäten in der ergänzten Form, ebenfalls mit Klammern; die Suche findet auch die Form des Drucks. `check_site.py` vergleicht Regionen und Prioritäten mit der TEI-Datei.

| TEI | Ortsseite |
| --- | --- |
| `choice` mit `orig` und `reg` | `" " " [Focke Wulf G.m.b.H.] Hastedt` |
| `choice` mit `sic` und `corr` | `Ashaffenburg [Aschaffenburg]` |
| `supplied` | `[Reinickendorf West Waldstr.]`, Priorität `[2]` statt `(2)`, auch in Suche, Zielkarte und Firmenregister |
| `[xxx]` und `[X]` im Text | blau: Zeichen der Edition für eine Lücke im Blatt und für ein Fußnotenzeichen |
| `choice` mit `sic` und leerem `corr` | `[im Druck doppelt]` hinter dem Text, den der Druck versehentlich zweimal hat |
| `region` mit `orig` und `reg` | wie im Druck, auch in der Ortsliste; nur der Filter der Suche nutzt `reg` |
| `corr` mit `cert="medium"` bei Koordinaten | Hinweis, dass die Berichtigung nicht sicher ist |
| `note type="editorial"` | „Anmerkung der Edition“ unter dem Ortskopf |
| `label/@n` mit `orig` und `reg` | Überschrift wie im Druck, einheitliche Bezeichnung als Tooltip |

### Heutige Ortsnamen

Der Name des Drucks bleibt überall stehen. Der heutige Name ist Zutat der Edition und erscheint nur zusätzlich, blau und in eckigen Klammern: `Breslau [Wrocław]`. `check_site.py` prüft das auf jeder Ortsseite und in der Ortsliste.

`register/heutige_namen.json` enthält je Ort eine Zeile, Schlüssel ist die ID aus der TEI-Datei:

```json
"insterburg": {"name": "Tschernjachowsk", "en": "Chernyakhovsk", "wikidata": "Q5655"}
```

`en` steht nur da, wenn der Name auf Englisch anders lautet. `"schreibfehler": true` steht bei Orten, deren Name im Druck falsch geschrieben ist. Dort heißt der Zusatz `Glausig [richtig: Glauzig]`. Aufgenommen sind Orte, die heute anders heißen oder anders geschrieben werden. Bei Stadtteilen steht die Stadt in runden Klammern. Orte, die nur eingemeindet wurden und ihren Namen behalten haben, fehlen. Die Zuordnungen sind mit Wikidata abgeglichen (Name und Lage) und vom Editor bestätigt.

### TEI-Auszüge

`prepare.py` schreibt für jeden Ort, das Vorwort und das Register eine Datei nach `html/tei/`. Sie enthält den vollständigen Header der Quelle, einen Hinweis auf den Auszug und den unveränderten Text. Ergänzungen der Website, etwa heutige Namen, stehen nicht darin.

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
- `eigentum`: Die Quelle nennt die Firma als Eigentümerin oder Miteigentümerin. Hierher gehören auch Kraftwerke, Häfen und Zechen der Firma, Tochterfirmen und Werke unter eigenem Namen.
- `erwaehnung`: Die Firma kommt nur im Text vor, etwa als Abnehmerin.

Steht die Zuordnung nicht im Eintrag selbst, sondern in einem Nachbareintrag, nennt `@corresp` am `<ptr>` diesen Eintrag. Die Firmenseite zitiert dann von dort und sagt das dazu.

Fasst ein `<org>` mehrere Firmen zusammen, nennt `@n` am `<idno>`, zu welcher die Nummer gehört, wie bei Siemens.

`cert="medium"` kennzeichnet Vorschläge, die noch niemand bestätigt hat. Die Website weist darauf hin. Nach der Prüfung auf `cert="high"` setzen.

## Neue Version der TEI-Datei

1. In `shellscripts/tei.sha256` eine Zeile mit SHA-256-Prüfsumme und Tag ergänzen (`shasum -a 256 bombers_baedeker.xml`). Ohne passende Prüfsumme bricht `fetch_data.sh` ab. Für einen Test mit einem anderen Stand auf dem eigenen Rechner: `TEI_UNGEPRUEFT=1 TEI_STAND=main ./shellscripts/fetch_data.sh`.
2. Den Tag in `shellscripts/fetch_data.sh` und `.github/workflows/build.yml` ändern.
3. DOI und Version in `xslt/partials/rahmen.xsl`, `register/ueber.xml`, `register/ueber_en.xml`, `register/impressum.xml`, `register/impressum_en.xml` und oben in dieser Datei ändern.

## Fremde Bibliotheken

Dependabot meldet neue Versionen der Python-Pakete und der GitHub Actions. Leaflet, OpenSeadragon (`html/vendor/`) und Saxon (`saxon/`) liegen als Dateien im Repository und werden nicht überwacht. Einmal im Jahr von Hand prüfen, ob es neue Versionen oder Sicherheitsmeldungen gibt, zum Beispiel auf [osv.dev](https://osv.dev/).

Eine Content Security Policy in `xslt/partials/rahmen.xsl` erlaubt nur Dateien von der eigenen Adresse. Wer etwas von einem fremden Server einbinden will, muss sie anpassen, ebenso die Datenschutzerklärung.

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

Herausgeber: Thorsten Wübbena, Leibniz-Institut für Europäische Geschichte (IEG), Mainz
