#!/usr/bin/env bash
# Bring build/rexglue-sdk to exactly "pinned SDK + patches/series".
#
# usage: scripts/stage-sdk.sh        (run by setup-linux.sh and build-android.sh)
#
# The patches are applied to a clean copy of the SDK's sources every time, and any
# patch that does not apply stops the build. Only files whose content differs are
# then copied into the tree that is built, so a removed patch is really gone and
# unchanged files keep their timestamps (rebuilds stay incremental).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${FNC_BUILD_DIR:-$ROOT/build}"
SDK_SRC="$BUILD/rexglue-sdk"
STAGED="$BUILD/rexglue-sdk-staged"
SDK_REPO="${SDK_REPO:-https://github.com/rexglue/rexglue-sdk.git}"
SDK_COMMIT="c94f5ebdcb3c9d1a460ca48e04f9758448f8d518"   # ReXGlue SDK v0.10.0, as setup.ps1
PATCHES="${FNC_PATCHES_DIR:-$ROOT/patches}"

step() { printf '\n==> %s\n' "$*"; }
fail() { printf '\nFAILED: %s\n' "$*" >&2; exit 1; }

command -v rsync > /dev/null || fail "rsync is not installed (sudo apt install rsync)"

# The list of patches, checked against the files that are there: a patch that
# arrives with an upstream merge must be given its place in the order.
series=()
unused=()
while read -r first second _; do
    case "$first" in
        ''|'#'*) ;;
        unused) unused+=("$second") ;;
        *) series+=("$first") ;;
    esac
done < "$PATCHES/series"
[ "${#series[@]}" -gt 0 ] || fail "patches/series lists no patches"
twice="$(printf '%s\n' "${series[@]}" | sort | uniq -d)"
[ -z "$twice" ] || fail "listed twice in patches/series: $twice"
for patch in "${series[@]}"; do
    [ -f "$PATCHES/$patch" ] || fail "patches/series lists $patch, which does not exist"
done
while IFS= read -r file; do
    printf '%s\n' "${series[@]}" ${unused[@]+"${unused[@]}"} | grep -qxF -- "$file" ||
        fail "patches/$file is not listed in patches/series"
done < <(cd "$PATCHES" && find . -name '*.patch' -printf '%P\n' | sort)

mkdir -p "$BUILD"
if [ ! -e "$SDK_SRC/.git" ]; then
    step "Fetching the ReXGlue SDK"
    git clone "$SDK_REPO" "$SDK_SRC"
    git -C "$SDK_SRC" -c advice.detachedHead=false checkout --force "$SDK_COMMIT"
fi
[ "$(git -C "$SDK_SRC" rev-parse HEAD)" = "$SDK_COMMIT" ] ||
    fail "$SDK_SRC is not at the pinned SDK commit $SDK_COMMIT; delete that folder and build again"
if [ ! -e "$BUILD/.sdk-submodules" ]; then
    step "Fetching the SDK's dependencies"
    git -C "$SDK_SRC" submodule update --init --recursive
    touch "$BUILD/.sdk-submodules"
fi

step "Applying ${#series[@]} SDK patches to a clean copy"
rm -rf "$STAGED"
mkdir -p "$STAGED"
git -C "$SDK_SRC" archive "$SDK_COMMIT" | tar -x -C "$STAGED"
for patch in "${series[@]}"; do
    # Without the ceiling git would find this repository around the copy and
    # quietly skip every file, as they are outside its own tree.
    (cd "$STAGED" && GIT_CEILING_DIRECTORIES="$BUILD" git apply --whitespace=nowarn "$PATCHES/$patch") ||
        fail "patches/$patch does not apply; nothing was built"
    (cd "$STAGED" && GIT_CEILING_DIRECTORIES="$BUILD" git apply -R --check --whitespace=nowarn \
        "$PATCHES/$patch" 2> /dev/null) ||
        fail "patches/$patch was accepted but left no change; nothing was built"
    echo "  $patch"
done

# Changed files only (by content), and without -t so they count as new to Ninja.
# Links and submodule folders are left to git.
changed="$(rsync -rcEl --out-format='%n' --exclude='.git' "$STAGED/" "$SDK_SRC/")" ||
    fail "could not update $SDK_SRC"
changed="$(printf '%s\n' "$changed" | grep -v '/$' || true)"
# Files an earlier patch added and today's do not, or that a patch deletes.
removed=""
while IFS= read -r file; do
    if [ ! -e "$STAGED/$file" ]; then
        [ -e "$SDK_SRC/$file" ] || continue
        rm -f "$SDK_SRC/$file"
        removed+="$file"$'\n'
    fi
done < <(git -C "$SDK_SRC" ls-files --cached --others --exclude-standard -- src include cmake)
echo "  $(printf '%s' "$changed" | grep -c . || true) files updated, $(printf '%s' "$removed" | grep -c . || true) removed"
rm -rf "$STAGED"
