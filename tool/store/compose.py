"""Mağaza görsellerini birleştirir: python3 tool/store/compose.py  (Pillow gerekir)"""
from math import pi, sin
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).parent
FONTS = HERE.parent.parent / 'assets/fonts'
W, H = 1080, 1920
BULB, CORE = (255, 190, 61), (255, 243, 209)

CAPTIONS = [
    'İftara ne kadar kaldı,\nbir bakışta görün',
    '2027 Ramazan\nimsakiyesi cebinizde',
    'İftar yaklaşınca\nhaberiniz olsun',
    'Gerçek tesbih gibi\nzikirmatik',
    'Kıbleyi\nkolayca bulun',
    'Tuttuğunuz oruçları\nişaretleyin',
    'Gün içinde\nayet ve hadis okuyun',
    'Kandiller ve bayramlar\ntek listede',
]
# Akşamdan geceye: üst, orta, ufuk
DUSK = ((42, 30, 96), (155, 63, 114), (255, 154, 92))
DARK = ((9, 13, 44), (24, 32, 88), (62, 58, 132))


def font(name, size, weight):
    f = ImageFont.truetype(str(FONTS / f'{name}.ttf'), size)
    f.set_variation_by_axes([weight])
    return f


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def sky(w, h, night):
    top, mid, low = (mix(a, b, night) for a, b in zip(DUSK, DARK))
    strip = Image.new('RGB', (1, h))
    for y in range(h):
        t = y / h
        strip.putpixel((0, y), mix(top, mid, t / .55) if t < .55 else mix(mid, low, (t - .55) / .45))
    return strip.resize((w, h))


def add(img, layer):
    return ImageChops.screen(img, layer)


def garland(img, y0, sag, step, r, x0=0, x1=None):
    """Mahya ipi. Kenarda aynı yükseklikte biter; görseller yan yana gelince sürer."""
    x1 = x1 or img.width
    f = lambda x: y0 + sag * sin(pi * (x - x0) / (x1 - x0))
    ImageDraw.Draw(img).line([(x, f(x)) for x in range(x0, x1 + 1, 6)], fill=(214, 200, 214), width=3)
    glow = Image.new('RGB', img.size)
    g = ImageDraw.Draw(glow)
    spots = [(x, f(x) + r * 1.5) for x in range(x0 + step // 2, x1, step)]
    for x, y in spots:
        g.ellipse([x - r * 2, y - r * 2, x + r * 2, y + r * 2], fill=BULB)
    img = add(img, glow.filter(ImageFilter.GaussianBlur(r * 1.1)))
    core = ImageDraw.Draw(img)
    for x, y in spots:
        core.ellipse([x - r, y - r, x + r, y + r], fill=CORE)
    return img


def screenshot(i, caption):
    img = garland(sky(W, H, i / 7), 26, 46, 90, 9)
    d = ImageDraw.Draw(img)
    f = font('ReemKufi', 82, 600)
    d.multiline_text((W / 2, 222), caption, font=f, fill='white', anchor='mm', align='center', spacing=6)

    phone = Image.open(HERE / f'raw/{i + 1}.png').convert('RGB')
    pw = 756
    ph = round(phone.height * pw / phone.width)
    phone = phone.resize((pw, ph), Image.LANCZOS)
    x, y, edge, rad = (W - pw) // 2, 366, 12, 62
    box = [x - edge, y - edge, x + pw + edge, y + ph + edge]
    shade = Image.new('L', img.size, 0)
    ImageDraw.Draw(shade).rounded_rectangle([box[0], box[1] + 22, box[2], box[3] + 22], rad + edge, fill=150)
    img.paste((4, 6, 22), mask=shade.filter(ImageFilter.GaussianBlur(30)))
    big = Image.new('L', (pw * 3, ph * 3), 0)
    ImageDraw.Draw(big).rounded_rectangle([0, 0, pw * 3 - 1, ph * 3 - 1], rad * 3, fill=255)
    frame = Image.new('L', ((pw + 2 * edge) * 3, (ph + 2 * edge) * 3), 0)
    ImageDraw.Draw(frame).rounded_rectangle([0, 0, frame.width - 1, frame.height - 1], (rad + edge) * 3, fill=255)
    img.paste((70, 80, 134), (box[0], box[1]), frame.resize((pw + 2 * edge, ph + 2 * edge), Image.LANCZOS))
    img.paste(phone, (x, y), big.resize((pw, ph), Image.LANCZOS))
    ImageDraw.Draw(img).ellipse([W / 2 - 11, y + 17, W / 2 + 11, y + 39], fill=(3, 4, 12))
    img.save(HERE / f'ekran_{i + 1}.png')


def feature():
    """1024x500 tanıtım görseli: logo sağda, soldaki göğe karışarak."""
    w, h, s = 1024, 500, 660
    logo = Image.open(HERE.parent / 'logo.jpg').convert('RGB').resize((s, s), Image.LANCZOS)
    logo = logo.crop((0, 82, s, 82 + h))
    # Logonun sol kenarındaki göğün renkleri; ışıkların geçtiği satırlar atlanır.
    rows = [0, 30, 230, 300, 380, 440, h - 1]
    colors = [logo.crop((0, y, 24, y + 1)).resize((1, 1), Image.BOX).getpixel((0, 0)) for y in rows]
    strip = Image.new('RGB', (1, h))
    for (y0, a), (y1, b) in zip(zip(rows, colors), zip(rows[1:], colors[1:])):
        for y in range(y0, y1 + 1):
            strip.putpixel((0, y), mix(a, b, (y - y0) / (y1 - y0)))
    img = strip.resize((w, h))
    full = Image.new('L', (s, h), 255)
    full.paste(Image.linear_gradient('L').rotate(90).resize((88, h)), (0, 0))
    img.paste(logo, (w - s + 26, 0), full)
    d = ImageDraw.Draw(img)
    d.text((56, 214), 'İftariye', font=font('ReemKufi', 104, 600), fill=CORE, anchor='lm')
    d.multiline_text((60, 326), 'İftar ve namaz vakitleri,\nkıble ve zikirmatik', font=font('Figtree', 28, 600),
                     fill=(226, 231, 252), anchor='lm', spacing=10)
    img.save(HERE / 'one_cikan_1024x500.png')


for i, c in enumerate(CAPTIONS):
    screenshot(i, c)
feature()
