#!/usr/bin/env python3
"""Keeps the repository clean. Run by GitHub on every push and before every app build.

Stops at: files of the game, apps and keys; private data; an engine patch that docs/HOW_IT_WORKS.md doesn't
explain; unused Java members, imports and classes; resources, scripts and tools that nothing uses; broken links and paths in the docs; a build without an entry in
docs/DEVLOG.md or the README table; leftover markers; shell scripts that shellcheck complains about.
"""
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
problems = []
files = [Path(f) for f in subprocess.run(
    ["git", "ls-files", "--cached", "--others", "--exclude-standard"], cwd=ROOT, check=True,
    capture_output=True, text=True).stdout.split("\n") if f and (ROOT / f).is_file()]
TEXT = {".java", ".cpp", ".h", ".py", ".sh", ".md", ".yml", ".gradle", ".xml", ".toml", ".txt",
        ".patch", ".properties", ".ps1", ".xaml", ""}
text = {f: (ROOT / f).read_text(errors="replace") for f in files if f.suffix in TEXT}
UPSTREAM = {f for f in text if f.suffix == ".patch" and f.parent.name == "patches"}


# --- Nothing of the game, nothing built from it, no keys. .gitignore can be overruled by accident.
FORBIDDEN = {".iso", ".xex", ".xexp", ".big", ".viv", ".vp6", ".apk", ".aab", ".so", ".a", ".dll", ".exe",
             ".zip", ".7z", ".rar", ".jks", ".keystore", ".pem"}
MAGIC = (b"XEX1", b"XEX2", b"LIVE", b"PIRS", b"CON ", b"\x7fELF", b"MZ", b"PK\x03\x04")
for f in files:
    with open(ROOT / f, "rb") as content:
        start = content.read(4)
    if f.suffix.lower() in FORBIDDEN or start.startswith(MAGIC) \
            or f.name.lower().startswith(("fisticuffs-game", "libmain", "tu_")):
        problems.append(f"{f}: must never be in the repository (game file, app, archive or key)")


# --- Nothing private: the docs are written from logs and screenshots. The guide's made-up user is Sam.
PRIVATE = {
    "a folder with a user's name": r"(?:/home/|/Users/|[A-Za-z]:\\{1,2}Users\\{1,2})(?!Sam\b|claude\b|runner\b)\w[\w.-]*",
    "an address in a home network": r"\b(?:192\.168|10\.\d+|172\.(?:1[6-9]|2\d|3[01]))\.\d+\.\d+\b",
    "an e-mail address": r"\b(?!noreply@)[\w.+-]+@(?!users\.noreply\.)[\w-]+\.[A-Za-z][\w.]+",
    "a key": r"\b(?:gh[a-z]_|github_pat_)\w{20,}|-----BEGIN [A-Z ]*PRIVATE KEY",
}
for f, t in text.items():
    for number, line in enumerate(t.split("\n"), 1):
        for what, pattern in PRIVATE.items():
            # Authors of other projects give their address in the copyright line.
            if re.search(pattern, line) and not (what == "an e-mail address" and "opyright" in line):
                problems.append(f"{f}:{number}: {what}")


def java_code(source):
    """The source without comments and strings."""
    return re.sub(r'/\*.*?\*/|//[^\n]*|"(?:\\.|[^"\\\n])*"', '""', source, flags=re.S)


# --- Java: a member, import or class whose name appears nowhere else.
java = {f: java_code(t) for f, t in text.items() if f.suffix == ".java" and f.parts[0] != "tests"}
everything = "\n".join(java.values())
other = "\n".join(t for f, t in text.items() if f.suffix in {".xml", ".cpp"})
count = lambda name, where: len(re.findall(rf"\b{re.escape(name)}\b", where))
MEMBER = re.compile(r"^(?: {4}| {8}(?=private|static|final))(?! |public\b|protected\b)"
                    r"(?:(?:private|static|final|volatile|native|synchronized)\s+)*"
                    r"[\w.<>\[\], ?]+?\s(\w+)\s*(?:\(|=|;)", re.M)
for f, code in java.items():
    for name in re.findall(r"^import (?:static )?[\w.]+\.(\w+);", code, re.M):
        if count(name, code) < 2:
            problems.append(f"{f}: unused import {name}")
    if count(f.stem, everything + other) < 2:
        problems.append(f"{f}: unused class")
    overrides = set(re.findall(r"@Override\s+(?:\w+\s+)*?[\w.<>\[\]]+\s+(\w+)\(", code))
    for name in set(MEMBER.findall(code)) - overrides - {f.stem}:
        if count(name, everything) < 2:
            problems.append(f"{f}: unused {name}")

# --- Android resources and assets.
res = Path("android/app/src/main/res")
references = everything + other + "\n".join(t for f, t in text.items() if f.suffix == ".xml")
sources = "\n".join(t for f, t in text.items() if f.suffix in {".java", ".xml"})
for f in files:
    if res in f.parents and f.parent.name != "values" and count(f.name.split(".")[0], references) < 1:
        problems.append(f"{f}: unused resource")
    if f.parent.name == "fonts" and "assets" in f.parts and f.suffix == ".ttf" and f.name not in sources:
        problems.append(f"{f}: unused font")

# --- Scripts and tools that no other file mentions.
for f in files:
    if f.parts[0] in {"scripts", "tools"} and f.suffix in {".sh", ".py", ".cpp"}:
        if not any(f.name in t for g, t in text.items() if g != f):
            problems.append(f"{f}: nothing uses or mentions this file")

# --- Docs: links, headings and paths.
anchor = lambda title: re.sub(r"[^\w\- ]", "", title.strip().lower()).replace(" ", "-")
BUILT = ("build/", "dist/", "runs/", "src/", "include/")    # made by a build, or in the SDK
for f, t in text.items():
    if f.suffix != ".md":
        continue
    for target in re.findall(r"\]\((?!https?:)([^)\s]+)\)", t):
        path, _, heading = target.partition("#")
        there = (f.parent / path) if path else f
        if not (ROOT / there).exists():
            problems.append(f"{f}: broken link {target}")
        elif heading and (ROOT / there).suffix == ".md":
            titles = re.findall(r"^#+ (.+)$", (ROOT / there).read_text(), re.M)
            if heading not in map(anchor, titles):
                problems.append(f"{f}: no heading for link {target}")
    for path in re.findall(r"`((?:\.github|android|config|docs|patches|project|scripts|tools)/[\w./-]+)`", t):
        if not path.startswith(BUILT) and not (ROOT / path).exists():
            problems.append(f"{f}: {path} does not exist")

# --- Every build is written up.
build = text[Path("FISTICUFFS_BUILD")].strip()
if not re.search(rf"^## Build {build}\b", text.get(Path("docs/DEVLOG.md"), ""), re.M):
    problems.append(f"docs/DEVLOG.md: no entry for build {build}")
if not re.search(rf"^\| (\d+, )?{build} \|", text.get(Path("README.md"), ""), re.M):
    problems.append(f"README.md: build {build} is not in the table of what each build changed")

# --- Every engine patch is explained.
explained = text.get(Path("docs/HOW_IT_WORKS.md"), "")
for line in text[Path("patches/series")].split("\n"):
    name = line.partition("#")[0].strip().rpartition("/")[2]
    if name and f"`{name}`" not in explained:
        problems.append(f"docs/HOW_IT_WORKS.md: doesn't explain {name}")

# --- Leftovers.
for f, t in text.items():
    if f in UPSTREAM or f == Path("tools/check_repo.py"):
        continue
    for number, line in enumerate(t.split("\n"), 1):
        if f.suffix == ".patch" and line.startswith(("-", " ")):
            continue  # The SDK's own lines, not ours.
        if re.match(r"(<{7}|>{7}|={7})( |$)", line) or re.search(r"\b(FIXME|XXX|HACK)\b", line):
            problems.append(f"{f}:{number}: leftover: {line.strip()[:60]}")
        if line != line.rstrip() and f.suffix not in {".patch", ".txt", ".md"}:
            problems.append(f"{f}:{number}: spaces at the end of the line")

scripts = [str(f) for f in files if f.suffix == ".sh"]
if shutil.which("shellcheck"):
    result = subprocess.run(["shellcheck", "-S", "warning", *scripts], cwd=ROOT,
                            capture_output=True, text=True)
    if result.returncode:
        problems.append("shellcheck:\n" + result.stdout.strip())

print("\n".join(problems) if problems else f"Clean: {len(files)} files checked")
sys.exit(1 if problems else 0)
