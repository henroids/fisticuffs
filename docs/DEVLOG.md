# Development log

Every build of this fork: what was wrong, what changed, what the logs showed. Claude writes a
build, Henry plays it on his own devices, and the app's logs come back. Numbers are from those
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

The last two are from 10 to 30 seconds in the ring. Menus and scenes outside the ring are lighter:
30 FPS with the GPU at 33 to 53%. `tools/log_summary.py` makes these numbers from a log zip.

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
