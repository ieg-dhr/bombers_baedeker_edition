// Scan vergrößern (OpenSeadragon) und Scans aus- oder einblenden
(() => {
  const lupe = document.getElementById("lupe");
  let betrachter;
  document.addEventListener("click", (e) => {
    const link = e.target.closest("a[data-scan]");
    if (!link || e.metaKey || e.ctrlKey || e.shiftKey || !window.OpenSeadragon) return;
    e.preventDefault();
    lupe.showModal();
    betrachter?.destroy();
    betrachter = OpenSeadragon({
      id: "lupe-bild", prefixUrl: `${bb.wurzel}vendor/openseadragon-bin-4.1.1/images/`, showNavigationControl: false,
      maxZoomPixelRatio: 3, animationTime: 0.4, tileSources: { type: "image", url: link.dataset.scan },
    });
  });
  const schalter = document.getElementById("scans-schalter");
  if (!schalter) return;
  const setze = (aus) => {
    document.body.classList.toggle("ohne-scans", aus);
    schalter.textContent = bb.t(aus ? "scans-ein" : "scans-aus");
    schalter.setAttribute("aria-pressed", aus);
    try { localStorage.setItem("ohne-scans", aus ? "1" : ""); } catch { /* ohne Speicher */ }
  };
  let gemerkt = "";
  try { gemerkt = localStorage.getItem("ohne-scans"); } catch { /* ohne Speicher */ }
  if (gemerkt) setze(true);
  schalter.addEventListener("click", () => setze(!document.body.classList.contains("ohne-scans")));
})();
