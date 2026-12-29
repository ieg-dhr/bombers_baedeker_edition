<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <!-- Text der Quelle neben dem Scan, für Orte, Vorwort und Register: je Druckseite eine Zeile.
         Der Baum wird dafür an jedem tei:pb geteilt (Modus "teil"): Ausgegeben wird nur,
         was Text zwischen $von und $bis enthält. Schwarz ist die Quelle, blau die Edition. -->
    <xsl:import href="rahmen.xsl"/>

    <xsl:function name="bb:drin" as="xs:boolean">
        <xsl:param name="k" as="node()"/>
        <xsl:param name="von" as="node()"/>
        <xsl:param name="bis" as="node()?"/>
        <xsl:sequence select="exists($k/descendant-or-self::text()[normalize-space()][. &gt;&gt; $von and (empty($bis) or . &lt;&lt; $bis)])"/>
    </xsl:function>
    <xsl:function name="bb:beginnt" as="xs:boolean">
        <xsl:param name="k" as="node()"/>
        <xsl:param name="von" as="node()"/>
        <xsl:sequence select="empty($k/descendant::text()[normalize-space()][. &lt;&lt; $von])"/>
    </xsl:function>

    <xsl:template name="druckseiten">
        <xsl:param name="umbrueche" as="element(tei:pb)*"/>
        <xsl:param name="inhalt" as="element()*"/>
        <xsl:for-each select="$umbrueche">
            <xsl:variable name="i" select="position()"/>
            <xsl:variable name="bild" select="replace(@facs, '.*/', '')"/>
            <section class="druckseite{if (key('scan', $bild, $scans)) then '' else ' leer'}" id="s-{replace(@n, '[^0-9A-Za-z]', '')}">
                <div class="scan">
                    <p class="seitenzahl">{bb:t('seite', bb:seitenzahl(@n))} <a href="{@facs}">{bb:t('bei-der-ub')}</a></p>
                    <xsl:choose>
                        <xsl:when test="key('scan', $bild, $scans)">
                            <a class="bild" href="{$wurzel}scans/zoom/{$bild}.webp" data-scan="{$wurzel}scans/zoom/{$bild}.webp">
                                <img src="{$wurzel}scans/{$bild}.webp" width="{key('scan', $bild, $scans)/@b}" height="{key('scan', $bild, $scans)/@h}" loading="lazy" alt="{bb:t('scan-der-seite', bb:seitenzahl(@n))}"/>
                            </a>
                        </xsl:when>
                        <xsl:otherwise>
                            <p class="fehlt">{bb:t('scan-fehlt')}</p>
                        </xsl:otherwise>
                    </xsl:choose>
                </div>
                <div class="text" lang="en">
                    <xsl:apply-templates select="$inhalt" mode="teil">
                        <xsl:with-param name="von" select="." tunnel="yes"/>
                        <xsl:with-param name="bis" select="$umbrueche[$i + 1]" tunnel="yes"/>
                    </xsl:apply-templates>
                </div>
            </section>
        </xsl:for-each>
    </xsl:template>

    <!-- Fenster zum Vergrößern der Scans, siehe html/js/scan.js -->
    <xsl:template name="lupe">
        <dialog id="lupe" aria-label="{bb:t('scan-gross')}">
            <form method="dialog">
                <button type="button" data-zoom="1.5" aria-label="{bb:t('groesser')}" title="{bb:t('groesser')}">+</button>
                <button type="button" data-zoom="0.6667" aria-label="{bb:t('kleiner')}" title="{bb:t('kleiner')}">−</button>
                <button>{bb:t('schliessen')}</button>
            </form>
            <div id="lupe-bild" role="group" aria-label="{bb:t('scan-bedienung')}"/>
        </dialog>
    </xsl:template>

    <!-- Teilung an den Seitenumbrüchen -->
    <xsl:template match="text()" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test=". &gt;&gt; $von and (empty($bis) or . &lt;&lt; $bis)">
            <!-- Zeichen der Edition im Text: [xxx] für eine Lücke im Blatt, [X] für ein Fußnotenzeichen des Drucks -->
            <xsl:analyze-string select="." regex="\[(xxx|X)\]">
                <xsl:matching-substring><span class="zusatz" title="{bb:t(if (. = '[X]') then 'fussnote-titel' else 'luecke-titel')}">{.}</span></xsl:matching-substring>
                <xsl:non-matching-substring><xsl:value-of select="."/></xsl:non-matching-substring>
            </xsl:analyze-string>
        </xsl:if>
    </xsl:template>
    <xsl:template match="tei:pb | tei:reg | tei:corr | tei:unit | tei:note" mode="teil"/>

    <!-- Ergänzungen der Edition: Der Druck bleibt stehen, die Ergänzung folgt blau in eckigen Klammern -->
    <xsl:template match="tei:supplied" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)">
            <span class="zusatz" title="{bb:t(if (@reason = 'repeated-from-group') then 'ergaenzt-gruppe' else 'ergaenzt-fehlt')}">[{normalize-space(.)}]</span>
        </xsl:if>
    </xsl:template>
    <xsl:template match="tei:choice[not(.//tei:geo)]" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)">
            <xsl:apply-templates select="tei:orig | tei:sic" mode="teil"/>
            <xsl:text> </xsl:text>
            <xsl:choose>
                <!-- leeres corr: im Druck versehentlich doppelt -->
                <xsl:when test="tei:corr and not(normalize-space(tei:corr))"><span class="zusatz" title="{bb:t('doppelt-titel')}">[{bb:t('doppelt')}]</span></xsl:when>
                <xsl:otherwise><span class="zusatz" title="{bb:t(if (tei:corr) then 'berichtigt-titel' else 'unterfuehrung')}">[{normalize-space(tei:reg | tei:corr)}]</span></xsl:otherwise>
            </xsl:choose>
        </xsl:if>
    </xsl:template>
    <xsl:template match="tei:lb" mode="teil"><br/></xsl:template>
    <xsl:template match="*" mode="teil"><xsl:apply-templates mode="teil"/></xsl:template>

    <xsl:template match="tei:p" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)"><div class="absatz"><xsl:apply-templates mode="teil"/></div></xsl:if>
    </xsl:template>
    <xsl:template match="tei:list[not(@type)]" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)"><ul class="liste"><xsl:apply-templates mode="teil"/></ul></xsl:if>
    </xsl:template>
    <xsl:template match="tei:list[not(@type)]/tei:item" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)"><li><xsl:apply-templates mode="teil"/></li></xsl:if>
    </xsl:template>
    <xsl:template match="tei:ref" mode="teil"><xsl:apply-templates mode="teil"/></xsl:template>
</xsl:stylesheet>
