// Wird auf jeder Seite zuerst geladen: Texte für die Skripte und der Sprachumschalter
(() => {
  const texte = JSON.parse(document.getElementById("texte").textContent);
  const sprache = document.documentElement.lang;
  // Die Texte stehen in register/texte.xml, {1}, {2} ... sind Platzhalter
  const t = (id, ...werte) => texte[id].replace(/\{(\d)\}/g, (_, i) => werte[i - 1]);
  const skript = document.currentScript.src;
  const wurzel = new URL("..", skript).href; // html/, auch für die Seiten in html/en/
  window.bb = {
    t,
    wurzel,
    daten: (pfad) => fetch(wurzel + pfad + new URL(skript).search).then((r) => r.json()), // mit derselben Kennung ?v=... wie die Skripte
    zahl: (n) => n.toLocaleString(sprache),
    eintraege: (n) => (n === 1 ? t("eintrag") : t("eintraege", n.toLocaleString(sprache))),
  };

  // Beim Wechsel der Sprache bleiben Suche, Filter und Eintrag erhalten
  document.querySelector(".sprache").addEventListener("click", (e) => {
    const link = e.currentTarget;
    link.href = link.getAttribute("href").replace(/[?#].*$/, "") + location.search + location.hash;
  });
})();
