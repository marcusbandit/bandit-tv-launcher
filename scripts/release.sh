#!/usr/bin/env bash
# Builds what is on main and publishes it. TVs with the launcher find it within a few hours.
# Bump the version in pubspec.yaml first, both numbers.
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(sed -n 's/^version: \(.*\)+.*/\1/p' pubspec.yaml)
[ -f "$HOME/.config/bandit-tv-launcher/signing.properties" ] || { echo "No signing key here. TVs refuse an update signed with another one." >&2; exit 1; }
git fetch -q origin
[ -z "$(git status --porcelain)" ] && [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || { echo "Release from a clean, up-to-date main." >&2; exit 1; }
gh release view "v$version" >/dev/null 2>&1 && { echo "v$version is already released. Bump the version." >&2; exit 1; }
commit=$(git rev-parse HEAD)
scripts/build.sh
cp build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk build/bandit-tv-launcher.apk
gh release create "v$version" build/bandit-tv-launcher.apk --target "$commit" --title "$version" --generate-notes
