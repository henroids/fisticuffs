"""Makes every size of the app icon, and the home screen's picture, from one square picture, tools/logo/logo.png.

Usage: python3 tools/logo/make_logo.py        (needs Pillow and NumPy)

To change the icon, replace logo.png (square, 512 pixels or more, the drawing in the
middle with its background around it) and run this again.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / 'android/app/src/main/res'

logo = Image.open(Path(__file__).parent / 'logo.png').convert('RGB')
assert logo.width == logo.height, 'logo.png must be square'
background = logo.getpixel((0, 0))
color = 'android:color="#%02X%02X%02X"' % background
for icon in (RES / 'mipmap-anydpi').glob('*.xml'):
    assert color in icon.read_text(), f'{icon.name} needs the background {color}'

# Android shows the middle 72/108 of the canvas and cuts it to the launcher's shape,
# so the picture fills that part and its background colour goes on around it.
for density, side in {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}.items():
    folder = RES / f'mipmap-{density}'
    folder.mkdir(exist_ok=True)
    inner = side * 72 // 108
    small = logo.resize((inner, inner), Image.LANCZOS)
    canvas = Image.new('RGB', (side, side), background)
    canvas.paste(small, ((side - inner) // 2,) * 2)
    canvas.save(folder / 'ic_launcher_foreground.png')
    # One-colour icon for themed launchers: how far each pixel is from the background.
    distance = np.abs(np.asarray(canvas).astype(int) - background).sum(2)
    alpha = (255 * np.clip(distance / max(distance.max(), 1), 0, 1)).astype('uint8')
    white = Image.new('L', (side, side), 255)
    Image.merge('RGBA', [white] * 3 + [Image.fromarray(alpha)]).save(folder / 'ic_launcher_monochrome.png')

# The picture on the home screen: the same with less of the background around it.
edge = logo.width // 11
logo.crop((edge, edge, logo.width - edge, logo.height - edge)).resize((640, 640), Image.LANCZOS).save(
    RES / 'drawable-nodpi/logo.png')

# The README's round badge.
badge = logo.resize((512, 512), Image.LANCZOS).convert('RGBA')
mask = Image.new('L', (2048, 2048))
ImageDraw.Draw(mask).ellipse([0, 0, 2047, 2047], fill=255)
badge.putalpha(mask.resize((512, 512), Image.LANCZOS))
badge.save(ROOT / 'docs/icon.png')
