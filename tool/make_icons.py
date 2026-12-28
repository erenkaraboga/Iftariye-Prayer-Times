"""Uygulama simgelerini üretir: python3 tool/make_icons.py  (Pillow gerekir)

Geometri lib/ui/crescent.dart ile aynıdır.
"""
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageDraw

RES = Path(__file__).parent.parent / 'android/app/src/main/res'
NIGHT = (12, 18, 51)


def bulbs():
    n = 23
    for i in range(n):
        s = i / (n - 1)
        a = (20 + 264 * s) * pi / 180
        thick = 0.56 * max(0, sin(pi * s)) ** 1.15
        tracks = 3 if thick > 0.36 else 2 if thick > 0.14 else 1
        for k in range(tracks):
            r = 1 - (0 if tracks == 1 else thick * k / (tracks - 1))
            yield (cos(a) * r + 0.1, sin(a) * r - 0.06,
                   (0.03 + 0.032 * max(0, sin(pi * s))) * (0.4 + 0.6 * r))


def vector(name, layers, unit=24):
    def circle(x, y, r):
        return (f'M{x - r:.2f},{y:.2f}a{r:.2f},{r:.2f} 0 1,0 {2 * r:.2f},0'
                f'a{r:.2f},{r:.2f} 0 1,0 {-2 * r:.2f},0z')
    paths = ''.join(
        f'    <path android:fillColor="{color}" android:pathData="'
        + ''.join(circle(54 + x * unit, 54 + y * unit, r * unit * scale)
                  for x, y, r in bulbs()) + '"/>\n'
        for color, scale in layers)
    (RES / 'drawable' / f'{name}.xml').write_text(
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:width="108dp" android:height="108dp"\n'
        '    android:viewportWidth="108" android:viewportHeight="108">\n'
        + paths + '</vector>\n')


def bitmap(size):
    big = size * 4
    img = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    base = Image.new('RGBA', (big, big))
    d = ImageDraw.Draw(base)
    for y in range(big):
        t = y / big
        d.line([(0, y), (big, y)], fill=tuple(
            int(a + (b - a) * t) for a, b in zip((38, 44, 112), NIGHT)) + (255,))
    for scale, alpha, color in ((2.4, 50, (255, 203, 102)), (1.6, 90, (255, 203, 102)),
                                (1, 255, (255, 243, 209))):
        layer = Image.new('RGBA', (big, big), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for x, y, r in bulbs():
            cx, cy, rr = big / 2 + x * big * .33, big / 2 + y * big * .33, r * big * .33 * scale
            ld.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=color + (alpha,))
        base = Image.alpha_composite(base, layer)
    mask = Image.new('L', (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, big - 1, big - 1], big * .23, fill=255)
    img.paste(base, mask=mask)
    return img.resize((size, size), Image.LANCZOS)


vector('launcher_foreground', [('#2EFFCB66', 2.4), ('#59FFCB66', 1.6), ('#FFF3D1', 1)])
vector('launcher_monochrome', [('#FFFFFF', 1.25)])
vector('splash_crescent', [('#3A4684', 1)])
for density, size in dict(mdpi=48, hdpi=72, xhdpi=96, xxhdpi=144, xxxhdpi=192).items():
    bitmap(size).save(RES / f'mipmap-{density}' / 'launcher_icon.png')
bitmap(512).save(Path(__file__).parent / 'play_store_icon.png')
