<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <xsl:import href="partials/rahmen.xsl"/>
    <xsl:template match="/">
        <xsl:variable name="mit" select="$orte//tei:place[number(tei:note[@type = 'eintraege']) &gt; 0]"/>
        <xsl:variable name="alle" select="sum($mit/tei:note[@type = 'eintraege']/number())"/>
        <xsl:call-template name="seite">
            <xsl:with-param name="titel" select="''"/>
            <xsl:with-param name="klasse" select="'start'"/>
            <xsl:with-param name="inhalt">
                <section class="auftakt">
                    <div class="einband">
                        <h1>The Bomber’s Baedeker</h1>
                        <p class="untertitel" lang="en">Guide to the Economic Importance of German Towns and Cities</p>
                        <p class="auflage" lang="en">2nd (1944) Edition</p>
                        <form action="suche.html" role="search">
                            <label for="q">Im Text suchen</label>
                            <div class="feld"><input id="q" name="q" type="search" placeholder="z. B. ball bearings, Zeiss, Kassel"/><button>Suchen</button></div>
                        </form>
                    </div>
                    <figure>
                        <xsl:call-template name="punktkarte">
                            <xsl:with-param name="titel" select="'Karte aller verzeichneten Orte mit Entfernungsringen um London'"/>
                            <xsl:with-param name="beschriftet" select="true()"/>
                            <xsl:with-param name="punkte" as="element(punkt)*">
                                <xsl:for-each select="$mit[tei:note/@type = 'xy']">
                                    <xsl:sort select="number(tei:note[@type = 'eintraege'])" order="descending"/>
                                    <xsl:variable name="xy" select="tokenize(tei:note[@type = 'xy'], ' ')"/>
                                    <punkt x="{$xy[1]}" y="{$xy[2]}" r="{round(1.6 + 1.0 * math:sqrt(number(tei:note[@type = 'eintraege'])), 1)}" xmlns:math="http://www.w3.org/2005/xpath-functions/math"
                                        klasse="{bb:klasse(tei:note[@type = 'prio'])}" href="{@xml:id}.html" titel="{tei:placeName}: {tei:note[@type = 'eintraege']} Einträge, {tei:note[@type = 'meilen']} miles"/>
                                </xsl:for-each>
                            </xsl:with-param>
                        </xsl:call-template>
                        <figcaption>Blick aus London: Jeder Ring steht für 100 Meilen. Größere Punkte haben mehr Einträge, dunklere die höchste Priorität. <a href="london.html">Mehr zu dieser Karte</a></figcaption>
                    </figure>
                </section>
                <section class="spalten">
                    <div>
                        <h2>Die Quelle</h2>
                        <p>Im Mai 1944 stellte die Abteilung Enemy Branch des britischen Foreign Office und des Ministry of Economic Warfare zusammen, welche Betriebe, Bahnhöfe und Kraftwerke in deutschen Städten für die Kriegswirtschaft wichtig waren. Das Handbuch verzeichnet {format-number($alle, '#.##0', 'de')} Einträge an {count($mit)} Orten, geordnet nach Branche und Priorität.</p>
                        <p>Die Quelle beschreibt Orte als Ziele. Ihre Angaben geben den Kenntnisstand und den Zweck der Verfasser wieder. Über die Menschen in den Betrieben, auch über Zwangsarbeit, sagt sie wenig.</p>
                        <p><a href="ueber.html">Über die Edition und ihre Regeln</a></p>
                    </div>
                    <div>
                        <h2>Karten von 1944</h2>
                        <p>Dem Handbuch lagen zwei Karten bei. Beide lassen sich vergrößern, und ihre Orte führen zu Scan und Transkription.</p>
                        <a class="kartenbild" href="druckkarten.html#staedte"><img src="scans/454124.webp" width="1200" height="908" loading="lazy" alt="Übersichtskarte German Industrial Towns"/><span lang="en">German Industrial Towns</span></a>
                        <a class="kartenbild" href="druckkarten.html#ruhr"><img src="scans/454127.webp" width="1200" height="764" loading="lazy" alt="Karte des Ruhrgebiets"/><span lang="en">The Ruhr</span></a>
                    </div>
                    <div>
                        <h2>Firmen verfolgen</h2>
                        <p>Neun Firmen sind probeweise über alle Orte hinweg erschlossen:</p>
                        <ul class="wortliste">
                            <xsl:for-each select="$firmen//tei:org"><li><a href="{@xml:id}.html">{tei:orgName[@type = 'main']}</a></li></xsl:for-each>
                        </ul>
                    </div>
                </section>
            </xsl:with-param>
        </xsl:call-template>
    </xsl:template>
    <xsl:decimal-format name="de" decimal-separator="," grouping-separator="."/>
</xsl:stylesheet>
