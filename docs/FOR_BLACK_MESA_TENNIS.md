# For Black Mesa Tennis

What makes Fisticuffs faster or lighter on the device, kept for the day it goes into
[Black Mesa Tennis](https://github.com/henroids/black-mesa-tennis), which uses the same engine (ReXGlue SDK 0.10.0).
**Nothing in that project has been changed.** Measured here means on the AYN Thor or the Retroid Pocket Duo with Fight
Night Champion; the gain in another game can differ. Updated with every build that teaches something.

## Speed first

The owner's rule: **only what raises the frame rate on weaker devices or lowers the processor's or graphics chip's load moves
over**, and only after the small fixes here are done. Sound, looks and comfort stay here. From its v112 to v114 logs on the Retroid
Pocket Duo (matches, Qualcomm's driver, 49 to 55 FPS):

- **The thread that imitates the graphics chip is the likely limit:** 86% of a core. On the Thor, 540p was as fast as 720p. So work per
  draw (about 750 a frame) counts, not pixels.
- **19% of that thread's time in matches is `mprotect`:** 370 to 380 uploads a frame, about 18 KB each, and each protects its memory anew.
- It ran on the fastest core in a third of the samples (14 of 42); its priority and core aren't set.

| Order | What | From | Known |
|---|---|---|---|
| 1 | **Each compute shader waits for the one before** | `one-after-another.patch` (70) | For the Retroid Pocket Duo. Small versions of textures had stripes there, most likely because sizes unpacked at the same time mix up their push constants. With it three fights in a row were clean here, and none of 8,227 textures was wrong in the chip. If pictures are ever damaged on that device, try this first |
| – | Textures are watched from before they are loaded, and memory taken again counts as new | `watch-before-load.patch` (68), `memory-taken-again.patch` (69, more in 71) | Needed for the next row. Repairs of real faults in ReXGlue, shown by tests. They were not the cause of the damage on the Duo |
| – | Shapes are only looked through again when needed | `refresh-when-needed.patch` (71), row 19 | Works in 71, on the Duo and the Thor (14 minutes each, nothing missed). About 5% less load on the Duo, and it could give more in Black Mesa Tennis, where 19% of the thread's time is `mprotect`. Only together with the row above: without those repairs changes were missed in the test |
| 2 | Only the textures in use are checked again | Row 14 | Thor 2.6 to 2.3 cores here, with row 15; nothing on the Duo |
| 3 | No lock when a draw's memory is up to date, registers in runs | Row 3 | No clear difference here |
| 4 | The table's own lock | Row 17 | No lower load that lasted (builds 48 and 49) |
| 5 | The graphics thread goes first, on a fast core | New, not built | `sound-first.patch` did the same for sound decoding here, and the frame rate rose too (build 42) |

Not worth moving: direct copies, one sample per pixel and saved effects, which it has.

## Settings

| Setting | Best here | Measured here | For Black Mesa Tennis |
|---|---|---|---|
| GPU driver, AYN Thor | Turnip Gen8 V39 | The only one used here | Has it already |
| GPU driver, Retroid Pocket Duo | Turnip Duo v5.1 | 16.2 FPS, Turnip Gen8 V39 15.4, Qualcomm 15.1 (build 32) | Careful: Turnip crashed there on the Duo. Try again with row 16 below |
| Resolution | 720p | 1440p is far too slow | Has it already |
| Game's own MSAA | Off | Not compared here | Has it already: 20 to 29 FPS there |
| Direct picture copies | On | Duo 16 to 25.6 FPS (builds 33 to 36) | Has its own version |
| Draw the scene once | On | Thor 19.1 to 14.5 ms, Duo 33.3 to 26.5 ms per picture (builds 40 to 42) | Has it already, through MSAA off |
| Upscaling | Any: FSR looks sharper | FSR and bilinear are equally fast | Free choice |
| Turnip rendering | Automatic | Direct (sysmem) the same: 24.5 and 24.7 FPS | Leave it |

## Changes to the engine

The numbers have gaps: what isn't about speed was taken out.

| # | Change | Patch here | Result here | For Black Mesa Tennis |
|---|---|---|---|---|
| 2 | Sleeping on while the game waits | `less-processor-work.patch`, 4 | In a test 60% less processor time for the wait | **Yes, if** its log shows time in `NtYieldExecution` |
| 3 | Fewer locks, registers copied in runs | `less-processor-work.patch`, 1 to 3 | No clear difference in the whole app's load | Maybe |
| 6 | Effects kept between games | `keep-effects.patch` | No stutter from new effects from the second game on | Has its own version |
| 7 | Moves left out that a draw overwrites, clears without moves | `fewer-copies-and-moves.patch` | Duo 24.3 to 25.6 FPS, and 24.9 to **27.5** once the clears worked in fights (build 40) | Maybe: it moves less |
| 11 | A short look at screen-wide copies | `quick-copies.patch` | First ten seconds in the ring: 20 to 27.8 FPS on the Duo. Needs row 12 (build 41 was blue without it) | Only if it watches copies too |
| 12 | All strips of a picture are copied the same way | `strips-together.patch` | Duo 33.9 to 26.5 ms and 30 FPS (build 42) | Only together with direct copies in strips |
| 14 | Only the textures in use are checked again | `textures-in-use.patch` | With row 15: Thor 2.6 to 2.3 cores, Duo no change (builds 42 and 46) | Yes |
| 15 | A free handle is found at once | `free-handles.patch` | See row 14; was 3 to 5% of the busiest thread | If its profile shows `AddHandle` |
| 16 | Turnip on the Adreno 722 without early preambles | `GpuDriver.shaderDebug` (`IR3_SHADER_DEBUG=noearlypreamble`) | Cures red lights on the Duo at no cost (builds 44 to 47) | Worth a try with Turnip on the Duo, where it crashed there. Not for the Thor |
| 17 | Looking up an event or file takes a lock of its own | `table-lock.patch` | Less waiting in the profile, no lower load that lasted (builds 48 and 49) | Maybe |
| 19 | Shapes stay with the graphics chip from one frame to the next | `refresh-when-needed.patch`, builds 58 to 66, and again since 71 | About 5% less load on the Duo, 1 to 3% on the Thor | Yes, with the repairs of 68, 69 and 71 |
| 20 | Play with the profiler off | `fnc_profiler_posix.cpp` | Its own thread takes 6 to 7% of a core on the Thor and 8 to 25% on the Duo, plus the interruptions | If its app has a sampling profiler that is on |
