#!/usr/bin/env bash
# Construit l'app depuis les sources et l'installe dans /Applications (ou ~/Applications).
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build-app.sh

DEST="/Applications"
[[ -w "$DEST" ]] || DEST="$HOME/Applications"
mkdir -p "$DEST"

pkill -x LectureRapide 2>/dev/null || true
rm -rf "$DEST/Lecture Rapide.app"
cp -R "build/Lecture Rapide.app" "$DEST/"

# Rafraîchit la liste des Services pour que « Lecture Rapide » apparaisse au clic droit.
/System/Library/CoreServices/pbs -update || true
open "$DEST/Lecture Rapide.app"

echo "✅ Installée dans $DEST. Sélectionne un texte, clic droit › Lecture Rapide."
