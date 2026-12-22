<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <!-- Firmenübersicht mit kleinen Karten und je Firma eine Seite -->
    <xsl:import href="partials/rahmen.xsl"/>
    <xsl:variable name="bezuege" select="doc('../data/indices/firmen.xml')"/>
    <xsl:key name="firma" match="firma" use="@id"/>
    <xsl:variable name="nah" select="(255, -300, 520, 560)"/>

    <xsl:function name="bb:punkte" as="element(punkt)*">
        <xsl:param name="b" as="element(bezug)*"/>
        <xsl:param name="mass" as="xs:double"/>
        <!-- je Ort ein Punkt; Standort vor Besitz vor Erwähnung -->
        <xsl:for-each-group select="$b[@x]" group-by="@ort">
            <xsl:sort select="count(current-group())" order="descending"/>
            <xsl:variable name="typ" select="if (current-group()/@typ = 'standort') then 'standort' else if (current-group()/@typ = 'eigentum') then 'eigentum' else 'erwaehnung'"/>
            <xsl:variable name="g" select="current-group()[@typ = $typ]"/>
            <punkt x="{@x}" y="{@y}" klasse="{$typ}" r="{if ($typ = 'erwaehnung') then 4.5 * $mass else (6 + 1.6 * count($g)) * $mass}" href="ort-{$g[1]/@ort}.html#{$g[1]/@eintrag}"
                titel="{@ortsname}: {count($g)} {if ($typ = 'standort') then (if (count($g) = 1) then 'Standort' else 'Standorte') else if ($typ = 'eigentum') then 'im Besitz' else 'erwähnt'}"/>
        </xsl:for-each-group>
    </xsl:function>

    <xsl:template match="/">
        <xsl:call-template name="seite">
            <xsl:with-param name="titel" select="'Firmen'"/>
            <xsl:with-param name="aktiv" select="'firmen'"/>
            <xsl:with-param name="inhalt">
                <div class="kopfzeile">
                    <h1>Firmen</h1>
                    <p>Neun Firmen als Probe für ein Firmenregister. Jeder Fund wurde einzeln gelesen und einer von drei Gruppen zugeordnet.</p>
                    <xsl:call-template name="firmenlegende"/>
                </div>
                <ul class="firmenkarten">
                    <xsl:for-each select="//tei:org">
                        <xsl:variable name="b" select="key('firma', @xml:id, $bezuege)/bezug"/>
                        <xsl:variable name="name" select="string(tei:orgName[@type = 'main'])"/>
                        <li>
                            <h2><a href="{@xml:id}.html">{$name}</a></h2>
                            <p>{count($b[@typ = 'standort'])} Einträge als Standort an {count(distinct-values($b[@typ = 'standort']/@ort))} Orten</p>
                            <xsl:call-template name="punktkarte">
                                <xsl:with-param name="titel" select="concat('Standorte von ', $name)"/>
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
                    <xsl:with-param name="titel" select="$name"/>
                    <xsl:with-param name="aktiv" select="'firmen'"/>
                    <xsl:with-param name="klasse" select="'firma'"/>
                    <xsl:with-param name="beschreibung" select="concat('Standorte und Erwähnungen von ', $name, ' im Bomber''s Baedeker (1944)')"/>
                    <xsl:with-param name="inhalt">
                        <div class="firmentitel">
                            <div>
                                <h1>{$name}</h1>
                                <p class="gross">{count($b[@typ = 'standort'])} Einträge als Standort an {count(distinct-values($b[@typ = 'standort']/@ort))} Orten<xsl:if test="$b[@typ = 'eigentum']">, {count($b[@typ = 'eigentum'])} weitere laut Quelle im Besitz der Firma</xsl:if><xsl:if test="$b[@typ = 'erwaehnung']">, {count($b[@typ = 'erwaehnung'])} Erwähnungen in anderen Einträgen</xsl:if>.</p>
                                <p>Schreibweisen in der Quelle: <span lang="en">{string-join(tei:orgName[@type = 'quelle'], '; ')}</span></p>
                                <xsl:call-template name="normdaten"><xsl:with-param name="von" select="."/></xsl:call-template>
                                <p class="status">{if (@cert = 'high') then 'Zuordnung vom DH Lab bestätigt.' else 'Zuordnung und Normdaten sind ein Vorschlag und noch nicht vom DH Lab bestätigt.'}</p>
                                <xsl:for-each select="tei:note[@type = 'hinweis']"><p>{.}</p></xsl:for-each>
                                <xsl:call-template name="firmenlegende"/>
                            </div>
                            <xsl:call-template name="punktkarte">
                                <xsl:with-param name="titel" select="concat('Standorte von ', $name)"/>
                                <xsl:with-param name="ringe" select="false()"/>
                                <xsl:with-param name="ausschnitt" select="$nah"/>
                                <xsl:with-param name="punkte" select="bb:punkte($b, 1)"/>
                            </xsl:call-template>
                        </div>
                        <xsl:for-each select="('standort|Standorte', 'eigentum|Laut Quelle im Besitz der Firma', 'erwaehnung|Erwähnt in anderen Einträgen')">
                            <xsl:variable name="typ" select="substring-before(., '|')"/>
                            <xsl:if test="$b[@typ = $typ]">
                                <section class="belege {$typ}">
                                    <h2>{substring-after(., '|')}</h2>
                                    <xsl:for-each-group select="$b[@typ = $typ]" group-by="@ort">
                                        <xsl:sort select="@ortsname" lang="de"/>
                                        <div class="belegort">
                                            <h3><a href="ort-{@ort}.html">{@ortsname}</a></h3>
                                            <ul>
                                                <xsl:for-each select="current-group()">
                                                    <li>
                                                        <p class="kopf"><a href="ort-{@ort}.html#{@eintrag}" lang="en">{name}</a><xsl:if test="@prio != ''"><xsl:text> </xsl:text><span class="prio {bb:klasse(@prio)}">({@prio})</span></xsl:if></p>
                                                        <p class="ort-zeile">{if (@branche != '') then concat(bb:branche(@branche), ', ') else ''}Seite {translate(@seite, '[]', '')}</p>
                                                        <xsl:if test="normalize-space(beleg)"><blockquote lang="en">{beleg}</blockquote></xsl:if>
                                                    </li>
                                                </xsl:for-each>
                                            </ul>
                                        </div>
                                    </xsl:for-each-group>
                                </section>
                            </xsl:if>
                        </xsl:for-each>
                    </xsl:with-param>
                </xsl:call-template>
            </xsl:result-document>
        </xsl:for-each>
    </xsl:template>

    <xsl:template name="firmenlegende">
        <ul class="firmenlegende">
            <li><i class="standort"/>Standort: eigener Eintrag des Betriebs</li>
            <li><i class="eigentum"/>laut Quelle im Besitz der Firma</li>
            <li><i class="erwaehnung"/>nur erwähnt, etwa als Abnehmer</li>
        </ul>
    </xsl:template>
</xsl:stylesheet>
