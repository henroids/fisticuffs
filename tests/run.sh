#!/usr/bin/env bash
# Runs the tests on a computer, without a phone or the game. Needs a JDK (17 or newer), an Android
# platform (ANDROID_JAR, or the newest in ANDROID_HOME) and Ubuntu's libandroid-json-java.
set -euo pipefail
cd "$(dirname "$0")/.."
ANDROID_JAR="${ANDROID_JAR:-$(find "${ANDROID_HOME:?}/platforms" -name android.jar | sort -V | tail -1)}"
JSON=/usr/share/java/com.android.json.jar
APP=android/app/src/main/java/io/github/fncreborn/android
OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT
mkdir "$OUT/app" "$OUT/tests" "$OUT/tmp"

# The app's code against the real Android, the tests against the stand-in in tests/fake.
javac -proc:none -d "$OUT/app" -cp "$ANDROID_JAR" tests/BuildConfig.java \
    "$APP"/{Updater,PcShare,GamePack,Storage,IsoInstaller}.java
javac -proc:none -d "$OUT/tests" -cp "$OUT/app:$JSON" tests/fake/android/content/Context.java tests/AppTests.java
java -Djava.io.tmpdir="$OUT/tmp" -cp "$OUT/tests:$OUT/app:$JSON:$ANDROID_JAR" \
    io.github.fncreborn.android.AppTests
python3 tests/test_log_summary.py
