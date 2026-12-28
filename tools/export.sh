#!/bin/bash
# Builds the signed APK and the Windows zip into build/. Usage: tools/export.sh [android] [windows]
cd "$(dirname "$0")/.." || exit 1
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$PWD/tools/estoghomaya.keystore" GODOT_ANDROID_KEYSTORE_RELEASE_USER=estoghomaya GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=estoghomaya
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH=$GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_DEBUG_USER=estoghomaya GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=estoghomaya
GODOT=${GODOT:-godot}; mkdir -p build/windows; touch build/.gdignore
[ -d .godot/imported ] || $GODOT --headless --import > build/import.log 2>&1
for what in ${@:-android windows}; do
  case $what in
    android) $GODOT --headless --export-release Android build/estoghomaya.apk || exit 1 ;;
    windows) $GODOT --headless --export-release Windows build/windows/Estoghomaya.exe || exit 1
      python3 - <<'P' || exit 1
import pathlib, zipfile
files = sorted(p for p in pathlib.Path("build/windows").iterdir() if p.is_file())
assert {".exe", ".pck"} <= {p.suffix for p in files}, files
with zipfile.ZipFile("build/estoghomaya-windows.zip", "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for p in files: z.write(p, "Estoghomaya/" + p.name)
P
      ;;
  esac
done
ls -la build/*.apk build/*.zip 2>/dev/null
