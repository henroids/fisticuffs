# For Black Mesa Tennis

What makes Fisticuffs run or sound better, kept for the day it goes into
[Black Mesa Tennis](https://github.com/henroids/black-mesa-tennis), which uses the same engine (ReXGlue SDK 0.10.0).
**Nothing in that project has been changed.** Measured here means on the AYN Thor or the Retroid Pocket Duo with Fight
Night Champion; the gain in another game can differ. Updated with every build that teaches something.

## Speed first

The owner wants what raises the frame rate on weaker devices and lowers the load. From its v112 to v114 logs on the Retroid
Pocket Duo (matches, Qualcomm's driver, 49 to 55 FPS):

- **The thread that imitates the graphics chip is the likely limit:** 86% of a core. On the Thor, 540p was as fast as 720p. So work per
  draw (about 750 a frame) counts, not pixels.
- **19% of that thread's time in matches is `mprotect`:** 370 to 380 uploads a frame, about 18 KB each, and each protects its memory anew.
- It ran on the fastest core in a third of the samples (14 of 42); its priority and core aren't set.

| Order | What | From | Known |
|---|---|---|---|
| 1 | Protect memory in fewer, larger steps | New, not built: `EnableAccessCallbacks` for a whole 256 KB block at once, since a write already invalidates that much | Can cause more write faults (its v95 test with smaller blocks did), so measure both |
| 2 | Only the textures in use are checked again | Row 14 | Thor 2.6 to 2.3 cores here, with row 15; nothing on the Duo |
| 3 | No lock when a draw's memory is up to date, registers in runs | Row 3 | No clear difference here |
| 4 | The table's own lock | Row 17 | Waits for build 48's logs |
| 5 | The graphics thread goes first, on a fast core | New, not built | Row 13 did the same for sound decoding |

Not worth moving for speed: direct copies, one sample per pixel, saved effects (it has them), and all sound changes.

## Settings

| Setting | Best here | Measured here | For Black Mesa Tennis |
|---|---|---|---|
| GPU driver, AYN Thor | Turnip Gen8 V39 | The only one used here | Has it already |
| GPU driver, Retroid Pocket Duo | Turnip Duo v5.1 | 16.2 FPS, Turnip Gen8 V39 15.4, Qualcomm 15.1 (build 32) | Careful: Turnip crashed there on the Duo. Try again after the fix in row 1 below |
| Resolution | 720p | 1440p is far too slow | Has it already |
| Game's own MSAA | Off | Not compared here | Has it already: 20 to 29 FPS there |
| Direct picture copies | On | Duo 16 to 25.6 FPS (builds 33 to 36) | Has its own version |
| Draw the scene once | On | Thor 19.1 to 14.5 ms, Duo 33.3 to 26.5 ms per picture (builds 40 to 42) | Has it already, through MSAA off |
| Audio output and buffer | AAudio, 11 ms, low latency; 21 ms on the Duo | Thor good. Duo: gaps with 11 ms, none with 21 ms (build 40) | Where it came from |
| Upscaling | Any: FSR looks sharper | FSR and bilinear are equally fast | Free choice |
| Turnip rendering | Automatic | Direct (sysmem) the same: 24.5 and 24.7 FPS | Leave it |

## Changes to the engine

| # | Change | Patch here | Result here | For Black Mesa Tennis |
|---|---|---|---|---|
| 1 | A draw no longer goes on in the pass of a move | `pass-after-move.patch` | A mistake fixed, nothing visible | **Yes.** It moves uploads in front of passes too, which makes the mistake show more often |
| 2 | Sleeping on while the game waits | `less-processor-work.patch`, 4 | In a test 60% less processor time for the wait | **Yes, if** its log shows time in `NtYieldExecution` |
| 3 | Fewer locks, registers copied in runs | `less-processor-work.patch`, 1 to 3 | No clear difference in the whole app's load | Maybe |
| 4 | Loud moments turned down instead of cut off, gaps faded | `clean-sound.patch` | No cut-off samples any more (build 39); the owner: "I think it sounds better" | **Yes** |
| 5 | Sound threads go first | `clean-sound.patch` | No clear gain by itself: the Duo still had 24 gaps in 4.5 minutes (build 40) | Later, if at all |
| 6 | Effects kept between games | `keep-effects.patch` | No stutter from new effects from the second game on | Has its own version |
| 7 | Moves left out that a draw overwrites, clears without moves | `fewer-copies-and-moves.patch` | Duo 24.3 to 25.6 FPS, and 24.9 to **27.5** once the clears worked in fights (build 40) | Maybe: it moves less |
| 8 | The game pauses behind other apps | `pause-in-background.patch` | Works | Check whether it has it |
| 9 | A sound is not used before it is decoded | `whole-voices.patch` | A mistake fixed, but the Duo still crackled (build 41) | **Look first** whether its decoder has the same early check |
| 10 | The sound queue grows after a gap | `whole-voices.patch` | Not tested yet (build 41) | If it helps here |
| 11 | A short look at screen-wide copies | `quick-copies.patch` | First ten seconds in the ring: 20 to 27.8 FPS on the Duo. Needs row 12 (build 41 was blue without it) | Only if it watches copies too |
| 12 | All strips of a picture are copied the same way | `strips-together.patch` | Duo 33.9 to 26.5 ms and 30 FPS (build 42) | Only together with direct copies in strips |
| 13 | The thread that decodes sounds goes first | `sound-first.patch` | Breaks in the commentary on the Duo: 13 to 154 in 5 s before, 0 to 4 after; the frame rate rose too (build 42) | Yes |
| 14 | Only the textures in use are checked again | `textures-in-use.patch` | With row 15: Thor 2.6 to 2.3 cores, Duo no change (builds 42 and 46) | Yes |
| 15 | A free handle is found at once | `free-handles.patch` | See row 14; was 3 to 5% of the busiest thread | If its profile shows `AddHandle` |
| 16 | Turnip on the Adreno 722 without early preambles | `GpuDriver.shaderDebug` (`IR3_SHADER_DEBUG=noearlypreamble`) | Cures red lights on the Duo at no cost (builds 44 to 47) | Worth a try with Turnip on the Duo, where it crashed there. Not for the Thor |
| 17 | Looking up an event or file takes a lock of its own | `table-lock.patch` | Half the processor time in a test on a PC; not measured on a device yet (build 48) | If it helps here |
