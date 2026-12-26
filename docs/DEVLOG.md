# Development log

Every build of this fork: what was wrong, what changed, what the logs showed. Claude writes a
build, the owner plays it on his own devices, and the app's logs come back. Numbers are from those
logs. Unless a row says otherwise: AYN Thor (Adreno 740), Turnip Gen8 V39, all default settings,
a fight in the ring at the 30 FPS limit.

**Words used.** *Pass*: a stretch of drawing into the same picture; starting one is expensive on a
phone's GPU. *Busy*: how much of the time the graphics chip works; at a fixed frame rate, lower
means cooler. *Upload*: copying memory the game wrote to where the GPU can read it.

## Results so far

| Build | FPS | Passes / draws per frame | GPU | CPU | Sound |
|---|---|---|---|---|---|
| 13 (baseline) | 29.9 | 143 / 795 | ~75% busy, ~630 MHz | ~250% of a core, 82 to 93 °C | 28% silence |
| 13, limit 120 | ~42 | 143 / 782 | 99%, 680 MHz | ~315%, 85 °C | 28% silence |
| 13, 1440p | ~16 | 143 / 830 | 99%, 680 MHz | ~270%, 66 °C | 29% silence |
| 14 | 30.0 | 145 / 833 | 78%, 621 MHz | 247%, 71 to 94 °C (sound thread stopped) | no gaps, but no sound either |
| 15 | 29.9 | 91 / 837 | 76%, 629 MHz | 288%, 75 to 82 °C | no gaps |
| 16 | 29.9 | 90 / 833 | 75%, 624 MHz | 279%, 76 to 84 °C | no gaps |
| 17, old game pack | 29.9 | 92 / 843 | 75%, 629 MHz | 281%, 70 to 78 °C | no gaps, less delay |
| 18, new game pack | 29.9 | 91 / 846 | 75%, 624 MHz | 265%, 75 to 89 °C | no gaps |
| 16, Test A | 29.9 | 91 / 835 | 75%, 645 MHz | 276% | no gaps |

The two with other settings are from 10 to 30 seconds in the ring. Menus and scenes outside the ring are lighter:
30 FPS with the GPU at 33 to 53%. `tools/log_summary.py` makes these numbers from a log zip.

## Build 74

- **Build 73 on the Thor: the sound is good again.** 12 minutes in the ring, same settings, fan at 100% in both sessions (owner):

  | Thor | 62, good | 71 | **73** |
  |---|---|---|---|
  | Sound thread on slow cores | 0% | 31% | **1%** |
  | Sound thread | 25% | 42% | **25%** |
  | Longest decode, on average | 0.56 ms | 2.94 ms | **0.51 ms** |
  | Commentary breaks a minute | 4.0 | 18.6 | **3.3** |
  | Load of the app | 224% | 246% | **225%** |
  | FPS | 29.9 | 29.9 | 29.9 |

  - `[FNC-CPU]` shows the repair at work: the sound thread was allowed on cores 0 to 4 and 6, with 5 and 7 asleep, and got 3 to 7. The four busiest threads used core 6 as well this time, which they lacked with 71.
  - The other job threads were on the fast cores, too, nearly all the time, although nothing asks for that. So part of the gain may be Android's. The next sessions will tell.
  - 0 of 1,639 textures wrong, shapes kept in every frame, no boxer at `nan`. The game pack was still that of 62.
- **Making the game pack stopped on the owner's PC** with ``undefined reference to `__atomic_load'``. The wait for a lock (`less-processor-work.patch`, build 38) reads a number in a packed struct, and for that the compiler calls a library that isn't linked on a PC. Nobody saw it, because the SDK's
  tool is only built again when something in it changed, and 72 was the first to do so. The compiler is told now that the number is in line. Checked with the whole build of the tool from nothing, as on a new PC.

## Build 73

- **The sound on the Thor** (owner: "Compare the last 30 logs and figure out the sound problem"). All 122 recorded runs were compared, 88 with a fight. The app and the engine do nothing different for this thread in 62 (good) and 71 (bad). What differs is **the core it runs on**:

  | Thor | On slow cores | Sound thread | Longest decode | Breaks a minute |
  |---|---|---|---|---|
  | 42 | 17% | 30% | 2.2 ms | 3 |
  | 46 to 62, six sessions | 0 to 2% | 25% | 0.55 to 0.63 ms | 2 to 8 |
  | 71 | 31% | 42% | 2.9 ms | 19 |

  In 1,765 stretches of 10 seconds, on a fast core or a slow one: Thor 6 or 26 breaks a minute, Sony 31 or 109, Duo 83 or 500 (only 4 on a slow one; the Duo's number has the sessions at 120 Hz in it). The longer the longest decode, the more breaks: 5 a minute below 0.8 ms, 18 at 3 to 5 ms.
- **Cause 1:** the app keeps four threads on the fast cores (main, render, simulation, graphics), but not the one that decodes the sound. Where that went was up to Android. Now it stays there as well (`sound-on-fast-cores.patch`).
- **Cause 2:** the four got the cores that were awake at that moment, for the whole session. The old logs show `0xf8` (all five), but also `0xd8` and `0xb8`, one short. In 71 all four were on cores 3 to 5 only, so there was less room for the rest. Now all five are asked for (`FramePerformance`).
- **Not known:** why Android left the other threads on the fast cores in all six sessions from 46 to 62. Perhaps the Thor's performance mode, which isn't in the log.
- Tested here: the choice of cores with made-up processors, and the change itself on a computer. In the next Thor log: `[FNC-CPU] the thread that decodes the sound`, Job Thread 4 at about 25%, longest decode below 1 ms.
- Only the app. The game packs of 62 and 72 both work.

## Build 72

- **Build 71 on the Duo:** 14 minutes and a rematch, "It looked great" (owner). 296% of a core; in the same scenes 298 instead of 314% with 70. Shapes kept in every frame, 65 uploads, no missed write, 0 of 1,559 textures wrong. The damaged pictures count as solved.
- **Build 71 on the Thor:** 14 minutes at 29.9 FPS, 14.4 ms of graphics work, so the waiting of 70 costs nothing there. 0 of 2,094 textures wrong.
  - **Open:** 247% of a core instead of 226, and 19 commentary breaks a minute instead of 4. All of it is Job Thread 4, the sound: 42% instead of 24, from the menu on, evenly in all its functions. In a third of the samples it was on the small cores, in the earlier session never.
    The simulation (43%) and the graphics thread (23%) are as before, and on the Duo the sound thread is the same with 62 and 71. The system placed it differently that day; see build 73.
- **No boxers and no ropes after a rematch, for the second time** (Thor, owner, with video). `[FNC-BOXER]`, made for this, shows it: both heads are at `nan` from 02:14:19.8, the moment the old fight's replay files are deleted and the new one is set up.
  So the drawing is fine, and the numbers of the simulation are broken. The same is [reported for FNC Reborn on Windows](https://github.com/whompay/FNCReborn/issues/28): not the device, the driver or this fork.
- **The likely place** is known from zorcerer's repair of fighters that vanished after fouls: the function that builds the rotation from one direction to another (disc `82438450`, title update 2 `8243A210`). It normalizes the cross product and has no
  check for zero. His fused `vnmsubfp` keeps a tiny rest for nearly equal directions, but for exactly equal ones there is none.
- **Same arithmetic, 2 million tries each:** different directions, never broken. Equal ones level with the floor: 480. Equal ones along an axis, or one without a length: always. With the repair: 0 in all of them, and no good result changed. That fits a fault that comes only now and then.
- **Repair** (`zero-length.patch`): the recompiler's `vrsqrtefp` gives the largest finite result for 0 instead of infinity. It covers all functions of the game that normalize this way, not only this one.
- **Not proven:** that this is where the broken number began on the Thor. So `[FNC-NAN]` names the places a broken number reaches, in order (`fnc_nan.cpp`).
- **Needs a new game pack.** Packs of build 62 go on working, without this repair.

## Build 71

- **Build 70 on the Duo:** three fights, "Everything looks good" (owner). `[FNC-PIC]`: 8,227 textures compared inside the graphics chip, **0 wrong, 0 loaded again**. So the check never had to step in, and the waiting (`one-after-another.patch`) is
  what helped. About 4 minutes in the ring in all, 29.8 to 29.9 FPS, load 295 to 321%. Promising, but three fights are not proof.
- **The saving of builds 58 to 66 is back** (`refresh-when-needed.patch`), as the owner asked. It had been taken out for a fault it didn't cause.
- **What else was dropped because of orange heads** (owner: "wasn't there another saving we threw out"), looked through again:
  - *Build 50, textures kept as well:* not worth it. It sent 82 to 106 pieces a frame in the ring, shapes alone 65 to 90. Textures add nothing.
  - *Build 34, a picture has to stay the same for a while before it goes directly:* stays. In the ring 11 to 14 of about 18 pictures go directly anyway, and the rule protects against a real fault.
  - *The pause of 300 frames after the game took memory (52, 58 to 66):* **this one cost something.** In fights on the Duo the saving was on for only 31 to 82% of the time. It is gone.
- **What had to be right for that:** every way the game can change memory without being noticed. `memory-taken-again.patch` (69) closed two, and a new test found two more, both in ReXGlue: memory closed for writing and opened again, and
  memory put away and brought back at the same place. In a test with four threads that write, free, take, close and open memory, up to a quarter of the pages were out of date without these repairs. With them: **0 of 9.6 million**.
  Textures could be hit by the same faults, so they gain, too. A first version of the repair could stop two threads for good; the test showed that, and the order of the locks is right now.
- **In the simulation** the uploads a frame fall from 347 to 109 with memory taken every frame, and from 352 to 80 with memory taken every 20 frames.
- **To be expected on the Duo:** about 4% less load than build 70 in the ring. Less on the Thor.
- **The picture check is lighter:** some textures are loaded again all the time, and each load was compared. After three right results in a row only every 16th load is.
- In the log: `[FNC-WATCH] shapes kept in 300 of 300 frames`, about 80 uploads. "A write was missed" must not appear. If it does, the saving turns itself off.
- The game pack of build 62 stays valid.

## Build 70

- **Build 69 on the Duo: still damaged** (dotted skin, stripes on Mike Tyson's arm and leg, green and black stripes on a cornerman's vest). But its check answers the main question: about 25,000 comparisons, **no**
  difference between the game's memory and what the textures were loaded from. So the game writes the right thing, the engine passes on the right thing, and the damage happens in the graphics chip.
- **What the stripes show:** one row of picture, one empty or foreign row. A texture is unpacked size by size by the same compute shader, and each size gets its own values (push constants). A drawing made here with the row length
  left over from the size before gives the same stripes, on the small versions only: the large one is unpacked first and has nothing before it. The dots on the skin are not reproduced.
- **So most likely** the Adreno 722 with this driver starts a size before its values have arrived, now and then. That fits all that was seen: only on the Duo, only small versions, only sometimes, and no difference from repairs to memory.
- **Workaround** (`one-after-another.patch`): each compute shader waits for the one before.
- **The last word** (`picture-check.patch`): each compressed texture is read back from the graphics chip after loading and compared with the processor's own unpacking. A wrong one is loaded again and named in the log.
  Tested with the engine's own shaders on a software graphics chip: 3,152 sizes of 320 textures, 5.4 million blocks, no false alarm; with a value left over on purpose it reports the damage. The engine as a whole wasn't run here.
- **Wrong before:** 68 and 69 repaired real faults, but not this one. Nor did 34, 51 and 67.
- The game pack of build 62 stays valid.

## Build 69

- **Build 68 on the Duo:** four fights, the second with dotted patches on Mike Tyson's skin, the others clean as far as the owner saw. 29.5 to 29.9 FPS.
- **All damaged fights together** (owner: "Make sure the orange face ones from earlier are in the damaged section"): 33, 50, three with 66, 67, one with 68. The orange faces are the same fault: right from close by, wrong from
  a distance. So it is older than the game pack of 62 (33 and 50 had pack 32), and 34 and 51 had not fixed it. With pack 32 it was 2 of about 30 fights, with pack 62 it is 5 of 9. Why more often now isn't known.
- **Ruled out by the logs:** pictures handed to the game a frame late. While a fight loads about 285 are handed over at once, the same number in good and bad fights.
- **A second fault** in ReXGlue, found by adding to the test what a loading fight does: memory freed and taken again. With 68, of 26,460 textures checked, 17 had a wrong large version and 19 wrong small ones (some both). Two causes. Freeing gave the lock back halfway,
  and the graphics thread could enter the memory as watched at that moment, though nothing protected it. And free memory can't be watched, but could still be read for a texture.
- **Repair** (`memory-taken-again.patch`): the lock is held to the end, and what the graphics chip has of memory just taken counts as old. None of 118,000 after that, with picture copies, `copy_tracker` and file loads in the test as well.
- **A safety net** (`texture-check.patch`): the engine compares the textures in use with the game's memory, up to 512 KB a frame, and loads one again that differs. In a test with secret changes it repaired all; without it
  523 stayed wrong. It takes about 0.06 ms a frame on a PC. It is there because the last three explanations were not the whole story: `[FNC-TEX]` in the next log shows whether writes are still missed.
- **One wrong word to the driver** (`copies-are-writes.patch`): "read" instead of "written" for the copy of a finished picture. By the code of Turnip it should rarely matter on the Duo.
- The game pack of build 62 stays valid.

## Build 68

- **Build 67 didn't help** (owner: "Not fixed"): dotted patches on Mike Tyson's back and shoulder again, the fourth damaged game in a row on the Duo (canvas, skin and trunks, orange head, skin). Its graphics
  engine is build 54's, byte for byte, and build 48's patches. So build 60's saving wasn't the cause, or not the only one. Nor was the clean-up of 62: the good fight of December 25 had the same app and
  the same game pack file.
- **What the pictures say:** only the small versions of a texture are wrong, those for a distance. The canvas goes black at one fixed distance. The sharp triangles on the skin are where the graphics chip changes from one version to another.
  So the engine had kept what was in that memory before.
- **The fault** is in ReXGlue's texture cache, not in our patches. A texture was copied from the game's memory and entered as watched after that. The first write to a protected page ends the protection of
  up to 256 KB around it. If that happened between the two, the texture stayed old, and with the protection gone no later write was noticed either. While a fight loads, several threads write at once.
- **Repair** (`watch-before-load.patch`): entered first, copied then. A write in between has the texture loaded again by the next draw. A load that fails takes the entry back. Which versions are old is also
  read together with marking them as current; before, a change to the small ones could be ticked off while only the big one was loaded.
- **Tested here** with ReXGlue's own memory and texture code, plain memory for the graphics chip, and four threads writing to 60 textures. Counted: textures still wrong after the writing had stopped.
  Before, of 12,540 textures checked: 691 with wrong small versions, 517 with a wrong large one (some with both). With several threads on the same pages, of 17,460: 1,061 and 795. After: none of 135,420. Every tenth load made to fail: none of 11,280.
- **Not proven:** that this is what happened on the Duo. The test shows that the fault exists and does this kind of damage, not how often in the game.
- Looked at and left alone: the recovery step in `Memory::AccessViolationCallback` makes a page writable after giving the lock back. In theory a watch can be lost there; no test showed it.
- The game pack of build 62 stays valid.

## Build 67

- **Two damaged pictures on the Duo in build 66,** in two games in a row (owner, with screenshots): the ring's canvas was striped from some distance on, and after a restart Mike Tyson's skin had
  dotted patches with sharp edges, and the other boxer's trunks some, too. "I have never seen either of these problems before."
- **What it isn't:** the logo or the clean-up of 62. `librexgpu-xenos.so` is the same file, byte for byte, in the released builds 60, 61, 62, 65 and 66. The new game pack only writes more to the log.
- **What is left:** `refresh-when-needed.patch` (58, always on since 60), the only difference between the graphics engine of 54 and of 66. It kept shapes between frames instead of looking through all
  of them. In both games it was at work, off and on, before the pictures were taken. The way from it to the damage isn't found: no `[FNC-WATCH]` line about a missed write, and for textures nothing should have changed.
- **So it is out.** (Build 68: it wasn't the cause.) The patches are those of 54 and 56 again. It costs the 4% (Duo) and 1 to 3% (Thor) that it saved. The missing boxers after a rematch (61) came in its time, too.
- If a picture is damaged in 67 as well: a write between a texture's upload and the start of its watch is missed (`CommitPreparedTextureLoad` in ReXGlue's texture cache, not ours).

## Build 66

- **The logo is amber on dark again,** as in build 63, with the solid dots of build 65 (owner, of the white one on purple: "I don't like that. Let's go back to this one"). Everywhere: icon, home screen,
  README, Fisticuffs Setup's taskbar icon.

## Build 65

- **The logo's dots are solid** (owner: "make sure to dots are completely filled in and solid"): flat white, no shine, no glow. He chose white over `#161A1D`, which was hard to see on the purple as a small icon.
- Builds 63 and 64 were stopped before they were published.

## Build 64

- **The logo in white bulbs on purple** (`#5A3C6E`). The owner saw the icon for themed launchers in a check picture and chose it: "use this version", "update the logo everywhere".
- Fisticuffs Setup shows it in the taskbar. It draws it from its own glove; there is no picture in the file.

## Build 63

- **A new logo** (owner: "make it the new logo, and dont fill in the gap"): the glove of Fisticuffs Setup's right corner, 18 by 24 bulbs, in the amber of the old one. The bulb missing at the top right of the
  cuff is meant to be missing. `tools/logo/logo.png` is the source; `make_logo.py` makes the icon, the home screen's picture and the README's badge from it.
- Nothing else changed: the game pack of build 62 stays valid.

## Fisticuffs Setup

- **An installer for Windows** (December 26; owner: "were gonna need one of these", with a guide from the Sunflower Seeds project; written new here, as that one is GPL). The owner chose
  "fight night" of two looks: the two files are the corners, the steps are six rounds. No new build: the app and the game pack are the same.
- **The owner's ideas:** one folder with everything for the device, the drivers too; a question whether the disc image is copied, moved or left out; and the gloves that fill
  with light from the bottom up.
- **Found by the test on Windows:** the part that moves the disc image went on after an error. To another drive that could have deleted the original without a copy. It stops
  at the first error now, and the test holds the file in use, and takes the target away, to see that the original stays.
- **The first run on the owner's PC** (Ubuntu and earlier builds were there): "it worked... but looks like the folder doesn't contain the iso". As the game was known, it didn't ask about the disc
  image. Now it asks whenever the folder has none, and the finished window says so and can add it.
- **Open:** a first time from nothing, with the installation of Ubuntu.

## Build 62

The last build that is planned. The app and the game pack are both new, but either works with the other's previous version (same `abi`).

- **Game pack:**
  - `[FNC-BOXER]`, about every ten seconds of a fight: where both heads are, and how often a boxer had no usable position (`player_camera.cpp`). For the rematch without boxers and ropes, which happened once.
    It explains, it doesn't repair.
  - `fnc_perf_log.cpp` asks once whether it may read the graphics chip's load. The Duo refuses, and Android wrote a line to its log for every try.
  - The profiler's thread and the performance log's have names of their own. The profiler's was `SDLThread`, and was taken for the app's main thread for days.
- **App:** `DeviceStats` asks once, too. The surface's request for 60 Hz (build 59) is gone, the window's stays, and so does `screen.log`.
- **Engine:** `quiet-controller.patch` (build 60) is out: it changed no number. The rest is as in build 61.
- **Result on the Duo:** the pack builds with the cleaned-up `build.sh` and works. 29.9 FPS for 8 minutes, 6 commentary breaks a minute, 300% of a core. That is 20% more than the fight before with the old pack, all of it
  in the game's own threads, but within what they did with the old one. Refusals for `gpu_busy_percentage`: 3 at the start, before some 290 a minute. `[FNC-BOXER]` has both heads all through the fight.
- **How `[FNC-BOXER]` looks when all is well:** in menus and while loading "1200 times without a usable position, last (0 0 0), height 4", with no heads. That is the empty place holder. In a fight two heads within about 10 feet
  of the middle and 4 to 5.5 high, and no such note.
- **Result on the Sony, with the old game pack (32):** 29.9 FPS for 15 minutes in the ring, lowest 29.3, 4 commentary breaks a minute, no errors. So the app works with old packs, as meant.
  The phone lowered its fast cores from 2.8 to 1.2 GHz as it warmed up, and the load rose from 212 to 310%; the frame rate didn't fall ([TESTS.md](TESTS.md#heat)).
- **The Sony again, with the new pack,** four minutes after that session: 29.9 FPS for 13 minutes, then drops to 13 to 25 whenever the phone slowed its small cores too. Heat, not the pack: same load at the same clocks.
  Both heads in the log all through the fight.
- **Result on the Thor, new pack, profiler still on:** 29.9 FPS for 11 minutes and never below, 14.6 ms of graphics work, 224% of a core, 4 commentary breaks a minute, no errors, full clocks throughout.
  The same as builds 49 and 60 within the usual spread. So build 62 and its pack work on all three devices.

## Build 61

- **No logs by themselves any more** (owner: "to avoid getting flagged by GitHub, don't have the app automatically send logs"). They go out only with "Send logs": the newest run and all that weren't
  sent yet, where the button used to send every run each time. The code that waited for a game's log to be complete is gone.

## Build 60

- **Test A is on for all, B and the button are gone** (`refresh-when-needed.patch` stays, `wake-one.patch` and `processor-test.patch` are out). The Duo needed 4% less, the Thor 1 to 3%, no missed
  write on either, and the heads were fine on the Duo (owner). [The tables](TESTS.md#the-processor-test).
- **The controller doesn't wake the main thread any more** (`quiet-controller.patch`). Owner: "if it's wasted work, then it should be fixed whether it's 120hz or 60hz". Each time the game asked for the
  controller's state, the engine had the main thread run SDL's whole look for news (`SDL_PumpEvents`). On Android buttons and sticks arrive by themselves (`Android_OnPadDown`, `Android_OnJoy`), so it now
  looks four times a second, for new pads and rumble. The touch controls and pads that SDL reads over USB still need each look and get it.
- **Result on the Duo:** `SDLThread` is at 10 to 11% at 60 Hz, as before. **It is the profiler's own thread,** which has the name of the thread that started it: it reads the state of seven threads 250 times
  a second (`fnc_profiler_posix.cpp`), sleeps in `sleep_for` in its samples, and isn't there on the Sony, where the profiler was off. So `quiet-controller.patch` has no measured use.
- **60 Hz by itself is impossible on the Duo:** `min_refresh_rate` and `peak_refresh_rate` are both 120, and neither the window nor the surface got it changed. 402 commentary breaks a minute before
  the owner switched, 30 after.
- What was to look for: `SDLThread` in the `[FNC-PERF]` line. In the ring it was 8 to 15% on the Duo at 60 Hz, 12 to 25% at 120 Hz and 6 to 7% on the Thor. If it hasn't fallen, that wasn't the cause.

## Build 59

- **60 Hz, second try.** With 120 Hz set in Android, the Duo ignored build 57's request: `screen.log` says "Asked for: 60 Hz", "Now 120 Hz" and nothing after that; 29.35 FPS, 29.2 ms and 814
  breaks of the commentary in 1:40 of a fight. Android may take the window's wish (`preferredDisplayModeId`) as met when 120 is a multiple of it.
- `ScreenRate` now looks after two seconds. If nothing has changed, it takes the window's wish back and asks with the game's surface (`Surface.setFrameRate`, also when it isn't seamless).
  `screen.log` has every step, and Android's own limits (`min_refresh_rate`, `peak_refresh_rate`) where an app may read them.
- Looked for and not found: pictures drawn more often than the game makes them. They are not, at any refresh rate, so nothing can be saved there.
- To look for on the Duo with 120 Hz set in Android: does `screen.log` end with "Now 60 Hz"? If it says "Android keeps 120 Hz", the app can't do it, and the setting has to be made by hand.

## Build 58

- **The processor test** (owner: "build them in as a toggle or a test, so I can test them one by one back to back"). Back, then "Processor test": Off, A, B, A + B. It works at once, in the
  same fight (`GameActivity.nativeSetSaving`, `processor-test.patch`), and is off at every start. The stats box shows it as TEST, the log as `[FNC-TEST] processor test: 0` to `3`.
- **A, memory** (`refresh-when-needed.patch`): build 50's saving, but only for shapes. Textures are looked through every frame as before, because of build 50's orange head. Starts to work 300 frames
  after the game last took graphics memory, so give it 10 seconds. Tested with the engine's own code against random writes: 500,000 requests, none outdated, 45% fewer pages uploaded.
- **B, threads** (`wake-one.patch`): build 55's. Tested while being switched 20,000 times a second: 150,000 jobs and as many events, none lost.
- **Result on the Duo** (December 25, one session, 60 Hz): A takes 4% off the load, B nothing. [The table](TESTS.md#the-processor-test). Left: the Thor, and the heads near and far with A.

## Build 57

- **60 Hz while the game is open** (owner: "yeah do that"), because the Duo was slow with its screen at 120 Hz. `ScreenRate` picks the screen's own mode with 60 Hz and the same
  resolution (`preferredDisplayModeId`); Android goes back to the user's setting when the game is closed or in the background. For a limit of 40 or 120 FPS it asks for 120 Hz, for 50 for nothing,
  and with frame generation for the generated rate, as before.
- **The refresh rate is in the log:** `runs/<run>/screen.log` says what the screen can do, what was asked for, and the real rate at the start and after every change.
- Nothing else changed. To look for: does `screen.log` say 60 Hz on the Duo with 120 Hz set in Android, is `SDLThread` at about 11% in the ring, and does the Thor need less.

## Build 56

- **Build 54's code, exactly** (owner: "just give me exactly what we had in build 54. That seems to be the sweet spot"). `wake-one.patch` is out; only the build number differs.
- **Result, Duo, two sessions, 20 minutes in the ring: the cause of the slow spells is found.** Slow and crackling at first, then clean from one moment to the next: 29.9 FPS, 26 ms, 8 breaks a
  minute. The owner: "I think it runs better on one over the other", 60 Hz or 120 Hz, and he had switched to 60 at that time. No build made the Duo slow; the screen at 120 Hz did
  ([TESTS.md](TESTS.md#the-duos-slow-spells)).
- **After it, without a new build of the app** (owner: clean code, a very detailed install guide, all test results): `docs/INSTALL.md` and `docs/TESTS.md` are new, and
  `tools/log_summary.py --fights` makes the tables from the log zips.
- **A new user could not build the game pack:** since build 31 the build wanted the recompiled code of a pack from before title update 2, which only the owner's PC has. The two addresses
  it looked for are known from his logs and are in `fnc_hooks.cpp` now; the search (`find_moved`) is gone. Same pack ids, so the packs in use stay valid. Not yet built or tried on a device.

## Build 55

- **The graphics thread on the fastest core: not built, the logs answer it.** In build 54's fight on the Duo the thread was on the fastest core in 24 of 60 samples:
  29.92 FPS, and 29.92 in the others. It needs 38% of a core on either kind.
- **SDK `b20cd66` (descriptors used again) and `1a8d419` (locks handed over): not moved here.** Descriptors hardly show in the graphics thread's profile, and the game's threads
  almost never wait for a lock (138 of some 60,000 samples).
- **What does show:** 37% of the four job threads' time goes to the system's sleep and wake calls, about half a core together. They wait for events and jobs, and the SDK woke
  **every** waiting thread for each one, then once more when one of them took it. New: `wake-one.patch` wakes one. An event that stays set still wakes all.
- **Test** (two cores, the engine's own code): queue with five helpers 57 to 23 us of processor time per job, event 58 to 24 us, sleeps per job 6.4 to 2.0. With one helper no
  difference. 200,000 jobs with single, alertable, short and several-at-once waits: none lost.
- **To look for in the log:** the share of `syscall` in the job threads (37%), the app's load (Duo 304%, Thor 221 to 228%), the breaks in the commentary.

- **Result, Duo, under 2 minutes in the ring: slow, and taken out.** 28.9 FPS, lowest 26.4, 29.7 ms of graphics work, 1121 breaks in the commentary, app load 323%.
- **But these are the signs of builds 50 to 52, and of build 41 on December 23** (26.7 FPS, 34.2 ms, about 775 breaks a minute), 28 minutes before a clean fight with build 42. Build 52's engine
  was build 48's plus a log line. So the state seems to come and go on the Duo; whether a build sets it off is not proven.
- **What goes with it in every fight since build 41:** Android's own thread in our app (`SDLActivity`) needs 3.4 to 5.7% of a core in the slow fights and 1.1 to 2.0% in the clean ones (one short
  clean fight had 3.5%). It runs once per refresh of the screen, so the screen may refresh faster then. The refresh rate isn't in the log. Ruled out: other apps' activity (as many system messages
  in both), clocks, heat, settings, driver.

## Build 54

- **Updates from the owner's PC, and logs to it** (owner: "let's just auto update from my PC then"; his GitHub account was suspended right after build 53 was pushed).
  `bash scripts/build.sh app` builds and signs the app, puts it in `Downloads\App updates\fisticuffs` and opens a window that shares it (`tools/home-share.ps1`).
  The app asks on the Wi-Fi whether a PC has an update (`PcShare`) and looks on GitHub only when none answers. No address to type, no account.
  One port, 28654, open for the own network only and only while the window is open.
- **Logs** go to `Downloads\App updates\fisticuffs\logs` while the window is open; otherwise to GitHub if there is a key. What wasn't sent goes the next time the app opens.
- One window for all of the owner's apps: every project has its folder and carries the same `home-share.ps1`. Tested here with the app's own class against the script's C# part
  (30 MB there, 3 MB back, wrong names refused).
- **Result:** the owner's PC built the app in under 3 minutes, and the Duo's logs arrived there over his Wi-Fi. The Duo's first run was only the menus.
  Not seen yet: an update over Wi-Fi. GitHub cleared the account the same day; this build is released there, too.
- **The Duo is fast again** (December 25, a fight of 10 minutes in the ring): 29.9 FPS, lowest 29.6, 24.5 ms of graphics work a frame (the least of any build there), app load 304%, 72 °C on average,
  182 breaks in the commentary (build 52: 2662 in 7 minutes; build 49: 125 in 11). 70 of the 182 are at the start of the fight and at its very end.
- **Why it was slow is not proven.** Build 52 had the same engine plus `[FNC-CORES]`, a line every 300 frames, and builds 50 and 51 were slow without having all of that in common. Either one of the
  leftovers did it, or something on the Duo that has ended since. They stay out: none of them made the game faster.
- **The memory saving of build 50 stays out, too.** It took the Thor from 226 to 221%, and the Duo needs less today without it (304%) than it did with it (316%). Not worth a second risk of wrong textures.
- The engine and everything that runs during a fight are build 48's, as in build 53, which was never tried: the test of build 53 below is done with this build.

## Build 53

- **Build 48's code, exactly** (owner: "take me back to build 48 then, and we can work from there"). The app, the patches, the scripts and the project files are
  the same as in commit `8f065a7`, from which build 48 was released; only the build number differs, so that the updater offers it. Out:
  `core-wait.patch` with its `[FNC-CORES]` line, and build 52's two small changes in the app (the stats box's question for the graphics load, the clean-up of the settings file).
- **Why:** build 48 ran at 29.9 FPS on the Duo with 34 breaks in the commentary. Fast again: one of those leftovers is the cause, and they come back one at a time.
  Still slow: the code isn't what changed, and the next build measures the whole processor instead of only the app. The owner says that nothing was changed on the Duo.

## Build 52

- **The memory experiment of builds 49 to 51 is out** (`refresh-when-needed.patch`, the Memory test and its setting). The engine is build 48's again, plus the
  `[FNC-CORES]` line. A left over `clear_memory_page_state` is taken out of the settings file, because without the experiment's safeguards it could damage textures.
- **What build 51 showed on the Duo** (two short fights; owner: the head is right, "the performance has really suffered"): test off 29.2 FPS, lowest 28.5 in the lines looked at, 29 to 30 ms,
  commentary breaks 127 to 172 in 5 s; test on 29.1 FPS, 26 to 52 breaks. With the test off, memory is handled as in build 49 (380 uploads a frame, all refreshed each frame), which had
  29.9 FPS and next to no breaks half an hour earlier. So **the slowdown and the crackle are not explained by the experiment**, though they came at the same time.
- **The careful test did nothing:** in the ring it fell back to the old way in 242 to 300 of 300 frames.
- **`[FNC-CORES]` on the Duo:** 41 to 73% in the menus, 680 to 840% in the ring, all threads together; the idle ones wait as much as the busy ones, 40 to 60% of the time. The app
  itself uses 3.1 to 3.3 cores, as always, on the five faster ones. No line from a good session yet to compare with. The Thor was fine with build 50.
- **The orange head** came with build 50 only and is gone with its change off. The exact cause stays open.
- The stats box no longer asks for the graphics load where Android refuses it. On the Duo that was twice a second, each time with a line in the system log.
- **Build 52 on a third device**, a Sony Xperia 1 V phone (XQ-DQ62, Snapdragon 8 Gen 2 as in the Thor, Turnip Gen8 V39), 11 minutes in the ring: 29.9 FPS, lowest 28.2, no errors. Commentary: 17 breaks in all. App load
  228% of a core at the start and 285% at the end, because the phone lowers the limit of its fast cores from 2.7 to 1.9 GHz (71 to 66 °C).
- **First `[FNC-CORES]` to compare with:** 85% on average in the ring, at most 111%. The Duo had 680 to 840% in build 51. So this much waiting isn't normal for the app, though the Duo's chip is slower.

- **Build 52 on the Duo**, about 7 minutes: **still slow.** 29.0 FPS in the ring, lowest 20.7, 29.8 ms, 2662 breaks in the commentary, `[FNC-CORES]` 645 to 774%. App load 321%, as in
  good sessions; 79 to 84 °C, clocks at their maximum. In the menus the waiting is 56 to 86%, it jumps when the fight starts. The owner's Table Tennis port ran at its usual
  speed on the same Duo at 06:56 that morning, so "the device is at fault" is too simple.

## Build 51

- **Back to the old way by default.** With build 50, after a restart of the Duo: an **orange head** (owner, with screenshots; all of it from a distance, only the
  edges from close by, so the small versions of the skin's texture, as before build 34), and the commentary crackled again: 535 breaks in 14 windows of the ring.
  So both came with build 50, and it wasn't another app. No missed write was found by the safeguard.
- **Causes not known yet.** Suspects for the head: `watch-ahead.patch`, which only began to work in build 50 (a texture filled by a direct copy could miss the
  game's next write to a page that was only watched ahead), or the refresh left out while the game builds its faces. For the crackle, one idea is out: the graphics
  thread shares the fastest core with the simulation more often (39 to 22%), but the breaks are as many when it doesn't.
- **`watch-ahead.patch` is gone:** it brought nothing.
- **Memory test** (Advanced, Diagnostics; off): build 50's way, but only from 300 frames after the game last took or freed graphics memory. So loading is as in
  build 49. Tested as before: 1.2 million requests, none outdated.
- **New in the log:** `[FNC-CORES]`, which threads had to wait for a free core.

## Build 50

- **Memory is only looked through again when needed** (`refresh-when-needed.patch`). After every frame the engine forgot which memory the graphics
  chip has a copy of (`clear_memory_page_state`, on in ReXGlue, off in Xenia Canary). So every frame it went through all that is drawn, about 420 pieces,
  and compared them, though most hadn't changed. Build 49's log showed it.
- **What others saw with it off:** a port of Gears of War 2 twice the frame rate; one of Mirror's Edge 45% more, but black objects. Known cause: memory that is taken
  anew isn't watched yet. So here everything is still forgotten after the game took or freed graphics memory, and only then.
- **Safeguard:** 32 pages a frame are compared with what was uploaded. If a write was missed, the log says so and the old way comes back for good.
- Tested with the engine's own memory code, writes, memory taken and freed, and files read in between: 1.2 million requests, none outdated; 350 uploads a frame
  become 65, or 80 with memory taken every 100 frames. A write hidden on purpose was found.
- In the log: `[FNC-WATCH]` with how many frames were refreshed.
- **On both devices it works** (in the ring, 13 and 6 minutes): about 415 pieces a frame became 92, nearly no frame needs the full refresh, no write was missed.
  The graphics thread on the Duo went from 41 to **32% of a core**; comparing memory (`memcmp`) went from 9 to 1% of its time on the Thor. App load: Thor 226 to 221%, Duo
  329 to 316%. 29.9 and 29.8 FPS.
- **Open:** in that session the Duo's commentary broke off 1423 times (125 in the longer fight before), lowest 28.2 FPS. Threads this change doesn't touch waited for a core more often too, and
  `sched_yield` rose in all of them, as if another app was busy; the fight began right after the update was installed. The Thor's sound was fine (81, before 60). The second fight, after a restart, had it too: see build 51.

## Build 49

- **Memory is watched in larger steps** (`watch-ahead.patch`). A write by the game makes a block of 256 KB out of date and ends the watch for all
  of it. Draws ask for the block piece by piece, and each piece was watched again on its own (`mprotect`, 8% of the graphics thread on the Duo).
  Now the first piece brings back the watch for every page that had it.
- **If the game writes there before the pages are used**, nothing becomes out of date, as nobody uses them yet; it only costs the access violation. The
  block is then left alone for 4 rounds, twice as many each time, up to 128.
- Simulated here, per frame: written, then drawn: 128 steps to 8. Written while drawn: the steps stay the same, violations 8 to 9.6. No write missed,
  also in random order with the graphics chip writing too.
- In the log: `[FNC-WATCH]`. Compare `mprotect` in the graphics thread's profile, 8% on the Duo and 5% on the Thor in build 48.
- **On the Duo it did nothing** (11 minutes in the ring): 0.2 of 420 pieces a frame were watched already, `mprotect` still 8%, 29.9 FPS, 26.2 ms. The
  engine forgot after every frame what was in sync, so there was nothing to bring back. See build 50.
- **On the Thor the same** (14 minutes in the ring): 0 to 0.1 of about 415 pieces, 29.9 FPS and never below, 14.6 ms, app load 226% (228% in build 48).

## Build 48

- **Where the Duo's 3.3 cores go** (profile in the ring): simulation 60% of a core, graphics thread 42%, four job threads 37 to 38% each,
  render thread 28%. The job threads and the simulation spend 29 to 38% of that in the system's wait and wake call.
- **A lock of its own for the table of objects** (`table-lock.patch`). Every wait, and every event that is set, made or closed, looked its object up under
  the engine's global lock. The graphics thread holds that lock while it protects memory, so the others went to sleep for it and had to be woken.
  In the simulation, making and closing events alone was over 15% of its time, nearly all of it waiting for this lock.
- Tested here, four threads beside one that holds the global lock: no wrong or lost object, 326 to 160 ms of processor time (mean of two runs);
  the thread checker finds nothing.
- **On the devices** (in the ring, against build 46): the Duo's app load went from 329 to **313% of a core**, at 29.9 FPS and 26.2 ms. The simulation spends 11% of
  its time in the wait and wake call instead of 29%. The next log took that back: 329% with build 49, over 11 minutes instead of 3, so the fight made the difference. On the Thor that share fell from 22 to 8%,
  but its load stayed at 228%. No errors, no crash.

## Build 47

- **One switch is enough:** `noearlypreamble`. The owner tried A to D on the Duo: "a was the best one". In the ring, all at 29.9 FPS: A 26.6 ms,
  C (`nopreamble`) 27.2, D (`nouboopt`) 26.4, B wasn't played that far; all three together 28.2, none (build 42) 26.6. So A costs nothing.
  The driver runs the first part of a shader, where constants are worked out, ahead of the rest; a number from there got lost.
- **Only on the Adreno 722**, by itself. The row under Diagnostics is gone.
- **The owner's rule for all changes:** what helps the Duo but hurts the Thor goes on the Duo only; what helps or doesn't hurt is the default. So
  far nothing hurts the Thor: 24.1 ms per picture in build 30, 14.6 in build 42, always 30 FPS.

- **The Thor with build 46** (12 minutes, Turnip Gen8 V39), against build 42 in the ring: 29.9 FPS and never below, 14.5 ms (14.6), and **the whole app uses 2.3
  cores instead of 2.6**. The processor was 5 °C cooler, the graphics chip 7 °C, but the room isn't known. On the Duo the app's load is the same,
  3.3 cores. So builds 43 to 46 hurt neither and helped the Thor.

## Build 46

- **The red lights test** (Duo, Turnip Duo v5.1): red gone in tests 1, 2 and 3, still there in 4. The speed as a fight starts: test 1 14 to 18 FPS and
  47 ms, **test 2 28 to 29 FPS and 29 ms**, test 3 21 FPS and 40 ms. The owner also found test 2 the smoothest. So the driver's
  shader translation loses the number. Test 2 changes how constants get into a shader, test 3 how carefully instructions wait for each other;
  that both cure it hints at a value that is used before it has arrived.
- **On by itself on the Adreno 722:** the switches of test 2 (`nopreamble`, `nouboopt`, `nodescprefetch` in `IR3_SHADER_DEBUG`). **In the ring** they cost
  1.6 ms: a full match with build 45 and test 2, 12 minutes, had 29.9 FPS (lowest 28.5) and 28.2 ms, against 26.6 ms in build 42. The owner:
  "looked good all the way to the end", and test 2 was the smoothest and "most accurate too". *Red lights fix* under Advanced > Diagnostics narrows it down: A `noearlypreamble`, B `nodescprefetch`,
  C `nopreamble`, D `nouboopt`. Other chips get no switches.
- Each set of switches has a shader cache of its own, because the driver would go on using the shaders it has.

- **Builds 43 to 45 against 42 in the ring, Duo:** no gain for the processor to be seen. The game's busiest thread 62% instead of 61%, the drawing thread
  43% instead of 42%. The search for a free handle was gone from its profile, but the thread is as busy as before.
- **Commentary:** mostly 0 breaks in 5 seconds, at most 22 once.

## Build 45

- **Several drivers**, asked for by the owner. Each package has its own folder in `gpu_drivers`, and `GpuDriver.use` picks one. The list opens from
  **Driver** on the home screen and under Advanced: tap to switch, add a .zip, or delete. The driver of an older build is
  taken over and stays in use; the same package again replaces itself. Tested here with made-up packages.
- **The build number on the home screen**, next to the title. Tapping it checks for updates; the update button appears right above.
- The owner on the red flares: the red discs and beams before the fight "have also been there since the begining".

## Build 44

- **Turnip rendering on direct (sysmem), Duo v5.1:** "Stil red", already in the tale of the tape before the fight. So it isn't the drawing
  in tiles. In one picture the discs of the flares are red, a second later their beams.
- **Enlarged**, green and blue shade as they should across every piece, and only red is wrong: full in the red pieces, missing in the teal
  ones. So one number in the shader is garbage, and another one in every piece, or tile. Our translated shaders start
  with all registers at zero, so it probably gets lost in the driver or the chip. The Adreno 722 counts as first generation
  of its family in Mesa, the Thor's 740 as second.
- **Red lights test** (Advanced > Diagnostics). Turns off steps of the Turnip driver by its own switches, with a shader cache for each test:
  1 all of the following; 2 how constants get into a shader (`nopreamble`, `nouboopt`, `nodescprefetch`); 3 how it orders and
  packs instructions (`fullsync`, `fullnop`, `expandrpt`, `noaliastex`); 4 how it draws (`syncdraw`, `flushall`, `nolrz`, `noubwc`).
  Comes out again once we know.

## Build 43

- **Build 42 confirmed** by the owner: "Blue was gone. Sounds is better."
- **Only the textures in use are checked again** (`textures-in-use.patch`). When one texture changed, all bindings were dropped
  and looked up again. From the SDK's v0.15 (`510311a`), with one addition: if a texture changes from the short way of copying
  to the one through memory, red and blue in its view change too, and every binding gets the new view.
- **A free handle at once** (`free-handles.patch`). The search passed all taken handles each time, 3 to 5% of the game's busiest
  thread on the Duo. Simulated with 300,000 steps: the same handles, 9 times fewer places looked at.
- **Out:** `strip-count.patch`, the count that led to drawing the scene once.
- **Open: red light flares on the Duo.** Gold in a console recording, and not red on the Thor. The owner remembers them red
  for a while, so it is probably older than the latest builds. Next test: the Duo with Turnip Gen8 V39 instead of Duo v5.1.
  - **Result:** red with V39 as well, and V39 "has several other graphical issues" there (owner), so it is not one driver alone.
  - **What the screenshots show:** the red isn't the flare's color. It is an even red band over one of its two beams, and it is cut
    off at rows 240 and 480 and columns 448 and 896 of 1280x720: the chip's tiles of 448x240. Where a tile is right, the beam is a faint teal.
    So this comes with drawing in tiles. Next test: Turnip rendering on direct (sysmem), no slower on the Duo in build 37.
- **Build 43 on the Duo**, nearly 10 minutes with Turnip Gen8 V39 on automatic: 28 to 30 FPS in the ring, about 29.5 ms of graphics work. Build 42
  with Duo v5.1 had 26.5 ms, so V39 is slower there too. The search for a free handle shows up in 1 of 140 profile lines of the busiest thread. Whether the processor
  does less can't be told, because the driver changed as well. The commentary broke off up to 29 times in 5 seconds, mostly 0 to 6.

## Build 42

- **Results.** From the logs of both devices.
  - **The Duo reaches 30 FPS in the ring**: 29.6 to 30.1 after the first seconds, with 25.3 to 27.8 ms of graphics work
    (about 26.5 FPS and 33.9 ms in build 41). At the start of the fight 28.4 FPS at the lowest.
  - **Thor:** 30 FPS and about 14.5 ms (15.4 in build 41).
  - **All strips go the same way**: in the ring 14 pictures directly and 4 through memory, as before build 41. At the start of
    the fight all three color strips take the way through memory together, then all three the short one.
  - **Commentary on the Duo:** 0 to 4 breaks in 5 seconds instead of 13 to 154. The holes left are single blocks of 256
    samples, 5 ms. Two things changed at once, the thread's priority and the frame rate, so which of them did it is open.

- **Results of build 41.** The owner: "Top 3rd is blue", with screenshots from both devices.
  - **The scene is drawn once now**, from the menus on: about 510 draws per frame in the ring instead of 800. **Thor: 15.4 ms of
    graphics work instead of 19.1.** Duo: 33.9 ms instead of 33.3, no gain, because the blue strip took the slow way
    through memory, in color and in depth.
  - **The start of a fight** on the Duo: 27.8 FPS in the first ten seconds instead of 20.
  - **The blue third** is a mistake of build 41. Two ways of copying leave red and blue in different order, and the first strip
    went another way than the other two. When the scene began to be drawn once, strips two and three started from other
    rows and so counted as new pictures, but the first did not.
  - **Commentary:** no gap and nothing cut off at our end, but the new counter found it breaking off 13 to 154 times in 5
    seconds on the Duo, and hardly ever on the Thor. In the menus never, on either. It follows the frame rate only loosely
    (correlation -0.49). So waiting for the decoder (build 41) was not the answer, or not all of it.
- **All strips go the same way** (`strips-together.patch`), and a strip stays the same picture whether it is drawn alone or
  with the scene. One wrong frame no longer keeps a picture off the short way for good. Simulated with 400 frames: all direct
  from frame 11 on; with strips that change now and then, never two orders for longer than a frame.
- **The thread that decodes the sounds goes first** (`sound-first.patch`), like those that mix them. On the console the game
  sets that itself; the engine ignores it. The log now also has the length of the holes, whether the decoder had
  nothing to work on, and which of the game's threads ask for a priority.

## Build 41

- **Results of build 40.** The owner: the Thor "sounds fine, and runs fine". On the Duo the sound "is still pretty bad"; with
  the 21 ms buffer the hits were better, "but things like the commentary are crackly", and "the first 2 seconds of gameplay
  are pretty rough".
  - **Clears:** the faster way now works in fights. 11 clears per frame instead of 2, 24 moves between targets instead of 53,
    59 passes instead of 88 to 93. **Duo 27.5 FPS and 33.3 ms** (24.9 and 36.3 in build 39). Thor 30 FPS and 19.1 ms (19.8).
  - **The scene once never started**, on either device. Reason in the log: "copies that clear". It counted as a surprise when
    a copy of a strip clears what it copied, and the game does that in every frame.
  - **The rough start** is something else. In the first eight seconds the Duo ran at 20 FPS, because every change of scene
    started the 150 frames over in which the app watches whether the game reads a picture itself. Until then every picture
    takes the long way through memory.
  - **Sound on the Duo:** with 11 ms 30 gaps in 4.5 minutes, 24 of them after the start. With 21 ms none after the start,
    and nothing cut off. So the crackle in the commentary is already in what the game hands over.
- **The scene once, with copies that clear** (`scene-once.patch`). A copy tells the target its first row instead of getting a
  moved address, so the clear lands in the same rows. It starts after 10 steady frames instead of 60; after a surprise it
  waits twice as long each time. New check: something has to clear the first strip. If it stays off, the log now lists every
  reason and the order of a frame's draws and copies. Simulated: on after 11 frames, 0 wrong rows in 300 frames.
- **Quick copies** (`quick-copies.patch`). 9 frames of watching instead of 150 for pictures 640 or 1280 pixels wide. Skin
  and clothes, for which the watching was made, are never that wide.
- **Whole voices** (`whole-voices.patch`). If the decoder's own thread was busy with a sound, the game's thread went on as if
  it was finished. In a test here with two threads that happened in 17% of 100,000 tries, and never with the change. That
  this is what crackled is likely, not proven: `audio stats` now counts how often the commentary breaks off.
- **The sound queue grows** by one frame of 5 ms after a gap, up to four. Only a device that has gaps gets more delay.

## Build 40

- **Results of builds 38 and 39.** The owner: "Build looks fine. I think it sounds better".
  - **Sound:** no sample cut off on either device; the loudest moment was 0.90 of full scale. Sound was still late now and
    then: 11 gaps of 5 ms on the Thor and 17 on the Retroid Pocket Duo after the start, each run about 3 minutes. They fade now.
  - **Speed:** Thor 30 FPS, 19.8 ms of graphics time per picture (20.4 in build 37). Duo 24.9 FPS and 36.3 ms (24.7 and 37.4).
    The whole app's processor load is about the same, although the waiting itself costs less.
  - **Clears:** only 2 of the converted kind per frame in the ring, and 54 moves instead of 59. The 16x16 draw has the same
    width as the scene's clears, so it still kept those out.
  - **The scene is drawn three times.** The profiler counted 740 to 806 draws per frame in the ring; 260 to 290 of them came
    before in another strip, at the same place. The game asks the console where each draw is, 130 to 140 times a frame, to
    leave it out of the strips that don't show it. The engine always answered "everywhere".
- **The scene once** (`scene-once.patch`, `scene_strips.h`). The first strip is drawn at full height, the draws of the
  others are left out, clears are repeated for every strip, and every strip's copies take their own rows. It starts after
  60 steady frames, and ends at any surprise. In the log: `[FNC-STRIP]` says whether it is on, or why not.
  Simulated here: on after 60 frames, 200 of 300 draws left out, all copies from the right rows, and off again for
  each of the surprises. On a real device it is untested. To compare: Advanced > **Draw the scene once**.
- **The tiny draw** no longer keeps the clears out.
- **Sound threads first:** the threads that mix and pace the sound get Android's priority for audio.
- **New: [FOR_BLACK_MESA_TENNIS.md](FOR_BLACK_MESA_TENNIS.md)**, what to take over there later, as the owner asked.

## Build 39

- **The owner, on build 37:** the sound is "kinda bad. might be crackly". The sound code had not changed since build 28, and the
  counts in the log are no worse than before. But they show two things that crackle:
  - **Cut off at full volume.** Up to 101 samples in 5 seconds on the Thor in this run, and over 1000 in whole runs of
    builds 35 and 36. Before the punch sounds of build 25 there were none.
  - **Late sound.** 4 gaps of 5 ms on the Thor and 12 on the Retroid Pocket Duo after the start, each a jump to silence and back.
- **Now** the mix gets quieter for the moment of a peak, and a gap fades out and in within 2 ms. With made-up
  hits: 3134 cut-off samples before, none now; sound below the limit stays exactly the same.
- **New in "audio stats":** frames turned down, and callbacks so late that Android ran dry by itself, which was not visible.
- **Retroid Pocket Duo, build 37:** about 25 FPS in the ring, the same as build 36. With Turnip rendering on
  direct (sysmem) 24.5 instead of 24.7, so no difference.

## Build 38

- **Results of build 37** (Thor, 30 FPS): 66% busy instead of 67%, 19 to 20 ms of graphics time per picture. In the menus the
  clears were drawn the new way, 6 per frame. In the ring none were, and 59 moves per frame stayed.
- **Why:** the new way was off for a while whenever something else was drawn with four samples per pixel. In a
  fight that happens in every frame, but only in a target of 16x16 pixels. Now each target width counts for itself.
- **A mistake in the engine:** a draw right after a move into the same target went on in the pass of the move, which
  lacks the other targets. Found by reading what changed in newer versions ([RESEARCH.md](RESEARCH.md)).
- **Less work for the processor,** three changes after newer versions of the engine and one of our own: no lock for memory that
  is up to date, registers copied in runs, no spinning for a lock others already wait for, and a longer sleep in the
  loop the game waits in for its next step. That loop was 60% of the render thread's working time. In a test here it takes
  60% less, and ends 0.2 ms later on average.
- Tested here: the check for memory with 2 million random cases, none wrong; the lock with six threads and
  1 million turns, never two inside.
- **New in the log, with the profiler:** `[FNC-STRIP]`, how many draws come again for another strip of the scene.
- With this build the app's texts say only what was tried here, as the documents have since build 37.

## Build 37

- **Results of build 36:** Retroid Pocket Duo 24.3 to 25.6 FPS in the ring, 38 to 36 ms of graphics time per
  picture; its processor is at 85 to 90 °C now, about 10 more than in build 32. Thor: 69 to 67% busy, 20 ms.
  The owner: "the builds look fine. i didn't notice anything off".
- **What the log showed:** every move into a buffer with four samples per pixel is for one of the game's
  clears. Leaving out what the clear replaces helped little: the game clears in two parts, so a strip
  still had to be moved, and afterwards everything moved back.
- **Now** such a clear is drawn with one sample per pixel and twice the width and height, which is the
  same memory. Nothing has to move for it. Compared with the engine's own viewport code for 200,000
  random rectangles: the same place each time, except 15 that are off the screen in both.
- **Tidied up:** the changes of builds 33 to 37 to the engine are one patch with one explanation
  (`fewer-copies-and-moves.patch`), formatted like the engine's own code. The log text of a picture is
  only put together when it is written, and no longer for every copy.
- **New: [docs/PERFORMANCE.md](PERFORMANCE.md)**, how all of it works, what it gained and what is left.
- **The documents and the app's texts** (owner: only "things we have actually seen, and things we can
  actually do"). What came with the fork and was never tried here is marked as such or gone: advice for Mali
  chips, frame rates of other people's devices, problems only others reported. The app's texts follow
  with the next build.

## Build 36

- **Results of build 35.** 14 of the 18 pictures of a frame go directly now. Graphics time per picture:

  | | Build 32 | Build 34 | Build 35 |
  |---|---|---|---|
  | Retroid Pocket Duo, in the ring | 59 ms, 16 FPS | 48 ms, 19.5 FPS | **38 ms, 24 FPS** |
  | of it copies | 26 ms | 17.6 ms | 7.5 ms |
  | AYN Thor (30 FPS limit) | 25 ms, 73% busy | | 21 ms, 69% busy |
  | of it copies | 5.2 ms | | 2.1 ms |

- The four that remain are two pictures of 512x512 for each fighter that share their memory: a draw
  reads the one while the other is newer. The log now says what kind of texture reads it.
- **Moves before a clear.** The next biggest cost are the moves between picture buffers, about 11 ms on
  the Duo. About half goes into buffers with four samples per pixel, where the game clears a picture
  the fast way of the console. What the clearing replaces is now left out of the move
  (`draw_overwrite.h`). Only if the draw surely replaces it: a rectangle, no test, no
  blending. `[FNC-MOVE]` lists what was left out, and for the rest why not.
- The run of Dec 23 that ended without a closing line (build 32) was closed from outside the app,
  according to Android.

## Build 35

- **Results of build 34** (Retroid Pocket Duo): the owner: "the face is fixed", so the theory below was
  right. 19.5 FPS in the ring, 48 ms of graphics time per picture, 17.6 ms of it copies.
- **What the log showed:** all 18 pictures of a frame are read by the graphics chip only, but just two
  went directly. The game draws the scene in three strips, and each strip was seen as a picture that
  did not fit its texture. The rest are depth pictures, which need a conversion.
- **Now** a strip is copied into its place in the bigger picture, and depth goes through a small compute
  shader. Its numbers are the same as before: compared for 40 million values, no difference.
- **Safety net:** if a draw reads the memory of a picture that went directly, the picture goes through
  memory again from then on, at the price of one wrong frame. The log says so.
- Not tried here: the drawing, which needs the game.

## Build 34

- **Results of build 33** (Retroid Pocket Duo, Turnip Duo v5.1): 16.2 to 19.2 FPS in the ring, no crash.
  Copies take 17 ms of graphics time per picture instead of 26, a picture 48 ms instead of 59. About 2
  of 18 pictures went directly, the rest only without the copy back.
- **An orange face** (owner, with screenshots): the opponent's, all of it from a distance, only at the
  edges from close by. That is how damaged small versions (mips) of a texture look. The game builds
  those while loading, through scratch memory that it reads itself. The likely cause: that memory had
  been written the same way every frame before, so its copy back was left out, and the game read old
  bytes once. A theory until this build is tried.
- **Fix:** what a destination gets has to stay the same, in number and in kind, from frame to frame.
  Any change starts the watching over, with copies back. In return, 120 frames without a read are
  enough instead of 300.
- The log no longer fills up with one picture that changes its way twice a frame, and says what stands
  in the way of the others.

## Build 33

- **Less work for the graphics chip: direct picture copies** (`copy_tracker.h`). In a fight the
  game copies 18 finished pictures a frame out of the console's video memory. Each took four steps,
  one of them back to the processor. Now, for each picture written every frame:
  - The engine finds out whether the game's own code reads it, by closing that memory to the game. If
    the game reads it, the memory opens again and the picture is copied back as before.
  - After 300 frames without a read it is no longer copied back.
  - If the pixels would not change on the way, it goes straight into the texture that shows it.
- The log says which way each picture takes and why (`[FNC-COPY]`), to see what can be next.
- Can be switched off: Advanced > Direct picture copies. In the Table Tennis port, Turnip on the
  Retroid Pocket Duo is suspected of not coping with such copies.
- Tried here before release: the memory closing, with reads, writes, eight threads at once and memory
  freed and used again. Not tried here: the drawing, which needs the game.

## Build 32

- **Credits.** The app's About section and the README name bjarnimaron, whose FNCReborn-TU2 title update 2
  and the unlocked fighters rest on. The README's results are those of build 29.
- **Results** (Thor, game pack of build 32): title update 2 loads ("0.0.0.3 to 0.0.2.3"), 16 story
  fighters are unlocked and none stays locked. 13 minutes at 30 FPS, GPU ~72% at ~617 MHz, 86 passes a
  frame, no gaps in the sound, closed normally. The picture comes back after 68 seconds in another app.
- **First run on the Retroid Pocket Duo** (Turnip Gen8 V39, profiler on): about 15 FPS in the ring, no
  crash, no gaps in the sound, 73 °C. A picture takes the graphics chip 62 ms: **27 ms copies** of
  finished pictures (5 on the Thor), about 14 ms moves between picture buffers, the rest drawing. 30 FPS
  needs 33 ms in all.
- **The three drivers on the Duo**, all without a crash: Turnip Duo v5.1 16.2 FPS (copies 26 ms), Turnip
  Gen8 V39 15.4 FPS (27 ms), Qualcomm's own 15.1 FPS (18 ms, but idle for 15 ms). Bilinear instead of
  FSR upscaling made no difference.
- To watch: the hottest part of the processor was at 88 to 96 °C, more than the ~80 °C before. And one
  short run ended in the menus without a closing line or an error report; perhaps swiped away.

## Build 31

- **Title update 2** (new game pack needed). The game's code is now recompiled from the disc's program
  with the owner's own title update 2 applied, as in
  [FNCReborn-TU2](https://github.com/bjarnimaron/FNCReborn-TU2) by bjarnimaron. Its list of functions and
  its addresses are used here. The pack brings the update along, and the app puts it next to the
  game's program. With an older pack the app takes it away again.
- **Story fighters are unlocked.** That project shows where the game asks whether a fighter is locked.
  Here only fighters in the game's own table `boxer_unlockable`, which are earned by playing, are
  answered with "unlocked". The log lists them, and those that stay locked (`[FNC-UNLOCK]`).
- Two functions of ours (waiting for the GPU, and no 4x antialiasing) are not in that project. The PC
  build compared the recompiled code before and after the update to find them, which needed a PC that had
  built an earlier pack. Since December 25 the addresses are in the source, see build 56.
- The saves are copied to `Fisticuffs/saves-before-title-update-2` before the first start with the update.
- The search for the unlock tables (builds 23 to 30) is gone.

## Build 30

- **Effects are kept** (build 29, second game): "Created 161 graphics pipelines from Vulkan storage",
  and no new effect in the whole game. The first game made more than 100 of them, and the longest wait
  was 2.9 s, when the fight loaded. The owner: "Fight was fine."
- **Sound** with the 11 ms buffer: no gaps in the fight of the second game; 150 missing pieces of 5 ms
  in the 23 minutes of the first, most of them while loading or making effects.
- Left over: one picture shown twice every 24 seconds. Probably the game's 30 a second against the
  screen's rate. Small, and not looked into yet.
- **One crash while closing** (`TerminateTitle`), probably on an event the game was still making. Guarded.
- **Fighters:** `boxer_unlockable` holds BoxerID, FightIndex and Unlocked; `dlc_license_map` ties what
  was sold to a license. Their rows are not in the one database found in memory. This build notes how
  the game's own functions use the tables, to let the game unlock its fighters itself.
- **For weaker devices** (the owner's Retroid Pocket Duo): the profiler now also measures the graphics
  chip's time per effect, `[FNC-GPU]`. Advanced > Profiler, for one fight.
- **What it showed** (Thor, one fight): 25 ms per picture, of which 5.2 ms are copies of finished
  pictures and 4.6 ms moves between picture buffers. Both exist only because the console's video memory
  is imitated. The drawing itself is spread over some 60 effects, none above 1.4 ms.

## Build 29

- **Stutters** (owner, build 27, a 2-minute fight). The log has a few pictures lost in four moments:
  - 21:59:49 to 21:59:53: the search for the unlock tables, which made Android hand out 1.4 GB. Our own
    doing. Build 28 leaves unused memory alone, and the search now has the lowest priority.
  - 22:00:05, 22:00:10 and 22:01:18: effects that had not been seen yet in that game. What the graphics
    chip needs for them is made at that moment (71 ms for one), and the picture waits.
- **Effects are kept between games.** 128 of the 137 in that game were the same as in the two games
  before it. The SDK can store them, but upstream had turned that off on Android because nothing was
  ever loaded. The likely cause: Android opens a file "to append" with the position at its end, so
  the SDK read nothing, took the file for empty and cleared it. The log line "Created ... graphics
  pipelines from Vulkan storage" tells whether it works. The first game with this build still has to
  collect them. Setting: Advanced > Shader storage.
- **`[FNC-SLOW]`** in the log: every picture that took 50 ms or more, with the number of new effects.
- The owner likes "Punch sound: Fleshy".

## Build 28

- **Black screen after the Bluetooth menu** (build 27). The pause itself worked: game and sound
  stopped, and went on 6 seconds later at 30 FPS. But Android throws the window's surface away when
  another app covers it, and the game went on drawing to the old one ("BufferQueue has been
  abandoned"). It now moves to the new surface.
- **Less sound delay.** The owner still hears it late. Android's low-latency mode is asked for but
  refused on the Thor ("perfMode changed from 12 to 10"), so the buffers have to be smaller instead:
  callbacks of 512 samples (11 ms, was 21) and 8 frames queued (43 ms, was 12 and 64 ms). By the sizes
  of the buffers that is 43 ms less; the total is not measured. Settings > Audio buffer > 21 ms is
  what it was. When he came back from that menu the sound went to another device, probably Bluetooth
  headphones, which add a delay of their own that no app can take away.
- **Fighters:** the columns of the tables and the functions that use them are in the log of build 27.
  The tables have a description in XML, with short names, and their rows are in databases that start
  with "DB". `boxer_unlockable` and `dlc_license_map` were found; `unlockables` was not, in the
  memory that was searched. This build searches all of it, and logs the description and the rows.
- The search of build 27 took 1.4 GB of memory, because looking at unused memory makes Android fill
  it. The new one only looks at pages in use.

## Build 27

- **The numbers over the game are centred** in their boxes. Android had made the texts as wide as the
  box, with the letters at the left.
- **Fan:** the Thor tells it in `/sys/class/gpio5_pwm2` (duty and period), and the app can read it.
- **Fighters:** `IsCharacterLocked` and the two like it were a dead end: they always give the same
  answer, and the menus never call them. The game has tables instead, `unlockables` and
  `boxer_unlockable`, with a column for unlocked and one for what is DLC. This build logs their columns,
  who uses them, and where they are in memory one, two and three minutes after the start.

## Build 26

- **The numbers over the game**, as the owner asked: frame rate, CPU, GPU, one temperature (the
  hottest spot in the chip), fan and RAM. Where the Thor tells its fan speed is not known: the app
  looks in the usual places, leaves the fan out if none can be read, and logs what it found.
- Build 24 was never released: a server with Gradle's libraries turned GitHub's requests down. The
  build script now tries again. Build 25 has all of it.

## Build 25

- **Punch sound** (Settings): Original, Less boom or Fleshy. The owner compared with the original
  game and found the sound close to it, but would like punches to sound like a hand on a face
  instead of a boom. The two new ones act on sudden jumps in loudness: the low end goes down for a
  moment and, for Fleshy, 1 to 4 kHz comes up. On made-up hits: 6 dB more slap, 2 dB less boom, the
  crowd unchanged. The game's bass channel, added in build 17, is left out with both.
- The sound test of build 24 is gone: nothing was wrong with the mix.
- **The numbers over the game** (frame rate, load, temperatures) look like the launcher's scoreboard.

## Build 24

- **The referee setting works** (owner, builds 21 and 23): only he is gone; the cornermen and the
  ring girl stay.
- **Freeze** (build 23, when skipping the break between rounds): the game's file-loading thread
  (`rwfilesys`) wrote to an empty address right after the replay files were deleted, and was sent
  back to the same instruction forever. Where in the game is unknown, so such an error now ends the
  app and logs the functions it happened in. The cause is still open.
- **Fighters:** build 23 found the game's own checks: `IsCharacterLocked`, `IsVenueLocked` and
  `IsCostumeLocked`. This build logs what they are asked and answer when the menus use them.
- **Punches still don't sound like the original.** Nothing was stuck in the settings. To compare,
  "Punch sound test": A is the usual stereo mix of the game's surround sound; B tells the game that
  it has stereo speakers, so that it mixes for them itself, as on a TV.

## Build 23

- **Looking for how fighters are locked.** The owner has only the starting roster, so the aim is the
  story characters that Champion Mode unlocks, and any locked venue. At its start the app lists the
  names in the game's program that have to do with unlocking and which functions use them (names and
  addresses, no game code). Temporary: `unlock-clues.patch`.

## Build 22

- **The game pauses while another app covers it**: its clock, threads and graphics stop, and go on
  where they were. On two screens it keeps running as long as it can be seen. Android can still
  close it when it needs the memory (the game uses about 2 GB).
- **Asked for: all fighters and venues unlocked.** Open. Which ones are locked, and by what, is not
  known yet: story characters are earned in Champion Mode, others were sold or came with codes.

## Build 21

- **Referee** is on Home's scoreboard, in the place of DLC, which moved to Settings.
- **Found in the log of build 19:** the referee setting was still at Shown in that run, so whether
  it works is still open. The game keeps running when another app is in front: at 10 FPS, until
  Android stopped it for using too much CPU, and the fight was lost. It should pause instead.

## Build 20

- The credits moved from Home to Settings > About, as the owner asked.

## Build 19

- **Referee: Shown / Hidden** (Settings). Only his drawing is left out, shadows included; the game
  still runs him, so counts, breaks and stoppages stay.
- How he was found: the finder of build 18 was too confusing to use, as its first step also hid the
  boxers, but each press had written down everything the paused fight drew. In all ten lists there are
  three people. Two are built alike; the third alone has a shirt and trousers and five vertex shaders
  of his own. His shadows are recognised by using the same vertices. The finder is gone again.
- To watch: other people in shirts, such as cornermen between rounds, may use the same shaders.
- **The new game pack (memory barriers)** has had three runs of two to four minutes, without a crash
  or lost sound. The crash of build 14 came after three minutes, once in about ten runs, so this
  needs more fights. CPU about 15 points lower than with the old pack.

## Build 18

- **Referee finder** (Advanced), for a setting that hides the referee when he blocks the view. It
  hides half of the meshes on screen at a time, the owner says whether he is gone, and the log says
  which meshes are his. The game's own referee keeps working. A tool, not the setting itself.
- The Test row of builds 15 to 17 is gone: its results are in.
- **Results of 17, first run, still with the old game pack:** the owner says it looks good. The new
  sound mode has no gaps in the fight and nothing too loud; the queue is 12 frames instead of 24,
  and the CPU does the same work. The crash fix is in the new pack, so it is not tested yet.

## Build 17

The owner's report on builds 14 and 15: one crash, one run without sound, one with late sound, and
punches that sounded odd.

- **The crash and the missing sound were the same run** (build 14). The game's sound thread
  (Job Thread 4, 25 to 35% of a core in every other run) stopped working after about 20 seconds,
  and 2.5 minutes later the game called an address that was not one. Probable cause: the game's
  memory barriers were left out when it was recompiled. x86 does not need them, ARM does. They are
  in now. **This needs a new game pack.** Not proven until enough runs go well.
- **Sound decoder:** two threads could decode the same sound and overwrite each other's work.
  Found by reading the code; it may have had a part in the missing sound.
- **Late sound:** Android's music path took 80 ms at a time, with up to 128 ms queued in front of it
  since build 14. Now the low-latency mode, as in Black Mesa Tennis, with 21 ms callbacks and at
  most 64 ms queued. To watch: crackling, which is why upstream had left that mode.
- **Punches:** the game's bass channel was dropped in the stereo mix. It is in now, and the echo
  channels are at a quarter, which the owner chose for Black Mesa Tennis.
- Test row C is the sound of build 16, to compare.
- The sound's level, bass and silence are in the log and in `tools/log_summary.py`, so a run
  without sound shows.
- **Select** now switches the camera, as the README said. It had only ever worked on Windows.
- The last Windows parts of `project/` are gone.
- **Build script:** the first try at the new game pack stopped on headers that an Ubuntu update had
  replaced since the last one. The script now makes its prepared headers again each time.
- **Results of 14 to 16:** no gaps in the sound. Uploads before the pass: 143 to 91 passes a frame,
  but the GPU's work (busy x clock) stayed the same within 2%. The CPU went up by about 25 points;
  7 of them are the sound thread, which now makes all the sound. Quitting build 16 was clean, twice.
- **Test A** (uploads without comparing them first): no difference beyond the usual spread, so the
  comparison stays. A and B leave the launcher with the next build.

## Build 16

- **Crash on quitting** (once in the owner's three quits on build 13): the kernel asks every guest
  thread to end, and Android aborts when asked for the ID of one that already has.
- One branch, `main`. Results in the README. `tools/log_summary.py`.
- **From the second round of logs (build 13):** the first look without the 30 FPS limit: about 42
  in the ring with the GPU full, so 60 needs over 40% more. 1440p runs at about 16.

## Build 15

- **Uploads before the pass**, the fix that gave Black Mesa Tennis the most (256 to 68 passes a
  frame). Here the baseline is 143 passes. To be measured, with the "Upload test" row: A leaves
  out the check whether memory really changed, which cost Table Tennis more than it saved; B is
  the old way, to compare if something looks wrong.
- **Presenter format:** the last drawing step is no longer built again for every repaint.
- **2x resolution removed.** The game's own resolution is 1280 x 720; the picture is enlarged to
  the screen. Home shows the upscaling instead.
- **Repository:** Windows-only files removed, documents rewritten, `tools/check_repo.py` added.
- GPU changes no longer need a new game pack: nothing in it includes the SDK's GPU headers.

## Build 14

- **Gaps in the sound.** All four runs of the first test played 134 of 187.5 audio frames a
  second, the rest was silence, menus included. The Thor empties two device buffers (16 frames)
  almost at once every 80 ms and the queue held 8. A simulation gave the same numbers (133.7 a
  second), and none missing with 24, which is the new size.

## Build 13

- **Quit to the menu** with Select + Start or Back. The game runs in a process of its own, as it
  ends its process when it quits. Confirmed in the log: it closed cleanly, and its log was sent.
- First run on a device, and the baseline above.

## Build 12

- **App and game pack are separate**, so GitHub can build and publish the app without any game
  code. The app updates itself; logs go to a private repository. Update from 12 to 13 confirmed.

## Builds 2 to 11

- The launcher's scoreboard look (10) and the logo: the owner's pair of gloves in light bulbs.

## Build 1

- Tooling: SDK patches applied to a clean copy every build, stopping at any that fails; one build
  command; an archive of runs with their settings; GPU busy and CPU use in the log.
- Found on the way: two of upstream's patches were in the wrong order and were silently left out
  of a first build, among them the one that bounds the draw area.
