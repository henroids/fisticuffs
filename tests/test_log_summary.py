#!/usr/bin/env python3
"""tools/log_summary.py with a made-up log whose numbers are known. Run by tests/run.sh."""
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

TOOL = Path(__file__).resolve().parent.parent / "tools/log_summary.py"
ABOUT = ("Fisticuffs 2.0.2-f50 (abc) | Maker Device | Chip | GPU X | driver Turnip (Mesa) | pack 50\n\n"
         "fnc_frame_rate=30\n")


def ten_seconds(second, fps, passes, load, heat):
    start = f"[2026-01-01 10:00:{second:02}.000] [info] "
    return (f"{start}[FNC-PERF] {fps} fps | mem 1 MB | per frame: {passes} passes, 500 draws\n"
            f"{start}[FNC-PERF] load: app {load}% of a core | gpu 70% busy, 600 MHz\n"
            f"{start}[FNC-PERF] clocks: cpu0 1 GHz | temperatures cpu {heat}°C, gpu 60°C\n"
            f"{start}commentary broken off 2 times\n")


# Three stretches in the ring, then a menu (few passes), which must not count.
LOG = (ten_seconds(0, "30.0", 60, 200, 60) + ten_seconds(10, "29.0", 60, 220, 64)
       + ten_seconds(20, "28.0", 60, 240, 68) + ten_seconds(30, "10.0", 20, 900, 99))
EXPECTED = ("| 50 | Turnip | 30 | 0.5 min | 29.0 | 28.0 | – | 70% | 220% | 64 °C, at most 68 | – | 12 a minute |")

with tempfile.TemporaryDirectory() as folder:
    for name in ("a.zip", "b.zip"):  # the same run in two zips counts once
        with zipfile.ZipFile(Path(folder) / name, "w") as logs:
            logs.writestr("runs/one/run.txt", ABOUT)
            logs.writestr("runs/one/FNCReborn.log", LOG)
    found = subprocess.run([sys.executable, TOOL, "--fights", folder], check=True,
                           capture_output=True, text=True, encoding="utf-8").stdout
if EXPECTED not in found:
    sys.exit(f"FAILED  log summary\nexpected {EXPECTED}\nfound {found}")
print("ok      log summary")
