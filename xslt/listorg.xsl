<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:math="http://www.w3.org/2005/xpath-functions/math" xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <!-- Firmenübersicht mit kleinen Karten und je Firma eine Seite -->
    <xsl:import href="partials/rahmen.xsl"/>
    <xsl:variable name="bezuege" select="doc('../data/indices/firmen.xml')"/>
    <xsl:key name="firma" match="firma" use="@id"/>
    <xsl:variable name="nah" select="(255, -300, 590, 580)"/>

    <xsl:function name="bb:punkte" as="element(punkt)*">
        <xsl:param name="b" as="element(bezug)*"/>
        <xsl:param name="mass" as="xs:double"/>
        <!-- je Ort ein Punkt, Fläche wächst mit der Zahl der Einträge; Standort vor Besitz vor Erwähnung -->
        <xsl:for-each-group select="$b[@x]" group-by="@ort">
            <xsl:sort select="count(current-group())" order="descending"/>
            <xsl:variable name="typ" select="if (current-group()/@typ = 'standort') then 'standort' else if (current-group()/@typ = 'eigentum') then 'eigentum' else 'erwaehnung'"/>
            <xsl:variable name="g" select="current-group()[@typ = $typ]"/>
            <punkt x="{@x}" y="{@y}" klasse="{$typ}" r="{if ($typ = 'erwaehnung') then 4.5 * $mass else round((3.6 + 4 * math:sqrt(count($g))) * $mass, 1)}" href="ort-{$g[1]/@ort}.html#{$g[1]/@eintrag}"
                titel="{bb:t('punkt-' || (if ($typ = 'standort' and count($g) gt 1) then 'standorte' else $typ), (string(@ortsname), count($g)))}"/>
        </xsl:for-each-group>
    </xsl:function>

    <xsl:template match="/">
        <xsl:call-template name="seite">
            <xsl:with-param name="datei" select="'firmen.html'"/>
            <xsl:with-param name="titel" select="bb:t('nav-firmen')"/>
            <xsl:with-param name="aktiv" select="'firmen'"/>
            <xsl:with-param name="beschreibung" select="bb:t('firmen-beschreibung')"/>
            <xsl:with-param name="inhalt">
                <div class="kopfzeile">
                    <h1>{bb:t('nav-firmen')}</h1>
                    <p>{bb:t('firmen-text', bb:zahl(sum(doc('../data/indices/listplace.xml')//tei:note[@type = 'eintraege']/number())))}</p>
                    <xsl:call-template name="firmenlegende"/>
                </div>
                <ul class="firmenkarten">
                    <xsl:for-each select="//tei:org">
                        <xsl:variable name="b" select="key('firma', @xml:id, $bezuege)/bezug"/>
                        <xsl:variable name="name" select="string(tei:orgName[@type = 'main'])"/>
                        <li>
                            <h2><a href="{@xml:id}.html">{$name}</a></h2>
                            <p>{bb:t('firmen-standorte', (count($b[@typ = 'standort']), count(distinct-values($b[@typ = 'standort']/@ort))))}<xsl:if test="$b[@typ = 'eigentum']">{bb:t('firmen-eigentum-kurz', count($b[@typ = 'eigentum']))}</xsl:if></p>
                            <xsl:call-template name="punktkarte">
                                <xsl:with-param name="titel" select="bb:t('firmen-karte', $name)"/>
                                <xsl:with-param name="ringe" select="false()"/>
                                <xsl:with-param name="ausschnitt" select="$nah"/>
                                <xsl:with-param name="punkte" select="bb:punkte($b, 1.35)"/>
                            </xsl:call-template>
                        </li>
                    </xsl:for-each>
                </ul>
            </xsl:with-param>
        </xsl:call-template>
        <xsl:for-each select="//tei:org">
            <xsl:variable name="org" select="."/>
            <xsl:variable name="b" select="key('firma', @xml:id, $bezuege)/bezug"/>
            <xsl:variable name="name" select="string(tei:orgName[@type = 'main'])"/>
            <xsl:result-document href="{@xml:id}.html">
                <xsl:call-template name="seite">
                    <xsl:with-param name="datei" select="@xml:id || '.html'"/>
                    <xsl:with-param name="titel" select="$name"/>
                    <xsl:with-param name="aktiv" select="'firmen'"/>
                    <xsl:with-param name="klasse" select="'firma'"/>
                    <xsl:with-param name="skripte" select="'js/zitat.js'"/>
                    <xsl:with-param name="beschreibung" select="bb:t('firma-beschreibung', $name)"/>
                    <xsl:with-param name="inhalt">
                        <div class="firmentitel">
                            <div>
                                <h1>{$name}</h1>
                                <p class="gross">{bb:t('firmen-standorte', (count($b[@typ = 'standort']), count(distinct-values($b[@typ = 'standort']/@ort))))}<xsl:if test="$b[@typ = 'eigentum']">{bb:t('firmen-eigentum', count($b[@typ = 'eigentum']))}</xsl:if><xsl:if test="$b[@typ = 'erwaehnung']">{if (count($b[@typ = 'erwaehnung']) = 1) then bb:t('firmen-erwaehnung-1') else bb:t('firmen-erwaehnung', count($b[@typ = 'erwaehnung']))}</xsl:if>.</p>
                                <p>{bb:t('schreibweisen')} <span class="quelle" lang="en">{string-join(tei:orgName[@type = 'quelle'], '; ')}</span></p>
                                <xsl:call-template name="normdaten"><xsl:with-param name="von" select="."/></xsl:call-template>
                                <p class="status">{bb:t(if (@cert = 'high') then 'firma-bestaetigt' else 'firma-vorschlag')}</p>
                                <xsl:for-each select="tei:note[@type = 'hinweis'][@xml:lang = $sprache]"><p>{.}</p></xsl:for-each>
                                <xsl:if test="$b[not(@x)]"><p><xsl:call-template name="satz"><xsl:with-param name="id" select="'firma-ohne-punkt'"/><xsl:with-param name="w1"><span class="quelle">{string-join(sort(distinct-values($b[not(@x)]/@ortsname)), ', ')}</span></xsl:with-param></xsl:call-template></p></xsl:if>
                                <xsl:call-template name="firmenlegende"/>
                            </div>
                            <xsl:call-template name="punktkarte">
                                <xsl:with-param name="titel" select="bb:t('firmen-karte', $name)"/>
                                <xsl:with-param name="ringe" select="false()"/>
                                <xsl:with-param name="ausschnitt" select="$nah"/>
                                <xsl:with-param name="punkte" select="bb:punkte($b, 1)"/>
                            </xsl:call-template>
                        </div>
                        <xsl:for-each select="('standort', 'eigentum', 'erwaehnung')">
                            <xsl:variable name="typ" select="."/>
                            <xsl:if test="$b[@typ = $typ]">
                                <section class="belege {$typ}">
                                    <h2>{bb:t('gruppe-' || $typ)}</h2>
                                    <xsl:for-each-group select="$b[@typ = $typ]" group-by="@ort">
                                        <xsl:sort select="@ortsname" lang="de"/>
                                        <div class="belegort">
                                            <h3><a class="quelle" href="ort-{@ort}.html">{@ortsname}</a></h3>
                                            <ul>
                                                <xsl:for-each select="current-group()">
                                                    <li>
                                                        <p class="kopf"><a class="quelle" href="ort-{@ort}.html#{@eintrag}" lang="en"><xsl:call-template name="wortlaut"><xsl:with-param name="text" select="string(name)"/></xsl:call-template></a><xsl:if test="@prio != ''"><xsl:text> </xsl:text><xsl:choose><xsl:when test="@prio-ergaenzt"><span class="prio {bb:klasse(@prio)} zusatz" title="{bb:t('prio-ergaenzt')}">[{@prio}]</span></xsl:when><xsl:otherwise><span class="prio {bb:klasse(@prio)} quelle">({@prio})</span></xsl:otherwise></xsl:choose></xsl:if></p>
                                                        <p class="ort-zeile">{if (@branche != '') then bb:branche(@branche) || ', ' || bb:t('seite-im-satz', bb:seitenzahl(@seite)) else bb:t('seite', bb:seitenzahl(@seite))}</p>
                                                        <xsl:if test="normalize-space(beleg)"><blockquote class="quelle" lang="en"><xsl:call-template name="wortlaut"><xsl:with-param name="text" select="string(beleg)"/></xsl:call-template></blockquote></xsl:if>
                                                        <xsl:if test="@beleg-aus"><p class="ort-zeile">{bb:t('beleg-aus')} <a class="quelle" href="ort-{@ort}.html#{@beleg-aus}" lang="en"><xsl:call-template name="wortlaut"><xsl:with-param name="text" select="string(@beleg-name)"/></xsl:call-template></a></p></xsl:if>
                                                    </li>
                                                </xsl:for-each>
                                            </ul>
                                        </div>
                                    </xsl:for-each-group>
                                </section>
                            </xsl:if>
                        </xsl:for-each>
                        <section class="zitat" id="zitieren">
                            <h2>{bb:t('zitieren')}</h2>
                            <xsl:call-template name="zitat">
                                <xsl:with-param name="id" select="'zitat-firma'"/>
                                <xsl:with-param name="titel" select="bb:t('zitat-titel', $name)"/>
                                <xsl:with-param name="datei" select="@xml:id || '.html'"/>
                            </xsl:call-template>
                        </section>
                    </xsl:with-param>
                </xsl:call-template>
            </xsl:result-document>
        </xsl:for-each>
    </xsl:template>

    <xsl:template name="firmenlegende">
        <ul class="firmenlegende">
            <li><i class="standort"/>{bb:t('legende-standort')}</li>
            <li><i class="eigentum"/>{bb:t('legende-eigentum')}</li>
            <li><i class="erwaehnung"/>{bb:t('legende-erwaehnung')}</li>
        </ul>
    </xsl:template>
</xsl:stylesheet>
