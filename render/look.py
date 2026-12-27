"""Chosen gardens in ruins and restored, side by side: python3 render/look.py DIR OUT AREA..."""
import json, os, sys
from PIL import Image
d, out, ims = sys.argv[1], sys.argv[2], []
for a in sys.argv[3:]:
    s = json.load(open(f'{d}/art-{a}/{a}.json'))
    b = Image.open(f'{d}/art-{a}/{a}_back.webp').convert('RGBA')
    for names in (['03', '13', '23', '33', '43', '53', '62', '60'], ['00', '10', '20', '30', '40', '50', '63', '61']):
        im = b.copy()
        for n in names:
            if n in s:
                x, y, w, h = s[n]
                im.alpha_composite(Image.open(f'{d}/art-{a}/{a}_{n}.webp').convert('RGBA'), (max(0, x), max(0, y)))
        ims.append(im.convert('RGB').resize((640, 960)))
big = Image.new('RGB', (640 * (len(ims) // 2), 1920))
for i, im in enumerate(ims):
    big.paste(im, (i // 2 * 640, i % 2 * 960))
big.save(out, quality=88)
