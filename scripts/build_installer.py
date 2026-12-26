#!/usr/bin/env python3
"""Makes Fisticuffs-Setup.cmd, the one file for Windows, from scripts/installer/.

    python3 scripts/build_installer.py            # after every change in scripts/installer/
    python3 scripts/build_installer.py --check    # is it up to date? (GitHub, with every push)
    python3 scripts/build_installer.py --fonts    # cuts the app's fonts down again (needs fonttools)
"""
import base64
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "scripts/installer"
TARGET = ROOT / "Fisticuffs-Setup.cmd"
APP = ROOT / "android/app/src/main"
MARK = "#:window"  # the first line that is PowerShell; written in two halves above it

HEAD = r"""@echo off
rem Fisticuffs Setup: makes the game pack from your own disc and fills a folder for your device.
rem Double-click it. Made by scripts/build_installer.py from scripts/installer/ in
rem https://github.com/henroids/fisticuffs (Apache-2.0; the fonts inside: SIL Open Font License 1.1).
setlocal DisableDelayedExpansion
set "FNC_SETUP_FILE=%~f0"
start "" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command "try { $t = [IO.File]::ReadAllText($env:FNC_SETUP_FILE); . ([ScriptBlock]::Create($t.Substring($t.IndexOf('#' + ':window')))) } catch { [void](New-Object -ComObject WScript.Shell).Popup('Fisticuffs Setup could not start: ' + $_.Exception.Message) }"
exit /b
"""


def here_string(name, text):
    assert "\n'@" not in text, f"{name} would end too early"
    return f"${name} = @'\n{text.rstrip()}\n'@\n"


def built():
    read = lambda name: (SOURCE / name).read_text(encoding="utf-8")
    board = (APP / "java/io/github/fncreborn/android/BulbBoard.java").read_text()
    glove = re.findall(r'^\s+"([.#]+)",$', board, re.M)
    fonts = "".join(f"    '{f.name}' = '{base64.b64encode(f.read_bytes()).decode()}'\n"
                    for f in sorted((SOURCE / "fonts").glob("*.ttf"), key=lambda f: f.name))
    text = (HEAD + MARK + "\n"
            + here_string("Xaml", read("window.xaml"))
            + here_string("LinuxScript", read("make-game-pack.sh"))
            + "$Fonts = @{\n" + fonts + "}\n"
            + "$GloveRows = @(\n" + ",\n".join(f"    '{row}'" for row in glove) + "\n)\n"
            + read("window.ps1"))
    assert text.isascii(), "Only ASCII: Windows would read anything else by the PC's language"
    return text.replace("\n", "\r\n").encode()


def cut_fonts():
    """The letters in use, under names of their own (what the licence wants for a changed font)."""
    from fontTools import subset
    from fontTools.ttLib import TTFont
    from fontTools.varLib import instancer
    letters = [*range(0x20, 0x7F), 0x2013, 0x2019, 0x2026]
    for file, name in (("Silkscreen-Regular", "Setup Pixel"), ("VT323-Regular", "Setup Led"),
                       ("SpaceGrotesk", "Setup Text")):
        font = TTFont(APP / f"assets/fonts/{file}.ttf")
        if "fvar" in font:
            font = instancer.instantiateVariableFont(font, {"wght": 400})
        options = subset.Options(layout_features=["kern"], hinting=False, name_IDs=[0, 1, 2, 3, 4, 5, 6, 13, 14])
        cutter = subset.Subsetter(options)
        cutter.populate(unicodes=letters)
        cutter.subset(font)
        table = font["name"]
        for number, value in ((1, name), (2, "Regular"), (3, name), (4, name), (6, name.replace(" ", ""))):
            table.setName(value, number, 3, 1, 0x409)
        font["OS/2"].usWeightClass = 400
        font["OS/2"].fsSelection = font["OS/2"].fsSelection & ~0x21 | 0x40
        font.save(SOURCE / "fonts" / (name.replace(" ", "") + ".ttf"))


def main():
    if sys.argv[1:] == ["--fonts"]:
        cut_fonts()
    if sys.argv[1:] == ["--check"]:
        if not TARGET.exists() or TARGET.read_bytes() != built():
            sys.exit("Fisticuffs-Setup.cmd is not up to date: run python3 scripts/build_installer.py")
        print("Fisticuffs-Setup.cmd is up to date")
        return
    TARGET.write_bytes(built())
    print(f"{TARGET.name}: {TARGET.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
