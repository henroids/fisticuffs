#!/usr/bin/env bash
# The one build command. Makes the game pack, Fisticuffs-game.zip, from your own disc
# image (the app itself comes from the GitHub releases and has no game in it), and on
# Windows (WSL) copies it to your Downloads folder.
#
#   bash scripts/build.sh "/mnt/c/Games/Fight Night Champion.iso"    # first time
#   bash scripts/build.sh                                            # every time after
#   bash scripts/build.sh app            # the app instead, signed with your own key
#
# The game pack also needs your title update 2: TU_12K228L_000000C000000.00000000000G3 or a .zip with
# it, in your Windows Downloads folder or in dist/. Only the first time.
#
# For Ubuntu 24.04. The first run installs the build tools (asks for your password),
# ACCEPTS the Android SDK licences for you (https://developer.android.com/studio/terms),
# downloads about 10 GB into build/ and takes a few hours. Later runs only redo what
# changed. Never share the game pack: it contains recompiled code of your copy of the game.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build"
GAME="$ROOT/dist/game"
LOG="$BUILD/build-log.txt"
XEX_SHA1="498796af783f0d598bbda166b6bc8d518edf8428"   # Fight Night Champion (USA, Europe), disc
XEXP_SHA1="f0b4ee711583f7d34c00f246eb71838a4bfc2783"  # default.xexp of title update 2
ISO="${1:-}"

mkdir -p "$BUILD" "$ROOT/dist"
exec > >(tee "$LOG") 2>&1

step() { printf '\n=== [%s] %s ===\n' "$(date +%H:%M:%S)" "$*"; }
fail() { printf '\n!!! %s\n' "$*"; exit 1; }
downloads() {
    local profile
    command -v cmd.exe > /dev/null && command -v wslpath > /dev/null || return 1
    profile="$(cd /mnt/c && cmd.exe /c 'echo %USERPROFILE%' 2> /dev/null | tr -d '\r')" || return 1
    [ -n "$profile" ] && profile="$(wslpath "$profile")/Downloads" && [ -d "$profile" ] || return 1
    printf '%s\n' "$profile"
}
finish() {
    local code=$? folder
    [ "$code" -eq 0 ] && return
    printf '\n!!! BUILD FAILED. Nothing new was made.\n'
    sleep 1   # let tee write the end of the log
    if folder="$(downloads)" && cp "$LOG" "$folder/fisticuffs-build-log.txt"; then
        echo "Send Claude: fisticuffs-build-log.txt (in your Windows Downloads folder)"
    else
        echo "Send Claude: $LOG"
    fi
}
android_sdk() {
    if [ -f "$BUILD/android/android-ndk-r27c/build/cmake/android.toolchain.cmake" ] &&
            [ -d "$BUILD/android/sdk/platforms/android-35" ]; then
        echo "Already installed"
    else
        "$ROOT/scripts/install-android-sdk.sh"
    fi
}
# Puts the app where tools/home-share.ps1 offers it to the devices, and starts that.
share_app() {
    local share="$1/App updates" build="$2"
    local folder="$share/fisticuffs"
    mkdir -p "$folder"
    cp "$ROOT/tools/home-share.ps1" "$share/"
    printf '@echo off\r\ntitle App updates\r\npowershell -NoProfile -ExecutionPolicy Bypass -File "%%~dp0home-share.ps1"\r\npause\r\n' \
        > "$share/App updates.cmd"
    cp "$ROOT/dist/Fisticuffs-app.apk" "$folder/app.apk.new"
    mv -f "$folder/app.apk.new" "$folder/app.apk"
    # "What's new": the message of the commit "v<build>: ...". Short, to fit one packet.
    git -C "$ROOT" log -1 --format='%s%n%n%b' --grep="^v$build:" |
        python3 -c 'import hashlib, json, re, sys
app = open(sys.argv[1], "rb").read()
notes = re.sub(r"^v\d+: *", "", sys.stdin.read().strip())[:700]
print(json.dumps({"build": int(sys.argv[2]), "abi": sys.argv[3], "size": len(app),
    "sha256": hashlib.sha256(app).hexdigest(), "notes": notes}))' \
        "$folder/app.apk" "$build" "$("$ROOT/scripts/pack-ids.sh" | sed -n 's/^abi=//p')" \
        > "$BUILD/update.json"
    cp "$BUILD/update.json" "$folder/update.json"
    # Explorer opens it like a double click. It reports failure even when it worked.
    (cd "$share" && explorer.exe "$(wslpath -w "$share/App updates.cmd")") || true
}
trap finish EXIT

echo "Fisticuffs build $(cat "$ROOT/FISTICUFFS_BUILD") ($(git -C "$ROOT" log -1 --format='%h %s' | cut -c1-90))"

step "1 Build tools"
# The X11 and Wayland headers are for the SDK's own Linux build, which provides the
# recompiler. clang must be 19 or newer; Ubuntu 24.04's plain "clang" is 18.
packages=(git python3 curl zip unzip rsync cmake ninja-build clang-19 pkg-config openjdk-17-jdk-headless
    libx11-dev libx11-xcb-dev libxext-dev libxrandr-dev libxcursor-dev libxi-dev libxss-dev
    libxtst-dev libxkbcommon-dev libwayland-dev)
missing=()
for package in "${packages[@]}"; do
    [ "$(dpkg-query -W -f='${Status}' "$package" 2> /dev/null)" = "install ok installed" ] ||
        missing+=("$package")
done
if [ "${#missing[@]}" -gt 0 ]; then
    echo "Installing: ${missing[*]}"
    sudo apt-get update -q
    sudo apt-get install -y -q "${missing[@]}"
fi
export CC=clang-19 CXX=clang++-19
if [ -z "${JOBS:-}" ]; then
    # The recompiled game needs about 2 GB of memory per compiler.
    memory_gb=$(($(awk '/^MemTotal/ {print $2}' /proc/meminfo) / 1048576))
    JOBS=$((memory_gb / 2))
    [ "$JOBS" -le "$(nproc)" ] || JOBS="$(nproc)"
    [ "$JOBS" -ge 1 ] || JOBS=1
    echo "$memory_gb GB of memory, $(nproc) cores: $JOBS compilers at a time"
fi
export JOBS

if [ "$ISO" = app ]; then
    build="$(tr -d '[:space:]' < "$ROOT/FISTICUFFS_BUILD")"
    # Without the key the installed app was signed with, Android refuses the update.
    key="${FNC_KEYSTORE:-$HOME/fisticuffs-signing.keystore}"
    [ -f "$key" ] || fail "Your signing key is not there: $key"
    step "2/3 Android SDK"
    android_sdk
    step "3/3 The app"
    export FNC_SIGNING_PROPERTIES="$BUILD/signing.properties"
    printf '%s\n' "storeFile=$key" storePassword=fisticuffs keyAlias=fisticuffs \
        keyPassword=fisticuffs > "$FNC_SIGNING_PROPERTIES"
    "$ROOT/scripts/build-android.sh" app
    "$BUILD/android/sdk/build-tools/35.0.0/apksigner" verify "$ROOT/dist/Fisticuffs-app.apk"
    step "Done"
    if folder="$(downloads)" && cp "$ROOT/dist/Fisticuffs-app.apk" "$folder/Fisticuffs-$build.apk"; then
        share_app "$folder" "$build"
        echo "A window called App updates has opened in Windows. Leave it open, and on each"
        echo "device open Fisticuffs on the same Wi-Fi and tap the version number."
        echo "By hand: Fisticuffs-$build.apk is in your Windows Downloads folder."
    else
        echo "The app is $ROOT/dist/Fisticuffs-app.apk"
    fi
    exit 0
fi

step "2/5 Game program from your disc"
if [ ! -f "$GAME/default.xex" ]; then
    [ -n "$ISO" ] || fail "First time: give your disc image, as in: bash scripts/build.sh \"/mnt/c/Games/disc.iso\""
    [ -f "$ISO" ] || fail "Disc image not found: $ISO"
    clang++-19 -std=c++17 -O2 -o "$BUILD/xiso_extract" "$ROOT/tools/xiso_extract/xiso_extract.cpp"
    # The build only needs the program. The 5 GB of game data (databigs) is
    # installed on the device from the disc image by the app.
    rm -rf "$BUILD/disc"
    "$BUILD/xiso_extract" "$ISO" "$BUILD/disc" --skip-name databigs --skip-name "\$SystemUpdate" \
        --skip-name layer1filler.bin --skip-name layer2filler.bin
    [ -f "$BUILD/disc/default.xex" ] || fail "There is no default.xex on this disc image"
    [ "$(sha1sum < "$BUILD/disc/default.xex" | cut -d' ' -f1)" = "$XEX_SHA1" ] ||
        fail "This is a different version of the game. Only Fight Night Champion (USA, Europe), disc version, works."
    rm -rf "$GAME"
    mv "$BUILD/disc" "$GAME"
fi
[ "$(sha1sum < "$GAME/default.xex" | cut -d' ' -f1)" = "$XEX_SHA1" ] ||
    fail "$GAME/default.xex is not the supported version; delete $GAME and give your disc image again"
echo "default.xex is the supported version"
if [ ! -f "$GAME/default.xexp" ] ||
        [ "$(sha1sum < "$GAME/default.xexp" | cut -d' ' -f1)" != "$XEXP_SHA1" ]; then
    places=("$ROOT/dist")
    folder="$(downloads)" && places+=("$folder")
    python3 "$ROOT/tools/title_update.py" "$GAME/default.xexp" "${places[@]}" ||
        fail "Put your title update 2 (TU_12K228L_000000C000000.00000000000G3, or the .zip with it) in your Windows Downloads folder and run this again."
fi
echo "default.xexp is title update 2"

step "3/5 Recompiled game code"
"$ROOT/scripts/stage-sdk.sh"
# Made again only when something it is made from changed: the list of functions or
# the recompiler. (Going back to an older build with use_version.sh can do that.)
sources="$(cd "$BUILD/rexglue-sdk" && {
    find src/codegen src/rexglue include/rex/codegen -type f -print0 | sort -z | xargs -0 sha1sum
    sha1sum < "$ROOT/config/fnc_manifest.toml"
} | sha1sum | cut -d' ' -f1)"
if [ ! -f "$BUILD/generated/sources.cmake" ] ||
        [ "$(cat "$BUILD/.generated-from" 2> /dev/null)" != "$sources" ]; then
    # The code of the disc version is kept once, to find what the update moved.
    if [ ! -d "$BUILD/generated-disc" ] &&
            grep -rqs --include='*.cpp' 'DEFINE_REX_FUNC(sub_82CE41A8)' "$BUILD/generated"; then
        mv "$BUILD/generated" "$BUILD/generated-disc"
    fi
    rm -rf "$BUILD/generated" "$BUILD/.generated-from"
    "$ROOT/scripts/setup-linux.sh"
    [ -d "$BUILD/generated-disc" ] ||
        fail "This build needs the code of the disc version once. Tell Claude."
    python3 "$ROOT/tools/find_moved.py" "$BUILD/generated-disc" "$BUILD/generated" \
        "$BUILD/generated/moved_functions.h" FNC_GPU_WAIT=sub_82CE41A8 \
        FNC_NEW_SURFACE=sub_82CD9B08 || fail "The update moved something that was not found again"
    echo "$sources" > "$BUILD/.generated-from"
else
    echo "Up to date"
fi

step "4/5 Android SDK"
android_sdk

step "5/5 The game pack"
"$ROOT/scripts/build-android.sh" pack

step "Done"
if folder="$(downloads)" && cp "$ROOT/dist/Fisticuffs-game.zip" "$folder/Fisticuffs-game.zip"; then
    echo "Fisticuffs-game.zip is in your Windows Downloads folder. Copy it to the device, open"
    echo "Fisticuffs there and select it (Settings > Game pack if you had one before)."
else
    echo "The game pack is $ROOT/dist/Fisticuffs-game.zip"
fi
