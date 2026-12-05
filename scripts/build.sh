#!/usr/bin/env bash
# Builds the release APK for 32-bit ARM TVs in a memory-capped scope. Needs Flutter 3.24.5.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter="${FLUTTER:-$HOME/.local/opt/flutter-3.24.5/bin/flutter}"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
export JAVA_HOME="${JAVA17_HOME:-/usr/lib/jvm/java-17-openjdk}"
export GRADLE_OPTS="-Dorg.gradle.java.home=$JAVA_HOME"
systemd-run --user --scope -q -p MemoryMax=6000M -p MemorySwapMax=0 -p CPUQuota=800% \
  "$flutter" build apk --release --target-platform android-arm "$@"
