"""Berechnet Kartenpositionen und schreibt die Kartengrundlagen (von prepare.py benutzt).

Projektion: mittabstandstreu (azimutal äquidistant) mit London als Mittelpunkt.
Eine Einheit in der SVG-Karte ist eine englische Meile, Ringe um London sind
deshalb echte Entfernungsringe.
"""

import json
import math
from pathlib import Path

from shapely.geometry import box, mapping, shape
from shapely.ops import unary_union

ROOT = Path(__file__).resolve().parent.parent
LONDON = (51.5074, -0.1278)
RADIUS = 3958.8  # Erdradius in Meilen
FENSTER = (-45, -400, 925, 290)  # sichtbarer Ausschnitt in Meilen (x0, y0, x1, y1)


def meilen(a, b):
    p1, l1, p2, l2 = map(math.radians, (*a, *b))
    h = math.sin((p2 - p1) / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin((l2 - l1) / 2) ** 2
    return 2 * RADIUS * math.asin(math.sqrt(h))


def xy(breite, laenge):
    p0, l0, p, l1 = map(math.radians, (*LONDON, breite, laenge))
    c = math.acos(min(1, math.sin(p0) * math.sin(p) + math.cos(p0) * math.cos(p) * math.cos(l1 - l0)))
    k = 1 if c == 0 else c / math.sin(c)
    x = RADIUS * k * math.cos(p) * math.sin(l1 - l0)
    y = RADIUS * k * (math.cos(p0) * math.sin(p) - math.sin(p0) * math.cos(p) * math.cos(l1 - l0))
    return round(x, 1), round(-y, 1)


def linien(geom):
    for g in getattr(geom, "geoms", [geom]):
        if g.geom_type == "Polygon":
            yield g.exterior.coords, True
            for i in g.interiors:
                yield i.coords, True
        elif g.geom_type == "LineString":
            yield g.coords, False


def pfad(geom):
    teile = []
    for punkte, zu in linien(geom):
        p = [xy(b, a) for a, b in punkte]
        teile.append("M" + "L".join(f"{x:g} {y:g}" for x, y in p) + ("Z" if zu else ""))
    return "".join(teile)


def grundlage():
    """Natural Earth (gemeinfrei) zuschneiden und vereinfachen, nur bei Bedarf."""
    ziel = ROOT / "register/karten/grundlage.json"
    if ziel.exists():
        return json.loads(ziel.read_text())
    quelle = ROOT / "natural-earth"
    rahmen = box(-4, 44.5, 26, 58.5)

    def lade(name):
        return json.loads((quelle / f"ne_{name}.geojson").read_text())["features"]

    land = unary_union([shape(f["geometry"]).buffer(0).intersection(rahmen) for f in lade("10m_land")]).simplify(0.012)
    seen = unary_union([shape(f["geometry"]).buffer(0).intersection(rahmen) for f in lade("10m_lakes") if (f["properties"].get("scalerank") or 9) <= 6]).simplify(0.01)
    fluss = [shape(f["geometry"]).intersection(rahmen) for f in lade("10m_rivers_lake_centerlines") if f["geometry"] and (f["properties"].get("scalerank") or 99) <= 8]
    fluss = unary_union([f for f in fluss if not f.is_empty]).simplify(0.012)

    def runden(o):
        return [runden(i) for i in o] if isinstance(o, (list, tuple)) else round(o, 3)

    aus = {}
    for name, g in (("land", land), ("seen", seen), ("fluesse", fluss)):
        m = mapping(g)
        aus[name] = {"type": m["type"], "coordinates": runden(m["coordinates"])}
    ziel.write_text(json.dumps(aus, separators=(",", ":")))
    return aus


def verorte(orte):
    for o in orte:
        if o["koord"]:
            o["xy"] = xy(*o["koord"])
            o["luftlinie"] = round(meilen(LONDON, o["koord"]))


def schreibe_basis():
    geo = grundlage()
    land, seen, fluesse = (shape(geo[k]) for k in ("land", "seen", "fluesse"))
    x0, y0, x1, y1 = FENSTER
    basis = (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x0} {y0} {x1 - x0} {y1 - y0}">'
        f'<path d="{pfad(land)}" fill="#dfe3d8"/>'
        f'<path d="{pfad(fluesse)}" fill="none" stroke="#b9c3c4" stroke-width="1.1"/>'
        f'<path d="{pfad(seen)}" fill="#f2f4f0"/></svg>'
    )
    ziel = ROOT / "html/karten"
    ziel.mkdir(parents=True, exist_ok=True)
    (ziel / "basis.svg").write_text(basis)
    (ziel / "grundlage.json").write_text(json.dumps(geo, separators=(",", ":")))


def _potenzen(laenge, breite):
    """Glieder eines Polynoms dritten Grades, auf die Kartenmitte bezogen."""
    u, v = (laenge - 14) / 9, (breite - 51) / 4
    return [u**i * v**j for i in range(4) for j in range(4 - i)]


def gradnetz_anpassen(punkte):
    """Kleinste Quadrate: von geografischer Lage auf Bildpunkte, gestützt auf das gedruckte Gradnetz.

    punkte: [[Länge, Breite, x, y], ...]. Ergebnis: Funktion (Länge, Breite) -> (x, y)
    """
    zeilen = [(_potenzen(la, br), x, y) for la, br, x, y in punkte]
    n = len(zeilen[0][0])
    a = [[sum(z[0][i] * z[0][j] for z in zeilen) for j in range(n)] + [sum(z[0][i] * z[k] for z in zeilen) for k in (1, 2)] for i in range(n)]
    for i in range(n):
        p = max(range(i, n), key=lambda r: abs(a[r][i]))
        a[i], a[p] = a[p], a[i]
        a[i] = [w / a[i][i] for w in a[i]]
        for r in range(n):
            if r != i:
                a[r] = [w - a[r][i] * q for w, q in zip(a[r], a[i])]
    kx, ky = [z[n] for z in a], [z[n + 1] for z in a]

    def lage(laenge, breite):
        p = _potenzen(laenge, breite)
        return sum(k * q for k, q in zip(kx, p)), sum(k * q for k, q in zip(ky, p))

    return lage


def druckkarten(orte):
    """Verknüpft die beiden Karten des Drucks mit den Orten und schreibt html/daten/druckkarten.json.

    Städtekarte: Ist der gedruckte Name bekannt (register/karten/druck.json), wird er umrahmt.
    Sonst zeigt ein Kreis die ungefähre Lage nach den Koordinaten des Handbuchs.
    """
    quelle = json.loads((ROOT / "register/karten/druck.json").read_text(encoding="utf-8"))
    rang = {"1+": 4, "1": 3, "2": 2, "3": 1, "-": 0, "": -1}
    lage = gradnetz_anpassen(quelle["staedte"]["gradnetz"])
    aus = {}
    for name in ("staedte", "ruhr"):
        aus[name] = json.loads((ROOT / f"html/scans/karten/{name}/karte.json").read_text()) | {"orte": []}
    bekannt = {o["id"] for o in orte}
    fremd = (set(quelle["staedte"]["namen"]) | set(quelle["ruhr"])) - bekannt
    assert not fremd, f"register/karten/druck.json nennt unbekannte Orte: {sorted(fremd)}"
    for o in orte:
        prio = max((e["prio"] for e in o["eintraege"]), key=lambda p: rang.get(p, -1), default="")
        kopf = {"id": o["id"], "name": o["name"], "n": len(o["eintraege"]), "prio": prio} | ({"heute": o["heute"], "schreibfehler": o["schreibfehler"]} if o.get("heute") else {})
        karten = []
        if o["id"] in quelle["staedte"]["namen"]:
            aus["staedte"]["orte"].append(kopf | {"rahmen": quelle["staedte"]["namen"][o["id"]]})
            karten.append("staedte")
        elif o["koord"]:
            x, y = lage(o["koord"][1], o["koord"][0])
            aus["staedte"]["orte"].append(kopf | {"punkt": [round(x), round(y)]})
            karten.append("staedte")
        if o["id"] in quelle["ruhr"]:
            aus["ruhr"]["orte"].append(kopf | quelle["ruhr"][o["id"]])
            karten.append("ruhr")
        o["druckkarten"] = karten
    ziel = ROOT / "html/daten"
    ziel.mkdir(parents=True, exist_ok=True)
    (ziel / "druckkarten.json").write_text(json.dumps(aus, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
