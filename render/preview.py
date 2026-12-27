"""Puts packed layers back together to judge whole gardens: python3 render/preview.py DIR SCALE"""
import json, sys
from PIL import Image
d, k = sys.argv[1], float(sys.argv[2])
order = [0, 1, 2, 3, 4, 5]
rows = []
for a in range(6):
    try:
        spots = json.load(open(f'{d}/art-{a}/{a}.json'))
        back = Image.open(f'{d}/art-{a}/{a}_back.webp').convert('RGBA')
    except FileNotFoundError:
        continue
    row = []
    for v in (3, 0, 1, 2):
        im = back.copy()
        for n in order + ([6] if '60' in spots else []):
            for name in ([f'{n}{v}'] if n < 6 else ['60', '62']):
                if name in spots:
                    x, y, w, h = spots[name]
                    p = Image.open(f'{d}/art-{a}/{a}_{name}.webp').convert('RGBA')
                    im.alpha_composite(p, (max(0, x), max(0, y)))
        row.append(im.convert('RGB'))
    rows.append(row)
w, h = rows[0][0].size
for i in range(0, len(rows), 2):
    pair = rows[i:i + 2]
    big = Image.new('RGB', (w * 4, h * len(pair)))
    for j, row in enumerate(pair):
        for q, im in enumerate(row):
            big.paste(im, (q * w, j * h))
    big.thumbnail((2000, 2000))
    big.save(f'{d}/gardens_{i}.jpg', quality=88)
