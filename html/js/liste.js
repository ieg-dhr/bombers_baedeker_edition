// Ortsliste eingrenzen
(() => {
  const feld = document.querySelector("[data-filter]");
  const zeilen = [...document.querySelectorAll(`${feld.dataset.filter} tbody tr`)];
  const zahl = document.querySelector("[data-anzahl]");
  const filtern = () => {
    const wort = feld.value.trim().toLowerCase();
    let n = 0;
    for (const z of zeilen) {
      const da = z.dataset.text.includes(wort);
      z.hidden = !da;
      n += da;
    }
    zahl.textContent = bb.t("n-von-m", n, zeilen.length);
  };
  feld.addEventListener("input", filtern);
  filtern();
})();
