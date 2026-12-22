#!/usr/bin/env bash
# Build for Android (ARM64), in two parts that share the patched SDK:
#
#   scripts/build-android.sh app    dist/Fisticuffs-app.apk: launcher, engine and GPU
#                                   plugin, no game code. Run by GitHub for each release;
#                                   signed when FNC_SIGNING_PROPERTIES is set.
#   scripts/build-android.sh pack   dist/Fisticuffs-game.zip: the recompiled game as
#                                   libmain.so. Run by scripts/build.sh; never published.
#
# Both need scripts/install-android-sdk.sh once. The pack also needs
# scripts/setup-linux.sh first, which recompiles the game (build/generated).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build"
ANDROID="$BUILD/android"
NDK="${ANDROID_NDK_ROOT:-$ANDROID/android-ndk-r27c}"
SDK_SRC="$BUILD/rexglue-sdk"
SDK_INSTALL="$BUILD/sdk010-android-install"
JNI="$ANDROID/jniLibs/arm64-v8a"
GRADLE_VERSION="8.9"
# libadrenotools (BSD 2-Clause) loads user-supplied Vulkan drivers such as Mesa
# Turnip without root.
ADRENOTOOLS="$BUILD/libadrenotools"
ADRENOTOOLS_REPO="https://github.com/bylaws/libadrenotools.git"
ADRENOTOOLS_COMMIT="8fae8ce254dfc1344527e05301e43f37dea2df80"
# Frame generation: GameNative's Android port of lsfg-vk 1.0.x (MIT), pinned
# to v1.0.6-android. Later lsfg-vk versions are not MIT; do not move past 1.0.x.
LSFG="$BUILD/lsfg-vk-android"
LSFG_REPO="https://github.com/GameNative/lsfg-vk-android.git"
LSFG_COMMIT="437208aad4296629bc5ebd98570f932c612a69fa"
PART="${1:-}"
[ "$PART" = app ] || [ "$PART" = pack ] || { echo "usage: $0 app|pack" >&2; exit 1; }
# Profile-guided optimization of the game code: FNC_PGO=generate for a
# recording build, or FNC_PGO=use FNC_PGO_PROFILE=<merged .profdata>.
JOBS="${JOBS:-$(nproc)}"

step() { printf '\n==> %s\n' "$*"; }

[ -f "$NDK/build/cmake/android.toolchain.cmake" ] ||
    { echo "Android NDK not found in $NDK; run scripts/install-android-sdk.sh" >&2; exit 1; }
[ "$PART" = app ] || [ -f "$BUILD/generated/sources.cmake" ] ||
    { echo "Recompiled game code not found; run scripts/setup-linux.sh first" >&2; exit 1; }
"$ROOT/scripts/stage-sdk.sh"

if [ ! -f "$ADRENOTOOLS/CMakeLists.txt" ]; then
    step "Fetching libadrenotools"
    git clone "$ADRENOTOOLS_REPO" "$ADRENOTOOLS"
    git -C "$ADRENOTOOLS" -c advice.detachedHead=false checkout --force "$ADRENOTOOLS_COMMIT"
    git -C "$ADRENOTOOLS" submodule update --init --recursive
fi

if [ "$PART" = pack ] && [ ! -f "$LSFG/framegen/CMakeLists.txt" ]; then
    step "Fetching lsfg-vk-android"
    git clone "$LSFG_REPO" "$LSFG"
    git -C "$LSFG" -c advice.detachedHead=false checkout --force "$LSFG_COMMIT"
    git -C "$LSFG" submodule update --init --recursive
fi

toolchain=(-G Ninja -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake"
    -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-33 -DANDROID_STL=c++_shared
    -DCMAKE_BUILD_TYPE=Release)

step "Building the SDK for Android"
cmake -S "$SDK_SRC" -B "$BUILD/sdk010-android-arm64" "${toolchain[@]}" \
    -DCMAKE_INSTALL_PREFIX="$SDK_INSTALL" -DREXGLUE_ADRENOTOOLS_DIR="$ADRENOTOOLS" \
    -DREXGLUE_ENABLE_FSR1=ON \
    > "$BUILD/sdk010-android-configure.log"
cmake --build "$BUILD/sdk010-android-arm64" -j "$JOBS"
cmake --install "$BUILD/sdk010-android-arm64" > "$BUILD/sdk010-android-install.log"

ids="$("$ROOT/scripts/pack-ids.sh")"

if [ "$PART" = pack ]; then
    step "Building the game library"
    cmake -S "$ROOT/project" -B "$BUILD/game-android-arm64" "${toolchain[@]}" \
        -DCMAKE_PREFIX_PATH="$SDK_INSTALL" -DCMAKE_FIND_ROOT_PATH="$SDK_INSTALL" \
        -DFNC_GENERATED_DIR="$BUILD/generated" -DFNC_ENABLE_FSR1=ON \
        -DFNC_LSFG_DIR="$LSFG" \
        -DFNC_PGO="${FNC_PGO:-}" -DFNC_PGO_PROFILE="${FNC_PGO_PROFILE:-}" \
        > "$BUILD/game-android-configure.log"
    cmake --build "$BUILD/game-android-arm64" -j "$JOBS"

    step "Packing the game pack"
    rm -rf "$BUILD/pack" "$ROOT/dist/Fisticuffs-game.zip"
    mkdir -p "$BUILD/pack" "$ROOT/dist"
    "$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip" --strip-unneeded \
        -o "$BUILD/pack/libmain.so" "$BUILD/game-android-arm64/libmain.so"
    printf 'build=%s\n%s\n' "$(tr -d '[:space:]' < "$ROOT/FISTICUFFS_BUILD")" "$ids" > "$BUILD/pack/pack.txt"
    # The library is made from the disc's program with this update; the app needs it, too.
    cp "$ROOT/dist/game/default.xexp" "$BUILD/pack/"
    (cd "$BUILD/pack" && zip -q -X "$ROOT/dist/Fisticuffs-game.zip" pack.txt libmain.so default.xexp)
    echo "Done: $ROOT/dist/Fisticuffs-game.zip"
    exit 0
fi

step "Collecting the native libraries"
rm -rf "$JNI"
mkdir -p "$JNI"
cp "$SDK_INSTALL/lib/librexruntime.so" "$SDK_INSTALL/lib/librexgpu-xenos.so" "$JNI/"
# libadrenotools' hook libraries, loaded from the app's library folder when a
# custom driver is in use.
for hook in libhook_impl.so libmain_hook.so libfile_redirect_hook.so libgsl_alloc_hook.so; do
    cp "$(find "$BUILD/sdk010-android-arm64" "$SDK_SRC/out/linux-arm64" -name "$hook" -print -quit)" "$JNI/"
done
cp "$NDK/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib/aarch64-linux-android/libc++_shared.so" "$JNI/"

if [ ! -x "$ANDROID/gradle-$GRADLE_VERSION/bin/gradle" ]; then
    step "Fetching Gradle $GRADLE_VERSION"
    curl -sS -L -o "$ANDROID/gradle.zip" \
        "https://services.gradle.org/distributions/gradle-$GRADLE_VERSION-bin.zip"
    unzip -q -o "$ANDROID/gradle.zip" -d "$ANDROID"
fi

if [ ! -f "$ANDROID/debug.keystore" ]; then
    step "Creating a debug signing key"
    keytool -genkeypair -keystore "$ANDROID/debug.keystore" -storepass android -keypass android \
        -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
        -dname "CN=FNC Reborn debug, O=FNC Reborn" > /dev/null 2>&1
fi

VARIANT=debug
[ -z "${FNC_SIGNING_PROPERTIES:-}" ] || VARIANT=release
step "Packaging the APK ($VARIANT)"
mkdir -p "$ANDROID/legal/legal"
cp "$ROOT/LICENSE" "$ROOT/NOTICE" "$ROOT/THIRD_PARTY_NOTICES.md" "$ANDROID/legal/legal/"
FNC_PACK_ABI="$(printf '%s\n' "$ids" | sed -n 's/^abi=//p')"
FNC_PACK_SOURCE="$(printf '%s\n' "$ids" | sed -n 's/^source=//p')"
export FNC_PACK_ABI FNC_PACK_SOURCE
export ANDROID_HOME="$ANDROID/sdk"
# Keep Gradle's and the Android plugin's files with the rest of the build,
# whatever HOME is.
export GRADLE_USER_HOME="$ANDROID/gradle-home"
export ANDROID_USER_HOME="$ANDROID/android-home"
# Shown in the launcher and in every log, so a log says which build made it.
FNC_COMMIT="$(git -C "$ROOT" rev-parse --short HEAD 2> /dev/null || echo unknown)"
[ -z "$(git -C "$ROOT" status --porcelain --untracked-files=no 2> /dev/null)" ] || FNC_COMMIT+="+edits"
export FNC_COMMIT
task="assembleDebug"
[ "$VARIANT" = release ] && task="assembleRelease"
# Again after a while: the servers with Gradle's libraries sometimes turn requests down.
for wait in 60 180 0; do
    (cd "$ROOT/android" && "$ANDROID/gradle-$GRADLE_VERSION/bin/gradle" --no-daemon -q \
        --project-cache-dir "$ANDROID/gradle-project-cache" "$task") > "$BUILD/gradle.log" 2>&1 && break
    if [ "$wait" = 0 ] || ! grep -q "Could not \(GET\|resolve\)" "$BUILD/gradle.log"; then
        tail -30 "$BUILD/gradle.log" >&2
        exit 1
    fi
    sleep "$wait"
done
mkdir -p "$ROOT/dist"
cp "$(find "$ROOT/android/app/build/outputs/apk/$VARIANT" -name '*.apk' -print -quit)" \
    "$ROOT/dist/Fisticuffs-app.apk"
# This APK is published, so the recompiled game must never be in it.
if unzip -l "$ROOT/dist/Fisticuffs-app.apk" | grep -q 'libmain\.so'; then
    rm -f "$ROOT/dist/Fisticuffs-app.apk"
    echo "The game's code is in the APK; it was deleted" >&2
    exit 1
fi
echo "Done: $ROOT/dist/Fisticuffs-app.apk"
