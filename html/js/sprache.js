// Wird auf jeder Seite zuerst geladen: Texte für die Skripte, der Sprachumschalter und das Menü auf dem Telefon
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

  // Der Menüknopf ist nur auf schmalen Bildschirmen zu sehen, siehe css/stil.css
  const kopf = document.querySelector(".deckel");
  const knopf = kopf.querySelector(".menue");
  const klappe = (offen) => {
    kopf.classList.toggle("offen", offen);
    knopf.setAttribute("aria-expanded", offen);
  };
  knopf.addEventListener("click", () => klappe(!kopf.classList.contains("offen")));
  kopf.addEventListener("keydown", (e) => {
    if (e.key !== "Escape" || !kopf.classList.contains("offen")) return;
    klappe(false);
    knopf.focus();
  });
})();
