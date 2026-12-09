#!/usr/bin/env bash
# Construit « Lecture Rapide.app » dans build/.
#   UNIVERSAL=1 scripts/build-app.sh   → binaire Intel + Apple Silicon (nécessite Xcode)
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Lecture Rapide.app"

if [[ "${UNIVERSAL:-0}" == "1" ]]; then
  swift build -c release --arch arm64 --arch x86_64
  BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/LectureRapide"
else
  swift build -c release
  BIN="$(swift build -c release --show-bin-path)/LectureRapide"
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/LectureRapide"
cp Resources/Info.plist "$APP/Contents/Info.plist"
if [[ -f Resources/AppIcon.icns ]]; then
  cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
  /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "$APP/Contents/Info.plist" 2>/dev/null || true
fi

# Signature « ad hoc » : suffisante pour lancer l'app en local.
codesign --force --deep --sign - "$APP"

echo "✅ App construite : $APP"
