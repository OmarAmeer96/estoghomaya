#!/bin/bash
# For dl/estoghomaya.apk: The emulator's ARM translator stops at instructions every phone has, so the engine runs in its x86 build. All else stays as released.
set -e
mkdir swap; cd swap; T=$(find ~ -name android_release.apk 2>/dev/null | head -1); unzip -q "$T" 'lib/x86_64/*'; cp ../addons/webrtc_native/lib/libwebrtc_native.android.template_release.x86_64.so lib/x86_64/; cp ../dl/estoghomaya.apk a.apk; zip -q -d a.apk 'lib/arm64-v8a/*' 'META-INF/*.SF' 'META-INF/*.RSA' 'META-INF/MANIFEST.MF' || true
zip -q -0 -r a.apk lib; B=$(ls -d $ANDROID_HOME/build-tools/* | tail -1); $B/zipalign -P 16 4 a.apk b.apk
keytool -genkeypair -keystore k -storepass throwaway -keypass throwaway -alias t -keyalg RSA -keysize 2048 -validity 30 -dname CN=Test 2> /dev/null
$B/apksigner sign --ks k --ks-pass pass:throwaway --out ../dl/estoghomaya.apk b.apk; unzip -l ../dl/estoghomaya.apk | grep lib/
