#!/usr/bin/env bash
# Build the Android app in "remote" mode (reads the Firebase song library) and
# install it on the connected phone. A plain `flutter build apk` leaves the
# library empty because it has no index URL, so always use this script.
#
#   scripts/build_phone.sh            # release (small, fast to install)
#   scripts/build_phone.sh debug      # debug (only if you need debug tools)
#   SERIAL=<adb serial> scripts/build_phone.sh
set -euo pipefail

MODE="${1:-release}"
# Public file (not a secret): the song list published by the processor.
INDEX_URL="${FIREBASE_INDEX_URL:-https://firebasestorage.googleapis.com/v0/b/music-transcription-6702c.firebasestorage.app/o/index.json?alt=media}"

cd "$(dirname "$0")/../music_transcriber"
flutter build apk "--$MODE" --target-platform android-arm64 \
  --dart-define=DATA_SOURCE=remote \
  --dart-define=FIREBASE_INDEX_URL="$INDEX_URL"

APK="build/app/outputs/flutter-apk/app-$MODE.apk"
ADB=(adb)
[ -n "${SERIAL:-}" ] && ADB=(adb -s "$SERIAL")
"${ADB[@]}" install -r "$APK"
