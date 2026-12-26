#!/usr/bin/env bash
# The Ubuntu part of Fisticuffs Setup with stand-ins for the build, the downloads and the
# Windows paths. Needs root, as in WSL: sudo bash tests/installer_ubuntu.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT
chmod 755 "$OUT"
id fisticuffs-test > /dev/null 2>&1 || useradd -M -d "$OUT/home" fisticuffs-test
trap 'userdel fisticuffs-test; rm -rf "$OUT"' EXIT
usermod -d "$OUT/home" fisticuffs-test
mkdir -p "$OUT/bin" "$OUT/home" "$OUT/project/scripts" "$OUT/setup [1] & co" "$OUT/games"
cp "$ROOT/scripts/installer/make-game-pack.sh" "$OUT/setup [1] & co/"
export PATH="$OUT/bin:$PATH" FNC_SETUP_REPO="$OUT/project" FNC_SETUP_API=api

printf '#!/bin/sh\necho "$2"\n' > "$OUT/bin/wslpath"
# The app's address works, those of the drivers don't.
cat > "$OUT/bin/curl" <<'STUB'
#!/bin/bash
[ "${@: -1}" = api ] && { sum="$(printf app | sha256sum | cut -d' ' -f1)"
    echo '{"tag_name": "f70", "assets": [{"name": "a.apk", "browser_download_url": "app", "digest": "sha256:'"$sum"'"}]}'; exit; }
[ "${@: -1}" = app ] && { while [ "$1" != -o ]; do shift; done; printf app > "$2"; exit; }
exit 22
STUB
chmod +x "$OUT"/bin/*

echo bash > "$OUT/project/scripts/packages.txt"
cat > "$OUT/project/scripts/build.sh" <<'STUB'
#!/bin/bash
cd "$(dirname "$0")/.."
echo "=== [10:00:00] 2/5 Game program from your disc ==="
case "${1:-}" in
    *wrong*) echo "!!! This is a different version of the game. Only"; exit 1 ;;
    *offline*) echo "fatal: Could not resolve host: github.com"; exit 1 ;;
esac
[ -f dist/title-update.zip ] && [ "$(id -un)" = fisticuffs-test ] && [ "$FNC_SETUP" = 1 ] || exit 1
echo "default.xex is the supported version"
echo "default.xexp is title update 2"
echo "=== [10:00:00] 3/5 Recompiled game code ==="
echo "[1/2] Building"
echo "[2/2] Building"
case "${1:-}" in *slow*) sleep 60 ;; esac
echo "=== [10:00:00] 4/5 Android SDK ==="
echo "=== [10:00:00] 5/5 The game pack ==="
echo "[2/2] Building"
echo "==> Building the game library"
echo "[1/2] Building"
echo pack > dist/Fisticuffs-game.zip
STUB
git -C "$OUT/project" init -q -b main
git -C "$OUT/project" add .
git -C "$OUT/project" -c user.name=test -c user.email=noreply@example.com commit -qm test
chown -R fisticuffs-test "$OUT/home" "$OUT/project"

cd "$OUT/setup [1] & co"
fail() { echo "FAILED  $1"; cat "$OUT/log"; exit 1; }
job() {
    rm -rf "$OUT/result"
    mkdir "$OUT/result"
    [ -z "$1" ] || echo disc > "$OUT/games/$1"
    echo update > "$OUT/games/Update (2).ZIP"
    printf '%s\r\n' fisticuffs-test "${1:+$OUT/games/$1}" "$OUT/games/Update (2).ZIP" "$OUT/result" "$2" > job.txt
}
has() { grep -qF -- "$1" "$OUT/log" || fail "no \"$1\""; }

job "Fight [Night] & 'Champion'.iso" none
touch "$OUT/result/Fisticuffs-61.apk" "$OUT/result/Fisticuffs-mine.apk"
bash make-game-pack.sh make > "$OUT/log" || fail "a whole run"
for line in "##STEP 1" "##DISC" "##UPDATE" "##STEP 3" "##PERCENT 42" "##PERCENT 80" "##STEP 4" "##STEP 5" \
        "##PERCENT 45" "##PERCENT 71" "##STEP 6" "##MISSING driver" "##DONE"; do has "$line"; done
grep -q "MISSING app" "$OUT/log" && fail "the app is missing"
[ "$(cat "$OUT/result/Fisticuffs-70.apk")" = app ] && [ -s "$OUT/result/Fisticuffs-game.zip" ] &&
    [ ! -e "$OUT/result/Fisticuffs-61.apk" ] && [ -e "$OUT/result/Fisticuffs-mine.apk" ] &&
    grep -q "is not in here" "$OUT/result/Read me first.txt" || fail "the folder"
echo "ok      a whole run, with a difficult file name"

job "wrong.iso" copy
bash make-game-pack.sh make > "$OUT/log" && fail "the wrong disc was taken"
has "##STOP This disc image is another version of the game."
job "offline.iso" copy
bash make-game-pack.sh make > "$OUT/log" && fail "no internet"
has "##STOP Ubuntu has no internet."
printf '%s\n' fisticuffs-test "$OUT/games/none.iso" "" "$OUT/result" copy > job.txt
bash make-game-pack.sh make > "$OUT/log" && fail "a disc image that isn't there"
has "##STOP Ubuntu can't open your disc image."
echo "ok      a wrong disc, no internet and a missing file"

job "slow.iso" copy
bash make-game-pack.sh make > "$OUT/log" &
for _ in $(seq 100); do grep -q "##PERCENT 80" "$OUT/log" && break; sleep 0.1; done
bash make-game-pack.sh stop
wait $! && fail "it wasn't stopped"
grep -q "##DONE" "$OUT/log" && fail "it went on"
for _ in $(seq 50); do pgrep -u fisticuffs-test > /dev/null || break; sleep 0.1; done
pgrep -u fisticuffs-test > /dev/null && fail "something still runs"
[ ! -e /run/fisticuffs-setup.pid ] || fail "it left its mark"
job "" copy
bash make-game-pack.sh make > "$OUT/log" || fail "going on after a stop"
has "##DONE"
echo "ok      stopping, and going on"
