#!/bin/bash
# After a Build: signs its APK with the real key and writes only the signature into docs/, for the workflow Release.
# tools/make_signature.sh folder-with-the-test-files key.keystore password-file      (needs apksigner and xdelta3)
set -e; cd "$(dirname "$0")/.."
tools/sign.sh "$1/estoghomaya.apk" "$1/signed.apk" "$2" "$3"
xdelta3 -f -e -9 -S none -B 400000000 -s "$1/estoghomaya.apk" "$1/signed.apk" docs/signature.xdelta
{ sha256sum "$1/signed.apk" | sed 's# .*#  estoghomaya.apk#'; sha256sum "$1/estoghomaya-windows.zip" | sed 's# .*#  estoghomaya-windows.zip#'; } > docs/SHA256SUMS.txt; cat docs/SHA256SUMS.txt; ls -la docs/signature.xdelta
