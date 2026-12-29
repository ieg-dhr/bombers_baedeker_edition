// Wird auf jeder Seite zuerst geladen: Texte für die Skripte, der Sprachumschalter und das Menü auf dem Telefon
(() => {
  const texte = JSON.parse(document.getElementById("texte").textContent);
  const sprache = document.documentElement.lang;
  // Die Texte stehen in register/texte.xml, {1}, {2} ... sind Platzhalter
  const t = (id, ...werte) => texte[id].replace(/\{(\d)\}/g, (_, i) => werte[i - 1]);
  const skript = document.currentScript.src;
  const wurzel = new URL("..", skript).href; // html/, auch für die Seiten in html/en/
  // Vergleichsform für Namen, passend zu suchform() in pyscripts/prepare.py: "Wrocław" -> "wroclaw", "Köln" -> "koln"
  const glatt = (s) => s.toLowerCase().replaceAll("ß", "ss").replaceAll("ł", "l").normalize("NFD").replace(/\p{M}/gu, "").replace(/[^\p{L}\p{N}]+/gu, " ").trim();
  const umlaute = (s) => s.normalize("NFC").toLowerCase().replaceAll("ä", "ae").replaceAll("ö", "oe").replaceAll("ü", "ue");
  window.bb = {
    t,
    glatt,
    formen: (name) => [glatt(name), glatt(umlaute(name))], // "Köln" -> "koln" und "koeln"
    // Heutiger Name [deutsch, englisch]: Zutat der Edition, deshalb immer in eckigen Klammern und mit der Klasse "zusatz".
    // Ist der Name im Druck falsch geschrieben, steht "richtig:" davor.
    heutiger: (namen) => namen[sprache === "de" ? 0 : 1],
    heute: (namen, schreibfehler) => (namen ? `[${schreibfehler ? t("richtig", bb.heutiger(namen)) : bb.heutiger(namen)}]` : ""),
    // Wortlaut der Quelle steht schwarz. Was in eckigen Klammern steht oder mit "…" gekürzt ist, stammt aus der Edition und
    // wird blau. Der Auszug eines Treffers kann mitten in einer Klammer beginnen.
    faerbe: (element) => {
      element.classList.add("quelle");
      let offen = element.textContent.match(/[[\]]/)?.[0] === "]";
      const lauf = document.createTreeWalker(element, NodeFilter.SHOW_TEXT);
      const stellen = [];
      while (lauf.nextNode()) stellen.push(lauf.currentNode);
      for (const stelle of stellen) {
        const teile = [];
        for (const stueck of stelle.data.split(/(\[|\]|…$)/).filter(Boolean)) {
          offen ||= stueck === "[";
          const blau = offen || stueck === "…";
          if (stueck === "]") offen = false;
          if (teile.at(-1)?.blau === blau) teile.at(-1).text += stueck;
          else teile.push({ blau, text: stueck });
        }
        stelle.replaceWith(...teile.map(({ blau, text }) => (blau ? Object.assign(document.createElement("span"), { className: "zusatz", textContent: text }) : text)));
      }
      return element;
    },
    // Sprungmarke der Adresse; ungültige Zeichenfolgen wie "#100%" zählen als keine
    marke: () => { try { return decodeURIComponent(location.hash.slice(1)); } catch { return ""; } },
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
