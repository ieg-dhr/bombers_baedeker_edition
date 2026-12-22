<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <!-- Zielkarte, Karten des Drucks, weitere Seiten, Blick aus London, Suche und Über die Edition -->
    <xsl:import href="partials/rahmen.xsl"/>
    <xsl:template match="/">
        <!-- Orte mit einer Anmerkung des DH Lab zu falschen Koordinaten -->
        <xsl:variable name="hinweis" select="$orte//tei:place[doc(concat('../data/editions/', @xml:id, '.xml'))//tei:placeName/tei:note[@type = 'editorial']]"/>
        <xsl:result-document href="karte.html">
            <xsl:call-template name="seite">
                <xsl:with-param name="titel" select="'Zielkarte'"/>
                <xsl:with-param name="aktiv" select="'karte'"/>
                <xsl:with-param name="klasse" select="'karte'"/>
                <xsl:with-param name="stile" select="'vendor/leaflet/leaflet.css'"/>
                <xsl:with-param name="skripte" select="('vendor/leaflet/leaflet.js', 'js/karte.js')"/>
                <xsl:with-param name="inhalt">
                    <div class="kartenraum">
                        <form id="kartenfilter" aria-label="Karte filtern">
                            <h1>Zielkarte</h1>
                            <fieldset id="f-prio"><legend>Priorität</legend>
                                <xsl:for-each select="('1+|1+|herausragend wichtig', '1|1|großes Werk einer Hauptindustrie', '2|2|kleineres Werk einer Haupt- oder großes einer Nebenindustrie', '3|3|eher geringe Bedeutung', '-|0|kaum Bedeutung oder zu wenig bekannt')">
                                    <xsl:variable name="t" select="tokenize(., '\|')"/>
                                    <label><input type="checkbox" value="{$t[1]}" checked=""/><span class="prio {bb:klasse($t[1])}">({$t[1]})</span> {$t[3]}</label>
                                </xsl:for-each>
                            </fieldset>
                            <fieldset id="f-branche"><legend>Branche</legend><p class="knoepfe"><button type="button" data-alle="1">alle</button> <button type="button" data-alle="0">keine</button></p></fieldset>
                            <p id="kartenzahl" role="status"/>
                            <p class="klein">Die Quelle gibt Koordinaten nur für Orte an, auf 5 Bogenminuten genau. Punkte zeigen deshalb den Ort, nicht das Werk. {count($orte//tei:place[not(tei:location) and number(tei:note[@type='eintraege']) &gt; 0])} Orte mit Einträgen haben keine Koordinaten und fehlen hier. Die Karte zeigt Küsten und Flüsse ohne Grenzen.<xsl:variable name="falsch" select="$hinweis[number(tei:note[@type='eintraege']) &gt; 0]"/><xsl:if test="$falsch"> Bei <xsl:for-each select="$falsch"><xsl:if test="position() &gt; 1">{if (position() = last()) then ' und ' else ', '}</xsl:if><a href="{@xml:id}.html">{tei:placeName}</a></xsl:for-each> liegen schon die gedruckten Koordinaten weit neben dem Ort, der Punkt also auch.</xsl:if></p>
                        </form>
                        <div id="karte"/>
                    </div>
                </xsl:with-param>
            </xsl:call-template>
        </xsl:result-document>

        <xsl:variable name="abw" select="$orte//tei:place[tei:note[@type = 'luftlinie'] and tei:note[@type = 'meilen']][abs(number(tei:note[@type = 'luftlinie']) - number(tei:note[@type = 'meilen'])) &gt; 15]"/>
        <xsl:variable name="messbar" select="$orte//tei:place[tei:note[@type = 'luftlinie'] and tei:note[@type = 'meilen']]"/>
        <xsl:variable name="genau" select="$messbar[abs(number(tei:note[@type = 'luftlinie']) - number(tei:note[@type = 'meilen'])) &lt;= 5]"/>
        <xsl:result-document href="london.html">
            <xsl:call-template name="seite">
                <xsl:with-param name="titel" select="'Blick aus London'"/>
                <xsl:with-param name="aktiv" select="'london'"/>
                <xsl:with-param name="klasse" select="'london'"/>
                <xsl:with-param name="inhalt">
                    <div class="kopfzeile">
                        <h1>Blick aus London</h1>
                        <p class="gross">Zu jedem Ort nennt das Handbuch die Entfernung von London. Die Zahlen sind Luftlinien in englischen Meilen, und sie sind erstaunlich genau: {count($genau)} von {count($messbar)} weichen höchstens fünf Meilen von der Berechnung ab.</p>
                    </div>
                    <figure class="breit">
                        <xsl:call-template name="punktkarte">
                            <xsl:with-param name="titel" select="'Orte in ihrer Entfernung von London, Abweichungen hervorgehoben'"/>
                            <xsl:with-param name="beschriftet" select="true()"/>
                            <xsl:with-param name="klasse" select="'punktkarte ruhig'"/>
                            <xsl:with-param name="punkte" as="element(punkt)*">
                                <xsl:for-each select="$messbar">
                                    <xsl:sort select="abs(number(tei:note[@type = 'meilen']) - number(tei:note[@type = 'luftlinie']))"/>
                                    <xsl:variable name="d" select="number(tei:note[@type = 'meilen']) - number(tei:note[@type = 'luftlinie'])"/>
                                    <xsl:variable name="xy" select="tokenize(tei:note[@type = 'xy'], ' ')"/>
                                    <punkt x="{$xy[1]}" y="{$xy[2]}" r="{if (abs($d) &gt; 15) then 6 else 2.6}" klasse="{if (abs($d) &gt; 15) then 'abweichung' else 'treffer'}" href="{@xml:id}.html" titel="{tei:placeName}: gedruckt {tei:note[@type = 'meilen']}, berechnet {tei:note[@type = 'luftlinie']}"/>
                                </xsl:for-each>
                            </xsl:with-param>
                        </xsl:call-template>
                        <figcaption>Mittabstandstreue Karte mit London im Mittelpunkt, jeder Ring steht für 100 Meilen. Hervorgehoben sind Orte, bei denen Druck und Berechnung um mehr als 15 Meilen auseinanderliegen.</figcaption>
                    </figure>
                    <section class="kopfzeile">
                        <h2>Wo die Angaben nicht zusammenpassen</h2>
                        <p>Bei diesen {count($abw)} Orten stimmen gedruckte Entfernung und gedruckte Koordinaten nicht überein. Beide Angaben sind am Scan geprüft und stehen so im Druck. Eine von beiden ist also wohl ein Versehen der Vorlage. Die Edition hat hier nichts berichtigt.<xsl:variable name="belegt" select="$abw[@xml:id = $hinweis/@xml:id]"/><xsl:if test="$belegt"> Bei <xsl:for-each select="$belegt"><xsl:if test="position() &gt; 1">{if (position() = last()) then ' und ' else ', '}</xsl:if>{tei:placeName}</xsl:for-each> zeigt die Karte von 1944, dass die Koordinaten falsch sind. Auf den Ortsseiten steht dazu eine Anmerkung.</xsl:if></p>
                        <table class="register">
                            <thead><tr><th>Ort</th><th>Koordinaten im Druck</th><th class="zahl">Meilen im Druck</th><th class="zahl">berechnet</th><th class="zahl">Unterschied</th></tr></thead>
                            <tbody>
                                <xsl:for-each select="$abw">
                                    <xsl:sort select="abs(number(tei:note[@type = 'luftlinie']) - number(tei:note[@type = 'meilen']))" order="descending"/>
                                    <xsl:variable name="d" select="number(tei:note[@type = 'meilen']) - number(tei:note[@type = 'luftlinie'])"/>
                                    <tr>
                                        <td><a href="{@xml:id}.html">{tei:placeName}</a></td>
                                        <td>{doc(concat('../data/editions/', @xml:id, '.xml'))//tei:placeName/tei:choice/(tei:orig | tei:sic)/tei:geo}</td>
                                        <td class="zahl">{tei:note[@type = 'meilen']}</td>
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
                <xsl:with-param name="titel" select="'Karten von 1944'"/>
                <xsl:with-param name="aktiv" select="'druckkarten'"/>
                <xsl:with-param name="klasse" select="'karte'"/>
                <xsl:with-param name="beschreibung" select="'Die beiden Karten des Bomber''s Baedeker, mit den Ortsseiten verknüpft'"/>
                <xsl:with-param name="stile" select="'vendor/leaflet/leaflet.css'"/>
                <xsl:with-param name="skripte" select="('vendor/leaflet/leaflet.js', 'js/druckkarten.js')"/>
                <xsl:with-param name="inhalt">
                    <div class="kartenraum">
                        <form id="kartenfilter" aria-label="Karte wählen und Ort suchen">
                            <h1>Karten von 1944</h1>
                            <p>Beide Karten lagen dem Handbuch bei.</p>
                            <fieldset class="wahl"><legend>Karte</legend>
                                <label><input type="radio" name="blatt" value="staedte" checked=""/><span lang="en">German Industrial Towns</span></label>
                                <label><input type="radio" name="blatt" value="ruhr"/><span lang="en">The Ruhr</span></label>
                            </fieldset>
                            <p class="suchzeile"><label for="kartenort">Ort auf der Karte suchen</label>
                                <input id="kartenort" type="search" list="kartenorte" autocomplete="off" placeholder="z. B. Kassel"/><datalist id="kartenorte"/></p>
                            <p id="kartenzahl" role="status"/>
                            <p class="wahl"><label><input id="verweise" type="checkbox" checked=""/> <span>Verweise auf Ortsseiten zeigen</span></label></p>
                            <div class="klein" data-blatt="staedte">
                                <p><span class="zeichen rahmen"/> Gedruckter Name, mit der Ortsseite verknüpft. Die Karte kürzt manche Namen oder schreibt sie anders, etwa „Ilzeho“ für Itzehoe.</p>
                                <p><span class="zeichen kreis"/> Ungefähre Lage nach den Koordinaten des Handbuchs. Sie sind auf 5 Bogenminuten gerundet, der Ort kann deshalb neben dem Kreis liegen oder auf der Karte fehlen.</p>
                                <p>Blaue Zeichen sind Ergänzungen der Edition. Umgerechnet wurde über das gedruckte Gradnetz. <a href="https://gutenberg-capture.ub.uni-mainz.de/histbuch/content/pageview/454124">Karte bei der UB Mainz</a></p>
                            </div>
                            <div class="klein" data-blatt="ruhr" hidden="">
                                <p><span class="zeichen rahmen"/> Stadtfläche oder Name mit Verweis auf die Ortsseite. Sterkrade führt zu Oberhausen, wo das Handbuch es behandelt.</p>
                                <p>Die Karte zeigt, wie das Handbuch die Bezirke des Ruhrgebiets abgrenzt. Blaue Zeichen sind Ergänzungen der Edition. <a href="https://gutenberg-capture.ub.uni-mainz.de/histbuch/content/pageview/454127">Karte bei der UB Mainz</a></p>
                            </div>
                        </form>
                        <div id="karte" class="druckkarte"/>
                    </div>
                </xsl:with-param>
            </xsl:call-template>
        </xsl:result-document>

        <xsl:variable name="weitere" select="doc('../data/indices/weitere.xml')//seite"/>
        <xsl:result-document href="weitere-seiten.html">
            <xsl:call-template name="seite">
                <xsl:with-param name="titel" select="'Weitere Seiten'"/>
                <xsl:with-param name="skripte" select="('vendor/openseadragon-bin-4.1.1/openseadragon.min.js', 'js/scan.js')"/>
                <xsl:with-param name="inhalt">
                    <div class="kopfzeile">
                        <h1>Weitere Seiten</h1>
                        <p>Titelei, Vorwort, Register und Einband des Handbuchs gehören zu keinem Ort. Hier stehen sie als Scan, die Transkription enthält die <a href="{$tei-link}">TEI-Edition</a>.</p>
                    </div>
                    <xsl:for-each-group select="$weitere" group-by="@band || @art">
                        <xsl:sort select="@band"/>
                        <section class="blaetter">
                            <h2>{if (@art = 'Karten') then 'Kartenblätter' else string(@art)}, Teil {@band}</h2>
                            <xsl:if test="@art = 'Karten'"><p>Zum Vergrößern und mit Verweisen auf die Orte: <a href="druckkarten.html">Karten von 1944</a></p></xsl:if>
                            <ul>
                                <xsl:for-each select="current-group()">
                                    <xsl:variable name="s" select="key('scan', @bild, $scans)"/>
                                    <li><a href="scans/zoom/{@bild}.webp" data-scan="scans/zoom/{@bild}.webp"><img src="scans/{@bild}.webp" width="{$s/@b}" height="{$s/@h}" loading="lazy" alt="Scan der Seite {translate(@n, '[]', '')}"/></a>
                                        <span>Seite {translate(@n, '[]', '')} <a href="{@facs}">bei der UB Mainz</a></span></li>
                                </xsl:for-each>
                            </ul>
                        </section>
                    </xsl:for-each-group>
                    <dialog id="lupe" aria-label="Scan vergrößert"><form method="dialog"><button>Schließen</button></form><div id="lupe-bild"/></dialog>
                </xsl:with-param>
            </xsl:call-template>
        </xsl:result-document>

        <xsl:result-document href="suche.html">
            <xsl:call-template name="seite">
                <xsl:with-param name="titel" select="'Suche'"/>
                <xsl:with-param name="aktiv" select="'suche'"/>
                <xsl:with-param name="klasse" select="'suche'"/>
                <xsl:with-param name="sprache" select="'de'"/>
                <xsl:with-param name="skripte" select="'js/suche.mjs'"/>
                <xsl:with-param name="inhalt">
                    <div class="suchraum">
                        <form id="suchform" role="search">
                            <h1>Suche</h1>
                            <label for="q">Suchbegriff</label>
                            <input id="q" name="q" type="search" autocomplete="off" placeholder="z. B. ball bearings"/>
                            <p class="klein">Der Text ist englisch. Für eine feste Wortfolge Anführungszeichen setzen: <code>"ball bearing"</code>. Ohne Suchbegriff zeigen die Filter alle passenden Einträge.</p>
                            <div id="filter"/>
                        </form>
                        <section aria-live="polite"><p id="trefferzahl"/><ol id="treffer"/><button id="mehr" type="button" hidden="">Weitere Treffer zeigen</button></section>
                    </div>
                </xsl:with-param>
            </xsl:call-template>
        </xsl:result-document>

        <xsl:result-document href="ueber.html">
            <xsl:call-template name="seite">
                <xsl:with-param name="titel" select="'Über die Edition'"/>
                <xsl:with-param name="aktiv" select="'ueber'"/>
                <xsl:with-param name="inhalt"><div class="fliesstext"><xsl:apply-templates select="doc('../register/ueber.xml')//tei:body/node()" mode="html"/></div></xsl:with-param>
            </xsl:call-template>
        </xsl:result-document>
    </xsl:template>

    <xsl:template match="tei:head" mode="html"><xsl:element name="h{if (parent::tei:body) then 1 else 2}"><xsl:apply-templates mode="html"/></xsl:element></xsl:template>
    <xsl:template match="tei:div" mode="html"><section><xsl:apply-templates mode="html"/></section></xsl:template>
    <xsl:template match="tei:p" mode="html"><p><xsl:apply-templates mode="html"/></p></xsl:template>
    <xsl:template match="tei:list" mode="html"><ul><xsl:apply-templates select="tei:item" mode="html"/></ul></xsl:template>
    <xsl:template match="tei:item" mode="html"><li><xsl:apply-templates mode="html"/></li></xsl:template>
    <xsl:template match="tei:ref" mode="html"><a href="{@target}"><xsl:apply-templates mode="html"/></a></xsl:template>
    <xsl:template match="tei:hi" mode="html"><span class="zusatz"><xsl:apply-templates mode="html"/></span></xsl:template>
    <xsl:template match="tei:code" mode="html"><code><xsl:apply-templates mode="html"/></code></xsl:template>
</xsl:stylesheet>
