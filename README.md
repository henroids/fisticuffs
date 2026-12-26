<p align="center">
  <img src="docs/icon.png" width="128" alt="Fisticuffs logo: a boxing glove in amber dots on a dark background">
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

> [!TIP]
> **New here? [Download Fisticuffs Setup](https://github.com/henroids/fisticuffs/releases/latest/download/Fisticuffs-Setup.cmd):** it does the PC's part for you on Windows. One file to double-click.
> [The install guide](docs/INSTALL.md) goes from an empty PC to the first fight.

## Report a problem

**[Open a problem report](https://github.com/henroids/fisticuffs/issues/new?template=bug_report.md)** (you need a free GitHub account). The form asks for what helps most:

- **What happened,** and where: the venue, the fighters and the mode, or the step of the installation
- **Your device, GPU driver and build** (the number next to the title in the app)
- **The log:** the zip from **Settings › Export logs to a file**, or for the PC's part `fisticuffs-build-log.txt` from your Downloads folder. They hold logs and a report about the device or the build, no game files

Maybe it is known already: [known issues](#known-issues), [when something goes wrong](docs/INSTALL.md#when-something-goes-wrong).

**Never attach** disc images, game packs, title updates or any other game files.

## Contents
- [What it adds](#what-it-adds)
- [Status](#status)
- [What you need](#what-you-need)
- [Installing](#installing)
- [Playing](#playing)
- [Settings guide](#settings-guide)
- [Known issues](#known-issues)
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

In a fight in the ring: 30 FPS limit, 720p, referee hidden. Profiler on for the Thor, off for the others.

| | **AYN Thor** (reference) | **Retroid Pocket Duo** | **Sony Xperia 1 V**, a phone |
|---|---|---|---|
| Chip | Snapdragon 8 Gen 2 | Dragonwing Q-7790 | Snapdragon 8 Gen 2 |
| Graphics chip and driver | Adreno 740, Turnip Gen8 V39 | Adreno 722, Turnip Duo v5.1 | Adreno 740, Turnip Gen8 V39 |
| Build, time in the ring | 62, 11 min | 62, 8 min | 62, 15.2 min |
| **Frame rate**, average and lowest | **29.9**, 29.9 | **29.9**, 29.1 | **29.9**, 29.3 |
| **Graphics work per picture** (33 ms or less for 30 FPS) | **14.6 ms** | **24.5 ms** (build 54) | not measured |
| Graphics chip busy | 50% | the device doesn't tell | the device doesn't tell |
| Processor, 100% is one of 8 cores | 224% | 300% | 265% |
| Temperature, average and most | 65, 82 °C | 63, 68 °C | 66, 73 °C |
| Sound missing | 0% | 0% | 0% |
| Short breaks in the commentary | 4 a minute | 6 a minute | 4 a minute |
| To know | Room to spare | [Needs its screen at 60 Hz](docs/TESTS.md#the-duos-slow-spells) | [Too warm after about 35 minutes of play](docs/TESTS.md#heat): give it a break |

These are the only devices it has been tried on. Others with an Adreno graphics chip may work; on Mali and other chips it is untested.

### Best settings for each device

| | AYN Thor | Retroid Pocket Duo | Sony Xperia 1 V |
|---|---|---|---|
| Driver | Turnip Gen8 V39 | Turnip Duo v5.1 | Turnip Gen8 V39 |
| Frame rate and upscaling | 30, FSR 1 | 30, FSR 1 | 30, FSR 1 |
| Audio buffer | 11 ms | **21 ms** | **21 ms** |
| Screen, in Android's settings | 60 Hz | **60 Hz** | As it comes |
| Profiler | Off | Off | Off |

[Why, and all measurements](docs/TESTS.md#best-settings-for-each-device).

### How it got faster

| Graphics work per picture | Build 30 to 32 | 34 | 36 | 40 | 42 | Best now |
|---|---|---|---|---|---|---|
| **AYN Thor** | 24.2 ms | | 20.2 ms | 18.3 ms | 14.9 ms | **14.6 ms** |
| **Retroid Pocket Duo** | 58.4 ms | 48.5 ms | 36.0 ms | 32.9 ms | 26.3 ms | **24.5 ms** |
| its frame rate | 16.3 | 19.5 | 25.5 | 27.8 | 29.7 | **29.9** |

Most of the work was not drawing, but imitating the console's video memory. How that was found and what was done is in
**[docs/PERFORMANCE.md](docs/PERFORMANCE.md)**. The sound got complete, too: in build 13, 28% of it was missing on the Thor.

**[All test results](docs/TESTS.md)**: every device with every build, drivers and settings compared, heat, and how it is measured.

### What each build changed

| Build | Change | Result |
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
| 55 | **Less processor work:** a new job wakes one sleeping helper thread, not all of them | Retroid Pocket Duo: 28.9 FPS and a crackling commentary, so it was taken out. Later found: that was the screen at 120 Hz |
| 56 | **Build 54 again**, exactly, under a new number | **The current version.** Retroid Pocket Duo: **29.9 FPS** and 26 ms for 14 minutes with a clean commentary, once the screen was at 60 Hz instead of 120 |
| 57 | **The screen goes to 60 Hz while you play,** and back to your own setting afterwards. The log has the real refresh rate. The game itself is build 56's | Duo: no, the screen stayed at 120 Hz |
| 58 | **A processor test in the Back pop-up:** two ways to save work, A (memory) and B (threads), switched while you play. Off at every start, and then it is build 57 | Duo: A saves about 4% of the processor load, B nothing. Thor: 1 to 3% with A. 29.9 FPS in all of them |
| 59 | **A second way to get 60 Hz.** The app checks after two seconds whether the screen has changed, and if not, the game's picture asks for it | Duo: no, it stays at 120 Hz. Its Android allows nothing else |
| 60 | **Less work for the processor:** shapes stay with the graphics chip from one picture to the next (test A of build 58, now always on), and the main thread isn't woken for the controller any more. Test B and the test button are gone | Duo: runs, but the controller change saved nothing |
| 61 | **Logs are only sent with the button,** never by themselves. The game itself is build 60's | Duo: 29.9 FPS at 280% with the profiler off |
| 62 | **Clean-up, with a new game pack:** the log says where the boxers are, and a device that refuses to tell its graphics load is asked only once. The controller change of build 60 and the second way to 60 Hz are gone: neither helped | Thor: 29.9 FPS and never below, 224%, 14.6 ms. Duo: the new game pack works. 29.9 FPS, 300%, 6 short sound breaks a minute. Sony: 29.9 FPS for 15 minutes, 265%; in the next session, on the warm phone, down to 13 FPS at times |
| 63 | **A new logo:** one boxing glove instead of the pair, in amber. The game itself is build 62's | Never published; replaced by 64 |
| 64 | **The new logo in white on purple,** with a shine on every bulb | Never published; replaced by 65 |
| 65 | **The new logo:** one boxing glove in solid white dots on purple, on the icon and the home screen. The game itself is build 62's | Not tried yet |
| 66 | **The logo in amber on dark again,** still one glove, in solid dots. The game itself is build 62's | Duo: damaged pictures in three fights. See 70 |
| 67 | **All memory is looked through every frame again,** as up to build 57. Build 60's saving is out, because it was suspected of damaging pictures. It wasn't the cause. The graphics engine is build 54's | Duo: a boxer's skin was still damaged |
| 68 | **A repair for damaged pictures:** stripes on the canvas, dotted patches on skin and trunks, orange faces. A texture is now watched for changes from before it is loaded, not from after | Duo: 3 of 4 fights were clean, one had damaged skin |
| 69 | **A second repair for damaged pictures,** for memory the game frees and uses again, and a safety check: during a fight, textures are compared with the game's memory, and one that differs is loaded again | Duo: skin still damaged. The check found nothing wrong in memory, so the damage happens in the graphics chip |
| 70 | **Textures are unpacked one size after the other,** no longer overlapping, and the finished texture in the graphics chip is compared with the game's memory. A wrong one is loaded again | Duo: three fights, all pictures fine. 8,227 textures compared in the chip, none wrong |
| 71 | **The processor saving of builds 58 to 66 is back, and works all the time now.** Shapes the graphics chip already has aren't looked through again every frame. Before, it paused for 10 seconds whenever the game took memory. Two more ways a change in memory could be missed are repaired | Duo: 14 minutes and a rematch, all fine, about 5% less load. Thor: 14 minutes at 30 FPS, then no boxers and no ropes after a rematch; see 72 |
| 72 | **For missing boxers and ropes after a rematch (needs a new game pack):** the game worked out how to turn a boxer from one direction to another with a division by zero, if both directions were exactly the same. Such a turn is now no turn | Not tried yet |
| 73 | **The sound stays on the fast processor cores.** Android moved the thread that decodes it to slow cores in some sessions, and the commentary broke off more often. And the four busiest threads get all fast cores, also when one is asleep as the game starts. Works with the game packs of 62 and 72 | Thor: works. 3 commentary breaks a minute instead of 19, 225% of a core instead of 246%, 29.9 FPS |
| 74 | **Making the game pack works again on every PC.** Since build 38 it stopped with an error wherever the SDK's tool wasn't there already, and from build 72 on also on the owner's PC. The game runs as in 73 | The tool was built from scratch on another Linux computer, without errors |

Every test round is written up in **[docs/DEVLOG.md](docs/DEVLOG.md)**.

## What you need

- **The game:** your own Fight Night Champion (USA, Europe) disc for **Xbox 360**, as an `.iso`. No other version works.
- **Title update 2** for it (version 0.0.2.3), your own: a file named `TU_12K228L_000000C000000.00000000000G3`, or a
  `.zip` with it. No other update works. Put it in your Windows Downloads folder before you build.
- **A device:** Android 13 or newer, ARM64, with Vulkan. Tested on Adreno 740 and 722, with built-in
  controls.
- **A GPU driver:** a Turnip package. On the AYN Thor and the Sony Xperia 1 V (both Snapdragon 8 Gen 2), Gen8 V39. On the Retroid Pocket Duo,
  Turnip Duo v5.1 was the fastest of three. They are from
  [StevenMXZ](https://github.com/StevenMXZ/Adreno-Tools-Drivers/releases/tag/v39) and
  [sherft2607](https://github.com/sherft2607/turnip-adreno722-duo/releases/tag/5.1); Fisticuffs Setup downloads both.
- **A PC, once, for the game pack:** Windows 11 with WSL2 (Ubuntu 24.04) or Ubuntu 24.04, about
  30 GB of free disk space and 16 GB of memory (8 can do).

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

**[The step-by-step guide](docs/INSTALL.md)** has every click, and what to do when something goes wrong. In short:

<p align="center"><img src="docs/setup.jpg" width="640" alt="Fisticuffs Setup at work: round 3 of 6, with two gloves that fill up with light"></p>

1. **On the PC, once:** download the Windows installer, **[Fisticuffs-Setup.cmd](https://github.com/henroids/fisticuffs/releases/latest/download/Fisticuffs-Setup.cmd)**, and
   double-click it. It installs Ubuntu inside Windows if you need it, asks for your disc image and title update 2, makes your game pack, and puts everything for your device into
   one folder, `Fisticuffs for your device` in Downloads. The first time takes one to a few hours. ([By hand, or on Ubuntu](docs/INSTALL.md#the-manual-way).)
2. **On the device:** copy that folder to it and install the app from it. Open the app, tap **Allow file access**, and choose the game pack and your disc image.
3. **Driver:** tap **Driver**, then **Add (.zip)**, and pick the one for your device from the folder `Driver`.
4. **Play.**

After that the app updates itself. Only if it asks for a new game pack do you need the PC again: open Fisticuffs Setup once more and select the new pack under
**Settings › Game pack**.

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
| **Touch controls** ° | Auto · on · off | Auto shows them until a controller is used. **Touch vibration** next to it is a short buzz per press |
| **Remap buttons** ° | | Changes what the buttons of a controller do |
| **DLC** ° | | Installs your own DLC packages, see [DLC](#dlc) |
| **Send logs** | Off · on | For the developer: a **Send logs** button for his PC while its App updates window is open, or for a private repository with a key of its own. Nothing is sent by itself |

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
| **Frame generation** ° | Off · 2x · 3x | Frames made up between the real ones, with your own copy of Lossless Scaling's `Lossless.dll`. Adds input lag. **Mode** and **flow scale** below it trade quality for speed |
| **Shader storage** | On · off | Prepares the effects of earlier games at the start, for fewer stutters |
| **Occlusion queries**, **bound render areas**, **GPU submission** ° | | For testing. Leave them as they are |
| **Profiler**, **record game audio** | Off · on | For finding problems. Leave both off to play: they cost speed or space |

All settings are also in `Fisticuffs/FNCReborn.toml`.

## Known issues

Seen on the test devices, or not finished:

- **On the Retroid Pocket Duo the screen has to be at 60 Hz.** At 120 Hz the game runs at 27 to 29 FPS there and the commentary crackles. Set it in Android; the app can't.
  [The numbers](docs/TESTS.md#the-duos-slow-spells).
- **Turn the profiler off to play.** It takes 6 to 25% of a processor core for itself. [The numbers](docs/TESTS.md#what-measuring-costs).
- **Up to build 69 a picture could be damaged** on the Retroid Pocket Duo: stripes on the canvas, patches on skin and trunks, an orange face. The cause is most likely the graphics chip unpacking a texture with leftover values. Build 70 works around that and checks the result: three fights on the Duo were clean, which is promising but not yet proof. If you still see it, [report it](#report-a-problem) with the logs.
- **After a rematch there could be no boxers and no ropes,** only the ring, the crowd and the commentary. Seen twice (Duo with build 61, Thor with 71), and [reported for the original FNC Reborn on Windows](https://github.com/whompay/FNCReborn/issues/28), too. Build 72 has a repair, which works **only with a new game pack**; not yet confirmed. Until then: close the game and start it again.
- **The commentary breaks off for about 5 ms** now and then: 2 to 8 times a minute. It was up to 19 on the Thor when Android put the sound on slow processor cores; since build 73 it stays on the fast ones.
- **The game can stop when the break between rounds is skipped.** It froze once, on the Thor in build 23,
  and not since. From build 25 on the app would close instead and write down where it happened.
- **A picture is shown twice about every 24 seconds** on the Thor, according to its log.
- **The processor gets warm:** 64 to 90 °C on average during a fight on the handhelds, 95 at most; up to 77 °C on the Sony phone. After about 35 minutes the phone slowed itself so far that the game fell below 30 FPS at times. A break to cool down is the remedy; [the numbers](docs/TESTS.md#heat).
- **Not tried yet:** DLC, on-screen controls, and the settings with a ° in the [settings guide](#settings-guide).

## How this was made

- **Whompay** made FNC Reborn, the Windows port with the game's fixes, and **zorcerer** made it
  run on Android. Most of the code here is theirs.
- **bjarnimaron** worked out title update 2 and how the game locks its fighters, in FNCReborn-TU2.
- **Claude** wrote what this fork adds: the split into app and game pack, updates and logs, the
  scoreboard launcher, the build scripts and the performance work.
- **I** set the direction, made the glove of the logo, test every build on my own devices, report what I see
  and decide what ships.

The code wasn't reviewed by an experienced developer; read it with that in mind.

## Repository layout

| Path | What it is |
|---|---|
| `android/` | The app: launcher, disc installer, settings, updates, logs |
| `project/` | The game's side: hooks into the recompiled code, camera, unlocked fighters, performance log |
| `config/` | What the recompiler has to know about the game |
| `patches/` | Changes to the SDK: upstream's, and this fork's in `patches/fisticuffs/`; `patches/series` is the order |
| `Fisticuffs-Setup.cmd` | The installer for Windows. Made from `scripts/installer/` by `scripts/build_installer.py` |
| `scripts/` | `build.sh` makes the game pack; `build-android.sh` is shared with the app's build on GitHub |
| `tools/` | Disc extractor, title update reader, logo sizes, and `check_repo.py`, which keeps the repository clean |
| `tests/` | Tests of the app's own code, run on a computer by GitHub with every push |
| `docs/` | [Installing](docs/INSTALL.md), [test results](docs/TESTS.md), [building](docs/BUILDING.md), [how the port works](docs/HOW_IT_WORKS.md), [performance](docs/PERFORMANCE.md), [what other ports do](docs/RESEARCH.md), [development log](docs/DEVLOG.md), [notes for Black Mesa Tennis](docs/FOR_BLACK_MESA_TENNIS.md) |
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
