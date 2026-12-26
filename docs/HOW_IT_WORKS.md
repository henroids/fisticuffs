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

In `patches/fisticuffs`:

- **Vectors without a length** (`zero-length.patch`). The game divides a vector by its length (`vrsqrtefp`) without checking for zero, and got 0 * infinity, which is no number. Now the result for 0 is very large but finite, so such a vector stays zero.
  All other results are the same as before, checked for every positive number. If a broken number comes from somewhere else, `[FNC-NAN]` in the log names the place in the game's code it reached first.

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

## Changes that could affect the picture

These leave work out, or do it another way. If a venue or a fighter looks wrong, switch them off one at a time, from the top. Each switch counts from the
next start of the game. Those marked "file" are lines in `Fisticuffs/FNCReborn.toml`.

| Change | What could look wrong | Switch it off | Seen on the owner's devices |
|---|---|---|---|
| Direct picture copies, and overwritten moves left out (`fewer-copies-and-moves.patch`, `quick-copies.patch`, `strips-together.patch`) | Wrong colours, an old picture on a screen, clothes or skin | **Settings › Advanced › Direct picture copies**. The moves: file, `vulkan_skip_overwritten_moves = false` | A face was orange in build 33 and the top third blue in 41. The blue was fixed in 42, the orange most likely in 70 |
| The scene drawn once instead of in three strips (`scene-once.patch`) | Something missing or doubled in one third of the picture | **Settings › Advanced › Draw the scene once** | Fine since 42 |
| A draw checks only the textures it uses (`textures-in-use.patch`) | A wrong or old texture | No switch | Fine since 42 |
| Shapes the graphics chip already has aren't looked through again (`refresh-when-needed.patch`) | An old or torn shape, a boxer or rope missing | File: `clear_memory_page_state = true` | Nothing seen in 58 to 66. On all the time since 71, which is new |
| Drawing only inside the game's own limits (`rexglue-sdk-vulkan-bound-draw-area.patch`) | Something cut off at an edge | **Settings › Advanced › Bound render areas** | On in all tests, nothing seen |
| Unchanged memory isn't sent again (`rexglue-sdk-vulkan-render-passes.patch`) | An old shape or texture | File: `vulkan_shared_memory_skip_unchanged = false` | On in all tests, nothing seen |
| Texture readback on "careful" (`rexglue-sdk-vulkan-smart-readback.patch`) | Clothes and skin of created fighters | **Settings › Advanced › Texture readback**: full | On in all tests, nothing seen. The other choices are untested here |
| Occlusion queries are not asked (`rexglue-sdk-android-perf-defaults.patch`) | Something shows that should be hidden | Switch **on**: **Settings › Advanced › Occlusion queries** | Off in all tests, nothing seen |
| The referee is hidden (`hide-referee.patch`), only if you chose it | Somebody else missing | **Settings › Referee** | Fine in 19 and 22 |

Upscaling and the graphics driver change the whole picture, not one thing in it. Red lights, flicker and black screens were the driver's doing: try another one first.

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
| `[FNC-NAN]` | A broken number (NaN) reached this address in the game's code. Each place once; the first new one is closest to the cause |
| `[FNC-BOXER]` | Where the boxers' heads are (feet), and how often one had no usable position |
| `[FNC-UNLOCK]` | Which locked fighters are from the story, and unlocked |
| `[FNC-DLC]` | What happened to each DLC package |

## Faults we have seen

What it looks like, what it was, and the build that fixed it. "Open" means that it can still happen. What a player can do is in the
[install guide](INSTALL.md); which shortcut to turn off for a wrong picture is [above](#changes-that-could-affect-the-picture).

| What you see, or what the log says | Cause | Fixed in build | More |
|---|---|---|---|
| Red and blue swapped in the top third of the picture (both handhelds) | Two ways of copying left the two colors in different order, and the first strip of the scene went another way than the others | 42 | [42](DEVLOG.md#build-42) |
| Red lights flare on the Duo, gold on the console | Turnip's shader translation loses a value on the Adreno 722. One driver switch, `noearlypreamble`, prevents it | 46, one switch since 47 | [46](DEVLOG.md#build-46), [47](DEVLOG.md#build-47) |
| Orange face, from a distance all of it, from close by only the edges (build 33) | Thought to be a copy back to memory that was left out. More likely the same fault as the stripes below: it came back later | 70 | [34](DEVLOG.md#build-34), [35](DEVLOG.md#build-35) |
| Orange head, the same look (build 50) | Most likely the same fault as the stripes below | 70 | [51](DEVLOG.md#build-51) |
| Stripes on the ring's canvas from some distance on, skin and trunks with dotted, sharp-edged patches, an orange face (Duo only) | Most likely: the graphics chip unpacks a small version of a texture with a value left over from the size before. The game's memory is right (69). A drawing made with that fault shows the same stripes. Two faults in ReXGlue were repaired on the way (68, 69) but weren't the cause | 70 | [70](DEVLOG.md#build-70) |
| Black screen after another app covered the game, sound goes on; `BufferQueue has been abandoned` | Android throws the window's surface away, and the game drew to the old one | 28 | [28](DEVLOG.md#build-28) |
| No boxers and no ropes after a rematch; the commentary runs, `[FNC-BOXER]` says `nan` | Most likely a division by zero in the game's animation: the axis between two directions that are exactly the same has no length. The broken number spreads through physics and bones | 72, with a new game pack. Not confirmed | [72](DEVLOG.md#build-72) |
| Duo at 27 to 29 FPS, and the commentary crackles | The screen at 120 Hz. Has to be set to 60 Hz in Android; the app asks for it, but Android doesn't follow | Open, a setting | [57](DEVLOG.md#build-57), [56](DEVLOG.md#build-56) |
| About 28% of the sound is silence (`audio stats` far below 187.5 frames a second) | Android empties two buffers almost at once, and the queue was shorter than that | 14 | [14](DEVLOG.md#build-14) |
| No sound at all, then a crash minutes later (build 14) | Probably the memory barriers that were left out when the game was recompiled. Not seen since | 17, with a new game pack | [17](DEVLOG.md#build-17) |
| Sound comes late | Android's music path and long queues | 17 and 28 | [17](DEVLOG.md#build-17), [28](DEVLOG.md#build-28) |
| Freeze when the break between rounds is skipped (build 23) | A write to an empty address by the game's file thread, repeated forever. Why is not known. The app now closes and writes `[FNC-FAULT]` | Open, seen once | [24](DEVLOG.md#build-24) |
| Crash on quitting | Android stops an app that asks for the ID of a thread that has ended | 16 | [16](DEVLOG.md#build-16) |
| Single long pictures, `[FNC-SLOW]` with new effects | The graphics chip's code for an effect was made anew in every game, as nothing was kept | 29 | [29](DEVLOG.md#build-29), [30](DEVLOG.md#build-30) |

## Title update 2

The game pack is made from the disc's program with title update 2, and holds the update
(`default.xexp`) as well, because the program that is loaded has to be the one that was recompiled.
`GamePack.applyUpdate` puts it next to `default.xex` before each start.

`fnc_unlock.cpp` answers the game's checks for locked fighters: one in the game's table
`boxer_unlockable`, so one that is earned by playing, is unlocked. The setting is
`fnc_unlock_story` in the settings file.

## The SDK patches of the port

From FNC Reborn (`rexglue-sdk.patch`) and FNC Reborn Android. They come before this fork's own, in the order of `patches/series`:

| Patch | What it does |
|---|---|
| `rexglue-sdk-posix-vulkan.patch` | Makes the engine right on Linux and Android: texture brightness, noticing writes to memory, waits, the clock |
| `rexglue-sdk-vulkan-smart-readback.patch` | The "careful" readback, see [GPU](#gpu) |
| `rexglue-sdk-fsr1.patch` | FSR 1 and CAS upscaling |
| `rexglue-sdk-vulkan-render-passes.patch` | Unchanged memory isn't sent again, which halved the passes per frame. The timer for graphics work |
| `rexglue-sdk-utility-drives.patch` | The console's drives for instant replays |
| `rexglue-sdk-android.patch` | Android itself, remapped buttons, the sound options |
| `rexglue-sdk-audio-pacing.patch` | Hands the game's sound back at an even pace |
| `rexglue-sdk-touch-pad.patch` | The on-screen controls |
| `rexglue-sdk-optional-vertex-stores.patch` | Runs on chips that can't write memory from vertex shaders |
| `rexglue-sdk-frame-generation.patch` | The connection for frame generation |
| `rexglue-sdk-android-idle-waits.patch` | The main and graphics threads sleep when there is nothing to do |
| `rexglue-sdk-early-submission.patch` | Sends the graphics work in parts. An experiment, off |
| `rexglue-sdk-vulkan-message-limit.patch` | Repeated messages of the driver aren't all written to the log |
| `rexglue-sdk-vulkan-transfer-area.patch`, `rexglue-sdk-vulkan-bounded-transfers.patch` | Measure moves and clears, and can limit their size. Off |
| `rexglue-sdk-vulkan-bound-draw-area.patch` | Passes only as big as what is drawn |
| `rexglue-sdk-android-perf-defaults.patch` | Android's starting values |
| `rexglue-sdk-dlc-license.patch`, `rexglue-sdk-live-profile.patch` | DLC from your own packages counts as bought |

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
- **Fewer copies and moves** (`fewer-copies-and-moves.patch`). Finished pictures go straight into the texture that shows them, and what a draw replaces anyway is
  neither moved nor cleared the long way; see [PERFORMANCE.md](PERFORMANCE.md#copies).
- **Graphics timer** (`gpu-time.patch`). With the profiler on, the log says which draws take the graphics chip's time.
- **Scene once** (`scene-once.patch`). The scene comes in three strips, each with all of its draws. It is drawn
  once at full height; see [PERFORMANCE.md](PERFORMANCE.md#strips).
- **Quick copies** (`quick-copies.patch`). Pictures as wide as the screen or half of it are watched for 9 frames
  instead of 150 before they take the short way; see [PERFORMANCE.md](PERFORMANCE.md#which-pictures-does-the-game-read-itself).
- **Strips together** (`strips-together.patch`). All strips of a picture are copied the same way, or red and blue
  are swapped in some of them.
- **Sound first** (`sound-first.patch`). The thread that decodes the game's sounds gets Android's priority for audio.
- **Sound on fast cores** (`sound-on-fast-cores.patch`). That thread also stays off the slowest kind of core. It checks about once a second, because Android can take it back. `[FNC-CPU]` in the log.
- **Textures in use** (`textures-in-use.patch`). When a texture changes, a draw checks only those it uses.
- **Free handles** (`free-handles.patch`). The search for a free handle begins at the lowest free one.
- **Watched before loaded** (`watch-before-load.patch`). The engine notices the game's writes by protecting memory: the first write to a protected page ends the protection of up to 256 KB around it and
  marks the textures there as old. A texture used to be entered as watched only after it was loaded. A write in between, by any thread and to any page nearby, then left it with old data and without
  protection for good. Now it is entered first, and such a write has it loaded again.
- **Memory taken again** (`memory-taken-again.patch`). Freeing memory gave the lock back halfway, and the graphics thread could enter it as watched at that moment, without any protection. And free memory
  can't be watched, but could be read for a texture, which then counted as current. The lock is held to the end now, and what the graphics chip has of memory just taken counts as old. The same since build 71 for memory
  the game closes for writing and opens again, or puts away and brings back.
- **Refresh when needed** (`refresh-when-needed.patch`). The engine used to forget after every frame which memory the graphics chip has, and looked through some 360 pieces again. For shapes it now goes on with what is there, about
  80 pieces a frame. Each frame it compares 32 pages, and if a write was ever missed it says so (`[FNC-WATCH]`) and goes back to the old way.
- **Texture check** (`texture-check.patch`). A safety net: up to 512 KB of textures in use are compared with the game's memory each frame, in turn. One that differs twice in a row although it counts as current
  is loaded again and named in the log. `[FNC-TEX]` also says every 300 frames how many were compared.
- **Copies are writes** (`copies-are-writes.patch`). The driver is told that a finished picture was written to the shared memory, not read, as in Xenia Canary.
- **One after another** (`one-after-another.patch`). A compute shader waits for the one before it. On the Duo a texture's sizes, unpacked at the same time, seem to mix up their values. Since then 8,227 textures were compared in the chip and none was wrong.
- **Picture check** (`picture-check.patch`). Each compressed texture is read back from the graphics chip once after loading and compared with what the processor makes of the same memory. A wrong one is loaded again. Once one was right three times in a row, only every 16th load is compared. `[FNC-PIC]` in the log.
- **The table's own lock** (`table-lock.patch`). Events, files and threads are looked up under a lock of their own, not the engine's
  global one, which the graphics thread holds while it protects memory.
- **Pass after a move** (`pass-after-move.patch`). A draw starts a pass of its own after a move into the same
  target. It used to go on in the move's, which lacks the other targets.
- **Less processor work** (`less-processor-work.patch`). Fewer locks, registers copied in runs, and a calmer
  loop where the game waits for its next step.
- **Uploads before the pass** (`uploads-before-pass.patch`). Memory a draw needs is copied in front
  of the open render pass when no draw of that pass reads it, instead of cutting the pass in two.
