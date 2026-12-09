#!/usr/bin/env bash
# Installation en une ligne depuis la dernière version publiée sur GitHub :
#   curl -fsSL https://raw.githubusercontent.com/AlexMarlet/lecture-rapide/main/scripts/install-release.sh | bash
set -euo pipefail

REPO="AlexMarlet/lecture-rapide"
URL="https://github.com/$REPO/releases/latest/download/Lecture-Rapide.zip"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "⬇️  Téléchargement de Lecture Rapide…"
curl -fsSL "$URL" -o "$TMP/app.zip"
ditto -x -k "$TMP/app.zip" "$TMP"

DEST="/Applications"
[[ -w "$DEST" ]] || DEST="$HOME/Applications"
mkdir -p "$DEST"

pkill -x LectureRapide 2>/dev/null || true
rm -rf "$DEST/Lecture Rapide.app"
cp -R "$TMP/Lecture Rapide.app" "$DEST/"
xattr -dr com.apple.quarantine "$DEST/Lecture Rapide.app" 2>/dev/null || true

/System/Library/CoreServices/pbs -update || true
open "$DEST/Lecture Rapide.app"

echo "✅ Lecture Rapide est installée dans $DEST."
echo "   Sélectionne un texte, clic droit › Lecture Rapide (ou copie un texte puis ⌥⌘L)."
