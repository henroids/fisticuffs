#!/usr/bin/env python3
"""The pictures of tests/installer_windows.ps1 out of the log of its run on GitHub.

usage: installer_pictures.py <run.log> <folder>
"""
import base64
import re
import sys
from pathlib import Path

name, data = None, ""
for line in Path(sys.argv[1]).read_text(errors="replace").splitlines():
    if match := re.search(r"PICTURE (.+)$", line):
        if match[1] == "END":
            Path(sys.argv[2], f"{name}.jpg").write_bytes(base64.b64decode(data))
        name, data = match[1], ""
    elif match := re.search(r"DATA (\S+)$", line):
        data += match[1]
