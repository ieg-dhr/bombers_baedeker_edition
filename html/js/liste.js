// Ortsliste eingrenzen
(() => {
  const feld = document.querySelector("[data-filter]");
  const nur = document.querySelector("[data-nur]");
  const zeilen = [...document.querySelectorAll(`${feld.dataset.filter} tbody tr`)];
  const zahl = document.querySelector("[data-anzahl]");
  const filtern = () => {
    const wort = feld.value.trim().toLowerCase();
    let n = 0;
    for (const z of zeilen) {
      const da = z.dataset.text.includes(wort) && (!nur.checked || "scans" in z.dataset);
      z.hidden = !da;
      n += da;
    }
    zahl.textContent = `${n} von ${zeilen.length}`;
  };
  feld.addEventListener("input", filtern);
  nur.addEventListener("change", filtern);
  filtern();
})();
