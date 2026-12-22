#!/usr/bin/env bash
# Print the two ids that tie the app (built on GitHub) to the game pack (built on
# the owner's PC). Needs the staged SDK (scripts/stage-sdk.sh).
#
#   abi=...     the SDK's headers and version: what both are compiled against. The
#               app refuses a pack with another one.
#   source=...  everything the pack is made from. A difference only means that a
#               newer pack could be built.
#
# Raise REVISION for a change that breaks old packs without touching a header, such
# as a compile definition or the C++ library.
set -euo pipefail
REVISION=1

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SDK_SRC="${FNC_BUILD_DIR:-$ROOT/build}/rexglue-sdk"

files() { LC_ALL=C sort -z | xargs -0 sha1sum; }
id() { sha1sum | cut -c1-16; }

abi="$(cd "$SDK_SRC" && {
    echo "$REVISION"
    git rev-parse HEAD
    grep '^NDK_RELEASE=' "$ROOT/scripts/install-android-sdk.sh"
    find include -type f -print0 | files
} | id)"
source="$({
    echo "$abi"
    (cd "$SDK_SRC" && find src/codegen src/rexglue -type f -print0 | files)
    (cd "$ROOT" && find project config/fnc_manifest.toml -type f -print0 | files)
} | id)"
echo "abi=$abi"
echo "source=$source"
