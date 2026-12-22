#!/bin/bash
# Holt die TEI-Datei aus dem Daten-Repository. Mit TEI_STAND lässt sich ein Tag oder Commit wählen.
set -euo pipefail
TEI_STAND="${TEI_STAND:-v2}"
mkdir -p data/quelle
curl -fsSL -o data/quelle/bombers_baedeker.xml "https://raw.githubusercontent.com/ieg-dhr/bombers_baedeker/${TEI_STAND}/tei/bombers_baedeker.xml"
echo "TEI-Datei geholt (Stand ${TEI_STAND})"
