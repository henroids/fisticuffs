#!/usr/bin/env python3
"""Takes default.xexp, the changed program, out of your title update 2.

usage: title_update.py <where to write default.xexp> <file or folder> [...]

A file is the update as the console stores it (TU_12K228L_000000C000000.00000000000G3),
a .zip with it, or default.xexp itself. Folders are looked through for those, not their
subfolders. The first right one is used.
"""

import hashlib
import struct
import sys
import zipfile
from pathlib import Path

PACKAGE = "TU_12K228L_000000C000000.00000000000G3"
PATCH_SHA1 = "f0b4ee711583f7d34c00f246eb71838a4bfc2783"
BLOCK = 0x1000


def little24(data, at):
    return data[at] | data[at + 1] << 8 | data[at + 2] << 16


def read_package(package):
    """default.xexp out of an Xbox 360 package (STFS), or None."""
    if package[:4] not in (b"LIVE", b"PIRS", b"CON "):
        return None
    header = (struct.unpack_from(">I", package, 0x340)[0] + BLOCK - 1) & ~(BLOCK - 1)
    tables = 1 if package[0x37B] & 1 else 2  # hash tables are there once or twice

    def offset(block):
        skipped = (block // 0xAA + 1) * tables
        if block >= 0xAA:
            skipped += (block // 0x70E4 + 1) * tables
        return header + (block + skipped) * BLOCK

    def next_block(block):
        first = block - block % 0xAA
        entry = offset(first) - tables * BLOCK + block % 0xAA * 0x18
        return int.from_bytes(package[entry + 0x15:entry + 0x18], "big")

    def read(block, size, in_a_row):
        out = bytearray()
        while len(out) < size:
            out += package[offset(block):offset(block) + BLOCK]
            block = block + 1 if in_a_row else next_block(block)
        return bytes(out[:size])

    count = struct.unpack_from("<H", package, 0x37C)[0]
    listing = read(little24(package, 0x37E), count * BLOCK, False)
    for at in range(0, len(listing), 0x40):
        entry = listing[at:at + 0x40]
        flags = entry[0x28]
        name = entry[:flags & 0x3F].decode("ascii", "replace")
        if name.lower() == "default.xexp" and not flags & 0x80:
            size = struct.unpack_from(">I", entry, 0x34)[0]
            return read(little24(entry, 0x2F), size, bool(flags & 0x40))
    return None


def patches_in(path):
    """(where, contents) of everything in `path` that could be the update."""
    name = path.name.lower()
    if name.endswith(".zip"):
        try:
            with zipfile.ZipFile(path) as archive:
                for item in archive.infolist():
                    inner = Path(item.filename).name.lower()
                    if inner in (PACKAGE.lower(), "default.xexp"):
                        yield f"{path} ({Path(item.filename).name})", archive.read(item)
        except (zipfile.BadZipFile, OSError, RuntimeError):
            return
    elif name in (PACKAGE.lower(), "default.xexp"):
        yield str(path), path.read_bytes()


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    target = Path(sys.argv[1])
    for given in map(Path, sys.argv[2:]):
        files = sorted(p for p in given.iterdir() if p.is_file()) if given.is_dir() else [given]
        for path in files:
            for where, data in patches_in(path):
                patch = data if data[:4] == b"XEX2" else read_package(data)
                if patch and hashlib.sha1(patch).hexdigest() == PATCH_SHA1:
                    target.write_bytes(patch)
                    print(f"Title update 2 from {where}")
                    return
                print(f"Not title update 2: {where}")
    sys.exit("Title update 2 was not found.")


if __name__ == "__main__":
    main()
