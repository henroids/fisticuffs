# How it works

## Static recompilation

The Xbox 360 runs PowerPC code. Instead of emulating that CPU at runtime, the
[ReXGlue SDK](https://github.com/rexglue/rexglue-sdk) translates every function
in the game's executable (`default.xex`) to C++ ahead of time. The result is
compiled with Clang into a normal ARM64 library. The SDK also provides
the rest of the console: the kernel and system libraries, the Xenos GPU
(translated to Vulkan), XMA audio and controller input.

Fight Night Champion needs some game-specific help on top of that. This
document lists what was changed and why. Everything up to [Game code](#game-code),
unless it says Fisticuffs, is the work of Whompay (FNC Reborn) and zorcerer (FNC
Reborn Android), described from their notes; the problems it solves were seen by
them, not in this fork.

## Recompiler configuration

`config/fnc_manifest.toml` lists 715 functions the recompiler's static
analysis does not find on its own: targets of unresolved branches, and small
functions (C++ thunks, virtual-call forwarders, setters) that are only reached
through vtables or function tables. Twelve of them are only reached through
code pointers the game stores at run time; they were found by scanning the
executable for `lis`/`addi` pairs that build the address of a function start.
One of them is called when a fighter is created. Without these entries, a call
to such a function stops the game.

## Recompiler fixes

In `patches/rexglue-sdk.patch`, `src/codegen/builders/vector.cpp`:

- **Fused multiply-add.** The console's vector `vmaddfp` / `vnmsubfp` round
  once. Translated as a separate multiply and add, they round twice, and some of
  the game's animation blending then produced exact zeros where the console
  keeps a tiny value, and from those 0/0 NaNs that made fighters vanish.
- **`vexptefp` range.** 2^x is built from the exponent bits; very small or very
  large x produced garbage instead of 0 or infinity, so decay terms blew up late
  in a fight.
- **`vpkuhus` / `vpkuwus`.** The old code wrote the destination register while
  still reading the sources, which broke when the destination is also a source
  (as it always is in this game): green blocks in videos.

## Kernel and system

- **64-bit arguments.** Kernel functions received only the low 32 bits of
  64-bit arguments. The profile ID passed to the save enumeration lost its top
  half, no saves were found and the game made a new empty profile on every
  start.
- **Console signatures.** `XeKeysConsolePrivateKeySign` and
  `XeKeysConsoleSignatureVerification` return success, as on a console; the
  game checks both when it reads and writes save data.
- **Sign-in notifications** are sent to every system listener, not only the
  first. The game's save system has its own listener and only loads the profile
  after it sees the sign-in.
- **System-heap pool.** Every kernel object costs two guest pages from the host
  operating system. The game's job system creates an event per job, so the game
  thread spent about a third of its time in those calls. Freed pages are now
  kept and reused (`fnc_sysheap_pool`).
- **Waiting without spinning.** Several wait loops (thread delays, GPU waits)
  yielded in a tight loop and kept CPU cores busy; they now back off to short,
  high-resolution sleeps. The timer queue blocks instead of spinning.
- **Instant replays.** The game opens the console's `cache:` utility drive at
  startup and needs it, and `scratch:`, for its instant replays (Xenia's
  recommended settings for this game list both for that reason). The SDK
  mounted neither. They are now the folders `cache`, `cache0`, `cache1` and
  `scratch` in the user data folder (`mount_cache` and `mount_scratch`, both on
  by default). When the game makes its own link for one of these drives, the
  existing one is kept, as in Xenia.
- **USB camera module.** The Xbox Live Vision functions the game imports are
  built in.

## GPU

- **Command buffers.** Nested command buffers were read through a ring buffer
  exactly as large as their data, which made a full buffer look empty: none of
  its commands ran. Unknown command packets are now skipped instead of
  discarding the rest of the buffer, and the GPU thread is woken up when work
  arrives instead of waiting for its next poll.
- **EDRAM ranges.** Knockdowns, replays and celebrations went black: a
  depth-only pass's estimated EDRAM range wrapped past the end of the EDRAM and
  took ownership of the final image. Ranges are now clamped to the end
  (`fnc_rt_no_edram_wrap`).
- **Readback.** The game builds some textures on the GPU and reads them on the
  CPU: fighter clothing and the skin of created fighters, layer by layer through
  one scratch buffer. The new `smart` readback mode copies such results back
  immediately, so every layer gets its own result. Buffers the game resolves the
  same number of times every frame are copied one frame late, or not at all with
  `readback_resolve_smart_skip_steady`, which is off on Android.
- **Direct copies** (Fisticuffs). zorcerer reports that not copying them at all makes
  fighters and ropes vanish for a moment, so it takes more than counting. A
  destination written every frame now has its guest pages closed; a read opens
  them again and marks it as read by the CPU. What stays unread for 120 frames,
  with the same copies in each of them, is not copied back. It
  goes straight from the render target into the texture, or into its strip of a
  bigger one: colour with one image copy, depth with a compute shader. If a draw
  reads the skipped memory after all, that destination goes the long way again
  (`vulkan_direct_copies`, `copy_tracker.h`).

## Input

- **Controller drop-outs.** A pad that disconnects for a moment and comes back
  is hidden from the game for up to 3 seconds. The game used to pause the fight
  behind a reconnect prompt and could not recover.
- **Back button.** Presses are counted for the camera switch.

## Game code

`project/src`:

- **Frame rate** (`fnc_hooks.cpp`). The game builds a 30 Hz frame timer; the
  hook gives it the rate from `fnc_frame_rate` instead.
- **Camera behind your boxer** (`player_camera.cpp`). After the game's camera
  director finishes the camera for an update, the hook writes a camera behind
  your boxer's head, looking at the opponent. Before the next update the game's
  own values are put back, so the game's camera logic is not affected. The boxer
  positions come from the head bones the game's camera system tracks.
- **Profiler** (`fnc_profiler_posix.cpp`, launcher: Profiler). Logs where each game thread
  spends its time.

## The app and the game pack

The app holds everything that is not the game: the launcher, the SDK's runtime
(`librexruntime.so`) and its GPU part (`librexgpu-xenos.so`). The game's recompiled code and
`project/src` are in `libmain.so`, which only exists in the pack made on your PC. Both have to be
made against the same SDK headers, so the pack carries an id of them (`scripts/pack-ids.sh`).
Most changes are in the app, and reach a device as an update; a change to the recompiler, to
`project/` or to those headers needs a new pack.

The game runs in a process of its own (`:game`), because it ends its process when it quits.

## What the log says

`Fisticuffs/FNCReborn.log`, and one folder per run in `runs/`. `tools/log_summary.py <zip>` makes a
table of it.

| Tag | What it is |
|---|---|
| `[FNC-APP]` | App version, device, driver and game pack |
| `[FNC-PERF]` | Every 10 seconds: frame rate, passes and draws per frame, busiest threads, load, clocks, temperatures |
| `audio stats` | Every 5 seconds: silence inserted, sound queued, and how loud each channel was |
| `[FNC-FAULT]` | The game functions a crash happened in |
| `[FNC-PAUSE]` | The game was paused because another app covered it |
| `[FNC-SLOW]` | A picture that took 50 ms or more, and how many effects were new in it |
| `[FNC-GPU]` | Profiler: the graphics chip's time per frame, by effect (vertex and pixel shader) |
| `[FNC-STRIP]` | Profiler: how many draws come again for another strip of the scene |
| `[FNC-REF]` | The referee is being hidden |
| `[FNC-UNLOCK]` | Which locked fighters are from the story, and unlocked |
| `[FNC-DLC]` | What happened to each DLC package |

## Title update 2

The game pack is made from the disc's program with title update 2, and holds the update
(`default.xexp`) as well, because the program that is loaded has to be the one that was recompiled.
`GamePack.applyUpdate` puts it next to `default.xex` before each start.

`fnc_unlock.cpp` answers the game's checks for locked fighters: one in the game's table
`boxer_unlockable`, so one that is earned by playing, is unlocked. The setting is
`fnc_unlock_story` in the settings file.

## This fork's SDK patches

In `patches/fisticuffs/`, each with its reason and measurement at the top:

- **Audio queue** (`audio-queue.patch`). Android may take two device buffers at once; the queue is
  now sized for that. It held half, and the rest played as silence.
- **Presenter format** (`presenter-format.patch`). The final drawing step was built again at every
  repaint, because the format it was made for was never stored.
- **Memory order** (`memory-order.patch`). The game's memory barriers are compiled in. The SDK
  leaves them out, because x86 processors keep the order by themselves; ARM ones don't.
- **Whole voices** (`whole-voices.patch`). Two threads could decode the same sound. The game's went on while the
  other was still at it, and mixed a sound that wasn't there yet. Now it waits. Also, after a gap one more frame
  of sound is kept queued, up to four.
- **Stereo sound** (`stereo-sound.patch`). Android's low-latency mode and smaller buffers, the game's
  bass channel mixed in, and less of its echo channels. "Punch sound" acts on sudden jumps in
  loudness: for a moment the low end goes down and 1 to 4 kHz comes up.
- **Clean sound** (`clean-sound.patch`). Loud moments are turned down instead of cut off, and a gap fades out
  and in instead of clicking.
- **Select button** (`back-button-count.patch`). The camera switch works on Android.
- **Quitting** (`quit-finished-threads.patch`). Threads that have already ended are no longer asked to,
  which made Android abort the app.
- **Fault report** (`fault-report.patch`). A bad memory access ends the app and logs the game
  functions it happened in, instead of being tried again forever.
- **Pause in the background** (`pause-in-background.patch`). While another app covers the game, its
  clock stops and its threads wait. Afterwards the picture goes to the window's new surface.
- **Kept effects** (`keep-effects.patch`). Shaders and pipelines are stored and prepared at the next
  start. On Android the SDK read its own files from the end and found nothing.
- **Hidden referee** (`hide-referee.patch`). Leaves out the draws of his vertex shaders, and those of
  his shadows, which use the same vertices. The game still runs him.
- **Scene once** (`scene-once.patch`). The scene comes in three strips, each with all of its draws. It is drawn
  once at full height; see [PERFORMANCE.md](PERFORMANCE.md#strips).
- **Quick copies** (`quick-copies.patch`). Pictures as wide as the screen or half of it are watched for 9 frames
  instead of 150 before they take the short way; see [PERFORMANCE.md](PERFORMANCE.md#which-pictures-does-the-game-read-itself).
- **Strips together** (`strips-together.patch`). All strips of a picture are copied the same way, or red and blue
  are swapped in some of them.
- **Sound first** (`sound-first.patch`). The thread that decodes the game's sounds gets Android's priority for audio.
- **Textures in use** (`textures-in-use.patch`). When a texture changes, a draw checks only those it uses.
- **Free handles** (`free-handles.patch`). The search for a free handle begins at the lowest free one.
- **The table's own lock** (`table-lock.patch`). Events, files and threads are looked up under a lock of their own, not the engine's
  global one, which the graphics thread holds while it protects memory.
- **Refresh when needed** (`refresh-when-needed.patch`). What the graphics chip has a copy of stays known from frame to frame, until the game writes to
  it, or takes or frees graphics memory. A few pages a frame are checked for a missed write.
- **Watch ahead** (`watch-ahead.patch`). When a block of memory was written to and is used again, everything in it that was watched for
  writes before is watched again in one step.
- **Pass after a move** (`pass-after-move.patch`). A draw starts a pass of its own after a move into the same
  target. It used to go on in the move's, which lacks the other targets.
- **Less processor work** (`less-processor-work.patch`). Fewer locks, registers copied in runs, and a calmer
  loop where the game waits for its next step.
- **Uploads before the pass** (`uploads-before-pass.patch`). Memory a draw needs is copied in front
  of the open render pass when no draw of that pass reads it, instead of cutting the pass in two.
