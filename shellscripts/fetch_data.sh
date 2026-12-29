#!/bin/bash
# Holt die TEI-Datei aus dem Daten-Repository. Mit TEI_STAND lässt sich ein Tag oder Commit wählen.
set -euo pipefail
# Der Tag entspricht der Zenodo-Version. Bei einer neuen Version auch in .github/workflows/build.yml ändern
TEI_STAND="${TEI_STAND:-v4}"
ZIEL=data/quelle/bombers_baedeker.xml
# Prüfsummen der freigegebenen Versionen stehen in tei.sha256. So fällt auf, wenn sich hinter einem Tag die Datei ändert.
# Für einen Test mit einem anderen Stand: TEI_UNGEPRUEFT=1
ERWARTET=$(awk -v s="$TEI_STAND" '$2 == s { print $1 }' shellscripts/tei.sha256)
if [ -z "$ERWARTET" ] && [ -z "${TEI_UNGEPRUEFT:-}" ]; then
  echo "Zu ${TEI_STAND} steht keine Prüfsumme in shellscripts/tei.sha256" >&2
  exit 1
fi
mkdir -p data/quelle
curl -fsSL -o "$ZIEL.neu" "https://raw.githubusercontent.com/ieg-dhr/bombers_baedeker/${TEI_STAND}/tei/bombers_baedeker.xml"
IST=$(python3 -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$ZIEL.neu")
if [ -n "$ERWARTET" ] && [ "$IST" != "$ERWARTET" ]; then
  echo "Prüfsumme der TEI-Datei stimmt nicht: ${IST} statt ${ERWARTET}" >&2
  rm "$ZIEL.neu"
  exit 1
fi
mv "$ZIEL.neu" "$ZIEL"
echo "TEI-Datei geholt (Stand ${TEI_STAND}, SHA-256 ${IST})"
