<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <xsl:import href="partials/rahmen.xsl"/>
    <xsl:template match="/">
        <xsl:call-template name="seite">
            <xsl:with-param name="titel" select="'Orte'"/>
            <xsl:with-param name="aktiv" select="'orte'"/>
            <xsl:with-param name="skripte" select="'js/liste.js'"/>
            <xsl:with-param name="inhalt">
                <div class="kopfzeile">
                    <h1>Orte</h1>
                    <p>{count(//tei:place)} Orte in der Reihenfolge des Buchs. Ortsnamen und Regionen stehen so da wie in der Quelle.</p>
                    <div class="filter">
                        <label for="ortsfilter">Liste eingrenzen</label>
                        <input id="ortsfilter" type="search" data-filter="#ortsliste" placeholder="Ort oder Region"/>
                        <label class="haken"><input type="checkbox" data-nur="scans"/> nur mit Scan</label>
                        <output data-anzahl=""/>
                    </div>
                </div>
                <table class="register" id="ortsliste">
                    <thead><tr><th>Ort</th><th>Region</th><th class="zahl">Einträge</th><th>Höchste Priorität</th><th class="zahl">Meilen ab London</th><th class="zahl">Seite</th></tr></thead>
                    <tbody>
                        <xsl:for-each select="//tei:place">
                            <xsl:variable name="n" select="tei:note"/>
                            <tr data-text="{lower-case(concat(tei:placeName, ' ', tei:region))}">
                                <xsl:if test="$n[@type = 'scans'] = 'ja'"><xsl:attribute name="data-scans"/></xsl:if>
                                <td><a href="{@xml:id}.html">{tei:placeName}</a><xsl:if test="$n[@type = 'scans'] = 'ja'"><span class="mitscan">mit Scan</span></xsl:if></td>
                                <td>{tei:region}</td>
                                <td class="zahl">{if ($n[@type = 'eintraege'] = '0') then '' else $n[@type = 'eintraege']}</td>
                                <td><xsl:if test="$n[@type = 'prio'] != ''"><span class="prio {bb:klasse($n[@type = 'prio'])}">({$n[@type = 'prio']})</span></xsl:if></td>
                                <td class="zahl">{$n[@type = 'meilen']}</td>
                                <td class="zahl">{translate($n[@type = 'seite'], '[]', '')}</td>
                            </tr>
                        </xsl:for-each>
                    </tbody>
                </table>
            </xsl:with-param>
        </xsl:call-template>
    </xsl:template>
</xsl:stylesheet>
