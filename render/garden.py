"""One garden: its backdrop, then every piece in three styles (0-2) and in ruins (3), each with its own shadow.
PART=0 blender -b -P render/garden.py"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import people

W, H = 1440, 2160
A = int(os.environ['PART'])
SPOTS = [(0, 0), (0, 5.4), (-3.5, 2.0), (3.5, 2.0), (-2.55, -2.3), (2.55, -2.3), (0, 0)]
# sun direction, strength, colour, sky light, its strength, sky top, sky low, hills, grass, soil
MOODS = [
    ((.5, .62, -.8), 4.2, 'FFE3BD', 'A9CDEB', .6, '5FA9DC', 'FBE6C6', 'A9A58C', '7E9A45', 'B08A5E'),
    ((-.5, .55, -.95), 4.4, 'FFEFD2', 'A9D2F0', .65, '4F9FDC', 'DDF0F2', '8FA878', '6F9A3E', 'A67C50'),
    ((.35, .5, -1.1), 4.6, 'FFF6E6', 'A5D4F2', .7, '3E93D6', 'D3EEF6', '8C9C9A', '69964A', 'B7946A'),
    ((-.7, .5, -.6), 3.9, 'FFCB94', 'B7C4E6', .55, '7BA0D8', 'FFD0A6', 'B08C86', '86934A', 'A87E5A'),
    ((.62, .55, -.72), 4.3, 'FFE9C8', 'A6D6E8', .65, '58B0D8', 'F4F0D0', '7FA08C', '5E9A4A', 'A5825A'),
    ((.45, .5, -.9), 2.5, 'C3D0FF', '7384CC', 1.15, '141E52', '5B5FA8', '2C356C', '3C6656', '6C6076'),
]
SUN = MOODS[A][0]


# Backdrop ---------------------------------------------------------------------

def sky(top, low):
    m = bpy.data.materials.new('sky')
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    g, s, r, e = n.new('ShaderNodeNewGeometry'), n.new('ShaderNodeSeparateXYZ'), n.new('ShaderNodeMapRange'), n.new('ShaderNodeEmission')
    x = n.new('ShaderNodeMix')
    x.data_type = 'RGBA'
    x.inputs[6].default_value, x.inputs[7].default_value = rgb(low), rgb(top)
    r.inputs[1].default_value, r.inputs[2].default_value = 8, 62
    l.new(g.outputs['Position'], s.inputs[0]); l.new(s.outputs[2], r.inputs[0]); l.new(r.outputs[0], x.inputs[0]); l.new(x.outputs[2], e.inputs[0])
    e.inputs[1].default_value = 1.15
    l.new(e.outputs[0], n['Material Output'].inputs[0])
    o = box(0, 240, -40, 500, 1, 220, m, 0)
    o.visible_diffuse = o.visible_shadow = False


def land(y, high, w, m, seed, rough=1.0):
    bm = bmesh.new()
    n = 90
    g = [[bm.verts.new((x, y + j * high * .9, -2 + high * sin(pi / 2 * min(1, j / 5)) * (.55 + .5 * noise.noise(Vector((x * .045 * rough, seed, j * .1))) + .12 * noise.noise(Vector((x * .3 * rough, seed, j * .6)))))) for i in range(n) for x in [(i / (n - 1) - .5) * w]] for j in range(8)]
    for a, b in zip(g, g[1:]):
        for i in range(n - 1):
            bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    put(bm, m)


def cypress(x, y, h, c='2F5E33', full=1):
    cyl(x, y, 0, .09, .5, mat(DARKWOOD, bump=.3))
    for t in (.22, .42, .62, .82):
        leaves(x, y, h * t + .1, h * .135 * full * (1.15 - t * .75), h * .135 * full * (1.15 - t * .75), h * .2, int(620 * full), .055 + h * .012, leafy(c, '1C4427'), .7, 1.4)


def round_tree(x, y, h, r, c, d, n=2200, trunk=DARKWOOD, s=.13):
    m = mat(trunk, rough=.85, bump=.4, scale=9)
    tube([(x, y, 0), (x + .06, y, h * .3), (x - .04, y, h * .6)], .13 * h / 3, m, .08 * h / 3)
    for i in range(4):
        a = i * 1.6 + x
        tube([(x, y, h * .42), (x + cos(a) * r * .35, y + sin(a) * r * .35, h * .66), (x + cos(a) * r * .6, y + sin(a) * r * .6, h * .82)], .06 * h / 3, m, .02)
    leaves(x, y, h * .8, r, r * .95, r * .72, n, s, leafy(c, d))
    for i in range(4):
        a = i * 1.7 + x * 3
        leaves(x + cos(a) * r * .6, y + sin(a) * r * .5, h * (.7 + .1 * (i % 2)), r * .5, r * .5, r * .42, n // 6, s, leafy(c, d))


def backdrop():
    _, _, _, _, _, top, low, hill, green, soil = MOODS[A]
    night = A == 5
    sky(top, low)
    dark = ['5C7A34', '4E7A2C', '4A7A3C', '6A7A34', '447E3A', '2A4C48'][A]
    box(0, 60, -.5, 260, 150, .46, mat(green, rough=1, bump=.4, scale=.5, vary=.3, other=dark), 0)
    r = random.Random(A + 11)
    # Fields, a stream and the village in the valley beyond the wall.
    for i in range(16):
        x, y = (i % 4 - 1.5) * 13 + r.uniform(-2, 2), 23 + (i // 4) * 9 + r.uniform(-1, 1)
        c = r.choice(['C9B45A', '8FA84A', 'B0A050', '7E9A3E', 'D0BC6E'] if not night else ['4A5E7A', '3E5872', '46566E'])
        with at(x, y, -.03, r.uniform(-.12, .12)):
            box(0, 0, 0, r.uniform(9, 12.5), r.uniform(5, 7.5), .05, mat(c, 'brick', rough=1, bump=.5, size=(40, .55), vary=.3), 0)
    tube([(x, 34 + 5 * sin(x * .11 + A) + .08 * x, -.02) for x in range(-50, 51, 4)], .9, water('5FB4C4', '2F86A0') if not night else water('5E76B8', '3C5090'))
    for i in range(15):
        x, y = r.uniform(-17, 17), r.uniform(25, 47)
        w, h = r.uniform(1.7, 2.8), r.uniform(1.4, 2.4)
        with at(x, y, 0, r.uniform(-.3, .3)):
            m = mat(r.choice(['F0E2C4', 'E6C8A0', 'F4EEE2', 'DDAE88']), rough=.95, bump=0)
            box(0, 0, 0, w, w * .8, h, m, .04)
            if i % 3 == 0:
                dome(0, 0, h, w * .33, mat(r.choice(['3E8FA8', 'C9764A', 'F0E8D8']), rough=.6))
            else:
                box(0, 0, h, w * 1.06, w * .86, .14, mat(r.choice(['C9764A', 'B8623C', 'D9C49A']), rough=.9))
            for q in (-.28, .28):
                box(q * w, -w * .4, h * .42, .3, .05, .5, glow('FFC25E', 4) if night else mat('3A4650', bump=0), 0)
    for i in range(46):
        x, y = r.uniform(-22, 22), r.uniform(18, 50)
        k = r.uniform(.8, 1.7)
        cyl(x, y, 0, .1 * k, k, mat(DARKWOOD), n=6)
        leaves(x, y, k * 1.5, k * .85, k * .85, k * .8, 150, .3 * k, leafy(*[('5E8A3A', '3B6A2C'), ('6E9A34', '47762A'), ('4E8A52', '2E6238'), ('7E8F3E', '566E2C'), ('4F9150', '2D6A3E'), ('2F6154', '1C4142')][A]))
    inside = lambda x, y: x * x / 40 + (y - .5) ** 2 / 62 < 1
    edge = [(cos(a) * 6.5 * k, .4 + sin(a) * 8 * k) for i in range(120) for a in [2 * pi * i / 120] for k in [1 + .035 * noise.noise(Vector((cos(a) * 3, sin(a) * 3, A)))]]
    slab(edge, -.3, .3, mat(soil, rough=1, bump=.7, scale=5, vary=.24), 0)
    grass(lambda x, y: not inside(x, y), 60000, .19, leafy(green, '4E6A2A' if not night else '24463F'), -9, 9, -13, 13)
    r = random.Random(A + 3)
    # An old boundary wall with piers; each garden has its own stone.
    wall = mat(['D8B98C', 'C98E68', 'CDBFA6', 'D9A58E', 'C6BE9C', '8A86B4'][A], 'brick', rough=.85, bump=.35, size=(.62, .24), plane='xz', vary=.2)
    cap = stone(['EAD9B8', 'E3C39E', 'E6DECB', 'EBCDB8', 'E2DCBE', 'B4B0D8'][A])
    for s in (-1, 1):
        box(s * 7.4, 9.2, 0, 7.2, .5, 1.7, wall, 0)
        box(s * 7.4, 9.2, 1.7, 7.3, .7, .16, cap)
        for x in (4.0, 7.4, 10.8):
            box(s * x, 9.1, 0, .75, .8, 2.2, cap, .05)
            lathe([(.42, 0), (.44, .1), (.2, .24), (.34, .5), (.24, .78), (.02, 1.0)], cap, s * x, 9.1, 2.2)
    box(0, 9.3, 0, 8, .4, 1.15, wall, 0)
    box(0, 9.3, 1.15, 8, .56, .12, cap)
    greens = [('5E8A3A', '3B6A2C'), ('6E9A34', '47762A'), ('4E8A52', '2E6238'), ('7E8F3E', '566E2C'), ('4F9150', '2D6A3E'), ('2F6154', '1C4142')][A]
    for i, (x, y) in enumerate([(-8.2, 12), (-5.2, 13.6), (-2.2, 14.6), (1.6, 14.2), (4.8, 13.2), (8, 12.2), (-10.5, 9), (10.6, 9), (-11, 15), (11.4, 15.5)]):
        if (i + A) % 3 == 0 or (A == 2 and i % 2):
            cypress(x, y, r.uniform(5, 7.2), greens[1], .9)
        else:
            round_tree(x, y, r.uniform(3.8, 5.2), r.uniform(1.5, 2.1), *greens, n=1500, s=.17)
    # Bushes hold the edges of the view, thickest near the lens.
    pinks = [['F2A541', 'FFF1D8'], ['E2483D', 'FFD36A'], ['4F86D6', 'FFFFFF'], ['F07A9A', 'FFE0E4'], ['8D5CC4', 'FFD84D'], ['BFC8FF', '9F86E8']][A]
    for s in (-1, 1):
        for y, x, k in ((6.4, 7.3, 1.0), (3.4, 7.4, .85), (.6, 7.0, .8), (-2.4, 6.3, .72), (-5.2, 5.1, .66), (-7.4, 3.9, .55)):
            x, y = s * (x + r.uniform(-.2, .3)), y + r.uniform(-.4, .4)
            leaves(x, y, k * .55, k * 1.05, k, k * .75, int(1100 * k), .11, leafy(*greens))
            for _ in range(int(20 * k)):
                a, q = r.uniform(0, 2 * pi), r.uniform(.3, 1)
                blossom(x + cos(a) * k * q, y - abs(sin(a)) * k * q * .9, k * (1.28 - .55 * q * q), .085, mat(r.choice(pinks), rough=.6, bump=0), mat('F5C542', bump=0), 5, .3)
    if night:
        for _ in range(170):
            ball(r.uniform(-110, 110), 236, r.uniform(26, 90), r.choice((.16, .22, .34)), glow('FFFFFF', 5), n=6)
        ball(26, 232, 47, 5.2, glow('FFF3D2', 2.6), n=24)


# Ground -----------------------------------------------------------------------

def paving(v):
    looks = [
        [('E2C9A0', 'C99A6A', '1F7FA8'), ('D98A5E', 'EFD9B4', '2A8F86'), ('CFC8BC', 'A9B7C2', 'D8A23C')],
        [('D79468', 'F0D3A4', 'B53A3A'), ('E6D3AC', 'BFA277', '5E8F3E'), ('C9B7A2', '9C8468', 'E0A23A')],
        [('F1EBDD', '9CC7D6', '1E6FB8'), ('BFD6D2', '6FA3A0', 'F0F4EE'), ('E9D7B4', 'C3A67C', '1F9A94')],
        [('F0CDB8', 'D9967E', 'B8506E'), ('EADFCB', 'B7A08C', '7A9A54'), ('D8A07C', 'F5E3C4', '8A4F86')],
        [('DCE0C4', 'A8BC92', '1C8C8A'), ('EFE3BE', 'D3B36C', '6A4FA8'), ('C4D4CE', '86A8A2', 'E3A73A')],
        [('B9BEDD', '8088BC', 'E6C15A'), ('9FA9C8', '5F6A9C', 'CFE4F2'), ('CDBEDC', '9A86BC', '4FB7C4')],
    ][A][v]
    base, trim, star_c = looks
    k = {0: 'brick', 1: 'checker', 2: 'brick'}[v]
    size = [(.7, .35), (.62, .62), (.9, .45)][v]
    m = mat(base, k, rough=.62, bump=.25, size=size, plane='diag' if v == 1 else 'xy', vary=.16, other=None)
    edge = stone(trim)
    green, dark = [('7FA83E', '5A862E'), ('72A83A', '4C842C'), ('6CAE50', '468A3A'), ('8CA644', '64842E'), ('66AE4C', '3E8A38'), ('3F8070', '28605A')][A]
    lawn = [(cos(a) * 6.1 * k, .4 + sin(a) * 7.6 * k) for i in range(120) for a in [2 * pi * i / 120] for k in [1 + .035 * noise.noise(Vector((cos(a) * 3, sin(a) * 3, A)))]]
    slab(lawn, 0, .012, mat(green, rough=1, bump=.4, scale=1.6, vary=.25, other=dark), 0)
    path = lambda x, y: (abs(x) < 1.44 and y > -7.4) or (abs(x) < 5.1 and abs(y - .3) < 1.18) or x * x + (y - .3) ** 2 < 4.9
    grass(lambda x, y: (x / 6.1) ** 2 + ((y - .4) / 7.6) ** 2 < .97 and not path(x, y), 42000, .13, leafy(green, dark))
    daisy = random.Random(A)
    for _ in range(46):
        x, y = daisy.uniform(-5, 5), daisy.uniform(-6, 6.6)
        if (x / 6.1) ** 2 + ((y - .4) / 7.6) ** 2 < .85 and not path(x, y):
            blossom(x, y, .13, .06, mat(daisy.choice(['FFFFFF', 'FFE38A', 'F9B8CC']), bump=0), mat('F5C542', bump=0), 6, .15)
    # A cross of walks meeting in a round court, with a mosaic star at its heart.
    box(0, -.3, 0, 2.5, 14.4, .05, m, 0)
    box(0, .3, 0, 9.6, 2.0, .048, m, 0)
    for s in (-1, 1):
        box(s * 1.32, -.3, 0, .16, 14.4, .1, edge, .02)
        for t in (-1, 1):
            box(s * 3.3, .3 + t * 1.07, 0, 3.4, .16, .1, edge, .02)
    disc(0, .3, .012, 2.18, edge, .06)
    disc(0, .3, .03, 2.02, m, .06)
    with at(0, .3, .092):
        slab(star([8, 12, 16][v], 1.4, [1.02, 1.05, 1.16][v]), 0, .012, glaze(star_c), 0)
        slab(star([8, 6, 8][v], 1.02, [.6, .6, .78][v], pi / 8), .012, .012, marble('F6EEDC'), 0)
        slab(star(8, .56, .36), .024, .012, glaze(trim), 0)
        slab(star(8, .26, .2), .036, .012, glaze(star_c), 0)


def wild(v=3):
    r = random.Random(A)
    dry = mat(['9A7A52', '8E6A44', '9C8464', '926C50', '8C7450', '565070'][A], rough=1, bump=.6, scale=3, vary=.35)
    for _ in range(26):
        x, y = r.uniform(-4.2, 4.2), r.uniform(-5, 6)
        s = r.uniform(.14, .42)
        slab([(x + cos(a) * s * r.uniform(.7, 1.2), y + sin(a) * s * r.uniform(.7, 1.2)) for i in range(6) for a in [i * pi / 3]], 0, r.uniform(.03, .09), dry if r.random() < .4 else stone(['BFA880', 'B08E6A', 'B8AE9A', 'BE9884', 'B2A684', '7C78A0'][A]), .02)
    grass(lambda x, y: x * x / 22 + (y - .4) ** 2 / 36 < 1 and noise.noise(Vector((x * .8, y * .8, A))) > .02, 5200, .24, leafy('A8A04E' if A < 5 else '55708A', '7C7A34' if A < 5 else '3A5470'))


def ruin(slot):
    r = random.Random(A * 6 + slot)
    big = slot == 1
    st = stone(['CDB58C', 'BE9874', 'C4BAA4', 'C8A08C', 'BCB08C', '8783AE'][A], 4)
    w = 2.5 if big else 1.0
    if big:
        for x, h in ((-2.3, 1.7), (-1.2, .8), (.5, .5), (1.6, 1.1), (2.5, 2.2)):
            box(x, 0, 0, .8, .7, h * r.uniform(.85, 1.1), st, .06, r.uniform(-.1, .1))
        with at(-.4, -1.1, .3, rot=.4, roll=1.45):
            cyl(0, 0, -1, .27, 2, st)
    for _ in range(26 if big else 13):
        a, q = r.uniform(0, 2 * pi), r.uniform(0, 1) ** .6
        s = r.uniform(.1, .34)
        with at(cos(a) * q * w, sin(a) * q * w * .6, 0, r.uniform(0, 3), tilt=r.uniform(-.3, .3)):
            box(0, 0, 0, s * 1.5, s, s * .8, st, .035)
    m = mat('7A5E3C', rough=1, bump=.3)
    for i in range(16 if big else 9):
        a = r.uniform(0, 2 * pi)
        x, y = cos(a) * w * r.uniform(.3, 1), sin(a) * w * .5
        h = r.uniform(.5, 1.1)
        tube([(x, y, 0), (x + r.uniform(-.2, .2), y, h * .6), (x + r.uniform(-.4, .4), y + r.uniform(-.2, .2), h)], .022, m, .006)
    dull = leafy('8A8C44' if A < 5 else '4A6678', '646A30' if A < 5 else '324A60')
    for i in range(5 if big else 3):
        leaves(r.uniform(-w, w), r.uniform(-.3, .3), .2 + (r.uniform(0, 1.3) if big else 0), .55, .45, .34, 330, .1, dull)


# Helpers for pieces --------------------------------------------------------------

def pot(x, y, r, h, m, plant=None):
    lathe([(r * .55, 0), (r * .72, h * .1), (r, h * .6), (r * .86, h * .86), (r * 1.04, h * .92), (r * 1.04, h), (r * .8, h), (r * .78, h * .8)], m, x, y)
    disc(x, y, h * .78, r * .82, mat('4A3322', rough=1), .03, 20)
    if plant:
        plant(x, y, h * .8)


def bush(c, d, r=.4, flower=None, n=420):
    def f(x, y, z):
        leaves(x, y, z + r * .75, r, r, r * .85, n, .085, leafy(c, d))
        if flower:
            for _ in range(16):
                a, q = rnd.uniform(0, 2 * pi), rnd.uniform(.1, 1)
                blossom(x + cos(a) * r * q, y - abs(sin(a)) * r * q, z + r * (.75 + .95 * math.sqrt(1 - q * q * .8)), .085, mat(flower, rough=.55, bump=0), mat('F6C445', bump=0), 5, .35)
    return f


def dome(x, y, z, r, m, fin=None, ribs=0, tall=1.0):
    lathe([(r * .92, 0), (r * 1.04, r * .22 * tall), (r * 1.02, r * .5 * tall), (r * .82, r * .86 * tall), (r * .48, r * 1.16 * tall), (r * .16, r * 1.36 * tall), (.02, r * 1.52 * tall)], m, x, y, z, 40, ribs, .06 if ribs else 0)
    f = fin or metal()
    ball(x, y, z + r * 1.55 * tall, r * .1, f, n=10)
    ball(x, y, z + r * 1.7 * tall, r * .065, f, n=10)
    tube([(x, y, z + r * 1.5 * tall), (x, y, z + r * 1.98 * tall)], r * .025, f, .002)


def column(x, y, z, h, m, r=.13):
    box(x, y, z, r * 3, r * 3, r * .9, m, .02)
    lathe([(r * 1.35, r * .9), (r * 1.1, r * 1.5), (r, r * 2), (r * .84, h - r * 2.4), (r * 1.1, h - r * 1.9), (r * 1.5, h - r)], m, x, y, z, 24)
    box(x, y, z + h - r, r * 3.2, r * 3.2, r, m, .02)


def arcade(w, h, n, m, y=0, z=0, r=.12, band=None):
    """Columns along x carrying pointed arches; returns nothing."""
    step = w / n
    for i in range(n + 1):
        column(-w / 2 + i * step, y, z, h * .58, m, r)
    for i in range(n):
        arch_wall(step / 2, h * .42, step / 2 - r * .9, .0, h * .3, .24, m, y, -w / 2 + (i + .5) * step, z + h * .58)
    if band:
        box(0, y, z + h, w + .5, .42, .16, band)


def lattice(w, h, m, x=0, y=0, z=0, step=.24):
    """A pierced screen of crossing bars in a frame."""
    with at(x, y, z):
        for a, b, c, d in ((0, 0, w, .07), (0, h - .07, w, .07)):
            box(a, 0, b, c, .08, d, m, .01)
        for s in (-1, 1):
            box(s * (w / 2 - .035), 0, 0, .07, .08, h, m, .01)
        n = int((w + h) / step)
        for i in range(1, n):
            q = i * step
            for f in (1, -1):
                x0, z0 = (q, 0) if q < w else (w, q - w)
                x1, z1 = (0, q) if q < h else (q - h, h)
                tube([(f * (x0 - w / 2), 0, z0), (f * (x1 - w / 2), 0, z1)], .018, m, n=5)


def hanging(x, y, z, r, c, drop=.4, frame=None):
    f = frame or metal()
    tube([(x, y, z), (x, y, z - drop)], .012, f, n=5)
    q = z - drop - r
    ball(x, y, q, r * .8, glow(c, 5 if A == 5 else 2.4), n=12)
    for i in range(6):
        a = i * pi / 3
        tube([(x + cos(a) * r * .9 * sin(t), y + sin(a) * r * .9 * sin(t), q + r * .95 * cos(t)) for j in range(9) for t in [.25 + j / 8 * 2.6]], r * .06, f, n=5)
    lathe([(r * .5, 0), (r * .3, r * .3), (.01, r * .5)], f, x, y, q + r * .8, 14)
    ring(x, y, q, r * .9, r * .05, f, n=18)


def cushion(x, y, z, w, m, rot=0, h=.16):
    with at(x, y, z, rot):
        box(0, 0, 0, w, w * .72, h, m, h * .45)


def water_jet(x, y, z, h, r=.3):
    w = mat('E2F6FF', rough=.1, bump=0, soft=.2)
    for i in range(9):
        a = i * 2 * pi / 9
        tube([(x + cos(a) * r * t, y + sin(a) * r * t, z + h * (1 - (2 * t - .75) ** 2 / .5625) if t > .0 else z) for j in range(1, 13) for t in [j / 12 * .74]], .016, w, .007, 5)
    tube([(x, y, z), (x, y, z + h * 1.08)], .026, w, .008)


# 0 Gate Court ---------------------------------------------------------------------

def gate(v):
    body, trim, hue = [('E9CFA0', 'F7EBD2', '1E78B4'), ('CF7F58', 'F3DDB8', '1F8F80'), ('F2EDE2', 'D9C9A8', 'B8433E')][v]
    m, t = mat(body, 'brick', rough=.8, bump=.2, size=(.5, .2), plane='xz', vary=.12), stone(trim)
    arch_wall(1.75, 4.1, 1.05, 1.7, 1.2, 1.0, m)
    arch_wall(1.3, 3.45, 1.0, 1.7, 1.15, .2, glaze(hue), -.52)
    for s in (-1, 1):
        box(s * 1.98, 0, 0, .62, 1.24, 4.3, t, .04)
        for z in (.9, 1.9, 2.9):
            with at(s * 1.98, -.63, z, tilt=pi / 2):
                slab(star(8, .23, .15), 0, .04, glaze(hue), .01)
        # Leaves of the gate stand open on their hinges.
        with at(s * 1.02, -.35, 0, s * -.95 + (pi if s > 0 else 0)):
            box(.48, 0, .05, .94, .1, 2.35, wood('7A4526', 'z'), .02)
            for z in (.4, 1.2, 2.0):
                box(.48, -.06, z, .9, .03, .09, metal('B98232'), .01)
    box(0, 0, 4.1, 4.7, 1.2, .24, t, .03)
    if v == 0:
        for x in (-1.98, 1.98):
            lathe([(.36, 0), (.36, .5), (.42, .56)], t, x, 0, 4.34)
            dome(x, 0, 4.9, .36, glaze(hue))
        dome(0, 0, 4.34, .8, glaze(hue, '14507E'), ribs=16)
    elif v == 1:
        for i in range(9):
            with at(-2 + i * .5, 0, 4.34):
                standing([(-.2, 0), (-.2, .3), (0, .55), (.2, .3), (.2, 0)], 0, .5, t, .02)
        for x in (-1.98, 1.98):
            dome(x, 0, 4.34, .42, metal('C98F35', .35), tall=1.25)
    else:
        box(0, 0, 4.34, 3.2, .9, .5, t, .03)
        for x in (-1.2, -.4, .4, 1.2):
            with at(x, -.47, 4.59, tilt=pi / 2):
                slab(star(6, .17, .09), 0, .04, glaze(hue), .01)
        for x in (-1.3, 0, 1.3):
            dome(x, 0, 4.84, .34 if x else .52, marble('FBF6EC'), ribs=12)


def lamps(v):
    f = metal(['3B4650', 'C08A34', '2F6E66'][v], .4)
    for x, y, h in ((-.75, .5, 2.7), (.6, -.3, 2.25)):
        with at(x, y):
            if v == 0:
                lathe([(.24, 0), (.2, .12), (.08, .22), (.05, h)], f)
                box(0, 0, h, .4, .4, .05, f)
                box(0, 0, h + .05, .28, .28, .46, glow('FFC66B', 3))
                for i in range(4):
                    a = i * pi / 2 + pi / 4
                    tube([(cos(a) * .25, sin(a) * .25, h), (cos(a) * .25, sin(a) * .25, h + .55)], .02, f)
                lathe([(.36, 0), (.2, .2), (.03, .36)], f, z=h + .52)
            elif v == 1:
                tube([(0, 0, 0), (0, 0, h), (.12, 0, h + .3), (.42, 0, h + .36), (.6, 0, h + .16)], .05, f)
                lathe([(.26, 0), (.16, .16), (.05, .24)], f)
                hanging(.6, 0, h + .18, .24, 'FFB050', .1, f)
            else:
                column(0, 0, 0, h * .62, stone('EADCC0'), .15)
                lathe([(.08, 0), (.3, .12), (.36, .3), (.3, .3)], f, z=h * .62)
                for i in range(7):
                    a = i * .9
                    ball(cos(a) * .15, sin(a) * .15, h * .62 + .34, .1, glow('FF9A3A', 4), sz=1.9, n=8)
    pot(-.1, -.75, .3, .42, [mat(TERRA), glaze('1F8F80'), stone('EFE3CB')][v], bush('5E9A3E', '3D7430', .3, ['F5B23C', 'FFFFFF', 'EE6A5A'][v]))


def planters(v):
    if v == 0:
        for x, y, r in ((-.6, .4, .46), (.55, .1, .54), (-.15, -.7, .36)):
            pot(x, y, r, r * 1.5, mat(TERRA, other='A84F2C'), bush('5C9A3C', '3A702C', r * 1.05, ['F6A21E', 'FFD23E', 'E8562A'][int(r * 10) % 3], 520))
    elif v == 1:
        m = glaze('1C6FA8', '124E84')
        for x, y in ((-.7, .1), (.7, .1)):
            pot(x, y, .46, .74, m)
            tube([(x, y, .6), (x + .03, y, 1.5)], .05, mat(DARKWOOD), .04)
            leaves(x, y, 1.95, .55, .55, .52, 900, .09, leafy('3F8A3C', '27602C'))
            for i in range(13):
                a = i * 2.4
                ball(x + cos(a) * .47, y - abs(sin(a)) * .5, 1.75 + (i % 5) * .13, .085, mat('FF9A1E', rough=.4, coat=.4), n=10)
    else:
        s = stone('E8DCC4')
        box(0, 0, 0, 2.3, .85, .55, s, .05)
        box(0, 0, .55, 2.4, .95, .09, s, .03)
        disc(0, 0, .56, .3, mat('4A3322', rough=1), .1)
        for i in range(34):
            x, y = rnd.uniform(-1.02, 1.02), rnd.uniform(-.32, .32)
            h = rnd.uniform(.5, .95)
            tube([(x, y, .6), (x, y, .6 + h)], .013, mat('5B8E3C'), n=5)
            for q in range(5):
                ball(x, y, .6 + h * (.58 + q * .1), .05 - q * .005, mat(['7C5BD0', '5E7BE0', 'B46AD8'][i % 3], rough=.7, bump=0), n=6)
        leaves(0, 0, .72, 1.05, .36, .22, 500, .1, leafy('74A045', '4B7A34'))


def bench(v):
    if v == 0:
        s = marble('EADFC8')
        box(0, 0, .42, 2.1, .62, .12, s, .03)
        for x in (-.75, .75):
            lathe([(.2, 0), (.12, .12), (.17, .3), (.22, .42)], s, x)
        with at(0, .28, .54):
            standing([(-1.0, 0), (-1.0, .4), (-.6, .5), (-.3, .72), (0, .78), (.3, .72), (.6, .5), (1.0, .4), (1.0, 0)], 0, .1, s)
        cushion(-.55, -.02, .54, .5, cloth('C8453A'))
        cushion(.5, -.02, .54, .5, cloth('2A7FA6'), .2)
    elif v == 1:
        w, f = wood('A8683A'), metal('38424A', .45)
        for i in range(5):
            box(0, -.24 + i * .13, .44, 2.1, .1, .045, w, .012)
            box(0, .36 + i * .015, .62 + i * .13, 2.1, .04, .1, w, .012)
        for x in (-.92, .92):
            tube([(x, -.3, 0), (x, -.27, .42), (x, .3, .44), (x, .42, 1.25)], .035, f)
            tube([(x, .3, .44), (x, .42, 0)], .035, f)
            tube([(x, .38, .8), (x, -.1, .78), (x, -.3, .7), (x, -.27, .42)], .028, f)
    else:
        t = mat('E8D7B6', rough=.8)
        box(0, 0, 0, 2.2, .8, .44, t, .04)
        for i in range(9):
            with at(-1 + i * .25, -.41, .22, tilt=pi / 2):
                slab(star(4, .12, .085), 0, .025, glaze(['1F7FB0', 'E0A030'][i % 2]), .005)
        box(0, 0, .44, 2.1, .72, .14, cloth('2D8C7C'), .06)
        with at(0, .38, .1):
            box(0, 0, 0, 2.2, .14, .95, t, .05)
        for x, c in ((-.8, 'F0B63E'), (.8, 'C8453A')):
            with at(x, .15, .58, tilt=-.3):
                box(0, 0, 0, .46, .15, .42, cloth(c), .07)


def fountain(v):
    c, w = [('E9DCC2', '2AA6C0'), ('1E74AE', '35B7C9'), ('D07A4C', '2AA6B4')][v]
    m = glaze(c, '14558A') if v == 1 else marble(c) if v == 0 else mat(c, rough=.7, other='A9552F')
    if v == 2:
        lathe([(1.1, 0), (1.14, .22), (.98, .24), (.95, .12)], stone('E4CBA0'))
        disc(0, 0, .1, .98, water(w), .06)
        with at(-.1, .1, .5, tilt=.0, roll=.85):
            lathe([(.12, -.55), (.34, -.4), (.5, 0), (.4, .34), (.2, .48), (.28, .62), (.22, .64), (.14, .5)], m)
        tube([(.42, .1, .92), (.62, .06, .82), (.7, .04, .5), (.72, .03, .16)], .075, mat('CFF1FA', rough=.08, bump=.1), .1)
        for x in (-.75, .1):
            ball(x, -.55, .2, .17, stone('C9B48E'), sz=.6, rough=.3)
        return
    pts = [(1.12, 0), (1.18, .34), (1.05, .38), (.98, .2)]
    if v == 0:
        slab(star(8, 1.2, 1.02), 0, .36, m, .04)
        disc(0, 0, .34, .96, water(w), .04)
    else:
        lathe(pts, m, n=48, ribs=12, depth=.06)
        disc(0, 0, .22, 1.0, water(w), .06)
    lathe([(.16, .3), (.1, .5), (.13, .7), (.1, .84), (.56, 1.0), (.6, 1.07), (.5, 1.04)], m, n=40)
    disc(0, 0, 1.0, .5, water(w), .04)
    lathe([(.08, 1.0), (.05, 1.25), (.24, 1.38), (.22, 1.4)], m)
    water_jet(0, 0, 1.38, .45, .34)
    water_jet(0, 0, .98, .22, .95)


# 1 Pomegranate Orchard ---------------------------------------------------------------

def store(v):
    wall, roof, door = [('F0DDB6', 'B85A34', '2A7C8C'), ('E3A27C', '7A4A2C', '3E6E3C'), ('F4EEE0', '4E7E8E', 'A8452F')][v]
    m, t = mat(wall, rough=.95, bump=.25, scale=3, vary=.1), wood('6B4022')
    box(0, .3, 0, 4.6, 2.4, 2.5, m, .05)
    if v == 1:
        box(0, .3, 2.5, 4.9, 2.7, .2, stone('F0D9B0'))
        for i in range(10):
            box(-2.2 + i * .49, -.95, 2.25, .1, .5, .12, t, .01)
        for x in (-1.9, 1.9):
            pot(x, -.4, .24, .4, mat(TERRA), None)
        dome(-1.2, .4, 2.7, .7, m, metal())
    else:
        # Rows of half-round clay tiles, each a little out of line.
        with at(0, .3, 2.45):
            for s in (-1, 1):
                for row in range(7):
                    for i in range(21):
                        x = -2.6 + i * .26
                        y, z = s * (1.62 - row * .24), .02 + row * .17
                        with at(x, y, z, 0 if s < 0 else pi, tilt=.62 + rnd.uniform(-.04, .04)):
                            box(0, .1, 0, .235, .36, .07, mat(roof, other='8E3E22' if v == 0 else '2F5A6A', rough=.75, scale=1.7), .03)
            for s in (-1, 1):
                with at(s * 2.24, 0, 0, pi / 2):
                    standing([(-1.25, 0), (0, 1.1), (1.25, 0)], 0, .12, m, .01)
            box(0, 0, 1.17, 5.3, .2, .14, mat(roof), .05)
    arch = arch_line(.52, 1.3, .55)
    standing(arch_line(.66, 1.32, .66), -.9, .08, stone('EFD9AE'), .01)
    standing(arch, -.95, .08, wood(door, 'z') if v != 0 else mat(door, rough=.6, bump=.2), .01)
    ball(.3, -1.02, .95, .05, metal(), n=8)
    for x in (-1.55, 1.55):
        with at(x, 0, .95):
            standing(arch_line(.44, .6, .46), -.9, .1, stone('EFD9AE'), .01)
            standing(arch_line(.33, .6, .36), -.94, .08, mat('2C3A44', rough=.15, coat=1), .005)
            lattice(.66, .7, t, 0, -1.0, 0, .2)
            box(0, -1.05, -.16, 1.0, .34, .16, wood('8A5530'), .02)
            bush('5E9A3E', '3B702E', .26, ['E8433C', 'FFFFFF', 'F2A03A'][v], 240)(x * 0 + .2, -1.08, -.04)
            bush('5E9A3E', '3B702E', .26, ['E8433C', 'FFFFFF', 'F2A03A'][v], 240)(-.22, -1.08, -.04)
    box(0, -1.25, 0, 1.6, .5, .14, stone('E2CBA0'), .03)


def fruit_tree(v):
    c, d, f, r = [('4E8E36', '2F6428', 'D0262C', .13), ('6E9E38', '446E26', 'FF9A1E', .11), ('5A8E4A', '386834', '6A3A8E', .1)][v]
    ring(0, 0, .1, 1.0, .11, stone('DCC49A'))
    disc(0, 0, .0, 1.0, mat('5A3E28', rough=1, bump=.6), .08)
    k = [3.0, 2.8, 3.1][v]
    round_tree(0, 0, k, 1.32, c, d, 2600, ['7A563A', '6E4A30', '8A8070'][v], .11)
    for i in range(26):
        a, t = i * 2.4, (i % 9) / 9
        rr = 1.24 * math.sqrt(1 - (t * 1.5 - .75) ** 2)
        x, y, z = cos(a) * rr, -abs(sin(a)) * rr, k * .8 + (t - .5) * 1.5
        ball(x, y, z, r, mat(f, rough=.3, coat=.7, vary=.3), sz=1.0 if v < 2 else 1.25, n=12)
        if v == 0:
            lathe([(.03, 0), (.055, .06)], mat('B0422A'), x, y, z + r * .9, 6)


def well(v):
    m = [mat('D9BE92', 'brick', rough=.85, size=(.4, .2), plane='xz'), glaze('1F8494', '125C70'), mat('BE6A44', 'brick', size=(.34, .15), plane='xz')][v]
    lathe([(.86, 0), (.86, .72), (.96, .74), (.96, .88), (.7, .88), (.68, .3)], m, n=40)
    disc(0, 0, .35, .7, water(), .05)
    w = wood(['7A4A2A', 'E9DCC0', '5A3A24'][v], 'z')
    for s in (-1, 1):
        box(s * .82, 0, .85, .13, .13, 1.45, w, .02)
    tube([(-.95, 0, 1.75), (.95, 0, 1.75)], .07, wood('8A5A34'))
    tube([(.05, -.05, 1.72), (.05, -.05, 1.15)], .018, mat('D8C08E'))
    lathe([(.13, 0), (.19, .3), (.17, .3), (.12, .04)], wood('A56E3E', 'z') if v != 1 else metal(), .05, -.05, .86)
    if v == 0:
        for s in (-1, 1):
            with at(0, s * .36, 2.42, tilt=s * -.72):
                box(0, 0, 0, 2.3, .95, .07, mat('B5552F', 'brick', size=(.2, .3), other='8C3F24'), .02)
    elif v == 1:
        cyl(0, 0, 2.28, 1.1, .1, marble())
        dome(0, 0, 2.38, .92, glaze('1F8494', '125C70'), ribs=16, tall=.72)
    else:
        box(0, 0, 2.28, 2.1, .16, .14, w)
        leaves(0, 0, 2.5, 1.2, .5, .34, 1000, .1, leafy('5F9A3E', '3A6E2C'))
        for i in range(16):
            blossom(rnd.uniform(-1, 1), -.4 - rnd.uniform(0, .15), 2.35 + rnd.uniform(0, .4), .1, mat('FF8AA8', bump=0), mat('F6C445', bump=0), 5)


def picnic(v):
    a, b, c = [('B5302E', 'F1D9A0', '1F5F7A'), ('1F7C74', 'F6E7C4', 'D98A2B'), ('6A3C86', 'F3D7B8', 'C9474F')][v]
    with at(rot=[.18, -.12, .1][v]):
        if v == 1:
            disc(0, 0, .0, 1.4, cloth(a), .03, r2=1.05)
            disc(0, 0, .03, 1.22, cloth(b), .006, r2=.9)
            disc(0, 0, .036, 1.12, cloth(a), .006, r2=.81)
        else:
            box(0, 0, 0, 2.7, 1.8, .03, cloth(a), .01)
            box(0, 0, .03, 2.4, 1.5, .006, cloth(b), 0)
            box(0, 0, .036, 2.24, 1.34, .006, cloth(a), 0)
        for x in (-.7, 0, .7):
            with at(x, 0, .044):
                slab(star(8, .3, .19), 0, .005, cloth(b), 0)
                slab(star(8, .17, .1), .005, .005, cloth(c), 0)
        cushion(-.95, .5, .04, .55, cloth(c), .3, .2)
        cushion(.98, .48, .04, .55, cloth(b), -.3, .2)
        cushion(-.1, .66, .04, .5, cloth(c), 0, .2)
        lathe([(.5, 0), (.52, .03), (.46, .03)], metal(), .05, -.12, .05)
        t = metal('D8A544', .2)
        lathe([(.08, 0), (.17, .08), (.18, .18), (.1, .28), (.06, .32), (.07, .36), (.01, .42)], t, -.12, -.08, .08)
        tube([(.04, -.08, .2), (.16, -.1, .26), (.2, -.11, .36)], .025, t, .014)
        for x, y in ((.3, -.3), (.36, 0)):
            lathe([(.03, 0), (.055, .02), (.075, .12), (.065, .12)], glaze(c), x, y, .08, 16)
        for i in range(5):
            ball(.0 + cos(i * 1.3) * .11, -.38 + sin(i * 1.3) * .08, .13 + (.09 if i == 4 else 0), .075, mat(['D0262C', 'FF9A1E', '6A3A8E'][v], rough=.3, coat=.6), n=10)


def cart(v):
    c = ['2B7F8C', 'C94F38', 'E0A835'][v]
    w, p = wood('8E5A32'), mat(c, rough=.55, bump=.1)
    if v == 2:
        for x, y, q in ((-.75, .15, 'D0262C'), (.0, .3, 'FFC81E'), (.72, .1, '6FAE3C'), (-.35, -.5, 'FF8A1E'), (.45, -.52, '6A3A8E')):
            lathe([(.27, 0), (.38, .32), (.41, .34), (.38, .36), (.3, .1)], mat('C99A5A', 'brick', size=(.09, .05), plane='xz', bump=.5, rough=.9), x, y, 0, 26)
            for i in range(11):
                a = i * 2.4
                ball(x + cos(a) * .24 * ((i % 4) + 1) / 4, y + sin(a) * .24 * ((i % 4) + 1) / 4, .4 + .07 * (3 - i % 4) * .7, .1, mat(q, rough=.3, coat=.6), n=10)
        return
    box(0, 0, .55, 1.9, 1.0, .08, w)
    for y in (-.48, .48):
        box(0, y, .6, 1.95, .06, .34, p, .015)
    for x in (-.95, .95):
        box(x, 0, .6, .06, 1.0, .34, p, .015)
    for y in (-.58, .58):
        with at(-.25, y, .5, tilt=pi / 2):
            ring(0, 0, 0, .46, .05, wood('6B3F26'))
            ball(0, 0, 0, .09, metal(), n=10)
            for i in range(5):
                a = i * pi / 5
                tube([(cos(a) * .45, sin(a) * .45, 0), (-cos(a) * .45, -sin(a) * .45, 0)], .025, w)
    for y in (-.4, .4):
        tube([(.8, y, .6), (1.6, y, .5)], .035, w)
        tube([(.8, y, .55), (.8, y, 0)], .035, w)
    cols = [['D0262C', 'E8433C', 'FF9A1E'], ['FFC81E', 'FF9A1E', '8DB83E']][v]
    for i in range(64):
        x, y = -.8 + (i % 9) * .2, -.34 + (i // 9 % 5) * .17
        ball(x + rnd.uniform(-.03, .03), y, .72 + rnd.uniform(.06, .2) + (.12 if i > 44 else 0), .115, mat(cols[int((x + 1) / .68) % 3], rough=.3, coat=.6), n=10)
    if v == 1:
        for x in (-.9, .9):
            for y in (-.45, .45):
                tube([(x, y, .9), (x, y, 1.95)], .03, w)
        for i in range(8):
            with at(-.875 + i * .25, 0, 1.98):
                for s in (-1, 1):
                    with at(0, s * .3, .1, tilt=s * -.45):
                        box(0, 0, 0, .25, .68, .025, cloth(['F7EBD2', 'C94F38'][i % 2]), .005)


# 2 Rill Court -----------------------------------------------------------------------

def cascade(v):
    c, t, g = [('EFE6D2', 'FFFFFF', '1E6FB8'), ('C98A62', 'F2DDB4', '1F9A94'), ('B9C6C4', 'EEF3EE', '2F5FA0')][v]
    m, tr = mat(c, 'brick', rough=.75, size=(.6, .28), plane='xz', vary=.1, bump=.15), marble(t)
    box(0, .5, 0, 5.4, 1.2, 1.2, m, .03)
    box(0, .8, 1.2, 3.6, .7, 1.3, m, .03)
    box(0, .5, 1.2, 5.6, 1.3, .1, tr)
    box(0, .8, 2.5, 3.8, .84, .12, tr)
    standing(arch_line(.95, 1.0, .8), .95, .5, glaze(g), .01, 0, 2.6)
    standing(arch_line(.7, .9, .65), .65, .25, tr, .01, 0, 2.6)
    # The chute: carved scales break the water into light.
    fall = mat('C4EDF6', rough=.1, bump=.9, scale=7, other='5FBCD2', coat=1)
    for z0, z1, y0, y1 in ((2.62, 1.3, .4, .02), (1.3, .2, -.12, -.55)):
        for i in range(7):
            q = i / 6
            for j in range(5):
                with at(-.44 + j * .22, y0 + (y1 - y0) * q, z0 + (z1 - z0) * q, tilt=.95):
                    ball(0, 0, 0, .13, tr, sz=.5, n=8)
        tube([(0, y0 - .08, z0 + .1), (0, (y0 + y1) / 2 - .1, (z0 + z1) / 2 + .08), (0, y1 - .1, z1)], .09, fall)
        with at(0, (y0 + y1) / 2 - .02, z1 - .02, tilt=-math.atan2(y0 - y1, z0 - z1)):
            box(0, 0, 0, 1.06, .08, (z0 - z1) * 1.04, fall, .03)
    for s in (-1, 1):
        for x in (1.0, 1.75, 2.35):
            if v == 0 or x > 1.5:
                standing(arch_line(.22, .45, .24), -.12, .06, glaze(g), .005, s * x, .3)
        with at(s * 2.3, .5, 1.3):
            pot(0, 0, .3, .46, glaze(g) if v != 1 else mat(TERRA), bush('4F8F48', '2F6A36', .34, ['FFFFFF', 'F2A03A', 'E86A8A'][v]))
        if v == 2:
            dome(s * 1.5, .8, 2.62, .3, glaze(g))
    lathe([(1.2, 0), (1.3, .26), (1.14, .28), (1.1, .1)], tr, 0, -.9)
    disc(0, -.9, .1, 1.12, water('2AA6C0'), .07)
    for i in range(12):
        ball(rnd.uniform(-.5, .5), -.72 + rnd.uniform(-.12, .1), .18, rnd.uniform(.05, .11), mat('F2FCFF', rough=.4, bump=0), sz=.5, n=8)


def cypresses(v):
    if v == 0:
        for x, y, h in ((-.7, .5, 3.9), (.45, .2, 4.5), (-.15, -.6, 3.2)):
            cypress(x, y, h, '35693A', 1.0)
            ring(x, y, .06, .34, .07, stone('EDE4D0'), n=20)
    elif v == 1:
        for x, y in ((-.65, .1), (.65, .1)):
            pot(x, y, .42, .66, glaze('1F9A94', '146E70'))
            for i in range(5):
                q = .42 - i * .07
                leaves(x, y, .95 + i * .52, q, q, q * .78, 420, .07, leafy('3E8242', '28602F'), .85)
    else:
        for x, y, h in ((-.75, .3, 2.6), (.1, .5, 3.2), (.8, 0, 2.4)):
            cyl(x, y, 0, .07, h, mat('B9A88C', rough=.8, bump=.3))
            for i in range(17):
                a = i * 2.4
                l = 1.0
                pts = [(x + cos(a) * l * t, y + sin(a) * l * t, h + .75 * t - 1.25 * t * t + (.3 if i % 2 else 0) * t) for j in range(7) for t in [j / 6]]
                tube(pts, .018, mat('6E8E3A'), .006, 5)
                for p, q in zip(pts[1:], pts[2:]):
                    leaves(p[0], p[1], p[2] - .03, .1, .1, .07, 16, .15, leafy('5F9440', '3E6E30'))
            disc(x, y, 0, .3, mat('5A3E28', rough=1), .07)


def wheel(v):
    w = wood(['8A5630', '6E7F86', 'B5532E'][v])
    r = 1.12
    box(-.95, .25, 0, .34, .9, 1.45, mat(['D8C6A2', 'C98A62', 'E9E2D2'][v], 'brick', size=(.36, .18), plane='xz'), .03)
    box(.95, .25, 0, .34, .9, 1.45, mat(['D8C6A2', 'C98A62', 'E9E2D2'][v], 'brick', size=(.36, .18), plane='xz'), .03)
    tube([(-1.1, .25, 1.35), (1.1, .25, 1.35)], .08, wood('5A3822'))
    with at(0, .25, 1.35, rot=.62, tilt=pi / 2):
        for y in (-.22, .22):
            ring(0, 0, y, r, .05, w)
            ring(0, 0, y, r * .55, .035, w)
            for i in range(6):
                a = i * pi / 6
                tube([(cos(a) * r, sin(a) * r, y), (-cos(a) * r, -sin(a) * r, y)], .034, w)
        for i in range(12):
            a = i * pi / 6
            with at(cos(a) * r, sin(a) * r, 0, a):
                box(0, 0, -.24, .1, .34, .48, w if v != 2 else mat('E8C36A', rough=.6), .02)
    box(0, -.55, 0, 2.3, 1.1, .2, stone(['E4D6B6', 'D8B48A', 'EDE8DC'][v]), .05)
    box(0, -.55, .2, 2.0, .8, .01, water('2AA6C0'), 0)


def pool(v):
    m = [marble('F4EFE2'), stone('DDB98A'), glaze('2C6AA8', '1A4A84')][v]
    outline = [star(8, 1.35, 1.12), [(-1.35, -.9), (1.35, -.9), (1.35, .9), (-1.35, .9)], star(12, 1.3, 1.08)][v]
    inner = [(x * .84, y * (.84 if v != 1 else .78)) for x, y in outline]
    with at(k=1):
        slab(outline, 0, .24, m, .03)
        slab(inner, .235, .012, water(['2AA6C0', '1F9A94', '35A6D0'][v]), 0)
    for i in range(7):
        a = i * 2.4 + v
        x, y = cos(a) * (.35 + .08 * i), sin(a) * (.25 + .05 * i)
        disc(x, y, .25, .16, mat('4F9A4A', rough=.4, coat=.4), .012, 14)
        if i % 2:
            blossom(x, y, .27, .15, mat(['FFC2D6', 'FFFFFF', 'FFD98A'][v], bump=0, soft=.2), mat('F6C445', bump=0), 8, .5, 2)
    if v != 1:
        water_jet(0, .1, .25, .8 if v == 0 else .5, .42 if v == 0 else .7)
    else:
        for x in (-.75, 0, .75):
            water_jet(x, .1, .25, .5, .25)


def crossing(v):
    chan = [(-1.5, .3), (1.5, .75), (1.5, -.35), (-1.5, -.8)]
    slab(chan, 0, .06, stone('DCCBA6'), .02)
    slab([(x * .99, y * .72) for x, y in chan], .055, .012, water('2AA6C0'), 0)
    with at(0, 0, 0, .15 + pi / 2):
        if v == 0:
            n = 11
            for i in range(n):
                t = i / (n - 1)
                x = -1.05 + 2.1 * t
                box(x, 0, .1 + .42 * sin(pi * t), .2, 1.0, .07, wood('B4472E', 'y'), .015)
            for y in (-.5, .5):
                tube([(-1.1 + 2.2 * i / 12, y, .62 + .42 * sin(pi * i / 12)) for i in range(13)], .04, wood('B4472E'))
                for i in range(0, 13, 3):
                    x = -1.1 + 2.2 * i / 12
                    tube([(x, y, .1 + .42 * sin(pi * i / 12)), (x, y, .72 + .42 * sin(pi * i / 12))], .035, wood('8E3422', 'z'))
        elif v == 1:
            m = mat('E3CDA4', 'brick', size=(.3, .16), plane='xz', bump=.2)
            for y in (-.5, .5):
                standing([(-1.15, 0)] + [(-.6 * cos(a), .36 * sin(a)) for i in range(9) for a in [pi * i / 8]] + [(1.15, 0), (.8, .5), (0, .72), (-.8, .5)], y, .14, m)
            for i in range(9):
                t = i / 8
                box(-1 + 2 * t, 0, .06 + .5 * sin(pi * t), .27, .9, .07, stone('EAD9B4'), .015)
        else:
            for i, x in enumerate((-1.0, -.5, 0, .5, 1.0)):
                with at(x, (-.1, .12)[i % 2], .02):
                    slab(star(8, .3, .25), 0, .16, marble('F2EAD8'), .02)
                    slab(star(8, .17, .11), .16, .01, glaze('1E6FB8'), 0)
    for x, y in ((-1.2, .75), (1.25, -.75), (1.2, 1.05)):
        leaves(x, y, .22, .32, .26, .28, 260, .12, leafy('6A9E46', '40732F'), .5, 1.5)


# 3 Rose Terrace -----------------------------------------------------------------------

def rose_cloud(x, y, z, rx, ry, rz, c, n=40, leaf=900):
    leaves(x, y, z, rx, ry, rz, leaf, .09, leafy('4F8A3C', '2F6430'))
    for _ in range(n):
        a, b = rnd.uniform(pi, 2 * pi), rnd.uniform(-.3, 1.2)
        with at(x + cos(a) * cos(b) * rx, y + sin(a) * cos(b) * ry, z + sin(b) * rz, tilt=.7):
            blossom(0, 0, 0, .1, mat(rnd.choice(c), rough=.6, bump=0, soft=.15), None, 5, .55, 3)


def pergola(v):
    m, c = [(wood('F3E9DA', 'z'), ['F06A8C', 'F9A8BC']), (wood('8A5732', 'z'), ['FFFFFF', 'FFE3B0']), (marble('F2E2D2'), ['C2408A', '8E4FC0', 'F2A0D0'])][v]
    for x in (-2.3, -.8, .8, 2.3):
        for y in (-.7, .9):
            column(x, y, 0, 2.7, m, .11) if v == 2 else box(x, y, 0, .17, .17, 2.7, m, .02)
    for y in (-.7, .9):
        box(0, y, 2.7, 5.3, .15, .18, m)
    for i in range(11):
        box(-2.5 + i * .5, .1, 2.88, .09, 2.3, .14, m)
    if v == 1:
        for x in (-1.55, 1.55):
            lattice(1.4, 2.2, wood('8A5732'), x, .9, .3)
    for x, k in ((-2.2, 1), (-1.1, .85), (0, .95), (1.2, .85), (2.2, 1)):
        rose_cloud(x, -.2, 3.12, .75, .95, .34 * k, c, 34, 700)
    for x in (-2.3, 2.3):
        rose_cloud(x, -.78, 1.7, .32, .26, 1.3, c, 30, 600)
    for x in (-.8, .8):
        for i in range(5):
            leaves(x + rnd.uniform(-.2, .2), -.8, 2.75 - i * .17, .1, .1, .12, 45, .08, leafy('4F8A3C', '2F6430'))


def swing(v):
    f = [wood('F3E9DA', 'z'), metal('B98A3A', .35), wood('7A4A2A', 'z')][v]
    if v == 1:
        for y in (-.4, .4):
            tube([(1.05 * cos(a), y, 2.35 * sin(a)) for i in range(17) for a in [pi * i / 16]], .05, f)
        tube([(0, -.4, 2.35), (0, .4, 2.35)], .05, f)
    else:
        for s in (-1, 1):
            tube([(s * 1.15, -.6, 0), (s * 1.0, 0, 2.4)], .06, f)
            tube([(s * 1.15, .6, 0), (s * 1.0, 0, 2.4)], .06, f)
        box(0, 0, 2.36, 2.4, .13, .13, f)
    for s in (-.6, .6):
        for y in (-.16, .16):
            tube([(s, 0, 2.3), (s, y, .62)], .014, mat('D8C08E'), n=5)
    box(0, 0, .52, 1.45, .56, .07, wood('B98452'), .02)
    box(0, 0, .59, 1.35, .5, .1, cloth(['E77E96', '2F8C88', 'E3A63A'][v]), .045)
    with at(0, .24, .62, tilt=-.15):
        box(0, 0, 0, 1.4, .06, .48, wood('B98452'), .02)
    for x, c in ((-.42, 'FFF1DC'), (.42, ['9A5FA8', 'F2B84A', 'B5452F'][v])):
        with at(x, .1, .69, tilt=-.35):
            box(0, 0, 0, .36, .13, .34, cloth(c), .06)
    rose_cloud(0, 0, 2.5 if v != 1 else 2.42, .95, .3, .2, [['F06A8C', 'F9C0CC'], ['FFD98A', 'FFFFFF'], ['F0693E', 'FFB65C']][v], 22, 420)


def sundial(v):
    m = [marble('F0E3D2'), stone('D9A882'), glaze('8A4F86', '5E3264')][v]
    disc(0, 0, 0, 1.05, stone('E6CDB4'), .08)
    if v == 2:
        lathe([(.4, .08), (.3, .2), (.16, .5), (.2, .9), (.42, 1.05)], m)
        g = metal()
        for t, q in ((pi / 2, 0), (pi / 2 - .5, .8), (.4, 0)):
            with at(0, 0, 1.65, q):
                ring(0, 0, 0, .56, .035, g, t)
        tube([(-.38, 0, 1.2), (.38, 0, 2.1)], .02, g)
        ball(0, 0, 1.65, .12, glaze('F2B84A'), n=14)
    else:
        lathe([(.36, .08), (.34, .2), (.2, .3), (.17, .85), (.3, .95), (.5, 1.0), (.52, 1.08)] if v == 0 else [(.44, .08), (.4, .5), (.34, .9), (.6, 1.0), (.6, 1.1)], m)
        slab(star(8 if v else 24, .55, .5), 1.08, .05, metal('C9963E'), .01)
        with at(0, 0, 1.13, .5):
            standing([(-.3, 0), (.22, 0), (.22, .42)], 0, .03, metal('8E6424'), .005)
        for i in range(12):
            a = i * pi / 6
            box(cos(a) * .43, sin(a) * .43, 1.13, .035, .09, .012, mat('4A3322'), 0, a - pi / 2)
    for i in range(9):
        a = i * 2 * pi / 9
        leaves(cos(a) * .95, sin(a) * .95, .16, .2, .2, .16, 110, .08, leafy('7FA05A', '56803E'))
        blossom(cos(a) * .95, sin(a) * .95 - .1, .3, .08, mat(['F9A8BC', 'FFFFFF', 'F2B84A'][v], bump=0), mat('F6C445', bump=0))


def rose_bed(v):
    b = [stone('EBD2BC'), mat('B5603E', 'brick', size=(.25, .1), plane='xz'), wood('8A5732')][v]
    out = [[(cos(a) * 1.4, sin(a) * .95) for i in range(40) for a in [2 * pi * i / 40]], [(-1.4, -.85), (1.4, -.85), (1.4, .85), (-1.4, .85)], star(8, 1.4, 1.12)][v]
    slab(out, 0, .26, b, .03)
    slab([(x * .87, y * .85) for x, y in out], .2, .08, mat('54392A', rough=1, bump=.6), 0)
    cs = [['E23A5E', 'F2748E'], ['FFD36A', 'FFF1C4'], ['FFFFFF', 'F9C0CC', 'E77E96']][v]
    for x, y in ((-.85, .15), (0, .35), (.85, .15), (-.45, -.38), (.45, -.38)):
        rose_cloud(x, y, .58, .42, .36, .34, cs, 20, 340)


def tea(v):
    c = ['F3E9DA', '2F6E66', 'A8683A'][v]
    m = wood(c) if v == 2 else mat(c, rough=.45, coat=.4)
    cloths = cloth(['F9D3D6', 'FFF3DC', '8E4F86'][v], None)
    lathe([(.3, 0), (.08, .1), (.07, .66), (.3, .7)], m)
    if v == 1:
        slab(star(8, .74, .64), .7, .06, m, .01)
    else:
        cyl(0, 0, .7, .72, .05, m)
        lathe([(.75, .3), (.73, .74), (.72, .77), (0, .77)], cloths, n=48, ribs=14, depth=.07)
    for a in (2.6, .55, 4.4 if v == 2 else 1.57):
        x, y = cos(a) * 1.12, sin(a) * .82
        with at(x, y, 0, a + pi / 2):
            if v == 2:
                lathe([(.27, 0), (.32, .1), (.32, .34), (.27, .42)], cloth('E3A63A'), n=24)
            else:
                cyl(0, 0, .42, .28, .05, m)
                for i in range(4):
                    b = i * pi / 2 + .78
                    tube([(cos(b) * .22, sin(b) * .22, .42), (cos(b) * .28, sin(b) * .28, 0)], .022, m)
                cyl(0, 0, .47, .26, .06, cloth(['E77E96', 'F2B84A', 'E3A63A'][v]))
                tube([(.27 * cos(q), -.12 - .2 * sin(q) * 0 - .14, .47 + .6 * sin(q)) for i in range(11) for q in [pi * i / 10]], .025, m)
    t = glaze(['7FB7D8', 'F6EEDC', '2F8C88'][v])
    lathe([(.07, 0), (.14, .06), (.15, .15), (.08, .22), (.03, .25), (.03, .29)], t, -.18, .05, .78)
    tube([(-.05, .05, .86), (.05, .05, .92), (.08, .05, 1.0)], .024, t, .014)
    for x, y in ((.2, -.2), (-.12, -.36), (.36, .1)):
        lathe([(.09, 0), (.1, .015), (.03, .02), (.06, .04), (.07, .09), (.06, .09)], t, x, y, .78, 18)
    lathe([(.02, 0), (.02, .1), (.2, .11), (.2, .13)], metal(), .16, .22, .78)
    for i in range(5):
        ball(.16 + cos(i * 1.25) * .1, .22 + sin(i * 1.25) * .1, .94, .05, mat(['F9A8BC', 'E3A63A', 'C2408A'][v]), n=8)


# 4 Peacock Lawn ------------------------------------------------------------------------

def bird(k=1.0, c='1F6FD0', d='16A08C', fan=False):
    with at(k=k):
        m = mat(c, rough=.3, coat=.4, other=d, scale=3)
        ball(0, .02, .42, .17, m, 1, 1.5, 1, n=14)
        tube([(0, -.16, .5), (0, -.27, .66), (0, -.25, .84), (0, -.27, .95)], .075, m, .045)
        ball(0, -.29, .97, .062, m, n=12)
        tube([(0, -.34, .965), (0, -.42, .945)], .02, mat('E9C27A'), .004)
        for i in range(-2, 3):
            tube([(0, -.28, 1.02), (i * .035, -.26, 1.14)], .005, mat('D9A23A'), n=4)
            ball(i * .037, -.26, 1.15, .015, m, n=6)
        for s in (-.06, .06):
            tube([(s, 0, .3), (s, -.02, 0)], .013, mat('8A6A44'), n=5)
        eye, rim = mat('1B3FA8', rough=.3, metal=.3), mat('23A06A', rough=.35, metal=.25, other='B7A43A')
        for r, n in ((.95, 15), (.7, 12), (.46, 9)):
            for i in range(n):
                a = pi * (i + .5) / n
                x, z = cos(a) * r, sin(a) * r
                if fan:
                    tube([(0, .2, .45), (x, .28 + .1 * r, .45 + z)], .012, rim, n=4)
                    with at(x, .27 + .1 * r, .45 + z, tilt=pi / 2):
                        disc(0, 0, 0, .1, rim, .012, 14, .12)
                        disc(0, 0, .012, .05, eye, .012, 12)
        if not fan:
            for i in range(9):
                x = (i - 4) * .05
                pts = [(x * .4, .2, .46), (x, .7, .3), (x * 1.8, 1.25, .08)]
                tube(pts, .035, rim, .05)
                disc(pts[2][0], pts[2][1], .1, .055, eye, .015, 12)


def aviary(v):
    f, d = [(metal('D3A244', .3), 1.15), (mat('F4F1E6', rough=.4, coat=.4), .8), (metal('2C7F78', .35), 1.0)][v]
    b = [marble('EEE8D6'), glaze('1C8C8A', '12605E'), stone('E0CFA6')][v]
    slab(star(8, 2.35, 2.17, pi / 8), 0, .34, b, .04)
    r, h = 1.95, 2.5
    n = 24
    for i in range(n):
        a = 2 * pi * i / n
        tube([(cos(a) * r, sin(a) * r, .34), (cos(a) * r, sin(a) * r, h)] + [(cos(a) * r * cos(t), sin(a) * r * cos(t), h + r * d * sin(t)) for j in range(1, 8) for t in [pi / 2 * j / 7.2]], .032 if i % 3 else .06, f, n=6)
    for z, q in ((.4, r), (1.4, r), (h, r), (h + r * d * .7, r * .72)):
        ring(0, 0, z, q, .05, f)
    dome(0, 0, h + r * d - .05, .3, f)
    tube([(-1.1, 0, 1.75), (1.1, 0, 1.6)], .05, wood('8A5732'))
    for i, (x, z, c) in enumerate(((-.7, 1.76, 'F2B02E'), (-.25, 1.72, '2FA6D8'), (.35, 1.68, 'E8563E'), (.8, 1.66, '6FC24A'))):
        ball(x, -.02, z + .13, .11, mat(c, rough=.6), sz=1.25, n=12)
        ball(x, -.06, z + .3, .075, mat(c, rough=.6), n=10)
        tube([(x, -.12, z + .3), (x, -.18, z + .28)], .02, mat('F2A03A'), .003, 5)
        tube([(x, .05, z + .08), (x, .16, z - .16)], .035, mat(c), .02)
    round_tree(.1, .6, 1.9, .7, '5FA04C', '3A7238', 700, s=.09)


def topiary(v):
    g = leafy('3F8A44', '2A6433')
    if v == 0:
        for x, y in ((-.7, .2), (.65, 0)):
            pot(x, y, .38, .5, glaze('1C8C8A'))
            for z, r in ((.95, .5), (1.65, .38), (2.2, .27)):
                leaves(x, y, z, r, r, r, int(1500 * r), .055, g, .92)
            cyl(x, y, .4, .04, 1.8, mat(DARKWOOD))
    elif v == 1:
        disc(0, 0, 0, .95, stone('E2DCBE'), .12)
        for t in range(44):
            u = t / 43
            a, r = u * 4.2 * pi, .72 * (1 - u * .82)
            leaves(cos(a) * r * .7, sin(a) * r * .7, .3 + u * 2.5, r * .5 + .06, r * .5 + .06, .15, 110, .055, g, .8)
        cyl(0, 0, 0, .07, 2.6, mat(DARKWOOD))
    else:
        box(0, .1, 0, 1.9, .9, .55, stone('E2DCBE'), .04)
        # A leafy peacock.
        leaves(-.25, 0, 1.0, .5, .36, .4, 1000, .055, g, .9)
        for i in range(7):
            leaves(-.62 - .05 * sin(i * .5), 0, 1.15 + i * .12, .15, .15, .13, 150, .05, g, .85)
        leaves(-.7, 0, 1.98, .17, .15, .14, 240, .05, g, .9)
        for i in range(9):
            u = i / 8
            leaves(.15 + u * .75, .05, 1.15 + .75 * sin(u * 1.7), .3, .24, .26 + .1 * u, 330, .055, leafy('58A04A', '357A3A'), .85)
        for i in range(12):
            blossom(.5 + rnd.uniform(-.3, .55), -.26, 1.5 + rnd.uniform(-.3, .55), .07, mat('8A5CD0', bump=0), mat('F6C445', bump=0))


def dovecote(v):
    m = [mat('F3EAD2', rough=.9, bump=.2), mat('C98A62', 'brick', size=(.3, .14), plane='xz'), mat('DDE6DC', rough=.8)][v]
    c = ['C9563A', '1C8C8A', '6A4FA8'][v]
    if v == 2:
        cyl(0, 0, 0, .1, 1.5, wood('F4F1E6', 'z'))
        box(0, 0, 1.5, 1.2, 1.2, .08, wood('F4F1E6'))
        lathe([(.52, 0), (.52, .85)], m, 0, 0, 1.58, 8)
        lathe([(.74, 0), (.02, .7)], mat(c, 'brick', size=(.14, .12), plane='xz'), 0, 0, 2.43, 8)
        holes = [(1.85, .5), (2.2, .5)]
        hr = .515
    else:
        lathe([(.86, 0), (.72, 1.3), (.66, 2.35), (.8, 2.42), (.8, 2.5)], m, n=36)
        dome(0, 0, 2.5, .72, glaze(c), ribs=16 if v else 0, tall=.95)
        hr, holes = .73, [(1.35, 0), (1.72, 0), (2.08, 0)]
    for q, (z, _) in enumerate(holes):
        for i in range(-2, 3):
            a = -pi / 2 + i * .5 + (.25 if q % 2 else 0)
            with at(cos(a) * (hr - .02 * q), sin(a) * (hr - .02 * q), z, a + pi / 2):
                standing(arch_line(.085, .1, .09), -.0, .05, mat('2B2A2E', rough=1), 0)
                box(0, -.06, -.04, .22, .16, .03, wood(), .005)
    for x, y, z in ((-.2, -.82 if v != 2 else -.52, 1.35 if v != 2 else 1.6), (.62, -.55, .0), (-.55, -.95, 0), (.25, -1.1, 0)):
        w = mat('FBFAF6', rough=.7, bump=.05)
        ball(x, y, z + .13, .1, w, 1.45, 1, 1, n=12)
        ball(x - .13, y, z + .24, .055, w, n=10)
        tube([(x - .17, y, z + .235), (x - .22, y, z + .225)], .013, mat('F2A03A'), .003, 5)
        tube([(x + .1, y, z + .14), (x + .27, y, z + .12)], .045, w, .055)


def lotus_pond(v):
    r = random.Random(v)
    out = [(cos(a) * 1.45 * k, sin(a) * 1.0 * k) for i in range(48) for a in [2 * pi * i / 48] for k in [1 + (.09 * sin(a * 3 + v) if v != 1 else 0)]]
    slab([(x * 1.04, y * 1.04) for x, y in out], 0, .05, mat('6A5238', rough=1, bump=.5), .01)
    slab([(x * .95, y * .94) for x, y in out], .045, .012, water(['1F8C86', '2A9CC0', '2A7FA6'][v]), 0)
    if v == 1:
        for i in range(26):
            a = 2 * pi * i / 26
            box(cos(a) * 1.45, sin(a) * 1.0, 0, .3, .22, .17, glaze(['1C8C8A', 'F4F1E6'][i % 2]), .03, a + pi / 2)
    else:
        for i in range(24):
            a = 2 * pi * i / 24
            ball(cos(a) * 1.46, sin(a) * 1.02, .07, r.uniform(.12, .2), stone('CFC6AC' if v == 0 else 'B9BEC0'), 1.2, 1, .7, 12, .3)
    c = ['FF8FBA', 'FFFFFF', 'B48CF0'][v]
    for i in range(11):
        a, q = i * 2.4, math.sqrt((i + .5) / 11) * .85
        x, y = cos(a) * 1.2 * q, sin(a) * .8 * q
        disc(x, y, .06 + .004 * i, r.uniform(.15, .24), mat('4E9E50', rough=.4, coat=.5, other='2F7A40'), .012, 18)
        if i % 3 == 0:
            tube([(x, y, .05), (x, y, .3)], .014, mat('5B8E3C'), n=5)
            blossom(x, y, .3, .24, mat(c, bump=0, soft=.25), mat('F6C445', bump=0), 8, .45, 3)
    if v == 2:
        with at(.75, .25, .06, .5, .8):
            bird()
    for x in (-1.3, 1.25):
        for i in range(9):
            tube([(x + r.uniform(-.15, .15), .55, 0), (x + r.uniform(-.3, .3), .55, r.uniform(.6, 1.05))], .014, mat('6A9E46'), .004, 5)


def daybed(v):
    a, b, w = [('1C8C8A', 'F2C85A', '8A5732'), ('6A4FA8', 'F6E6C8', 'E9DCC0'), ('C9563A', 'F4F1E6', '5A3822')][v]
    m = wood(w, 'x')
    box(0, 0, .28, 2.4, 1.3, .12, m, .02)
    for x in (-1.1, 1.1):
        for y in (-.55, .55):
            lathe([(.07, 0), (.1, .08), (.06, .16), (.09, .3)], m, x, y)
    box(0, 0, .4, 2.28, 1.2, .17, cloth(a), .07)
    box(0, .02, .565, .9, 1.22, .02, cloth(b), .01)
    for x in (-.95, .95):
        with at(x, 0, .72, tilt=pi / 2):
            lathe([(.12, -.5), (.17, -.45), (.17, .45), (.12, .5)], cloth(b))
    with at(0, .6, .4):
        lattice(2.3, .55, m) if v != 1 else standing([(-1.15, 0), (-1.15, .35), (-.5, .55), (0, .8), (.5, .55), (1.15, .35), (1.15, 0)], 0, .08, m)
    for x, c in ((-.45, a), (0, 'E8563E'), (.45, b)):
        with at(x, .4, .58, tilt=-.3):
            box(0, 0, 0, .4, .14, .38, cloth(c), .065)
    if v == 1:
        for x in (-1.12, 1.12):
            for y in (-.58, .58):
                tube([(x, y, .4), (x, y, 2.1)], .035, m)
        box(0, 0, 2.1, 2.45, 1.35, .06, cloth(a), .02)
        for i in range(20):
            with at(-1.15 + i * .121, -.68, 1.94):
                standing([(-.06, .18), (.06, .18), (0, 0)], 0, .02, cloth([b, 'F2C85A'][i % 2]), 0)


# 5 Moon Pavilion -----------------------------------------------------------------------

def pavilion(v):
    m, d, t = [(marble('E9E6F4'), marble('F6F4FC'), glaze('2F4FA8')), (stone('C98A78'), glaze('1F8494', '125C70'), stone('F0D2B0')), (marble('D6DAF0'), metal('E0B450', .3), glaze('5A3E9A'))][v]
    slab([(-2.9, -1.7), (2.9, -1.7), (2.9, 1.7), (-2.9, 1.7)], 0, .35, m, .04)
    slab([(-2.7, -1.5), (2.7, -1.5), (2.7, 1.5), (-2.7, 1.5)], .35, .12, t, .02)
    box(0, -1.85, 0, 1.6, .5, .18, m)
    arcade(4.8, 2.6, 3, m, 1.1, .47, .13)
    for s in (-1, 1):
        with at(s * 2.4, 0, 0, pi / 2):
            arcade(2.4, 2.6, 2, m, 0, .47, .12)
    arcade(4.8, 2.6, 3, m, -1.2, .47, .13)
    box(0, -.05, 3.07, 5.7, 3.3, .16, m, .03)
    box(0, -.05, 3.23, 4.9, 2.5, .3, t if v != 1 else m, .02)
    lathe([(.95, 0), (.95, .32), (1.05, .36)], m, 0, 0, 3.53, 40)
    dome(0, 0, 3.86, 1.02, d, ribs=[0, 20, 16][v])
    for x in (-2.05, 2.05):
        for y in (-.9, .85):
            for i in range(4):
                a = i * pi / 2 + pi / 4
                cyl(x + cos(a) * .24, y + sin(a) * .24, 3.53, .035, .5, m, n=8)
            cyl(x, y, 4.02, .4, .07, m)
            dome(x, y, 4.08, .32, d)
    for x in (-1.6, 0, 1.6):
        hanging(x, -1.2, 2.75, .2, ['FFC56B', 'FFA04A', 'BFD8FF'][v], .3)
    box(0, .2, .47, 1.7, .9, .22, cloth(['2F4FA8', 'B5452F', '5A3E9A'][v]), .07)
    for x in (-.5, .5):
        cushion(x, .3, .69, .5, cloth('F2C85A'))


def strings(v):
    f = [wood('4E3A4E', 'z'), metal('C9983C', .35), wood('E4DDF2', 'z')][v]
    tops = [(-1.05, .55, 2.9), (1.05, .3, 2.7), (.1, -.75, 2.3)]
    for x, y, h in tops:
        tube([(x, y, 0), (x, y, h)], .05, f)
        lathe([(.18, 0), (.1, .1), (.05, .16)], f, x, y)
        ball(x, y, h + .04, .07, metal(), n=10)
    for (a, b) in ((0, 1), (1, 2), (0, 2)):
        pts = curve(tops[a], tops[b], .32, 10)
        tube(pts, .012, mat('3A3448'), n=5)
        for i in range(1, 10, 2 if v != 1 else 3):
            p = pts[i]
            if v == 0:
                hanging(p.x, p.y, p.z, .13, 'FFB658', .08)
            elif v == 1:
                with at(p.x, p.y, p.z - .3):
                    for q in range(3):
                        lathe([(.1, 0), (.2, .1), (.1, .2)], glow(['FF8A5A', 'FFD27A', 'F06A9A'][(i + q) % 3], 2.6), z=-q * .2, n=8)
            else:
                with at(p.x, p.y - .02, p.z - .2, tilt=pi / 2):
                    slab(star(5, .17, .075, pi / 2), 0, .05, glow('E8F0FF', 4.5), .01)
    pot(-.2, .2, .26, .36, glaze('2F4FA8'), bush('3E7A66', '265048', .28, 'E8ECFF', 300))


def astrolabe(v):
    s, g = [marble('DAD8EE'), stone('B48C9E'), glaze('2F4FA8', '1C2F74')][v], metal(['E0B450', 'D08A54', 'C8D2EA'][v], .22)
    slab(star(8, .85, .74), 0, .16, s, .03)
    if v == 1:
        lathe([(.3, .16), (.2, .3), (.16, .8), (.3, .95)], s)
        with at(0, 0, 1.25, -.5, tilt=-.65):
            lathe([(.13, -.75), (.15, -.72), (.15, .1), (.19, .12), (.19, .75), (.22, .78), (.22, .84), (.16, .84), (.15, .7)], g)
            ring(0, 0, -.3, .15, .03, metal())
        for i in range(3):
            a = i * 2 * pi / 3
            tube([(0, 0, 1.0), (cos(a) * .5, sin(a) * .5, .16)], .035, wood('4E3A4E', 'z'))
        return
    lathe([(.42, .16), (.3, .3), (.16, .5), (.14, .8), (.34, .95), (.36, 1.02)], s)
    if v == 0:
        for q, t in ((0, pi / 2), (.9, pi / 2), (0, .3), (0, pi / 2 - .75)):
            with at(0, 0, 1.75, q):
                ring(0, 0, 0, .68, .03, g, t)
        ball(0, 0, 1.75, .24, glaze('2F6FC0', '3FA86A'), n=18)
        tube([(-.5, 0, 1.2), (.5, 0, 2.3)], .02, g)
    else:
        with at(0, 0, 1.75, .25, tilt=pi / 2):
            ring(0, 0, 0, .66, .06, g)
            disc(0, 0, -.03, .62, mat('22306E', rough=.3, coat=.8), .05)
            for r in (.46, .3):
                ring(0, 0, .03, r, .014, g)
            for i in range(24):
                a = i * pi / 12
                box(cos(a) * .55, sin(a) * .55, .02, .016, .06, .012, g, 0, a - pi / 2)
            slab([(-.03, -.5), (.03, -.5), (.015, .55), (-.015, .55)], .05, .012, g, 0)
            slab([(x * .11 + .16, y * .11 + .2) for x, y in star(5, 1, .4)], .03, .012, glow('FFF3D2', 2), 0)


def firebowl(v):
    m = [stone('8E8AB4'), metal('4A4660', .45), glaze('1F6E84', '124458')][v]
    if v == 0:
        for i in range(12):
            a = i * pi / 6
            with at(cos(a) * .75, sin(a) * .75, 0, a):
                box(0, 0, 0, .3, .38, .34, m, .06)
        z = .12
    elif v == 1:
        lathe([(.12, .32), (.5, .42), (.76, .66), (.78, .7), (.7, .66), (.4, .5)], m)
        for i in range(3):
            a = i * 2 * pi / 3 + .5
            tube([(cos(a) * .45, sin(a) * .45, .45), (cos(a) * .62, sin(a) * .62, 0)], .04, m)
        z = .55
    else:
        lathe([(.5, 0), (.36, .12), (.3, .26), (.74, .52), (.78, .6), (.68, .56)], m, ribs=12, depth=.05, n=48)
        z = .45
    for i in range(6):
        a = i * 1.05
        with at(0, 0, z + .1, a, roll=1.2):
            cyl(0, 0, -.32, .055, .64, mat('3A2620', rough=1, bump=.5), n=8)
    for i in range(15):
        a, q = i * 2.4, math.sqrt(i / 15) * .33
        h = .95 * (1 - q * 1.7) + .12 * (i % 3)
        lathe([(.02, 0), (.12, h * .22), (.09, h * .5), (.03, h * .8), (.0, h)], glow(['FF6A1E', 'FF9A2E', 'FFD25A'][i % 3], 5), cos(a) * q, sin(a) * q, z + .08, 8)
    for x, y, r in ((-1.15, .3, .2), (1.15, .25, .0), (.0, 1.05, .1)):
        with at(x, y, 0, r):
            lathe([(.27, 0), (.33, .1), (.33, .28), (.26, .36)], cloth(['2F4FA8', 'B5452F', '5A3E9A'][v]), n=24)


def moonflowers(v):
    g = leafy('3E7A66', '244E4A')
    c = ['F4F2FF', 'A9C8FF', 'E6B8FF'][v]
    if v == 2:
        for s in (-1, 1):
            tube([(s * 1.05, 0, 0), (s * 1.05, 0, 1.3), (s * .75, 0, 1.95), (0, 0, 2.2)], .045, wood('E4DDF2', 'z'))
        for i in range(17):
            a = pi * i / 16
            leaves(1.05 * cos(a), 0, .35 + 1.85 * sin(a) ** .8, .24, .22, .24, 170, .09, g)
            for q in range(2):
                with at(1.05 * cos(a) + rnd.uniform(-.14, .14), -.2, .35 + 1.85 * sin(a) ** .8 + rnd.uniform(-.14, .14), tilt=.9):
                    blossom(0, 0, 0, .13, mat(c, glow=.35, bump=0, rough=.6), glow('FFF0B0', 2.5), 5, .25)
        return
    out = [(cos(a) * 1.35, sin(a) * .85) for i in range(36) for a in [2 * pi * i / 36]]
    slab(out, 0, .2, stone('A8A4CC') if v == 0 else glaze('2F4FA8'), .03)
    slab([(x * .88, y * .86) for x, y in out], .16, .06, mat('3A3040', rough=1, bump=.5), 0)
    leaves(0, 0, .36, 1.12, .66, .24, 1500, .11, g)
    for i in range(30):
        a, q = i * 2.4, math.sqrt(i / 30)
        x, y = cos(a) * 1.05 * q, sin(a) * .62 * q
        h = .5 + (.5 if v == 1 else .22) * (1 - q * .5) + rnd.uniform(0, .15)
        tube([(x, y, .2), (x, y, h)], .012, mat('4E8A6A'), n=5)
        if v == 0:
            blossom(x, y, h, .15, mat(c, glow=.4, bump=0, rough=.6), glow('FFF0B0', 2.5), 6, .3, 2)
        else:
            for k in range(5):
                ball(x + rnd.uniform(-.05, .05), y - .03, h - k * .08, .055, mat(c, glow=.5, bump=0), sz=1.3, n=6)


PIECES = [
    [gate, lamps, planters, bench, fountain], [store, fruit_tree, well, picnic, cart], [cascade, cypresses, wheel, pool, crossing],
    [pergola, swing, sundial, rose_bed, tea], [aviary, topiary, dovecote, lotus_pond, daybed], [pavilion, strings, astrolabe, firebowl, moonflowers],
]


def setup():
    s = reset()
    d, power, c, amb, ak, *_ = MOODS[A]
    sun(d, power, c, .035, amb, ak)
    camera((0, -19, 12.6), (0, .7, 1.2), W, H, angle=math.radians(44))
    return s


def shadow_ground():
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=40)
    o = put(bm, mat('B08A5E', rough=1, bump=0), name='ground')
    o.is_shadow_catcher = True
    return o


def crop(s, objects):
    """Renders only the part of the picture that the piece and its shadow can touch."""
    cam, d = s.camera, Vector(SUN)
    xs, ys = [], []
    for o in objects:
        for v in list(o.data.vertices)[::max(1, len(o.data.vertices) // 400)]:
            p = o.matrix_world @ v.co
            for q in (p, p - d * (p.z / d.z)):
                c = world_to_camera_view(s, cam, q)
                xs.append(c.x)
                ys.append(c.y)
    w, h, r = W, H, s.render.resolution_percentage / 100
    x0, x1, y0, y1 = max(0, min(xs) - .025), min(1, max(xs) + .025), max(0, min(ys) - .02), min(1, max(ys) + .02)
    s.render.use_border = s.render.use_crop_to_border = True
    s.render.border_min_x, s.render.border_max_x, s.render.border_min_y, s.render.border_max_y = x0, x1, y0, y1
    return [round(x0 * w * r), round((1 - y1) * h * r)]


if __name__ == '__main__':
    only = [x for x in os.environ.get('ONLY', '').split(',') if x]
    s = setup()
    if not only or 'back' in only:
        rnd.seed(1)
        backdrop()
        shoot(f'out/{A}/back.png', False)
        wipe()
    for n in range(7):
        for v in range(4):
            name = f'{n}{v}'
            if only and name not in only:
                continue
            rnd.seed(n * 4 + v)
            with at(*SPOTS[n]):
                if n == 0:
                    wild() if v == 3 else paving(v)
                elif n == 6:
                    # Moti at rest and with his fan up; Laleh with her map and waving.
                    if v < 2:
                        with at(.62, -1.15, .06, -.5 if v == 0 else -.12, .95):
                            bird(fan=v == 1)
                    else:
                        with at(-.62, -1.35, .06, .22):
                            people.laleh_whole(v == 3)
                else:
                    ruin(n) if v == 3 else PIECES[A][n - 1](v)
            made = [o for o in bpy.data.objects if o.type == 'MESH']
            spot = crop(s, made)
            shadow_ground()
            shoot(f'out/{A}/{name}.png')
            json.dump(spot, open(f'out/{A}/{name}.json', 'w'))
            wipe()
    s.render.use_border = False
