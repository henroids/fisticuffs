#!/usr/bin/env bash
# Once: make the key the app's releases are signed with, and put it on the Windows
# clipboard for GitHub (Settings > Secrets and variables > Actions, as the secret
# FISTICUFFS_KEYSTORE_B64). Android only installs an update signed with the same key,
# so running this again reuses the key. Keep the file; never share it.
set -euo pipefail
KEY="${1:-$HOME/fisticuffs-signing.keystore}"
if [ ! -f "$KEY" ]; then
    (umask 077 && keytool -genkeypair -keystore "$KEY" -storepass fisticuffs -keypass fisticuffs \
        -alias fisticuffs -keyalg RSA -keysize 3072 -validity 20000 -dname "CN=Fisticuffs" 2> /dev/null)
    echo "Made a new key: $KEY"
else
    echo "Using the key you already have: $KEY"
fi
if command -v clip.exe > /dev/null; then
    base64 -w0 "$KEY" | clip.exe
    echo "It is on the Windows clipboard. Paste it into GitHub as the secret FISTICUFFS_KEYSTORE_B64."
else
    echo "Copy what 'base64 -w0 $KEY' prints into the GitHub secret FISTICUFFS_KEYSTORE_B64."
fi
