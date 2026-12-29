"""Zerlegt die TEI-Datei der Edition in eine Datei je Ort.

Eingabe:  data/quelle/bombers_baedeker.xml (von shellscripts/fetch_data.sh geholt)
Ausgabe:  data/editions/ort-*.xml          je Ort eine TEI-Datei
          data/indices/listplace.xml       Ortsregister
          data/json/orte.json              Orte und Einträge für Karten und Suche
          data/anhang/*.xml                Vorwort und Register als TEI
          html/tei/*.xml                   dieselben Auszüge zum Herunterladen, mit vollem Header

Die IDs stammen aus der TEI-Datei (ab Version v3). Am Text wird nichts geändert.
Ergänzt wird nur, wenn ein Ort mitten auf einer Seite beginnt, ein vorangestellter
Seitenumbruch (rend="beginnt-auf").

Die heutigen Ortsnamen aus register/heutige_namen.json sind Zutat der Edition. Sie stehen
nur in den Registern und Daten der Website, nie in den TEI-Auszügen.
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

    art="druck": Wortlaut des Drucks, ohne alle Ergänzungen der Edition.
    art="lese":  Lesefassung für Listen, Karte und Suche. Was die Edition ergänzt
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


def kurz(name):
    """Lange Namen für Listen und Karte an einer Wortgrenze kürzen, erkennbar am Auslassungszeichen."""
    return name if len(name) < 110 else name[:90].rsplit(" ", 1)[0] + " …"


def suchform(*namen):
    """Vergleichsform für Filter und Kartensuche, passend zu bb.glatt in html/js/sprache.js.

    Umlaute stehen in beiden Schreibweisen darin: "Köln" ist als "koln" und als "koeln" zu finden.
    """
    formen = []
    for name in filter(None, namen):
        for ersatz in ({}, {"ä": "ae", "ö": "oe", "ü": "ue"}):
            s = unicodedata.normalize("NFC", name).lower().replace("ß", "ss").replace("ł", "l")
            for a, b in ersatz.items():
                s = s.replace(a, b)
            s = "".join(z for z in unicodedata.normalize("NFD", s) if not unicodedata.combining(z))
            s = " ".join(re.findall(r"[^\W_]+", s))
            if s and s not in formen:
                formen.append(s)
    return " | ".join(formen)


def bild_id(pb):
    return re.search(r"\d+$", pb.get("facs")).group()


def seite(pb):
    return {"n": pb.get("n"), "bild": bild_id(pb)}


def prio(item):
    num = item.find(f"{T}measure/{T}num")
    wert = re.sub(r"[()\s]", "", text(num)) if num is not None else ""
    return wert if wert in RANG else ""


def prio_ergaenzt(item):
    """Der Druck gibt die Priorität nur einmal für eine Gruppe, die Edition hat sie hier wiederholt."""
    return item.find(f"{T}measure/{T}num/{T}supplied") is not None


def zerlege():
    baum = etree.parse(str(QUELLE), etree.XMLParser(huge_tree=True))
    wurzel = baum.getroot()
    ziel = ROOT / "data/editions"
    ziel.mkdir(parents=True, exist_ok=True)
    for alt in ziel.glob("*.xml"):
        alt.unlink()
    shutil.rmtree(ROOT / "html/tei", ignore_errors=True)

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
        region = ort.find(f"{T}placeName/{T}region")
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
                    "name": name_lese or kurz(fassung(x, "lese")),
                    "name_druck": name_druck if name_druck != name_lese else "",
                    "branche": branche,
                    "prio": prio(x),
                    "prio_ergaenzt": prio_ergaenzt(x),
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
            "id": kennung, "name": anzeige(name), "region": text(region, lese=True), "koord": koord,
            "region_tei": etree.tostring(region, encoding="unicode", with_tail=False) if region is not None else "",
            "korrigiert": wahl is not None and wahl.find(T + "sic") is not None,
            "meilen": int(meilen.group()) if meilen else None,
            "einwohner": re.sub(r"^Population ", "", text(ort.find(f".//{T}population"))),
            "seiten": seiten,
            "einleitung": " ".join(fassung(p, "lese") for p in ort.findall(T + "p") + ort.findall(f"{T}list/{T}item/{T}p")),
            "eintraege": eintraege,
        })

        umfang = f"the article on {name}, p. {seiten[0]['n']}" + (f"–{seiten[-1]['n']}" if len(seiten) > 1 else "")
        oeffentlich = auszug(wurzel, f"{name}, {umfang.rpartition(', ')[2]}", umfang)
        rumpf = etree.SubElement(etree.SubElement(etree.SubElement(oeffentlich, T + "text"), T + "body"), T + "list", type="places")
        rumpf.append(copy.deepcopy(ort))
        if start is not None:
            erster = copy.deepcopy(start)
            erster.tail, rumpf[0].text = rumpf[0].text, None
            rumpf[0].insert(0, erster)
        speichere_auszug(oeffentlich, f"ort-{kennung}")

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


def heutige_namen(orte):
    """Heutige Namen aus register/heutige_namen.json, wo sie vom Druck abweichen: [deutsch, englisch].

    schreibfehler: Der Druck schreibt den Namen falsch, die Website nennt den richtigen Namen.
    """
    namen = json.loads((ROOT / "register/heutige_namen.json").read_text(encoding="utf-8"))
    fremd = set(namen) - {o["id"] for o in orte}
    assert not fremd, f"register/heutige_namen.json nennt unbekannte Orte: {sorted(fremd)}"
    for o in orte:
        if o["id"] in namen:
            n = namen[o["id"]]
            assert n["name"] != o["name"], f"register/heutige_namen.json: {o['id']} heißt schon im Druck so"
            o["heute"] = [n["name"], n.get("en", n["name"])]
            o["schreibfehler"] = n.get("schreibfehler", False)
            o["heute_wikidata"] = n.get("wikidata", "")
    ziel = ROOT / "html/daten"
    ziel.mkdir(parents=True, exist_ok=True)
    daten = [[o["id"], o["name"], o["heute"], suchform(*o["heute"]), int(o["schreibfehler"])] for o in orte if o.get("heute")]
    (ziel / "heute.json").write_text(json.dumps(daten, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")


def auszug(wurzel, titel, umfang):
    """Leere TEI-Datei mit dem vollständigen Header der Quelle, ergänzt um einen Hinweis auf den Auszug."""
    tei = etree.Element(T + "TEI", nsmap={None: NS})
    kopf = copy.deepcopy(wurzel.find(T + "teiHeader"))
    tei.append(kopf)
    datei = kopf.find(T + "fileDesc")
    erster = datei.find(f"{T}titleStmt/{T}title")
    unter = etree.Element(T + "title", type="sub")
    unter.text, unter.tail = f"Extract: {titel}", erster.tail
    erster.addnext(unter)
    doi = datei.findtext(f"{T}publicationStmt/{T}idno")
    stand = datei.find(f"{T}editionStmt/{T}edition").get("n")
    regeln = kopf.find(f".//{T}editorialDecl")
    n = etree.Element(T + "p")
    n.text = (f"This file is an extract from the complete TEI file, version {stand} (DOI {doi}). It was generated automatically "
              f"for the online edition edited by Thorsten Wübbena (IEG) and contains only: {umfang}. The text has not been changed. If the extract starts in "
              'the middle of a page, the page break of that page is repeated at the beginning, marked rend="beginnt-auf". '
              "References to other parts of the text point to the complete file. Please cite the complete file.")
    n.tail = "\n"
    regeln.insert(0, n)
    return tei


def speichere_auszug(tei, name):
    ziel = ROOT / "html/tei"
    ziel.mkdir(parents=True, exist_ok=True)
    etree.ElementTree(tei).write(str(ziel / f"{name}.xml"), encoding="utf-8", xml_declaration=True)


def anhang(orte, wurzel):
    """Vorwort mit Titelblättern und Register: als Auszug zum Herunterladen und für die Seiten der Website."""
    ziel = ROOT / "data/anhang"
    shutil.rmtree(ziel, ignore_errors=True)
    ziel.mkdir(parents=True)
    teile = wurzel.findall(f"{T}text/{T}group/{T}text")
    vorwort = [t.find(T + "front") for t in teile]
    verzeichnis = [d for d in teile[-1].find(T + "back") if d.get("type") == "index"]
    for name, titel, umfang, knoten in (("vorwort", "Title pages and preface", "the title pages of both parts and the preface", vorwort),
                                        ("register", "Index A and B", "the two indexes", verzeichnis)):
        tei = auszug(wurzel, titel, umfang)
        gruppe = etree.SubElement(etree.SubElement(tei, T + "text"), T + "group")
        if name == "vorwort":
            for k in knoten:
                gruppe.append(etree.Element(T + "text"))
                gruppe[-1].append(copy.deepcopy(k))
                etree.SubElement(etree.SubElement(gruppe[-1], T + "body"), T + "p")
        else:
            gruppe.tag = T + "body"
            for k in knoten:
                gruppe.append(copy.deepcopy(k))
        speichere_auszug(tei, name)
        if name == "register":
            verweise(tei, orte)
        etree.ElementTree(tei).write(str(ziel / f"{name}.xml"), encoding="utf-8", xml_declaration=True)


def verweise(tei, orte):
    """Seitenzahlen des Registers mit Ortsseiten verknüpfen (Attribut ziel, nur für die Website).

    Stehen auf einer Seite mehrere Orte, entscheidet der Name im Register. Ist er nicht eindeutig,
    bleibt die Seitenzahl ohne Link.
    """
    auf_seite = {}
    for o in orte:
        for s in {s["n"].strip("[]") for s in o["seiten"]}:
            auf_seite.setdefault(s, []).append(o)
    offen = []
    for item in tei.iter(T + "item"):
        name = suchform(text(item.find(T + "label"))).split(" | ")
        land = suchform(text(item.find(T + "region"))).split(" | ")
        for ref in item.findall(T + "ref"):
            nr = ref.get("target").removeprefix("#page_")
            wahl = auf_seite.get(nr, [])
            for gesucht in (name, [f"{name[0]} {land[0]}"], land):  # "Bad" steht im Register allein vor "Godesberg Rhineland"
                if len(wahl) > 1:
                    enger = [o for o in wahl if any(
                        g == f or g.startswith(f + " ") or f.startswith(g + " ")
                        for g in gesucht if g for f in suchform(o["name"], *o.get("heute", ())).split(" | "))]
                    wahl = enger or wahl
            if len(wahl) == 1:
                ref.set("ziel", f"ort-{wahl[0]['id']}.html#s-{re.sub('[^0-9A-Za-z]', '', nr)}")
            else:
                offen.append(f"{name[0]} {nr}")
    print("Register:", sum(1 for _ in tei.iter(T + "ref")) - len(offen), "Seitenzahlen verknüpft,", len(offen), "nicht eindeutig")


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
            p.append(etree.fromstring(o["region_tei"]))  # samt Auszeichnung, siehe Vorlage "region" in rahmen.xsl
        if o["koord"]:
            etree.SubElement(etree.SubElement(p, T + "location"), T + "geo").text = " ".join(map(str, o["koord"]))
        for sprache, heute in zip(("de", "en"), o.get("heute", ())):
            n = etree.SubElement(p, T + "note", type="heute", **({"subtype": "schreibfehler"} if o["schreibfehler"] else {}))
            n.set("{http://www.w3.org/XML/1998/namespace}lang", sprache)
            n.text = heute
        if o.get("heute_wikidata"):
            etree.SubElement(p, T + "note", type="heute-wikidata").text = o["heute_wikidata"]
        etree.SubElement(p, T + "note", type="suche").text = suchform(o["name"], o["region"], text(p.find(T + "region")), *o.get("heute", ()))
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
    """Kompakte Daten für die interaktive Zielkarte. Am Ende eines Eintrags steht 1, wenn die Edition die Priorität ergänzt hat."""
    branchen = sorted({e["branche"] for o in orte for e in o["eintraege"]})
    daten = {
        "branchen": branchen,
        "orte": [
            [o["id"], o["name"], o["region"], *o["koord"],
             [[kurz(e["name"]), branchen.index(e["branche"]), e["prio"], *([1] if e["prio_ergaenzt"] else [])] for e in o["eintraege"]],
             *([o["heute"], int(o["schreibfehler"])] if o.get("heute") else [])]
            for o in orte if o["koord"] and o["eintraege"]
        ],
    }
    ziel = ROOT / "html/daten"
    ziel.mkdir(parents=True, exist_ok=True)
    (ziel / "orte.json").write_text(json.dumps(daten, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")


# Abkürzungen im Druck, nach denen ein Satz weitergeht; „m.“ (Meilen) nur vor einer Himmelsrichtung
ABKUERZUNGEN = "Cie Co Dr Fr Gebr Ges Gr Joh km Rud St Th u Val Ver Vorm vorm".split()
SATZENDE = re.compile(r"(?<=[a-z0-9)]\.)" + "".join(rf"(?<!\b{a}\.)" for a in ABKUERZUNGEN)
                      + r"(?!(?<=\bm\.)\s+(?:North|South|East|West|[NSEW]\.))\s+(?=[A-Z])")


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
                # @corresp: Die Zuordnung steht nicht im Eintrag selbst, sondern in einem Nachbareintrag
                quelle_nr = (ptr.get("corresp") or "#" + nr)[1:]
                if quelle_nr not in eintraege:
                    fehlend.append(quelle_nr)
                    continue
                beleg = eintraege[quelle_nr][1]
                saetze = SATZENDE.split(beleg["text"])
                fundstellen = [s for s in saetze if muster.search(s)]
                if beleg is not e:
                    fundstellen.sort(key=lambda s: " ".join(e["name"].split()[:2]) not in s)
                treffer = fundstellen[0] if fundstellen else saetze[0] if saetze else ""
                if gruppe.get("type") == "standort" and saetze[0]:
                    treffer = saetze[0]
                treffer = re.sub(r"(?<=\.) \d\.$", "", treffer)  # Nummer des nächsten Absatzes
                b = etree.SubElement(firma, "bezug", typ=gruppe.get("type"), eintrag=nr, ort=ort["id"], ortsname=ort["name"],
                                     branche=e["branche"], prio=e["prio"], seite=e["seite"], rang=str(RANG.get(e["prio"], 0)))
                if e["prio_ergaenzt"]:
                    b.set("prio-ergaenzt", "ja")
                if beleg is not e:
                    b.set("beleg-aus", quelle_nr)
                    b.set("beleg-name", kurz(beleg["name"]))
                for i, k in enumerate(("x", "y")):
                    if ort.get("xy"):
                        b.set(k, str(ort["xy"][i]))
                etree.SubElement(b, "name").text = kurz(e["name"])
                etree.SubElement(b, "beleg").text = treffer if len(treffer) < 320 else treffer[:300].rsplit(" ", 1)[0] + " …"
    if fehlend:
        raise SystemExit(f"register/listorg.xml verweist auf unbekannte Einträge: {fehlend}")
    etree.ElementTree(aus).write(str(ROOT / "data/indices/firmen.xml"), encoding="utf-8", xml_declaration=True, pretty_print=True)


def wortliste(orte, wurzel):
    """Alle Wörter der Quelle ab drei Buchstaben, klein und ohne Akzente, für html/js/suche.mjs."""
    namen = [n.text for n in etree.parse(str(ROOT / "register/listorg.xml")).iter(T + "orgName")]
    namen += [text(d) for d in wurzel.iter(T + "div") if d.get("type") == "preface"]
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
    heutige_namen(orte)
    make_maps.verorte(orte)
    make_maps.schreibe_basis()
    make_maps.druckkarten(orte)
    weitere_seiten(orte, wurzel)
    anhang(orte, wurzel)
    register(orte)
    kartendaten(orte)
    firmenbezuege(orte)
    wortliste(orte, wurzel)
    stand()
    (ROOT / "data/json").mkdir(parents=True, exist_ok=True)
    (ROOT / "data/json/orte.json").write_text(json.dumps(orte, ensure_ascii=False, indent=1), encoding="utf-8")
    shutil.copy(ROOT / "register/listorg.xml", ROOT / "data/indices/listorg.xml")
    print(len(orte), "Orte,", sum(len(o["eintraege"]) for o in orte), "Einträge,", sum(1 for o in orte if o["koord"]), "mit Koordinaten")
