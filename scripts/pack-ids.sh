#!/usr/bin/env bash
# Print the two ids that tie the app (built on GitHub) to the game pack (built on
# the owner's PC). Needs the staged SDK (scripts/stage-sdk.sh).
#
#   abi=...     the SDK's version and headers: what both are compiled against. The app
#               refuses a pack with another one. Not rex/graphics: nothing in project/ or
#               the recompiled code includes it, so GPU work needs no new pack.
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
    find include -path include/rex/graphics -prune -o -type f -print0 | files
} | id)"
# Packs of builds 12 to 14 carry the same headers under an id that included
# rex/graphics. Goes when the id next changes.
[ "$abi" != dcaf855fe5150ccf ] || abi=0faa549d530784c0
source="$({
    echo "$abi"
    (cd "$SDK_SRC" && find src/codegen src/rexglue -type f -print0 | files)
    (cd "$ROOT" && find project config/fnc_manifest.toml -type f -print0 | files)
} | id)"
# Pack 32 does the same: since then only the way to two addresses changed. Goes when
# the id next changes.
[ "$source" != 030ef238dd889691 ] || source=1abc6bace3e03802
echo "abi=$abi"
echo "source=$source"
