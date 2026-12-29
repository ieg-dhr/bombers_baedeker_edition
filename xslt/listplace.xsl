<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <xsl:import href="partials/rahmen.xsl"/>
    <xsl:template match="/">
        <xsl:call-template name="seite">
            <xsl:with-param name="datei" select="'orte.html'"/>
            <xsl:with-param name="titel" select="bb:t('nav-orte')"/>
            <xsl:with-param name="aktiv" select="'orte'"/>
            <xsl:with-param name="beschreibung" select="bb:t('orte-beschreibung', count(//tei:place))"/>
            <xsl:with-param name="skripte" select="'js/liste.js'"/>
            <xsl:with-param name="inhalt">
                <div class="kopfzeile">
                    <h1>{bb:t('nav-orte')}</h1>
                    <p>{bb:t('orte-text', count(//tei:place))} <xsl:call-template name="satz"><xsl:with-param name="id" select="'orte-heute'"/></xsl:call-template></p>
                    <div class="filter">
                        <label for="ortsfilter">{bb:t('orte-filter')}</label>
                        <input id="ortsfilter" type="search" data-filter="#ortsliste" placeholder="{bb:t('orte-beispiel')}"/>
                        <output data-anzahl=""/>
                    </div>
                </div>
                <table class="register" id="ortsliste">
                    <thead><tr><th>{bb:t('ort')}</th><th>{bb:t('region')}</th><th class="zahl">{bb:t('anzahl-eintraege')}</th><th>{bb:t('hoechste-prio')}</th><th class="zahl">{bb:t('meilen-ab-london')}</th><th class="zahl">{bb:t('spalte-seite')}</th></tr></thead>
                    <tbody>
                        <xsl:for-each select="//tei:place">
                            <xsl:variable name="n" select="tei:note"/>
                            <tr data-text="{$n[@type = 'suche']}">
                                <td><a class="quelle" href="{@xml:id}.html">{tei:placeName}</a><xsl:if test="bb:heute(.)"><xsl:text> </xsl:text><span class="zusatz" title="{bb:t(if (bb:schreibfehler(.)) then 'richtiger-name-titel' else 'heutiger-name-titel')}">{bb:zusatzname(.)}</span></xsl:if></td>
                                <td class="quelle"><xsl:apply-templates select="tei:region" mode="region"/></td>
                                <td class="zahl">{if ($n[@type = 'eintraege'] = '0') then '' else $n[@type = 'eintraege']}</td>
                                <td><xsl:if test="$n[@type = 'prio'] != ''"><span class="prio {bb:klasse($n[@type = 'prio'])}">({$n[@type = 'prio']})</span></xsl:if></td>
                                <td class="zahl quelle">{$n[@type = 'meilen']}</td>
                                <td class="zahl">{bb:seitenzahl($n[@type = 'seite'])}</td>
                            </tr>
                        </xsl:for-each>
                    </tbody>
                </table>
            </xsl:with-param>
        </xsl:call-template>
    </xsl:template>
</xsl:stylesheet>
