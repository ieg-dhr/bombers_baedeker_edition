"""Baut den Pagefind-Suchindex: ein Treffer je Eintrag, je Ortsbeschreibung und je Absatz des Vorworts.

Pagefind liest HTML-Dateien. Deshalb entsteht für jeden Eintrag eine kleine
Hilfsseite in data/suchseiten, die nur für den Index gebraucht wird. Beide
Sprachfassungen nutzen denselben Index: Er enthält den englischen Text der Quelle,
die Beschriftung setzt html/js/suche.mjs aus register/texte.xml zusammen. Die heutigen
Ortsnamen stehen nicht im Index, weil sie nicht zur Quelle gehören: suche.mjs schlägt sie
in html/daten/heute.json nach und zeigt sie getrennt von den Treffern.
"""

import json
import shutil
import subprocess
import sys
from html import escape
from pathlib import Path

from lxml import etree

from prepare import kurz

ROOT = Path(__file__).resolve().parent.parent
T = "{http://www.tei-c.org/ns/1.0}"
HILFE = ROOT / "data/suchseiten"


def branche(b):
    return "ohne Angabe" if not b else b.replace("_", " ").replace("Textiles Rayon Pulp", "Textiles, Rayon, Pulp")


def firmen():
    namen = {o.get("{http://www.w3.org/XML/1998/namespace}id"): o.findtext(f"{T}orgName[@type='main']")
             for o in etree.parse(str(ROOT / "register/listorg.xml")).iter(T + "org")}
    aus = {}
    for f in etree.parse(str(ROOT / "data/indices/firmen.xml")).getroot():
        for b in f:
            aus.setdefault(b.get("eintrag"), []).append(namen[f.get("id")])
    return aus


def schreibe(nr, inhalt, meta, filter_):
    felder = "".join(f'<i data-pagefind-meta="{k}[data-w]" data-w="{escape(w)}"></i>' for k, w in meta.items() if w)
    felder += "".join(f'<i data-pagefind-filter="{k}[data-w]" data-w="{escape(w)}"></i>' for k, werte in filter_.items() for w in werte if w)
    (HILFE / f"{nr}.html").write_text(f'<!doctype html><html lang="en"><body data-pagefind-body>{felder}<p>{escape(inhalt)}</p></body></html>', encoding="utf-8")


def main():
    orte = json.loads((ROOT / "data/json/orte.json").read_text(encoding="utf-8"))
    zu_firma = firmen()
    shutil.rmtree(HILFE, ignore_errors=True)
    HILFE.mkdir(parents=True)
    nr = 0
    for o in orte:
        if o["einleitung"]:
            nr += 1
            schreibe(nr, f"{o['name']}. {o['einleitung']}",
                     {"title": o["name"], "seite": o["seiten"][0]["n"].strip("[]"), "ziel": f"ort-{o['id']}.html"},
                     {"Region": [o["region"]]})
        for e in o["eintraege"]:
            nr += 1
            p = f"({e['prio']})" if e["prio"] else ""
            # angezeigt wie auf der Ortsseite: [2], wenn die Edition die Priorität ergänzt hat; der Filter fasst beide zusammen
            gezeigt = f"[{e['prio']}]" if e["prio_ergaenzt"] else p
            druck = f"[Im Druck:] {e['name_druck'].rstrip('.')}. " if e["name_druck"] else ""
            schreibe(nr, f"{e['name'].rstrip('.')}. {druck}{e['text']}",
                     {"title": kurz(e["name"]),
                      "ort": o["name"], "branche": branche(e["branche"]) if e["branche"] else "", "seite": e["seite"].strip("[]"), "prio": gezeigt, "ziel": f"ort-{o['id']}.html#{e['id']}"},
                     {"Priorität": [p or "ohne Angabe"], "Branche": [branche(e["branche"])], "Region": [o["region"]], "Firma": zu_firma.get(e["id"], [])})
    seite = ""
    for d in etree.parse(str(ROOT / "data/anhang/vorwort.xml")).iter(f"{T}pb", f"{T}div"):
        if d.tag == f"{T}pb":
            seite = d.get("n").strip("[]")
        elif (kennung := d.get("{http://www.w3.org/XML/1998/namespace}id")):
            pb = d.find(f".//{T}pb")  # der erste Absatz beginnt mit dem Seitenumbruch
            nr += 1
            schreibe(nr, " ".join("".join(d.itertext()).split()),
                     {"title": "Preface", "art": "vorwort", "seite": pb.get("n").strip("[]") if pb is not None and not seite.startswith("i") else seite, "ziel": f"vorwort.html#{kennung}"}, {})
    subprocess.run([sys.executable, "-m", "pagefind", "--site", str(HILFE), "--output-path", str(ROOT / "html/pagefind"), "--quiet"], check=True)
    shutil.rmtree(HILFE)
    print("Suchindex:", nr, "Datensätze")


if __name__ == "__main__":
    main()
