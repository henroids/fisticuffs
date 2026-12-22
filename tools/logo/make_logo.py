"""Makes every Fisticuffs icon from the dot map in gloves.txt (one letter per stitch).

Usage: python3 tools/logo/make_logo.py        (needs Pillow and NumPy)

Same grid, colours and stitches as the Black Mesa Tennis icon, with boxing gloves
for the paddles. To change the drawing, edit gloves.txt and run this again.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / 'android/app/src/main/res'
COLOURS = {'r': (192, 0, 6), 'R': (92, 3, 4), 'g': (140, 140, 139), 'G': (93, 94, 89),
           'd': (44, 44, 38), 'w': (252, 252, 252), 'l': (204, 204, 202)}
STITCH = 12          # pixels per stitch in the artwork
APP_BRIGHTNESS = 0.8 # the app icon is 20% darker than the artwork, as in Table Tennis

grid = (Path(__file__).parent / 'gloves.txt').read_text().split()
ROWS, COLS = len(grid), len(grid[0])
assert all(len(row) == COLS for row in grid)


def stitch(colour, corner=0.2, side=0.78):
    """A square stitch with its corners cut, so four of them leave a dark dot."""
    cell = np.empty((STITCH, STITCH, 3))
    cell[:] = colour
    e = STITCH - 1
    for y, x in ((0, 0), (0, e), (e, 0), (e, e)):
        cell[y, x] = np.array(colour) * corner
        cell[y, abs(x - 1)] = cell[abs(y - 1), x] = np.array(colour) * side
    return cell


def artwork(cells=140):
    """The gloves in the middle of the empty canvas: black with a faint dot per stitch."""
    blank = np.zeros((STITCH, STITCH, 3))
    for y, x in ((0, 0), (0, -1), (-1, 0), (-1, -1)):
        blank[y, x] = 26
    image = np.tile(blank, (cells, cells, 1))
    shape = np.zeros((cells * STITCH, cells * STITCH), 'uint8')
    top, left = (cells - ROWS) // 2, (cells - COLS) // 2
    for r, row in enumerate(grid):
        for c, letter in enumerate(row):
            if letter != '.':
                y, x = (top + r) * STITCH, (left + c) * STITCH
                image[y:y + STITCH, x:x + STITCH] = stitch(COLOURS[letter])
                if letter not in 'RGd':  # the one-colour icon shows seams as gaps
                    shape[y:y + STITCH, x:x + STITCH] = 255
    return image, shape, ((left + COLS / 2) * STITCH, (top + ROWS / 2) * STITCH)


def crop(image, centre, width_share, side):
    """A square around the gloves, which take up width_share of its width."""
    half = COLS * STITCH / width_share / 2
    box = [round(v) for v in (centre[0] - half, centre[1] - half, centre[0] + half, centre[1] + half)]
    return image.crop(box).resize((side, side), Image.LANCZOS)


def round_logo(size, ss=4):
    """The badge for the README: round dots on a black disc with a three-row dotted border."""
    side = size * ss
    image = Image.new('RGBA', (side, side))
    draw = ImageDraw.Draw(image)
    draw.ellipse([0, 0, side - 1, side - 1], fill=(0, 0, 0, 255))
    pitch = 0.70 * side / COLS
    radius = pitch / 3

    def dot(x, y, colour):
        draw.ellipse([x - radius, y - radius, x + radius, y + radius], fill=colour + (255,))
    for r, row in enumerate(grid):
        for c, letter in enumerate(row):
            if letter != '.':
                dot(side / 2 + (c + 0.5 - COLS / 2) * pitch, side * 0.515 + (r + 0.5 - ROWS / 2) * pitch,
                    COLOURS[letter])
    for ring in range(3):
        distance = side / 2 - radius - ring * pitch
        count = round(2 * math.pi * distance / pitch)
        for i in range(count):
            angle = 2 * math.pi * (i + 0.5 * (ring % 2)) / count
            dot(side / 2 + distance * math.cos(angle), side / 2 + distance * math.sin(angle), (227, 227, 227))
    return image.resize((size, size), Image.LANCZOS)


pixels, shape, centre = artwork()
app = Image.fromarray((pixels * APP_BRIGHTNESS).round().astype('uint8'), 'RGB')
single = Image.merge('RGBA', [Image.new('L', shape.shape[::-1], 255)] * 3 + [Image.fromarray(shape)])
for density, side in {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}.items():
    folder = RES / f'mipmap-{density}'
    folder.mkdir(exist_ok=True)
    # 44% of the canvas keeps the gloves inside the circle that round launchers cut.
    crop(app, centre, 0.44, side).save(folder / 'ic_launcher_foreground.png')
    crop(single, centre, 0.44, side).save(folder / 'ic_launcher_monochrome.png')
round_logo(512).save(ROOT / 'docs/icon.png')
crop(Image.fromarray(pixels.round().astype('uint8'), 'RGB'), centre, 0.72, 1024).save(ROOT / 'docs/app_icon.png')
