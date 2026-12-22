<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <!-- Ortsseite: je Druckseite eine Zeile aus Scan und Transkription.
         Der Baum wird dafür an jedem tei:pb geteilt (Modus "teil"): Ausgegeben wird nur,
         was Text zwischen $von und $bis enthält. Schwarz ist die Quelle, blau die Edition. -->
    <xsl:import href="partials/rahmen.xsl"/>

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

    <xsl:template match="/">
        <xsl:variable name="ort" select="//tei:body/tei:list/tei:item"/>
        <xsl:variable name="platz" select="key('ort', $ort/@xml:id, $orte)"/>
        <xsl:variable name="name" select="string($platz/tei:placeName)"/>
        <xsl:variable name="umbrueche" select="$ort//tei:pb"/>
        <xsl:call-template name="seite">
            <xsl:with-param name="titel" select="$name"/>
            <xsl:with-param name="aktiv" select="'orte'"/>
            <xsl:with-param name="klasse" select="'ort'"/>
            <xsl:with-param name="beschreibung" select="concat($name, ' im Bomber''s Baedeker (1944): Scan und Transkription')"/>
            <xsl:with-param name="skripte" select="('vendor/openseadragon-bin-4.1.1/openseadragon.min.js', 'js/scan.js')"/>
            <xsl:with-param name="inhalt">
                <div class="ortstitel">
                    <div>
                        <h1>{$name}</h1>
                        <xsl:call-template name="steckbrief">
                            <xsl:with-param name="ort" select="$ort"/>
                            <xsl:with-param name="platz" select="$platz"/>
                        </xsl:call-template>
                        <xsl:if test="$platz/tei:note[@type = 'druckkarte']">
                            <p class="klein kartenlinks">Auf den Karten von 1944:
                                <xsl:for-each select="$platz/tei:note[@type = 'druckkarte']">
                                    <xsl:if test="position() gt 1">, </xsl:if>
                                    <a href="druckkarten.html#{.}/{substring-after($ort/@xml:id, 'ort-')}">{if (. = 'ruhr') then 'The Ruhr' else 'German Industrial Towns'}</a>
                                </xsl:for-each>
                            </p>
                        </xsl:if>
                    </div>
                    <xsl:if test="$platz/tei:note[@type = 'xy']">
                        <xsl:variable name="xy" select="tokenize($platz/tei:note[@type = 'xy'], ' ')"/>
                        <xsl:call-template name="punktkarte">
                            <xsl:with-param name="titel" select="concat('Lage von ', $name)"/>
                            <xsl:with-param name="klasse" select="'lage'"/>
                            <xsl:with-param name="punkte" as="element(punkt)*"><punkt x="{$xy[1]}" y="{$xy[2]}" r="13" klasse="hier" href="karte.html{if (number($platz/tei:note[@type = 'eintraege']) gt 0) then concat('#', substring-after($ort/@xml:id, 'ort-')) else ''}" titel="{$name}"/></xsl:with-param>
                        </xsl:call-template>
                    </xsl:if>
                </div>
                <div class="werkzeuge">
                    <xsl:if test="$umbrueche[key('scan', replace(@facs, '.*/', ''), $scans)]"><button type="button" id="scans-schalter" aria-pressed="false">Scans ausblenden</button></xsl:if>
                    <p class="legende"><span class="quelle">Schwarz: Text der Quelle.</span><xsl:text> </xsl:text><span class="zusatz">Blau: Ergänzung der Edition, im Text in [eckigen Klammern].</span></p>
                </div>
                <xsl:for-each select="$umbrueche">
                    <xsl:variable name="i" select="position()"/>
                    <xsl:variable name="bild" select="replace(@facs, '.*/', '')"/>
                    <section class="druckseite{if (key('scan', $bild, $scans)) then '' else ' leer'}" id="s-{replace(@n, '[^0-9A-Za-z]', '')}">
                        <div class="scan">
                            <p class="seitenzahl">Seite {translate(@n, '[]', '')} <a href="{@facs}">bei der UB Mainz</a></p>
                            <xsl:choose>
                                <xsl:when test="key('scan', $bild, $scans)">
                                    <a class="bild" href="scans/zoom/{$bild}.webp" data-scan="scans/zoom/{$bild}.webp">
                                        <img src="scans/{$bild}.webp" width="{key('scan', $bild, $scans)/@b}" height="{key('scan', $bild, $scans)/@h}" loading="lazy" alt="Scan der Seite {translate(@n, '[]', '')}"/>
                                    </a>
                                </xsl:when>
                                <xsl:otherwise>
                                    <p class="fehlt">Scan nicht vorhanden</p>
                                </xsl:otherwise>
                            </xsl:choose>
                        </div>
                        <div class="text" lang="en">
                            <xsl:apply-templates select="$ort" mode="teil">
                                <xsl:with-param name="von" select="." tunnel="yes"/>
                                <xsl:with-param name="bis" select="$umbrueche[$i + 1]" tunnel="yes"/>
                            </xsl:apply-templates>
                        </div>
                    </section>
                </xsl:for-each>
                <nav class="weiter" aria-label="Nachbarorte">
                    <xsl:variable name="v" select="$platz/preceding-sibling::tei:place[1]"/>
                    <xsl:variable name="n" select="$platz/following-sibling::tei:place[1]"/>
                    <xsl:if test="$v"><a rel="prev" href="{$v/@xml:id}.html">Vorheriger Ort: {$v/tei:placeName}</a></xsl:if>
                    <xsl:if test="$n"><a rel="next" href="{$n/@xml:id}.html">Nächster Ort: {$n/tei:placeName}</a></xsl:if>
                </nav>
                <dialog id="lupe" aria-label="Scan vergrößert"><form method="dialog"><button>Schließen</button></form><div id="lupe-bild"/></dialog>
            </xsl:with-param>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="steckbrief">
        <xsl:param name="ort"/>
        <xsl:param name="platz"/>
        <xsl:variable name="k" select="$ort/tei:placeName/tei:choice"/>
        <xsl:variable name="n" select="$platz/tei:note"/>
        <dl class="steckbrief">
            <xsl:if test="$platz/tei:region"><div><dt>Region</dt><dd>{$platz/tei:region}</dd></div></xsl:if>
            <xsl:if test="$k">
                <div><dt>Koordinaten im Druck</dt><dd>{$k/(tei:orig | tei:sic)/tei:geo}</dd></div>
                <xsl:if test="$k/tei:corr"><div class="zusatz"><dt>berichtigt</dt><dd>{$k/tei:corr/tei:geo}</dd></div></xsl:if>
                <div class="zusatz"><dt>umgerechnet</dt><dd>{replace($k/tei:reg/tei:geo, ' ', ', ')}</dd></div>
            </xsl:if>
            <xsl:if test="$n[@type = 'meilen']">
                <div><dt>Entfernung von London</dt><dd>{$n[@type = 'meilen']} miles<xsl:if test="$n[@type = 'luftlinie'] and abs(number($n[@type = 'luftlinie']) - number($n[@type = 'meilen'])) &gt; 15"><span class="zusatz"> (berechnet: {$n[@type = 'luftlinie']})</span></xsl:if></dd></div>
            </xsl:if>
            <div class="zusatz"><dt>Einträge</dt><dd>{$n[@type = 'eintraege']}</dd></div>
        </dl>
        <xsl:call-template name="normdaten"><xsl:with-param name="von" select="$platz"/></xsl:call-template>
        <xsl:variable name="zweige" select="$ort/tei:list/tei:item[tei:label/@n]"/>
        <xsl:if test="count($zweige) &gt; 2">
            <ul class="zweige" aria-label="Branchen auf dieser Seite">
                <xsl:for-each select="$zweige"><li><a href="#b-{position()}">{bb:branche(tei:label/@n)}</a></li></xsl:for-each>
            </ul>
        </xsl:if>
    </xsl:template>

    <!-- Teilung an den Seitenumbrüchen -->
    <xsl:template match="text()" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test=". &gt;&gt; $von and (empty($bis) or . &lt;&lt; $bis)"><xsl:value-of select="."/></xsl:if>
    </xsl:template>
    <xsl:template match="tei:pb | tei:reg | tei:corr | tei:unit | tei:note" mode="teil"/>

    <!-- Ergänzungen des DH Lab: Der Druck bleibt stehen, die Ergänzung folgt blau in eckigen Klammern -->
    <xsl:template match="tei:supplied" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)">
            <span class="zusatz" title="{if (@reason = 'repeated-from-group') then 'Ergänzt vom DH Lab: Im Druck steht die Angabe nur einmal für die ganze Gruppe' else 'Ergänzt vom DH Lab: Fehlt im Druck'}">[{normalize-space(.)}]</span>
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
                <xsl:when test="tei:corr and not(normalize-space(tei:corr))"><span class="zusatz" title="Hinweis des DH Lab: Der Text steht im Druck auf der nächsten Seite noch einmal">[im Druck doppelt]</span></xsl:when>
                <xsl:otherwise><span class="zusatz" title="{if (tei:corr) then 'Berichtigt vom DH Lab' else 'Unterführungszeichen, aufgelöst vom DH Lab'}">[{normalize-space(tei:reg | tei:corr)}]</span></xsl:otherwise>
            </xsl:choose>
        </xsl:if>
    </xsl:template>
    <!-- Branchen: Überschrift wie im Druck, die einheitliche Bezeichnung nur als Hinweis -->
    <xsl:template match="tei:label[@n]/tei:choice" mode="teil" priority="2"><xsl:apply-templates select="tei:orig" mode="teil"/></xsl:template>
    <xsl:template match="tei:region/tei:choice[tei:orig]" mode="teil" priority="2"><xsl:apply-templates select="tei:orig" mode="teil"/></xsl:template>
    <xsl:template match="tei:lb" mode="teil"><br/></xsl:template>
    <xsl:template match="*" mode="teil"><xsl:apply-templates mode="teil"/></xsl:template>

    <xsl:template match="tei:placeName" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)">
            <header class="ortskopf">
                <h2><xsl:apply-templates select="tei:settlement" mode="teil"/><xsl:if test="normalize-space(tei:region)"><xsl:text> </xsl:text><span class="{if (tei:region/tei:supplied) then 'ergaenzt' else 'klammer'}"><xsl:apply-templates select="tei:region" mode="teil"/></span></xsl:if></h2>
                <p><span><xsl:apply-templates select="tei:choice | tei:geo" mode="teil"/></span><xsl:text> </xsl:text><span><xsl:apply-templates select="tei:dimensions" mode="teil"/></span><xsl:text> </xsl:text><xsl:if test="normalize-space(tei:population)"><span class="klammer"><xsl:value-of select="normalize-space(tei:population)"/></span></xsl:if></p>
                <xsl:if test="tei:choice/tei:corr"><p class="zusatz">Koordinaten berichtigt durch das DH Lab: {tei:choice/tei:corr/tei:geo}</p></xsl:if>
                <xsl:for-each select="tei:note[@type = 'editorial']"><p class="zusatz">Anmerkung des DH Lab: <span lang="en">{normalize-space(.)}</span></p></xsl:for-each>
            </header>
        </xsl:if>
    </xsl:template>

    <xsl:template match="tei:label[@n]" mode="teil" priority="2">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)">
            <h3 id="b-{count(../preceding-sibling::tei:item[tei:label/@n]) + 1}">
                <xsl:if test="tei:choice"><xsl:attribute name="title" select="'In Suche und Karte geführt als: ' || normalize-space(tei:choice/tei:reg)"/></xsl:if>
                <xsl:apply-templates mode="teil"/>
            </h3>
        </xsl:if>
    </xsl:template>

    <xsl:template match="tei:list[@type = 'companies_public-facilities']/tei:item" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)">
            <xsl:variable name="neu" select="bb:beginnt(., $von)"/>
            <article class="eintrag{if ($neu) then '' else ' fortsetzung'}">
                <xsl:if test="$neu"><xsl:attribute name="id" select="@xml:id"/></xsl:if>
                <xsl:if test="tei:label and bb:drin(tei:label, $von, $bis)">
                    <div class="kopf{if (string-length(normalize-space(tei:label)) &gt; 110) then ' lang' else ''}">
                        <h4><xsl:apply-templates select="tei:label" mode="teil"/></h4>
                        <xsl:variable name="p" select="bb:prio(.)"/>
                        <xsl:choose>
                            <xsl:when test="$p = ''"/>
                            <xsl:when test="tei:measure/tei:num/tei:supplied"><span class="prio {bb:klasse($p)}" title="Priorität, ergänzt vom DH Lab: Im Druck steht sie nur einmal für die ganze Gruppe">[{$p}]</span></xsl:when>
                            <xsl:otherwise><span class="prio {bb:klasse($p)}" title="Priorität">({$p})</span></xsl:otherwise>
                        </xsl:choose>
                        <a class="anker" href="#{@xml:id}" aria-label="Link zu diesem Eintrag" title="Link zu diesem Eintrag">{substring-after(@xml:id, '.')}</a>
                    </div>
                    <xsl:variable name="bezug" select="key('firma-zu-eintrag', @xml:id, $firmen)"/>
                    <xsl:if test="$bezug">
                        <p class="zusatz firmenbezug">
                            <xsl:for-each select="$bezug">
                                <xsl:variable name="f" select="ancestor::tei:org"/>
                                <span>{if (../@type = 'standort') then 'Standort:' else if (../@type = 'eigentum') then 'Laut Quelle im Besitz von' else 'Erwähnt:'} <a href="{$f/@xml:id}.html">{$f/tei:orgName[@type = 'main']}</a></span>
                            </xsl:for-each>
                        </p>
                    </xsl:if>
                </xsl:if>
                <xsl:apply-templates select="node()[not(self::tei:label or self::tei:measure)]" mode="teil"/>
            </article>
        </xsl:if>
    </xsl:template>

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
