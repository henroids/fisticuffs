#!/usr/bin/env bash
# What Fisticuffs Setup does in Ubuntu. The window (window.ps1) starts it next to job.txt:
#
#   make-game-pack.sh probe    as the usual user: who he is, and what an earlier run left
#   make-game-pack.sh make     as root: everything, from the tools to the finished folder
#   make-game-pack.sh stop     as root: ends a "make" with all it started
#
# job.txt: the Ubuntu user, the disc image, title update 2, the folder to fill (Windows
# paths, the first two may be empty), and copy, move or none for the disc image.
#
# Lines that start with ## are for the window, the rest goes to its log:
#   ##STEP <1 to 6>  ##PERCENT <of the step>  ##DISC  ##UPDATE  ##MISSING <what>
#   ##STOP <why, for the person>  ##DONE
set -uo pipefail

REPO="${FNC_SETUP_REPO:-https://github.com/henroids/fisticuffs}"
API="${FNC_SETUP_API:-https://api.github.com/repos/henroids/fisticuffs/releases/latest}"
PID_FILE=/run/fisticuffs-setup.pid
HERE="$(cd "$(dirname "$0")" && pwd)"
PACKAGE=TU_12K228L_000000C000000.00000000000G3

# The drivers of the tests (docs/TESTS.md): name in the folder, address, SHA-256.
DRIVERS=(
    "Adreno 740 (AYN Thor) - Turnip Gen8 V39.zip"
    https://github.com/StevenMXZ/Adreno-Tools-Drivers/releases/download/v39/Turnip_Gen8_V39.zip
    572e415c11b636ea2a4c4968c60a9b24e459302549c8ea38e814dbd07e40654d
    "Adreno 722 (Retroid Pocket Duo) - Turnip Duo v5.1.zip"
    https://github.com/sherft2607/turnip-adreno722-duo/releases/download/5.1/Turnip-Duo-v5.1.zip
    f8d7ff8abb0493d1b4ba99094509548f97d944682fabe504c08192707f9ad11e
)

stop() { printf '##STOP %s\n' "$*"; exit 1; }
step() { printf '##STEP %s\n' "$1"; }
percent() { printf '##PERCENT %s\n' "$1"; }

probe() {
    local version
    version="$(. /etc/os-release && echo "$VERSION_ID")"
    echo "##VERSION $version"
    echo "##USER $(id -un)"
    if [ -f "$HOME/fisticuffs/dist/game/default.xex" ] && [ -f "$HOME/fisticuffs/dist/game/default.xexp" ]; then
        echo "##GAME"
    fi
}

stop_running() {
    local pid
    pid="$(cat "$PID_FILE" 2> /dev/null)" || return 0
    # Only if that number is still our own, and not something newer.
    if [ -n "$pid" ] && grep -qa make-game-pack "/proc/$pid/cmdline" 2> /dev/null; then
        pkill -TERM -s "$pid"
        for _ in 1 2 3 4 5 6; do
            pgrep -s "$pid" > /dev/null || break
            sleep 0.5
        done
        pkill -KILL -s "$pid"
    fi
    rm -f "$PID_FILE"
}

as_user() { runuser -u "$user" -- env HOME="$home" USER="$user" LOGNAME="$user" "$@"; }

# Installs what is missing. Its progress is <from> to <to> percent of the step.
install_packages() {
    local from="$1" to="$2" package missing=() line share
    shift 2
    for package in "$@"; do
        [ "$(dpkg-query -W -f='${Status}' "$package" 2> /dev/null)" = "install ok installed" ] || missing+=("$package")
    done
    [ "${#missing[@]}" -gt 0 ] || return 0
    echo "Installing: ${missing[*]}"
    export DEBIAN_FRONTEND=noninteractive
    dpkg --configure -a
    apt-get update -q || return 1
    while IFS= read -r line; do
        case "$line" in
            dlstatus:*|pmstatus:*)
                share="$(cut -d: -f3 <<< "$line")"
                share="${share%%.*}"
                [[ "$share" =~ ^[0-9]+$ ]] || continue
                [ "${line%%:*}" = dlstatus ] && share=$((share / 2)) || share=$((50 + share / 2))
                percent $((from + share * (to - from) / 100))
                ;;
            '##EXIT 0') return 0 ;;
            '##EXIT '*) return 1 ;;
            *) echo "$line" ;;
        esac
    done < <(apt-get install -y -q -o APT::Status-Fd=1 "${missing[@]}" < /dev/null 2>&1; echo "##EXIT $?")
    return 1
}

# Turns what the build says into steps and percentages. The reason of a failure ends up in $reason.
build() {
    local line shown=-1 now from=0 share=100 status=1
    reason=""
    while IFS= read -r line; do
        case "$line" in
            '##EXIT '*) status="${line#'##EXIT '}"; continue ;;
            '=== ['*'] 2/5 '*) step 2; from=0 share=100 ;;
            '=== ['*'] 3/5 '*) step 3; from=5 share=75 ;;
            '=== ['*'] 4/5 '*) step 4; from=0 share=100 ;;
            '=== ['*'] 5/5 '*) step 5; from=0 share=45 ;;
            'default.xex is the supported version') echo "##DISC"; percent 60 ;;
            'default.xexp is title update 2') echo "##UPDATE"; percent 100 ;;
            '==> Recompiling the game'*) percent 82 ;;
            '==> Fetching the Android command-line tools') percent 5 ;;
            '==> Accepting the Android SDK licences'*) percent 20 ;;
            '==> Fetching the Android NDK'*) percent 45 ;;
            '==> Building the game library') from=45 share=52 ;;
            '!!! '*) reason="${line#'!!! '}" ;;
            'FAILED: '*) reason="${line#'FAILED: '}" ;;
            *'No space left on device'*) reason="no space" ;;
            *'Could not resolve host'*|*'Temporary failure in name resolution'*) reason="no internet" ;;
            *Killed*|*'signal 9'*|*'out of memory'*) reason="no memory" ;;
        esac
        if [[ "$line" =~ ^\[([0-9]+)/([0-9]+)\] ]]; then
            now=$((from + share * BASH_REMATCH[1] / BASH_REMATCH[2]))
            [ "$now" = "$shown" ] || percent "$now"
            shown="$now"
        fi
        echo "$line"
    done < <(as_user env FNC_SETUP=1 bash "$home/fisticuffs/scripts/build.sh" "$@" < /dev/null 2>&1; echo "##EXIT $?")
    return "$status"
}

why() {
    case "$1" in
        *'different version of the game'*|*'not the supported version'*)
            echo "This disc image is another version of the game. Only Fight Night Champion (USA, Europe), the disc version, works." ;;
        *'no default.xex'*) echo "This isn't the disc image of an Xbox 360 game, or it is damaged." ;;
        *'title update 2'*) echo "The file you picked for title update 2 is another update." ;;
        'no space') echo "Drive C: is full. Free some space and start again. What is finished stays." ;;
        'no internet') echo "Ubuntu has no internet. A VPN can be the reason. Restart the PC and start again. What is finished stays." ;;
        'no memory') echo "Ubuntu ran out of memory. Close other programs and start again. What is finished stays." ;;
        '') echo "The build stopped. The reason is near the end of the log. Starting again often helps." ;;
        *) echo "The build stopped: $1" ;;
    esac
}

# Puts <address> at <file> if it has the right SHA-256.
fetch() {
    local address="$1" file="$2" sum="$3"
    [ "$(sha256sum < "$file" 2> /dev/null | cut -d' ' -f1)" = "$sum" ] && return 0
    if curl -fsSL --retry 3 -o "$file.part" "$address" &&
            [ "$(sha256sum < "$file.part" | cut -d' ' -f1)" = "$sum" ]; then
        mv -f "$file.part" "$file"
    else
        rm -f "$file.part"
        return 1
    fi
}

fill_folder() {
    local folder="$1" disc="$2" i number="" address="" sum="" pack="$home/fisticuffs/dist/Fisticuffs-game.zip"
    mkdir -p "$folder/Driver" && cp "$pack" "$folder/Fisticuffs-game.zip.part" &&
        mv -f "$folder/Fisticuffs-game.zip.part" "$folder/Fisticuffs-game.zip" || return 1
    percent 10
    read -r number address sum < <(curl -fsSL --retry 3 "$API" | python3 -c '
import json, sys
release = json.load(sys.stdin)
for asset in release["assets"]:
    if asset["name"].endswith(".apk"):
        print(release["tag_name"].lstrip("f"), asset["browser_download_url"], asset["digest"].partition(":")[2])
        break')
    if [ -n "$sum" ] && fetch "$address" "$folder/Fisticuffs-$number.apk" "$sum"; then
        # An older one from the last time would only confuse.
        find "$folder" -maxdepth 1 -name 'Fisticuffs-[0-9]*.apk' ! -name "Fisticuffs-$number.apk" -delete
    else
        echo "##MISSING app"
    fi
    percent 25
    for ((i = 0; i < ${#DRIVERS[@]}; i += 3)); do
        fetch "${DRIVERS[i + 1]}" "$folder/Driver/${DRIVERS[i]}" "${DRIVERS[i + 2]}" || echo "##MISSING driver"
    done
    percent 35
    {
        echo "FISTICUFFS: WHAT TO DO NOW"
        echo
        echo "1. Copy this whole folder to your device, for example into its Download folder."
        echo "   A memory card has to be formatted as exFAT, because the disc image is so big."
        if [ "$disc" = none ]; then
            echo "   Your disc image (.iso) is not in here, as you wished. Copy it yourself. You"
            echo "   only need it the first time."
        fi
        echo "2. On the device, open the folder and tap Fisticuffs-...apk to install the app."
        echo "   Android asks whether this source may install apps. Allow it."
        echo "3. Open Fisticuffs, tap \"Allow file access\" and turn it on."
        echo "4. \"Select game pack (.zip)\": pick Fisticuffs-game.zip."
        echo "5. \"Select disc image (.iso)\": pick your disc image. It takes some minutes."
        echo "6. \"Driver\", \"Add (.zip)\": pick the one for your device from the folder Driver."
        echo "   Another Adreno 740 device: the one of the AYN Thor. Another chip: try without."
        echo "7. Tap Play. The first start takes longer."
        echo
        echo "On the Retroid Pocket Duo, set the screen to 60 Hz in Android's settings."
        echo "Afterwards you can delete this folder from the device."
        echo
        echo "Don't share this folder: the game pack contains code of your copy of the game."
        echo "Help: https://github.com/henroids/fisticuffs/blob/main/docs/INSTALL.md"
    } | sed 's/$/\r/' > "$folder/Read me first.txt"
}

make() {
    local job=() user home iso update folder disc source="" packages=() source_name
    echo "$$" > "$PID_FILE"
    trap 'rm -f "$PID_FILE"' EXIT
    mapfile -t job < <(tr -d '\r' < "$HERE/job.txt")
    user="${job[0]}" iso="${job[1]}" update="${job[2]}" folder="${job[3]}" disc="${job[4]}"
    home="$(getent passwd "$user" | cut -d: -f6)"
    [ -n "$home" ] || stop "Ubuntu has no user named $user."
    folder="$(wslpath -u "$folder")" && [ -d "$folder" ] || stop "Ubuntu can't open the folder for the result."
    if [ -n "$iso" ]; then
        iso="$(wslpath -u "$iso")" && head -c 1 "$iso" > /dev/null 2>&1 ||
            stop "Ubuntu can't open your disc image. Put it on drive C: (not on a network drive) and pick it again."
    fi

    step 1
    install_packages 0 10 git ca-certificates || stop "The tools couldn't be installed. Is the PC online? Start again to go on."
    if [ ! -d "$home/fisticuffs/.git" ]; then
        [ ! -e "$home/fisticuffs" ] || stop "In Ubuntu there is another folder named fisticuffs. Rename it and start again."
        as_user git clone "$REPO" "$home/fisticuffs" 2>&1 || stop "The project couldn't be downloaded. Is the PC online? Start again to go on."
    elif ! as_user git -C "$home/fisticuffs" pull --ff-only 2>&1; then
        echo "The project couldn't be brought up to date. Going on with the one that is there."
    fi
    [ -f "$home/fisticuffs/scripts/packages.txt" ] || stop "The project in Ubuntu is too old and couldn't be updated. Is the PC online?"
    percent 15
    read -r -d '' -a packages < "$home/fisticuffs/scripts/packages.txt"
    install_packages 15 100 "${packages[@]}" || stop "The tools couldn't be installed. Is the PC online? Start again to go on."
    percent 100

    if [ -n "$update" ]; then
        source="$(wslpath -u "$update")"
        as_user mkdir -p "$home/fisticuffs/dist"
        # tools/title_update.py goes by the name.
        rm -f "$home/fisticuffs/dist/$PACKAGE" "$home/fisticuffs/dist/title-update.zip"
        case "${source,,}" in
            *.zip) source_name=title-update.zip ;;
            *) source_name="$PACKAGE" ;;
        esac
        cp "$source" "$home/fisticuffs/dist/$source_name" && chown "$user" "$home/fisticuffs/dist/$source_name" ||
            stop "Ubuntu can't open your title update 2. Put it on drive C: and pick it again."
    fi
    build ${iso:+"$iso"} || stop "$(why "$reason")"

    step 6
    fill_folder "$folder" "$disc" || stop "The folder couldn't be filled. Is drive C: full?"
    echo "##DONE"
}

case "${1:-}" in
    probe) probe ;;
    make) stop_running; exec setsid --wait bash "$0" session ;;
    session) exec 2>&1; make ;;
    stop) stop_running ;;
    *) sed -n '2,6p' "$0"; exit 1 ;;
esac
