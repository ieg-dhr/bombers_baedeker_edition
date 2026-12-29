#!/bin/bash
# Baut die ganze Website in html/
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f data/quelle/bombers_baedeker.xml ] || ./shellscripts/fetch_data.sh
rm -rf html/pagefind html/tei html/en html/*.html html/sitemap.xml
python3 pyscripts/prepare.py
ant -q
python3 pyscripts/make_search.py
# Bricht bei Fehlern ab, dann wird auch nichts veröffentlicht
python3 pyscripts/check_site.py
