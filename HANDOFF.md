# Hand-off: Fisticuffs, a Fight Night Champion Android fork (henroids/fisticuffs)

A briefing for the assistant (or developer) starting the new project. It covers the
goal, the owner's rules, what the upstream Android port already does, what the
Table Tennis port (black-mesa-tennis) learned on the same SDK and the same devices,
which of those lessons should carry over, and a test plan in priority order.

**Fisticuffs** is this fork's name (a fork of `zorcerer/fncreborn-android`). Since build 1
the app has its own name, application ID and storage folder, and since build 2 its own icon
(since build 66 one boxing glove in solid amber dots (`#CA9236`) on `#151A1D`, the one of `BulbBoard.java` mirrored; before, a pair, in the manner of the Sunflower
Seeds logo: `tools/logo/logo.png`; every size comes from `tools/logo/make_logo.py`).
The launcher has the Sunflower Seeds "Scoreboard" look since build 10 (`Ui.java`,
`BulbBoard.java`): bulb board, purple strip, scoreboard cells, mint for the main button and the
focus. Written new here (Sunflower Seeds is GPL). New screens and pop-ups should follow it.

**Status (build 74; the pack since 72 has the repair for the rematch, 73 keeps the sound on fast cores, 74 lets the PC make packs again: build 54's graphics engine, repairs for damaged textures (`watch-before-load`, `memory-taken-again`, `copies-are-writes`, `texture-check`, `one-after-another`, `picture-check`), shapes kept between frames (`refresh-when-needed`), and a request for 60 Hz; the numbers are build 62's):** 29.9 FPS in the ring on all three devices: Thor 14.6 ms of graphics work per picture and 224% of a core,
Duo 24.5 ms (build 54) and 300%, Sony 265%. All numbers: `docs/TESTS.md`. Steps 1, 2, 4 and 7 of the plan are done.

| Topic | Where it stands |
|---|---|
| **The Duo's slow spells** | **Solved: the screen at 120 Hz.** The owner switched to 60 Hz in the middle of a session and they stopped at that moment (`docs/TESTS.md`). In a log they show as `SDLThread` at about 20% in the ring instead of 11%. Judge builds on the Duo at 60 Hz only; builds 50, 51, 52 and 55 were judged at 120. Build 57 asks Android for 60 Hz during the game and writes the real rate to `runs/<run>/screen.log` (`ScreenRate`). On the Duo with 120 Hz set in Android nothing helps, also not build 59's request with the game's surface: he has to set 60 Hz himself |
| Sound | No gaps. The Thor refuses Android's low-latency mode. The owner likes "Punch sound: Fleshy" |
| Crash and lost sound (build 14) | Memory barriers compiled in since the pack of build 17. Not seen again |
| Freeze when skipping the break between rounds (build 23) | `rwfilesys` writes to address 0 right after the replay files are deleted. Cause unknown: read `[FNC-FAULT]` when it happens again |
| Referee, pause in the background, camera | Work |
| Title update 2 (build 31) | Works. Codegen from default.xex + default.xexp; manifest and hook addresses from [FNCReborn-TU2](https://github.com/bjarnimaron/FNCReborn-TU2), credited in NOTICE. The two addresses it doesn't have (GPU wait `82CE8110`, surfaces `82CDDA70`) are in `fnc_hooks.cpp` since December 25; before, only a PC with an older pack's code could build one. Pack 62, built that way, works on the Duo |
| Story fighters unlocked (owner's request) | Works, 16 of them. `fnc_unlock.cpp`: fighters in `boxer_unlockable`. What was sold comes from his own packages; the Legends Pack also needs its commentary files unpacked (see that project's notes) |
| Stutters | Solved in 29: effects are kept between games (`keep-effects.patch`). Left: one picture shown twice every 24 s |
| Graphics work | Copies, moves, clears and the three strips are done (`docs/PERFORMANCE.md`). What remains: an own renderer (5.4) |
| Processor | The job threads spend a third of their time in the system's sleep and wake calls. Keeping shapes between frames saves about 4% on the Duo, 1 to 3% on the Thor; back since 71, now without the pause of 300 frames. Confirmed on the Duo and the Thor: 300 of 300 frames, 65 uploads, nothing missed. Keeping textures, too (50), adds nothing. Waking one thread instead of all saved nothing in the game |
| **Damaged pictures (Duo; 33, 50, 66 to 69)** | Canvas, vests, skin and trunks, orange heads: one fault. Only the small versions of textures. **Not in memory:** in 69 `[FNC-TEX]` compared some 25,000 times, 0 differences, and the skin was damaged. So it happens while the graphics chip unpacks. 70: `one-after-another.patch` and `picture-check.patch`. **Solved:** three fights with 70, 14 minutes each on the Duo and the Thor with 71, `[FNC-PIC]` 11,880 compared, 0 wrong. If it comes back, read `[FNC-PIC]`. Wrong ones listed: which sizes, how many blocks, whether loading again helped. None listed and the picture still damaged: the texture is right in the chip, so look at how it is drawn (sampler, driver version, `TU_DEBUG`) |

Every round
is in `docs/DEVLOG.md`; keep it, the tables in
`README.md` and this file current with every build. `tools/log_summary.py` makes the numbers.

Written 2026-12-22, from upstream `zorcerer/fncreborn-android` at `b85fed5` (v2.0.2,
2026-12-14) and `henroids/black-mesa-tennis` at `a610103` (Table Tennis v108,
renderer branch `1262a42`).

---

## 1. Goal and constraints

- **Goal:** improve the existing Android port of *Fight Night Champion* (Xbox 360,
  2011) as much as possible on the owner's devices: lower GPU and CPU load (cooler,
  steadier frame rate), smoother play, and playable on more devices, without
  trading away visuals.
- **Where it started (upstream's own numbers, not ours; ours are in README > Status):**
  - Snapdragon 8 Gen 2 class (Adreno 740, Mesa Turnip), default settings: **30 FPS in the ring**.
  - Mid-range Adreno 7-series: **15-20 FPS in fights**. Upstream's own Retroid Pocket Duo
    (Adreno 722, Turnip "automatic", 1280x720, PGO build) measured
    **55 → 48 ms GPU time per ring frame, 16.6-17.6 → 18.0-19.2 FPS** with its last fix.
  - Mali-G57 MC2 / G76 MC4: about 3 FPS (GPU emulation is the limit).
- **The 30 FPS question (owner decision, open).** The game's frame timer *is* its
  simulation step: `project/src/fnc_hooks.cpp` changes the 30 Hz frame timer
  (`sub_822A9570`, constant at `0x82008430`) to `fnc_frame_rate`. Upstream reports that
  above 30 the fight logic runs more often and **knockouts happen noticeably more
  often**. So 60 FPS is not just a matter of GPU speed. Options: (a) keep 30 and make it
  cheap and rock-steady (recommended first target); (b) research decoupling rendering
  from the simulation step (game-specific, unknown size); (c) frame generation, which
  upstream already ships (lsfg-vk, adds roughly 50-80 ms of input lag; the owner
  previously judged it a poor fit for Table Tennis).

## 2. Owner and working rules (carried over from the Table Tennis project)

- **Owner:** `@henroids` on GitHub; his real name stays out of all public files. Not a programmer. He builds in **Windows 11 →
  WSL2 Ubuntu 24.04**, tests on his own devices, and sends back log zips and
  screenshots. The assistant writes all code, commits and pushes; the owner only pulls,
  builds, installs and tests.
- **Legal rules (strict):**
  - Never put game code or data in the repo: no ISO, XEX, `.big` files, generated
    (recompiled) sources, `.so` files or APKs. The one APK that is published is the app
    release (since build 12), which GitHub builds from this source without any game code.
  - The owner uses his own legally obtained disc. **Never share or ask him to upload the
    game pack** (`Fisticuffs-game.zip`, `libmain.so`): it is recompiled game code. The same goes for the APKs on
    upstream's Releases page. No links to game files.
  - Don't reproduce commercial artwork (cover/box art) in the app or docs.
- **Licence:** upstream is **Apache-2.0**, based on FNC Reborn by Whompay (Apache-2.0).
  Keep `LICENSE` and `NOTICE`, credit **"FNC Reborn by Whompay"** and **"FNC Reborn
  Android by zorcerer"** and **"FNCReborn-TU2 by bjarnimaron"** (README, NOTICE and the app's
  About section), and add a line to NOTICE for this fork's changes.
  black-mesa-tennis is GPL-3.0, but its SDK fixes (`patch_sdk_vulkan_fixes.py`) were
  written for the owner in that project, so they can be re-implemented here under
  Apache-2.0. Don't copy anything that came from the MCLA Android port (GPL-3.0) or
  from the NFS Carbon recomp (no licence: ideas only).
- **How to report to the owner:**
  - Plain language, short.
  - Results tables that always state **device, GPU driver and settings** next to each
    number.
  - "What to run next" as numbered steps, with one build command.
- **Don't ask permission between test rounds** ("just set up the next test"). Ask only
  for real decisions (visual trade-offs, 30 vs 60, anything irreversible).
- **Lower load counts even at the same FPS.** Track GPU busy % × clock, app CPU % and
  temperatures in every test, not just FPS.
- **No trading visuals for speed** unless the owner agrees after seeing screenshots.
  Anything that skips or changes drawing stays switchable (Table Tennis used one
  launcher switch, "Hidden passes: Skipped / Drawn") and is listed in a visual-risk
  table in the docs.
- **Clean up as you go**, as the owner asked for again on 2026-12-22. `tools/check_repo.py`
  runs on every push and before every app build, and stops them at unused code, resources and
  files, broken links, or a build without a DEVLOG entry. Experiments run through **one temporary launcher "Test"
  row**; the build that reports a result removes the experiment's code, switches,
  counters and the row. Only fixes that measurably help, and diagnostics that are
  actually read, stay.
- **Logs with no comment from the owner mean "looked fine".** He says so if something
  looked wrong.
- **Keep upstream mergeable where practical.** Upstream is active (91 commits in two
  weeks). Put our SDK changes in their own patch files, not edits to upstream's, so new
  upstream releases can be merged. Changes that work could go back to zorcerer as pull
  requests (owner's choice).

## 3. Devices

| Device | Chip / GPU | Driver used for Table Tennis | Notes |
|---|---|---|---|
| **AYN Thor** (main test device) | Snapdragon 8 Gen 2, Adreno 740 | Turnip Gen8 **V39** (V38 also good) | Android 13, KGSL. GPU busy % and clock are readable (`/sys/class/kgsl`). Same class as upstream's "30 FPS in the ring" device. Dual screen. |
| **Retroid Pocket Duo** | Dragonwing Q-7790, Adreno 722 | Turnip **Duo v5.1** (fastest of three in build 32: 16.2 FPS, Gen8 V39 15.4, system 15.1; no crashes) | Android 16. Same device upstream tunes on (with Turnip). For Table Tennis, Turnip builds (Turnip-Duo v5.1, Gen8 V38/V39, mrpurple T30) crashed with `VK_ERROR_DEVICE_LOST` at the first serve; the system driver worked. The direct-copy fixes (F17/F18) are suspected but were never isolated. GPU busy % not readable (SELinux). |
| Sony Xperia 1 V | Snapdragon 8 Gen 2, Adreno 740 | Turnip V39 | Throttles hard (big cores 2.8 → 1.4 GHz in 8 minutes in Table Tennis). GPU load not readable. Fisticuffs build 52: 29.9 FPS for 11 minutes in the ring, big cores down to 1.9 GHz, 17 commentary breaks in all. |
| Samsung Galaxy S22 Ultra (SM-S908U) | Snapdragon 8 Gen 1, Adreno 730 | — | Not used for testing yet. |
| Xiaomi Mi Mix 3 | Snapdragon 845, Adreno 630 | — | Owner won't play on it. |

Turnip builds the owner has: https://github.com/StevenMXZ/Adreno-Tools-Drivers/releases
(Gen8 V37/V38/V39), Turnip-Duo v5.1, mrpurple T30.

## 4. Upstream: what the port is and does

### 4.1 Lineage

1. **FNC Reborn** (https://github.com/whompay/FNCReborn, Apache-2.0): native Windows
   port on **ReXGlue SDK v0.10.0** (commit `c94f5ebdcb3c9d1a460ca48e04f9758448f8d518`,
   the same SDK version as Table Tennis), Direct3D 12. It adds:
   - **Recompiler config:** `config/fnc_manifest.toml` lists 715 functions static
     analysis misses.
   - **Recompiler fixes** (`patches/rexglue-sdk.patch`, `src/codegen/builders/vector.cpp`):
     fused `vmaddfp`/`vnmsubfp` (separate multiply and add rounded twice, which produced
     0/0 NaNs that made fighters vanish), `vexptefp` range, and in-place
     `vpkuhus`/`vpkuwus` (green blocks in videos).
   - **Kernel fixes:** 64-bit kernel arguments (saves weren't found), console signature
     calls, sign-in notifications to all listeners, a system-heap page pool, wait loops
     that back off to short sleeps, and the USB camera module.
   - **GPU fixes:** nested command buffers, unknown packets skipped, GPU thread woken
     when work arrives, EDRAM ranges clamped (black knockouts and replays,
     `fnc_rt_no_edram_wrap`), **smart readback** (see 4.4).
   - **Input fixes:** controller drop-outs hidden for up to 3 s.
   - **Game hooks:** frame timer (`fnc_frame_rate`), camera behind your boxer, DISPLAY
     settings tab (Windows only, patches `fe.big`), FPS overlay, crash reports and a
     sampling profiler.
2. **FNC Reborn Android** (https://github.com/zorcerer/fncreborn-android, Apache-2.0,
   **this fork's parent**): ARM64 Android port with the Vulkan backend. Its Android
   platform code comes from Buku313's BSD-licensed SDK fork
   (https://github.com/Buku313/rexglue-skate3-android). Tested by its author on a
   **Retroid Pocket 6** (8 Gen 2) and a **Retroid Pocket Duo**. Releases v0.1.1 → v2.0.2,
   2026-12-06 → 12-14.

### 4.2 Build (Linux / WSL)

See `docs/BUILDING.md`. The Windows files of FNC Reborn were removed in build 15 (if an
upstream merge brings changes to them, delete them again). Those of `project/` went in build 17.

```sh
scripts/setup-linux.sh /path/to/extracted-game   # SDK (patched, linux-amd64), codegen, Linux build
scripts/install-android-sdk.sh                   # Android SDK + NDK r27c, once (accepts licences)
scripts/build-android.sh pack                    # game pack → dist/Fisticuffs-game.zip
scripts/build-android.sh app                     # app without the game → dist/Fisticuffs-app.apk
```

- **Game files:** the folder with `default.xex` and `databigs`, extracted from the ISO
  with `tools/xiso_extract` (C++, handles XISO and full XGD dumps). Only one disc
  version works: **Fight Night Champion (USA, Europe), disc**. The PC build also takes `default.xexp` from title update 2 (SHA-1
  `f0b4ee711583f7d34c00f246eb71838a4bfc2783`). `default.xex` must have
  SHA-1 `498796af783f0d598bbda166b6bc8d518edf8428` (16,887,808 bytes). The ISO's
  SHA-256 depends on the dump method. **Check the owner's disc first.**
- **Needs:** clang **19+** (the SDK uses `std::expected`; Ubuntu 24.04's default clang
  is 18, so set `CC`/`CXX` to clang-19), CMake, Ninja, Git, JDK 17+, curl, unzip,
  ~20 GB of disk space. Recompiling needs a lot of RAM (upstream says 16 GB is the
  practical minimum for the Windows build); in WSL, check the memory limit in
  `.wslconfig`.
- **Pinned extras:**
  - libadrenotools `8fae8ce` (custom driver loading).
  - lsfg-vk-android `437208a` (v1.0.6-android, MIT; later lsfg-vk versions are not MIT,
    don't move past 1.0.x).
  - Gradle 8.9, `android-33` minimum.
- **PGO:** `FNC_PGO=generate` records a profile; `FNC_PGO=use FNC_PGO_PROFILE=<.profdata>`
  uses it. Upstream's release builds are PGO'd.
- **App:** `io.github.fncreborn.android`, minSdk 33, targetSdk 34. It needs "All files
  access" (`MANAGE_EXTERNAL_STORAGE`), installs about 5.5 GB of game files into private
  storage, and keeps saves, settings and `FNCReborn.log` in a shared `FNCReborn` folder.
- **Changed in this fork (build 1):**
  - `bash scripts/build.sh [disc.iso]` does everything and copies `Fisticuffs-game.zip` to the
    Windows Downloads folder. `bash scripts/use_version.sh N` goes back to build N.
  - `scripts/stage-sdk.sh` applies `patches/series` to a clean SDK copy every build, stops
    at any failure, and updates only changed files. Our patches: `patches/fisticuffs/`.
  - `applicationId` is `io.github.henroids.fisticuffs` and the folder is `Fisticuffs`, so
    upstream's app can stay installed for A/B comparisons. `versionCode` stays 1 so that
    older builds install over newer ones without losing the installed game.
  - "Export logs" (Play tab) puts a zip in Download: the last 12 runs (`runs/<date>/` with
    the log and `run.txt`: build, device, driver, all settings), `sessions.txt`, logcat and
    Android's reasons for the last app exits. Never game files, saves or audio.
  - New log line `[FNC-PERF] load:` with app CPU % and GPU busy %, MHz and busy x clock,
    sampled every second.
- **App and game pack are separate (build 12):**
  - *App* = Java, `librexruntime.so`, `librexgpu-xenos.so`, driver hooks. Built by
    `.github/workflows/release-app.yml` when `FISTICUFFS_BUILD` changes on `main`
    (the only branch), published as release `f<N>`, offered by `Updater.java` at start.
    The commit's message is the "what's new" text. Signed with the secret
    `FISTICUFFS_KEYSTORE_B64` (`scripts/make-signing-key.sh`; the owner has the file).
  - *Game pack* = `libmain.so` (recompiled game + `project/src`). Only built on the
    owner's PC by `build.sh`, imported in the app (`GamePack.java`), never published.
  - So **SDK `.cpp`, shader and Java changes reach him by an app update alone**. A change
    in the SDK's `include/`, other than `rex/graphics`, changes the `abi` id (`scripts/pack-ids.sh`) and he must run
    `build.sh` again: batch those and tell him. Changes in `project/` only make the pack
    "older"; it keeps working.
- **Audio gaps on the Thor (build 14):** `[apu] audio stats` showed 134 of 187.5 frames/s
  played and ~266 silent frames per 5 s in every run, menus included, at a steady 30 fps.
  Cause: Android takes two device buffers (16 frames) almost at once, the queue held 8.
  `fisticuffs/audio-queue.patch` sizes it from the buffer (24 then; 12 since build 17, with a smaller one). Healthy: ~187 frames/s, 0 silent. Worth reporting upstream.
- **Leaving the game (build 13):** Back or Select + Start opens "Quit to the menu?"
  (`GameActivity.askToQuit`), as in Black Mesa Tennis. The SDK ends the process on quit, so
  `GameActivity` runs in its own process, `:game`: static fields are not shared with the
  launcher, and only the launcher may write shared preferences.
- **Logs (build 12):** with a GitHub key set in Settings, each finished run is sent to the
  private repository `henroids/fisticuffs-logs` as `logs/Fisticuffs-logs_<device>_<date>.zip`
  (`LogUpload.java`; same contents as "Export logs"). Read them there.
- **Upstream build bug found:** on a clean SDK, `vulkan-bounded-transfers` and
  `vulkan-bound-draw-area` do **not** apply in upstream's order (bounded-transfers needs
  transfer-area first), and its scripts skip them silently. They only go in when the build
  is run a second time. So a first build of upstream's source lacks the 55 → 48 ms fix. Our order is
  corrected, and matches upstream's tree after two runs exactly. Worth a pull request.
- **For baselines:** `build.sh` makes a non-PGO build, while upstream's releases are PGO'd.
  Don't compare our CPU numbers with theirs directly.

### 4.3 Upstream's SDK patch stack (order matters)

Applied by `setup-linux.sh`: `rexglue-sdk.patch` (FNC Reborn's) → `posix-vulkan` →
`vulkan-smart-readback` → `fsr1` → `vulkan-render-passes` → `utility-drives`.

Then by `build-android.sh`: `android` → `audio-pacing` → `touch-pad` →
`optional-vertex-stores` → `frame-generation` → `android-idle-waits` →
`early-submission` → `vulkan-message-limit` → `vulkan-bounded-transfers` →
`vulkan-transfer-area` → `vulkan-bound-draw-area` → `android-perf-defaults` →
`dlc-license` → `live-profile`. (Here: `patches/series`, with `transfer-area` before
`bounded-transfers`; see 4.2.)

| Patch | What it does (from its header/commits) |
|---|---|
| `posix-vulkan` | Texture exponent bias from fetch word 3 (= TT F1); write-watch faults and memory commits no longer parse `/proc/self/maps` (= TT F3); multi-object waits woken by signals (≈ TT F4); guest clock fix (time counted twice under load); Winsock ioctl codes |
| `vulkan-smart-readback` | D3D12 "smart" readback ported to Vulkan: per (address, length) count of resolves per frame; steady ones read one frame late from their own buffer pair; others synchronously |
| `vulkan-render-passes` | `vulkan_shared_memory_skip_unchanged` (default on): pages equal to their last upload aren't re-uploaded, so an empty upload no longer ends the pass (**~280 → ~135 passes per fight frame**); `vulkan_gpu_timing` (timestamps per pass kind, every 250 frames); `vulkan_frames_in_flight` (2 on Android); `vulkan_fence_poll` off on Android (each zero-timeout fence poll slept ~5 ms on Turnip/KGSL, "more than half of a 40 ms frame"; same finding as TT F5-F7); render-target creation log; `fnc_gpu_counters` |
| `vulkan-bound-draw-area` | Draw passes bounded to the guest scissor (on by default on Android): Duo 55 → 48 ms/frame |
| `vulkan-bounded-transfers`, `vulkan-transfer-area` | Optional bounding of transfer/clear passes; profiling of their areas |
| `early-submission` | Experimental `fnc_submit_every_draws` (launcher: 0 or 128); a fight frame has 800-1,000 draws |
| `android-idle-waits` | SDL main thread stops spinning (was a big core at 100%); GPU thread blocks after 16 spins instead of 500; pipeline-storage load is logged |
| `android-perf-defaults` | Host occlusion queries off; **shader/pipeline storage writes off** ("loads zero pipelines on the next launch" on Android); on again with our `keep-effects.patch` |
| `optional-vertex-stores` | Runs without `vertexPipelineStoresAndAtomics` (stock Mali) by skipping memexport vertex draws |
| `audio-pacing` | Game audio frames handed back one per 5.33 ms (fixed crackling and slow cutscenes) |
| `android` | Android platform, button remapping, audio options (stereo, buffer, stats, dump) |
| `fsr1`, `frame-generation` | FSR1/CAS present effect; lsfg-vk hook in the presenter |
| `utility-drives` | Mounts `cache:`/`cache0:`/`cache1:`/`scratch:` (instant replays) |
| `dlc-license`, `live-profile` | DLC from the owner's own LIVE/PIRS packages unlocks |
| `message-limit` | Repeated Vulkan debug messages throttled (Qualcomm's driver sent one per draw) |

### 4.4 Settings that matter (`android/app/src/main/assets/FNCReborn.toml`, launcher)

- **Defaults:**
  - `fnc_frame_rate = 30`, `vsync = false`, `resolution_scale = 1` (720p),
    `vulkan_frames_in_flight = 2`.
  - `swap_post_effect = "fxaa"`, `present_effect = "fsr"`.
  - **Graphics fixes the game needs:** `gpu_allow_invalid_fetch_constants`,
    `use_fuzzy_alpha_epsilon`, `gamma_render_target_as_unorm16`, `native_2x_msaa = false`,
    `readback_resolve = "smart"`, `primitive_processor_cache_min_indices = 1000000`.
  - **Texture cache:** soft 1024 MB, hard 2048 MB.
  - **Logging:** `fnc_perf_log = 10`.
- **Launcher, Advanced tab:**
  - GPU drivers (.zip), kept until deleted, chosen from a list (`GpuDriver`), and **Turnip rendering**: automatic / gmem / sysmem (`TU_DEBUG`).
  - MSAA (`fnc_msaa`, off by default: single-sample surfaces, no MSAA pass).
  - Occlusion queries, Shader storage, Bound render areas, GPU submission.
  - **Texture readback** (careful = default / fast / full). Fast makes the fighters and
    the ring ropes vanish briefly, and off breaks clothing and skin.
  - Frame rate counter, Performance hints (ADPF + big-core pinning), frame generation,
    audio recording, Profiler.
- **Already done upstream** (don't redo):
  - ADPF performance-hint sessions for the main, render, simulation and GPU threads.
  - Game, GPU, render and SDL threads pinned to the big cores.
  - Mesa shader cache dir set for Turnip (`MESA_SHADER_CACHE_DIR`, 512 MB).
  - The game's own MSAA off.

### 4.5 Upstream's diagnostics

- `[FNC-PERF]` line every 10 s in `FNCReborn.log`, for example:
  `19.8 fps | mem 2310 MB | GPU Commands 97% cpu7 | Main Thread 64% cpu6 | …`.
  It also logs CPU clocks and limits, **GPU busy % and MHz** where readable, temperatures
  including the battery, and a settings line.
- `fnc_profile = true`: `[FNC-PROF]` lines with the guest functions the busiest threads
  spend time in (call chains).
- `vulkan_gpu_timing`: GPU time per kind of render pass.
- `fnc_gpu_counters`: passes, draws, submissions, resolves, transfer draws, readbacks by
  kind.
- Tags: `[FNC-DLC]`, `[FNC-MEMEXPORT]`, `[FNC-60FPS]`, `[FNC-FRAMEGEN]`.

### 4.6 Upstream's known issues (README, v2.0.2)

Reported by upstream, **not seen on our devices**. Don't copy them into our README's "Known issues":
that list holds only what our logs or the owner showed.

- Android sometimes shows "isn't responding" while the game plays normally (tap Wait).
- Above 30 FPS knockouts happen more often.
- Sound is occasionally 1.5-2 s behind the picture (a fix was being tested).
- Texture readback "fast" makes fighters and ropes vanish briefly.
- Uninstalling removes the installed game files.
- From FNC Reborn: fighters can vanish for a moment after skipping an in-fight
  cinematic, some menu text flickers slightly, and the short cutscene after a fight
  shows nothing.

## 5. What the Table Tennis port learned (same SDK, same devices)

Repo: https://github.com/henroids/black-mesa-tennis (`HANDOFF.md`, `docs/DEVLOG.md`;
all SDK changes in `stage2/native/patch_sdk_vulkan_fixes.py`, whose header lists them).

Table Tennis results:

- **Thor** (Turnip V39, 720p, FXAA): **~20 → steady 60 FPS** in rallies, GPU **99% →
  ~82% busy at 680 MHz**, app CPU ~150% of a core.
- **Retroid Pocket Duo** (system driver, AA off): ~50-53 FPS in matches.

### 5.1 Fixes and whether this fork has them

| TT fix | What it does | Measured (Thor unless noted) | In FNC Android? | Carry over? |
|---|---|---|---|---|
| F1 | Texture exponent bias from fetch word 3 (upstream SDK #456) | correct textures | **Yes** (`posix-vulkan`) | — |
| F2 | Presenter stores its swapchain format, so the paint pipeline isn't rebuilt every frame (#507) | correct output, less work | **Yes**, build 15 | — |
| F3 | Write-watch faults don't re-parse `/proc/self/maps` (#441) | ~+30% | **Yes** | — |
| F4 | Multi-object waits sleep instead of spinning | freed a core | **Yes** (signal-woken waits) | — |
| F5-F7 | No zero-timeout fence queries on KGSL (each cost ~13 ms); GPU progress from a memory marker (`vkCmdFillBuffer` of the submission id); presenter's tracker skips young fences | 29 → 36 FPS | **Partly**: `vulkan_fence_poll` off on Android | Compare; the marker approach may still help |
| F8 | Present waits GPU-side; the UI thread no longer waits on the CPU for its paint | screen showed only ~22 of ~44 frames/s before | **Unknown**: check | **Check first** (count repaints vs game frames) |
| F9 | Texture re-conversion skipped when guest bytes are unchanged (XXH3); GPU-written textures not hashed; frequently changing textures reloaded without hashing | +1 FPS; GPU thread 64% → 47% of a core | **No** | **Yes**: GPU-command thread is the busiest thread in upstream's logs |
| F10-F12 | Game-specific: skip passes with no visible effect, and EDRAM render-target copies (EDRAM ownership transfers) | +2, +0.5, +1.4 FPS | n/a | Find FNC's own candidates with a census (6.3); visual-risk switch |
| F13 | Stereo mix by the SDK, rear channels 0.25 | owner: much clearer | Upstream has its own stereo/audio options | Only if sound is muddy |
| F14 | Repaint once per new game frame | no wasted paints | **Unknown** | With F8 |
| **F15** | **Uploads recorded in front of the open render pass** instead of ending and restarting it. Uses page-generation stamps in `VulkanSharedMemory` to detect that no draw of the pass read those pages; `DeferredCommandBuffer` side list replayed at the pass-begin stream position | **256 → 68 passes/frame, 46.5 → 52.3 FPS** | **No.** Upstream only drops *unchanged* uploads (~280 → ~135 passes) | **Build 15**, `uploads-before-pass.patch`; result pending |
| F16 | Resolves of depth buffers that nothing reads are done 4 times per destination, then skipped | 51.9 → 55.5 FPS | n/a | Game-specific: census first |
| **F17** | Plain colour resolves (8888, 1x, or 4x averaged) become one `vkCmdCopyImage` / `vkCmdResolveImage` from the render target to the host texture, sampled through a red/blue-swapped view; guest memory not written | 54.8 → 60 FPS, then GPU 96 → 86% | **Yes**, build 33 | `fewer-copies-and-moves.patch`; result pending |
| **F18** | Plain depth resolves written straight into the R32F host texture by a tiny compute shader (embedded SPIR-V) | GPU 83.5 → 81% | **Yes**, build 35 | `fewer-copies-and-moves.patch`; result pending |
| **F19** | **Persistent `VkPipelineCache`** (`shaders/tt_vk_pipeline_cache.bin`, saved every 16 new pipelines, by a background thread and at shutdown) | Duo: 0.5-4 s stalls in the first minute of every match → gone | **No.** Upstream turned shader storage *off* because it loaded nothing; only Turnip gets Mesa's disk cache | **Yes, easy**: needed by the Qualcomm system driver |
| Game MSAA off | Forced the game's 4x request to 1 sample (single EDRAM tile) | 20 → 29 FPS | **Yes** (`fnc_msaa` off) | — |
| GPU-wait sleep | The game's own wait-for-GPU loop sleeps 100 µs per pass instead of spinning | spinning thread 86% → 21% of a core | **Partly** (upstream sleeps in the GPU wait loops) | Check what's left in `[FNC-PROF]` |

**Readback caution for F17/F18.** Table Tennis never reads resolve results on the CPU,
so F17 could skip writing guest memory. Fight Night **does** read some (fighter clothing,
created-fighter skin, built layer by layer through one scratch buffer). That's why
`readback_resolve = "smart"/"careful"` exists here. A direct copy may only replace the
guest-memory path for destinations the CPU never reads. Steady, every-frame resolves that
smart readback already marks as GPU-only (`readback_resolve_smart_skip_steady`; FNC Reborn
says that saves about a quarter of the GPU thread's time in a fight, but upstream's
Android settings leave it off) are the natural first
set. Destinations that get read back must keep today's path. Verify with screenshots of
created fighters and clothing.

**Turnip on Adreno 722 caution.** On the Duo, Table Tennis + Turnip crashed
(`VK_ERROR_DEVICE_LOST` at the first serve) in v102, which had F17/F18. An older build
without them mostly ran, but one session also lost the device after 1:21. So F17/F18 are
suspects, not a proven cause. Upstream runs the Duo on Turnip. Keep F17/F18 switchable, and test them on the Duo with both drivers.

### 5.2 What didn't help in Table Tennis (don't re-run blindly)

| Tried | Result |
|---|---|
| More frames queued (4/6) | No gain; 6 gave hitches ≥ 80 ms |
| Turnip `sysmem` / `gmem` | sysmem = default (Turnip already renders straight to memory for these passes); **gmem much worse** (GPU 82 → 96%) |
| Cropping pass area (TT's T3) | No gain on the **Thor**. (Upstream's scissor bounding did help on the **Duo**: keep it and re-measure both) |
| Skipping unchanged uploads by hashing (TT v95) | 5.3 of 6.7 MB/frame unchanged, yet GPU 79 → 82% and CPU 151 → 162%: hashing cost more. **Upstream's version keeps a copy and compares, and it's on by default here: re-measure its CPU cost on our devices** |
| Smaller memory-watch granularity (4/16 KB) | Fewer uploads but far more write faults; more CPU, no FPS |
| Merging/skipping pipeline barriers | Barriers are never adjacent; skipping them didn't change FPS |
| `IR3_SHADER_DEBUG=nouboopt` / `nopreamble`, `TU_DEBUG=nolrz` | No effect. `TU_DEBUG=noubwc` −5 FPS (compression matters) |
| 540p vs 720p | Same FPS: per-draw cost, not pixels, dominated |
| Unclipped draws' vertex shaders on the CPU | Noise |
| Qualcomm system driver on the Thor | ~25 FPS + graphical errors (Turnip far better on the 8 Gen 2) |
| Frame generation (discussed) | 50-80 ms added lag; not pursued |

### 5.3 Measurement method that worked

- **One baseline setting set**, stated in every result: device, driver, resolution, AA,
  frame cap, any switches.
- **When capped, compare GPU busy % × clock** (KGSL `gpu_busy_percentage` and
  `clock_mhz`), whole-app CPU % and temperatures, not FPS.
- **Per-run archives:** each launch's profile, CPU/GPU samples and settings kept in
  `runs/` so tests can be compared later. Sessions file: one line per launch with every
  setting.
- **One-tap "Export logs" zip** from the launcher: all logs, settings, recent runs,
  logcat, device report. Owner sends the zip, sometimes with screenshots (TT used
  L3 + R3 for an in-game screenshot).
- **Breaking the picture on purpose to measure** (e.g. drawing only the centre quarter,
  cutting draws to 3 vertices, doing copies every 8th frame) split the Thor's remaining
  GPU frame into:
  - pixels ~20-25%
  - resolve copies ~8%
  - **about 63% remains with almost no geometry or pixels** (this includes the copies):
    fixed per-draw/per-pass cost of the Xenos emulation, ~750 draws at ~11 µs each
- **GPU timestamps per pass and per shader pair** (TT renderer branch, T1/T2):
  - The main scene's ~400 draws were half the GPU frame.
  - One alpha-tested 13-texture pixel shader alone took ~3.5 ms. Alpha test (discard)
    disables early depth rejection, so every overlapping pixel runs the full shader.
  - The "gap" after a pass was that shader's work, not idle time.
  - Upstream's `vulkan_gpu_timing` gives per-pass-kind data; per-shader data needs a
    timestamp per draw (costs ~3 FPS while on).
- **Census first**, then targeted tests. A short, temporary build that writes what the
  game actually uses (render-target setups, resolve kinds, EDRAM transfers, shaders,
  primitive types, memexport) tells you what is safe to skip or replace.

### 5.4 The bigger option: an own renderer

The remaining cost on the SDK's Xenos backend is mostly fixed per-draw/per-pass
emulation overhead. Fight Night has 800-1,000 draws per ring frame vs ~750 for Table
Tennis, so the same wall applies. Two proven ports went much further by replacing the
Xenos emulation:

- **NFS Carbon recomp for Android** (https://github.com/Sampreeth004/nfs-carbon-recomp,
  **no licence: ideas only**): own renderer plug-in (~9k lines) through the SDK's
  `gpu_plugin` seam.
  - Reads the PM4 ring itself.
  - Xenos microcode → GLSL → SPIR-V with a disk cache.
  - Real Vulkan images per render target, resolves as image copies.
  - Persistent vertex arena; pass area cropped to what's used.
  - **GPU 34-49 ms → ~8 ms per frame.** No game hooks.
- **NFS Most Wanted** (https://github.com/codepdbh/nfsmw-android, GPL-3.0): native
  renderer, 27k lines, XenosRecomp shaders, ~21 game hooks; 1-3 → 30+ FPS on a Switch 1.

Table Tennis started this on its `renderer` branch (separate test app):

- **C2:** a plug-in (`librexgpu-tt.so`) loads through `gpu_plugin` on Android and
  forwards to the SDK renderer, same picture and speed. It's in `stage2/renderer/` and
  is selected by `config.gpu_plugin = "tt"` when `TT_RENDERER=new`.
- **C1 census:** that game needs no EDRAM emulation; Fight Night needs its own census.
  Smart readback and EDRAM wrap clamping are FNC-specific signs that it relies on
  resolves the CPU reads, which an own renderer would also have to support.
- **The owner's preference:** don't disturb a working main build. Renderer work goes on
  a separate branch built as a separate test app (its icon rotated 180°).

## 6. Suggested plan, in order

Each round: one build, one Test row (Off + variants), the owner plays a fixed scene
(e.g. one Fight Now round in the same venue, same fighters, ~2-3 minutes), exports
logs. Report FPS and load per variant with device/driver/settings.

1. **Set up the fork's tooling.** *(Done, build 1; see 4.2.)*
   - Fresh-SDK-per-build patching that fails loudly.
   - Our patches in their own files.
   - A decision on `applicationId`.
   - "Export logs" zip and per-run archives (`[FNC-PERF]` already has most numbers;
     add per-run settings and GPU busy % × clock).
   - A `use_version` script to go back to any build number.
2. *(Thor: done, build 13.)* **Baseline** on the Thor (Turnip V39) and the Duo (system driver *and* Turnip), at
   upstream defaults (30 FPS cap), plus an uncapped run to see headroom.
   - Turn on `vulkan_gpu_timing` and the counters.
   - Note: passes/frame, draws/frame, resolves and readbacks by kind, GPU-command-thread
     CPU %, GPU busy × clock, temperatures.
3. *(Build 29, as the SDK's own shader storage.)* **F19 persistent pipeline cache.** Expected to
   remove scene-change stutter. Check with the log line upstream already writes (what the
   pipeline storage loaded).
4. *(Done, build 15.)* **F15 uploads before the pass.** 143 to 91 passes a frame, but no less GPU
   work; upstream's skip-unchanged on or off made no difference.
5. **Presenter check (F2/F8/F14).** Count game frames vs screen paints per second; Table
   Tennis found only half the frames were shown.
6. **Census** (render-target setups, resolves by kind and who reads them, EDRAM
   transfers, shaders, memexport), then **per-pass and per-shader GPU timing** in a
   fight, in a replay and in Create a Fighter.
7. *(Done, builds 33 to 42.)* **F17/F18 direct copies** limited to GPU-only resolve destinations (5.1 readback
   note); screenshots of created fighters, clothing, ropes, replays. Duo on both
   drivers.
8. **F9 texture hashing** and GPU-command-thread CPU (upstream logs show it as the
   busiest thread).
9. **FNC-specific skips** (F10-F12 style) found by the census, only behind a "drawn /
   skipped" switch and with the owner's OK on screenshots.
10. **Re-measure upstream's switches on our devices:** bound render areas (Thor and
    Duo), early submission (0/128), frames in flight (1/2/3), Turnip mode.
11. **Optional, big:** the 30 FPS decoupling research (section 1) or an own renderer (5.4),
    both only with the owner's go-ahead.

**Logs are only sent when the owner presses Send logs** (build 61, his rule, because of GitHub). Never send them automatically.
**GitHub:** the owner's account was suspended on December 24 at 11:05 Japan time and cleared the same day: an automatic flag, nothing had to change. Work as before (push, GitHub builds, he updates in the app), but
group the changes, push results and docs together with the next build, and look at a running build once or twice instead of every half minute. Without GitHub: a git bundle, `bash scripts/build.sh app` on his PC,
and updates and logs over his Wi-Fi (`tools/home-share.ps1`, `PcShare`, `Downloads\App updates\fisticuffs\logs`). His other two apps are to use the same window.
**Next:** the base is build 54, the owner's pick; build 56 is the same code. He wants it as it is: no change to how it runs without his word.
- **Only if the owner wants more numbers: a fight on the Thor with the profiler off.** The Duo is done: 280 and 300% in two fights. Open is only whether it stands 120 Hz now. `SDLThread` in logs up to pack 32 is the profiler's own thread (10 to 25% of a core on the Duo), not the main thread,
  and its interruptions cost the game something, too. Load and frame rate are logged without it. Turn it on only to look for something.
- **No boxers and no ropes after a rematch** (Duo, build 61, `2026-12-25_11-23-24`; Thor, build 71, `2026-12-27_01-59-02`). Both boxers at `nan` from the moment the rematch is set up. Repair in 72 (`zero-length.patch`), only with a new pack. Not confirmed, and the bug is rare:
  it needs many rematches. If it comes back with pack 72: the first `[FNC-NAN]` lines after the rematch began name the place. Next suspects are divisions that aren't `vrsqrtefp` (`vrefp`, `frsqrte`, `fdivs`) and the ropes, which in the Windows report vanish first, in the victory scene.
- **The sound on the Thor: solved in 73** (25% of a core, longest decode 0.51 ms, 3.3 breaks a minute). It had been on slow cores with 71. Watch `[FNC-CPU]` and Job Thread 4 in the next logs.
- **Before a change to `src/codegen` or the runtime goes out,** build the SDK's tool for the PC from nothing (`scripts/setup-linux.sh`, the preset `linux-amd64`). GitHub only builds the Android half, and 72 and 73 could not make a pack.
- **Fisticuffs Setup** (`Fisticuffs-Setup.cmd`, December 26) works on the owner's PC. Not tried: a PC without Ubuntu or an earlier build. How it is made: `docs/BUILDING.md`.
- **Build 62 with its game pack works on all three devices** (December 25 and 26). The Thor and the Duo hold 30 FPS; on the Sony the phone gets too warm for a steady 30 FPS after about 35 minutes of play. The final numbers are in README and TESTS. The rematch bug hasn't come back; its cause is still not known.

- **From the Sunflower Seeds chat's list (December 25):** taken over are the check for private data, `tests/`, and "Faults we have seen" in
  `docs/HOW_IT_WORKS.md`. For the next change to a shader: run it old against new on a computer with Mesa's software driver (lavapipe) and compare the results.

**The owner's rule for all changes:** a fix that one device needs and that hurts another goes on that device only (as `GpuDriver.shaderDebug`, Adreno 722). What helps, or
doesn't hurt, is the default everywhere. So measure each change on both.
**For the owner's Table Tennis port:** keep docs/FOR_BLACK_MESA_TENNIS.md up to date, but only with what raises the frame rate on weaker
devices or lowers the processor's or graphics chip's load; he calls the rest superfluous. It moves over when the small fixes here are done;
don't change that repository before he says so. The graphics thread on the fastest core and the SDK's `b20cd66` and `1a8d419` are off the list: the logs show nothing to gain (docs/DEVLOG.md, Build 55).
**Pinned by the owner:** an own renderer (5.4), after the smaller fixes.

## 7. References

| What | Link | Licence / use |
|---|---|---|
| This fork | https://github.com/henroids/fisticuffs | Apache-2.0 (inherits) |
| Upstream Android port | https://github.com/zorcerer/fncreborn-android | Apache-2.0 |
| FNC Reborn (Windows) | https://github.com/whompay/FNCReborn | Apache-2.0 |
| FNCReborn-TU2 (Windows, title update 2) | https://github.com/bjarnimaron/FNCReborn-TU2 | Apache-2.0; used here, see NOTICE |
| ReXGlue SDK v0.10.0 | https://github.com/rexglue/rexglue-sdk (commit `c94f5eb`) | BSD |
| Buku313's Android SDK fork | https://github.com/Buku313/rexglue-skate3-android | BSD |
| Table Tennis Android port | https://github.com/henroids/black-mesa-tennis | GPL-3.0 (owner's own fixes may be re-implemented here) |
| libadrenotools | https://github.com/bylaws/libadrenotools | BSD-2 |
| lsfg-vk-android v1.0.6 | https://github.com/GameNative/lsfg-vk-android | MIT (stay on 1.0.x) |
| NFS Carbon recomp (Android) | https://github.com/Sampreeth004/nfs-carbon-recomp | No licence: ideas only |
| NFS Most Wanted (Switch/Android) | https://github.com/codepdbh/nfsmw-android | GPL-3.0 |
| Turnip drivers | https://github.com/StevenMXZ/Adreno-Tools-Drivers/releases | — |
| Xenia Canary game patches (FPS unlock by illusion) | https://github.com/xenia-canary/game-patches | — |
| Other FNC port, reviewed in docs/RESEARCH.md | https://github.com/zonehammer/fightnight-recomp | MIT |
| Other FNC effort (not reviewed) | github.com/Syenar/fight-night-champion-venom | — |
