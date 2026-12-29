<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <!-- Gemeinsamer Seitenrahmen, Register und kleine Hilfsfunktionen -->
    <xsl:output method="html" html-version="5.0" encoding="UTF-8" indent="no" include-content-type="no"/>

    <xsl:variable name="orte" select="doc('../../data/indices/listplace.xml')"/>
    <xsl:variable name="firmen" select="doc('../../data/indices/listorg.xml')"/>
    <xsl:variable name="scans" select="doc('../../data/indices/scans.xml')"/>
    <!-- Sprache der Oberfläche: Deutsch liegt in html/, Englisch mit denselben Dateinamen in html/en/ -->
    <xsl:param name="sprache" as="xs:string" select="'de'"/>
    <xsl:variable name="texte" select="doc('../../register/texte.xml')"/>
    <xsl:variable name="wurzel" as="xs:string" select="if ($sprache = 'de') then '' else '../'"/>
    <!-- Kennung des Stands für CSS, Skripte und Kartendaten, siehe stand() in prepare.py -->
    <xsl:variable name="v" as="xs:string" select="'?v=' || doc('../../data/indices/stand.xml')/stand"/>
    <xsl:variable name="website" select="'https://ieg-dhr.github.io/bombers_baedeker_edition/'"/>
    <xsl:key name="t" match="t" use="@id"/>
    <xsl:key name="ort" match="tei:place" use="@xml:id"/>
    <xsl:key name="firma-zu-eintrag" match="tei:ptr" use="substring-after(@target, '#')"/>
    <xsl:key name="scan" match="s" use="string(.)"/>
    <!-- Bei einer neuen Version der TEI-Datei: DOI und Versionsnummer hier ändern, dazu in register/ueber.xml, ueber_en.xml, impressum.xml und impressum_en.xml -->
    <xsl:variable name="tei-link" select="'https://doi.org/10.5281/zenodo.25542120'"/>
    <xsl:variable name="tei-version" select="'v4'"/>
    <!-- Für die maschinenlesbaren Angaben (JSON-LD) im Kopf der Seiten -->
    <xsl:variable name="buchtitel" select="'The Bomber''s Baedeker. Guide to the Economic Importance of German Towns and Cities'"/>
    <xsl:variable name="lizenz" select="'https://creativecommons.org/licenses/by-sa/4.0/'"/>
    <xsl:variable name="ieg" select="map{'@type': 'Organization', 'name': 'Leibniz-Institut für Europäische Geschichte (IEG)', 'url': 'https://www.ieg-mainz.de/'}"/>
    <xsl:variable name="herausgeber" select="map{'@type': 'Person', 'name': 'Thorsten Wübbena', 'sameAs': 'https://orcid.org/0000-0001-8172-6097', 'affiliation': $ieg}"/>
    <!-- Was die Seiten laden und ausführen dürfen. Erlaubt ist nur die eigene Adresse. Das eine Skript direkt im
         Kopf ist über seine Prüfsumme freigegeben: Wer es ändert, muss sie neu berechnen, check_site.py prüft das. -->
    <xsl:variable name="kopfskript" select="'document.documentElement.classList.add(&quot;js&quot;)'"/>
    <xsl:variable name="csp" select="string-join((
        'default-src ''self''', 'script-src ''self'' ''wasm-unsafe-eval'' ''sha256-qOhFsq0QMV2REqNwk5hGH5bZE9SkX6gt6yeyKdYPv+U=''',
        (: OpenSeadragon 6.1.1 fügt einen kleinen Stilblock ein. Seine Prüfsumme gilt nur für diese Fassung. :)
        'style-src ''self'' ''sha256-9xTiqzfwFaL2SGb1rmr8gysEwVVjIvqWAgmZgqFqpEE=''', 'img-src ''self'' data:', 'object-src ''none''', 'base-uri ''self''', 'form-action ''self'''), '; ')"/>
    <xsl:variable name="fenster" select="(-45, -400, 970, 690)"/>

    <!-- Heutiger Name eines Ortes aus register/heutige_namen.json, leer, wenn er nicht vom Druck abweicht.
         Er ist Zutat der Edition und steht deshalb immer in eckigen Klammern: Breslau [Wrocław] -->
    <xsl:function name="bb:heute" as="xs:string">
        <xsl:param name="platz" as="element(tei:place)?"/>
        <xsl:sequence select="string($platz/tei:note[@type = 'heute'][@xml:lang = $sprache])"/>
    </xsl:function>
    <xsl:function name="bb:name" as="xs:string">
        <xsl:param name="platz" as="element(tei:place)"/>
        <xsl:sequence select="string-join(($platz/tei:placeName, bb:zusatzname($platz)[. != '']), ' ')"/>
    </xsl:function>
    <!-- Der heutige Name als Zusatz: [Wrocław], bei falsch gedruckten Namen [richtig: Glauzig] -->
    <xsl:function name="bb:schreibfehler" as="xs:boolean">
        <xsl:param name="platz" as="element(tei:place)"/>
        <xsl:sequence select="exists($platz/tei:note[@type = 'heute'][@subtype = 'schreibfehler'])"/>
    </xsl:function>
    <xsl:function name="bb:zusatzname" as="xs:string">
        <xsl:param name="platz" as="element(tei:place)"/>
        <xsl:variable name="heute" select="bb:heute($platz)"/>
        <xsl:sequence select="if ($heute = '') then '' else '[' || (if (bb:schreibfehler($platz)) then bb:t('richtig', $heute) else $heute) || ']'"/>
    </xsl:function>
    <!-- Wortlaut der Quelle, in dem Zusätze stecken können: [Ergänzungen] und das Auslassungszeichen gekürzter Namen
         werden blau. Das Element darum braucht die Klasse "quelle". Dasselbe für die Skripte: bb.faerbe in sprache.js -->
    <xsl:template name="wortlaut">
        <xsl:param name="text" as="xs:string"/>
        <xsl:analyze-string select="$text" regex="\[[^\]]*\]|…$">
            <xsl:matching-substring><span class="zusatz">{.}</span></xsl:matching-substring>
            <xsl:non-matching-substring><xsl:value-of select="."/></xsl:non-matching-substring>
        </xsl:analyze-string>
    </xsl:template>
    <!-- Region wie im Druck; was die Edition ergänzt oder berichtigt, folgt blau in eckigen Klammern -->
    <xsl:template match="tei:region | tei:region/tei:choice" mode="region"><xsl:apply-templates select="* | text()[normalize-space()]" mode="region"/></xsl:template>
    <xsl:template match="tei:reg" mode="region"/>
    <xsl:template match="tei:supplied" mode="region"><span class="zusatz" title="{bb:t('ergaenzt-fehlt')}">[{normalize-space(.)}]</span></xsl:template>
    <xsl:template match="tei:corr" mode="region"><xsl:text> </xsl:text><span class="zusatz" title="{bb:t('berichtigt-titel')}">[{normalize-space(.)}]</span></xsl:template>

    <!-- Rang der Prioritäten für Farbe und Sortierung -->
    <xsl:function name="bb:klasse" as="xs:string">
        <xsl:param name="prio" as="xs:string?"/>
        <xsl:sequence select="if ($prio = '1+') then 'p1plus' else if ($prio = ('1', '2', '3')) then concat('p', $prio) else 'p0'"/>
    </xsl:function>
    <xsl:function name="bb:prio" as="xs:string">
        <xsl:param name="item" as="element()?"/>
        <xsl:sequence select="replace(string($item/tei:measure/tei:num), '[()\s]', '')"/>
    </xsl:function>
    <xsl:function name="bb:branche" as="xs:string">
        <xsl:param name="schluessel" as="xs:string?"/>
        <xsl:sequence select="replace(replace(string($schluessel), '_', ' '), 'Textiles Rayon Pulp', 'Textiles, Rayon, Pulp')"/>
    </xsl:function>

    <!-- Texte der Oberfläche aus register/texte.xml: bb:t für reinen Text mit {1}, {2} ...,
         das Template "satz" für Text mit Links und <w n="1"/> -->
    <xsl:function name="bb:roh" as="element()">
        <xsl:param name="id" as="xs:string"/>
        <xsl:variable name="e" select="key('t', $id, $texte)/*[local-name() = $sprache]"/>
        <xsl:if test="count($e) ne 1"><xsl:message terminate="yes">register/texte.xml: Text „{$id}“ fehlt für „{$sprache}“ oder steht doppelt da.</xsl:message></xsl:if>
        <xsl:sequence select="$e"/>
    </xsl:function>
    <xsl:function name="bb:setze" as="xs:string">
        <xsl:param name="text" as="xs:string"/>
        <xsl:param name="werte" as="item()*"/>
        <xsl:value-of separator="">
            <xsl:analyze-string select="$text" regex="\{{([1-9])\}}">
                <xsl:matching-substring><xsl:sequence select="string($werte[number(regex-group(1))])"/></xsl:matching-substring>
                <xsl:non-matching-substring><xsl:sequence select="."/></xsl:non-matching-substring>
            </xsl:analyze-string>
        </xsl:value-of>
    </xsl:function>
    <xsl:function name="bb:t" as="xs:string">
        <xsl:param name="id" as="xs:string"/>
        <xsl:sequence select="string(bb:roh($id))"/>
    </xsl:function>
    <xsl:function name="bb:t" as="xs:string">
        <xsl:param name="id" as="xs:string"/>
        <xsl:param name="werte" as="item()*"/>
        <xsl:sequence select="bb:setze(bb:t($id), $werte)"/>
    </xsl:function>
    <xsl:decimal-format name="de" decimal-separator="," grouping-separator="."/>
    <xsl:function name="bb:zahl" as="xs:string">
        <xsl:param name="n" as="xs:numeric"/>
        <xsl:sequence select="if ($sprache = 'de') then format-number($n, '#.##0', 'de') else format-number($n, '#,##0')"/>
    </xsl:function>
    <xsl:function name="bb:eintraege" as="xs:string">
        <xsl:param name="n" as="xs:string"/>
        <xsl:sequence select="if ($n = '1') then bb:t('eintrag') else bb:t('eintraege', $n)"/>
    </xsl:function>
    <xsl:function name="bb:seitenzahl" as="xs:string">
        <xsl:param name="n" as="xs:string?"/>
        <xsl:sequence select="translate(string($n), '[]', '')"/>
    </xsl:function>
    <xsl:template name="satz">
        <xsl:param name="id" as="xs:string"/>
        <xsl:param name="w1" as="item()*"/>
        <xsl:variable name="roh" select="bb:roh($id)"/>
        <xsl:apply-templates select="$roh/node()" mode="satz"><xsl:with-param name="w1" select="$w1" tunnel="yes"/></xsl:apply-templates>
    </xsl:template>
    <xsl:template match="w" mode="satz"><xsl:param name="w1" as="item()*" tunnel="yes"/><xsl:sequence select="$w1"/></xsl:template>
    <xsl:template match="*" mode="satz"><xsl:element name="{local-name()}"><xsl:copy-of select="@*"/><xsl:apply-templates mode="satz"/></xsl:element></xsl:template>

    <!-- Vollständige Adresse einer Seite; $website oben ist die einzige Stelle, an der sie festgelegt ist -->
    <xsl:function name="bb:adresse" as="xs:string">
        <xsl:param name="datei" as="xs:string"/>
        <xsl:sequence select="bb:adresse($datei, $sprache)"/>
    </xsl:function>
    <xsl:function name="bb:adresse" as="xs:string">
        <xsl:param name="datei" as="xs:string"/>
        <xsl:param name="in" as="xs:string"/>
        <xsl:sequence select="$website || (if ($in = 'de') then '' else 'en/') || (if ($datei = 'index.html') then '' else $datei)"/>
    </xsl:function>

    <!-- Seitenangabe für Zitate: 381 oder 381–384 -->
    <xsl:function name="bb:zitatseiten" as="xs:string">
        <xsl:param name="von" as="xs:string"/>
        <xsl:param name="bis" as="xs:string"/>
        <xsl:sequence select="if ($von = $bis) then bb:t('zitat-seite', $von) else bb:t('zitat-seiten', $von || '–' || $bis)"/>
    </xsl:function>
    <xsl:template name="zitat">
        <xsl:param name="id" as="xs:string"/>
        <xsl:param name="titel" select="''"/>
        <xsl:param name="seiten" select="''"/>
        <xsl:param name="datei" as="xs:string"/>
        <p class="zitattext">{bb:t($id, ($titel, $seiten, $tei-version))}<a href="{$tei-link}">{$tei-link}</a>, <a href="{bb:adresse($datei)}">{bb:adresse($datei)}</a><span class="abruf"/>.</p>
    </xsl:template>

    <xsl:template name="seite">
        <xsl:param name="datei" as="xs:string"/>
        <xsl:param name="titel" as="xs:string"/>
        <xsl:param name="aktiv" select="''"/>
        <xsl:param name="klasse" select="''"/>
        <xsl:param name="beschreibung" select="bb:t('beschreibung')"/>
        <xsl:param name="skripte" select="()"/>
        <xsl:param name="stile" select="()"/>
        <xsl:param name="meta" as="node()*"/>
        <xsl:param name="daten" as="map(*)?"/>
        <xsl:param name="fehlerseite" select="false()"/>
        <xsl:param name="inhalt"/>
        <xsl:variable name="adresse" select="bb:adresse($datei)"/>
        <xsl:variable name="voller-titel" select="string-join(($titel[. != ''], 'The Bomber''s Baedeker'), ' – ')"/>
        <xsl:variable name="andere" select="if ($sprache = 'de') then 'en' else 'de'"/>
        <html lang="{$sprache}">
            <head>
                <meta charset="utf-8"/>
                <meta http-equiv="Content-Security-Policy" content="{$csp}"/>
                <meta name="viewport" content="width=device-width, initial-scale=1"/>
                <title>{$voller-titel}</title>
                <!-- Vor dem ersten Anzeigen, damit das Menü auf dem Telefon nicht erst aufklappt -->
                <script><xsl:value-of select="$kopfskript"/></script>
                <meta name="description" content="{$beschreibung}"/>
                <xsl:choose>
                    <!-- Die Fehlerseite erscheint unter beliebigen Adressen, deshalb gelten ihre Verweise ab der Startadresse -->
                    <xsl:when test="$fehlerseite"><base href="{$website}"/><meta name="robots" content="noindex"/></xsl:when>
                    <xsl:otherwise>
                        <link rel="canonical" href="{$adresse}"/>
                        <xsl:for-each select="('de', 'en')"><link rel="alternate" hreflang="{.}" href="{bb:adresse($datei, .)}"/></xsl:for-each>
                        <meta property="og:type" content="website"/>
                        <meta property="og:site_name" content="The Bomber's Baedeker"/>
                        <meta property="og:title" content="{$voller-titel}"/>
                        <meta property="og:description" content="{$beschreibung}"/>
                        <meta property="og:url" content="{$adresse}"/>
                        <meta property="og:image" content="{$website}images/vorschau.png"/>
                        <meta property="og:locale" content="{if ($sprache = 'de') then 'de_DE' else 'en_GB'}"/>
                        <xsl:sequence select="$meta"/>
                        <xsl:if test="exists($daten)"><script type="application/ld+json"><xsl:value-of select="serialize($daten, map{'method': 'json'})"/></script></xsl:if>
                    </xsl:otherwise>
                </xsl:choose>
                <link rel="icon" href="{$wurzel}images/zeichen.svg" type="image/svg+xml"/>
                <xsl:for-each select="$stile"><link rel="stylesheet" href="{$wurzel}{.}{$v}"/></xsl:for-each>
                <link rel="stylesheet" href="{$wurzel}css/stil.css{$v}"/>
            </head>
            <body class="{$klasse}" data-stand="{$tei-version}" data-doi="{$tei-link}">
                <xsl:if test="not($fehlerseite)"><a class="sprung" href="#inhalt">{bb:t('zum-inhalt')}</a></xsl:if>
                <header class="deckel">
                    <a class="marke quelle" href="index.html">The Bomber's Baedeker</a>
                    <button class="menue" type="button" aria-expanded="false" aria-controls="menue">{bb:t('menue')}</button>
                    <nav id="menue" aria-label="{bb:t('hauptmenue')}">
                        <xsl:for-each select="('orte', 'firmen', 'karte', 'druckkarten', 'london', 'suche', 'ueber')">
                            <a href="{.}.html">
                                <xsl:if test=". = $aktiv"><xsl:attribute name="aria-current">page</xsl:attribute></xsl:if>
                                <xsl:value-of select="bb:t('nav-' || .)"/>
                            </a>
                        </xsl:for-each>
                    </nav>
                    <a class="sprache" lang="{$andere}" hreflang="{$andere}" href="{if ($sprache = 'de') then 'en/' else '../'}{if ($fehlerseite) then '' else $datei}" title="{bb:t('andere-sprache-titel')}">{bb:t('andere-sprache')}</a>
                </header>
                <!-- Steht auf jeder Seite, check_site.py prüft das -->
                <aside class="prototyp" aria-label="{bb:t('prototyp-hinweis')}">
                    <span><xsl:call-template name="satz"><xsl:with-param name="id" select="'prototyp'"/></xsl:call-template></span>
                    <span><span class="probe schwarz"/>{bb:t('legende-schwarz')}</span>
                    <span><span class="probe"/>{bb:t('legende-blau')}</span>
                </aside>
                <main id="inhalt"><xsl:sequence select="$inhalt"/></main>
                <footer>
                    <nav aria-label="{bb:t('rechtliches')}">
                        <xsl:for-each select="('impressum', 'datenschutz')">
                            <a href="{.}.html">
                                <xsl:if test=". = $aktiv"><xsl:attribute name="aria-current">page</xsl:attribute></xsl:if>
                                <xsl:value-of select="bb:t(.)"/>
                            </a>
                        </xsl:for-each>
                    </nav>
                    <p><xsl:call-template name="satz"><xsl:with-param name="id" select="'fuss-status'"/></xsl:call-template></p>
                    <p><xsl:call-template name="satz"><xsl:with-param name="id" select="'fuss-rechte'"/><xsl:with-param name="w1"><a href="{$tei-link}">{bb:t('tei-version', $tei-version)}</a></xsl:with-param></xsl:call-template></p>
                </footer>
                <!-- Texte, die die Skripte dieser Seite brauchen -->
                <xsl:variable name="namen" select="$skripte ! replace(., '^.*/|\.m?js$', '')"/>
                <script type="application/json" id="texte">{{<xsl:value-of select="$texte//t[tokenize(@js, ' ') = $namen]/concat('&quot;', @id, '&quot;:&quot;', replace(bb:t(@id), '([&quot;\\])', '\\$1'), '&quot;')" separator=","/>}}</script>
                <xsl:for-each select="'js/sprache.js', $skripte"><script src="{$wurzel}{.}{$v}" type="{if (ends-with(., '.mjs')) then 'module' else 'text/javascript'}"/></xsl:for-each>
            </body>
        </html>
    </xsl:template>

    <!-- Links zu Normdaten -->
    <xsl:template name="normdaten">
        <xsl:param name="von" as="element()"/>
        <xsl:if test="$von/tei:idno">
            <ul class="normdaten">
                <xsl:for-each select="$von/tei:idno">
                    <xsl:variable name="ziel" select="
                        if (@type = 'GND') then concat('https://d-nb.info/gnd/', .)
                        else if (@type = 'Wikidata') then concat('https://www.wikidata.org/wiki/', .)
                        else if (@type = 'GeoNames') then concat('https://www.geonames.org/', .)
                        else concat('https://pm20.zbw.eu/folder/', .)"/>
                    <li><a href="{$ziel}"><xsl:value-of select="if (@type = 'PM20') then bb:t('pm20') else concat(@type, ' ', .)"/>{@n ! (' (' || . || ')')}</a></li>
                </xsl:for-each>
            </ul>
        </xsl:if>
    </xsl:template>

    <!-- Karte mit Punkten; $punkte: Folge von Elementen <punkt x y r klasse href titel/> -->
    <xsl:template name="punktkarte">
        <xsl:param name="punkte" as="element(punkt)*"/>
        <xsl:param name="titel" as="xs:string"/>
        <xsl:param name="klasse" select="'punktkarte'"/>
        <xsl:param name="ringe" select="true()"/>
        <xsl:param name="beschriftet" select="false()"/>
        <xsl:param name="ausschnitt" select="$fenster"/>
        <xsl:variable name="viele" select="count($punkte) gt 50"/>
        <xsl:if test="$viele"><a class="sprung" href="#nach-karte">{bb:t('karte-ueberspringen')}</a></xsl:if>
        <svg xmlns="http://www.w3.org/2000/svg" class="{$klasse}" viewBox="{$ausschnitt}" role="group" aria-label="{$titel}">
            <image href="{$wurzel}karten/basis.svg{$v}" x="{$fenster[1]}" y="{$fenster[2]}" width="{$fenster[3]}" height="{$fenster[4]}"/>
            <xsl:if test="$ringe">
                <g class="ringe">
                    <xsl:for-each select="1 to 9"><circle cx="0" cy="0" r="{. * 100}"/></xsl:for-each>
                    <xsl:if test="$beschriftet">
                        <xsl:for-each select="1 to 8"><text x="{if (. le 6) then round(. * 78.8) else round(. * 95.6)}" y="{if (. le 6) then round(. * -61.6) else round(. * 29.2)}">{. * 100}</text></xsl:for-each>
                    </xsl:if>
                </g>
                <g class="mitte"><circle cx="0" cy="0" r="4"/><text x="0" y="20">London</text></g>
            </xsl:if>
            <g class="punkte">
                <xsl:for-each select="$punkte">
                    <a href="{@href}"><title><xsl:value-of select="@titel"/></title><circle cx="{@x}" cy="{@y}" r="{@r}" class="{@klasse}"/></a>
                </xsl:for-each>
            </g>
        </svg>
        <xsl:if test="$viele"><span id="nach-karte" tabindex="-1"/></xsl:if>
    </xsl:template>
</xsl:stylesheet>
