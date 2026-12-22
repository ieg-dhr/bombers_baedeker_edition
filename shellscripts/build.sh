#!/bin/bash
# Baut die ganze Website in html/
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f data/quelle/bombers_baedeker.xml ] || ./shellscripts/fetch_data.sh
rm -rf html/pagefind html/en html/*.html
python3 pyscripts/prepare.py
ant -q
python3 pyscripts/make_search.py
