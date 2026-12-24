# Performance: where the time goes, and what was done about it

What this fork changed to make the game run faster, or cooler at the same speed: how each change
works, what it gained, and what is left. The order of events is in the [development log](DEVLOG.md).

All numbers are from the app's own logs, in a fight in the ring, at the game's own 720p.

## Results

| | Build 30, 32 | 34 | 35 | 36 | 40 | 41 | 42 | 49, 54 |
|---|---|---|---|---|---|---|---|---|
| **Retroid Pocket Duo**, frame rate | 16.3 | 19.5 | 24.7 | 25.5 | 27.8 | screen at 120 Hz | 29.7 | **29.9** |
| graphics time per picture | 58.4 ms | 48.5 ms | 37.0 ms | 36.0 ms | 32.9 ms | screen at 120 Hz | 26.3 ms | **24.5 ms** |
| **AYN Thor**, frame rate (limit: 30) | 29.9 | | 29.9 | 29.9 | 29.9 | 30.0 | 29.9 | **29.9** |
| graphics time per picture | 24.2 ms | | 20.9 ms | 20.2 ms | 18.3 ms | 15.5 ms | 14.9 ms | **14.6 ms** |
| graphics chip busy | 76% | | 69% | 67% | 61% | 53% | 51% | **50%** |

Drivers: Turnip Duo v5.1 on the Duo, Turnip Gen8 V39 on the Thor. The profiler was on, which costs a
little. 30 pictures a second leave 33 ms for each. Every build and device: [TESTS.md](TESTS.md).

## The problem: the console's video memory

The Xbox 360 draws into 10 MB of special memory (EDRAM). Two things follow from it:

- **Copies.** The game cannot show or read what is in there. Every finished picture is copied to main
  memory first: 18 times per frame in a fight, for the scene (in three strips, because it does not
  fit), its depth, shadows and other effects.
- **Moves.** The same memory can be used as a picture of another size or kind at any time, at no cost. On
  a phone those are different images, and what is in one has to be moved to the other: 59 times per
  frame.

Neither draws anything. On the Duo they took 40 of the 59 ms; on the Thor 10 of 25.

## Copies

The usual way of one such copy, all four steps on the graphics chip or waiting for it:

1. The picture goes into a buffer laid out like the EDRAM.
2. From there into the console's main memory, in the console's tiled order.
3. That is copied to the memory the game's own code can read.
4. When something draws with it, it is put in normal order and into a texture.

### Which pictures does the game read itself?

Step 3 matters for clothing, skin and faces, which the game puts together with the graphics chip and
then reads. An older option leaves it out for all pictures that come every frame; zorcerer reports that fighters and
ropes then vanish for a moment. So it is measured (`CopyTracker`, `copy_tracker.h`):

1. A picture that is written every frame in the same way for 30 frames gets its memory closed to the game.
2. If the game reads it, the read is caught, the memory opens, and the picture is copied back from
   then on.
3. After 120 frames without a read, only the graphics chip uses it. Step 3 is left out.
   For pictures 640 or 1280 pixels wide it is 3 and 6 frames (**build 41**): skin and clothes never are. Before, the first
   eight seconds in the ring ran at 20 FPS on the Duo, because the ring starts everything over.
4. **Any change starts this over**: another number of copies per frame, another size, another source.
   Build 33 did not have this rule. A texture that the game built once while loading then came from old
   bytes, and a fighter's face was orange from a distance.

### Straight into the texture

If only the graphics chip reads a picture, steps 1, 2 and 4 can go too. The picture goes from where it
was drawn into the texture that shows it (`VulkanRenderTargetCache::CopyToTexture`):

- **Colour:** one image copy. The console swaps red and blue on the way; the texture is read through a
  view that does the same.
- **Depth:** a small compute shader (`copy_depth.cs.glsl`), because the pixel format differs. It gives
  the same numbers as the long way, checked with 40 million values.
- **Strips:** a third of the scene goes to its place in the whole picture. All strips of a picture go the same way,
  because the two ways leave red and blue in different order. Build 41 didn't ensure that, and the top third was blue.

Conditions: no conversion of the pixels, one source for all of it, and a texture of the same layout.
**Safety net:** if a draw reads the memory of such a picture after all, the picture takes the long way
from then on. At worst one frame is wrong.

## Clears

To clear a picture, the game treats it as one with four samples per pixel and a quarter of the pixels,
and draws a rectangle over it. The console clears four times as fast that way. Here, it was the most
expensive way: move the contents to the four-sample image, paint over them, and move the result back.

- **Builds 37 and 38** draw such a clear with one sample per pixel and twice the width and height. In the
  EDRAM that is the same, and no move is needed (`OneSampleRectangle` in `command_processor.cpp`). Only for
  one rectangle of whole pixels, with the same colour and depth everywhere, and only while the game
  draws nothing else with four samples into targets of that width. Build 37 looked at all targets, and so
  did nothing during fights. Checked with 200,000 random rectangles. Since **build 40** it works in fights: 24 moves per
  frame instead of 53, and the Duo went from 24.9 to 27.5 FPS.
- **Build 36** leaves out of a move what the next draw surely replaces (`draw_overwrite.h`). For that the
  vertex shader is run on the processor, to know where the rectangle is. No test and no blending may
  hold it back.

## Strips

With four samples per pixel the scene does not fit into the console's 10 MB. So the game sends it three times, for the rows 0
to 255, 256 to 511 and 512 to 719, and copies each strip into the finished picture. A console leaves out what a strip
does not show. The engine can't tell where a draw is without running it, so it drew everything three times: about 280 of
800 draws per frame were repeats.

Without the four samples (they are off here) the scene fits as a whole. **Build 40** (`SceneStrips` in `scene_strips.h`):

1. The first strip is drawn at the height of the whole scene.
2. A clear of exactly the first strip is repeated for the rows of the others.
3. The draws of the other strips are left out. The game helps: it asks where each draw is, and with the answer "in
   the first strip" doesn't send it for the others.
4. The copies of every strip start from its own rows. Some also clear what they copied; that lands in the same rows.

It starts after 10 frames with the same strips; in build 40 it never did, because it didn't expect the clears. Another kind of strip, a draw after a copy, or color and depth that would
reach into each other end it, and the log says which (`[FNC-STRIP]`).

**Build 41:** about 510 draws per frame instead of 800, and 15.4 ms of graphics work on the Thor instead of 19.1.
**Build 42**, with all strips copied the short way: 14.5 ms on the Thor, and 26.5 ms on the Duo instead of 33.9. That is
enough for 30 FPS.

## Smaller things

| Build | Change | Gain |
|---|---|---|
| 15 | Memory uploads go in front of a pass instead of cutting it in two | 143 → 91 passes per frame |
| 29 | What the chip needs for each effect is kept between games | no stutters from new effects |

## What did not help

- **Upscaling:** FSR and bilinear take the same time on the Duo.
- **Turnip rendering straight to memory** (sysmem) on the Duo: 24.5 FPS and 37.2 ms, against 24.7 and 37.4 on
  automatic (build 37).
- **Another driver:** on the Duo, Turnip Duo v5.1 is ahead of Turnip Gen8 V39 and of Qualcomm's by about
  one picture a second.

More of that, from the Table Tennis port with the same engine, is in [HANDOFF.md](../HANDOFF.md).

## What is left

- Four copies a frame: two 512x512 pictures for each fighter. The game writes depth there and reads
  it as colour, so its bytes are needed.
- The moves that are not about clears.
- The processor: 2.3 of 8 cores on the Thor, 3 on the Duo. The four job threads spend a third of their time in the system's sleep and
  wake calls. Waking one thread per job instead of all halved that in a test, but was taken out with build 55 (see the log).

The next steps, with what other ports of Xbox 360 games do, are in [RESEARCH.md](RESEARCH.md).

## Look for yourself

Settings > Advanced > **Profiler**, play a round, and look into `FNCReborn.log`:

| Lines | What they say |
|---|---|
| `[FNC-GPU]` | Time on the graphics chip per kind of work, and for a whole picture |
| `[FNC-COPY]` | The way of every picture, and why it is not the short one; how many per frame |
| `[FNC-MOVE]` | Every kind of move, and what was left out or why not; how many per frame |
| `[FNC-PERF]` | Frame rate, passes, draws, load, clocks and temperatures every 10 seconds |

`tools/log_summary.py` makes a table from the zip that "Export logs" saves. **Direct picture copies**
under Advanced switches all of the above off, except the smaller things, to compare.
