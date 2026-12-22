<p align="center">
  <img src="docs/icon.png" width="128" alt="Fisticuffs logo: a pair of boxing gloves in amber scoreboard bulbs">
</p>

<h1 align="center">Fisticuffs</h1>

<p align="center">
  An unofficial native <b>Android (ARM64)</b> port of <i>Fight Night Champion</i> (Xbox 360, 2011),<br>
  tuned for Snapdragon handhelds such as the <b>AYN Thor</b>: less heat, steadier play.
</p>

> [!IMPORTANT]
> **This repository and its releases contain no game code, data or assets, and never will.**
> You need **your own legally obtained disc**, as a disc image (ISO). Your PC turns its program
> into a *game pack* for your own device. **Don't share the game pack**: it contains recompiled
> code of your copy of the game. Please don't ask for or link to ISOs or game files.

> [!NOTE]
> **I'm not a programmer. Claude, Anthropic's AI, writes this fork's changes**, on top of two
> projects it depends on completely: [FNC Reborn by Whompay](https://github.com/whompay/FNCReborn)
> and [FNC Reborn Android by zorcerer](https://github.com/zorcerer/fncreborn-android). See
> [How this was made](#how-this-was-made).

## Contents
- [Status](#status)
- [What you need](#what-you-need)
- [Installing](#installing)
- [Playing](#playing)
- [Settings guide](#settings-guide)
- [Known issues](#known-issues)
- [Reporting problems](#reporting-problems)
- [How this was made](#how-this-was-made)
- [Repository layout](#repository-layout)
- [Credits and license](#credits-and-license)

## Status

**Playable at the original 30 FPS on the AYN Thor.** The game's program is recompiled ahead of
time to ARM64 code with the [ReXGlue SDK](https://github.com/rexglue/rexglue-sdk) and drawn with
Vulkan. Numbers come from the app's own logs.

### Tested devices

| Device | Chip (GPU) | GPU driver | Settings | Result |
|---|---|---|---|---|
| **AYN Thor** (reference) | Snapdragon 8 Gen 2 (Adreno 740) | Turnip Gen8 V39 | All defaults (30 FPS, 720p), build 19 | **30 FPS** in the ring. Graphics chip ~75% busy at ~625 MHz, CPU ~2.8 cores |

Before this fork, zorcerer reported 30 FPS in the ring on the Retroid Pocket 6 (same chip) and
15 to 20 FPS in fights on mid-range Adreno 7-series devices. Mali GPUs are much slower.

### What the settings cost

In the ring on the Thor (Turnip Gen8 V39, build 13; the last two from short runs):

| Setting | Frame rate | Graphics chip | Conclusion |
|---|---|---|---|
| **30 FPS limit, 720p** (default) | **30** | ~75% busy | Steady, with room to get cooler |
| 120 FPS limit, 720p | about 42 | 99% | What the chip can do today; 60 needs over 40% more |
| 30 FPS limit, 1440p | about 16 | 99% | Too slow, so the option is gone. The game's own resolution is 720p |

### What each build changed

| Build | Change | Result on the Thor |
|---|---|---|
| 13 | First run on a device | 30 FPS, 143 passes and ~795 draws a frame; 28% of the sound was silence |
| 14 | Enough sound kept ready for Android | **No gaps left** (28% → 0%). But the sound came late, and one run lost it and then crashed |
| 15 | Memory uploads no longer cut a pass in two | 143 → 91 passes a frame, but the graphics chip works about as hard as before |
| 16 | No crash when quitting | Quit cleanly both times |
| 17 | Fixes for the crash and the lost sound, less sound delay, clearer punches | Sound good, no gaps. No crash in the first four runs with the new game pack |
| 18 | A tool to find what draws the referee | Found him: he has five shaders of his own |
| 19 | **Referee: Shown / Hidden** | **Works**: only he is gone |
| 20, 21 | Launcher: Referee in the top row, DLC and credits in Settings | |
| 22 | The game pauses while another app covers it | Waiting for a test. Before, Android closed the game after about 2.5 minutes |
| 23 | A search for how the game locks its story fighters | Found the checks it uses. One freeze when skipping the break between rounds |
| 24 | A report instead of a freeze; watches the lock checks; punch sounds to compare | Waiting for a log |
| 25 | **Punch sound**: original, less boom or fleshy. Scoreboard look for the numbers over the game | Waiting for a test |
| 26 | Frame rate, CPU, GPU, temperature, fan and RAM over the game | Waiting for a test |

Every test round is written up in **[docs/DEVLOG.md](docs/DEVLOG.md)**.

## What you need

- **The game:** your own Fight Night Champion (USA, Europe) disc for Xbox 360, as an `.iso`.
- **A device:** Android 13 or newer, ARM64, with Vulkan; an Adreno 6xx or newer GPU. A controller,
  built in or connected, is best.
- **A GPU driver:** on Snapdragon 8 Gen 2, a Turnip package such as Gen8 V39 from
  [StevenMXZ/Adreno-Tools-Drivers](https://github.com/StevenMXZ/Adreno-Tools-Drivers/releases).
- **A PC, once, for the game pack:** Windows 11 with WSL2 (Ubuntu 24.04) or Ubuntu 24.04, about
  20 GB of free disk space and 16 GB of memory.

### Checking your disc

The port only works with one version of the game: Fight Night Champion
(USA, Europe), disc version. To check your dump before building:

```sh
sha256sum your-disc.iso
sha1sum default.xex
```

| File | Expected |
|---|---|
| `.iso` (SHA-256) | `75e9d3eaa8440a24bfe1052b6e051f2a29df189ddbe854969c1406e31d2e8242` |
| `default.xex` (SHA-1) | `498796af783f0d598bbda166b6bc8d518edf8428` |
| `default.xex` (size) | 16,887,808 bytes |

The `.iso` hash only matches a dump made the same way (a full disc dump and a
trimmed XISO of the same disc give different hashes). If yours differs, check
`default.xex` instead: that is what the build and the app check.

## Installing

### 1. Make the game pack on your PC

In Ubuntu, with the path of your own ISO (`C:\Games\FNC.iso` is `/mnt/c/Games/FNC.iso`):

```sh
git clone https://github.com/henroids/fisticuffs && cd fisticuffs
bash scripts/build.sh "/mnt/c/Games/FNC.iso"
```

It asks for your password to install the build tools, accepts the
[Android SDK licences](https://developer.android.com/studio/terms) for you, and takes about an
hour the first time. On Windows, `Fisticuffs-game.zip` ends up in your Downloads folder. If it
fails, `fisticuffs-build-log.txt` is there instead. Details: [docs/BUILDING.md](docs/BUILDING.md).

### 2. Set up the app

1. Install the newest `Fisticuffs-<build>.apk` from
   [Releases](https://github.com/henroids/fisticuffs/releases). From then on the app offers new
   versions itself and keeps your game pack.
2. Open it and tap **Allow file access**.
3. Tap **Select game pack (.zip)** and pick `Fisticuffs-game.zip`.
4. Tap **Select disc image (.iso)** and pick your ISO. About 5.5 GB is copied into the app's
   private storage.
5. Tap **Driver**, then **Install GPU driver (.zip)**, and pick the Turnip package.
6. Tap **Play**.

The app says so before an update that needs a new game pack: run
`git pull && bash scripts/build.sh` and select the new zip under **Settings › Game pack**.

## Playing

| Buttons | Action |
|---|---|
| **Select + Start**, or **Back** | Quit to the menu (asks first) |
| **Select** | Switches between the TV camera and a camera behind your boxer |

Without a controller, on-screen controls appear: the movement and punch sticks where your thumbs
land, the other buttons along the top edge. Saves, settings and logs are in the `Fisticuffs`
folder. Uninstalling removes the game files; saves stay.

### DLC

DLC fighters come from your own Xbox 360 content packages: the `LIVE` or
`PIRS` files of Fight Night Champion's DLC, copied from your console or its
hard drive (for example with a USB drive or a tool such as Velocity). The app
doesn't include or download DLC.

Use **Settings › DLC › Install DLC package** in the launcher. The package is copied into the
`Fisticuffs/dlc` folder and installed when the game next starts; you can also
put packages in that folder yourself. The log says what happened to each
package (`[FNC-DLC]` lines), and packages that could not be installed stay in
the folder with `.not-installed` added to their name.

## Settings guide

| Setting | Options | What it does |
|---|---|---|
| **Frame rate limit** | 30 (recommended) · 40 · 50 · 60 · 120 | The game was made for 30: its fight logic runs once per frame. Above 30, knockouts happen noticeably more often |
| **Referee** | Shown · hidden | Hidden: he is not drawn, so he can't block the view. He still counts and stops fights. Applies from the next start of the game |
| **Upscaling** | FSR 1 · CAS · bilinear | How the game's own 1280 x 720 picture is enlarged to your screen |
| **Frames queued for the GPU** | 2 · 1 · 3 | Fewer: less input lag. More: steadier |
| **Punch sound** | Original · less boom · fleshy | Fleshy: a lighter thump and more slap when a hit lands |
| **Audio buffer** | 21 · 43 · 85 ms | Larger tolerates more hiccups and adds delay. Try 43 if the sound crackles |
| **Texture readback** (Advanced) | Careful · fast · full · off | Leave on careful. Fast makes fighters and ropes vanish for a moment, off breaks clothing and skin |
| **Performance hints** (Advanced) | On · off | Asks Android for higher clocks when frames run late |
| **Send logs to GitHub** | Off · on | For the developer: each game's logs go to a private repository, with a key of its own |

All settings are also in `Fisticuffs/FNCReborn.toml`.

## Known issues

- The game can freeze when the break between rounds is skipped (seen once, being looked into).
- Above 30 FPS, knockouts happen more often than they should.
- Switching to another app pauses the game, but Android can still close it when it needs the memory.
- Android can show "isn't responding" while the game plays on. Tap **Wait**.
- Fighters can vanish for a moment after skipping a scene in a fight, and some menu text flickers
  slightly.

## Reporting problems

Open an issue with what happened, where (venue, fighters, mode), your device and GPU driver, and
the zip from **Settings › Export logs to a file**. It holds logs and a device report only. Please
don't attach ISOs, game packs or other game files.

## How this was made

- **Whompay** made FNC Reborn, the Windows port with the game's fixes, and **zorcerer** made it
  run on Android. Most of the code here is theirs.
- **Claude** wrote what this fork adds: the split into app and game pack, updates and logs, the
  scoreboard launcher, the build scripts and the performance work.
- **I** set the direction, made the gloves of the logo, test every build on my own devices, report what I see
  and decide what ships.

The code wasn't reviewed by an experienced developer; read it with that in mind.

## Repository layout

| Path | What it is |
|---|---|
| `android/` | The app: launcher, disc installer, settings, updates, logs |
| `project/` | The game's side: hooks into the recompiled code, camera, performance log |
| `config/` | What the recompiler has to know about the game |
| `patches/` | Changes to the SDK: upstream's, and this fork's in `patches/fisticuffs/`; `patches/series` is the order |
| `scripts/` | `build.sh` makes the game pack; `build-android.sh` is shared with the app's build on GitHub |
| `tools/` | Disc extractor, logo sizes, and `check_repo.py`, which keeps the repository clean |
| `docs/` | [Building](docs/BUILDING.md), [how the port works](docs/HOW_IT_WORKS.md), [development log](docs/DEVLOG.md) |
| `HANDOFF.md` | Developer notes: rules, findings, plan |

## Credits and license

FNC Reborn Android is a work based on **FNC Reborn by Whompay** and, like it,
is released under the [Apache License 2.0](LICENSE). The [NOTICE](NOTICE) file
lists what this project added and changed; keep it if you share or build on
this project, and credit both **FNC Reborn by Whompay** and **FNC Reborn
Android by zorcerer**. The SDK and the libraries downloaded during the build
are covered by their own licenses; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). "Fight Night" and "Fight
Night Champion" are trademarks of their owner and are used here only to name
the game this project works with.

- **FNC Reborn by Whompay**: the port this project is based on.
- [ReXGlue SDK](https://github.com/rexglue/rexglue-sdk) by Tom Clay and
  contributors.
- [rexglue-skate3-android](https://github.com/Buku313/rexglue-skate3-android)
  by Buku313, for the SDK's Android platform code.
- [libadrenotools](https://github.com/bylaws/libadrenotools) by Billy Laws, for
  loading custom GPU drivers.
- [Xenia](https://xenia.jp) by Ben Vanik and contributors, which the SDK is
  derived from.
- illusion, for the Fight Night Champion "Unlock FPS" patch in
  [xenia-canary/game-patches](https://github.com/xenia-canary/game-patches).
- EA Canada, for the game.

Fisticuffs is a fan project, not affiliated with or endorsed by Electronic Arts, Microsoft,
Whompay or zorcerer.
