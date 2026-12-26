# Test results

Every fight in the ring that a tested device sent a log of, and what the numbers say. How each change works is in
[PERFORMANCE.md](PERFORMANCE.md), and what was tried when is in the [development log](DEVLOG.md).

- [Best settings for each device](#best-settings-for-each-device)
- [The devices](#the-devices)
- [Side by side](#side-by-side)
- [How it got faster](#how-it-got-faster)
- [Drivers compared](#drivers-compared)
- [Settings compared](#settings-compared)
- [The processor test](#the-processor-test)
- [What measuring costs](#what-measuring-costs)
- [The Duo's slow spells](#the-duos-slow-spells)
- [Heat](#heat)
- [All fights](#all-fights)
- [What was looked at by eye and ear](#what-was-looked-at-by-eye-and-ear)
- [Not tested](#not-tested)
- [How it is measured](#how-it-is-measured)

## Best settings for each device

| Setting | AYN Thor | Retroid Pocket Duo | Sony Xperia 1 V | Why |
|---|---|---|---|---|
| Driver | Turnip Gen8 V39 | Turnip Duo v5.1 | Turnip Gen8 V39 | [The fastest on the Duo](#drivers-compared); the only one tried on the others |
| Frame rate | 30 | 30 | 30 | What the game was made for. All three hold it |
| Upscaling | FSR 1 | FSR 1 | FSR 1 | Sharper, and as fast as bilinear on the Duo |
| Audio buffer | 11 ms | **21 ms** | **21 ms** | Fewer crackles on the Duo. The Thor does well with less |
| Screen, in Android's settings | 60 Hz | **60 Hz, set by hand** | as it comes | [At 120 Hz the Duo crackles](#the-duos-slow-spells). The Thor was tested at 60 |
| Profiler | **Off** | **Off** | **Off** | [It costs processor time](#what-measuring-costs) |
| Everything else | as it comes | as it comes | as it comes | |

## The devices

| | AYN Thor | Retroid Pocket Duo | Sony Xperia 1 V |
|---|---|---|---|
| Kind | Handheld with a fan | Handheld | Phone (XQ-DQ62) |
| Chip | Snapdragon 8 Gen 2 | Dragonwing Q-7790 | Snapdragon 8 Gen 2 |
| Graphics chip | Adreno 740 | Adreno 722 | Adreno 740 |
| Fast cores, as the device allowed | 3.2 and 2.8 GHz, nearly always | 2.8 and 2.4 GHz, always | 3.2 and 2.8 GHz cold, 2.1 and 1.8 GHz warm |
| Android | 13 | 16 | not noted |
| Driver | Turnip Gen8 V39 | Turnip Duo v5.1 | Turnip Gen8 V39 |
| Builds tested | 12 to 62 | 32 to 62 | 52, 62 |
| Time in the ring | 2 h 58 min | 2 h 51 min | 48 min |

## Side by side

The best confirmed state of each device. 30 FPS limit, 720p, FSR 1, referee hidden, build 62. Profiler on for the Thor, off for the others.

| In the ring | AYN Thor | Retroid Pocket Duo | Sony Xperia 1 V |
|---|---|---|---|
| Game pack | 62 | 62 | 32, the old one |
| Length | 11.0 min | 8.0 min | 15.2 min |
| **Frame rate**, average | **29.9** | **29.9** | **29.9** |
| Lowest 10 seconds | 29.9 | 29.1 | 29.3 |
| **Graphics work per picture** (30 FPS needs 33 ms or less) | **14.6 ms** | **24.5 ms** (build 54, measured with the profiler) | not measured |
| Graphics chip busy | 50% | the device doesn't tell | the device doesn't tell |
| **Processor**, 100% is one of 8 cores | **224%** | **300%** | **265%** |
| Temperature, average and most | 65 and 82 °C | 63 and 68 °C | 66 and 73 °C |
| Sound missing | 0% | 0% | 0% |
| Short breaks in the commentary | 4 a minute | 6 a minute | 4 a minute |
| Room to spare | Much | Some | Much, but [too warm after about 35 minutes](#heat) |

The engine is the same in builds 48, 52, 53, 54 and 56. Build 49 only watched memory in larger steps, which changed nothing. Builds 58 to 66 had that engine plus shapes that were kept between frames, and 67 is that engine again. 68 and 69 add repairs for textures that stayed damaged.

## How it got faster

| Graphics work per picture | Before build 33 | Now | |
|---|---|---|---|
| AYN Thor | 24.2 ms (build 30) | **14.6 ms** | 40% less |
| Retroid Pocket Duo | 58.4 ms (build 32) | **24.5 ms** | 58% less, and from 16 to 30 FPS |

| Step | Build | Thor | Duo |
|---|---|---|---|
| Finished pictures go straight to where they are shown | 33, 35 | 24.2 → 20.9 ms | 58.4 → 37.0 ms |
| Nothing is moved that is cleared next | 36 | 20.9 → 20.2 ms | 37.0 → 36.0 ms |
| Clears without moving pictures there and back | 40 | 19.8 → 18.3 ms | 36.2 → 32.9 ms |
| The ring is drawn once, not three times | 41 | 18.3 → 15.5 ms | hidden by the screen at 120 Hz |
| All parts of a picture are copied the short way | 42 | 15.5 → 14.9 ms | 32.9 → 26.3 ms, with build 41 |

## Drivers compared

Retroid Pocket Duo, build 32, one after the other:

| Driver | Frame rate | Graphics work |
|---|---|---|
| **Turnip Duo v5.1** | **16.3** | **58.4 ms** |
| Turnip Gen8 V39 | 15.6 | 59.5 ms |
| The system's | 15.2 | 60.9 ms |

With build 43, Turnip Gen8 V39 reached 29.4 FPS and 29.6 ms there. On the Thor and the Sony only Gen8 V39 was tried.
On the Duo's chip one step of Turnip's shader compiler loses part of a colour (red lights). The app turns that step off there, which costs
nothing (builds 46 and 47).

## Settings compared

AYN Thor, build 13. Newer builds weren't measured with these:

| Setting | Frame rate | Graphics chip |
|---|---|---|
| **30 FPS limit, 720p** | **30** | about 75% busy |
| 120 FPS limit, 720p | about 42 | 99% busy |
| 30 FPS limit, 1440p | about 16 to 19 | 96 to 99% busy |

| Compared on the Duo | Result |
|---|---|
| Upscaling: FSR 1 and bilinear | The same speed |
| Turnip rendering: automatic and sysmem (build 37) | 24.7 and 24.5 FPS |
| Audio buffer: 11 and 21 ms | 21 ms has fewer crackles in the sound effects |

## The processor test

Build 58 on the Retroid Pocket Duo, December 25: one session, switched every two minutes or so, screen at 60 Hz. In the ring, without the first seconds after each switch.

| In this order | FPS | Load, % of a core | Graphics work | `GPU Commands` thread | Uploads per frame | Commentary breaks | Processor |
|---|---|---|---|---|---|---|---|
| Off | 29.9 | 307 ± 3 | 24.2 ms | 39% | 355 | 13 | 73 °C |
| A (memory) | 29.9 | **293 ± 1** | 23.7 ms | 34% | 88 | 6 | 76 °C |
| B (threads) | 29.9 | 315 ± 4 | 24.5 ms | 40% | 362 | 6 | 79 °C |
| A + B | 29.9 | 302 ± 2 | 23.7 ms | 34% | 93 | 7 | 79 °C |
| Off | 29.9 | 311 ± 3 | 24.0 ms | 38% | 334 | 4 | 81 °C |
| A (shorter) | 30.0 | 301 ± 4 | 24.1 ms | 36% | 135 | 5 | 80 °C |

The same on the AYN Thor, December 25, also at 60 Hz:

| In this order | FPS | Load, % of a core | Graphics work | Uploads per frame | Commentary breaks | Processor |
|---|---|---|---|---|---|---|
| Off | 29.9 | 235 | 14.7 ms | 359 | 4 | 69 °C |
| A (memory) | 29.9 | **229** | 14.5 ms | 79 | 3 | 70 °C |
| Off | 29.9 | 230 | 14.5 ms | 357 | 6 | 72 °C |

- **On the Thor A changes little:** 1 to 3% less load, nothing worse.
- **A saves about 4% on the Duo**, and its check found no missed write. It was taken out in 67 and is back since 71. In fights with 58 to 66 it was on for only 31 to 82% of the time; since 71 it is on all the time. **B saves nothing** in the game, although it did in a test on its own.
- The ± is the standard error. The device got warmer over the session, so compare a part with its neighbours.

## What measuring costs

The profiler (**Settings > Advanced > Diagnostics**) looks at seven threads 250 times a second and interrupts them to see where they are. It has a thread of its own, which the log
calls `SDLThread`, and that takes:

| In the ring | Profiler on | Profiler off |
|---|---|---|
| AYN Thor | 6 to 7% of a core | not measured |
| Retroid Pocket Duo, 60 Hz | 8 to 15% | the thread isn't there |
| Retroid Pocket Duo, 120 Hz | 10 to 25% | not measured |
| Sony Xperia 1 V | not measured | the thread isn't there |

- **The Duo with the profiler off:** 280 ± 2% of a core in a fight of 7 minutes (build 61), and 300 ± 2% in one of 8 minutes (build 62). With it on, the same engine took 293 to 314% in builds 58 and 60.
  Fights differ by more than the profiler costs, so there is no exact gain to give. The simulation alone took 52 to 67% of a core in fights with one and the same game pack.
- **So turn the profiler off to play.** Frame rate, load and temperatures are in the log without it.
- All other numbers of the Thor on this page are with the profiler on, and so are those of the Duo up to build 60. Those of the Sony are with it off.
- That thread was first taken for the app's main thread. Build 60 therefore stopped waking the main thread for the controller, and the number stayed the same: 10 to 11% at 60 Hz.

## The Duo's slow spells

**Set the Retroid Pocket Duo's screen to 60 Hz.** At 120 Hz the game is slower there and the commentary crackles. It took from December 23 to 25 to find, because the log didn't
have the refresh rate before build 57, and builds were blamed for it.

The proof is one session with build 56. The owner switched the screen from 120 to 60 Hz during a fight, at about 03:05:30:

| Every 10 seconds in the ring | 120 Hz, the last 2 minutes before | 60 Hz, the 14 minutes after |
|---|---|---|
| Commentary breaks | 28 to 108 | 0 to 4 |
| a minute | **more than 400** | **8** |
| Frame rate, average | 29.5 | 29.9 |
| Graphics work per picture | 28.4 ms | 26.2 ms |
| Profiler's thread (`SDLThread`) | about 21% of a core | about 11% |

It happened again with build 60, in one fight, with the switch at 11:12:28:

| In the ring | 120 Hz, 2 minutes | 60 Hz, 2 minutes |
|---|---|---|
| Commentary breaks a minute | **402** | **30** |
| Frame rate, average and lowest | 29.55 and 28.4 | 29.92 and 29.5 |
| Graphics work per picture | 28.5 ms | 25.1 ms |
| Processor | 320% | 311% |

**The app can't do it for you on the Duo.** With 120 Hz chosen, its Android allows nothing else: the lowest and the highest rate are both 120 (`min_refresh_rate`, `peak_refresh_rate`).
Builds 57 to 60 asked in two ways, and it stayed at 120 both times.

The game makes 30 pictures a second either way, and the app draws each of them once. What else Android does at 120 Hz isn't known. With the profiler off it may matter less; that isn't tried yet.

These sessions have the same signs (many breaks, the profiler's thread at about 20%). The refresh rate of the others wasn't noted, so for them it is what fits, not what was seen:

| Date, start | Build | Frame rate | Graphics work | Commentary breaks | Fits |
|---|---|---|---|---|---|
| Dec 23, 09:47 | 41 | 26.7 | 34.2 ms | **775 a minute** | 120 Hz |
| Dec 23, 10:14 | 42 | 29.7 | 26.3 ms | 9 a minute | 60 Hz |
| Dec 24, 04:41 | 48 | 29.9 | 26.2 ms | 12 a minute | 60 Hz |
| Dec 24, 05:19 | 49 | 29.9 | 26.2 ms | 11 a minute | 60 Hz |
| Dec 24, 05:54 | 50 | 29.8 | 27.8 ms | **225 a minute** | 120 Hz |
| Dec 24, 06:21 | 50 | 29.8 | 27.4 ms | **229 a minute** | 120 Hz |
| Dec 24, 06:44 | 51 | 29.1 | 29.2 ms | **497 a minute** | 120 Hz |
| Dec 24, 10:46 | 52 | 29.0 | 29.8 ms | **399 a minute** | 120 Hz |
| Dec 25, 01:38 | 54 | 29.9 | 24.5 ms | 18 a minute | 60 Hz |
| Dec 25, 02:36 | 55 | 28.9 | 29.7 ms | **611 a minute** | 120 Hz |
| Dec 25, 02:57 | 56 | 29.7 | 28.6 ms | **167 a minute** | 120 Hz, at least at first |
| Dec 25, 10:13 | 58 | 29.9 | 24.1 ms | 3 a minute | 60 Hz, in the log |
| Dec 25, 10:37 | 58 | 29.4 | 29.2 ms | **about 490 a minute** | 120 Hz, in the log |

- Builds 50, 51, 52 and 55 were therefore judged too harshly for speed and sound. The orange head of build 50 was real.
- The Thor and the Sony never showed it.

## Heat

A phone slows itself down as it warms up. Sony Xperia 1 V, build 52, one session, about 2 minutes 40 seconds per column:

| | Start | Second | Third | End |
|---|---|---|---|---|
| Frame rate | 29.8 | 29.9 | 29.9 | 29.9 |
| Most its fast cores may run at | 2.7 GHz | 2.4 GHz | 2.0 GHz | 1.9 GHz |
| Processor | 228% | 244% | 275% | 285% |
| Temperature | 71 °C | 70 °C | 67 °C | 66 °C |

The same phone with build 62, 15 minutes in the ring, about 2 minutes 30 seconds per column:

| | Start | Second | Third | Fourth | Fifth | End |
|---|---|---|---|---|---|---|
| Frame rate | 29.9 | 29.9 | 29.9 | 29.9 | 30.0 | 29.9 |
| Most its fast cores may run at | 2.8 GHz | 2.6 GHz | 2.1 GHz | 1.8 GHz | 1.7 GHz | 1.4 GHz, 1.2 at the lowest |
| Processor | 212% | 226% | 262% | 278% | 310% | 301%, 376 at most |
| Temperature | 65 °C | 70 °C | 68 °C | 65 °C | 66 °C | 64 °C |

So it still holds 30 FPS at half its speed.

**The limit came in the next session**, four minutes later, on the same warm phone (build 62, new game pack, 18 minutes in the ring):

| | First 13 minutes | Last 5 minutes |
|---|---|---|
| Frame rate | 29.9, lowest 28.1 | 25.1, lowest 12.7 |
| Most its big cores may run at | 2.6 GHz falling to 0.9 | 0.9 GHz, 0.5 at the lowest |
| Most its small cores may run at | 2.0 GHz | Between 2.0 and 0.3 GHz |
| Temperature | 68 °C | 67 °C |

It held 30 FPS even with the big cores at a third of their speed. It fell to 13 to 25 FPS, and the commentary crackled, each time the phone slowed its small cores to about 1 GHz or less as well,
and was back at 30 as soon as it let go. That began after about 35 minutes of play in all. At the same clocks the new and the old game pack took about the same load (263 and 270% at 2.0 GHz, 298 and 282% at 1.8), so it was the heat, not the pack.

The same work takes more of a slower core. The Duo kept its full clocks in every session, at up to 92 °C.

## All fights

One row per build and driver; several fights with the same build are averaged. A dash means that this build or device didn't tell the number.

### AYN Thor

| Build | Driver | Limit | In the ring | FPS | Lowest | Graphics work | Graphics chip | CPU | Temperature | Sound missing | Commentary breaks |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 12 | Turnip Gen8 V39 | 30 | 0.5 min | 29.3 | 28.1 | – | 70% | 212% | 81 °C, at most 84 | 30% | – |
| 12 | Turnip Gen8 V39 | 60 | 2.0 min | 59.9 | 59.9 | – | 91% | 127% | 86 °C, at most 92 | 28% | – |
| 13 | Turnip Gen8 V39 | 120 | 0.7 min | 42.0 | 26.9 | – | 85% | 262% | 75 °C, at most 85 | 28% | – |
| 13 | Turnip Gen8 V39 | 30 | 4.2 min | 29.5 | 19.9 | – | 70% | 219% | 85 °C, at most 94 | 29% | – |
| 13 | Turnip Gen8 V39 | 30, 1440p | 0.8 min | 18.8 | 14.5 | – | 96% | 207% | 62 °C, at most 69 | 32% | – |
| 14 | Turnip Gen8 V39 | 30 | 2.7 min | 29.7 | 25.4 | – | 73% | 224% | 74 °C, at most 94 | 0% | – |
| 15 | Turnip Gen8 V39 | 30 | 6.7 min | 29.9 | 29.3 | – | 76% | 285% | 79 °C, at most 82 | 0% | – |
| 16 | Turnip Gen8 V39 | 30 | 4.3 min | 29.6 | 21.8 | – | 74% | 273% | 78 °C, at most 84 | 0% | – |
| 17 | Turnip Gen8 V39 | 30 | 2.3 min | 29.4 | 25.4 | – | 74% | 276% | 73 °C, at most 78 | 1% | – |
| 18 | Turnip Gen8 V39 | 30 | 3.7 min | 29.4 | 20.8 | – | 70% | 250% | 83 °C, at most 89 | 0% | – |
| 19 | Turnip Gen8 V39 | 30 | 3.3 min | 18.1 | 6.8 | – | 50% | 239% | 66 °C, at most 76 | 0% | – |
| 21 | Turnip Gen8 V39 | 30 | 6.2 min | 29.1 | 13.1 | – | 73% | 256% | 77 °C, at most 84 | 1% | – |
| 23 | Turnip Gen8 V39 | 30 | 1.5 min | 28.8 | 20.1 | – | 70% | 281% | 79 °C, at most 81 | 1% | – |
| 27 | Turnip Gen8 V39 | 30 | 5.0 min | 28.8 | 20.1 | – | 68% | 280% | 69 °C, at most 75 | 2% | – |
| 28 | Turnip Gen8 V39 | 30 | 10.3 min | 29.9 | 29.0 | – | 75% | 279% | 90 °C, at most 95 | 0% | – |
| 29 | Turnip Gen8 V39 | 30 | 24.3 min | 29.8 | 20.0 | – | 74% | 284% | 79 °C, at most 84 | 0% | – |
| 30 | Turnip Gen8 V39 | 30 | 3.7 min | 29.9 | 29.3 | 24.2 ms | 76% | 289% | 78 °C, at most 94 | 0% | – |
| 32 | Turnip Gen8 V39 | 30 | 12.2 min | 29.2 | 1.9 | – | 70% | 261% | 91 °C, at most 96 | 0% | – |
| 35 | Turnip Gen8 V39 | 30 | 5.0 min | 29.9 | 29.6 | 20.9 ms | 69% | 269% | 74 °C, at most 83 | 0% | – |
| 36 | Turnip Gen8 V39 | 30 | 2.2 min | 29.9 | 29.2 | 20.2 ms | 67% | 274% | 81 °C, at most 83 | 0% | – |
| 37 | Turnip Gen8 V39 | 30 | 3.2 min | 29.6 | 25.0 | 20.2 ms | 65% | 266% | 75 °C, at most 80 | 0% | – |
| 39 | Turnip Gen8 V39 | 30 | 2.0 min | 29.9 | 29.9 | 19.8 ms | 66% | 268% | 70 °C, at most 74 | 0% | – |
| 40 | Turnip Gen8 V39 | 30 | 2.2 min | 29.9 | 29.9 | 18.3 ms | 61% | 265% | 66 °C, at most 71 | 0% | – |
| 41 | Turnip Gen8 V39 | 30 | 2.0 min | 30.0 | 29.8 | 15.5 ms | 53% | 275% | 60 °C, at most 67 | 0% | 4 a minute |
| 42 | Turnip Gen8 V39 | 30 | 4.8 min | 29.9 | 29.5 | 14.9 ms | 51% | 250% | 71 °C, at most 77 | 0% | 3 a minute |
| 46 | Turnip Gen8 V39 | 30 | 8.3 min | 29.9 | 29.9 | 14.6 ms | 50% | 228% | 66 °C, at most 74 | 0% | 4 a minute |
| 48 | Turnip Gen8 V39 | 30 | 10.5 min | 29.9 | 26.1 | 14.6 ms | 49% | 228% | 64 °C, at most 80 | 0% | 8 a minute |
| 49 | Turnip Gen8 V39 | 30 | 13.8 min | 29.9 | 29.9 | 14.6 ms | 50% | 226% | 71 °C, at most 91 | 0% | 4 a minute |
| 50 | Turnip Gen8 V39 | 30 | 12.8 min | 29.9 | 29.9 | 14.5 ms | 49% | 221% | 75 °C, at most 95 | 0% | 6 a minute |
| 58 | Turnip Gen8 V39 | 30 | 6.2 min | 29.9 | 29.9 | 14.6 ms | 50% | 231% | 70 °C, at most 75 | 0% | 2 a minute |
| 62, new game pack | Turnip Gen8 V39 | 30 | 11.0 min | 29.9 | 29.9 | 14.6 ms | 50% | **224%** | 65 °C, at most 82 | 0% | 4 a minute |
| 71 | Turnip Gen8 V39 | 30 | 14.2 min | 29.9 | 29.6 | 14.4 ms | 49% | 247% | 60 °C, at most 74 | 0% | 19 a minute |
| 73, fan at 100% | Turnip Gen8 V39 | 30 | 11.8 min | 29.9 | 29.4 | – | – | **225%** | 60 °C, at most 76 | 0% | 3 a minute |

### Retroid Pocket Duo

| Build | Driver | Limit | In the ring | FPS | Lowest | Graphics work | Graphics chip | CPU | Temperature | Sound missing | Commentary breaks |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 32 | Turnip Duo v5.1 | 30 | 5.3 min | 16.3 | 15.6 | 58.4 ms | – | 318% | 73 °C, at most 76 | 0% | – |
| 32 | Turnip Gen8 V39 | 30 | 1.8 min | 15.6 | 13.9 | 59.5 ms | – | 290% | 72 °C, at most 74 | 0% | – |
| 32 | system | 30 | 1.5 min | 15.2 | 14.8 | 60.9 ms | – | 322% | 74 °C, at most 76 | 0% | – |
| 33 | Turnip Duo v5.1 | 30 | 4.3 min | 19.4 | 17.2 | 48.4 ms | – | 312% | 76 °C, at most 80 | 0% | – |
| 34 | Turnip Duo v5.1 | 30 | 4.3 min | 19.5 | 18.1 | 48.5 ms | – | 337% | 74 °C, at most 76 | 0% | – |
| 35 | Turnip Duo v5.1 | 30 | 5.7 min | 24.7 | 21.6 | 37.0 ms | – | 313% | 79 °C, at most 83 | 0% | – |
| 36 | Turnip Duo v5.1 | 30 | 4.8 min | 25.5 | 22.8 | 36.0 ms | – | 334% | 88 °C, at most 92 | 0% | – |
| 37 | Turnip Duo v5.1 | 30 | 6.8 min | 24.6 | 18.2 | 37.2 ms | – | 325% | 73 °C, at most 78 | 0% | – |
| 39 | Turnip Duo v5.1 | 30 | 2.2 min | 25.3 | 21.0 | 36.2 ms | – | 327% | 68 °C, at most 74 | 0% | – |
| 40 | Turnip Duo v5.1 | 30 | 5.7 min | 27.8 | 22.1 | 32.9 ms | – | 337% | 69 °C, at most 77 | 0% | – |
| 41 | Turnip Duo v5.1 | 30 | 2.3 min | 26.7 | 25.2 | 34.2 ms | – | 337% | 70 °C, at most 74 | 0% | 775 a minute |
| 42 | Turnip Duo v5.1 | 30 | 1.2 min | 29.7 | 28.8 | 26.3 ms | – | 327% | 63 °C, at most 64 | 0% | 9 a minute |
| 43 | Turnip Gen8 V39 | 30 | 8.2 min | 29.4 | 24.3 | 29.6 ms | – | 330% | 81 °C, at most 92 | 0% | 26 a minute |
| 45 | Turnip Duo v5.1 | 30 | 9.8 min | 29.8 | 28.5 | 28.3 ms | – | 337% | 74 °C, at most 78 | 0% | 16 a minute |
| 46 | Turnip Duo v5.1 | 30 | 7.0 min | 29.8 | 28.8 | 26.8 ms | – | 329% | 72 °C, at most 79 | 0% | 14 a minute |
| 48 | Turnip Duo v5.1 | 30 | 2.8 min | 29.9 | 29.5 | 26.2 ms | – | 313% | 61 °C, at most 67 | 0% | 12 a minute |
| 49 | Turnip Duo v5.1 | 30 | 11.3 min | 29.9 | 29.0 | 26.2 ms | – | 329% | 78 °C, at most 84 | 0% | 11 a minute |
| 50 | Turnip Duo v5.1 | 30 | 8.7 min | 29.8 | 28.2 | 27.7 ms | – | 312% | 75 °C, at most 86 | 0% | 226 a minute |
| 51 | Turnip Duo v5.1 | 30 | 2.7 min | 29.2 | 27.8 | 29.4 ms | – | 323% | 65 °C, at most 71 | 0% | 554 a minute |
| 52 | Turnip Duo v5.1 | 30 | 6.7 min | 29.0 | 20.7 | 29.8 ms | – | 321% | 79 °C, at most 84 | 1% | 399 a minute |
| 54 | Turnip Duo v5.1 | 30 | 10.0 min | 29.9 | 29.6 | 24.5 ms | – | 304% | 72 °C, at most 80 | 0% | 18 a minute |
| 55 | Turnip Duo v5.1 | 30 | 1.8 min | 28.9 | 26.4 | 29.7 ms | – | 323% | 67 °C, at most 73 | 0% | 611 a minute |
| 56 | Turnip Duo v5.1 | 30 | 19.8 min | 29.8 | 28.2 | 26.9 ms | – | 295% | 78 °C, at most 87 | 0% | 63 a minute |
| 58 | Turnip Duo v5.1 | 30 | 13.5 min | 29.9 | 27.3 | 24.7 ms | – | 307% | 77 °C, at most 82 | 0% | 63 a minute, nearly all at 120 Hz |
| 60 | Turnip Duo v5.1 | 30 | 4.3 min | 29.7 | 28.4 | 26.8 ms | – | 314% | 66 °C, at most 69 | 0% | 402 a minute at 120 Hz, 30 at 60 Hz |
| 61, profiler off | Turnip Duo v5.1 | 30 | 7.0 min | 29.9 | 29.4 | – | – | **280%** | 66 °C, at most 70 | 0% | 6 a minute |
| 62, new game pack, profiler off | Turnip Duo v5.1 | 30 | 8.0 min | 29.9 | 29.1 | – | – | 300% | 63 °C, at most 68 | 0% | 6 a minute |
| 70, three fights | Turnip Duo v5.1 | 30 | 4.2 min | 29.8 | 29.2 | – | – | 295 to 321% | 63 to 70 °C | 0% | 7 to 8 a minute |
| 71, profiler off | Turnip Duo v5.1 | 30 | 13.8 min | 29.9 | 29.4 | – | – | **296%** | 70 °C, at most 73 | 0% | 5 a minute |

### Sony Xperia 1 V (XQ-DQ62)

| Build | Driver | Limit | In the ring | FPS | Lowest | Graphics work | Graphics chip | CPU | Temperature | Sound missing | Commentary breaks |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 52 | Turnip Gen8 V39 | 30 | 14.3 min | 29.9 | 28.2 | – | – | 246% | 67 °C, at most 76 | 0% | 2 a minute |
| 62, old game pack (32) | Turnip Gen8 V39 | 30 | 15.2 min | 29.9 | 29.3 | – | – | 265% | 66 °C, at most 73 | 0% | 4 a minute |
| 62, new game pack, phone already warm | Turnip Gen8 V39 | 30 | 18.2 min | 28.5 | 12.7 | – | – | 409% | 67 °C, at most 77 | 0% | 101 a minute, most in the last 5 minutes |

- **The lowest 10 seconds** in the older builds are mostly entrances and scenes between the fights, with 900 to 1,700 draws a frame instead of the ring's 800.
- **Build 19** ran at about 11 FPS for two minutes in one session. The reason is not known, and it didn't come back.
- **Build 12 at 60 FPS** was a lighter scene, with 400 to 580 draws.
- **Commentary breaks** are counted since build 41. One lasts about 5 milliseconds.

## What was looked at by eye and ear

By the owner, on the devices:

| Seen or heard | Build | State |
|---|---|---|
| Referee hidden, everybody else there | 19, 22 | Works |
| Picture back after another app was in front | 28 | Works |
| "I like the fleshy punches. Sounds better." | 25 | Works |
| 16 story fighters unlocked, with title update 2 | 31 | Works |
| A face turned orange from a distance (Duo) | 33 | Same kind of damage as in 66 to 68. 34 was thought to have fixed it |
| The top third of the picture was blue (both) | 41 | Fixed in 42 |
| Red lights (Duo) | since the first run there | Fixed in 46 and 47 |
| A full match looked good to the end (Duo) | 45 | Works |
| An orange head (Duo) | 50 | Same kind of damage as in 66 to 68. The change taken out in 51 was probably not the cause |
| Heads fine with test A (Duo) | 58 | On for all since 60 |
| Stripes on the canvas, patches on a boxer's skin and trunks, an orange head (Duo) | 66 to 69 | All four fights with 66 and 67, one of four with 68, the first with 69. Repairs in 68 and 69 were for other faults. With 70 three fights were fine, and 14 minutes with 71 on each of the Duo and the Thor |
| No boxers and no ropes after a rematch | 61 (Duo), 71 (Thor) | Twice. In 71 the log shows both boxers at `nan` from the start of the rematch. Repair in 72, not yet tried. Rematches on the Duo with 62 and 71 were fine |

## Not tested

- Mali, Exynos, MediaTek and Tensor chips, and Snapdragons other than the three above
- DLC, on-screen controls, frame generation, MSAA, and what else has a ° in the [settings guide](../README.md#settings-guide)
- 60 FPS since build 13. More than the 30 FPS limit isn't a goal at the moment
- Fisticuffs Setup on a PC without Ubuntu, or without an earlier build
- Champion Mode to its last fight
- The Thor with the profiler off, the Duo's screen at 120 Hz with it off, and the Thor's at 120 Hz

## How it is measured

- The app writes the frame rate, the load, the clocks and the temperatures to its log every 10 seconds, and the state of the sound every 5.
- **Graphics work** is the time from the first to the last mark on the graphics chip for one picture, measured by the chip itself (since build 30).
- **In the ring** is where a frame has 50 or more render passes; menus have about 30.
- The profiler was on, except on the Sony and on the Duo in builds 61 and 62. [It costs processor time](#what-measuring-costs), so without it the numbers are the same or better.
- The tables come from `python3 tools/log_summary.py --fights <folder with log zips>`. Without `--fights` it shows every 10 seconds of a run.
- One owner, three devices. Fights differ, so differences of a few percent mean nothing.
