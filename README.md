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
> and [FNC Reborn Android by zorcerer](https://github.com/zorcerer/fncreborn-android). Title update 2
> works thanks to [FNCReborn-TU2 by bjarnimaron](https://github.com/bjarnimaron/FNCReborn-TU2). See
> [How this was made](#how-this-was-made) and [Credits](#credits-and-license).

## Contents
- [What it adds](#what-it-adds)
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

## What it adds

On top of the port it is based on:

| | |
|---|---|
| **Sound** | No gaps on the Thor (28% of it was missing), much less delay, and punches that can sound fleshier |
| **Smoothness** | Effects are kept between games, so they no longer cause a stutter the first time they show up in each fight |
| **Fighters** | Title update 2, and the fighters of the story can be picked from the start |
| **Referee** | Can be hidden, so he never stands in front of the fight |
| **Stability** | A probable fix for a crash after a few minutes and for lost sound (not seen again so far), and a fix for a crash when quitting |
| **Pause** | The game stands still while another app covers it |
| **Quit** | Select + Start leads back to the menu |
| **Camera** | The camera behind your boxer (Select) works on Android |
| **Launcher** | A scoreboard you can work with a controller, with the numbers over the game in the same style |
| **Updates** | The app updates itself from this repository. The game's code stays in a pack of its own that only you have |
| **Building** | One command makes the game pack. Any patch that doesn't apply stops the build |
| **Logs** | Every run is kept with its settings, frame rate, load, temperatures and sound levels |

## Status

**Playable at the original 30 FPS on the AYN Thor.** The game's program is recompiled ahead of
time to ARM64 code with the [ReXGlue SDK](https://github.com/rexglue/rexglue-sdk) and drawn with
Vulkan. Numbers come from the app's own logs.

### Tested devices

| Device | Chip (GPU) | GPU driver | Settings | Result |
|---|---|---|---|---|
| **AYN Thor** (reference) | Snapdragon 8 Gen 2 (Adreno 740) | Turnip Gen8 V39 | All defaults (30 FPS, 720p), build 46, profiler on | **30 FPS** in the ring, never below 29.9. 14.5 ms of graphics work per picture, CPU ~2.3 cores |
| **Retroid Pocket Duo** | Dragonwing Q-7790 (Adreno 722) | Turnip Duo v5.1 | 30 FPS, 720p, 21 ms sound buffer, build 46, profiler on | **30 FPS** in the ring (16 before build 33). 26.6 ms of graphics work per picture; 30 FPS needs 33 or less |
| **Sony Xperia 1 V** (XQ-DQ62), a phone | Snapdragon 8 Gen 2 (Adreno 740) | Turnip Gen8 V39 | 30 FPS, 720p, 21 ms sound buffer, build 52 | **29.9 FPS** in the ring for 11 minutes, once 28.2; 17 short breaks in the commentary in all. CPU 2.3 to 2.9 cores, 66 to 71 °C, 76 at most |

These three are the only devices it has been tried on. Others with an Adreno graphics chip may work; on
Mali and other chips it is untested.

### What the settings cost

In the ring on the Thor (Turnip Gen8 V39, build 13; the last two from short runs):

| Setting | Frame rate | Graphics chip | Conclusion |
|---|---|---|---|
| **30 FPS limit, 720p** (default) | **30** | ~75% busy | Steady, with room to get cooler |
| 120 FPS limit, 720p | about 42 | 99% | What the chip can do today; 60 needs over 40% more |
| 30 FPS limit, 1440p | about 16 | 99% | Too slow, so the option is gone. The game's own resolution is 720p |

### Before and after

The same scene (a fight in the ring, 30 FPS limit, 720p) on the Thor, averages from the logs:

| | Build 13 (first run) | Build 29 |
|---|---|---|
| Frame rate | 29.9 | 29.9 |
| Effects made in the middle of the game | more than 100 in every game | **none** from the second game on |
| Sound missing | 28% | **0%** |
| Sound queued before it plays | 43 ms, and running dry | up to 43 ms; a rare gap while loading |
| Render passes a frame | 143 | **90** |
| Graphics chip | 75% busy at 634 MHz | 73% busy at 617 MHz |
| CPU | 258% of a core | 278% of a core, with all of the sound being made |

Up to build 32 the gains were in sound, stutters and stability. Builds 33 to 41 are mostly about speed, to
make weaker handhelds possible. The Retroid Pocket Duo in the ring, with Turnip Duo v5.1:

| | Build 32 | Build 34 | Build 35 | Build 36 | Build 40 | Build 42 |
|---|---|---|---|---|---|---|
| Frame rate | 16 | 19.5 | 24.3 | 25.6 | 27.5 | **30** |
| Graphics work per picture | 59 ms | 48 ms | 38 ms | 36 ms | 33 ms | **26.5 ms** |

Most of the work was not drawing, but imitating the console's video memory. How that was found and what
was done is in **[docs/PERFORMANCE.md](docs/PERFORMANCE.md)**.

A phone slows itself down as it warms up. The Sony Xperia 1 V with build 52, one session in the ring, about
2 minutes 40 seconds per column:

| | Start | Second | Third | End |
|---|---|---|---|---|
| Frame rate | 29.8 | 29.9 | 29.9 | 29.9 |
| Most its fast cores may run at | 2.7 GHz | 2.4 GHz | 2.0 GHz | 1.9 GHz |
| CPU | 228% of a core | 244% | 275% | 285% |
| CPU temperature | 71 °C | 70 °C | 67 °C | 66 °C |

The same work takes more of a slower core, so the CPU number rises while the frame rate holds.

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
| 22 | The game pauses while another app covers it | Works. Before, Android closed the game after about 2.5 minutes |
| 23 | A search for how the game locks its story fighters | Found the checks it uses. One freeze when skipping the break between rounds |
| 24 | A report instead of a freeze; watches the lock checks | Never released (a server was down). It is in 25 |
| 25 | **Punch sound**: original, less boom or fleshy. Scoreboard look for the numbers over the game | "I like the fleshy punches. Sounds better." |
| 26 | Frame rate, CPU, GPU, temperature, fan and RAM over the game | Works, the fan too. The texts were off-centre |
| 27 | Those texts centred; a search for the table of unlocked fighters | Black screen when coming back from another app. Two of three tables found |
| 28 | The picture comes back after another app was in front; about 40 ms less sound delay | Sound good in a fight, and the picture comes back |
| 29 | **Fewer stutters**: effects are kept between games instead of made again in the middle of a round | Works: no new effects in the second game. "Fight was fine" |
| 30 | The profiler measures the graphics chip per effect, to get ready for weaker devices | About 40% of its time goes to imitating the console's video memory, not to drawing |
| 31 | **Title update 2** and **unlocked story fighters** (new game pack) | Works: 16 story fighters unlocked, 13 minutes at 30 FPS |
| 32 | Credits in the app: bjarnimaron, for title update 2 | |
| 33 | **Direct picture copies**: finished pictures go straight to where they are shown, for less work for the graphics chip | Retroid Pocket Duo: 16 → **19 FPS** in the ring. But one fighter's face turned orange from a distance |
| 34 | A fix for the orange face: textures the game builds while loading are always copied back | Works: "the face is fixed". 19.5 FPS on the Duo |
| 35 | **Direct copies for the other 16 pictures** of a frame: strips and depth | **Works.** Duo: 19.5 → **24 FPS** in the ring. Thor: 30 FPS with the graphics chip at 69% instead of 73% |
| 36 | Pictures that are about to be cleared are no longer moved first | Works, "i didn't notice anything off". Duo: 24.3 → **25.6 FPS** |
| 37 | The game's clears are drawn the direct way, without moving pictures there and back; the speed-up code tidied and explained | Runs well, but hardly any gain on the Thor: one small draw switched it off during fights |
| 38 | That fixed; a mistake in the engine fixed; **less work for the processor** while the game waits; counts whether the scene is drawn three times | Works. No clear change in speed or load. **The scene is drawn three times**: about 280 of 800 draws are repeats |
| 39 | **Sound:** no more crackle on loud hits, and no click when sound comes late | Works: nothing cut off any more. "I think it sounds better" |
| 40 | **The ring is drawn once** instead of three times; sound threads go first, so that sound is late less often | The ring was still drawn three times (fixed in 41). The faster clears now work in fights: Duo from 24.9 to **27.5 FPS**. Thor "sounds fine, and runs fine"; commentary on the Duo crackles |
| 41 | **Commentary:** a sound is no longer used before it is decoded. **Start of a fight:** the short way for pictures starts after 9 frames instead of 150. The ring should now really be drawn once | Drawn once: Thor from 19.1 to **15.4 ms** per picture, and a fight starts at 28 FPS on the Duo instead of 20. **But the top third of the picture was blue**, and the commentary still crackles on the Duo |
| 42 | **The blue is fixed:** all parts of a picture are copied the same way. The thread that decodes the sound goes first | **The Duo reaches 30 FPS in the ring**, 26.5 ms per picture instead of 33.9. Thor 14.5 ms. Commentary on the Duo: 0 to 4 breaks in 5 seconds instead of 13 to 154. The owner: "Blue was gone", and the sound "is better" |
| 43 | **Less work for the processor:** only the pictures in use are checked again when one changes, and the game finds a free handle at once. The test code for the strips is gone | On the Duo with another driver (V39) 28 to 30 FPS; the slow search is gone from the profile, but the processor is as busy as before. On the Thor the app needs 2.3 cores instead of 2.6 (build 46 against 42) |
| 44 | **A test for the red lights** on the Retroid Pocket Duo: turns off single steps of the graphics driver | Found: with the shader steps off (tests 1 to 3) the red is gone, with the drawing steps off (test 4) it isn't |
| 45 | **Several drivers:** they stay in the app until you delete them, and **Driver** switches between them. **The build number** is on the home screen; tap it to check for updates | A full match on the Duo "looked good all the way to the end" |
| 46 | **The red lights are fixed** on the Retroid Pocket Duo: three steps of its driver that lose part of a color are off there by themselves | The same switches in a full match on build 45: red gone, **29.9 FPS**, 28.2 ms per picture (26.6 without them) |
| 47 | **The red lights fix for free:** one step of the driver is enough, and it costs no speed. Only on the Retroid Pocket Duo's chip | Tried as a single step in build 46: 29.9 FPS and 26.6 ms, the same as without a fix |
| 48 | **Less waiting in line:** the game's threads no longer queue behind the graphics thread to look something up | Less waiting in the profile, but no lower load that lasted: Duo 3.1 cores in a short fight, 3.3 in the next. Thor 2.3 as before |
| 49 | **Watching memory in larger steps:** the graphics thread makes fewer system calls | No effect on either device: something else made the steps. Build 50 is about that |
| 50 | An experiment: memory is only looked through again when needed | 415 pieces per picture became 92, but a head turned orange. Taken out again |
| 51 | The experiment only as a test | The head is right again. The Retroid Pocket Duo was slow and its commentary crackled with the test off, too |
| 52 | **The experiment is gone.** The engine is build 48's | Sony Xperia 1 V: 29.9 FPS, clean sound. Retroid Pocket Duo: still slow, 29.0 FPS, lowest 20.7, the commentary crackles |
| 53 | **Build 48 again**, exactly, under a new number | Not released: GitHub was not available. Build 54 has the same engine |
| 54 | **Updates from your own PC, and logs to it**, over Wi-Fi and without GitHub. The engine is build 48's | **Retroid Pocket Duo: fast again.** 29.9 FPS over 10 minutes in the ring, lowest 29.6, clean commentary; its logs reach the PC over Wi-Fi |
| 55 | **Less processor work:** a new job wakes one sleeping helper thread, not all of them | Retroid Pocket Duo: slow again, 28.9 FPS, the commentary crackles. Taken out |
| 56 | **Build 54 again**, exactly, under a new number | Build 54 is the owner's pick for the Retroid Pocket Duo |

Every test round is written up in **[docs/DEVLOG.md](docs/DEVLOG.md)**.

## What you need

- **The game:** your own Fight Night Champion (USA, Europe) disc for Xbox 360, as an `.iso`.
- **Title update 2** for it, your own: a file named `TU_12K228L_000000C000000.00000000000G3`, or a
  `.zip` with it. Put it in your Windows Downloads folder before you build.
- **A device:** Android 13 or newer, ARM64, with Vulkan. Tested on Adreno 740 and 722, with built-in
  controls.
- **A GPU driver:** a Turnip package. On the AYN Thor and the Sony Xperia 1 V (both Snapdragon 8 Gen 2), Gen8 V39. On the Retroid Pocket Duo,
  Turnip Duo v5.1 was the fastest of three. The Thor's is from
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
5. Tap **Driver**, then **Add (.zip)**, and pick the Turnip package. Drivers stay in the app until you delete them; tap
   **Driver** again to switch between them.
6. Tap **Play**.

The app says so before an update that needs a new game pack: run
`git pull && bash scripts/build.sh` and select the new zip under **Settings › Game pack**.

## Playing

### Buttons

| Buttons | Action |
|---|---|
| **Select + Start**, or **Back** | Quit to the menu (asks first) |
| **Select** | Switches between the TV camera and a camera behind your boxer |

### The numbers over the game

**Show FPS** in the top row has three positions: *Off*, *On* (only the frame rate) and *Stats*:

| Box | Meaning |
|---|---|
| **FPS** | Frames the game finished in a second. 30 is full speed |
| **CPU** | This app's share of all processor cores together |
| **GPU** | How busy the graphics chip is |
| **Temp** | The hottest spot in the chip, in °C |
| **Fan** | How hard the fan runs. Only on devices that let apps read it |
| **RAM** | Memory in use on the whole device |

A number that a device doesn't give to apps is left out.

### Without a controller

FNC Reborn Android has on-screen controls: the movement and punch sticks where your thumbs land, the
other buttons along the top edge. They are still in here, but not tried in this fork.

### Your files

Saves, settings and logs are in the `Fisticuffs` folder. The game files are in the app's private
storage, so uninstalling the app removes them.

### DLC

**Not tried in this fork yet.** The part that installs DLC is zorcerer's, and this is how it is meant to
work. DLC fighters come from your own Xbox 360 content packages: the `LIVE` or
`PIRS` files of Fight Night Champion's DLC, copied from your console or its
hard drive (for example with a USB drive or a tool such as Velocity). The app
doesn't include or download DLC.

Use **Settings › DLC › Install DLC package** in the launcher. The package is copied into the
`Fisticuffs/dlc` folder and installed when the game next starts; you can also
put packages in that folder yourself. The log says what happened to each
package (`[FNC-DLC]` lines), and packages that could not be installed stay in
the folder with `.not-installed` added to their name.

## Settings guide

Settings with a **°** came with FNC Reborn Android and have not been tried in this fork. What they are
said to do is from there. The top row of the first page has the ones used most: **Frame rate**, **Upscaling**, **Driver**,
**Show FPS** and **Referee**. A change counts from the next start of the game.
The build number next to the title checks for updates when you tap it.

### Settings

| Setting | Options (default first) | What it does |
|---|---|---|
| **Frame rate limit** | 30 · 40 · 50 · 60 · 120 | The game was made for 30. 60 and 120 were only tried briefly; the Thor reaches about 42 in the ring. zorcerer reports more knockouts above 30 |
| **Referee** | Shown · hidden | Hidden: he is not drawn, so he can't block the view. He still counts and stops fights |
| **Upscaling** | FSR 1 · CAS · bilinear | How the game's 1280 x 720 picture is enlarged to your screen. FSR has the cleanest edges, bilinear is soft. Both ran at the same speed. CAS sharpens° |
| **Frames queued for the GPU** ° | 2 · 1 · 3 | Fewer: less input lag. More: steadier |
| **Audio output** ° | AAudio · OpenSL ES | Android's two sound systems. Only AAudio is tested |
| **Audio buffer** | 11 · 21 · 43 · 85 ms | Larger tolerates more hiccups and adds delay. Try 21 if the sound crackles |
| **Punch sound** | Original · less boom · fleshy | Fleshy: a lighter thump and more slap when a hit lands |
| **Touch controls** ° | Auto · on · off | Auto shows them until a controller is used |
| **DLC** ° | | Installs your own DLC packages, see [DLC](#dlc) |
| **Send logs** | Off · on | For the developer: each game's logs go to his PC while its App updates window is open, or to a private repository with a key of its own |

### Advanced

| Setting | Options (default first) | What it does |
|---|---|---|
| **Driver** | System, or one of the packages you added | Use Turnip. On the Duo the system driver was the slowest of three; it is untested on the Thor |
| **Turnip rendering** | Automatic · GMEM · sysmem | How Turnip draws. Leave on automatic: sysmem was no faster on the Duo, and GMEM is untested |
| **MSAA** ° | Off · on | The game's own edge smoothing. Costs graphics power |
| **Texture readback** ° | Careful · fast · full · off | Leave on careful. The others are reported to make fighters, ropes, clothing or skin go wrong, or to be slow |
| **Direct picture copies** | On · off | Less work for the graphics chip. Switch off if something looks wrong |
| **Draw the scene once** | On · off | The game sends the ring in three strips, each with everything in it. Switch off if something looks wrong |
| **Performance hints** ° | On · off | Asks Android for higher clocks when frames run late. Always on in the tests, never compared |
| **Frame generation** ° | Off · 2x · 3x | Frames made up between the real ones, with your own copy of Lossless Scaling's `Lossless.dll`. Adds input lag |
| **Shader storage** | On · off | Prepares the effects of earlier games at the start, for fewer stutters |
| **Occlusion queries**, **bound render areas**, **GPU submission** ° | | For testing. Leave them as they are |
| **Profiler**, **record game audio** | Off · on | For finding problems. Costs some speed or space |

All settings are also in `Fisticuffs/FNCReborn.toml`.

## Known issues

Seen on the two test devices, or not finished:

- **The commentary still breaks off now and then on the Retroid Pocket Duo**, for about 5 ms, 0 to 4 times in 5 seconds (build 42).
- **The game can stop when the break between rounds is skipped.** It froze once, on the Thor in build 23,
  and not since. From build 25 on the app would close instead and write down where it happened.
- **A picture is shown twice about every 24 seconds** on the Thor, according to its log.
- **The processor gets warm:** 80 to 90 °C at its hottest spot during a fight on the two handhelds, up to 76 °C on the Sony phone.
- **Not tried yet:** DLC, on-screen controls, and the settings with a ° in the [settings guide](#settings-guide).

## Reporting problems

Open an issue with what happened, where (venue, fighters, mode), your device and GPU driver, and
the zip from **Settings › Export logs to a file**. It holds logs and a device report only. Please
don't attach ISOs, game packs or other game files.

## How this was made

- **Whompay** made FNC Reborn, the Windows port with the game's fixes, and **zorcerer** made it
  run on Android. Most of the code here is theirs.
- **bjarnimaron** worked out title update 2 and how the game locks its fighters, in FNCReborn-TU2.
- **Claude** wrote what this fork adds: the split into app and game pack, updates and logs, the
  scoreboard launcher, the build scripts and the performance work.
- **I** set the direction, made the gloves of the logo, test every build on my own devices, report what I see
  and decide what ships.

The code wasn't reviewed by an experienced developer; read it with that in mind.

## Repository layout

| Path | What it is |
|---|---|
| `android/` | The app: launcher, disc installer, settings, updates, logs |
| `project/` | The game's side: hooks into the recompiled code, camera, unlocked fighters, performance log |
| `config/` | What the recompiler has to know about the game |
| `patches/` | Changes to the SDK: upstream's, and this fork's in `patches/fisticuffs/`; `patches/series` is the order |
| `scripts/` | `build.sh` makes the game pack; `build-android.sh` is shared with the app's build on GitHub |
| `tools/` | Disc extractor, title update reader, logo sizes, and `check_repo.py`, which keeps the repository clean |
| `docs/` | [Building](docs/BUILDING.md), [how the port works](docs/HOW_IT_WORKS.md), [performance](docs/PERFORMANCE.md), [what other ports do](docs/RESEARCH.md), [development log](docs/DEVLOG.md), [notes for Black Mesa Tennis](docs/FOR_BLACK_MESA_TENNIS.md) |
| `HANDOFF.md` | Developer notes: rules, findings, plan |

## Credits and license

FNC Reborn Android is a work based on **FNC Reborn by Whompay** and, like it,
is released under the [Apache License 2.0](LICENSE). The [NOTICE](NOTICE) file
lists what this project added and changed; keep it if you share or build on
this project, and credit both **FNC Reborn by Whompay** and **FNC Reborn
Android by zorcerer**. Code from **FNCReborn-TU2 by bjarnimaron**, under the same
license, is listed there too. The SDK and the libraries downloaded during the build
are covered by their own licenses; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). "Fight Night" and "Fight
Night Champion" are trademarks of their owner and are used here only to name
the game this project works with.

- **[FNC Reborn](https://github.com/whompay/FNCReborn) by Whompay**: the port this project is based on.
- **[FNC Reborn Android](https://github.com/zorcerer/fncreborn-android) by zorcerer**: the Android port
  this is a fork of.
- **[FNCReborn-TU2](https://github.com/bjarnimaron/FNCReborn-TU2) by bjarnimaron**: the list of functions
  and the addresses for title update 2, and the way to unlock fighters.
- [ReXGlue SDK](https://github.com/rexglue/rexglue-sdk) by Tom Clay and
  contributors.
- [rexglue-skate3-android](https://github.com/Buku313/rexglue-skate3-android)
  by Buku313, for the SDK's Android platform code.
- [XenDroid Ultimate Mali](https://github.com/DEGROUCHO/xendroid-mali), for the idea how to draw a scene
  in strips only once.
- [libadrenotools](https://github.com/bylaws/libadrenotools) by Billy Laws, for
  loading custom GPU drivers.
- [Xenia](https://xenia.jp) by Ben Vanik and contributors, which the SDK is
  derived from.
- illusion, for the Fight Night Champion "Unlock FPS" patch in
  [xenia-canary/game-patches](https://github.com/xenia-canary/game-patches).
- EA Canada, for the game.

Fisticuffs is a fan project, not affiliated with or endorsed by Electronic Arts, Microsoft,
Whompay, zorcerer or bjarnimaron.
