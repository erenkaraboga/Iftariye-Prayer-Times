"""Uygulama simgelerini üretir: python3 tool/make_icons.py  (Pillow gerekir)

Uygulama simgesi tool/logo.jpg'den, tek renkli simge ve açılış hilali
lib/ui/crescent.dart ile aynı geometriden gelir.
"""
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

RES = Path(__file__).parent.parent / 'android/app/src/main/res'


def lit(img):
    """Simge küçülünce ampuller sönük noktalara dönüşmesin: ampulleri
    büyütür, çevrelerine sıcak bir ışıma ekler."""
    bulb = img.convert('L').point(lambda v: 255 if v > 175 else 0)
    bulb = bulb.filter(ImageFilter.GaussianBlur(3)).point(lambda v: min(255, max(0, v - 45) * 4))
    bulb = bulb.filter(ImageFilter.GaussianBlur(1.2))
    img = Image.composite(Image.new('RGB', img.size, (255, 233, 172)), img, bulb)
    gold = Image.composite(Image.new('RGB', img.size, (255, 176, 62)), Image.new('RGB', img.size), bulb)
    for radius, power in ((8, 1.15), (26, 1.1)):
        glow = gold.filter(ImageFilter.GaussianBlur(radius)).point(lambda v: min(255, int(v * power)))
        img = ImageChops.screen(img, glow)
    # Işıma ampulün kendi rengini yıkamasın.
    return Image.composite(Image.new('RGB', img.size, (255, 243, 205)), img, bulb.point(lambda v: v * 4 // 5))


LOGO = lit(Image.open(Path(__file__).parent / 'logo.jpg').convert('RGB').resize((1024, 1024), Image.LANCZOS))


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
    # Hilalin ucundan sarkan sekiz köşeli yıldız
    for i in range(32):
        a = i * pi / 16 - pi / 2
        r = 0.34 - 0.15 * (4 - abs(i % 4 * 2 - 4)) / 4
        yield 0.36 + cos(a) * r, -0.1 + sin(a) * r, 0.024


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


def square(size, keep):
    """Logonun ortasından [keep] oranında kare."""
    w = LOGO.width
    e = round(w * (1 - keep) / 2)
    if e >= 0:
        img = LOGO.crop((e, e, w - e, w - e))
    else:  # Sistem maskesinin dışında kalan pay, kenar yansıtılarak doldurulur.
        img = Image.new('RGB', (w - 2 * e, w - 2 * e))
        for x in (-1, 0, 1):
            for y in (-1, 0, 1):
                tile = LOGO
                if x:
                    tile = tile.transpose(Image.FLIP_LEFT_RIGHT)
                if y:
                    tile = tile.transpose(Image.FLIP_TOP_BOTTOM)
                img.paste(tile, (x * w - e, y * w - e))
    return img.resize((size, size), Image.LANCZOS)


def rounded(size):
    big = square(size * 4, 1)
    mask = Image.new('L', big.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, big.width - 1, big.width - 1], big.width * .23, fill=255)
    out = Image.new('RGBA', big.size, (0, 0, 0, 0))
    out.paste(big, mask=mask)
    return out.resize((size, size), Image.LANCZOS)


vector('launcher_monochrome', [('#FFFFFF', 1.25)])
vector('splash_crescent', [('#3A4684', 1)])
for density, scale in dict(mdpi=1, hdpi=1.5, xhdpi=2, xxhdpi=3, xxxhdpi=4).items():
    folder = RES / f'mipmap-{density}'
    rounded(int(48 * scale)).save(folder / 'launcher_icon.png')
    # 108 dp'nin yalnızca ortadaki 72 dp'si görünür; logonun tamamı oraya sığar.
    square(int(108 * scale), 1.5).save(folder / 'launcher_art.webp', quality=95)
square(512, 1).save(Path(__file__).parent / 'store/icon_512.png')
