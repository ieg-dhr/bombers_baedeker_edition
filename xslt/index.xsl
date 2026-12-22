<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <xsl:import href="partials/rahmen.xsl"/>
    <xsl:template match="/">
        <xsl:variable name="mit" select="$orte//tei:place[number(tei:note[@type = 'eintraege']) &gt; 0]"/>
        <xsl:variable name="alle" select="sum($mit/tei:note[@type = 'eintraege']/number())"/>
        <xsl:call-template name="seite">
            <xsl:with-param name="datei" select="'index.html'"/>
            <xsl:with-param name="titel" select="''"/>
            <xsl:with-param name="klasse" select="'start'"/>
            <xsl:with-param name="inhalt">
                <section class="auftakt">
                    <div class="einband">
                        <h1>The Bomber’s Baedeker</h1>
                        <p class="untertitel" lang="en">Guide to the Economic Importance of German Towns and Cities</p>
                        <p class="auflage" lang="en">2nd (1944) Edition</p>
                        <form action="suche.html" role="search">
                            <label for="q">{bb:t('im-text-suchen')}</label>
                            <div class="feld"><input id="q" name="q" type="search" placeholder="{bb:t('suchbeispiel')}"/><button>{bb:t('suchen')}</button></div>
                        </form>
                    </div>
                    <figure>
                        <xsl:call-template name="punktkarte">
                            <xsl:with-param name="titel" select="bb:t('start-karte')"/>
                            <xsl:with-param name="beschriftet" select="true()"/>
                            <xsl:with-param name="punkte" as="element(punkt)*">
                                <xsl:for-each select="$mit[tei:note/@type = 'xy']">
                                    <xsl:sort select="number(tei:note[@type = 'eintraege'])" order="descending"/>
                                    <xsl:variable name="xy" select="tokenize(tei:note[@type = 'xy'], ' ')"/>
                                    <punkt x="{$xy[1]}" y="{$xy[2]}" r="{round(1.6 + 1.0 * math:sqrt(number(tei:note[@type = 'eintraege'])), 1)}" xmlns:math="http://www.w3.org/2005/xpath-functions/math"
                                        klasse="{bb:klasse(tei:note[@type = 'prio'])}" href="{@xml:id}.html" titel="{bb:t('start-punkt', (tei:placeName, bb:eintraege(tei:note[@type = 'eintraege']), string(tei:note[@type = 'meilen'])))}"/>
                                </xsl:for-each>
                            </xsl:with-param>
                        </xsl:call-template>
                        <figcaption><xsl:call-template name="satz"><xsl:with-param name="id" select="'start-legende'"/></xsl:call-template></figcaption>
                    </figure>
                </section>
                <section class="spalten">
                    <div>
                        <h2>{bb:t('start-quelle')}</h2>
                        <p>{bb:t('start-quelle-1', (bb:zahl($alle), count($mit)))}</p>
                        <p>{bb:t('start-quelle-2')}</p>
                        <p><a href="ueber.html">{bb:t('start-regeln')}</a></p>
                    </div>
                    <div>
                        <h2>{bb:t('nav-druckkarten')}</h2>
                        <p>{bb:t('start-karten')}</p>
                        <a class="kartenbild" href="druckkarten.html#staedte"><img src="{$wurzel}scans/454124.webp" width="1200" height="908" loading="lazy" alt="{bb:t('start-staedte')}"/><span lang="en">German Industrial Towns</span></a>
                        <a class="kartenbild" href="druckkarten.html#ruhr"><img src="{$wurzel}scans/454127.webp" width="1200" height="764" loading="lazy" alt="{bb:t('start-ruhr')}"/><span lang="en">The Ruhr</span></a>
                    </div>
                    <div>
                        <h2>{bb:t('start-firmen')}</h2>
                        <p>{bb:t('start-firmen-1')}</p>
                        <ul class="wortliste">
                            <xsl:for-each select="$firmen//tei:org"><li><a href="{@xml:id}.html">{tei:orgName[@type = 'main']}</a></li></xsl:for-each>
                        </ul>
                    </div>
                </section>
            </xsl:with-param>
        </xsl:call-template>
    </xsl:template>
</xsl:stylesheet>
