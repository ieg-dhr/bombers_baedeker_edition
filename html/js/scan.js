// Scan vergrößern (OpenSeadragon) und Scans aus- oder einblenden
(() => {
  const lupe = document.getElementById("lupe");
  const bild = document.getElementById("lupe-bild");
  let betrachter, bibliothek;
  // OpenSeadragon wird erst geladen, wenn jemand einen Scan vergrößert
  const lade = () => bibliothek ??= new Promise((ja, nein) => {
    const s = document.createElement("script");
    Object.assign(s, { src: `${bb.wurzel}vendor/openseadragon-6.1.1/openseadragon.min.js`, onload: ja, onerror: nein });
    document.head.append(s);
  });
  document.addEventListener("click", async (e) => {
    const link = e.target.closest("a[data-scan]");
    if (!link || e.metaKey || e.ctrlKey || e.shiftKey) return;
    e.preventDefault();
    try { await lade(); } catch { location.href = link.href; return; } // dann eben das Bild allein
    if (!lupe.open) lupe.showModal();
    betrachter?.destroy();
    betrachter = OpenSeadragon({
      element: bild, showNavigationControl: false,
      maxZoomPixelRatio: 3, animationTime: 0.4, tileSources: { type: "image", url: link.dataset.scan },
    });
    betrachter.canvas.setAttribute("role", "img");
    betrachter.canvas.setAttribute("aria-label", link.querySelector("img").alt);
  });
  lupe.addEventListener("click", (e) => {
    const faktor = Number(e.target.closest("[data-zoom]")?.dataset.zoom);
    if (faktor && betrachter) betrachter.viewport.zoomBy(faktor).applyConstraints();
  });
  const schalter = document.getElementById("scans-schalter");
  if (!schalter) return;
  const setze = (aus) => {
    document.body.classList.toggle("ohne-scans", aus);
    schalter.textContent = bb.t(aus ? "scans-ein" : "scans-aus");
    try { localStorage.setItem("ohne-scans", aus ? "1" : ""); } catch { /* ohne Speicher */ }
  };
  let gemerkt = "";
  try { gemerkt = localStorage.getItem("ohne-scans"); } catch { /* ohne Speicher */ }
  if (gemerkt) setze(true);
  schalter.addEventListener("click", () => setze(!document.body.classList.contains("ohne-scans")));
})();
