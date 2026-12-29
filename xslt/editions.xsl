<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0"
    xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:map="http://www.w3.org/2005/xpath-functions/map" xmlns:bb="urn:bombers-baedeker" exclude-result-prefixes="#all" version="3.0" expand-text="yes">
    <!-- Ortsseite. Die Teilung in Druckseiten steht in partials/druckseite.xsl -->
    <xsl:import href="partials/druckseite.xsl"/>

    <xsl:template match="/">
        <xsl:variable name="ort" select="//tei:body/tei:list/tei:item"/>
        <xsl:variable name="platz" select="key('ort', $ort/@xml:id, $orte)"/>
        <xsl:variable name="name" select="string($platz/tei:placeName)"/>
        <xsl:variable name="wikidata" select="($platz/tei:note[@type = 'heute-wikidata'], $platz/tei:idno[@type = 'Wikidata'])[1]/string()"/>
        <xsl:variable name="tei" select="$wurzel || 'tei/' || $ort/@xml:id || '.xml'"/>
        <xsl:variable name="umbrueche" select="$ort//tei:pb"/>
        <xsl:variable name="von" select="bb:seitenzahl($umbrueche[1]/@n)"/>
        <xsl:variable name="bis" select="bb:seitenzahl($umbrueche[last()]/@n)"/>
        <xsl:call-template name="seite">
            <xsl:with-param name="datei" select="$ort/@xml:id || '.html'"/>
            <xsl:with-param name="titel" select="bb:name($platz)"/>
            <xsl:with-param name="aktiv" select="'orte'"/>
            <xsl:with-param name="klasse" select="'ort'"/>
            <xsl:with-param name="beschreibung" select="bb:t('ort-beschreibung', bb:name($platz))"/>
            <xsl:with-param name="skripte" select="('js/scan.js', 'js/zitat.js')"/>
            <!-- Angaben für Zotero und andere Literaturverwaltungen: Der Ort ist ein Abschnitt des Buchs von 1944 -->
            <xsl:with-param name="meta">
                <meta name="citation_title" content="{$name}"/>
                <meta name="citation_inbook_title" content="The Bomber's Baedeker. Guide to the Economic Importance of German Towns and Cities"/>
                <meta name="citation_publisher" content="Enemy Branch (Foreign Office &amp; Ministry of Economic Warfare)"/>
                <meta name="citation_publication_date" content="1944"/>
                <meta name="citation_firstpage" content="{$von}"/>
                <meta name="citation_lastpage" content="{$bis}"/>
                <meta name="citation_language" content="en"/>
                <meta name="citation_public_url" content="{bb:adresse($ort/@xml:id || '.html')}"/>
                <link rel="alternate" type="application/tei+xml" href="{$tei}"/>
            </xsl:with-param>
            <xsl:with-param name="daten" select="map{
                '@context': 'https://schema.org', '@type': 'Chapter', '@id': bb:adresse($ort/@xml:id || '.html'), 'url': bb:adresse($ort/@xml:id || '.html'),
                'name': $name, 'inLanguage': 'en', 'pagination': if ($von = $bis) then $von else $von || '–' || $bis,
                'isPartOf': map{'@type': 'Book', '@id': $website || '#buch', 'name': $buchtitel, 'datePublished': '1944'},
                'isBasedOn': $tei-link, 'license': $lizenz, 'publisher': $ieg,
                'encoding': map{'@type': 'MediaObject', 'encodingFormat': 'application/tei+xml', 'contentUrl': $website || 'tei/' || $ort/@xml:id || '.xml'},
                'about': map:merge((
                    map{'@type': 'Place', 'name': $name},
                    if (bb:heute($platz)) then map{'alternateName': bb:heute($platz)} else (),
                    if ($wikidata) then map{'sameAs': 'https://www.wikidata.org/entity/' || $wikidata} else (),
                    (: Bei falschen Koordinaten im Druck keine Lage angeben :)
                    if ($platz/tei:location and not($ort/tei:placeName/tei:note[@type = 'editorial'])) then map{'geo': map{'@type': 'GeoCoordinates',
                        'latitude': number(tokenize($platz/tei:location/tei:geo, ' ')[1]), 'longitude': number(tokenize($platz/tei:location/tei:geo, ' ')[2])}} else ()))
                }"/>
            <xsl:with-param name="inhalt">
                <div class="ortstitel">
                    <div>
                        <h1 class="quelle">{$name}</h1>
                        <xsl:call-template name="steckbrief">
                            <xsl:with-param name="ort" select="$ort"/>
                            <xsl:with-param name="platz" select="$platz"/>
                        </xsl:call-template>
                        <xsl:if test="$platz/tei:note[@type = 'druckkarte']">
                            <p class="klein kartenlinks">{bb:t('ort-druckkarten')}
                                <xsl:for-each select="$platz/tei:note[@type = 'druckkarte']">
                                    <xsl:if test="position() gt 1">, </xsl:if>
                                    <a class="quelle" href="druckkarten.html#{.}/{substring-after($ort/@xml:id, 'ort-')}">{if (. = 'ruhr') then 'The Ruhr' else 'German Industrial Towns'}</a>
                                </xsl:for-each>
                            </p>
                        </xsl:if>
                    </div>
                    <xsl:if test="$platz/tei:note[@type = 'xy']">
                        <xsl:variable name="xy" select="tokenize($platz/tei:note[@type = 'xy'], ' ')"/>
                        <xsl:call-template name="punktkarte">
                            <xsl:with-param name="titel" select="bb:t('ort-lage', $name)"/>
                            <xsl:with-param name="klasse" select="'lage'"/>
                            <xsl:with-param name="punkte" as="element(punkt)*"><punkt x="{$xy[1]}" y="{$xy[2]}" r="13" klasse="hier" href="karte.html{if (number($platz/tei:note[@type = 'eintraege']) gt 0) then concat('#', substring-after($ort/@xml:id, 'ort-')) else ''}" titel="{$name}"/></xsl:with-param>
                        </xsl:call-template>
                    </xsl:if>
                </div>
                <div class="werkzeuge">
                    <xsl:if test="$umbrueche[key('scan', replace(@facs, '.*/', ''), $scans)]"><button type="button" id="scans-schalter">{bb:t('scans-aus')}</button></xsl:if>
                    <p>{bb:t('legende-klammern')}</p>
                    <a href="#zitieren">{bb:t('zitieren')}</a>
                    <a href="{$tei}" type="application/tei+xml">{bb:t('tei-ort')}</a>
                </div>
                <xsl:call-template name="druckseiten"><xsl:with-param name="umbrueche" select="$umbrueche"/><xsl:with-param name="inhalt" select="$ort"/></xsl:call-template>
                <section class="zitat" id="zitieren">
                    <h2>{bb:t('zitieren')}</h2>
                    <xsl:call-template name="zitat">
                        <xsl:with-param name="id" select="'zitat-ort'"/>
                        <xsl:with-param name="titel" select="bb:t('zitat-titel', $name)"/>
                        <xsl:with-param name="seiten" select="bb:zitatseiten($von, $bis)"/>
                        <xsl:with-param name="datei" select="$ort/@xml:id || '.html'"/>
                    </xsl:call-template>
                </section>
                <nav class="weiter" aria-label="{bb:t('nachbarorte')}">
                    <xsl:variable name="v" select="$platz/preceding-sibling::tei:place[1]"/>
                    <xsl:variable name="n" select="$platz/following-sibling::tei:place[1]"/>
                    <xsl:if test="$v"><a rel="prev" href="{$v/@xml:id}.html"><xsl:call-template name="satz"><xsl:with-param name="id" select="'ort-zurueck'"/><xsl:with-param name="w1"><span class="quelle">{$v/tei:placeName}</span></xsl:with-param></xsl:call-template></a></xsl:if>
                    <xsl:if test="$n"><a rel="next" href="{$n/@xml:id}.html"><xsl:call-template name="satz"><xsl:with-param name="id" select="'ort-weiter'"/><xsl:with-param name="w1"><span class="quelle">{$n/tei:placeName}</span></xsl:with-param></xsl:call-template></a></xsl:if>
                </nav>
                <xsl:call-template name="lupe"/>
            </xsl:with-param>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="steckbrief">
        <xsl:param name="ort"/>
        <xsl:param name="platz"/>
        <xsl:variable name="k" select="$ort/tei:placeName/tei:choice"/>
        <xsl:variable name="n" select="$platz/tei:note"/>
        <dl class="steckbrief">
            <xsl:if test="bb:heute($platz)">
                <xsl:variable name="q" select="$platz/tei:note[@type = 'heute-wikidata']"/>
                <div class="zusatz"><dt>{bb:t(if (bb:schreibfehler($platz)) then 'richtiger-name' else 'heutiger-name')}</dt><dd>[{bb:heute($platz)}]<xsl:if test="$q"><xsl:text> </xsl:text><a class="beleg" href="https://www.wikidata.org/wiki/{$q}">Wikidata</a></xsl:if></dd></div>
            </xsl:if>
            <xsl:if test="$platz/tei:region"><div><dt>{bb:t('region')}</dt><dd class="quelle"><xsl:apply-templates select="$platz/tei:region" mode="region"/></dd></div></xsl:if>
            <xsl:if test="$k">
                <div><dt>{bb:t('koord-druck')}</dt><dd class="quelle">{$k/(tei:orig | tei:sic)/tei:geo}</dd></div>
                <xsl:if test="$k/tei:corr"><div class="zusatz"><dt>{bb:t(if ($k/tei:corr/@cert = 'medium') then 'koord-berichtigt-unsicher' else 'koord-berichtigt')}</dt><dd>{$k/tei:corr/tei:geo}</dd></div></xsl:if>
                <div class="zusatz"><dt>{bb:t('koord-umgerechnet')}</dt><dd>{replace($k/tei:reg/tei:geo, ' ', ', ')}</dd></div>
            </xsl:if>
            <xsl:if test="$n[@type = 'meilen']">
                <div><dt>{bb:t('entfernung')}</dt><dd class="quelle">{normalize-space($ort/tei:placeName/tei:dimensions)}<xsl:if test="$n[@type = 'luftlinie'] and abs(number($n[@type = 'luftlinie']) - number($n[@type = 'meilen'])) &gt; 15"><span class="zusatz">{bb:t('berechnet-klammer', $n[@type = 'luftlinie'])}</span></xsl:if></dd></div>
            </xsl:if>
            <div class="zusatz"><dt>{bb:t('anzahl-eintraege')}</dt><dd>{$n[@type = 'eintraege']}</dd></div>
        </dl>
        <xsl:call-template name="normdaten"><xsl:with-param name="von" select="$platz"/></xsl:call-template>
        <xsl:variable name="zweige" select="$ort/tei:list/tei:item[tei:label/@n]"/>
        <xsl:if test="count($zweige) &gt; 2">
            <ul class="zweige" aria-label="{bb:t('branchen-hier')}">
                <xsl:for-each select="$zweige"><li><a href="#b-{position()}">{bb:branche(tei:label/@n)}</a></li></xsl:for-each>
            </ul>
        </xsl:if>
    </xsl:template>

    <!-- Branchen: Überschrift wie im Druck, die einheitliche Bezeichnung nur als Hinweis -->
    <xsl:template match="tei:label[@n]/tei:choice" mode="teil" priority="2"><xsl:apply-templates select="tei:orig" mode="teil"/></xsl:template>
    <xsl:template match="tei:region/tei:choice[tei:orig]" mode="teil" priority="2"><xsl:apply-templates select="tei:orig" mode="teil"/></xsl:template>
    <xsl:template match="tei:placeName" mode="teil">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)">
            <header class="ortskopf">
                <h2><xsl:apply-templates select="tei:settlement" mode="teil"/><xsl:if test="normalize-space(tei:region)"><xsl:text> </xsl:text><span class="{if (tei:region/tei:supplied) then 'ergaenzt' else 'klammer'}"><xsl:apply-templates select="tei:region" mode="teil"/></span></xsl:if></h2>
                <p><span><xsl:apply-templates select="tei:choice | tei:geo" mode="teil"/></span><xsl:text> </xsl:text><span><xsl:apply-templates select="tei:dimensions" mode="teil"/></span><xsl:text> </xsl:text><xsl:if test="normalize-space(tei:population)"><span class="klammer"><xsl:value-of select="normalize-space(tei:population)"/></span></xsl:if></p>
                <xsl:if test="tei:choice/tei:corr"><p class="zusatz">{bb:t(if (tei:choice/tei:corr/@cert = 'medium') then 'koord-berichtigung-unsicher' else 'koord-berichtigung', tei:choice/tei:corr/tei:geo)}</p></xsl:if>
                <xsl:for-each select="tei:note[@type = 'editorial']"><p class="zusatz">{bb:t('anmerkung')} <span lang="en">{normalize-space(.)}</span></p></xsl:for-each>
            </header>
        </xsl:if>
    </xsl:template>

    <xsl:template match="tei:label[@n]" mode="teil" priority="2">
        <xsl:param name="von" tunnel="yes"/>
        <xsl:param name="bis" tunnel="yes"/>
        <xsl:if test="bb:drin(., $von, $bis)">
            <h3 id="b-{count(../preceding-sibling::tei:item[tei:label/@n]) + 1}">
                <xsl:if test="tei:choice"><xsl:attribute name="title" select="bb:t('gefuehrt-als', normalize-space(tei:choice/tei:reg))"/></xsl:if>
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
                <xsl:if test="$neu">
                    <xsl:attribute name="id" select="@xml:id"/>
                    <!-- für den Zitierhinweis, den js/zitat.js zum angewählten Eintrag zeigt -->
                    <xsl:variable name="titel" as="xs:string"><xsl:value-of><xsl:apply-templates select="(tei:label, .)[1]" mode="lese"/></xsl:value-of></xsl:variable>
                    <xsl:variable name="kurz" select="normalize-space($titel)"/>
                    <xsl:variable name="ende" select="($von, .//tei:pb[. &gt;&gt; $von])[last()]"/>
                    <xsl:attribute name="data-titel" select="if (string-length($kurz) lt 110) then $kurz else replace(substring($kurz, 1, 90), '\s\S*$', '') || ' …'"/>
                    <xsl:attribute name="data-seiten" select="string-join(distinct-values((bb:seitenzahl($von/@n), bb:seitenzahl($ende/@n))), '–')"/>
                </xsl:if>
                <xsl:if test="tei:label and bb:drin(tei:label, $von, $bis)">
                    <div class="kopf{if (string-length(normalize-space(tei:label)) &gt; 110) then ' lang' else ''}">
                        <!-- Steht am Anfang eines Ortes keine Branchenüberschrift (h3), rücken die Einträge eine Ebene höher -->
                        <xsl:variable name="platz" select="ancestor::tei:list[@type = 'places']"/>
                        <xsl:element name="{if ($platz//tei:label[@n][. &lt;&lt; current()]) then 'h4' else 'h3'}"><xsl:attribute name="class">name</xsl:attribute><xsl:apply-templates select="tei:label" mode="teil"/></xsl:element>
                        <xsl:variable name="p" select="bb:prio(.)"/>
                        <xsl:choose>
                            <xsl:when test="$p = ''"/>
                            <xsl:when test="tei:measure/tei:num/tei:supplied"><span class="prio {bb:klasse($p)} zusatz" title="{bb:t('prio-ergaenzt')}">[{$p}]</span></xsl:when>
                            <xsl:otherwise><span class="prio {bb:klasse($p)}" title="{bb:t('prioritaet')}">({$p})</span></xsl:otherwise>
                        </xsl:choose>
                        <a class="anker zusatz" href="#{@xml:id}" aria-label="{bb:t('eintrag-link', substring-after(@xml:id, '.'))}" title="{bb:t('eintrag-link', substring-after(@xml:id, '.'))}">{substring-after(@xml:id, '.')}</a>
                    </div>
                    <xsl:variable name="bezug" select="key('firma-zu-eintrag', @xml:id, $firmen)"/>
                    <xsl:if test="$bezug">
                        <p class="zusatz firmenbezug">
                            <xsl:for-each select="$bezug">
                                <xsl:variable name="f" select="ancestor::tei:org"/>
                                <span>{bb:t('bezug-' || ../@type)} <a href="{$f/@xml:id}.html">{$f/tei:orgName[@type = 'main']}</a></span>
                            </xsl:for-each>
                        </p>
                    </xsl:if>
                </xsl:if>
                <xsl:apply-templates select="node()[not(self::tei:label or self::tei:measure)]" mode="teil"/>
            </article>
        </xsl:if>
    </xsl:template>

    <!-- Lesefassung eines Namens wie in Listen und Suche: Ergänzungen in eckigen Klammern, ohne Unterführungszeichen -->
    <xsl:template match="tei:orig | tei:sic | tei:note | tei:unit | tei:measure" mode="lese"/>
    <xsl:template match="tei:reg | tei:corr | tei:supplied" mode="lese"><xsl:if test="normalize-space(.)">[{normalize-space(.)}]</xsl:if></xsl:template>

</xsl:stylesheet>
