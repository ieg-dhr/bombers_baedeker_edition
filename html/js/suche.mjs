// Volltextsuche mit Pagefind; jeder Eintrag des Handbuchs ist ein eigener Treffer
const pagefind = await import("../pagefind/pagefind.js");
await pagefind.options({ excerptLength: 34 });
await pagefind.init();

// Namen der Filter in Index und Adresszeile, in beiden Sprachen gleich, und ihre Beschriftung
const GRUPPEN = { Priorität: "prioritaet", Branche: "branche", Firma: "firma", Region: "filter-region" };
const HINWEIS = { Branche: "filter-einheitlich", Region: "filter-regionen" }; // was hier vom Wortlaut des Drucks abweicht
const KLASSE = { "1+": "p1plus", 1: "p1", 2: "p2", 3: "p3", "-": "p0" };
const RANG = ["(1+)", "(1)", "(2)", "(3)", "(-)", "ohne Angabe"];
const feld = document.getElementById("q");
const kasten = document.getElementById("filter");
const liste = document.getElementById("treffer");
const zahl = document.getElementById("trefferzahl");
const mehr = document.getElementById("mehr");
const heutiger = document.getElementById("heutiger-name");

// Auf schmalen Bildschirmen sind die Filter zugeklappt, sonst stünden die Treffer weit unten
const filterkasten = document.getElementById("filterkasten");
const schmal = matchMedia("(max-width: 60rem)");
const klappe = () => { filterkasten.open = !schmal.matches; };
schmal.addEventListener("change", klappe);
klappe();
let ergebnisse = [], gezeigt = 0, lauf = 0;

const adresse = new URLSearchParams(location.search);
feld.value = adresse.get("q") ?? "";
const alle = await pagefind.filters();
for (const g of Object.keys(GRUPPEN)) {
  const werte = Object.entries(alle[g] ?? {});
  werte.sort(g === "Priorität" ? (a, b) => RANG.indexOf(a[0]) - RANG.indexOf(b[0]) : (a, b) => a[0].localeCompare(b[0], "de"));
  const d = document.createElement("details");
  const vorwahl = adresse.getAll(g);
  d.open = g === "Priorität" || g === "Branche" || vorwahl.length > 0;
  d.innerHTML = `<summary>${bb.t(GRUPPEN[g])}</summary>${HINWEIS[g] ? `<p class="zusatz klein">${bb.t(HINWEIS[g])}</p>` : ""}<div class="rolle"></div>`;
  for (const [w] of werte) {
    const l = document.createElement("label");
    l.innerHTML = '<input type="checkbox"> <span></span> <span class="anzahl"></span>';
    Object.assign(l.firstChild, { name: g, value: w, checked: vorwahl.includes(w) });
    l.children[1].textContent = w === "ohne Angabe" ? bb.t("ohne-angabe") : w;
    d.lastChild.append(l);
  }
  kasten.append(d);
}

const zeigen = async () => {
  const dieser = lauf;
  const teil = await Promise.all(ergebnisse.slice(gezeigt, gezeigt + 20).map((r) => r.data()));
  if (dieser !== lauf) return;
  for (const t of teil) {
    const li = document.createElement("li");
    li.innerHTML = '<p class="kopf"><a lang="en"></a></p><p class="ort-zeile"></p><p class="auszug" lang="en"></p>';
    const a = li.querySelector("a");
    a.href = t.meta.ziel;
    a.textContent = t.meta.title;
    bb.faerbe(a);
    // [2] statt (2): Priorität in der Edition ergänzt
    if (t.meta.prio) li.querySelector(".kopf").append(Object.assign(document.createElement("span"), { className: `prio ${KLASSE[t.meta.prio.slice(1, -1)]} ${t.meta.prio.startsWith("[") ? "zusatz" : "quelle"}`, textContent: t.meta.prio, title: t.meta.prio.startsWith("[") ? bb.t("prio-ergaenzt") : "" }));
    const ort = t.meta.ort ? Object.assign(document.createElement("span"), { className: "quelle", textContent: t.meta.ort }) : bb.t(t.meta.art === "vorwort" ? "vorwort-treffer" : "ortsbeschreibung");
    li.querySelector(".ort-zeile").append(ort, ["", t.meta.branche, bb.t("seite-im-satz", t.meta.seite)].filter((x) => x !== undefined).join(", "));
    li.querySelector(".auszug").innerHTML = t.excerpt.replace("[Im Druck:]", bb.t("im-druck"));
    bb.faerbe(li.querySelector(".auszug"));
    liste.append(li);
  }
  gezeigt += teil.length;
  mehr.hidden = gezeigt >= ergebnisse.length;
};

// Findet Pagefind ein Wort nicht, kürzt es das Wort, bis etwas passt, im Extremfall auf einen Buchstaben.
// Deshalb gilt hier: Das Wort, sein Anfang oder eine gebeugte Form muss in der Wortliste der Quelle stehen.
const ENDUNG = /^.?(s|es|ed|d|ies|ied|ing|ings|er|ers|ity|ities|ly|al|ation|ations|ment|ments|ive|ion|ions)$/;
const glatt = (s) => s.toLowerCase().replaceAll("ß", "ss").normalize("NFD").replace(/\p{M}/gu, "");
let wortliste;
const bekannt = async (eingabe) => {
  const gesucht = glatt(eingabe).split(/[\s"]+/).filter((w) => /^\p{L}{4,}$/u.test(w));
  if (!gesucht.length) return true;
  wortliste ??= await bb.daten("daten/woerter.json"); // erst laden, wenn jemand sucht
  return gesucht.every((w) => wortliste.some((v) => {
    let n = 0;
    while (n < w.length && w[n] === v[n]) n++;
    return n >= w.length * 0.6 || (n >= 3 && ENDUNG.test(w.slice(n)));
  }));
};

// Der Suchindex enthält nur den Text der Quelle. Sucht jemand einen heutigen Namen, steht über den Treffern,
// wie der Ort in der Quelle heißt.
let namen;
const zeigeHeutige = async (wort, dieser) => {
  const q = bb.glatt(wort);
  let passend = [];
  if (q.length > 2) {
    namen ??= await bb.daten("daten/heute.json");
    if (dieser !== lauf) return;
    passend = namen.filter(([, , , formen]) => formen.split(" | ").some((f) => f === q || (q.length > 3 && (f.startsWith(q) || q.split(" ").includes(f)))));
  }
  heutiger.replaceChildren(...passend.slice(0, 5).map(([id, name, heute, , schreibfehler]) => {
    const p = Object.assign(document.createElement("p"), { className: "zusatz" });
    const kurz = name.replace(/\s*[(/].*$/, "");
    const ort = Object.assign(document.createElement("a"), { className: "quelle", href: `ort-${id}.html`, textContent: name });
    const im_text = Object.assign(document.createElement("a"), { href: `?q=${encodeURIComponent(kurz)}`, textContent: bb.t("heute-suchen", kurz) });
    p.append(`${bb.t(schreibfehler ? "richtig-treffer" : "heute-treffer")} ${bb.heute(heute)}. ${bb.t("heute-quelle")} `, ort, ". ", im_text);
    return p;
  }));
};

const suchen = async () => {
  const dieser = ++lauf;
  const wort = feld.value.trim();
  const filter = {}, neu = new URLSearchParams();
  if (wort) neu.set("q", wort);
  for (const i of kasten.querySelectorAll("input:checked")) {
    ((filter[i.name] ??= { any: [] }).any).push(i.value);
    neu.append(i.name, i.value);
  }
  history.replaceState(null, "", neu.size ? `?${neu}` : location.pathname);
  const leer = !wort && !Object.keys(filter).length;
  zeigeHeutige(wort, dieser);
  const antwort = leer ? null : wort && !(await bekannt(wort)) ? { results: [], filters: {} } : await pagefind.search(wort || null, { filters: filter });
  if (dieser !== lauf) return;
  liste.replaceChildren();
  ergebnisse = antwort?.results ?? [];
  gezeigt = 0;
  mehr.hidden = true;
  for (const i of kasten.querySelectorAll("input")) {
    i.parentNode.lastChild.textContent = (antwort ? antwort.filters : alle)[i.name]?.[i.value] ?? 0;
  }
  zahl.textContent = leer ? "" : ergebnisse.length === 0 ? bb.t("kein-treffer")
    : ergebnisse.length === 1 ? bb.t("ein-treffer") : bb.t("n-treffer", bb.zahl(ergebnisse.length));
  await zeigen();
};

let pause;
feld.addEventListener("input", () => { clearTimeout(pause); pause = setTimeout(suchen, 220); });
kasten.addEventListener("change", suchen);
document.getElementById("suchform").addEventListener("submit", (e) => { e.preventDefault(); suchen(); });
mehr.addEventListener("click", zeigen);
await suchen();
document.body.dataset.bereit = "";
