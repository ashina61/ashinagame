#!/bin/bash
# Builds the signed store package (AAB) for Google Play.
#
#   GODOT=~/godot KEYSTORE=upload.keystore KEY_ALIAS=payitaht KEY_PASSWORD=... tools/magaza/aab.sh out.aab
#
# Needs the Godot export templates with android_source.zip, Java 17+, an Android SDK (platform 36,
# build-tools 36.1.0) that the Godot editor settings point to. See docs/APK.md.
set -euo pipefail
cd "$(dirname "$0")/../.."
out=$(realpath -m "${1:-build/android/Payitaht.aab}")
: "${GODOT:?}" "${KEYSTORE:?}" "${KEY_ALIAS:?}" "${KEY_PASSWORD:?}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$(realpath "$KEYSTORE")
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=$KEY_ALIAS
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$KEY_PASSWORD
mkdir -p "$(dirname "$out")"; rm -f "$out"
"$GODOT" --headless --install-android-build-template --export-release "Google Play" "$out"
[ -s "$out" ] || { echo "paket çıkmadı"; exit 1; }
