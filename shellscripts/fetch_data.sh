#!/bin/bash
# Holt die TEI-Datei aus dem Daten-Repository. Mit TEI_STAND lässt sich ein Tag oder Commit wählen.
set -euo pipefail
# Der Tag entspricht der Zenodo-Version. Bei einer neuen Version auch in .github/workflows/build.yml ändern
TEI_STAND="${TEI_STAND:-v4}"
mkdir -p data/quelle
curl -fsSL -o data/quelle/bombers_baedeker.xml "https://raw.githubusercontent.com/ieg-dhr/bombers_baedeker/${TEI_STAND}/tei/bombers_baedeker.xml"
echo "TEI-Datei geholt (Stand ${TEI_STAND})"
