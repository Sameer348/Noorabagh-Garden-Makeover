"""The three characters, calm and happy, head and shoulders: blender -b -P render/people.py"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *


def skin(c, d): return mat(c, rough=.5, soft=.18, bump=.02, scale=3, vary=.06, other=d)


def eye(x, z, iris, happy, y=-.83, k=1.0):
    if happy:
        # Smiling eyes: a soft upward curve.
        tube([(x + .15 * k * cos(a), y - .06 - .03 * sin(a), z - .04 + .1 * k * sin(a)) for i in range(11) for a in [pi * i / 10]], .028 * k, mat('2A1B18', rough=.4))
        return
    ball(x, y + .06, z, .155 * k, mat('FFFDF8', rough=.15, coat=1, bump=0), .92, .5, 1.12)
    ball(x, y - .005, z - .005, .1 * k, mat(iris, rough=.2, coat=1, bump=0), .95, .32, 1.08)
    ball(x, y - .03, z - .005, .056 * k, mat('140D0C', rough=.1, coat=1, bump=0), .95, .3, 1.08)
    ball(x + .035 * k, y - .052, z + .045 * k, .022 * k, glow('FFFFFF', 2), n=8)
    tube([(x + .17 * k * cos(a), y - .02 - .05 * sin(a), z + .015 + .17 * k * sin(a)) for i in range(11) for a in [.25 + (pi - .5) * i / 10]], .02 * k, mat('2A1B18', rough=.5))


def brow(x, z, c, tilt, w=.17, t=.03):
    s = 1 if x > 0 else -1
    tube([(x + s * w * u, -.89 + .06 * abs(u), z + .05 * (1 - u * u) + tilt * u) for i in range(9) for u in [i / 4 - 1]], t, mat(c, rough=.9, bump=.3, scale=30), t * .6)


def mouth(happy, z, c='A83A3A', y=-.84, w=.2):
    if happy:
        with at(0, y - .015, z, tilt=pi / 2 + .12):
            slab([(w * 1.15 * cos(a), w * 1.0 * sin(a) + .02) for i in range(17) for a in [pi + pi * i / 16]], -.02, .035, mat('7A2028', rough=.4, bump=0), .01)
            slab([(-w * .95, 0), (w * .95, 0), (w * .8, -.06), (-w * .8, -.06)], .005, .03, mat('FFFDF8', rough=.3, bump=0), .01)
    else:
        tube([(w * u, y - .035 + .05 * u * u, z + .05 * u * u) for i in range(11) for u in [i / 5 - 1]], .022, mat(c, rough=.4, bump=0), .022)


def head(s, happy, cheeks):
    def face(v):
        t = max(0, min(1, (.15 - v.z) / .8))
        return Vector((v.x * (1 - .06 * t), v.y * (1 + (.2 if v.y < 0 else 0) * t), v.z * (1 + .08 * t)))
    ball(0, 0, 0, .86, s, .97, .96, 1.04, 48, shape=face)
    for x in (-1, 1):
        ball(x * .82, .06, -.1, .16, s, .5, .8, 1.15)
        ball(x * .48, -.66, -.29, .15, mat(cheeks, rough=.6, soft=.2, bump=0), 1.1, .42, .75)
    ball(0, -.9, -.14, .1, s, .95, 1, .9)
    tube([(0, 0, -.6), (0, .02, -1.25)], .3, s, .34)


def laleh(happy):
    s = skin('D99A6C', 'C98458')
    head(s, happy, 'E07A62')
    for x in (-.31, .31):
        eye(x, .05, '5A3A22', happy)
        brow(x, .37 if happy else .33, '2B1A17', -.014)
    mouth(happy, -.42, 'B8404A')
    # Dark hair parted in the middle and gathered in one long plait.
    h = mat('2E1B1C', rough=.42, bump=.35, scale=22, coat=.3, other='4A2A26')
    h2 = mat('4A2B26', rough=.4, bump=.35, scale=22, coat=.3, other='5E3A30')
    ball(0, .2, .16, .93, h, 1.02, .98, 1.0, 40)
    # The scarf sits loosely on the back of her hair.
    ball(0, .42, .2, 1.06, cloth('1F8F7E', '27A590'), 1.04, .95, 1.02, 40)
    tube([(1.09 * cos(a), .1 - .14 * sin(a), .2 + 1.05 * sin(a)) for i in range(25) for a in [-.35 + (pi + .7) * i / 24]], .07, cloth('F2C85A'), n=12)
    for x in (-1, 1):
        for i in range(6):
            a = i / 5
            b = [Vector((x * .02, -.66 + a * .5, .74 + a * .27)), Vector((x * (.6 + a * .1), -.78 + a * .6, .8 + a * .12)), Vector((x * (.98 + a * .02), -.42 + a * .55, .24 + a * .06)), Vector((x * .86, -.02 + a * .3, -.4))]
            tube([((1 - t) ** 3) * b[0] + 3 * t * (1 - t) ** 2 * b[1] + 3 * t * t * (1 - t) * b[2] + t ** 3 * b[3] for j in range(15) for t in [j / 14]], .135, [h, h2][i % 2], .07, 14)
    for i in range(9):
        t = i / 8
        ball(.72 + .12 * sin(t * 2), -.18 - .22 * sin(t * 2.6), -.42 - t * 1.15, .19 - .06 * t, h, 1, .9, .85, 14)
    ring(.8, -.33, -1.42, .1, .04, mat('F2A33A'), .2)
    # A leaf-green scarf over a saffron tunic, with a pencil behind her ear.
    scarf = cloth('1F8F7E', '27A590')
    lathe([(.42, -1.12), (.6, -1.1), (.74, -1.22), (.7, -1.38), (.5, -1.42)], scarf, n=40, ribs=9, depth=.1, soft=True)
    lathe([(.48, -1.2), (.86, -1.34), (1.22, -1.62), (1.34, -2.1), (1.36, -2.8)], cloth('F2A33A', 'E8902A'), n=40, soft=True)
    for i in range(5):
        with at(0, -1.02 - i * .062, -1.62 - i * .2, tilt=pi / 2 - .25):
            slab(star(8, .075, .05), 0, .03, glaze('1F6FB8'), .005)
    tube([(-.86, .1, .16), (-.92, -.62, .26)], .035, mat('E2483D', rough=.4, coat=.5))
    tube([(-.92, -.62, .26), (-.93, -.72, .275)], .035, mat('F0CFA0'), .005)
    for x in (-1, 1):
        ball(x * .84, -.04, -.32, .06, metal(), n=12)
        lathe([(.0, 0), (.06, .05), (.0, .15)], glaze('1F8F9C'), x * .84, -.05, -.52, 12)


def laleh_whole(happy):
    """All of her, one metre sixty-five, for standing in the garden."""
    with at(0, 0, 1.36, k=.17):
        laleh(happy)
    t, s = cloth('F2A33A', 'E8902A'), skin('D99A6C', 'C98458')
    lathe([(.225, .92), (.2, .8), (.235, .62), (.3, .42), (.33, .36), (.31, .36)], t, n=32, ribs=8, depth=.05)
    ring(0, 0, .8, .2, .022, cloth('1F8F7E'))
    for x in (-.09, .09):
        tube([(x, 0, .5), (x * 1.1, -.01, .1)], .075, cloth('F4EAD6'), .058)
        ball(x * 1.1, -.05, .045, .07, mat('7A4526', rough=.5), .8, 1.5, .65, 14)
    hands = [((-.2, 0, 1.1), (-.34, -.03, .9), (-.24, -.18, .78)), ((.2, 0, 1.1), (.4, -.04, 1.16), (.44, -.08, 1.42))] if happy else [((-.2, 0, 1.1), (-.31, -.03, .88), (-.2, -.2, .82)), ((.2, 0, 1.1), (.31, -.03, .88), (.16, -.21, .84))]
    for h in hands:
        tube([h[0], h[1]], .062, t, .055, 12)
        tube([h[1], h[2]], .055, t, .042, 12)
        ball(*h[1], .056, t, n=12)
        ball(*h[2], .045, s, n=12)
    if not happy:
        with at(0, -.25, .86, tilt=-.6):
            box(0, 0, 0, .34, .24, .012, mat('F6EBD0', rough=.9), .003)
            tube([(-.1, -.05, .016), (0, .04, .016), (.1, -.02, .016)], .004, mat('1F6FB8'), n=5)


def karim(happy):
    s = skin('B87A52', 'A66A45')
    head(s, happy, 'C9694F')
    for x in (-.31, .31):
        eye(x, .05, '3E4A3A', happy, k=.92)
        brow(x, .35, 'F2EEE6', -.03, .2, .06)
    hair = mat('F6F2EA', rough=.8, bump=.2, scale=9, other='E2DCD0')
    # Beard and moustache in soft locks.
    r = random.Random(3)
    for i in range(110):
        a, q = r.uniform(pi * 1.08, pi * 1.92), r.uniform(0, 1)
        x, y = cos(a) * .74, sin(a) * .74 - .06
        tube([(x, y, -.32 - q * .3), (x * 1.02, y * 1.08, -.62 - q * .35), (x * .72, y * .98, -1.0 - q * .4 * (1 - abs(x)))], .1, hair, .02, 10)
    for x in (-1, 1):
        tube([(0, -.96, -.29), (x * .2, -.98, -.33), (x * .4, -.86, -.45), (x * .5, -.8, -.4)], .085, hair, .03)
        for i in range(4):
            ball(x * .84, .12 + i * .08, .02 - i * .1, .17, hair, .7, 1, 1, 12, .2)
    if happy:
        with at(0, -.93, -.45, tilt=pi / 2):
            slab([(.15 * cos(a), .11 * sin(a)) for i in range(13) for a in [pi + pi * i / 12]], 0, .06, mat('7A2028', bump=0), .01)
    else:
        tube([(.12 * u, -.97, -.45 + .03 * u * u) for i in range(7) for u in [i / 3 - 1]], .024, mat('8A4038', bump=0))
    # An embroidered cap, a waistcoat, and the old brass valve key he never puts down.
    cap = cloth('27506E', '1D3E58')
    lathe([(.9, .28), (.93, .36), (.9, .7), (.78, .92), (.3, 1.02), (0, 1.03)], cap, 0, .1, 0, 48)
    for i in range(18):
        a = i * 2 * pi / 18
        with at(cos(a) * .925, .1 + sin(a) * .925, .5, a + pi / 2, tilt=pi / 2 - .06):
            slab(star(8, .1, .062), 0, .03, mat(['F2C85A', 'E9E2D2'][i % 2], rough=.7), .005)
    lathe([(.5, -1.15), (.9, -1.32), (1.3, -1.6), (1.42, -2.1), (1.44, -2.8)], cloth('F1E8D6'), n=40, soft=True)
    red = cloth('8C3B34', '7A3029')
    for x in (-1, 1):
        # Two open fronts, edged in gold.
        lapel = [(x * .52, -.72, -1.2), (x * .5, -1.1, -1.5), (x * .46, -1.42, -2.0), (x * .44, -1.5, -2.8)]
        ball(x * 1.0, .0, -2.25, 1.0, red, .62, 1.5, 1.0, 32)
        tube(lapel, .07, cloth('F2C85A'), n=12)
    with at(.78, -1.32, -1.72, roll=.45):
        g = metal()
        ring(0, 0, .3, .16, .045, g, pi / 2)
        tube([(0, 0, .14), (0, 0, -.42)], .045, g)
        for z in (-.38, -.24):
            box(.1, 0, z, .18, .05, .08, g, .01)


def moti(happy):
    STACK.append(Matrix.Translation((0, 0, -.12)) @ Matrix.Scale(.76, 4))
    b = mat('1C62CC', rough=.28, coat=.5, other='1596B8', scale=2.4, bump=.12)
    ball(0, 0, -.02, .5, b, .96, 1, 1.02, 36)
    lathe([(.3, .1), (.36, -.25), (.38, -.6), (.42, -.95), (.55, -1.35), (.8, -1.8)], b, 0, .08, 0, 40, soft=True)
    ball(0, .1, -2.15, 1.0, b, 1.05, .9, .95, 32)
    white = mat('F8FBFF', rough=.5, bump=0)
    for x in (-1, 1):
        ball(x * .24, -.35, .06, .19, white, .95, .5, 1.05)
        if happy:
            tube([(x * .25 + .1 * cos(a), -.47, .03 + .08 * sin(a)) for i in range(11) for a in [pi * i / 10]], .022, mat('14202E'))
        else:
            ball(x * .25, -.43, .05, .098, mat('14202E', rough=.08, coat=1, bump=0), 1, .4, 1.1)
            ball(x * .25 + .03, -.475, .1, .026, glow('FFFFFF', 2), n=8)
    beak = mat('F2B23E', rough=.3, coat=.6, other='E0922A', scale=3)
    tube([(0, -.42, -.13), (0, -.62, -.15), (0, -.78, -.25)], .12, beak, .012, 16)
    tube([(0, -.4, -.23), (0, -.56, -.27 - (.09 if happy else 0)), (0, -.64, -.3 - (.1 if happy else 0))], .075, beak, .01, 14)
    for i in range(-2, 3):
        tube([(i * .03, .0, .46), (i * .12, .06, .76), (i * .2, .08, .92)], .013, mat('F2C85A'))
        ball(i * .205, .08, .97, .07, mat('19B59A', rough=.3, coat=.5), 1, .6, 1.2, 14)
    # The fan, three rows deep, wider when he is pleased.
    rim, gold, core = mat('1E9A62', rough=.35, coat=.3, other='137A5E'), mat('D8B13E', rough=.3, metal=.4), mat('1838A0', rough=.25, coat=.6)
    k = 1.12 if happy else 1.0
    for r, n, y in ((2.0, 17, .62), (1.55, 14, .52), (1.12, 11, .42)):
        for i in range(n):
            a = -.22 + (pi + .44) * i / (n - 1)
            x, z = cos(a) * r * k, sin(a) * r * k - .95
            tube([(0, y, -1.2), (x * .6, y + .05, -1.2 + (z + 1.2) * .6), (x, y, z)], .03, rim)
            with at(x, y - .02, z, roll=-(a - pi / 2)):
                for w, h, m, d in ((.27, .4, rim, 0), (.17, .24, gold, -.035), (.105, .14, core, -.065)):
                    ball(0, d, 0, 1, m, w, .045, h, 18)
    ring(0, .1, -1.32, .57, .07, metal(), .12)
    with at(0, -.5, -1.42):
        ball(0, 0, 0, .1, glaze('E2483D'), n=14)
    STACK.pop()


if __name__ == '__main__':
    s = reset()
    s.view_settings.view_transform, s.view_settings.look = 'Standard', 'None'
    s.view_settings.exposure = -.3
    camera((0, -9.5, .1), (0, 0, -.42), 640, 640, ortho=3.7)
    sun((.5, .8, -.8), 2.3, 'FFEBD2', .3, 'C8D8F0', .7)
    lamp(-4, -5, 3, 3, 260, 'FFF3E2')
    lamp(4, 2, 3, 2, 260, 'FFD9A8')
    for name, f in (('laleh', laleh), ('karim', karim), ('moti', moti)):
        for happy in (False, True):
            rnd.seed(4)
            f(happy)
            shoot(f'out/people/{name}{int(happy)}.png')
            wipe()
