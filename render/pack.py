"""Trims the renders and writes them as WebP, with a contact sheet to look at: python3 render/pack.py PART"""
import glob, json, os, sys
from PIL import Image

part = sys.argv[1]
os.makedirs('out/pack', exist_ok=True)
sheet = []
if part.isdigit():
    spots = {}
    for f in sorted(glob.glob(f'out/{part}/*.png')):
        name, im = os.path.basename(f)[:-4], Image.open(f)
        if name == 'back':
            im.convert('RGB').save(f'out/pack/{part}_back.webp', quality=86, method=6)
        else:
            x, y = json.load(open(f[:-3] + 'json'))
            im.putalpha(im.getchannel('A').point(lambda v: 0 if v < 6 else v))
            b = im.getbbox()
            if not b:
                raise SystemExit(f'{name} came out empty')
            im = im.crop(b)
            spots[name] = [x + b[0], y + b[1], im.width, im.height]
            im.save(f'out/pack/{part}_{name}.webp', quality=84, method=6)
        sheet.append((name, im.convert('RGBA')))
    json.dump(spots, open(f'out/pack/{part}.json', 'w'), separators=(',', ':'))
else:
    for f in sorted(glob.glob(f'out/{part}/*.png')):
        name, im = os.path.basename(f)[:-4], Image.open(f).convert('RGBA')
        im.save(f'out/pack/{name}.webp', quality=90, method=6)
        sheet.append((name, im))
n, c, w = len(sheet), 340, 6
big = Image.new('RGB', (w * c, -(-n // w) * c), '#8FA07A')
for i, (_, im) in enumerate(sheet):
    im.thumbnail((c - 10, c - 10))
    big.paste(im, (i % w * c + 5, i // w * c + 5), im)
big.save(f'out/pack/sheet_{part}.jpg', quality=88)
