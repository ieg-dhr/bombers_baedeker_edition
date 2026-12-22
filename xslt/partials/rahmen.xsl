<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <!-- Gemeinsamer Seitenrahmen, Register und kleine Hilfsfunktionen -->
    <xsl:output method="html" html-version="5.0" encoding="UTF-8" indent="no"/>

    <xsl:variable name="orte" select="doc('../../data/indices/listplace.xml')"/>
    <xsl:variable name="firmen" select="doc('../../data/indices/listorg.xml')"/>
    <xsl:variable name="scans" select="doc('../../data/indices/scans.xml')"/>
    <xsl:key name="ort" match="tei:place" use="@xml:id"/>
    <xsl:key name="firma-zu-eintrag" match="tei:ptr" use="substring-after(@target, '#')"/>
    <xsl:key name="scan" match="s" use="string(.)"/>
    <!-- Bei einer neuen Version der TEI-Datei: DOI hier und Versionsnummer in der Fußzeile ändern -->
    <xsl:variable name="tei-link" select="'https://doi.org/10.5281/zenodo.25521563'"/>
    <xsl:variable name="fenster" select="(-45, -400, 970, 690)"/>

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

    <xsl:template name="seite">
        <xsl:param name="titel" as="xs:string"/>
        <xsl:param name="aktiv" select="''"/>
        <xsl:param name="klasse" select="''"/>
        <xsl:param name="beschreibung" select="'Online-Edition des britischen Zielhandbuchs von 1944'"/>
        <xsl:param name="sprache" select="'de'"/>
        <xsl:param name="skripte" select="()"/>
        <xsl:param name="stile" select="()"/>
        <xsl:param name="inhalt"/>
        <html lang="{$sprache}">
            <head>
                <meta charset="utf-8"/>
                <meta name="viewport" content="width=device-width, initial-scale=1"/>
                <title>{if ($titel = '') then '' else concat($titel, ' – ')}The Bomber's Baedeker</title>
                <meta name="description" content="{$beschreibung}"/>
                <link rel="icon" href="images/zeichen.svg" type="image/svg+xml"/>
                <xsl:for-each select="$stile"><link rel="stylesheet" href="{.}"/></xsl:for-each>
                <link rel="stylesheet" href="css/stil.css"/>
            </head>
            <body class="{$klasse}">
                <a class="sprung" href="#inhalt">Zum Inhalt</a>
                <header class="deckel">
                    <a class="marke" href="index.html">The Bomber's Baedeker</a>
                    <nav aria-label="Hauptmenü">
                        <xsl:for-each select="('orte|Orte', 'firmen|Firmen', 'karte|Zielkarte', 'druckkarten|Karten von 1944', 'london|Blick aus London', 'suche|Suche', 'ueber|Über die Edition')">
                            <xsl:variable name="z" select="substring-before(., '|')"/>
                            <a href="{$z}.html">
                                <xsl:if test="$z = $aktiv"><xsl:attribute name="aria-current">page</xsl:attribute></xsl:if>
                                <xsl:value-of select="substring-after(., '|')"/>
                            </a>
                        </xsl:for-each>
                    </nav>
                </header>
                <main id="inhalt"><xsl:sequence select="$inhalt"/></main>
                <footer>
                    <p>Prototyp des DH Lab am Leibniz-Institut für Europäische Geschichte, Dezember 2026. Firmenzuordnungen und Normdaten sind Vorschläge und noch nicht bestätigt.</p>
                    <p>Text: <a href="{$tei-link}">TEI-Edition, Version v3</a>, CC BY-SA 4.0. Maßgebliche Vorlage und Scans: <a href="https://gutenberg-capture.ub.uni-mainz.de/histbuch/content/titleinfo/452051">Universitätsbibliothek Mainz</a>, gemeinfrei. Aufgebaut auf <a href="https://github.com/acdh-oeaw/dse-static-cookiecutter">dse-static</a>.</p>
                </footer>
                <xsl:for-each select="$skripte"><script src="{.}" type="{if (ends-with(., '.mjs')) then 'module' else 'text/javascript'}"/></xsl:for-each>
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
                    <li><a href="{$ziel}"><xsl:value-of select="if (@type = 'PM20') then 'Pressemappe 20. Jahrhundert' else concat(@type, ' ', .)"/></a></li>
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
        <svg xmlns="http://www.w3.org/2000/svg" class="{$klasse}" viewBox="{$ausschnitt}" role="img" aria-label="{$titel}">
            <image href="karten/basis.svg" x="{$fenster[1]}" y="{$fenster[2]}" width="{$fenster[3]}" height="{$fenster[4]}"/>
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
                    <a href="{@href}"><circle cx="{@x}" cy="{@y}" r="{@r}" class="{@klasse}"><title><xsl:value-of select="@titel"/></title></circle></a>
                </xsl:for-each>
            </g>
        </svg>
    </xsl:template>
</xsl:stylesheet>
