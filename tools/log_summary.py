#!/usr/bin/env python3
"""The numbers for docs/DEVLOG.md and README.md, from the log zips the app sends.

    python3 tools/log_summary.py <log zip> [...]

One table per run: a line for each 10 seconds with frame rate, passes and draws per frame,
GPU and CPU load, and the sound: gaps, loudest moment (1 is the limit), loudest bass, and how
much of the time the game itself made no sound. Scenes with around 800 draws are fights in the ring.
"""
import re
import sys
import zipfile

FRAME = re.compile(r" (\d\d:\d\d:\d\d)\..*\[FNC-PERF\] ([\d.]+) fps .*?per frame: (\d+) passes, (\d+) draws")
LOAD = re.compile(r"\[FNC-PERF\] load: app (\d+)% of a core \| gpu (\d+)% busy, (\d+) MHz")
HEAT = re.compile(r"\[FNC-PERF\] clocks: .*temperatures cpu (\d+)")
SOUND = re.compile(r"audio stats: .*?([\d.]+) frames/s played \(real time is ([\d.]+)\)")
LEVEL = re.compile(r"peak ([\d.]+), bass ([\d.]+), \d+ samples clipped, (\d+) frames without")
ROW = "{:>8} {:>5} {:>6} {:>5} {:>4}% {:>5} {:>4}% {:>4} {:>5} {:>5} {:>5} {:>6}"


def summarize(name, run, log):
    print(f"\n{name}\n{run}")
    print(ROW.format("time", "fps", "passes", "draws", "gpu", "MHz", "cpu", "cpuC", "gaps", "peak", "bass", "silent"))
    rows, sound = [], ["?"] * 4
    for line in log.splitlines():
        if match := SOUND.search(line):
            sound[0] = f"{max(0, 100 - 100 * float(match[1]) / float(match[2])):.0f}%"
        if match := LEVEL.search(line):
            # 187.5 frames a second, a line every 5 seconds.
            sound[1:] = [match[1], match[2], f"{min(100, 100 * int(match[3]) / 937.5):.0f}%"]
        if match := FRAME.search(line):
            rows.append([*match.groups(), "?", "?", "?", "?", *sound])
        elif rows and (match := LOAD.search(line)):
            rows[-1][4:7] = [match[2], match[3], match[1]]
        elif rows and (match := HEAT.search(line)):
            rows[-1][7] = match[1]
    for row in rows:
        print(ROW.format(*row))


for path in sys.argv[1:] or sys.exit(__doc__):
    with zipfile.ZipFile(path) as logs:
        runs = sorted(n[:-len("run.txt")] for n in logs.namelist() if n.endswith("/run.txt"))
        for folder in runs:
            # The newest run's log is still outside its folder.
            log = folder + "FNCReborn.log"
            if log not in logs.namelist():
                log = "latest/FNCReborn.log"
            if log in logs.namelist():
                run = logs.read(folder + "run.txt").decode(errors="replace").split("\n")
                summarize(folder, f"{run[0]}\n{run[2]}", logs.read(log).decode(errors="replace"))
