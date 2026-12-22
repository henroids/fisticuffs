#!/usr/bin/env python3
"""Finds functions of the disc version in the recompiled code of title update 2.

usage: find_moved.py <generated code, disc> <generated code, update 2> <out.h> NAME=sub_82...

An update moves nearly every function. Two of them are not in the list of FNCReborn-TU2:
this compares what they do, instruction by instruction and without the addresses, with every
function of the update, and writes "#define NAME_ADDRESS <where it is now>".
"""

import difflib
import re
import sys
from pathlib import Path

START = re.compile(r"DEFINE_REX_FUNC\((sub_[0-9A-F]{8})\)")
NUMBER = re.compile(r"(?<![\w.])-?(?:0x[0-9A-Fa-f]+|\d+)\b|loc_[0-9A-F]+|sub_[0-9A-F]+")
MOVES = {"b", "bl", "lis", "addi", "ori", "oris", "addis"}  # their numbers are addresses


def functions(folder, wanted=None):
    """name -> its instructions, with addresses taken out"""
    found = {}
    for path in sorted(folder.rglob("*.cpp")):
        name = None
        for line in path.read_text(errors="replace").splitlines():
            start = START.search(line)
            if start:
                name = start[1] if wanted is None or start[1] in wanted else None
                if name:
                    found[name] = []
            elif name and line.startswith("\t// "):
                code = line[4:]
                opcode = code.split(" ", 1)[0]
                if opcode in MOVES or opcode[0] == "b":
                    code = NUMBER.sub("#", code)
                found[name].append(code)
    return found


def main():
    if len(sys.argv) < 5:
        sys.exit(__doc__)
    wanted = dict(item.split("=") for item in sys.argv[4:])
    old = functions(Path(sys.argv[1]), set(wanted.values()))
    new = functions(Path(sys.argv[2]))
    lines = ["// Made by tools/find_moved.py.", "#pragma once"]
    for name, before in wanted.items():
        code = old.get(before)
        if not code:
            sys.exit(f"{before} is not in the code of the disc version")
        candidates = []
        for function, other in new.items():
            if abs(len(other) - len(code)) <= max(2, len(code) // 10):
                matcher = difflib.SequenceMatcher(None, code, other, autojunk=False)
                if matcher.quick_ratio() > 0.85:
                    candidates.append((matcher.ratio(), function))
        candidates.sort(reverse=True)
        shown = ", ".join(f"{function} {ratio:.3f}" for ratio, function in candidates[:3])
        print(f"{name}: {before}, {len(code)} instructions, is now: {shown or 'nothing like it'}")
        if not candidates or candidates[0][0] < 0.9 or (
                len(candidates) > 1 and candidates[0][0] - candidates[1][0] < 0.03):
            sys.exit(f"{name}: no single match")
        lines.append(f"#define {name}_ADDRESS {candidates[0][1][4:]}")
    Path(sys.argv[3]).write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
