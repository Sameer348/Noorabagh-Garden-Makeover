"""Icons, launch pictures, banners and website pictures from the game's own renders: python3 tool/art.py out/dl_icon/moti_big.webp"""
import glob, re, sys, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

G, W = 'assets/garden', (1440, 2160)
spots = {}
for a, line in enumerate(l for l in open('lib/spots.dart') if l.startswith('  {')):
    spots[a] = {k: tuple(map(int, v.split(', '))) for k, v in re.findall(r"'(\d+)': \(([\d, ]+)\)", line)}
moti = Image.open(sys.argv[1]).convert('RGBA')
moti = moti.crop(moti.getbbox())
FONT = 'assets/fonts/Oswald-SemiBold.ttf'


def garden(a, style, friends=('62', '60')):
    im = Image.open(f'{G}/{a}_back.webp').convert('RGBA')
    for n in [f'{s}{style}' for s in range(6)] + list(friends):
        im.alpha_composite(Image.open(f'{G}/{a}_{n}.webp').convert('RGBA'), spots[a][n][:2])
    return im.convert('RGB')


def glow(w, h, a='F9C64F', b='D9562F'):
    """A warm sky with a soft light behind the middle."""
    rgb = lambda c: tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
    lit = Image.radial_gradient('L').resize((int(w * 1.5), int(h * 1.5))).crop((int(w * .25), int(h * .25), int(w * 1.25), int(h * 1.25)))
    return Image.composite(Image.new('RGB', (w, h), rgb(b)), Image.new('RGB', (w, h), rgb(a)), lit)


def bird(size, k, top=None):
    """Moti on a clear square, [k] of it wide. With [top] he starts there and may run off the edges."""
    out = Image.new('RGBA', (1200, 1200))
    m = moti.resize((int(1200 * k), int(1200 * k * moti.height / moti.width)), Image.LANCZOS)
    out.paste(m, ((1200 - m.width) // 2, (1200 - m.height) // 2 if top is None else int(1200 * top)), m)
    return out.resize((size, size), Image.LANCZOS)


def icon(size):
    im = glow(1200, 1200).convert('RGBA')
    b = bird(1200, 1.4, .04)
    dark = Image.new('RGBA', (1200, 1200), (90, 24, 20, 255))
    dark.putalpha(b.getchannel('A').filter(ImageFilter.GaussianBlur(26)).point(lambda v: v // 2))
    im.alpha_composite(dark, (0, 0))
    im.alpha_composite(b)
    return im.convert('RGB').resize((size, size), Image.LANCZOS)


def save(im, path, **k):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, **k)


def banner(w, h):
    im = garden(0, 0, ()).resize((int(w * .72), int(w * .72 * 1.5)), Image.LANCZOS)
    out = glow(w, h, 'FBE3AE', 'F2B84B')
    top = int(im.height * .27)
    art = im.crop((0, top, im.width, top + h))
    fade = Image.new('L', art.size, 255)
    ImageDraw.Draw(fade).rectangle((0, 0, int(w * .1), h), fill=0)
    fade = fade.filter(ImageFilter.GaussianBlur(w * .035))
    out.paste(art, (w - art.width, 0), fade)
    m = moti.resize((int(h * .8), int(h * .8 * moti.height / moti.width)), Image.LANCZOS)
    out.paste(m, (int(w * .99) - m.width, h - m.height), m)
    d = ImageDraw.Draw(out)
    d.text((w * .045, h * .1), 'Noorabagh', font=ImageFont.truetype(FONT, int(h * .2)), fill='#16323D')
    d.text((w * .048, h * .37), 'Garden Makeover', font=ImageFont.truetype(FONT, int(h * .105)), fill='#A3203A')
    for n in range(4):
        p = Image.open(f'assets/pieces/t{n}.webp').convert('RGBA').resize((int(h * .2),) * 2, Image.LANCZOS)
        out.paste(p, (int(w * .045 + n * h * .215), int(h * .66)), p)
    return out


res, ios = 'android/app/src/main/res', 'ios/Runner/Assets.xcassets'
save(icon(1024), 'store/icon_1024.png')
save(icon(512), 'store/play_icon_512.png')
save(icon(256), 'docs/img/icon.png')
for f in glob.glob(f'{ios}/AppIcon.appiconset/*.png'):
    icon(Image.open(f).width).save(f)
for n, k in (('', 1), ('@2x', 2), ('@3x', 3)):
    bird(168 * k, .95).save(f'{ios}/LaunchImage.imageset/LaunchImage{n}.png')
for d, k in (('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)):
    p = f'{res}/mipmap-{d}/ic_launcher'
    icon(int(48 * k)).save(p + '.png')
    glow(int(108 * k), int(108 * k)).save(p + '_background.png')
    bird(int(108 * k), .96, .19).save(p + '_foreground.png')
save(banner(1024, 500), 'store/feature_graphic_1024x500.png')
save(banner(1200, 630), 'docs/img/share.png')
for a in range(6):
    save(garden(a, a % 3).resize((720, 1080), Image.LANCZOS), f'docs/img/area{a}.jpg', quality=84)
save(garden(0, 3).resize((720, 1080), Image.LANCZOS), 'docs/img/before.jpg', quality=84)
for k in range(6):
    save(Image.open(f'assets/pieces/t{k}.webp').convert('RGBA').resize((128, 128), Image.LANCZOS), f'docs/img/piece{k}.png')
