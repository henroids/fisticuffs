#!/usr/bin/env python3
"""The numbers for docs/TESTS.md, docs/DEVLOG.md and README.md, from the log zips the app sends.

    python3 tools/log_summary.py <log zip or folder> [...]            # every 10 seconds of each run
    python3 tools/log_summary.py --fights <log zip or folder> [...]   # one table row per device and build

A fight in the ring is told by its 50 or more render passes per frame. A run that is in several
zips counts once. The loads are those of the app: 100% is one core.
"""
import re
import sys
import zipfile
from pathlib import Path

FRAME = re.compile(r" (\d\d:\d\d:\d\d)\..*\[FNC-PERF\] ([\d.]+) fps .*?per frame: (\d+) passes, (\d+) draws")
LOAD = re.compile(r"\[FNC-PERF\] load: app (\d+)% of a core(?: \| gpu (\d+)% busy, (\d+) MHz)?")
HEAT = re.compile(r"\[FNC-PERF\] clocks: .*temperatures cpu (\d+)")
WORK = re.compile(r"\[FNC-GPU\] per frame over \d+ frames: ([\d.]+) ms")
SOUND = re.compile(r"audio stats: .*?([\d.]+) frames/s played \(real time is ([\d.]+)\)")
LEVEL = re.compile(r"peak ([\d.]+), bass ([\d.]+), \d+ samples clipped, (\d+) frames without")
BREAKS = re.compile(r"commentary broken off (\d+) times")
APP = re.compile(r"Fisticuffs \S+-f(\d+)[^|]*\| ([^|]+) \| .*?driver ([^|]+?)(?: \(.*?)? \|")
RING_PASSES = 50
ROW = "{:>8} {:>5} {:>6} {:>5} {:>4}% {:>5} {:>4}% {:>4} {:>5} {:>5} {:>5} {:>6}"


def runs(paths):
    """(folder, first lines of run.txt, log) of every run, each only once."""
    seen = set()
    zips = [z for p in map(Path, paths) for z in (sorted(p.rglob("*.zip")) if p.is_dir() else [p])]
    for path in zips:
        with zipfile.ZipFile(path) as logs:
            names = set(logs.namelist())
            for name in sorted(n for n in names if n.endswith("/run.txt")):
                folder = name[:-len("run.txt")]
                about = logs.read(name).decode(errors="replace").split("\n")
                # The newest run's log is still outside its folder.
                log = folder + "FNCReborn.log"
                if log not in names:
                    log = "latest/FNCReborn.log"
                if log in names and (about[0], folder) not in seen:
                    seen.add((about[0], folder))
                    yield folder, about, logs.read(log).decode(errors="replace")


def every_10_seconds(folder, about, log):
    print(f"\n{folder}\n{about[0]}\n{about[2]}")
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
            rows[-1][4:7] = [match[2] or "?", match[3] or "?", match[1]]
        elif rows and (match := HEAT.search(line)):
            rows[-1][7] = match[1]
    for row in rows:
        print(ROW.format(*row))


def add_fight(table, about, log):
    app = APP.search(about[0])
    if not app:
        return
    limit = re.search(r"fnc_frame_rate=(\d+)", about[2])
    scale = re.search(r"resolution_scale=(\d+)", about[2])
    key = (app[2].strip(), int(app[1]), app[3].strip(), limit[1] if limit else "30", scale[1] if scale else "1")
    values = {name: [] for name in ("fps", "work", "busy", "load", "heat", "breaks", "missing")}
    ring = False
    for line in log.splitlines():
        if match := FRAME.search(line):
            ring = int(match[3]) >= RING_PASSES
            if ring:
                values["fps"].append(float(match[2]))
        if not ring:
            continue
        if match := WORK.search(line):
            values["work"].append(float(match[1]))
        elif match := LOAD.search(line):
            values["load"].append(int(match[1]))
            if match[2]:
                values["busy"].append(int(match[2]))
        elif match := HEAT.search(line):
            values["heat"].append(int(match[1]))
        if match := BREAKS.search(line):
            values["breaks"].append(int(match[1]))
        if match := SOUND.search(line):
            values["missing"].append(max(0, 100 - 100 * float(match[1]) / float(match[2])))
    if len(values["fps"]) >= 3:
        total = table.setdefault(key, {name: [] for name in values})
        for name, found in values.items():
            total[name] += found


def print_fights(table):
    def mean(found, digits=0, unit=""):
        return f"{sum(found) / len(found):.{digits}f}{unit}" if found else "–"

    device = None
    for key in sorted(table):
        values = table[key]
        if key[0] != device:
            device = key[0]
            name = device.split(" ", 1)[1]  # without the maker
            print(f"\n### {name}\n\n| Build | Driver | Limit | In the ring | FPS | Lowest | Graphics work | "
                  "Graphics chip | CPU | Temperature | Sound missing | Commentary breaks |\n" + "|---" * 12 + "|")
        minutes = len(values["fps"]) / 6  # a line every 10 seconds
        breaks = f"{sum(values['breaks']) / minutes:.0f} a minute" if values["breaks"] else "–"
        heat = f"{mean(values['heat'])} °C, at most {max(values['heat'])}" if values["heat"] else "–"
        limit = key[3] + (", 1440p" if key[4] == "2" else "")
        print(f"| {key[1]} | {key[2]} | {limit} | {minutes:.1f} min | {mean(values['fps'], 1)} | "
              f"{min(values['fps']):.1f} | {mean(values['work'], 1, ' ms')} | {mean(values['busy'], 0, '%')} | "
              f"{mean(values['load'], 0, '%')} | {heat} | {mean(values['missing'], 0, '%')} | {breaks} |")


def main():
    fights = sys.argv[1:2] == ["--fights"]
    paths = sys.argv[2 if fights else 1:] or sys.exit(__doc__)
    table = {}
    for run in runs(paths):
        if fights:
            add_fight(table, *run[1:])
        else:
            every_10_seconds(*run)
    print_fights(table)


if __name__ == "__main__":
    main()
