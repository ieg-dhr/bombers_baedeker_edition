// Zitierhinweise: Abrufdatum, Kopieren und der Hinweis zum angewählten Eintrag
(() => {
  const heute = new Date().toLocaleDateString(document.documentElement.lang === "de" ? "de-DE" : "en-GB", { day: "numeric", month: document.documentElement.lang === "de" ? "numeric" : "long", year: "numeric" });
  const fertig = (absatz) => {
    absatz.querySelector(".abruf").textContent = bb.t("abgerufen", heute);
    const knopf = document.createElement("button");
    Object.assign(knopf, { type: "button", className: "kopie", textContent: bb.t("kopieren") });
    knopf.setAttribute("aria-live", "polite");
    knopf.addEventListener("click", async () => {
      try {
        await navigator.clipboard.writeText(absatz.textContent.replace(/\s+/g, " ").trim());
        knopf.textContent = bb.t("kopiert");
      } catch { // Zwischenablage gesperrt: den Text zum Kopieren von Hand markieren
        getSelection().selectAllChildren(absatz);
        return;
      }
      setTimeout(() => { knopf.textContent = bb.t("kopieren"); }, 2000);
    });
    absatz.after(knopf);
  };
  const seite = document.querySelector(".zitat .zitattext");
  fertig(seite);

  // Eintrag: Der Hinweis steht nur bei dem Eintrag, auf den die Adresse zeigt
  let kasten;
  const zeige = () => {
    kasten?.remove();
    const eintrag = document.getElementById(bb.marke());
    if (!eintrag?.dataset.titel) return;
    const seiten = eintrag.dataset.seiten;
    const adresse = `${document.querySelector("link[rel=canonical]").href}#${eintrag.id}`;
    kasten = document.createElement("aside");
    kasten.className = "eintragszitat";
    kasten.lang = document.documentElement.lang;
    kasten.setAttribute("aria-label", bb.t("zitieren"));
    kasten.innerHTML = '<p class="zitattext"><a></a>, <a></a><span class="abruf"></span>.</p>';
    const titel = bb.t("zitat-eintrag", eintrag.dataset.titel, document.querySelector("h1").textContent.trim());
    kasten.firstChild.prepend(bb.t("zitat-ort", titel, bb.t(seiten.includes("–") ? "zitat-seiten" : "zitat-seite", seiten), document.body.dataset.stand));
    [document.body.dataset.doi, adresse].forEach((ziel, i) => Object.assign(kasten.querySelectorAll("a")[i], { href: ziel, textContent: ziel }));
    eintrag.append(kasten);
    fertig(kasten.firstChild);
  };
  window.addEventListener("hashchange", zeige);
  zeige();
})();
