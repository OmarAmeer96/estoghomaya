#!/bin/bash
# Signs an APK with the game's own key, which is not in the repository. tools/sign.sh in.apk out.apk key.keystore password-file
# Phones only take a new version over an old one when both have the same signature.
set -e
apksigner sign --ks "$3" --ks-key-alias estoghomaya --ks-pass "file:$4" --v1-signing-enabled false --v2-signing-enabled true --v3-signing-enabled true --out "$2" "$1" 2> >(grep -v JAVA_TOOL_OPTIONS >&2)
apksigner verify --print-certs "$2" 2>/dev/null | grep -E "SHA-256 digest" | head -1
