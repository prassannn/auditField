#!/usr/bin/env bash
# Builds the signed Android app for a server.
#   Usage (repo root):  tool/build_apk.sh https://audit.example.com [SENTRY_DSN]
# Output: app/build/app/outputs/flutter-apk/app-release.apk
set -euo pipefail
cd "$(dirname "$0")/../app"
API_URL="${1:?Give the server address, e.g. https://audit.example.com}"
case "$API_URL" in https://*) ;; *) echo "Release builds need https:// (Android blocks plain http)."; exit 1 ;; esac
[ -f android/key.properties ] || echo "WARNING: android/key.properties missing: signing with the DEBUG key."
flutter build apk --release --dart-define=API_URL="$API_URL" ${2:+--dart-define=SENTRY_DSN=$2}
ls -lh build/app/outputs/flutter-apk/app-release.apk
