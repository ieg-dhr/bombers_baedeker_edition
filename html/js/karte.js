// Zielkarte: Orte nach Branche und Priorität, ohne Kacheln von fremden Servern
(async () => {
  const [daten, geo] = await Promise.all(["daten/orte.json", "karten/grundlage.json"].map(bb.daten));
  const RANG = { "1+": 4, 1: 3, 2: 2, 3: 1, "-": 0, "": -1 };
  const FARBE = { 4: "#102c57", 3: "#2b5a9b", 2: "#6f94c8", 1: "#b3c7e3", 0: "#ffffff", "-1": "#ffffff" };
  const RAND = { 2: "#46699b", 1: "#565c55", 0: "#565c55", "-1": "#565c55" }; // helle Punkte brauchen einen dunklen Rand
  const KLASSE = { "1+": "p1plus", 1: "p1", 2: "p2", 3: "p3", "-": "p0" };
  const lesbar = (b) => b.replaceAll("_", " ").replace("Textiles Rayon Pulp", "Textiles, Rayon, Pulp");

  const karte = L.map("karte", { minZoom: 4, maxZoom: 10, zoomSnap: 0.5, preferCanvas: true, maxBounds: [[44.5, -4], [58.5, 26]], zoomControl: false });
  L.control.zoom({ zoomInTitle: bb.t("groesser"), zoomOutTitle: bb.t("kleiner") }).addTo(karte);
  karte.on("popupopen", (e) => e.popup.getElement().querySelector(".leaflet-popup-close-button")?.setAttribute("aria-label", bb.t("schliessen")));
  const flaeche = (g, stil) => L.geoJSON(g, { interactive: false, style: stil }).addTo(karte);
  flaeche(geo.land, { stroke: false, fillColor: "#dfe3d8", fillOpacity: 1 });
  flaeche(geo.fluesse, { color: "#b0bdc0", weight: 1.2 });
  flaeche(geo.seen, { stroke: false, fillColor: "#f2f4f0", fillOpacity: 1 });
  karte.attributionControl.setPrefix("").addAttribution(`${bb.t("natural-earth")} <a href="https://www.naturalearthdata.com/">Natural Earth</a>`);
  karte.fitBounds([[47.3, 5.6], [55.2, 22.4]]);

  const summe = daten.branchen.map((_, i) => daten.orte.reduce((n, o) => n + o[5].filter((e) => e[1] === i).length, 0));
  const kasten = document.getElementById("f-branche");
  daten.branchen.map((b, i) => [b, i]).sort((a, b) => summe[b[1]] - summe[a[1]]).forEach(([b, i]) => {
    const l = document.createElement("label");
    l.innerHTML = `<input type="checkbox" value="${i}" checked> <span lang="en"></span> <span class="anzahl">${summe[i]}</span>`;
    l.children[1].textContent = b ? lesbar(b) : bb.t("ohne-angabe");
    if (!b) l.children[1].removeAttribute("lang");
    kasten.append(l);
  });

  const lage = L.layerGroup().addTo(karte);
  const gewaehlt = (id) => new Set([...document.querySelectorAll(`#${id} input:checked`)].map((i) => i.value));
  const punkte = new Map();
  const heutiger = (o) => Object.assign(document.createElement("span"), { className: "zusatz", textContent: bb.heute(o[6], o[7]) });
  const inhalt = (o, treffer) => {
    const d = document.createElement("div");
    d.innerHTML = `<h2><a href="ort-${o[0]}.html"></a></h2><ul lang="en"></ul>`;
    Object.assign(d.querySelector("a"), { className: "quelle", textContent: o[1] });
    if (o[6]) d.querySelector("h2").append(" ", heutiger(o));
    for (const [e, nr] of treffer) {
      const li = document.createElement("li");
      const a = document.createElement("a");
      a.href = `ort-${o[0]}.html#${o[0]}.${nr}`;
      a.textContent = e[0];
      li.append(bb.faerbe(a));
      // e[3]: Priorität in der Edition ergänzt, deshalb wie auf der Ortsseite in eckigen Klammern
      if (e[2]) li.append(Object.assign(document.createElement("span"), { className: `prio ${KLASSE[e[2]]} ${e[3] ? "zusatz" : "quelle"}`, textContent: e[3] ? `[${e[2]}]` : `(${e[2]})`, title: e[3] ? bb.t("prio-ergaenzt") : "" }));
      d.querySelector("ul").append(li);
    }
    return d;
  };
  const zeichnen = () => {
    const p = gewaehlt("f-prio"), b = gewaehlt("f-branche");
    lage.clearLayers();
    punkte.clear();
    let n = 0;
    const sichtbar = daten.orte.map((o) => [o, o[5].map((e, i) => [e, i + 1]).filter(([e]) => b.has(String(e[1])) && p.has(e[2] || "-"))]).filter(([, t]) => t.length);
    sichtbar.sort((x, y) => y[1].length - x[1].length);
    for (const [o, treffer] of sichtbar) {
      n += treffer.length;
      const rang = Math.max(...treffer.map(([e]) => RANG[e[2]]));
      const m = L.circleMarker([o[3], o[4]], { radius: 2.6 + 1.7 * Math.sqrt(treffer.length), color: RAND[rang] ?? "#ffffff", weight: 1, fillColor: FARBE[rang], fillOpacity: 0.94 });
      m.bindTooltip(() => {
        const d = document.createElement("div");
        d.append(Object.assign(document.createElement("span"), { className: "quelle", textContent: o[1] }), ...(o[6] ? [" ", heutiger(o)] : []), `: ${treffer.length}`);
        return d;
      }).bindPopup(() => inhalt(o, treffer), { minWidth: 270, maxWidth: 340 });
      m.addTo(lage);
      punkte.set(o[0], m);
    }
    // Dieselben Orte als Liste, für die Bedienung ohne Maus
    document.querySelector("#ortswahl ul").replaceChildren(...sichtbar.map(([o, treffer]) => {
      const li = document.createElement("li");
      li.append(Object.assign(document.createElement("a"), { className: "quelle", href: `ort-${o[0]}.html`, textContent: o[1] }), " ");
      if (o[6]) li.append(heutiger(o), " ");
      li.append(Object.assign(document.createElement("span"), { className: "anzahl", textContent: bb.eintraege(treffer.length) }));
      return [o[1], li];
    }).sort((x, y) => x[0].localeCompare(y[0], "de")).map(([, li]) => li));
    document.getElementById("kartenzahl").textContent = bb.t("karte-zahl", bb.eintraege(n), sichtbar.length === 1 ? bb.t("ein-ort") : bb.t("n-orte", sichtbar.length));
  };
  document.getElementById("kartenfilter").addEventListener("change", zeichnen);
  document.getElementById("kartenfilter").addEventListener("submit", (e) => e.preventDefault());
  document.querySelectorAll("[data-alle]").forEach((k) => k.addEventListener("click", () => {
    document.querySelectorAll("#f-branche input").forEach((i) => { i.checked = k.dataset.alle === "1"; });
    zeichnen();
  }));
  zeichnen();
  const ziel = punkte.get(bb.marke());
  if (ziel) { karte.setView(ziel.getLatLng(), 8); ziel.openPopup(); }
  window.zielkarte = karte;
})();
