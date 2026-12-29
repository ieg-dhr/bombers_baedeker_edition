<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <!-- Zielkarte, Karten des Drucks, weitere Seiten, Blick aus London, Suche, Über die Edition, Impressum und Datenschutz -->
    <xsl:import href="partials/druckseite.xsl"/>
    <xsl:template match="/">
        <!-- Orte mit einer Anmerkung der Edition zu falschen Koordinaten -->
        <xsl:variable name="hinweis" select="$orte//tei:place[doc(concat('../data/editions/', @xml:id, '.xml'))//tei:placeName/tei:note[@type = 'editorial']]"/>
        <xsl:result-document href="karte.html">
            <xsl:call-template name="seite">
                <xsl:with-param name="datei" select="'karte.html'"/>
                <xsl:with-param name="titel" select="bb:t('nav-karte')"/>
                <xsl:with-param name="aktiv" select="'karte'"/>
                <xsl:with-param name="beschreibung" select="bb:t('karte-beschreibung')"/>
                <xsl:with-param name="klasse" select="'karte'"/>
                <xsl:with-param name="stile" select="'vendor/leaflet/leaflet.css'"/>
                <xsl:with-param name="skripte" select="('vendor/leaflet/leaflet.js', 'js/karte.js')"/>
                <xsl:with-param name="inhalt">
                    <div class="kartenraum">
                        <h1>{bb:t('nav-karte')}</h1>
                        <form id="kartenfilter" aria-label="{bb:t('karte-filtern')}">
                            <noscript><p class="ohne-js"><xsl:call-template name="satz"><xsl:with-param name="id" select="'ohne-js-karte'"/></xsl:call-template></p></noscript>
                            <fieldset id="f-prio"><legend>{bb:t('prioritaet')}</legend>
                                <xsl:for-each select="('1+', '1', '2', '3', '-')">
                                    <label><input type="checkbox" value="{.}" checked=""/><span class="prio {bb:klasse(.)} quelle">({.})</span> {bb:t('stufe-' || (if (. = '1+') then '1plus' else if (. = '-') then '0' else .))}</label>
                                </xsl:for-each>
                            </fieldset>
                            <fieldset id="f-branche"><legend>{bb:t('branche')}</legend><p class="zusatz klein">{bb:t('filter-einheitlich')}</p><p class="knoepfe"><button type="button" data-alle="1">{bb:t('alle')}</button> <button type="button" data-alle="0">{bb:t('keine')}</button></p></fieldset>
                            <p id="kartenzahl" role="status"/>
                            <details id="ortswahl"><summary>{bb:t('karte-liste')}</summary><ul/></details>
                            <p class="klein">{bb:t('karte-hinweis', count($orte//tei:place[not(tei:location) and number(tei:note[@type='eintraege']) &gt; 0]))}<xsl:variable name="falsch" select="$hinweis[number(tei:note[@type='eintraege']) &gt; 0]"/><xsl:if test="$falsch"><xsl:call-template name="satz"><xsl:with-param name="id" select="'karte-falsch'"/><xsl:with-param name="w1"><xsl:for-each select="$falsch"><xsl:if test="position() &gt; 1">{if (position() = last()) then bb:t('und') else ', '}</xsl:if><a class="quelle" href="{@xml:id}.html">{tei:placeName}</a></xsl:for-each></xsl:with-param></xsl:call-template></xsl:if></p>
                        </form>
                        <div id="karte" role="region" aria-label="{bb:t('karte-bereich')}"/>
                    </div>
                </xsl:with-param>
            </xsl:call-template>
        </xsl:result-document>

        <xsl:variable name="abw" select="$orte//tei:place[tei:note[@type = 'luftlinie'] and tei:note[@type = 'meilen']][abs(number(tei:note[@type = 'luftlinie']) - number(tei:note[@type = 'meilen'])) &gt; 15]"/>
        <xsl:variable name="messbar" select="$orte//tei:place[tei:note[@type = 'luftlinie'] and tei:note[@type = 'meilen']]"/>
        <xsl:variable name="genau" select="$messbar[abs(number(tei:note[@type = 'luftlinie']) - number(tei:note[@type = 'meilen'])) &lt;= 5]"/>
        <xsl:result-document href="london.html">
            <xsl:call-template name="seite">
                <xsl:with-param name="datei" select="'london.html'"/>
                <xsl:with-param name="titel" select="bb:t('nav-london')"/>
                <xsl:with-param name="aktiv" select="'london'"/>
                <xsl:with-param name="beschreibung" select="bb:t('london-beschreibung')"/>
                <xsl:with-param name="klasse" select="'london'"/>
                <xsl:with-param name="inhalt">
                    <div class="kopfzeile">
                        <h1>{bb:t('nav-london')}</h1>
                        <p class="gross">{bb:t('london-text', (count($genau), count($messbar)))}</p>
                    </div>
                    <figure class="breit">
                        <xsl:call-template name="punktkarte">
                            <xsl:with-param name="titel" select="bb:t('london-karte')"/>
                            <xsl:with-param name="beschriftet" select="true()"/>
                            <xsl:with-param name="klasse" select="'punktkarte ruhig'"/>
                            <xsl:with-param name="punkte" as="element(punkt)*">
                                <xsl:for-each select="$messbar">
                                    <!-- Hervorgehobene Orte zuletzt, damit sie über den anderen Punkten liegen, sonst alphabetisch -->
                                    <xsl:sort select="if (abs(number(tei:note[@type = 'meilen']) - number(tei:note[@type = 'luftlinie'])) &gt; 15) then 1 else 0"/>
                                    <xsl:sort select="tei:placeName" lang="de"/>
                                    <xsl:variable name="d" select="number(tei:note[@type = 'meilen']) - number(tei:note[@type = 'luftlinie'])"/>
                                    <xsl:variable name="xy" select="tokenize(tei:note[@type = 'xy'], ' ')"/>
                                    <punkt x="{$xy[1]}" y="{$xy[2]}" r="{if (abs($d) &gt; 15) then 6 else 2.6}" klasse="{if (abs($d) &gt; 15) then 'abweichung' else 'treffer'}" href="{@xml:id}.html" titel="{bb:t('london-punkt', (tei:placeName, tei:note[@type = 'meilen'], tei:note[@type = 'luftlinie']))}"/>
                                </xsl:for-each>
                            </xsl:with-param>
                        </xsl:call-template>
                        <figcaption>{bb:t('london-legende')}</figcaption>
                    </figure>
                    <section class="kopfzeile">
                        <h2>{bb:t('london-abweichung')}</h2>
                        <p>{bb:t('london-abweichung-text', count($abw))}<xsl:variable name="belegt" select="$abw[@xml:id = $hinweis/@xml:id]"/><xsl:if test="$belegt"><xsl:call-template name="satz"><xsl:with-param name="id" select="'london-belegt'"/><xsl:with-param name="w1"><xsl:for-each select="$belegt"><xsl:if test="position() &gt; 1">{if (position() = last()) then bb:t('und') else ', '}</xsl:if><span class="quelle">{tei:placeName}</span></xsl:for-each></xsl:with-param></xsl:call-template></xsl:if></p>
                        <table class="register">
                            <thead><tr><th>{bb:t('ort')}</th><th>{bb:t('koord-druck')}</th><th class="zahl">{bb:t('meilen-im-druck')}</th><th class="zahl">{bb:t('berechnet')}</th><th class="zahl">{bb:t('unterschied')}</th></tr></thead>
                            <tbody>
                                <xsl:for-each select="$abw">
                                    <xsl:sort select="tei:placeName" lang="de"/>
                                    <xsl:variable name="d" select="number(tei:note[@type = 'meilen']) - number(tei:note[@type = 'luftlinie'])"/>
                                    <tr>
                                        <td><a class="quelle" href="{@xml:id}.html">{tei:placeName}</a></td>
                                        <td class="quelle">{doc(concat('../data/editions/', @xml:id, '.xml'))//tei:placeName/tei:choice/(tei:orig | tei:sic)/tei:geo}</td>
                                        <td class="zahl quelle">{tei:note[@type = 'meilen']}</td>
                                        <td class="zahl zusatz">{tei:note[@type = 'luftlinie']}</td>
                                        <td class="zahl zusatz">{if ($d &gt; 0) then '+' else '−'}{abs($d)}</td>
                                    </tr>
                                </xsl:for-each>
                            </tbody>
                        </table>
                    </section>
                </xsl:with-param>
            </xsl:call-template>
        </xsl:result-document>

        <xsl:result-document href="druckkarten.html">
            <xsl:call-template name="seite">
                <xsl:with-param name="datei" select="'druckkarten.html'"/>
                <xsl:with-param name="titel" select="bb:t('nav-druckkarten')"/>
                <xsl:with-param name="aktiv" select="'druckkarten'"/>
                <xsl:with-param name="klasse" select="'karte'"/>
                <xsl:with-param name="beschreibung" select="bb:t('druckkarten-beschreibung')"/>
                <xsl:with-param name="stile" select="'vendor/leaflet/leaflet.css'"/>
                <xsl:with-param name="skripte" select="('vendor/leaflet/leaflet.js', 'js/druckkarten.js')"/>
                <xsl:with-param name="inhalt">
                    <div class="kartenraum">
                        <h1>{bb:t('nav-druckkarten')}</h1>
                        <form id="kartenfilter" aria-label="{bb:t('druckkarten-form')}">
                            <noscript><p class="ohne-js"><xsl:call-template name="satz"><xsl:with-param name="id" select="'ohne-js-druckkarten'"/></xsl:call-template></p></noscript>
                            <p>{bb:t('druckkarten-text')}</p>
                            <fieldset class="wahl"><legend>{bb:t('karte-wort')}</legend>
                                <label><input type="radio" name="blatt" value="staedte" checked=""/><span class="quelle" lang="en">German Industrial Towns</span></label>
                                <label><input type="radio" name="blatt" value="ruhr"/><span class="quelle" lang="en">The Ruhr</span></label>
                            </fieldset>
                            <p class="suchzeile"><label for="kartenort">{bb:t('druckkarten-suche')}</label>
                                <input id="kartenort" type="search" list="kartenorte" autocomplete="off" placeholder="{bb:t('druckkarten-beispiel')}"/><datalist id="kartenorte"/></p>
                            <p id="kartenzahl" role="status"/>
                            <p class="wahl"><label><input id="verweise" type="checkbox" checked=""/> <span>{bb:t('druckkarten-verweise')}</span></label></p>
                            <div class="klein" data-blatt="staedte">
                                <p><span class="zeichen rahmen"/> {bb:t('staedte-rahmen')}</p>
                                <p><span class="zeichen kreis"/> {bb:t('staedte-kreis')}</p>
                                <p>{bb:t('staedte-blau')} <a href="https://gutenberg-capture.ub.uni-mainz.de/histbuch/content/pageview/454124">{bb:t('karte-bei-der-ub')}</a></p>
                            </div>
                            <div class="klein" data-blatt="ruhr" hidden="">
                                <p><span class="zeichen rahmen"/> {bb:t('ruhr-rahmen')}</p>
                                <p>{bb:t('ruhr-blau')} <a href="https://gutenberg-capture.ub.uni-mainz.de/histbuch/content/pageview/454127">{bb:t('karte-bei-der-ub')}</a></p>
                            </div>
                        </form>
                        <div id="karte" class="druckkarte" role="region" aria-label="{bb:t('druckkarten-bereich')}"/>
                    </div>
                </xsl:with-param>
            </xsl:call-template>
        </xsl:result-document>

        <xsl:variable name="weitere" select="doc('../data/indices/weitere.xml')//seite"/>
        <xsl:result-document href="weitere-seiten.html">
            <xsl:call-template name="seite">
                <xsl:with-param name="datei" select="'weitere-seiten.html'"/>
                <xsl:with-param name="titel" select="bb:t('weitere')"/>
                <xsl:with-param name="beschreibung" select="bb:t('weitere-beschreibung')"/>
                <xsl:with-param name="skripte" select="'js/scan.js'"/>
                <xsl:with-param name="inhalt">
                    <div class="kopfzeile">
                        <h1>{bb:t('weitere')}</h1>
                        <p><xsl:call-template name="satz"><xsl:with-param name="id" select="'weitere-text'"/><xsl:with-param name="w1"><a href="{$tei-link}">{bb:t('tei-edition')}</a></xsl:with-param></xsl:call-template></p>
                    </div>
                    <xsl:for-each-group select="$weitere" group-by="@band || @art">
                        <xsl:sort select="@band"/>
                        <section class="blaetter">
                            <h2>{bb:t('teil', (bb:t('art-' || @art), @band))}</h2>
                            <xsl:if test="@art = 'Karten'"><p>{bb:t('weitere-karten')} <a href="druckkarten.html">{bb:t('nav-druckkarten')}</a></p></xsl:if>
                            <xsl:if test="@art = ('Vorwort', 'Register')"><p>{bb:t('weitere-als-text')} <a href="{lower-case(@art)}.html">{bb:t(lower-case(@art) || '-titel')}</a></p></xsl:if>
                            <ul>
                                <xsl:for-each select="current-group()">
                                    <xsl:variable name="s" select="key('scan', @bild, $scans)"/>
                                    <li><a href="{$wurzel}scans/zoom/{@bild}.webp" data-scan="{$wurzel}scans/zoom/{@bild}.webp"><img src="{$wurzel}scans/{@bild}.webp" width="{$s/@b}" height="{$s/@h}" loading="lazy" alt="{bb:t('scan-der-seite', bb:seitenzahl(@n))}"/></a>
                                        <span>{bb:t('seite', bb:seitenzahl(@n))} <a href="{@facs}">{bb:t('bei-der-ub')}</a></span></li>
                                </xsl:for-each>
                            </ul>
                        </section>
                    </xsl:for-each-group>
                    <xsl:call-template name="lupe"/>
                </xsl:with-param>
            </xsl:call-template>
        </xsl:result-document>

        <xsl:result-document href="suche.html">
            <xsl:call-template name="seite">
                <xsl:with-param name="datei" select="'suche.html'"/>
                <xsl:with-param name="titel" select="bb:t('nav-suche')"/>
                <xsl:with-param name="aktiv" select="'suche'"/>
                <xsl:with-param name="beschreibung" select="bb:t('suche-beschreibung')"/>
                <xsl:with-param name="klasse" select="'suche'"/>
                <xsl:with-param name="skripte" select="'js/suche.mjs'"/>
                <xsl:with-param name="inhalt">
                    <div class="suchraum">
                        <form id="suchform" role="search">
                            <h1>{bb:t('nav-suche')}</h1>
                            <noscript><p class="ohne-js"><xsl:call-template name="satz"><xsl:with-param name="id" select="'ohne-js-suche'"/></xsl:call-template></p></noscript>
                            <label for="q">{bb:t('suchbegriff')}</label>
                            <input id="q" name="q" type="search" autocomplete="off" placeholder="{bb:t('suche-beispiel')}"/>
                            <!-- Auf schmalen Bildschirmen zugeklappt, damit die Treffer gleich zu sehen sind, siehe suche.mjs -->
                            <details id="filterkasten" open="">
                                <summary>{bb:t('filter-hilfe')}</summary>
                                <p class="klein"><xsl:call-template name="satz"><xsl:with-param name="id" select="'suche-hinweis'"/></xsl:call-template></p>
                                <div id="filter"/>
                            </details>
                        </form>
                        <section aria-label="{bb:t('trefferliste')}"><p id="trefferzahl" role="status"/><div id="heutiger-name"/><ol id="treffer"/><button id="mehr" type="button" hidden="">{bb:t('mehr-treffer')}</button></section>
                    </div>
                </xsl:with-param>
            </xsl:call-template>
        </xsl:result-document>

        <xsl:result-document href="ueber.html">
            <xsl:call-template name="seite">
                <xsl:with-param name="datei" select="'ueber.html'"/>
                <xsl:with-param name="titel" select="bb:t('nav-ueber')"/>
                <xsl:with-param name="aktiv" select="'ueber'"/>
                <xsl:with-param name="beschreibung" select="bb:t('ueber-beschreibung')"/>
                <xsl:with-param name="skripte" select="'js/zitat.js'"/>
                <xsl:with-param name="inhalt">
                    <div class="fliesstext">
                        <xsl:apply-templates select="doc(if ($sprache = 'de') then '../register/ueber.xml' else '../register/ueber_en.xml')//tei:body/node()" mode="html"/>
                        <section class="zitat" id="zitieren">
                            <h2>{bb:t('zitieren')}</h2>
                            <p>{bb:t('zitieren-hinweis')}</p>
                            <p>{bb:t('zitieren-ueber')}</p>
                            <xsl:call-template name="zitat"><xsl:with-param name="id" select="'zitat-edition'"/><xsl:with-param name="datei" select="'index.html'"/></xsl:call-template>
                        </section>
                    </div>
                </xsl:with-param>
            </xsl:call-template>
        </xsl:result-document>

        <xsl:for-each select="('impressum', 'datenschutz')">
            <xsl:variable name="name" select="."/>
            <xsl:result-document href="{$name}.html">
                <xsl:call-template name="seite">
                    <xsl:with-param name="datei" select="$name || '.html'"/>
                    <xsl:with-param name="titel" select="bb:t($name)"/>
                    <xsl:with-param name="aktiv" select="$name"/>
                    <xsl:with-param name="beschreibung" select="bb:t($name || '-beschreibung')"/>
                    <xsl:with-param name="inhalt">
                        <div class="fliesstext rechtstext">
                            <xsl:apply-templates select="doc('../register/' || $name || (if ($sprache = 'de') then '' else '_en') || '.xml')//tei:body/node()" mode="html"/>
                        </div>
                    </xsl:with-param>
                </xsl:call-template>
            </xsl:result-document>
        </xsl:for-each>

        <!-- Einmal für beide Sprachen: Fehlerseite und Seitenübersicht für Suchmaschinen -->
        <xsl:if test="$sprache = 'de'">
            <xsl:result-document href="404.html">
                <xsl:call-template name="seite">
                    <xsl:with-param name="datei" select="'404.html'"/>
                    <xsl:with-param name="titel" select="'Seite nicht gefunden'"/>
                    <xsl:with-param name="fehlerseite" select="true()"/>
                    <xsl:with-param name="inhalt">
                        <div class="fliesstext">
                            <h1>Seite nicht gefunden</h1>
                            <p>Unter dieser Adresse gibt es keine Seite. Vielleicht hilft die <a href="orte.html">Ortsliste</a> oder die <a href="suche.html">Suche</a> weiter.</p>
                            <section lang="en">
                                <h2>Page not found</h2>
                                <p>There is no page at this address. The <a href="en/orte.html">list of places</a> or the <a href="en/suche.html">search</a> may help.</p>
                            </section>
                        </div>
                    </xsl:with-param>
                </xsl:call-template>
            </xsl:result-document>
            <xsl:result-document href="sitemap.xml" method="xml" indent="yes">
                <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
                    <xsl:for-each select="('index', 'orte', 'firmen', 'karte', 'druckkarten', 'london', 'suche', 'ueber', 'vorwort', 'register', 'weitere-seiten', 'impressum', 'datenschutz', $firmen//tei:org/@xml:id, $orte//tei:place/@xml:id) ! (. || '.html')">
                        <xsl:variable name="datei" select="."/>
                        <xsl:for-each select="('de', 'en')">
                            <url><loc>{bb:adresse($datei, .)}</loc></url>
                        </xsl:for-each>
                    </xsl:for-each>
                </urlset>
            </xsl:result-document>
        </xsl:if>
    </xsl:template>

    <xsl:template match="tei:head" mode="html"><xsl:element name="h{1 + count(ancestor::tei:div)}"><xsl:apply-templates mode="html"/></xsl:element></xsl:template>
    <xsl:template match="tei:div" mode="html"><section><xsl:apply-templates mode="html"/></section></xsl:template>
    <xsl:template match="tei:p" mode="html"><p><xsl:apply-templates mode="html"/></p></xsl:template>
    <xsl:template match="tei:list" mode="html"><ul><xsl:apply-templates select="tei:item" mode="html"/></ul></xsl:template>
    <xsl:template match="tei:item" mode="html"><li><xsl:apply-templates mode="html"/></li></xsl:template>
    <xsl:template match="tei:ref" mode="html"><a href="{@target}"><xsl:apply-templates mode="html"/></a></xsl:template>
    <xsl:template match="tei:lb" mode="html"><br/></xsl:template>
    <xsl:template match="tei:hi" mode="html"><span class="zusatz"><xsl:apply-templates mode="html"/></span></xsl:template>
    <xsl:template match="tei:quote" mode="html"><span class="quelle" lang="en"><xsl:apply-templates mode="html"/></span></xsl:template>
    <xsl:template match="tei:code" mode="html"><code><xsl:apply-templates mode="html"/></code></xsl:template>
</xsl:stylesheet>
