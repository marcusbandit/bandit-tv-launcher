#!/usr/bin/env bash
# Saves a screenshot of the TV in captures/ and prints its path.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p captures
out="captures/$(date +%Y%m%d-%H%M%S).png"
adb exec-out screencap -p > "$out"
file "$out" | grep -q 'PNG image' || { echo "The TV gave no picture" >&2; rm "$out"; exit 1; }
echo "$out"
