#!/bin/bash
# Builds the signed APK and the Windows zip into build/. Usage: tools/export.sh [android] [windows]
cd "$(dirname "$0")/.." || exit 1
# The game's own key is not in the repository. Without KEYSTORE and KEYSTORE_PASSWORD the APK gets a throwaway key:
# good for trying it out; tools/sign.sh puts the real signature on it afterwards.
if [ -z "$KEYSTORE" ]; then
  KEYSTORE=$PWD/build/throwaway.keystore KEYSTORE_PASSWORD=throwaway; mkdir -p build
  [ -f "$KEYSTORE" ] || keytool -genkeypair -keystore "$KEYSTORE" -storepass throwaway -keypass throwaway -alias estoghomaya -keyalg RSA -keysize 2048 -validity 30 -dname "CN=Test" 2> /dev/null
fi
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYSTORE" GODOT_ANDROID_KEYSTORE_RELEASE_USER=estoghomaya GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$KEYSTORE_PASSWORD"
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$KEYSTORE" GODOT_ANDROID_KEYSTORE_DEBUG_USER=estoghomaya GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="$KEYSTORE_PASSWORD"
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
