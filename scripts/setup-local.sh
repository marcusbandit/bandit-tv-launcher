#!/usr/bin/env bash
# Makes the release signing key on this machine, once. Updates need the same key, so back it up.
set -euo pipefail
dir="$HOME/.config/bandit-tv-launcher"
[ -f "$dir/signing.properties" ] && { echo "Already set up in $dir"; exit 0; }
umask 077; mkdir -p "$dir"
password=$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')
KEYPASS=$password keytool -genkeypair -keystore "$dir/release.jks" -alias release -keyalg RSA -keysize 2048 \
  -validity 10000 -dname "CN=Bandit TV Launcher" -storepass:env KEYPASS
echo "password=$password" > "$dir/signing.properties"
echo "Signing key made in $dir"
