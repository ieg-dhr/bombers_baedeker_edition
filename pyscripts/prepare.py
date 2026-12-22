"""Zerlegt die TEI-Datei der Edition in eine Datei je Ort.

Eingabe:  data/quelle/bombers_baedeker.xml (von shellscripts/fetch_data.sh geholt)
Ausgabe:  data/editions/ort-*.xml          je Ort eine TEI-Datei
          data/indices/listplace.xml       Ortsregister
          data/json/orte.json              Orte und Einträge für Karten und Suche

Die IDs stammen aus der TEI-Datei (ab Version v3). Am Text wird nichts geändert.
Ergänzt wird nur, wenn ein Ort mitten auf einer Seite beginnt, ein vorangestellter
Seitenumbruch (rend="beginnt-auf").
"""

import copy
import hashlib
import json
import re
import shutil
import unicodedata
from pathlib import Path

from lxml import etree

import make_maps

NS = "http://www.tei-c.org/ns/1.0"
T = f"{{{NS}}}"
XID = "{http://www.w3.org/XML/1998/namespace}id"
ROOT = Path(__file__).resolve().parent.parent
QUELLE = ROOT / "data/quelle/bombers_baedeker.xml"
RANG = {"1+": 4, "1": 3, "2": 2, "3": 1, "-": 0}


def text(node, lese=False):
    """Text ohne die Umrechnungen, Korrekturen und Anmerkungen der Edition.

    lese=True: stattdessen die vereinheitlichte oder berichtigte Form, für Listen und Filter.
    """
    if node is None:
        return ""
    raus = {T + "unit", T + "note"} | ({T + "orig", T + "sic"} if lese else {T + "reg", T + "corr"})
    teile = []

    def lauf(e):
        if e.tag in raus:
            return
        teile.append(e.text or "")
        for kind in e:
            if isinstance(kind.tag, str):
                lauf(kind)
            teile.append(kind.tail or "")

    lauf(node)
    return re.sub(r"\s+", " ", "".join(teile)).strip()


def fassung(node, art):
    """Text eines Eintrags in einer von zwei Fassungen.

    art="druck": Wortlaut des Drucks, ohne alle Ergänzungen des DH Lab.
    art="lese":  Lesefassung für Listen, Karte und Suche. Was das DH Lab ergänzt
                 oder berichtigt, steht in eckigen Klammern: [Focke Wulf G.m.b.H.] Hastedt
    """
    if node is None:
        return ""
    ergaenzt = {T + "reg", T + "corr", T + "supplied"}
    raus = {T + "unit", T + "note"} | (ergaenzt if art == "druck" else {T + "orig", T + "sic"})

    def lauf(e):
        if e.tag in raus:
            return ""
        innen = (e.text or "") + "".join((lauf(k) if isinstance(k.tag, str) else "") + (k.tail or "") for k in e)
        return (f"[{innen.strip()}]" if innen.strip() else "") if e.tag in ergaenzt else innen

    return re.sub(r"\s+", " ", lauf(node)).strip()


def anzeige(name):
    """KASSEL -> Kassel, nur für Überschriften und Listen der Website."""
    klein = {"and", "am", "an", "der", "im", "in", "on", "bei", "a.", "near", "nr."}

    def wort(m):
        w = m.group()
        return w.lower() if w.lower() in klein and m.start() else w[0].upper() + w[1:].lower()

    return re.sub(r"[^\W\d_]+\.?", wort, name)


def bild_id(pb):
    return re.search(r"\d+$", pb.get("facs")).group()


def seite(pb):
    return {"n": pb.get("n"), "bild": bild_id(pb)}


def prio(item):
    num = item.find(f"{T}measure/{T}num")
    wert = re.sub(r"[()\s]", "", text(num)) if num is not None else ""
    return wert if wert in RANG else ""


def zerlege():
    baum = etree.parse(str(QUELLE), etree.XMLParser(huge_tree=True))
    wurzel = baum.getroot()
    ziel = ROOT / "data/editions"
    ziel.mkdir(parents=True, exist_ok=True)
    for alt in ziel.glob("*.xml"):
        alt.unlink()

    aktuell = None
    orte, ids = [], set()
    for e in list(wurzel.iter()):
        if e.tag == T + "pb":
            aktuell = e
        if not (e.tag == T + "item" and e.get("n") and e.getparent().get("type") == "places"):
            continue
        ort = copy.deepcopy(e)
        ort.tail = None
        name = text(ort.find(f"{T}placeName/{T}settlement"))
        region = text(ort.find(f"{T}placeName/{T}region"), lese=True)
        kennung = e.get(XID)
        assert kennung and kennung not in ids, f"Ort ohne eindeutige xml:id: {name}"
        ids.add(kennung)

        # Beginnt der Ort auf einer schon laufenden Seite?
        erstes = next((x for x in ort.iter() if x.tag == T + "pb" or (isinstance(x.tag, str) and (x.text or "").strip())), None)
        start = None
        if erstes is None or erstes.tag != T + "pb":
            start = etree.Element(T + "pb", n=aktuell.get("n"), facs=aktuell.get("facs"), rend="beginnt-auf")

        lfd = start if start is not None else erstes
        eintraege = []
        for x in ort.iter():
            if x.tag == T + "pb":
                lfd = x
            if x is not ort and x.tag == T + "item" and x.getparent().get("type") == "companies_public-facilities":
                assert (x.get(XID) or "").startswith(kennung + "."), f"Eintrag ohne xml:id bei {name}"
                kopf = x.find(T + "label")
                pb = kopf.find(T + "pb") if kopf is not None else None
                erste_seite = pb if pb is not None and not (kopf.text or "").strip() else lfd
                branche = next((l.get("n") for o in x.iterancestors(T + "item") for l in o.findall(T + "label") if l.get("n")), "")
                name_lese, name_druck = fassung(kopf, "lese"), fassung(kopf, "druck")
                eintraege.append({
                    "id": x.get(XID),
                    "name": name_lese or fassung(x, "lese")[:80],
                    "name_druck": name_druck if name_druck != name_lese else "",
                    "branche": branche,
                    "prio": prio(x),
                    "seite": erste_seite.get("n"),
                    "text": " ".join(fassung(c, "lese") for c in x if isinstance(c.tag, str) and c.tag not in (T + "label", T + "measure")),
                })

        wahl = ort.find(f"{T}placeName/{T}choice")
        koord = None
        if wahl is not None:
            geo = wahl.find(f"{T}reg/{T}geo")
            koord = [float(z) for z in geo.text.split()] if geo is not None else None
        meilen = re.search(r"\d+", text(ort.find(f".//{T}dim")))
        seiten = ([seite(start)] if start is not None else []) + [seite(p) for p in ort.iter(T + "pb")]
        orte.append({
            "id": kennung, "name": anzeige(name), "region": region, "koord": koord,
            "korrigiert": wahl is not None and wahl.find(T + "sic") is not None,
            "meilen": int(meilen.group()) if meilen else None,
            "einwohner": re.sub(r"^Population ", "", text(ort.find(f".//{T}population"))),
            "seiten": seiten,
            "einleitung": " ".join(fassung(p, "lese") for p in ort.findall(T + "p") + ort.findall(f"{T}list/{T}item/{T}p")),
            "eintraege": eintraege,
        })

        ort.set(XID, f"ort-{kennung}")
        tei = etree.Element(T + "TEI", nsmap={None: NS})
        tei.set(XID, f"ort-{kennung}.xml")
        kopf = etree.SubElement(etree.SubElement(tei, T + "teiHeader"), T + "fileDesc")
        etree.SubElement(etree.SubElement(kopf, T + "titleStmt"), T + "title").text = name
        etree.SubElement(etree.SubElement(kopf, T + "publicationStmt"), T + "p").text = "Automatisch erzeugter Auszug, siehe pyscripts/prepare.py"
        q = etree.SubElement(etree.SubElement(kopf, T + "sourceDesc"), T + "p")
        q.text = "The Bomber's Baedeker, TEI-Edition, " + (wurzel.findtext(f".//{T}publicationStmt/{T}idno") or "")
        liste = etree.SubElement(etree.SubElement(etree.SubElement(tei, T + "text"), T + "body"), T + "list", type="places")
        if start is not None:
            ort.insert(0, start)
            start.tail, ort.text = ort.text, None
        liste.append(ort)
        etree.ElementTree(tei).write(str(ziel / f"ort-{kennung}.xml"), encoding="utf-8", xml_declaration=True)
    return orte, wurzel


def register(orte):
    ziel = ROOT / "data/indices"
    ziel.mkdir(parents=True, exist_ok=True)
    norm = ROOT / "register/normdaten_orte.json"
    norm = json.loads(norm.read_text(encoding="utf-8")) if norm.exists() else {}
    tei = etree.Element(T + "TEI", nsmap={None: NS})
    kopf = etree.SubElement(etree.SubElement(tei, T + "teiHeader"), T + "fileDesc")
    etree.SubElement(etree.SubElement(kopf, T + "titleStmt"), T + "title").text = "Orte"
    etree.SubElement(etree.SubElement(kopf, T + "publicationStmt"), T + "p")
    etree.SubElement(etree.SubElement(kopf, T + "sourceDesc"), T + "p")
    liste = etree.SubElement(etree.SubElement(etree.SubElement(tei, T + "text"), T + "body"), T + "listPlace")
    for i, o in enumerate(orte):
        p = etree.SubElement(liste, T + "place")
        p.set(XID, f"ort-{o['id']}")
        etree.SubElement(p, T + "placeName").text = o["name"]
        if o["region"]:
            etree.SubElement(p, T + "region").text = o["region"]
        if o["koord"]:
            etree.SubElement(etree.SubElement(p, T + "location"), T + "geo").text = " ".join(map(str, o["koord"]))
        hoechste = max((e["prio"] for e in o["eintraege"] if e["prio"]), key=RANG.get, default="")
        for art in ("meilen", "luftlinie"):
            if o.get(art):
                etree.SubElement(p, T + "note", type=art).text = str(o[art])
        if o.get("xy"):
            etree.SubElement(p, T + "note", type="xy").text = " ".join(map(str, o["xy"]))
        etree.SubElement(p, T + "note", type="eintraege").text = str(len(o["eintraege"]))
        etree.SubElement(p, T + "note", type="prio").text = hoechste
        etree.SubElement(p, T + "note", type="seite").text = o["seiten"][0]["n"]
        for karte in o.get("druckkarten", ()):
            etree.SubElement(p, T + "note", type="druckkarte").text = karte
        for art, wert in norm.get(o["id"], {}).items():
            etree.SubElement(p, T + "idno", type=art).text = wert
    etree.ElementTree(tei).write(str(ziel / "listplace.xml"), encoding="utf-8", xml_declaration=True, pretty_print=True)
    vorhanden = {p.stem: webp_masse(p) for p in sorted((ROOT / "html/scans").glob("*.webp"))}
    (ziel / "scans.xml").write_text("<scans>" + "".join(f'<s b="{b}" h="{h}">{v}</s>' for v, (b, h) in vorhanden.items()) + "</scans>", encoding="utf-8")


def webp_masse(pfad):
    """Breite und Höhe aus dem Dateikopf (verlustbehaftetes WebP, wie make_scans.py es schreibt)."""
    with open(pfad, "rb") as f:
        k = f.read(30)
    assert k[12:16] == b"VP8 ", f"unerwartetes Format: {pfad}"
    return int.from_bytes(k[26:28], "little") & 0x3FFF, int.from_bytes(k[28:30], "little") & 0x3FFF


def weitere_seiten(orte, wurzel):
    """Seiten ohne Ortsartikel: Titelei, Vorwort, Karten, Register und Einband."""
    (ROOT / "data/indices").mkdir(parents=True, exist_ok=True)
    benutzt = {s["bild"] for o in orte for s in o["seiten"]}
    aus = etree.Element("seiten")
    for pb in wurzel.iter(T + "pb"):
        if bild_id(pb) in benutzt:
            continue
        ueber = [a.tag for a in pb.iterancestors()]
        typen = [a.get("type") for a in pb.iterancestors()]
        art = "Karten" if T + "figure" in ueber else "Register" if "index" in typen else "Vorwort" if "preface" in typen else "Titelei" if T + "front" in ueber else "Einband"
        band = "2" if int(bild_id(pb)) >= 454568 else "1"
        etree.SubElement(aus, "seite", n=pb.get("n"), bild=bild_id(pb), facs=pb.get("facs"), art=art, band=band)
    etree.ElementTree(aus).write(str(ROOT / "data/indices/weitere.xml"), encoding="utf-8", xml_declaration=True)


def kartendaten(orte):
    """Kompakte Daten für die interaktive Zielkarte."""
    branchen = sorted({e["branche"] for o in orte for e in o["eintraege"]})
    daten = {
        "branchen": branchen,
        "orte": [
            [o["id"], o["name"], o["region"], *o["koord"],
             [[e["name"][:90], branchen.index(e["branche"]), e["prio"]] for e in o["eintraege"]]]
            for o in orte if o["koord"] and o["eintraege"]
        ],
    }
    ziel = ROOT / "html/daten"
    ziel.mkdir(parents=True, exist_ok=True)
    (ziel / "orte.json").write_text(json.dumps(daten, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")


def firmenbezuege(orte):
    """Löst die Verweise des Firmenregisters auf und sucht zu jedem eine Belegstelle."""
    eintraege = {e["id"]: (o, e) for o in orte for e in o["eintraege"]}
    quelle = etree.parse(str(ROOT / "register/listorg.xml"))
    aus = etree.Element("firmen")
    fehlend = []
    for org in quelle.iter(T + "org"):
        firma = etree.SubElement(aus, "firma", id=org.get(XID))
        muster = re.compile(org.findtext(f"{T}note[@type='suchwort']"))
        for gruppe in org.findall(T + "linkGrp"):
            for ptr in gruppe:
                nr = ptr.get("target")[1:]
                if nr not in eintraege:
                    fehlend.append(nr)
                    continue
                ort, e = eintraege[nr]
                saetze = re.split(r"(?<=[a-z0-9)]\.)\s+(?=[A-Z])", e["text"])
                treffer = next((s for s in saetze if muster.search(s)), saetze[0] if saetze else "")
                if gruppe.get("type") == "standort" and saetze[0]:
                    treffer = saetze[0]
                b = etree.SubElement(firma, "bezug", typ=gruppe.get("type"), eintrag=nr, ort=ort["id"], ortsname=ort["name"],
                                     branche=e["branche"], prio=e["prio"], seite=e["seite"], rang=str(RANG.get(e["prio"], 0)))
                for i, k in enumerate(("x", "y")):
                    if ort.get("xy"):
                        b.set(k, str(ort["xy"][i]))
                etree.SubElement(b, "name").text = e["name"] if len(e["name"]) < 110 else e["name"][:90].rsplit(" ", 1)[0] + " …"
                etree.SubElement(b, "beleg").text = treffer if len(treffer) < 320 else treffer[:300].rsplit(" ", 1)[0] + " …"
    if fehlend:
        raise SystemExit(f"register/listorg.xml verweist auf unbekannte Einträge: {fehlend}")
    etree.ElementTree(aus).write(str(ROOT / "data/indices/firmen.xml"), encoding="utf-8", xml_declaration=True, pretty_print=True)


def wortliste(orte):
    """Alle Wörter der Quelle ab drei Buchstaben, klein und ohne Akzente, für html/js/suche.mjs."""
    namen = [n.text for n in etree.parse(str(ROOT / "register/listorg.xml")).iter(T + "orgName")]
    for o in orte:
        namen += [o["name"], o["region"], o["einleitung"]]
        for e in o["eintraege"]:
            namen += [e["name"], e["name_druck"], e["branche"].replace("_", " "), e["text"]]
    alles = unicodedata.normalize("NFD", " ".join(filter(None, namen)).lower().replace("ß", "ss"))
    alles = "".join(z for z in alles if not unicodedata.combining(z))
    woerter = set()
    for w in alles.split():
        teile = re.findall(r"[^\W\d_]+", w)
        woerter.update(teile, ["".join(teile)])  # "South-west" zählt als "south", "west" und "southwest"
    (ROOT / "html/daten/woerter.json").write_text(json.dumps(sorted(w for w in woerter if len(w) > 2), ensure_ascii=False, separators=(",", ":")), encoding="utf-8")


def stand():
    """Kennung für Gestaltung, Skripte und Kartendaten.

    Die Seiten hängen sie als ?v=... an deren Adressen. Nach einer Änderung laden Browser
    die neuen Dateien deshalb sofort, statt alte aus dem Zwischenspeicher zu nehmen.
    """
    summe = hashlib.sha256()
    for ordner in ("css", "js", "daten", "karten"):
        for pfad in sorted((ROOT / "html" / ordner).iterdir()):
            summe.update(pfad.name.encode() + pfad.read_bytes())
    (ROOT / "data/indices/stand.xml").write_text(f"<stand>{summe.hexdigest()[:10]}</stand>", encoding="utf-8")


if __name__ == "__main__":
    orte, wurzel = zerlege()
    make_maps.verorte(orte)
    make_maps.schreibe_basis()
    make_maps.druckkarten(orte)
    weitere_seiten(orte, wurzel)
    register(orte)
    kartendaten(orte)
    firmenbezuege(orte)
    wortliste(orte)
    stand()
    (ROOT / "data/json").mkdir(parents=True, exist_ok=True)
    (ROOT / "data/json/orte.json").write_text(json.dumps(orte, ensure_ascii=False, indent=1), encoding="utf-8")
    shutil.copy(ROOT / "register/listorg.xml", ROOT / "data/indices/listorg.xml")
    print(len(orte), "Orte,", sum(len(o["eintraege"]) for o in orte), "Einträge,", sum(1 for o in orte if o["koord"]), "mit Koordinaten")
