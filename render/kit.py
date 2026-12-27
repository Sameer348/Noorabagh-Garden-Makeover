"""Shapes, materials and rendering shared by every Blender script. One unit is one metre."""
import bpy, bmesh, math, random, os, json
from contextlib import contextmanager
from math import pi, sin, cos
from mathutils import Matrix, Vector, noise
from bpy_extras.object_utils import world_to_camera_view

STACK = [Matrix.Identity(4)]
MATS = {}
rnd = random.Random(4)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.device = 'CPU'
    s.cycles.samples = int(os.environ.get('SAMPLES', 48))
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 5
    s.cycles.transparent_max_bounces = 12
    s.cycles.caustics_reflective = s.cycles.caustics_refractive = False
    s.view_settings.view_transform = 'AgX'
    s.view_settings.look = 'AgX - Medium High Contrast'
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    return s


@contextmanager
def at(x=0, y=0, z=0, rot=0, k=1, tilt=0, roll=0):
    STACK.append(STACK[-1] @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(rot, 4, 'Z') @ Matrix.Rotation(tilt, 4, 'X') @ Matrix.Rotation(roll, 4, 'Y') @ Matrix.Scale(k, 4))
    yield
    STACK.pop()


# Materials ------------------------------------------------------------------

def rgb(h, lift=1.0):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(min(1, (v / 12.92 if v < .04045 else ((v + .055) / 1.055) ** 2.4) * lift) for v in c) + (1,)


def mat(color, kind='plain', rough=.55, metal=0, bump=.15, scale=6, vary=.18, other=None, glow=0, clear=0, coat=0, soft=0, size=(.5, .25), plane='xy'):
    """kind: plain, brick (courses on a plane), wood, leaf (each leaf its own shade), water, checker."""
    key = (color, kind, rough, metal, bump, scale, vary, other, glow, clear, coat, soft, size, plane)
    if key in MATS:
        return MATS[key]
    m = MATS[key] = bpy.data.materials.new(color + kind)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n['Principled BSDF']
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    b.inputs['Coat Weight'].default_value = coat
    b.inputs['Coat Roughness'].default_value = .08
    b.inputs['Transmission Weight'].default_value = clear
    b.inputs['Subsurface Weight'].default_value = soft
    b.inputs['Subsurface Radius'].default_value = (.12, .06, .04)
    if glow:
        b.inputs['Emission Color'].default_value = rgb(color)
        b.inputs['Emission Strength'].default_value = glow
    pos = n.new('ShaderNodeNewGeometry')
    src = pos.outputs['Position']
    c1, c2 = rgb(color), rgb(other or color, 1 if other else 1 - vary * 1.6)
    ramp = n.new('ShaderNodeMix')
    ramp.data_type = 'RGBA'
    ramp.inputs[6].default_value, ramp.inputs[7].default_value = c1, c2
    height = None
    if kind == 'leaf':
        l.new(pos.outputs['Random Per Island'], ramp.inputs[0])
        color_out = ramp.outputs[2]
    else:
        tex = n.new('ShaderNodeTexNoise')
        tex.inputs['Scale'].default_value = scale
        tex.inputs['Detail'].default_value = 5
        if kind == 'wood':
            mp = n.new('ShaderNodeMapping')
            mp.inputs['Scale'].default_value = {'x': (.12, 1.6, 1.6), 'y': (1.6, .12, 1.6), 'z': (1.6, 1.6, .12)}.get(plane, (.12, 1.6, 1.6))
            l.new(src, mp.inputs['Vector'])
            l.new(mp.outputs[0], tex.inputs['Vector'])
        else:
            l.new(src, tex.inputs['Vector'])
        sharp = n.new('ShaderNodeMapRange')
        sharp.inputs[1].default_value, sharp.inputs[2].default_value = .35, .68
        l.new(tex.outputs[0], sharp.inputs[0])
        l.new(sharp.outputs[0], ramp.inputs[0])
        color_out, height = ramp.outputs[2], tex.outputs[0]
        if kind in ('brick', 'checker'):
            flat = n.new('ShaderNodeMapping')
            if plane == 'xz':
                flat.inputs['Rotation'].default_value = (-pi / 2, 0, 0)
            elif plane == 'diag':
                flat.inputs['Rotation'].default_value = (0, 0, pi / 4)
            l.new(src, flat.inputs['Vector'])
            br = n.new('ShaderNodeTexBrick')
            br.inputs['Scale'].default_value = 1
            br.inputs['Brick Width'].default_value, br.inputs['Row Height'].default_value = size
            br.inputs['Mortar Size'].default_value = min(size) * .06
            br.inputs['Mortar Smooth'].default_value = .4
            if kind == 'checker':
                br.offset = 0
            br.inputs['Color1'].default_value, br.inputs['Color2'].default_value = c1, c2
            br.inputs['Mortar'].default_value = tuple(v * .42 for v in c1[:3]) + (1,)
            l.new(flat.outputs[0], br.inputs['Vector'])
            mix = n.new('ShaderNodeMix')
            mix.data_type, mix.blend_type = 'RGBA', 'MULTIPLY'
            mix.inputs[0].default_value = .5
            l.new(br.outputs['Color'], mix.inputs[6])
            grey = n.new('ShaderNodeMapRange')
            grey.inputs[1].default_value, grey.inputs[2].default_value, grey.inputs[3].default_value = .3, .7, .55
            l.new(tex.outputs[0], grey.inputs[0])
            l.new(grey.outputs[0], mix.inputs[7])
            color_out = mix.outputs[2]
            inv = n.new('ShaderNodeMath')
            inv.operation = 'MULTIPLY_ADD'
            inv.inputs[1].default_value = -1.6
            l.new(br.outputs['Fac'], inv.inputs[0])
            l.new(tex.outputs[0], inv.inputs[2])
            height = inv.outputs[0]
        if bump:
            bp = n.new('ShaderNodeBump')
            bp.inputs['Strength'].default_value = min(1, bump * 2)
            bp.inputs['Distance'].default_value = .03
            l.new(height, bp.inputs['Height'])
            l.new(bp.outputs[0], b.inputs['Normal'])
    l.new(color_out, b.inputs['Base Color'])
    return m


def water(color='1F8F9C', deep='0B4A5E'):
    return mat(color, rough=.04, bump=.22, scale=3.2, other=deep, coat=1)


def leafy(color, other=None):
    return mat(color, 'leaf', rough=.5, other=other, vary=.35, soft=.12)


STONE, MARBLE, TERRA, DARKWOOD, WOOD, BRASS = 'D9C3A0', 'EFE8DC', 'C4683F', '6B3F26', 'A36B3C', 'EDB044'
def stone(c=STONE, s=5): return mat(c, rough=.8, bump=.3, scale=s, vary=.2)
def marble(c=MARBLE): return mat(c, rough=.28, bump=.03, scale=2.2, vary=.1, coat=.3)
def wood(c=WOOD, axis='x'): return mat(c, 'wood', rough=.55, bump=.25, scale=9, vary=.4, plane=axis)
def glaze(c, other=None): return mat(c, rough=.22, bump=.05, scale=7, vary=.22, coat=1, other=other)
def metal(c=BRASS, r=.28): return mat(c, rough=r, metal=.8, bump=.03, scale=14, vary=.07)
def cloth(c, other=None): return mat(c, rough=.95, bump=.2, scale=40, vary=.1, other=other)
def glow(c='FFC46B', s=6): return mat(c, glow=s, bump=0)


# Shapes ---------------------------------------------------------------------

def put(bm, m, smooth=True, bevel=0, name='o'):
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.transform(STACK[-1])
    if STACK[-1].determinant() < 0:
        me.flip_normals()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = smooth
    if bevel:
        b = o.modifiers.new('b', 'BEVEL')
        b.width, b.segments, b.limit_method = bevel, 2, 'ANGLE'
        for p in me.polygons:
            p.use_smooth = False
    return o


def box(x, y, z, w, d, h, m, bevel=.02, rot=0):
    """Centred on x, y and standing on z."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((x, y, z + h / 2)) @ Matrix.Rotation(rot, 4, 'Z') @ Matrix.Diagonal((w, d, h, 1)))
    return put(bm, m, False, min(bevel, w / 3, d / 3, h / 3))


def lathe(profile, m, x=0, y=0, z=0, n=32, ribs=0, depth=0, soft=False):
    """Spins (radius, height) points round an upright axis; ribs give flutes or segments."""
    bm = bmesh.new()
    rings = []
    for r, h in profile:
        rings.append([bm.verts.new((x + cos(a) * r * k, y + sin(a) * r * k, z + h)) for i in range(n) for a in [2 * pi * i / n] for k in [1 - depth * (.5 - .5 * cos(a * ribs)) if ribs else 1]])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    for ring, r in ((rings[0], profile[0][0]), (rings[-1], profile[-1][0])):
        if r > .001:
            bm.faces.new(ring)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005)
    o = put(bm, m)
    if soft:
        o.modifiers.new('u', 'SUBSURF').render_levels = 2
    else:
        o.modifiers.new('s', 'EDGE_SPLIT').split_angle = .75
    return o


def cyl(x, y, z, r, h, m, r2=None, n=28): return lathe([(r, 0), (r if r2 is None else r2, h)], m, x, y, z, n)


def ball(x, y, z, r, m, sx=1, sy=1, sz=1, n=24, rough=0, shape=None):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=n * 2 if n < 20 else n + 8, v_segments=n, radius=r)
    for v in bm.verts:
        k = 1 + rough * noise.noise(v.co / r * 1.7 + Vector((x * 3, y * 3, z)))
        v.co = Vector((v.co.x * sx * k + x, v.co.y * sy * k + y, v.co.z * sz * k + z))
        if shape:
            v.co = shape(v.co)
    return put(bm, m)


def ring(x, y, z, r, t, m, tilt=0, n=40):
    bm = bmesh.new()
    vs = [[bm.verts.new(Matrix.Translation((x, y, z)) @ Matrix.Rotation(tilt, 4, 'X') @ Vector(((r + t * cos(b)) * cos(a), (r + t * cos(b)) * sin(a), t * sin(b)))) for j in range(10) for b in [2 * pi * j / 10]] for i in range(n) for a in [2 * pi * i / n]]
    for i in range(n):
        for j in range(10):
            bm.faces.new((vs[i][j], vs[(i + 1) % n][j], vs[(i + 1) % n][(j + 1) % 10], vs[i][(j + 1) % 10]))
    return put(bm, m)


def tube(pts, r, m, r2=None, n=8):
    """A rope, stem or limb through points, tapering to r2."""
    pts = [Vector(p) for p in pts]
    bm = bmesh.new()
    rings, q = [], None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        # Each ring turns only as far as the line does, so a tube never twists.
        q = d.to_track_quat('Z', 'Y') if q is None else (q @ Vector((0, 0, 1))).rotation_difference(d) @ q
        k = r + ((r2 if r2 is not None else r) - r) * i / (len(pts) - 1)
        rings.append([bm.verts.new(p + q @ Vector((cos(a) * k, sin(a) * k, 0))) for j in range(n) for a in [2 * pi * j / n]])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    return put(bm, m)


def curve(a, b, sag, n=12):
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, i / n) - Vector((0, 0, sag * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)]


def slab(pts, z, h, m, bevel=.02, smooth=False):
    """A flat outline (x, y) given a thickness."""
    bm = bmesh.new()
    lo, hi = [bm.verts.new((x, y, z)) for x, y in pts], [bm.verts.new((x, y, z + h)) for x, y in pts]
    bm.faces.new(lo)
    bm.faces.new(hi)
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    return put(bm, m, smooth, bevel)


def standing(pts, y, d, m, bevel=.015, x=0, z=0):
    """An upright outline (x, z), d thick, centred on y."""
    with at(x, y + d / 2, z, tilt=pi / 2):
        return slab(pts, 0, d, m, bevel)


def disc(x, y, z, r, m, h=.03, n=48, r2=None): return slab([(x + cos(2 * pi * i / n) * r, y + sin(2 * pi * i / n) * (r2 or r)) for i in range(n)], z, h, m, .008)


def star(points, r, inner, turn=0): return [(cos(a) * k, sin(a) * k) for i in range(points * 2) for a in [turn + pi * i / points] for k in [r if i % 2 == 0 else inner]]


def arch_line(w, h, rise, n=10):
    """Half-width w, straight to h, then a pointed four-centred head of the given rise."""
    left = [(-w, 0)] + [(-w * cos(pi / 2 * t) ** .62 if t < 1 else 0, h + rise * (sin(pi / 2 * t) * .72 + .28 * t ** 3)) for i in range(n + 1) for t in [i / n]]
    return left + [(-x, z) for x, z in reversed(left[:-1])]


def arch_wall(w, h, ow, oh, rise, d, m, y=0, x=0, z=0):
    """A wall panel of half-width w and height h with a pointed opening."""
    inner = arch_line(ow, oh, rise)
    pts = [(-w, 0), (-w, h), (w, h), (w, 0)] + list(reversed(inner))
    return standing(pts, y, d, m, .012, x, z)


def leaves(cx, cy, cz, rx, ry, rz, count, size, m, shell=.55, up=.3):
    """A mass of single folded leaves filling an ellipsoid, thickest at its surface."""
    bm = bmesh.new()
    for _ in range(count):
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized()
        k = (shell + (1 - shell) * rnd.random()) * (1 + .22 * noise.noise(d * 2.3 + Vector((cx, cy, cz))))
        p = Vector((cx + d.x * rx * k, cy + d.y * ry * k, cz + d.z * rz * k))
        q = (d + Vector((rnd.gauss(0, .5), rnd.gauss(0, .5), rnd.gauss(up, .5)))).normalized().to_track_quat('Z', 'Y') @ Matrix.Rotation(rnd.random() * 2 * pi, 3, 'Z').to_quaternion()
        s = size * rnd.uniform(.7, 1.3)
        v = [bm.verts.new(p + q @ (Vector(o) * s)) for o in ((0, -1, 0), (.42, -.1, .16), (0, 1, -.1), (-.42, -.1, .16), (0, 0, 0))]
        for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)):
            bm.faces.new((v[a], v[b], v[4]))
    return put(bm, m, False)


def grass(area, count, h, m, x0=-8, x1=8, y0=-8, y1=8):
    """Blades standing where area(x, y) is true."""
    bm = bmesh.new()
    for _ in range(count):
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        if not area(x, y):
            continue
        a, k = rnd.random() * pi, h * rnd.uniform(.5, 1.3)
        dx, dy = cos(a) * h * .11, sin(a) * h * .11
        bm.faces.new([bm.verts.new(p) for p in ((x - dx, y - dy, 0), (x + dx, y + dy, 0), (x + rnd.gauss(0, h * .3), y + rnd.gauss(0, h * .3), k))])
    return put(bm, m, False)


def blossom(x, y, z, r, m, centre=None, petals=5, cup=.35, layers=1, turn=0):
    """A flower facing up, petals curling by cup."""
    bm = bmesh.new()
    for q in range(layers):
        k, lift = r * (1 - .27 * q), cup + .4 * q
        for i in range(petals):
            a = turn + 2 * pi * (i + q * .5) / petals
            d, s = Vector((cos(a), sin(a), 0)), Vector((-sin(a), cos(a), 0))
            o = Vector((x, y, z + .06 * r * q))
            w = 2.3 / petals * k * 1.35
            g = [[bm.verts.new(o + d * k * t + s * w * u * f + Vector((0, 0, k * (lift * t * t + .1 * u * u)))) for u in (-1, 0, 1)] for t, f in ((.08, .2), (.45, .85), (.8, .8), (1.02, .28))]
            for g1, g2 in zip(g, g[1:]):
                for j in (0, 1):
                    bm.faces.new((g1[j], g1[j + 1], g2[j + 1], g2[j]))
    o = put(bm, m)
    o.modifiers.new('t', 'SOLIDIFY').thickness = r * .035
    if r > .3:
        o.modifiers.new('u', 'SUBSURF').render_levels = 2
    if centre:
        ball(x, y, z + r * .12, r * .2, centre, sz=.7, n=10)
    return o


# Light, camera, picture -------------------------------------------------------

def sun(direction, strength, color, width=.03, sky='9CC4E4', sky_strength=.55):
    d = bpy.data.lights.new('sun', 'SUN')
    d.energy, d.color, d.angle = strength, rgb(color)[:3], width
    o = bpy.data.objects.new('sun', d)
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector(direction).to_track_quat('-Z', 'Y')
    bpy.context.scene.collection.objects.link(o)
    w = bpy.data.worlds.new('w')
    w.use_nodes = True
    bg = w.node_tree.nodes['Background']
    bg.inputs[0].default_value, bg.inputs[1].default_value = rgb(sky), sky_strength
    bpy.context.scene.world = w


def lamp(x, y, z, size, power, color='FFFFFF', aim=(0, 0, 0)):
    d = bpy.data.lights.new('area', 'AREA')
    d.energy, d.size, d.color = power, size, rgb(color)[:3]
    o = bpy.data.objects.new('area', d)
    o.location = (x, y, z)
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = (Vector(aim) - Vector((x, y, z))).to_track_quat('-Z', 'Y')
    bpy.context.scene.collection.objects.link(o)


def camera(loc, aim, w, h, angle=None, ortho=None):
    s = bpy.context.scene
    d = bpy.data.cameras.new('c')
    d.clip_end = 500
    o = bpy.data.objects.new('c', d)
    o.location = loc
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = (Vector(aim) - Vector(loc)).to_track_quat('-Z', 'Y')
    d.sensor_fit = 'VERTICAL'
    if ortho:
        d.type, d.ortho_scale = 'ORTHO', ortho
    else:
        d.angle = angle
    s.collection.objects.link(o)
    s.camera = o
    s.render.resolution_x, s.render.resolution_y = w, h
    s.render.resolution_percentage = int(os.environ.get('SCALE', 100))
    bpy.context.view_layer.update()
    return o


def shoot(path, clear=True):
    s = bpy.context.scene
    s.render.film_transparent = clear
    os.makedirs(os.path.dirname(path), exist_ok=True)
    s.render.filepath = os.path.abspath(path)
    bpy.ops.render.render(write_still=True)


def wipe():
    """Clears the models but keeps the light, camera and materials."""
    for o in list(bpy.data.objects):
        if o.type == 'MESH':
            me = o.data
            bpy.data.objects.remove(o)
            bpy.data.meshes.remove(me)
