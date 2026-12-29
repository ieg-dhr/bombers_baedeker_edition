"""Prüft die fertige Website in html/. Bei Fehlern endet das Skript mit Code 1.

Läuft am Ende von shellscripts/build.sh. Auf GitHub bricht der Workflow dann ab,
und die bisherige Fassung der Website bleibt online.

Geprüft werden: Vollständigkeit beider Sprachen, interne Links und Sprungziele,
der Wortlaut der Quelle auf den Ortsseiten, im Vorwort und im Register, die Farben (Schwarz nur für
den Wortlaut der Quelle, sonst Blau), der Hinweis auf den Prototyp, die Kennzeichnung
der heutigen Ortsnamen, Regionen und Prioritäten, TEI-Auszüge, Scans, Zitierhinweise, Texte der Oberfläche und die
Größe der Website.
"""

import base64
import hashlib
import json
import re
import sys
from pathlib import Path
from urllib.parse import unquote

from lxml import etree, html

ROOT = Path(__file__).resolve().parent.parent
HTML = ROOT / "html"
T = "{http://www.tei-c.org/ns/1.0}"
XID = "{http://www.w3.org/XML/1998/namespace}id"
FEST = {"index", "orte", "firmen", "karte", "druckkarten", "london", "suche", "ueber", "vorwort", "register", "weitere-seiten", "impressum", "datenschutz"}
GRENZE = 950_000_000  # GitHub Pages erlaubt 1 GB
fehler = []


def melde(art, was):
    fehler.append((art, was))


def ohne_leer(s):
    return re.sub(r"[\s\u00ad]+", "", s)


def lade_seiten():
    aus = {}
    for sprache, ordner in (("de", HTML), ("en", HTML / "en")):
        for pfad in sorted(ordner.glob("*.html")):
            aus[pfad.resolve()] = (sprache, html.parse(str(pfad), html.HTMLParser(encoding="utf-8")).getroot())
    return aus


def vollstaendig(seiten, orte):
    firmen = {o.get(XID) for o in etree.parse(str(ROOT / "register/listorg.xml")).iter(T + "org")}
    soll = FEST | firmen | {f"ort-{o['id']}" for o in orte}
    for sprache, zusatz in (("de", {"404"}), ("en", set())):
        ist = {p.stem for p, (s, _) in seiten.items() if s == sprache}
        for name in sorted((soll | zusatz) ^ ist):
            melde("Seite fehlt oder ist überzählig", f"{sprache}: {name}.html")
    eintraege = sum(len(o["eintraege"]) for o in orte)
    for sprache in ("de", "en"):
        n = sum(len(d.xpath("//article[@id]")) for s, d in seiten.values() if s == sprache)
        if n != eintraege:
            melde("Zahl der Einträge", f"{sprache}: {n} statt {eintraege}")
    for name in ("daten/orte.json", "daten/druckkarten.json", "daten/woerter.json", "daten/heute.json", "vendor/openseadragon-6.1.1/openseadragon.min.js", "tei/vorwort.xml", "tei/register.xml", "karten/basis.svg", "karten/grundlage.json", "pagefind/pagefind.js", "images/vorschau.png"):
        if not (HTML / name).is_file() or not (HTML / name).stat().st_size:
            melde("Datei fehlt oder ist leer", name)


def kartenpunkte(seiten):
    """Liegt jeder Punkt der Firmenkarten im gezeigten Ausschnitt?"""
    for pfad, (_, d) in seiten.items():
        if not pfad.stem.startswith("firm"):
            continue
        for svg in d.xpath("//svg[contains(@class, 'punktkarte')]"):
            x, y, b, h = map(float, re.split(r"[\s,]+", (svg.get("viewbox") or svg.get("viewBox")).strip()))
            for a in svg.xpath(".//g[@class='punkte']/a"):
                k = a.find("circle")
                if not (x < float(k.get("cx")) < x + b and y < float(k.get("cy")) < y + h):
                    melde("Punkt außerhalb der Karte", f"{pfad.relative_to(HTML.resolve()).as_posix()}: {a.get('href')}")


def rahmen(seiten, website):
    for pfad, (sprache, d) in seiten.items():
        name = pfad.relative_to(HTML.resolve()).as_posix()
        roh = pfad.read_text(encoding="utf-8")
        if d.get("lang") != sprache:
            melde("Sprachangabe", name)
        if len(d.findall(".//h1")) != 1:
            melde("Nicht genau eine Hauptüberschrift", name)
        if re.search(r"\{\d\}", re.sub(r"<script.*?</script>", "", roh, flags=re.S)):
            melde("Platzhalter nicht ersetzt", name)
        ids = [e.get("id") for e in d.iter() if isinstance(e.tag, str) and e.get("id")]
        for doppelt in {i for i in ids if ids.count(i) > 1} if len(ids) != len(set(ids)) else ():
            melde("Kennung doppelt", f"{name}: {doppelt}")
        # Überschriften: keine Ebene überspringen
        ebenen = [int(h.tag[1]) for h in d.iter("h1", "h2", "h3", "h4", "h5", "h6")]
        if any(b > a + 1 for a, b in zip(ebenen, ebenen[1:])):
            melde("Überschriftenebene übersprungen", name)
        # Content Security Policy: Skripte im Text der Seite laufen nur mit der passenden Prüfsumme
        regel = d.xpath("string(//meta[@http-equiv='Content-Security-Policy']/@content)")
        for skript in d.xpath("//script[not(@src)]"):
            if skript.get("type", "").endswith("json"):
                try:
                    json.loads(skript.text)
                except ValueError:
                    melde("Daten im Kopf sind kein gültiges JSON", name)
            elif f"'sha256-{base64.b64encode(hashlib.sha256(skript.text.encode()).digest()).decode()}'" not in regel:
                melde("Prüfsumme des Skripts fehlt in der Content Security Policy", name)
        for pflicht in ("impressum.html", "datenschutz.html"):
            if not d.xpath(f"//footer//a[@href='{pflicht}']"):
                melde("Link zu Impressum oder Datenschutz fehlt", name)
        if pfad.stem == "404":
            continue
        adresse = website + ("" if name == "index.html" else "en/" if name == "en/index.html" else name)
        if d.xpath("string(//link[@rel='canonical']/@href)") != adresse:
            melde("Eigene Adresse (canonical)", name)
        if re.match(r"(ort|firma)-", pfad.stem) or pfad.stem == "ueber":
            if len(d.xpath("//section[@id='zitieren']/p[@class='zitattext']")) != 1:
                melde("Zitierhinweis fehlt", name)


def links(seiten, website, druckkarten):
    ziele = {p: {e.get("id") for e in d.iter() if isinstance(e.tag, str) and e.get("id")} for p, (_, d) in seiten.items()}
    kartenziele = {f"{k}/{o['id']}" for k in druckkarten for o in druckkarten[k]["orte"]} | set(druckkarten)
    n = 0
    for pfad, (sprache, d) in seiten.items():
        basis = HTML.resolve() if pfad.stem == "404" else pfad.parent
        for e in d.iter():
            if not isinstance(e.tag, str):
                continue
            for a in ("href", "src", "action", "data-scan", "content"):
                v = e.get(a)
                if not v or (a == "content" and not v.startswith(website)) or (e.tag == "base"):
                    continue
                if v.startswith(website):
                    v, start = v[len(website):] or "index.html", HTML.resolve()
                elif re.match(r"(https?|mailto|data):", v):
                    if e.tag not in ("a",):
                        melde("Lädt etwas von einem fremden Server", f"{pfad.name}: {v}")
                    continue
                else:
                    start = basis
                n += 1
                datei, _, anker = v.partition("#")
                datei = unquote(datei.partition("?")[0])
                ziel = (start / datei).resolve() if datei else pfad
                if ziel.is_dir():
                    ziel /= "index.html"
                if not ziel.is_file():
                    melde("Link ins Leere", f"{sprache}/{pfad.name}: {v}")
                elif anker and ziel.stem == "druckkarten":
                    if anker not in kartenziele | ziele[ziel]:
                        melde("Sprungziel fehlt", f"{sprache}/{pfad.name}: {v}")
                elif anker and ziel in ziele and ziel.stem != "karte" and unquote(anker) not in ziele[ziel]:
                    melde("Sprungziel fehlt", f"{sprache}/{pfad.name}: {v}")
    return n


def wortlaut(seiten):
    """Jedes Textstück der TEI-Datei muss auf der Ortsseite stehen, in beiden Sprachen."""
    n = 0
    dateien = sorted((ROOT / "data/editions").glob("ort-*.xml")) + sorted((ROOT / "data/anhang").glob("*.xml"))
    for pfad in dateien:
        quelle = etree.parse(str(pfad)).getroot().find(T + "text")
        for zusatz in quelle.iter(T + "unit"):  # "priority" ist nur Auszeichnung und steht nicht im Druck
            zusatz.text = ""
        arten = ("p", "label") if pfad.parent.name == "editions" else ("p", "label", "region", "ref", "head", "titlePart", "docImprint")
        stuecke = [ohne_leer(s) for p in quelle.iter(*(T + a for a in arten)) for s in p.itertext()]
        for ordner in (HTML, HTML / "en"):
            seite = seiten.get((ordner / f"{pfad.stem}.html").resolve())
            if seite is None:
                continue
            text = ohne_leer("".join(seite[1].find(".//main").itertext()) + "".join(e.get("title") or "" for e in seite[1].iter("h3")))
            for s in stuecke:
                n += 1
                if len(s) > 1 and s not in text:
                    melde("Text der Quelle fehlt", f"{ordner.name}/{pfad.stem}: {s[:70]}")
    return n


def schwarz(knoten, innen=False):
    """Textstücke, die in Schwarz erscheinen: in "quelle" oder "text", aber nicht in "zusatz"."""
    klassen = (knoten.get("class") or "").split() if isinstance(knoten.tag, str) else []
    innen = "zusatz" not in klassen and (innen or "quelle" in klassen or "text" in klassen)
    if isinstance(knoten.tag, str):
        if innen and knoten.text:
            yield knoten.text
        for kind in knoten:
            yield from schwarz(kind, innen)
            if innen and kind.tail:
                yield kind.tail


def farben(seiten):
    """Schwarz ist nur, was wörtlich in der Quelle steht, und auf den Druckseiten steht die ganze Quelle in Schwarz."""
    stil = (HTML / "css/stil.css").read_text(encoding="utf-8")
    regeln = [r.strip() for r in re.findall(r"([^{}]+)\{[^{}]*(?<![\w-])color:\s*var\(--tinte\)", stil)]
    if regeln != [".quelle, .text, .leaflet-container a.quelle"] or "color: var(--blau); font: 400 1.0625rem/1.55 Atkinson" not in stil:
        melde("stil.css: Schwarz außerhalb der Quelle", str(regeln))
    # Besley ist die Schrift der Quelle: Regeln, die sie setzen, gelten nur für Elemente mit Text der Quelle
    besley = {r.split("*/")[-1].strip() for r in re.findall(r"([^{}]+)\{[^{}]*(?:font|font-family):[^;{}]*Besley", stil)}
    if fremd := besley - {"@font-face", ".quelle, .text, .leaflet-container a.quelle", ".probe.schwarz", ".marke", ".untertitel", ".auflage"}:
        melde("stil.css: Schrift der Quelle an anderer Stelle", str(fremd))

    def glatt(s):
        return ohne_leer(s).replace("’", "'").casefold()

    def woerter(s):
        """Ganze Wörter vergleichen, sonst steckt „Orte“ in „reported“."""
        return f" {' '.join(re.findall(r'[^\W_]+', s.casefold()))} "

    def druck(datei):
        """Text einer TEI-Datei in Stücken, ohne alles, was aus der Edition stammt."""
        wurzel = etree.parse(str(datei)).getroot().find(T + "text")
        def lauf(e):
            if e.tag in {T + n for n in ("supplied", "reg", "corr", "note", "unit")} or (e.tag == T + "head" and e.text == "[Maps]"):
                return
            yield e.text or ""
            for k in e:
                if isinstance(k.tag, str):
                    yield from lauf(k)
                yield k.tail or ""
        return [re.sub(r"\[(xxx|X)\]", " ", t) for t in lauf(wurzel)]

    quelle = {p.stem: druck(p) for ordner in ("editions", "anhang") for p in (ROOT / "data" / ordner).glob("*.xml")}
    # Titel der beiden Karten, siehe Scans 454124 und 454127
    # Zweimal, weil ein Wort über zwei Elemente gehen kann und zwei Elemente ohne Abstand aufeinander folgen können
    alles = "".join(woerter(v.join(t)) + "|" for v in ("", " ") for t in quelle.values()) + woerter("German Industrial Towns | The Ruhr")
    bekannt, n = set(), 0
    for pfad, (sprache, d) in seiten.items():
        if len(d.xpath("//body/aside[@class='prototyp']//a[@href='ueber.html']")) != 1:
            melde("Hinweis auf den Prototyp fehlt", f"{sprache}/{pfad.name}")
        for stueck in schwarz(d.find("body")):
            for teil in {woerter(t) for t in stueck.split("; ")} - bekannt:
                n += 1
                if teil.strip() and teil not in alles:
                    melde("Schwarz, aber nicht in der Quelle", f"{sprache}/{pfad.name}: {stueck.strip()[:80]}")
                bekannt.add(teil)
        if pfad.stem in quelle:
            gezeigt = glatt("".join(t for s in d.xpath("//div[@class='text']") for t in schwarz(s)))
            ohne = lambda s: re.sub(r"[()]", "", s)  # Klammern um Region und Einwohnerzahl setzt das Stylesheet
            if ohne(gezeigt) != ohne(glatt("".join(quelle[pfad.stem]))):
                melde("Schwarzer Text weicht von der Quelle ab", f"{sprache}/{pfad.name}")
    return n


def heutige_namen(seiten, orte):
    """Heutige Namen sind Zutat der Edition: immer blau in eckigen Klammern, nie im Text der Quelle.

    Ortsliste und Ortsseite müssen sie mit der Klasse "zusatz" zeigen, der Spaltentext der
    Druckseiten und die TEI-Auszüge dürfen sie nicht als Zusatz enthalten.
    """
    for i, (sprache, ordner) in enumerate((("de", HTML), ("en", HTML / "en"))):
        liste = seiten[(ordner / "orte.html").resolve()][1]
        zeilen = {a.get("href"): a.getparent() for a in liste.xpath("//table[@id='ortsliste']//td[1]/a")}
        for o in orte:
            datei = f"ort-{o['id']}.html"
            erwartet = [f"[{o['heute'][i]}]"] if o.get("heute") else []
            liste_erwartet = [f"[{('richtig', 'correct')[i]}: {o['heute'][i]}]"] if o.get("schreibfehler") else erwartet
            in_liste = ["".join(x.itertext()) for x in zeilen[datei].xpath(".//*[@class='zusatz']")]
            seite = seiten[(ordner / datei).resolve()][1]
            auf_seite = [x.text.strip() for x in seite.xpath("//dl[@class='steckbrief']/div[@class='zusatz']/dd") if (x.text or "").startswith("[")]
            if zeilen[datei].find("a").text != o["name"] or seite.findtext(".//h1") != o["name"]:
                melde("Ortsname weicht vom Druck ab", f"{sprache}/{datei}")
            if in_liste != liste_erwartet or auf_seite != erwartet:
                melde("Heutiger Name nicht als Ergänzung gekennzeichnet", f"{sprache}/{datei}: {in_liste} {auf_seite} statt {erwartet}")


def zutaten(seiten, orte):
    """Was die Edition ergänzt oder berichtigt hat, ist auch außerhalb des Textes gekennzeichnet.

    Regionen in Ortsliste und Steckbrief: Schwarz ist nur der Wortlaut des Drucks. Prioritäten, die der
    Druck nur einmal für eine Gruppe nennt: [2] statt (2), auf Ortsseiten, Firmenseiten und in der Zielkarte.
    """
    ergaenzt, regionen = set(), {}
    for o in orte:
        ort = etree.parse(str(ROOT / f"data/editions/ort-{o['id']}.xml")).getroot().find(f"{T}text/{T}body/{T}list/{T}item")
        ergaenzt |= {e.get(XID) for e in ort.iter(T + "item") if e.find(f"{T}measure/{T}num/{T}supplied") is not None}
        region = ort.find(f"{T}placeName/{T}region")
        zusatz = [f"[{e.text}]" for e in region.iter(T + "supplied", T + "corr")] if region is not None else []
        druck = "".join(region.itertext()) if region is not None else ""
        for e in region.iter(T + "supplied", T + "corr", T + "reg") if region is not None else ():
            druck = druck.replace(e.text, "", 1) if e.tag == T + "supplied" else druck.removesuffix(e.text)
        regionen[f"ort-{o['id']}.html"] = (druck.strip(), zusatz)
    for sprache, ordner in (("de", HTML), ("en", HTML / "en")):
        zellen = {z.find("td/a").get("href"): z.findall("td")[1] for z in seiten[(ordner / "orte.html").resolve()][1].xpath("//table[@id='ortsliste']/tbody/tr")}
        for datei, erwartet in regionen.items():
            seite = seiten[(ordner / datei).resolve()][1]
            for wo, feld in (("Ortsliste", zellen[datei]), ("Steckbrief", next(iter(seite.xpath("//dl[@class='steckbrief']/div[dt='Region']/dd")), None))):
                ist = ("".join(feld.xpath("text()")).strip(), feld.xpath("span[@class='zusatz']/text()")) if feld is not None else ("", [])
                if ist != erwartet:
                    melde("Region nicht gekennzeichnet", f"{sprache}/{datei}, {wo}: {ist} statt {erwartet}")
    karte = json.loads((HTML / "daten/orte.json").read_text(encoding="utf-8"))
    for o in karte["orte"]:
        for nr, e in enumerate(o[5], 1):
            if (len(e) > 3) != (f"{o[0]}.{nr}" in ergaenzt):
                melde("Priorität in der Zielkarte nicht gekennzeichnet", f"{o[0]}.{nr}")
    for pfad, (sprache, d) in seiten.items():
        stellen = [(a.get("id"), a.xpath("div/span[contains(@class, 'prio')]")) for a in d.xpath("//article[@id]")]
        stellen += [(a.get("href").partition("#")[2], a.getparent().xpath("span[contains(@class, 'prio')]")) for a in d.xpath("//p[@class='kopf']/a")]
        for kennung, prio in stellen:
            if prio and prio[0].text.startswith("[") != (kennung in ergaenzt):
                melde("Priorität nicht gekennzeichnet", f"{sprache}/{pfad.name}: {kennung}")


def auszuege(orte):
    """TEI-Auszüge: vollständig, und ihr Text ist Zeichen für Zeichen der Text der Quelle."""
    quelle = etree.parse(str(ROOT / "data/quelle/bombers_baedeker.xml"), etree.XMLParser(huge_tree=True)).getroot()
    original = {e.get(XID): "".join(e.itertext()) for e in quelle.iter(T + "item") if e.getparent().get("type") == "places" and e.get("n")}
    for o in orte:
        pfad = HTML / f"tei/ort-{o['id']}.xml"
        if not pfad.is_file():
            melde("TEI-Auszug fehlt", pfad.name)
            continue
        ort = etree.parse(str(pfad)).getroot().find(f"{T}text/{T}body/{T}list/{T}item")
        if ort.get(XID) != o["id"] or "".join(ort.itertext()) != original[o["id"]]:
            melde("TEI-Auszug weicht von der Quelle ab", pfad.name)


def oberflaeche():
    """register/texte.xml: beide Sprachen da, gleiche Platzhalter, keine Kennung doppelt."""
    texte = etree.parse(str(ROOT / "register/texte.xml"), etree.XMLParser(remove_comments=True)).getroot()
    kennungen = [t.get("id") for t in texte]
    for i in {i for i in kennungen if kennungen.count(i) > 1}:
        melde("texte.xml: Kennung doppelt", i)
    for t in texte:
        de, en = t.find("de"), t.find("en")
        if de is None or en is None or not "".join(de.itertext()).strip() or not "".join(en.itertext()).strip():
            melde("texte.xml: Sprache fehlt", t.get("id"))
            continue
        platz = [sorted(set(re.findall(r"\{\d\}", "".join(x.itertext()))) | {w.get("n") for w in x.iter("w")}) for x in (de, en)]
        if platz[0] != platz[1]:
            melde("texte.xml: Platzhalter ungleich", t.get("id"))


def main():
    orte = json.loads((ROOT / "data/json/orte.json").read_text(encoding="utf-8"))
    druckkarten = json.loads((HTML / "daten/druckkarten.json").read_text(encoding="utf-8"))
    website = re.search(r"name=\"website\" select=\"'([^']+)'\"", (ROOT / "xslt/partials/rahmen.xsl").read_text(encoding="utf-8")).group(1)
    seiten = lade_seiten()
    oberflaeche()
    vollstaendig(seiten, orte)
    rahmen(seiten, website)
    kartenpunkte(seiten)
    n_links = links(seiten, website, druckkarten)
    n_text = wortlaut(seiten)
    farben(seiten)
    heutige_namen(seiten, orte)
    zutaten(seiten, orte)
    auszuege(orte)
    bilder = {s["bild"] for o in orte for s in o["seiten"]}
    for b in sorted(bilder):
        for pfad in (HTML / f"scans/{b}.webp", HTML / f"scans/zoom/{b}.webp"):
            if not pfad.is_file():
                melde("Scan fehlt", pfad.relative_to(HTML).as_posix())
    adressen = re.findall(r"<loc>([^<]+)</loc>", (HTML / "sitemap.xml").read_text(encoding="utf-8")) if (HTML / "sitemap.xml").is_file() else []
    if len(adressen) != len(seiten) - 1:
        melde("sitemap.xml", f"{len(adressen)} Adressen statt {len(seiten) - 1}")
    groesse = sum(p.stat().st_size for p in HTML.rglob("*") if p.is_file())
    if groesse > GRENZE:
        melde("Website zu groß", f"{groesse / 1e6:.0f} MB, GitHub Pages erlaubt 1000 MB")

    print(f"Prüfung: {len(seiten)} Seiten, {n_links} Links, {n_text} Textstücke, {len(bilder)} Scans, {groesse / 1e6:.0f} MB")
    if not fehler:
        print("Keine Fehler.")
        return
    arten = {}
    for art, was in fehler:
        arten.setdefault(art, []).append(was)
    for art, liste in arten.items():
        print(f"FEHLER {art}: {len(liste)}", *(f"  {w}" for w in liste[:10]), sep="\n", file=sys.stderr)
    sys.exit(1)


if __name__ == "__main__":
    main()
