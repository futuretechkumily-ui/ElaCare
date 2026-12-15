"""Resize build/icon/*.png (from render_icon_test.dart) into app icons.

Run from the repo root:  python3 tool/icon/make_icons.py
"""
import json
import os
import re
from PIL import Image, ImageDraw

full = Image.open('build/icon/full.png').convert('RGBA')
fg = Image.open('build/icon/foreground.png').convert('RGBA')
BG = (30, 91, 58, 255)  # brandGreen


def rounded(img, size, radius_frac=0.22):
    im = img.resize((size, size), Image.LANCZOS)
    m = Image.new('L', (size * 4, size * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle(
        (0, 0, size * 4 - 1, size * 4 - 1), radius=int(size * 4 * radius_frac), fill=255)
    out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    out.paste(im, (0, 0), m.resize((size, size), Image.LANCZOS))
    return out


def circle(img, size):
    im = img.resize((size, size), Image.LANCZOS)
    m = Image.new('L', (size * 4, size * 4), 0)
    ImageDraw.Draw(m).ellipse((0, 0, size * 4 - 1, size * 4 - 1), fill=255)
    out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    out.paste(im, (0, 0), m.resize((size, size), Image.LANCZOS))
    return out


res = 'android/app/src/main/res'
for name, k in [('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)]:
    d = f'{res}/mipmap-{name}'
    os.makedirs(d, exist_ok=True)
    rounded(full, int(48 * k)).save(f'{d}/ic_launcher.png')
    circle(full, int(48 * k)).save(f'{d}/ic_launcher_round.png')
    fg.resize((int(108 * k),) * 2, Image.LANCZOS).save(f'{d}/ic_launcher_foreground.png')

os.makedirs(f'{res}/mipmap-anydpi-v26', exist_ok=True)
adaptive = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
'''
for n in ['ic_launcher', 'ic_launcher_round']:
    open(f'{res}/mipmap-anydpi-v26/{n}.xml', 'w').write(adaptive)
open(f'{res}/values/ic_launcher_background.xml', 'w').write(
    '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
    '    <color name="ic_launcher_background">#1E5B3A</color>\n</resources>\n')

# Play Store listing icon: 512 x 512, full square (Play rounds it).
os.makedirs('store', exist_ok=True)
full.convert('RGB').resize((512, 512), Image.LANCZOS).save('store/play-icon-512.png')

# Web.
for s in [192, 512]:
    rounded(full, s).save(f'web/icons/Icon-{s}.png')
    full.resize((s, s), Image.LANCZOS).save(f'web/icons/Icon-maskable-{s}.png')
rounded(full, 32).save('web/favicon.png')

# iOS: square, no transparency.
ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
if os.path.isdir(ios):
    for f in os.listdir(ios):
        m = re.match(r'Icon-App-([\d.]+)x[\d.]+@(\d)x\.png', f)
        if m:
            px = round(float(m.group(1)) * int(m.group(2)))
            full.convert('RGB').resize((px, px), Image.LANCZOS).save(f'{ios}/{f}')
print('icons written')
