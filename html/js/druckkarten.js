// Karten von 1944: Kacheln aus dem Scan, darüber Verweise auf die Ortsseiten
(async () => {
  const daten = await bb.daten("daten/druckkarten.json");
  const KLASSE = { "1+": "p1plus", 1: "p1", 2: "p2", 3: "p3", "-": "p0" };
  const BLAU = "#1f4680";
  const RAHMEN = { color: BLAU, weight: 2, fillColor: BLAU, fillOpacity: 0.1 };
  const KREIS = { color: BLAU, weight: 1.5, dashArray: "3 4", fillColor: BLAU, fillOpacity: 0.05 };
  const AKTIV = { weight: 4, fillOpacity: 0.25 };
  const RADIUS = 60; // Bildpunkte im Original, etwa 4 mm auf dem Papier

  const karte = L.map("karte", { crs: L.CRS.Simple, zoomSnap: 0.5, attributionControl: true, maxBoundsViscosity: 0.8, zoomControl: false });
  L.control.zoom({ zoomInTitle: bb.t("groesser"), zoomOutTitle: bb.t("kleiner") }).addTo(karte);
  karte.on("popupopen", (e) => e.popup.getElement().querySelector(".leaflet-popup-close-button")?.setAttribute("aria-label", bb.t("schliessen")));
  karte.attributionControl.setPrefix("").addAttribution(`Scan: <a href="https://gutenberg-capture.ub.uni-mainz.de/histbuch/content/titleinfo/452051">${bb.t("scan-quelle")}</a>`);
  const feld = document.getElementById("kartenort");
  const schalter = document.getElementById("verweise");
  let blatt, kacheln, verweise, formen;

  // In der Übersicht zarte Linien, damit die Karte lesbar bleibt
  const staerke = () => (daten[blatt].stufen - karte.getZoom() > 2 ? 0.4 : 1);
  karte.on("zoomend", () => formen?.forEach((g) => g.ruhe()));

  const heutiger = (o) => Object.assign(document.createElement("span"), { className: "zusatz", textContent: bb.heute(o.heute, o.schreibfehler) });
  const kurzinfo = (o) => {
    const d = document.createElement("div");
    d.append(Object.assign(document.createElement("span"), { className: "quelle", textContent: o.name }), ...(o.heute ? [" ", heutiger(o)] : []));
    return d;
  };
  const inhalt = (o) => {
    const d = document.createElement("div");
    d.innerHTML = '<h2><a></a></h2><p></p>';
    d.querySelector("a").href = `ort-${o.id}.html`;
    Object.assign(d.querySelector("a"), { className: "quelle", textContent: o.name });
    if (o.heute) d.querySelector("h2").append(" ", heutiger(o));
    d.querySelector("p").textContent = bb.eintraege(o.n);
    if (o.prio) d.querySelector("p").insertAdjacentHTML("beforeend", `, ${bb.t("hoechste-prio-satz")} <span class="prio ${KLASSE[o.prio]} zusatz">(${o.prio})</span>`);
    return d;
  };

  const lade = (name) => {
    blatt = name;
    const b = daten[name];
    const ort = (x, y) => karte.unproject([x, y], b.stufen);
    kacheln?.remove();
    verweise?.remove();
    const grenzen = L.latLngBounds(ort(0, 0), ort(b.breite, b.hoehe));
    karte.setMinZoom(-1).setMaxZoom(b.stufen + 1).setMaxBounds(grenzen.pad(0.15));
    kacheln = L.tileLayer(`${bb.wurzel}scans/karten/${name}/{z}/{x}_{y}.webp`, { tileSize: b.kachel, minNativeZoom: 0, minZoom: -1, maxNativeZoom: b.stufen, maxZoom: b.stufen + 1, noWrap: true, bounds: grenzen }).addTo(karte);
    karte.fitBounds(grenzen, { animate: false });
    karte.setMinZoom(Math.min(karte.getZoom(), b.stufen));

    formen = new Map();
    verweise = L.layerGroup();
    for (const o of b.orte) {
      const teile = [];
      if (o.rahmen) {
        const [x, y, w, h, grad] = o.rahmen;
        const c = Math.cos((grad * Math.PI) / 180), s = Math.sin((grad * Math.PI) / 180);
        teile.push(L.polygon([[-w, -h], [w, -h], [w, h], [-w, h]].map(([p, q]) => ort(x + (p * c - q * s) / 2, y + (p * s + q * c) / 2)), RAHMEN));
      } else if (o.punkt) {
        teile.push(L.circle(ort(...o.punkt), { ...KREIS, radius: RADIUS / 2 ** b.stufen }));
      } else {
        for (const f of o.flaechen) teile.push(L.polygon(f.map((p) => ort(...p)), RAHMEN));
        for (const [x0, y0, x1, y1] of o.namen) teile.push(L.rectangle([ort(x0, y0), ort(x1, y1)], { ...RAHMEN, weight: 1, fillOpacity: 0.04 }));
      }
      const g = L.featureGroup(teile).bindTooltip(() => kurzinfo(o), { sticky: true }).bindPopup(() => inhalt(o), { minWidth: 200 });
      const grund = teile.map((t) => ({ ...t.options }));
      const hervor = (an) => teile.forEach((t, i) => t.setStyle(an ? { ...AKTIV, dashArray: null } : { weight: grund[i].weight * staerke(), fillOpacity: grund[i].fillOpacity, dashArray: grund[i].dashArray ?? null }));
      hervor(false);
      g.ruhe = () => g.isPopupOpen() || hervor(false);
      g.on("mouseover popupopen", () => hervor(true)).on("mouseout", () => g.isPopupOpen() || hervor(false)).on("popupclose", () => hervor(false));
      g.addTo(verweise);
      formen.set(o.id, g);
    }
    if (schalter.checked) verweise.addTo(karte);

    document.querySelectorAll("[data-blatt]").forEach((d) => { d.hidden = d.dataset.blatt !== name; });
    document.querySelector(`[name=blatt][value=${name}]`).checked = true;
    document.getElementById("kartenorte").replaceChildren(...b.orte.flatMap((o) => [new Option(o.name), ...(o.heute ? [Object.assign(new Option(), { value: bb.heutiger(o.heute), label: `${o.name} ${bb.heute(o.heute, o.schreibfehler)}` })] : [])]));
    const erkannt = b.orte.filter((o) => o.rahmen).length;
    document.getElementById("kartenzahl").textContent = name === "staedte" ? bb.t("staedte-zahl", erkannt, b.orte.length - erkannt) : bb.t("ruhr-zahl", b.orte.length);
    feld.value = "";
  };

  const zeige = (id) => {
    const g = formen.get(id);
    if (!g) return;
    if (!schalter.checked) { schalter.checked = true; verweise.addTo(karte); }
    karte.setView(g.getBounds().getCenter(), Math.max(karte.getZoom(), daten[blatt].stufen - 1), { animate: false });
    g.openPopup(g.getBounds().getCenter());
  };

  const folge = () => {
    const [name, id] = bb.marke().split("/");
    const ziel = Object.hasOwn(daten, name) ? name : "staedte";
    if (ziel !== blatt) lade(ziel);
    if (id) zeige(id);
  };

  document.querySelectorAll("[name=blatt]").forEach((r) => r.addEventListener("change", () => { history.replaceState(null, "", `#${r.value}`); lade(r.value); }));
  schalter.addEventListener("change", () => (schalter.checked ? verweise.addTo(karte) : verweise.remove()));
  // Name der Quelle oder heutiger Name
  const finde = (wort, passt) => daten[blatt].orte.find((x) => [x.name, ...(x.heute ?? [])].flatMap(bb.formen).some((f) => passt(f, wort)));
  const suche = () => {
    const wort = bb.glatt(feld.value);
    if (!wort) return;
    const o = finde(wort, (f, w) => f === w);
    if (o) { history.replaceState(null, "", `#${blatt}/${o.id}`); zeige(o.id); }
  };
  feld.addEventListener("input", suche);
  document.getElementById("kartenfilter").addEventListener("submit", (e) => {
    e.preventDefault();
    const wort = bb.glatt(feld.value);
    const o = wort && finde(wort, (f, w) => f.startsWith(w));
    if (o) { feld.value = o.name; suche(); } else if (wort) document.getElementById("kartenzahl").textContent = bb.t("nicht-verknuepft", feld.value.trim());
  });
  window.addEventListener("hashchange", folge);
  folge();
  window.druckkarte = karte;
})();
