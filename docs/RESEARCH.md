# What other ports do, and what we can use

Read on December 23, 2026: the documents, and where the licence allows it the code, of 20 comparable
projects. None of it was run by us. **Their numbers are theirs**, on their games and devices. What we checked
in our own code or logs says so. How our own speed-up works is in [PERFORMANCE.md](PERFORMANCE.md).

## What to do with it, in order

| # | Idea | From | What we know about our game | Needs |
|---|---|---|---|---|
| 1 | *(Build 38)* **Fix: a draw must not continue inside a move's pass** | ReXGlue SDK 0.12 (`902c0a4`) | Our code has the same mistake. It shows more often once uploads no longer end a pass, which build 15 did | App |
| 2 | *(Begun in build 38)* **Newer engine's speed work** | ReXGlue SDK 0.12 to 0.15 | We are on 0.10. About a dozen changes for less processor work per draw and per lock | App, one by one |
| 3 | **Draw the scene once instead of three times** | XenDroid Mali (GTA IV: a third fewer draws) | Ours too: about 280 of 800 draws per frame (counted in build 39) | *(Build 40, in the app.)* |
| 4 | *(Build 38, in the app instead of the game pack)* **Sleep until the next frame is due** | Borderlands 2, Xendroid+, Fight Night Champion Recompiled | The game's two loops wait by asking over and over: about a fifth of one core on the Thor | Game pack |
| 5 | **Moves inside the pass of the next draw** | XeniOS, xenia-edge | 48 to 59 moves a frame, each with a pass of its own. Build 37 may remove many first | App |
| 6 | **Don't guard memory the game rewrites every frame** | XenDroid Mali (13 to 18% less processor time per frame in Modern Warfare 2) | Guarding and comparing memory is about 11% of our graphics thread | App |
| 7 | **Own renderer without the console's video memory** | EA MMA, Need for Speed, Real Steel, Call of Duty | The biggest gain, and thousands of lines of work | Pinned by the owner until the others are done |

One change per build, so that a log shows what each one does.

### 1 and 2: the engine

ReXGlue SDK 0.10.0 is from August; 0.15.0 came out on December 13. Moving to it as a whole means a
new game pack and carrying over 43 patches. Its changes are BSD licensed, so single ones can be taken over
first. No gains are given with them. The ones that fit what our logs show:

| Commit | What | Why here |
|---|---|---|
| `902c0a4` | A new pass for a draw after a move | A mistake we have |
| `b20cd66` | Descriptors are used again when nothing changed | 800 draws a frame. **Measured in build 55: nothing to gain here** |
| `d3c0c71` | Registers are written in one go | The graphics thread is among our busiest |
| `695e887` | No lock when all the memory a draw needs is up to date | The same |
| `510311a` | Only the textures in use are checked again | The same. **In since build 43** |
| `1a8d419`, `ccc231e` | A lock goes straight to the thread that waits for it | Our four job threads spend about a quarter of their time in the system's wait and wake calls. **Measured in build 55: nothing to gain here** |
| `ecf5692` | Workers wait instead of spinning | Partly done here |

### 3: drawing in strips

The console's video memory is too small for the scene with four samples per pixel, so a game may draw it in
strips, and send **every draw once per strip**. A console skips the draws that are not in a strip. The
engine can't tell and answers "it is everywhere", so all of them are drawn each time.

What points to it here:

- The scene arrives in three strips: 1280x256, 1280x256 and 1280x208, colour and depth (`[FNC-COPY]`).
- In the profiler, most effects of the scene come 3, 6 or 12 times a frame.
- The engine has the same made-up answer (`ExecutePacketType3_EVENT_WRITE_EXT`).

That is not proof: the next step is a build that counts draws per strip. The scene's draws are about 6 of the 21 ms
on the Thor. What a strip doesn't show costs no pixels, so the gain is less than two thirds of that, plus the
processor's work for the repeated draws.

Without MSAA, the picture (720 tiles for colour and 720 for depth, of 2048) fits as a whole. So there are two ways: the
game is told to use one strip (game pack), or the engine draws the first strip at full height and skips the
others, as XenDroid Mali does.

### 4: waiting

`sub_827C94B0` waits for the next step by calling `NtYieldExecution` in a loop. In a fight that is
about 60% of the render thread's working time and 17% of the simulation's. The time of the next step is known, so
one sleep could do it. Build 38 comes close without a new game pack: the engine sleeps on for the rest of a wait. Borderlands 2 reports 40% less processor time in its menu from calming such a loop,
and no higher frame rate. Expect less heat, not more frames.

## The same game elsewhere

**[Fight Night Champion Recompiled](https://github.com/zonehammer/fightnight-recomp)** (Windows, MIT). A separate port of
the same disc. Its addresses are those of the disc version, ours of title update 2.

- **Above 30 FPS.** It says the game has two loops, the simulation at 60 and the picture at 30, and that only the picture's
  has to change. Our hook does the same. zorcerer reports more knockouts above 30, so one of the two is wrong for
  some part of the fight. Worth a test before anything is promised.
- **The last Champion Mode fight** (Isaac Frost) started without fighters and ropes until it was fixed there: the
  fighters' first update ran before they were placed. **Not tested here.** If it happens, the cause is known.
- **A network wait** kept a whole core busy. Not in our logs: no such thread is among the busy ones, and our
  engine reads the wait's arguments correctly.
- **"Fast memory tracking"** made fighters flicker and was removed. A warning for idea 6: fighters have to be
  looked at closely.

**[Fight Night Round 3 for iOS](https://github.com/ibuhs/FightNight3iOS)** and
**[for PC](https://github.com/djultra64/Fight-Night-Round-3-Recomp)**. An older engine of EA's. They calm the wait for the
graphics chip, as ours does, and build all known effects behind a progress screen at the start.

**[EA Sports MMA](https://github.com/360recomper/eamma-recomp)** (GPL, PC). It has the same thread names as our game (`FGGameRender`,
`FGGameSim`), so probably the same engine, and a renderer of its own. A music status call slept 1 ms on the
render thread every frame. Our engine has the same sleep; whether our game makes that call is not known yet.

**XenDroid Mali** lists Fight Night Champion at a steady 30 FPS on a POCO X7 Pro (Mali-G720), with sound that slows down
and crackles at times: a player's report.

## Weaker devices

- **Smaller picture.** Dark Souls 2 runs at 23 FPS at 720p on an Adreno 710, and at 25 to 30 at 540p. That trades looks for speed,
  so it needs the owner's OK. In Table Tennis it gained nothing.
- **Straight to memory** (Turnip's *sysmem*) is the default of several ports on the Adreno 710, 720 and **722, the Duo's**. Our
  setting is *automatic*. Tested on the Duo with build 37: no difference (24.5 and 24.7 FPS).
- **Mali and older chips** need more than speed: other texture formats and workarounds for their drivers.

## What confirms our way

- Xendroid+ took clears and depth passes with four samples to pictures with one, as our build 37 does: Crysis 3
  went from 156 to 46 copies a frame, and from about 22 FPS to its limit of 30.
- Copying pictures back only when the game reads them (builds 33 to 35): Need for Speed gained 14 to 21% there.

## What others tried without a gain

| Tried | Where |
|---|---|
| Sorting out hidden pixels early | XenDroid Mali: no fewer milliseconds |
| Writing copies into textures with compute shaders | Borderlands 2: turns off Turnip's compression, 5 ms slower. Ours uses image copies for colour |
| Skipping the memory of copies on Turnip altogether | Bonfire: lost the graphics chip on Adreno 7xx and 8xx |
| Tiled mode forced | Lost Odyssey: 1.4 to 2.6 times slower |
| Compiling with a profile of the game | Borderlands 2: no difference in its menu |

## Sources and what may be used

| Project | Licence | Use |
|---|---|---|
| [ReXGlue SDK](https://github.com/rexglue/rexglue-sdk) | BSD-3 | Code, with credit |
| [XenDroid Mali](https://github.com/DEGROUCHO/xendroid-mali) | BSD-3 | Code, with credit |
| [Fight Night Champion Recompiled](https://github.com/zonehammer/fightnight-recomp) | MIT | Code, with credit |
| [Fight Night Round 3 for PC](https://github.com/djultra64/Fight-Night-Round-3-Recomp) | BSD-3 | Code, with credit |
| [XeniOS](https://github.com/xenios-jp/XeniOS), [xenia-edge](https://github.com/has207/xenia-edge) | Check before use | Ideas |
| [Borderlands 2](https://github.com/james2doyle/borderlands-2-android-recomp) | BSD-3 | Code, with credit |
| [Fight Night Round 3 for iOS](https://github.com/ibuhs/FightNight3iOS) | None found | Ideas only |
| [Xendroid+](https://github.com/phforner0/Xendroid-Plus) | AGPL | Ideas only |
| [EA MMA](https://github.com/360recomper/eamma-recomp), [Dark Souls 2](https://github.com/Lazaer-YZY/ds2-sotfs-recomp), [Final Fantasy XIII](https://github.com/Lazaer-YZY/ff13-lr-recomp), [Bonfire](https://github.com/dfdx047/Bonfire), [Call of Duty](https://github.com/yassinsolim/mw3-recomp), [Real Steel](https://github.com/tokeneffortports/ReCompiledSteel) | GPL-3.0 | Ideas only |
| [Need for Speed Carbon](https://github.com/codepdbh/NFS-CARBON-360-ANDROID-RECOMP) | Mixed | Ideas only |
