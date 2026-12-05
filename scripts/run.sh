#!/usr/bin/env bash
# Builds, installs and opens the launcher on the attached TV. --no-build skips the build.
set -euo pipefail
cd "$(dirname "$0")/.."
[ "$(adb get-state 2>/dev/null)" = device ] || { echo "No TV attached. Run: adb connect <tv address>:5555" >&2; exit 1; }
[ "${1:-}" = --no-build ] || scripts/build.sh
adb install -r build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk
adb shell am start -n com.marcusrosado.bandittvlauncher/me.efesser.flauncher.MainActivity
