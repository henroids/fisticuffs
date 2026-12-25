# Contributing

Thanks for helping out. A few ground rules:

- **Never share game files.** Do not attach, upload or link disc images, game
  files, recompiled code (`build/generated`), built executables or memory
  dumps of the game. Issues and pull requests containing them will be removed.
- **Code in this repository must be original.** Hooks may refer to game
  functions by address, but must not contain copied or recompiled game code.

## Reporting bugs

See [Reporting problems](README.md#reporting-problems). Problems with the Windows
version belong in [FNC Reborn](https://github.com/whompay/FNCReborn).

## Making changes

- Game-specific behaviour goes in `project/src` (function overrides) or
  `config/fnc_manifest.toml` (recompiler configuration).
- Changes to the SDK go in new patch files in `patches/fisticuffs/`, listed in
  `patches/series`. Leave upstream's patches as they are, so its releases still
  merge. `scripts/stage-sdk.sh` applies them all to a clean SDK on every build and
  stops at any patch that does not apply.
- Raise `FISTICUFFS_BUILD` for every build that is handed out, and start its commit
  message with that number (`v3: ...`): `scripts/use_version.sh` looks for it.
- Android app changes go in `android/`.
- Run `python3 tools/check_repo.py`: GitHub does too, and stops at unused code and files,
  broken links in the documents, private data, and a build without an entry in `docs/DEVLOG.md`.
- `bash tests/run.sh` tests updates, the game pack, the disc installer and the log tool on a computer. GitHub
  runs it too. The file says what it needs. The tests use made-up files, never the game's.
- Keep comments short and factual: what a hook does and why it is needed.
