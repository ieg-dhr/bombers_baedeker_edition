<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <!-- Vorwort mit Titelblättern und Register, aus data/anhang/vorwort.xml und register.xml -->
    <xsl:import href="partials/druckseite.xsl"/>

    <xsl:template match="/">
        <xsl:variable name="name" select="if (//tei:div[@type = 'index']) then 'register' else 'vorwort'"/>
        <xsl:variable name="titel" select="bb:t($name || '-titel')"/>
        <xsl:variable name="inhalt" select="//tei:front | //tei:div[@type = 'index']"/>
        <xsl:variable name="alle" select="//tei:pb"/>
        <!-- leere Seiten auslassen, sie stehen als Scan unter „Weitere Seiten“ -->
        <xsl:variable name="umbrueche" select="$alle[some $k in $inhalt satisfies bb:drin($k, ., (following::tei:pb)[1])]"/>
        <xsl:variable name="tei" select="$wurzel || 'tei/' || $name || '.xml'"/>
        <xsl:call-template name="seite">
            <xsl:with-param name="datei" select="$name || '.html'"/>
            <xsl:with-param name="titel" select="$titel"/>
            <xsl:with-param name="klasse" select="'anhang'"/>
            <xsl:with-param name="beschreibung" select="bb:t($name || '-beschreibung')"/>
            <xsl:with-param name="skripte" select="'js/scan.js'"/>
            <xsl:with-param name="meta"><link rel="alternate" type="application/tei+xml" href="{$tei}"/></xsl:with-param>
            <xsl:with-param name="inhalt">
                <div class="kopfzeile">
                    <h1>{$titel}</h1>
                    <p><xsl:call-template name="satz"><xsl:with-param name="id" select="$name || '-text'"/></xsl:call-template></p>
                </div>
                <div class="werkzeuge">
                    <button type="button" id="scans-schalter">{bb:t('scans-aus')}</button>
                    <xsl:for-each select="//tei:div[@type = 'index']"><a href="#index-{lower-case(@n)}" lang="en">Index {@n}</a></xsl:for-each>
                    <a href="{$tei}" type="application/tei+xml">{bb:t('tei-seite')}</a>
                </div>
                <xsl:call-template name="druckseiten"><xsl:with-param name="umbrueche" select="$umbrueche"/><xsl:with-param name="inhalt" select="$inhalt"/></xsl:call-template>
                <xsl:call-template name="lupe"/>
            </xsl:with-param>
        </xsl:call-template>
    </xsl:template>

    <xsl:template match="tei:titlePage" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)"><div class="titelblatt"><xsl:apply-templates mode="teil"/></div></xsl:if>
    </xsl:template>
    <xsl:template match="tei:titlePart | tei:docImprint" mode="teil"><p class="{(@type, 'impressum')[1]}"><xsl:apply-templates mode="teil"/></p></xsl:template>

    <xsl:template match="tei:div" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)">
            <section>
                <xsl:if test="bb:beginnt(., $von)">
                    <xsl:variable name="id" select="(@xml:id/string(), @n ! ('index-' || lower-case(.)))[1]"/>
                    <xsl:if test="$id"><xsl:attribute name="id" select="$id"/></xsl:if>
                </xsl:if>
                <xsl:apply-templates mode="teil"/>
            </section>
        </xsl:if>
    </xsl:template>
    <xsl:template match="tei:head" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)"><h2><xsl:apply-templates mode="teil"/></h2></xsl:if>
    </xsl:template>

    <!-- Die Überschrift PREFACE steht in der TEI-Datei vor dem Seitenumbruch, im Druck aber auf Seite i, siehe Scan -->
    <xsl:template match="tei:div[@type = 'preface']" mode="teil" priority="2">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:variable name="erste" select="descendant::tei:pb[1]"/>
        <xsl:if test="not($von &lt;&lt; $erste) and bb:drin(., $von, $bis)">
            <section>
                <xsl:if test="$von is $erste"><xsl:attribute name="id">preface</xsl:attribute><h2>{tei:head}</h2></xsl:if>
                <xsl:apply-templates select="tei:div" mode="teil"/>
            </section>
        </xsl:if>
    </xsl:template>

    <!-- Register: Stichwort, Region und Seitenzahlen; die Links zu den Orten setzt prepare.py -->
    <xsl:template match="tei:div[@type = 'index']/tei:list" mode="teil" priority="2">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="tei:head[bb:drin(., $von, $bis)]"><p class="spaltenkopf"><xsl:apply-templates select="tei:head/node()" mode="teil"/></p></xsl:if>
        <ul class="verzeichnis"><xsl:apply-templates select="tei:item" mode="teil"/></ul>
    </xsl:template>
    <xsl:template match="tei:div[@type = 'index']//tei:label" mode="teil"><span class="stichwort"><xsl:apply-templates mode="teil"/></span></xsl:template>
    <xsl:template match="tei:div[@type = 'index']//tei:ref[@ziel]" mode="teil"><a href="{@ziel}"><xsl:apply-templates mode="teil"/></a></xsl:template>
</xsl:stylesheet>
