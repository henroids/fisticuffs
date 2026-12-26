# Building

To install the game, follow [INSTALL.md](INSTALL.md); this page is about how the build works. There are two parts,
built in different places:

| Part | Contents | Built by | Result |
|---|---|---|---|
| **App** | Launcher, engine, GPU plugin. No game code | GitHub, for every release | `Fisticuffs-<build>.apk` |
| **Game pack** | The game's program, recompiled from your disc (`libmain.so`) | Your PC | `Fisticuffs-game.zip` |

The app checks that a pack was built against the same SDK headers (`scripts/pack-ids.sh`).

## Fisticuffs Setup

`Fisticuffs-Setup.cmd` is one file: a few lines for `cmd` that start the PowerShell in the rest of it, with the fonts inside. **Don't edit it.** Edit
`scripts/installer/` and run `python3 scripts/build_installer.py`; GitHub refuses a file that isn't up to date.

| File | What it does |
|---|---|
| `scripts/installer/window.ps1`, `scripts/installer/window.xaml` | The window: what it does, and how it looks. Windows PowerShell 5.1 and WPF, which every Windows has |
| `scripts/installer/make-game-pack.sh` | The part in Ubuntu: packages (as root, so no password is asked for), the project, `build.sh`, and the folder. Reports in lines that start with `##` |
| `scripts/packages.txt` | The packages the build needs, for `build.sh` and the window |
| `tests/installer_ubuntu.sh` | The Ubuntu part with stand-ins, with every push |
| `tests/installer_windows.ps1` | The window on a real Windows (`.github/workflows/installer.yml`), and a picture of every state. Try on the branch `installer-check` first; delete it afterwards. From `main` it adds the tested file to the newest release |

The two drivers are downloaded from their makers and compared with the SHA-256 in `make-game-pack.sh`. A new driver needs a new line there.

## The game pack

On Ubuntu 24.04, or Windows 11 with WSL2 (`wsl --install -d Ubuntu-24.04` in an administrator
PowerShell):

```sh
bash scripts/build.sh "/mnt/c/Games/FNC.iso"             # first time
git pull && bash scripts/build.sh                        # later
bash scripts/use_version.sh 3 && bash scripts/build.sh   # an earlier build
```

| Step | What it does |
|---|---|
| 1 | Installs clang 19, CMake, Ninja, a JDK and headers with `apt` |
| 2 | Takes `default.xex` out of the ISO, and `default.xexp` out of your title update 2 in the Windows Downloads folder or `dist/` (`tools/title_update.py`), and checks their SHA-1 |
| 3 | Fetches the SDK at its pinned commit, applies `patches/series` to a clean copy (`stage-sdk.sh`), builds the recompiler and recompiles the game |
| 4 | Installs the Android SDK and NDK r27c, accepting their licences |
| 5 | Builds `libmain.so` and packs it (`build-android.sh pack`) |

Everything is downloaded into `build/`, and later runs only redo what changed. Any patch that does
not apply stops the build.

## The app

`.github/workflows/release-app.yml` builds and publishes it when `FISTICUFFS_BUILD` changes. In a
fork: turn on Actions, run `bash scripts/make-signing-key.sh` once and save the key as the secret
`FISTICUFFS_KEYSTORE_B64`. Without the secret the app is only compiled, as a check.

On your own PC, without GitHub: `bash scripts/build.sh app`. It signs with
`~/fisticuffs-signing.keystore` (another one: `FNC_KEYSTORE=`), so the app installs over the released one,
puts `Fisticuffs-<build>.apk` in your Windows Downloads folder and opens a window that shares it with
your devices: open Fisticuffs on the same Wi-Fi and tap the version number. To share it again later, open
`Downloads\App updates\App updates.cmd`. The script deletes an APK that has the game's code in it.

## Troubleshooting

- **"This is a different version of the game":** only the disc version for USA and Europe works;
  the hooks refer to fixed addresses in it.
- **It runs out of memory:** give WSL more in `.wslconfig`, or build with `JOBS=2 bash scripts/build.sh`.
- **To start over:** delete `build` and `dist`.
