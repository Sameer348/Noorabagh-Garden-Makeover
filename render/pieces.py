"""Puzzle pieces, tokens and blockers: blender -b -P render/pieces.py"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

LEAF = '4E9A3B'


def leaf(x, y, z, rot, k, m, bend=.25, w=.36):
    bm = bmesh.new()
    g = [[bm.verts.new((u * w * sin(pi * min(.97, t * .92 + .06)) ** .8, t, bend * sin(t * 2.2) + abs(u) * .1)) for u in (-1, -.5, 0, .5, 1)] for i in range(9) for t in [i / 8]]
    for a, b in zip(g, g[1:]):
        for j in range(4):
            bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    with at(x, y, z, k=k, tilt=pi / 2):
        with at(rot=rot):
            o = put(bm, m)
    o.modifiers.new('t', 'SOLIDIFY').thickness = .07 * k
    o.modifiers.new('u', 'SUBSURF').render_levels = 2


def pomegranate():
    lathe([(.0, -.86), (.35, -.84), (.68, -.66), (.9, -.3), (.95, .02), (.86, .36), (.62, .62), (.34, .76), (.24, .84)], mat('D2202C', rough=.25, coat=1, bump=.05, scale=2.5, other='B5142A'), n=48, ribs=6, depth=.05, soft=True)
    m = mat('E8743B', rough=.4, coat=.5, other='B3252B', scale=3)
    for i in range(6):
        a = i * pi / 3 + .3
        tube([(cos(a) * .17, sin(a) * .17, .74), (cos(a) * .24, sin(a) * .24, .94), (cos(a) * .4, sin(a) * .4, 1.08)], .13, m, .03)


def lemon():
    with at(roll=.62):
        lathe([(0, -1.05), (.13, -1.0), (.24, -.86), (.55, -.62), (.7, -.2), (.7, .2), (.55, .62), (.24, .86), (.13, .97), (0, 1.0)], mat('FFC81E', rough=.3, coat=.8, bump=.35, scale=11, vary=.08, other='FFB400'), n=40, soft=True)
    leaf(.42, -.2, .55, -1.0, .75, mat(LEAF, rough=.35, coat=.6, scale=4))


def fig():
    lathe([(0, -.88), (.4, -.84), (.72, -.6), (.84, -.25), (.74, .12), (.48, .44), (.26, .7), (.17, .92), (.13, 1.02)], mat('8A45B8', rough=.35, coat=.6, scale=2, other='5E2C86', bump=.05), n=60, ribs=12, depth=.07, soft=True)
    cyl(0, 0, .98, .1, .16, mat('8FA85A'))
    ring(0, -.05, -.83, .16, .05, mat('E08AA0'), 0)


def mint():
    m = mat('3FAE49', rough=.3, coat=.7, scale=3, other='2F9440')
    for r, k, y in ((0, 1.55, -.05), (.95, 1.2, .06), (-.95, 1.2, .06)):
        leaf(0, y, -.78, r, k, m, .3, .4)
    tube([(0, -.02, -.95), (0, -.05, -.4), (0, -.12, .3)], .05, mat('BFE08A'), .02)


def tile():
    def plate(r, d, m, y, turn=0, inner=.74):
        with at(0, y, 0, tilt=pi / 2):
            slab(star(8, r, r * inner, turn), 0, d, m, .05)
    plate(1.02, .3, glaze('1E62D0', '1A54BC'), .1)
    plate(.78, .1, glaze('EAF4FF'), -.18)
    plate(.62, .1, glaze('27B4E8', '2199D6'), -.24)
    with at(0, -.36, 0, tilt=pi / 2):
        ball(0, 0, 0, .19, glaze('FFC53A'), sz=.5)


def jasmine():
    with at(0, .1, -.02, tilt=pi / 2 - .12):
        blossom(0, 0, 0, 1.0, mat('FFF6F2', rough=.45, soft=.25, scale=1.6, other='FFE0EA', bump=0), None, 5, .2, 1, pi / 2)
        ball(0, 0, .12, .24, mat('FFB81F', rough=.5, bump=.5, scale=16), sz=.7)


def jet():
    lathe([(.36, -.62), (.42, -.5), (.42, .5), (.36, .62)], mat('38C6F0', rough=.05, coat=1, other='0D7FC4', scale=3, bump=0, glow=.25))
    b = metal('E8A93A', .22)
    for s in (1, -1):
        lathe([(.5, .42 * s), (.56, .5 * s), (.56, .64 * s), (.42, .74 * s), (.24, .84 * s), (.3, 1.0 * s), (.22, 1.02 * s)], b)
    ring(0, 0, 0, .43, .06, b)
    for s in (-.17, .17):
        ball(s, -.38, .2 * (1 if s > 0 else -1), .07, glow('E8FBFF', 2))


def lantern():
    b, g = metal('C98A2C', .3), glow('FF8A2A', 3.2)
    ball(0, 0, -.08, .7, g)
    for i in range(10):
        a = i * pi / 5 + .16
        tube([(cos(a) * .76 * sin(t), sin(a) * .76 * sin(t), -.08 + .76 * cos(t)) for j in range(13) for t in [.22 + j / 12 * 2.7]], .055, b)
    for z in (-.42, -.08, .26):
        ring(0, 0, z, math.sqrt(.76 ** 2 - (z + .08) ** 2), .055, b)
    lathe([(.4, .56), (.44, .64), (.3, .74), (.12, .84), (.06, .98)], b)
    lathe([(.36, -.74), (.4, -.8), (.22, -.92), (.02, -.98)], b)
    ring(0, 0, 1.0, .12, .035, b, pi / 2)


def mosaic():
    ball(0, 0, 0, .86, stone('F3EAD8'))
    hues = ['E23B3B', 'FFB21E', '2FAE5A', '1F8FE0', '8A4FD0', 'FF7FB0']
    n, r = 0, random.Random(2)
    for i in range(9):
        t = pi * (i + .5) / 9
        k = max(3, round(18 * sin(t)))
        for j in range(k):
            a = 2 * pi * (j + (i % 2) * .5) / k
            d = Vector((sin(t) * cos(a), sin(t) * sin(a), cos(t)))
            if d.y > .35:
                continue
            m = Matrix.Translation(d * .87) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4()
            STACK.append(m)
            box(0, 0, -.02, .23, .23, .1, glaze(hues[(j + i * 2) % 6]), .03)
            STACK.pop()


def kite():
    with at(0, 0, .12, roll=-.35):
        a, b = cloth('FF4F6D'), cloth('FFD23F')
        for pts, m in (([(0, 1), (.66, .2), (0, .2)], a), ([(0, 1), (0, .2), (-.66, .2)], b), ([(-.66, .2), (0, .2), (0, -.8)], a), ([(0, .2), (.66, .2), (0, -.8)], b)):
            standing(pts, 0, .06, m, .01)
        w = wood('B9834C', 'z')
        tube([(0, -.06, -.8), (0, -.06, 1)], .035, w)
        tube([(-.66, -.06, .2), (0, -.12, .24), (.66, -.06, .2)], .035, w)
    pts = [(.3 + .16 * sin(i * .9), 0, -.68 - i * .045) for i in range(9)]
    tube(pts, .03, cloth('FFFFFF'))
    for i, c in ((3, '27A7D8'), (7, 'FF4F6D')):
        for s in (-1, 1):
            ball(pts[i][0] + s * .13, -.03, pts[i][2], .12, cloth(c), sx=1.1, sy=.4, sz=.7)


def jar(glazed=False):
    m = glaze('1C6FC8', '185FB4') if glazed else mat('CC7042', rough=.7, bump=.25, scale=5, other='BA6038')
    lathe([(.42, -.95), (.62, -.8), (.88, -.3), (.9, .1), (.7, .46), (.48, .6), (.46, .72), (.6, .84), (.58, .92), (.4, .9), (.38, .6)], m, n=48, soft=True)
    trim = glaze('FFF3DC') if glazed else mat('F0C59A', rough=.7)
    ring(0, 0, .24, .85, .05, trim)
    ring(0, 0, -.42, .84, .05, trim)
    for i in range(16):
        a = 2 * pi * i / 16
        ball(cos(a) * .92, sin(a) * .92, -.08, .1, trim, sy=1, sz=1.5, n=8)
    if glazed:
        lathe([(.62, .9), (.6, 1.0), (.24, 1.1), (.1, 1.12), (.13, 1.22), (0, 1.28)], metal())


def vine():
    m, t = mat('6E7A2E', rough=.7, other='4A4A20', bump=.3), mat('C9B98A')
    r = random.Random(8)
    for i in range(7):
        a, w = i * .9, .72
        pts = [(cos(a + u * 4.4) * w * (1 - .25 * sin(u * 5)), -.1 + .3 * sin(a * 2 + u * 6), sin(a + u * 4.4 + i) * w) for j in range(20) for u in [j / 19]]
        tube(pts, .085, m, .035)
        for q in pts[2::4]:
            d = Vector((q[0], -.6, q[2])).normalized() * .17
            tube([q, Vector(q) + d], .045, t, .004)
    l = mat('5E9636', rough=.4, coat=.3, other='3A6B26')
    for i in range(13):
        a = i * 2.4
        leaf(cos(a) * .42 * (i % 3 + .7) / 2, -.35, sin(a) * .42 * (i % 3 + .7) / 2, r.uniform(-3, 3), .46, l, .2, .44)


def koi():
    """Seen from above, swimming down and to the left."""
    w = mat('FF6A10', rough=.2, coat=1, other='FFF6EC', scale=1.7, bump=.02, vary=.1)
    fin = mat('FFD9B0', rough=.3, coat=.5, soft=.3, other='FF9A4A', scale=3)
    spine = [Vector((.13 * sin(t * 4.6), 0, -.92 + t * 1.45)) for i in range(15) for t in [i / 14]]
    bm = bmesh.new()
    rings = []
    for i, p in enumerate(spine):
        t = i / 14
        k = .45 * (sin(pi * min(1, t * .8 + .15)) ** .75) * (1 - .45 * t)
        rings.append([bm.verts.new(p + Vector((cos(a) * k, sin(a) * k * .8, 0))) for j in range(16) for a in [2 * pi * j / 16]])
    for a, b in zip(rings, rings[1:]):
        for j in range(16):
            bm.faces.new((a[j], a[(j + 1) % 16], b[(j + 1) % 16], b[j]))
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    put(bm, w).modifiers.new('u', 'SUBSURF').render_levels = 2
    e = spine[-1]
    standing([(e.x, e.z - .08), (e.x + .5, e.z + .5), (e.x + .1, e.z + .34), (e.x - .4, e.z + .56), (e.x - .12, e.z + .1)], 0, .05, fin, .02)
    for s in (-1, 1):
        q = spine[4]
        standing([(q.x + s * .3, q.z), (q.x + s * .8, q.z + .32), (q.x + s * .62, q.z + .44), (q.x + s * .3, q.z + .3)], 0, .05, fin, .02)
        ball(spine[1].x + s * .24, -.22, spine[1].z + .04, .06, mat('1A1A22', rough=.1))


def bulb():
    STACK.append(Matrix.Translation((0, 0, -.05)) @ Matrix.Scale(1.45, 4))
    lathe([(.0, -.55), (.4, -.45), (.52, -.15), (.36, .2), (.12, .45), (.05, .62)], mat('E8C9A0', rough=.5, coat=.3, other='B5764A', scale=3), n=36, ribs=9, depth=.06, soft=True)
    for s in (-1, 1):
        leaf(0, 0, .4, s * .5, .55, mat('8CC152', rough=.4, coat=.4), .2, .28)
    STACK.pop()


def lotus():
    with at(0, .1, -.3, tilt=1.05):
        blossom(0, 0, 0, 1.05, mat('FF7FB2', rough=.4, soft=.3, other='FFD3E4', scale=1.8, bump=.02), None, 8, .35, 3)
        ball(0, 0, .2, .2, mat('FFC832', bump=.5, scale=18), sz=.8)


def spring():
    with at(tilt=pi / 2):
        slab(star(8, .98, .82), -.2, .3, marble('F2E6CF'), .05)
        ring(0, 0, .12, .56, .1, glaze('1E62D0'))
        disc(0, 0, .06, .54, water('38C6F0', '0D7FC4'), .05)
        lathe([(.2, .1), (.12, .3), (.16, .4), (.05, .44)], metal())


def token():
    with at(tilt=pi / 2):
        slab(star(8, 1, .66, pi / 8), -.14, .28, mat('FFB81A', rough=.2, metal=.2, coat=1, bump=0, other='FF9608', scale=1.2), .09)
        slab(star(8, .6, .4, pi / 8), .1, .1, mat('FFE27A', rough=.2, coat=1, bump=0, other='FFF2B0', scale=1.2), .04)


def coin():
    with at(tilt=pi / 2):
        g = mat('FFC23A', rough=.25, metal=.3, coat=1, bump=0, other='F5A31C', scale=1.4)
        lathe([(.9, -.12), (.96, -.08), (.96, .08), (.9, .12), (.78, .12), (.76, .05), (0, .05)], g, n=64)
        slab(star(8, .5, .3), .04, .08, mat('FFE08A', rough=.25, coat=1, bump=0, vary=.05), .03)


def trowel():
    with at(0, 0, 0, roll=-.6):
        with at(tilt=pi / 2):
            slab([(0, -1.12), (.2, -.92), (.36, -.55), (.38, -.2), (.26, .02), (-.26, .02), (-.38, -.2), (-.36, -.55), (-.2, -.92)], -.05, .1, mat('C9D6DE', rough=.25, metal=.55, bump=.03, coat=.4), .04)
        tube([(0, 0, -.05), (0, -.12, .14), (0, 0, .34)], .07, metal())
        lathe([(.0, .3), (.13, .3), (.15, .36), (.12, .42), (.17, .62), (.16, .84), (.19, .98), (.12, 1.08), (0, 1.1)], mat('D2413A', rough=.3, coat=1, bump=.05), n=32)
        ring(0, 0, .4, .14, .035, metal(), 0)


def fan():
    with at(0, 0, 0, roll=-.4):
        with at(0, 0, .3, tilt=pi / 2):
            disc(0, 0, -.03, .68, cloth('F6D27A', 'E8B44A'), .06)
            for r, c in ((.68, 'D2413A'), (.44, '1F8F9C')):
                ring(0, 0, .02, r, .06, cloth(c))
            slab(star(8, .3, .17), .02, .06, cloth('D2413A'), .01)
        tube([(0, .02, .95), (0, .06, -1.05)], .06, mat('8A5230', rough=.4, coat=.5), .075, 14)


ALL = {'t0': pomegranate, 't1': lemon, 't2': fig, 't3': mint, 't4': tile, 't5': jasmine, 'jet': jet, 'lantern': lantern, 'mosaic': mosaic, 'kite': kite,
       'jar1': jar, 'jar2': lambda: jar(True), 'vine': vine, 'koi': koi, 'bulb': bulb, 'lotus': lotus, 'spring': spring, 'star': token, 'coin': coin, 'trowel': trowel, 'fan': fan}

if __name__ == '__main__':
    s = reset()
    s.view_settings.view_transform, s.view_settings.look = 'Standard', 'None'
    s.view_settings.exposure = -.35
    camera((0, -8, 1.6), (0, 0, 0), 256, 256, ortho=2.42)
    sun((.5, .75, -1), 2.6, 'FFF1DC', .3, 'BFD6F2', .75)
    lamp(-3, -5, 4, 3, 230, 'FFF6E8')
    lamp(4, -2, -2, 3, 60, 'CFE2FF')
    lamp(2, 4, 4, 2, 160, 'FFFFFF')
    only = os.environ.get('ONLY', '').split(',')
    for name, f in ALL.items():
        if only != [''] and name not in only:
            continue
        rnd.seed(4)
        f()
        shoot(f'out/pieces/{name}.png')
        wipe()
