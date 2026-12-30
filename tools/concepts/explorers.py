"""Concept figures for new explorers, built from blocks, and their pictures.

blender -b --factory-startup -P tools/concepts/explorers.py -- <out folder> [who,who|lineup] [size]

Only for choosing a design and as the picture Meshy starts from. The game never loads these figures.
Front is -Y, a figure of scale 1 is as tall as Orange (1.7). Arms and legs stand apart, so it can be rigged.
"""
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix, Euler

args = sys.argv[sys.argv.index("--") + 1:]
out = args[0]
what = args[1].split(",") if len(args) > 1 else ["sky", "cobalt", "violet", "lime", "lineup"]
size = int(args[2]) if len(args) > 2 else 900

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
rnd = random.Random(7)
mats = {}
made = []  # the parts of the figure being built


def mat(hex_, rough=0.55):
    if (hex_, rough) not in mats:
        m = bpy.data.materials.new(hex_)
        c = [int(hex_[i:i + 2], 16) / 255 for i in (0, 2, 4)]
        c = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c]
        b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        b.inputs['Base Color'].default_value = (*c, 1)
        b.inputs['Roughness'].default_value = rough
        mats[(hex_, rough)] = m
    return mats[(hex_, rough)]


def tint(hex_, k):
    """A little lighter or darker, so single blocks can be told apart."""
    v = [int(hex_[i:i + 2], 16) for i in (0, 2, 4)]
    return "".join("%02x" % max(0, min(255, round(c * k))) for c in v)


def box(c, s, col, rot=(0, 0, 0), top=(1, 1), bottom=(1, 1), bev=0.014, m=None, rough=0.55):
    """Block with its middle at c. top/bottom: how wide these ends are."""
    me = bpy.data.meshes.new("b")
    bm = bmesh.new()
    vs = []
    for z in (-0.5, 0.5):
        k = top if z > 0 else bottom
        for x, y in ((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)):
            vs.append(bm.verts.new((x * s[0] * k[0], y * s[1] * k[1], z * s[2])))
    for f in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        bm.faces.new([vs[i] for i in f])
    w = min(bev, min(s) * 0.3)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=w, segments=2, profile=0.6, affect='EDGES')
    for f in bm.faces:
        f.smooth = False
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("b", me)
    me.materials.append(mat(col, rough))
    r = m if m is not None else Euler([math.radians(a) for a in rot]).to_matrix()
    o.matrix_world = Matrix.Translation(c) @ r.to_4x4()
    scene.collection.objects.link(o)
    made.append(o)
    return o


def limb(a, b, w, d, col, top=(1, 1), bottom=(1, 1), over=0.0, bev=0.016):
    """Block from a down to b."""
    a, b = Vector(a), Vector(b)
    v = a - b
    z = v.normalized()
    x = Vector((0, -1, 0)).cross(z).normalized()
    y = z.cross(x)
    return box((a + b) / 2, (w, d, v.length + over), col, m=Matrix((x, y, z)).transposed(), top=top, bottom=bottom, bev=bev)


def ring(z, rx, ry, h, n, col, depth=0.09, at=(0, 0), skip=None, lean=0.0, turn=0.0, wob=0.012):
    """Blocks in a circle, like the rows of Orange's cap. skip(angle from the front) leaves a gap."""
    for i in range(n):
        a = (i + turn) / n * math.tau
        off = abs((math.degrees(a) + 180) % 360 - 180)
        if skip and skip(off):
            continue
        k = 1 + rnd.uniform(-wob, wob) * 2
        p = Vector((at[0] + math.sin(a) * rx * k, at[1] - math.cos(a) * ry * k, z + rnd.uniform(-wob, wob) * 0.5))
        w = math.tau * max(rx, ry) / n * 1.1
        r = Matrix.Rotation(a, 3, 'Z') @ Matrix.Rotation(math.radians(lean), 3, 'X')
        box(p, (w, depth, h * 1.04), tint(col, rnd.uniform(0.94, 1.05)), m=r)


def dome(z0, z1, rx, ry, rows, n, col, depth=0.1, at=(0, 0), skip=None, power=2.0):
    """A round top out of rings that get smaller, closed with a lid."""
    h = (z1 - z0) / rows
    for i in range(rows):
        t = (i + 0.5) / rows
        k = (1 - t ** power) ** (1 / power)
        ring(z0 + h * (i + 0.5), rx * k, ry * k, h, max(6, round(n * (0.45 + 0.55 * k))), col, depth=depth + (1 - k) * 0.16,
             at=at, skip=(lambda off, zz=z0 + h * (i + 0.5): skip(off, zz)) if skip else None, turn=0.5 * (i % 2), lean=-t * 18)
    box((at[0], at[1], z1 - h * 0.35), (rx * 0.98, ry * 0.98, h * 1.1), col, top=(0.8, 0.8), bev=0.03)


# --- what all of them share -----------------------------------------------------------------

def head(skin, brow, wide=0.56, mouth="smile", freckles=None, lash=False):
    d = tint(skin, 0.9)
    box((0, 0, 1.28), (wide, 0.48, 0.50), skin, bottom=(0.9, 1.0), bev=0.035)
    f = -0.246
    for s in (-1, 1):
        box((s * (wide / 2 + 0.015), 0.02, 1.23), (0.07, 0.11, 0.13), d)
        box((s * 0.122, f, 1.25), (0.078, 0.02, 0.15), "241a20", bev=0.014, rough=0.25)
        box((s * 0.172, f + 0.002, 1.243), (0.036, 0.018, 0.118), "f7f3ec", bev=0.008)
        box((s * 0.122 + 0.014, f - 0.008, 1.292), (0.024, 0.012, 0.032), "ffffff", bev=0.005)
        box((s * 0.126, f - 0.004, 1.327), (0.094, 0.02, 0.022), "241a20", bev=0.006)  # the lid falls outward
        box((s * 0.184, f - 0.003, 1.315), (0.045, 0.02, 0.022), "241a20", rot=(0, s * 34, 0), bev=0.006)
        box((s * 0.14, f + 0.001, 1.368), (0.12, 0.024, 0.026), brow, rot=(0, s * 9, 0), bev=0.005)
        box((s * 0.205, f + 0.003, 1.15), (0.085, 0.014, 0.05), mix(skin, "ff6a5c", 0.42), bev=0.005)
        if lash:
            box((s * 0.214, f - 0.003, 1.316), (0.034, 0.018, 0.018), "241a20", rot=(0, s * -32, 0), bev=0.005)
        if freckles:
            for q in ((0.17, 1.188), (0.205, 1.196), (0.235, 1.186)):
                box((s * q[0], f + 0.004, q[1]), (0.012, 0.012, 0.012), freckles, bev=0.002)
    box((0, f - 0.004, 1.195), (0.045, 0.035, 0.032), d, bev=0.008)
    if mouth == "smile":
        box((0, f, 1.117), (0.17, 0.018, 0.10), "7a2026", bottom=(0.55, 1), bev=0.006)
        box((0, f - 0.003, 1.092), (0.092, 0.018, 0.042), "f07a78", bev=0.01)
        box((0, f - 0.004, 1.158), (0.145, 0.018, 0.016), "ffffff", bev=0.003)
    else:  # a grin with closed teeth
        box((0.01, f, 1.118), (0.165, 0.018, 0.066), "7a2026", bottom=(0.62, 1), bev=0.004)
        box((0.01, f - 0.003, 1.128), (0.14, 0.018, 0.03), "ffffff", bottom=(0.82, 1), bev=0.003)
    box((0, 0.01, 1.01), (0.2, 0.2, 0.09), d)


def mix(a, b, t):
    return "".join("%02x" % round(int(a[i:i + 2], 16) * (1 - t) + int(b[i:i + 2], 16) * t) for i in (0, 2, 4))


def hand(p, s, col, big=1.0):
    p = Vector(p)
    box(p, (0.095 * big, 0.12 * big, 0.12 * big), col, rot=(0, s * -40, 0), bev=0.02)
    box(p + Vector((s * 0.035, -0.005, -0.065)) * big, (0.07 * big, 0.11 * big, 0.09 * big), col, rot=(0, s * -32, 0), bev=0.016)
    box(p + Vector((s * -0.015, -0.07, -0.02)) * big, (0.05 * big, 0.055 * big, 0.085 * big), col, rot=(18, s * -30, 0), bev=0.014)


def shoe(s, x, col, sole, toe=None, high=0.16, wide=1.0, lace=None):
    box((s * x, -0.035, 0.035), (0.225 * wide, 0.34, 0.07), sole, bev=0.016)
    box((s * x, -0.015, 0.075 + high / 2), (0.19 * wide, 0.24, high), col, top=(0.92, 0.88))
    box((s * x, -0.125, 0.105), (0.2 * wide, 0.15, 0.085), toe or col, top=(0.9, 0.8))
    if lace:
        for i in range(2):
            box((s * x, -0.135 + i * 0.03, 0.155 + i * 0.045), (0.12 * wide, 0.05, 0.022), lace, rot=(24, 0, 0), bev=0.006)


def fringe(col, z, xs, y=-0.27, long=0.13, seed=1):
    r = random.Random(seed)
    for x in xs:
        h = long * r.uniform(0.75, 1.3)
        box((x, y + r.uniform(-0.012, 0.012), z - h / 2 + 0.04), (0.108, 0.085, h + 0.05), tint(col, r.uniform(0.88, 1.12)), rot=(r.uniform(-6, 4), r.uniform(-9, 9), 0),
            bottom=(0.82, 0.8))


def rim(col, w=0.345, z0=1.07, z1=1.53, n=13, y=-0.255):
    """Edge of a hood: an arch of blocks around the face."""
    pts = []
    for i in range(n + 1):
        a = math.pi * i / n
        c, s_ = math.cos(a), max(0.0, math.sin(a))
        pts.append(Vector((-w * math.copysign(abs(c) ** 0.55, c), y - 0.075 * s_ ** 0.8, z0 + (z1 - z0) * s_ ** 0.55)))
    for i in range(n):
        limb(pts[i], pts[i + 1], 0.085, 0.10, tint(col, (0.97, 1.04)[i % 2]), over=0.03, bev=0.018)


# --- the four ---------------------------------------------------------------------------------

def sky():
    """Strong. A girl who can lift anything: two big buns, work gloves, tool belt."""
    skin, hair, blue, pale, dark = "8a5636", "2b1d22", "4fb4f2", "f3f0e6", "2c6fa8"
    head(skin, "1f1418", lash=True)
    # hair: a cap of blocks, and the buns
    dome(1.40, 1.64, 0.33, 0.31, 3, 14, hair, skip=lambda off, z: off < 38 and z < 1.46, at=(0, 0.02))
    ring(1.30, 0.315, 0.285, 0.16, 14, hair, at=(0, 0.02), skip=lambda off: off < 78)
    ring(1.16, 0.29, 0.265, 0.16, 13, hair, at=(0, 0.03), skip=lambda off: off < 100)
    fringe(hair, 1.50, (-0.25, -0.15, -0.05, 0.06, 0.16, 0.26), long=0.12, seed=4)
    for s in (-1, 1):
        box((s * 0.225, 0.04, 1.63), (0.17, 0.17, 0.07), blue, rot=(0, s * 24, 0))
        c = Vector((s * 0.305, 0.05, 1.755))
        for i in range(3):
            ring(c.z - 0.075 + i * 0.078, (0.09, 0.125, 0.085)[i], (0.09, 0.125, 0.085)[i], 0.085, 7, hair, at=(c.x, c.y), depth=0.12, turn=i * 0.5, wob=0.03)
        box(c, (0.17, 0.17, 0.2), hair)
        box((s * 0.315, -0.17, 1.22), (0.075, 0.1, 0.26), hair, bottom=(0.7, 0.8))
    # short jacket, open collar, white shirt
    box((0, 0, 0.76), (0.56, 0.34, 0.44), blue, bottom=(0.9, 0.96), bev=0.03)
    box((0, -0.172, 0.80), (0.17, 0.02, 0.34), pale, bev=0.006)
    for s in (-1, 1):
        box((s * 0.115, -0.178, 0.79), (0.045, 0.03, 0.40), "f7c93e", bev=0.008)
        box((s * 0.13, -0.10, 0.975), (0.16, 0.16, 0.08), dark, rot=(0, s * 20, 0))
        box((s * 0.195, -0.176, 0.85), (0.085, 0.024, 0.085), dark, bev=0.008)
        # rolled sleeves, strong arms, big gloves
        limb((s * 0.25, 0, 0.935), (s * 0.40, 0, 0.785), 0.185, 0.2, blue, bottom=(1.06, 1.06), bev=0.028)
        limb((s * 0.385, 0, 0.80), (s * 0.43, 0, 0.755), 0.215, 0.23, dark, bev=0.02)
        limb((s * 0.42, 0, 0.765), (s * 0.51, -0.01, 0.665), 0.12, 0.135, skin)
        limb((s * 0.49, -0.01, 0.685), (s * 0.565, -0.015, 0.60), 0.19, 0.2, "f2b632", top=(1.12, 1.12), bev=0.022)
        hand((s * 0.60, -0.02, 0.555), s, "f7c93e", 1.3)
        # trousers with knee pads
        limb((s * 0.125, 0, 0.55), (s * 0.145, 0, 0.17), 0.215, 0.25, pale, bev=0.024)
        box((s * 0.14, -0.13, 0.355), (0.165, 0.05, 0.135), blue, bev=0.018)
        box((s * 0.145, 0, 0.215), (0.245, 0.275, 0.07), tint(pale, 0.88))
        shoe(s, 0.15, dark, "f3f0e6", blue, high=0.12, wide=1.1, lace="f3f0e6")
    box((0, 0, 0.54), (0.47, 0.32, 0.14), pale, bev=0.024)
    # tool belt
    box((0, 0, 0.585), (0.51, 0.355, 0.07), "8a5230", bev=0.012)
    box((0, -0.182, 0.585), (0.1, 0.025, 0.085), "f7c93e", bev=0.008)
    for s in (-1, 1):
        box((s * 0.215, -0.16, 0.535), (0.11, 0.09, 0.13), "a4643a", bev=0.016)
        box((s * 0.215, -0.17, 0.585), (0.12, 0.1, 0.035), "8a5230", bev=0.01)
    # pack: a crate with a coil of rope
    box((0, 0.245, 0.80), (0.38, 0.18, 0.36), dark, bev=0.024)
    box((0, 0.25, 0.975), (0.40, 0.2, 0.05), blue, bev=0.014)
    for i in range(12):
        a = i / 12 * math.tau
        box((math.sin(a) * 0.115, 0.355, 0.79 + math.cos(a) * 0.115), (0.075, 0.06, 0.06), tint("e2c48c", rnd.uniform(0.93, 1.05)), rot=(0, math.degrees(a), 0))
    for s in (-1, 1):
        box((s * 0.21, 0.0, 0.955), (0.065, 0.36, 0.05), dark, bev=0.012)


def cobalt():
    """Strong. A broad boy with a flyer's cap, goggles and a thick padded vest."""
    skin, hair, blue, fur, dark = "e8ae84", "c98a3c", "2f63d9", "f4ead6", "1f3f94"
    head(skin, "9a6426", wide=0.58, mouth="grin", freckles="c27c55")
    fringe(hair, 1.47, (-0.2, -0.1, 0.0, 0.11, 0.21), long=0.09, seed=9)
    # cap with fur edge and ear flaps
    dome(1.44, 1.79, 0.365, 0.345, 5, 15, blue, at=(0, 0.01))
    ring(1.445, 0.365, 0.345, 0.085, 15, fur, skip=lambda off: off > 62, depth=0.1, at=(0, 0.0))
    ring(1.36, 0.345, 0.315, 0.15, 15, blue, skip=lambda off: off < 64, at=(0, 0.02))
    ring(1.22, 0.325, 0.29, 0.15, 14, blue, skip=lambda off: off < 98, at=(0, 0.03))
    ring(1.12, 0.31, 0.28, 0.07, 14, fur, skip=lambda off: off < 105, at=(0, 0.03))
    for s in (-1, 1):
        box((s * 0.345, -0.03, 1.235), (0.085, 0.24, 0.25), blue, bottom=(1, 0.8), rot=(0, s * -5, 0), bev=0.02)
        box((s * 0.36, -0.03, 1.10), (0.095, 0.215, 0.07), fur, rot=(0, s * -5, 0), bev=0.02)
        box((s * 0.345, -0.155, 1.25), (0.085, 0.05, 0.27), fur, bev=0.016)
        # goggles
        box((s * 0.125, -0.385, 1.545), (0.2, 0.075, 0.145), "c98f35", rot=(-12, 0, 0), bev=0.022, rough=0.35)
        box((s * 0.125, -0.420, 1.55), (0.145, 0.03, 0.095), "9fe3f5", rot=(-12, 0, 0), bev=0.01, rough=0.15)
        box((s * 0.095, -0.437, 1.572), (0.04, 0.01, 0.028), "ffffff", rot=(-12, 0, 0), bev=0.003)
    box((0, -0.395, 1.545), (0.07, 0.05, 0.05), "6d4326", rot=(-12, 0, 0))
    ring(1.545, 0.392, 0.372, 0.055, 18, "6d4326", depth=0.06, at=(0, 0.01), skip=lambda off: off < 28, wob=0.0)
    # padded vest: thick rolls
    for i, (z, w) in enumerate(((0.605, 0.54), (0.715, 0.60), (0.825, 0.62), (0.93, 0.56))):
        box((0, 0.0, z), (w, 0.38, 0.118), tint(blue, (0.95, 1.05, 0.98, 1.06)[i]), bev=0.038)
    box((0, -0.19, 0.77), (0.04, 0.025, 0.42), "f7c93e", bev=0.008)
    ring(1.0, 0.185, 0.17, 0.085, 10, fur, depth=0.1)
    box((0, 0, 0.525), (0.47, 0.32, 0.12), "4a4f63", bev=0.024)
    for s in (-1, 1):
        box((s * 0.165, -0.186, 0.665), (0.13, 0.03, 0.1), dark, bev=0.012)
        limb((s * 0.255, 0, 0.93), (s * 0.41, 0, 0.77), 0.19, 0.2, fur, bottom=(1.05, 1.05), bev=0.03)
        limb((s * 0.395, 0, 0.785), (s * 0.525, -0.01, 0.645), 0.175, 0.185, tint(fur, 0.97), bev=0.028)
        limb((s * 0.455, 0, 0.72), (s * 0.475, 0, 0.70), 0.19, 0.2, "f7c93e", bev=0.008)
        limb((s * 0.51, -0.01, 0.66), (s * 0.56, -0.015, 0.605), 0.195, 0.205, "6d4326", bev=0.02)
        hand((s * 0.60, -0.02, 0.555), s, "8f5a34", 1.35)
        limb((s * 0.13, 0, 0.53), (s * 0.15, 0, 0.18), 0.23, 0.26, "4a4f63", bev=0.026)
        box((s * 0.255, -0.01, 0.38), (0.05, 0.16, 0.14), "3c4052", bev=0.014)
        shoe(s, 0.155, "8f5a34", "3a2a22", "7a4a2a", high=0.17, wide=1.14, lace="f7c93e")
        box((s * 0.155, -0.01, 0.255), (0.235, 0.27, 0.055), fur, bev=0.02)
    # sleeping bag across the back
    for i in range(8):
        a = i / 8 * math.tau
        box((0, 0.285 + math.sin(a) * 0.075, 0.90 + math.cos(a) * 0.075), (0.60, 0.075, 0.075), tint("f7c93e", 0.95 + 0.1 * (i % 2)), rot=(math.degrees(-a), 0, 0), bev=0.014)
    box((0, 0.285, 0.90), (0.585, 0.12, 0.12), "d99a26")
    for s in (-1, 1):
        box((s * 0.17, 0.285, 0.90), (0.05, 0.25, 0.25), "6d4326", bev=0.03)
        box((s * 0.17, 0.0, 0.985), (0.06, 0.42, 0.035), "6d4326", bev=0.01)
        box((s * 0.17, -0.198, 0.86), (0.055, 0.024, 0.25), "6d4326", bev=0.008)
    box((0, 0.245, 0.68), (0.34, 0.13, 0.2), dark, bev=0.024)


def violet():
    """Small. A quick girl in a rabbit hood: one ear up, one ear folded."""
    skin, hair, lila, dark, inner = "f6cfb0", "f3e3b8", "8d55dd", "5a2fa6", "f7a8cf"
    head(skin, "c9a765", lash=True, freckles=None)
    fringe(hair, 1.50, (-0.23, -0.13, -0.03, 0.07, 0.17, 0.25), long=0.13, seed=3)
    for s in (-1, 1):
        box((s * 0.265, -0.19, 1.22), (0.085, 0.12, 0.30), tint(hair, 0.96), bottom=(0.72, 0.8), rot=(0, s * 4, 0))
        box((s * 0.225, -0.225, 1.33), (0.08, 0.09, 0.2), hair, bottom=(0.7, 0.8))
    # hood
    gap = lambda off, z: off < 50 and z < 1.50
    dome(1.46, 1.79, 0.38, 0.365, 5, 15, lila, at=(0, 0.02), skip=gap)
    for z, rx in ((1.39, 0.385), (1.26, 0.385), (1.13, 0.36)):
        ring(z, rx, rx * 0.95, 0.14, 15, lila, skip=lambda off: off < 56, at=(0, 0.02), turn=0.5 * (z == 1.26))
    ring(0.985, 0.25, 0.225, 0.085, 12, dark, depth=0.12, at=(0, 0.01))
    rim("e4d2ff")
    # ears: the left one stands, the right one is folded
    limb((-0.235, 0.03, 2.16), (-0.165, 0.03, 1.66), 0.155, 0.1, lila, top=(0.72, 0.8), bev=0.03)
    limb((-0.228, -0.022, 2.06), (-0.17, -0.022, 1.72), 0.085, 0.03, inner, top=(0.7, 1), bev=0.012)
    limb((0.225, 0.03, 1.93), (0.165, 0.03, 1.66), 0.155, 0.1, lila, bev=0.03)
    limb((0.222, -0.022, 1.90), (0.172, -0.022, 1.72), 0.085, 0.03, inner, bev=0.012)
    limb((0.235, -0.005, 1.955), (0.405, -0.05, 1.755), 0.145, 0.095, tint(lila, 1.06), bottom=(0.7, 0.8), bev=0.03)
    # hoodie
    box((0, 0, 0.76), (0.45, 0.31, 0.42), lila, bottom=(1.1, 1.08), bev=0.032)
    box((0, 0, 0.565), (0.505, 0.345, 0.075), dark, bev=0.02)
    box((0, -0.172, 0.67), (0.27, 0.035, 0.13), tint(lila, 0.88), top=(0.76, 1), bev=0.014)
    for s in (-1, 1):
        box((s * 0.06, -0.175, 0.885), (0.024, 0.026, 0.15), "e9d9ff", bev=0.007)
        box((s * 0.06, -0.178, 0.80), (0.036, 0.034, 0.036), "f7c93e", bev=0.008)
        limb((s * 0.225, 0, 0.93), (s * 0.40, 0, 0.74), 0.165, 0.185, lila, bottom=(1.08, 1.08), bev=0.028)
        limb((s * 0.385, 0, 0.755), (s * 0.51, -0.01, 0.62), 0.18, 0.195, tint(lila, 1.04), bev=0.028)
        limb((s * 0.495, -0.01, 0.635), (s * 0.54, -0.015, 0.59), 0.16, 0.175, dark, bev=0.018)
        hand((s * 0.578, -0.02, 0.55), s, skin, 1.0)
        # leggings with stripes, soft boots
        for i in range(4):
            box((s * (0.118 + i * 0.004), 0, 0.485 - i * 0.075), (0.18, 0.205, 0.078), ("f4ead6", "e9a7cc")[i % 2], bev=0.014)
        box((s * 0.12, 0, 0.515), (0.225, 0.29, 0.1), "4a3a6b", bev=0.022)
        shoe(s, 0.13, "f4ead6", dark, "f4ead6", high=0.13)
        box((s * 0.13, -0.01, 0.225), (0.225, 0.26, 0.075), "ffffff", bev=0.026)
    # bag across the body, and a tail
    limb((-0.19, -0.168, 0.975), (0.235, -0.182, 0.60), 0.05, 0.03, "a4643a", bev=0.008)
    limb((-0.19, 0.168, 0.975), (0.235, 0.182, 0.60), 0.05, 0.03, "a4643a", bev=0.008)
    box((-0.19, 0, 0.985), (0.055, 0.35, 0.03), "a4643a", bev=0.008)
    box((0.285, 0.0, 0.56), (0.09, 0.21, 0.18), "f2b632", bev=0.022)
    box((0.30, 0.0, 0.62), (0.09, 0.225, 0.08), "d99a26", bev=0.018)
    box((0.35, 0.0, 0.585), (0.025, 0.05, 0.05), "fff3cf", bev=0.008)
    for p in ((0, 0.235, 0.60), (0.045, 0.225, 0.635), (-0.045, 0.225, 0.63), (0, 0.23, 0.67), (0.03, 0.25, 0.585), (-0.035, 0.25, 0.60)):
        box(p, (0.11, 0.1, 0.1), "ffffff", rot=(rnd.uniform(-20, 20), rnd.uniform(-20, 20), rnd.uniform(-20, 20)), bev=0.028)


def lime():
    """Small. A cheeky boy in a frog raincoat and yellow rubber boots."""
    skin, hair, green, dark, belly = "c98a5e", "3a241c", "8ed62f", "4f9a1e", "eef7bf"
    head(skin, "2a1812", mouth="grin")
    fringe(hair, 1.485, (-0.21, -0.1, 0.01, 0.12, 0.22), long=0.10, seed=12)
    gap = lambda off, z: off < 50 and z < 1.50
    dome(1.46, 1.77, 0.385, 0.365, 5, 15, green, at=(0, 0.02), skip=gap)
    for z, rx in ((1.39, 0.392), (1.26, 0.392), (1.13, 0.365)):
        ring(z, rx, rx * 0.95, 0.14, 15, green, skip=lambda off: off < 56, at=(0, 0.02), turn=0.5 * (z == 1.26))
    rim(dark)
    for s in (-1, 1):
        # frog eyes
        box((s * 0.215, -0.05, 1.80), (0.225, 0.22, 0.215), green, bev=0.055)
        box((s * 0.215, -0.155, 1.815), (0.165, 0.05, 0.155), "ffffff", bev=0.03)
        box((s * 0.205, -0.182, 1.81), (0.075, 0.02, 0.095), "1d1a22", bev=0.012, rough=0.25)
        box((s * 0.205 + 0.018, -0.194, 1.837), (0.025, 0.01, 0.025), "ffffff", bev=0.004)
    # raincoat: a bell
    box((0, 0, 0.83), (0.42, 0.30, 0.28), green, bottom=(1.12, 1.12), bev=0.03)
    box((0, 0, 0.62), (0.47, 0.335, 0.20), green, bottom=(1.17, 1.17), bev=0.026)
    box((0, 0, 0.51), (0.565, 0.41, 0.06), dark, bev=0.018)
    ring(0.985, 0.235, 0.215, 0.085, 12, dark, depth=0.12)
    box((0, -0.176, 0.74), (0.055, 0.04, 0.44), dark, rot=(-6, 0, 0), bev=0.01)
    for i, z in enumerate((0.89, 0.765, 0.64)):
        box((0.0, -0.182 - i * 0.017, z), (0.066, 0.035, 0.05), "f7c93e", bev=0.014)
    for s in (-1, 1):
        box((s * 0.165, -0.195, 0.625), (0.13, 0.035, 0.115), tint(green, 0.88), rot=(-7, 0, 0), bev=0.014)
        box((s * 0.165, -0.202, 0.685), (0.145, 0.04, 0.035), dark, rot=(-7, 0, 0), bev=0.01)
        limb((s * 0.215, 0, 0.93), (s * 0.395, 0, 0.74), 0.165, 0.185, green, bottom=(1.12, 1.12), bev=0.028)
        limb((s * 0.38, 0, 0.755), (s * 0.505, -0.01, 0.62), 0.185, 0.2, tint(green, 1.04), bottom=(1.1, 1.1), bev=0.028)
        limb((s * 0.49, -0.01, 0.64), (s * 0.525, -0.015, 0.60), 0.215, 0.23, dark, bev=0.018)
        hand((s * 0.578, -0.02, 0.55), s, skin, 1.0)
        # bare knees, rubber boots
        limb((s * 0.12, 0, 0.55), (s * 0.13, 0, 0.36), 0.2, 0.23, "2f4a7d", bev=0.02)
        limb((s * 0.13, 0, 0.38), (s * 0.13, 0, 0.22), 0.135, 0.15, skin, bev=0.018)
        shoe(s, 0.13, "f7c93e", "d99a26", "f7c93e", high=0.19)
        box((s * 0.13, -0.012, 0.265), (0.215, 0.25, 0.05), "fff0b0", bev=0.016)
    # pack: a water lily leaf with its flower
    for i in range(12):
        a = (i + 0.5) / 12 * math.tau
        if i in (0, 11):  # the cut in the leaf
            continue
        box((math.sin(a) * 0.135, 0.245, 0.80 + math.cos(a) * 0.135), (0.105, 0.09, 0.15), tint("3fae6a", rnd.uniform(0.92, 1.06)), rot=(0, math.degrees(a), 0), bev=0.018)
    box((0, 0.235, 0.79), (0.2, 0.11, 0.2), "36995c", bev=0.02)
    for i in range(6):
        a = i / 6 * math.tau
        box((math.sin(a) * 0.052, 0.315, 0.80 + math.cos(a) * 0.052), (0.05, 0.05, 0.085), "ff9fca", rot=(-18 * math.cos(a), math.degrees(a), 0), bev=0.014)
    box((0, 0.335, 0.80), (0.052, 0.045, 0.052), "f7c93e", bev=0.014)


FIGURES = {"sky": (sky, 1.0), "cobalt": (cobalt, 1.04), "violet": (violet, 0.83), "lime": (lime, 0.83)}


def build(who, at=(0, 0, 0)):
    global made
    made = []
    rnd.seed(7)
    fn, k = FIGURES[who]
    fn()
    m = Matrix.Translation(at) @ Matrix.Scale(k, 4)
    for o in made:
        o.matrix_world = m @ o.matrix_world
        o.name = who
    return made, k


def explorer(who, at):
    old = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f"assets/characters/{who}.glb")
    new = [o for o in bpy.data.objects if o not in old]
    for o in new:
        if o.type == 'ARMATURE':
            o.data.pose_position = 'REST'
        elif o.type == 'MESH' and not o.find_armature():
            o.hide_render = True
        if o.parent is None:
            o.location = Vector(o.location) + Vector(at)
    return new


# --- pictures -----------------------------------------------------------------------------------

def light(at, energy, size_, col=(1, 1, 1)):
    d = bpy.data.lights.new("l", 'AREA'); d.energy = energy; d.size = size_; d.color = col
    o = bpy.data.objects.new("l", d); o.location = at
    o.rotation_euler = (Vector((0, 0, 0.9)) - Vector(at)).to_track_quat('-Z', 'Y').to_euler()
    scene.collection.objects.link(o)


scene.render.engine = 'CYCLES'
scene.cycles.samples = 48
scene.cycles.use_denoising = True
try:
    p = bpy.context.preferences.addons['cycles'].preferences
    p.compute_device_type = 'OPTIX'
    p.get_devices()
    for d in p.devices:
        d.use = d.type == 'OPTIX'
    scene.cycles.device = 'GPU'
except Exception as e:
    print("CPU", e)
scene.view_settings.view_transform = 'Standard'
scene.render.image_settings.file_format = 'PNG'
world = bpy.data.worlds.new("w"); scene.world = world
nt = world.node_tree
bg = next(n for n in nt.nodes if n.type == 'BACKGROUND')
bg.inputs[0].default_value = (0.80, 0.86, 0.95, 1); bg.inputs[1].default_value = 0.62
plain = nt.nodes.new('ShaderNodeBackground'); plain.inputs[0].default_value = (0.86, 0.88, 0.90, 1)
ray = nt.nodes.new('ShaderNodeLightPath'); two = nt.nodes.new('ShaderNodeMixShader')
nt.links.new(ray.outputs['Is Camera Ray'], two.inputs[0]); nt.links.new(bg.outputs[0], two.inputs[1]); nt.links.new(plain.outputs[0], two.inputs[2])
nt.links.new(two.outputs[0], next(n for n in nt.nodes if n.type == 'OUTPUT_WORLD').inputs[0])
light((-2.6, -4.0, 4.2), 210, 2.5, (1, 0.96, 0.9))
light((3.6, -2.6, 2.4), 80, 3, (0.88, 0.94, 1))
light((1.5, 4.0, 3.6), 150, 2)
light((-3.0, 3.0, 1.6), 60, 2)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); scene.collection.objects.link(cam); scene.camera = cam
cam.data.type = 'ORTHO'


def shoot(name, turn, mid, wide, up=6, w=None, h=None):
    a, b = math.radians(turn), math.radians(up)
    cam.location = Vector(mid) + 8 * Vector((math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b)))
    cam.rotation_euler = (Vector(mid) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.ortho_scale = wide
    scene.render.resolution_x, scene.render.resolution_y = w or size, h or size
    scene.render.filepath = f"{out}/{name}.png"
    bpy.ops.render.render(write_still=True)


for who in what:
    if who == "lineup":
        row = ["sky", "cobalt", "orange", "coral", "violet", "lime"]
        for i, w_ in enumerate(row):
            at = ((i - 2.5) * 1.42, 0, 0)
            explorer(w_, at) if w_ in ("orange", "coral") else build(w_, at)
        me = bpy.data.meshes.new("floor"); r = 30
        me.from_pydata([(-r, -r, 0), (r, -r, 0), (r, r, 0), (-r, r, 0)], [], [(0, 1, 2, 3)])
        f = bpy.data.objects.new("floor", me); me.materials.append(mat("b9c6cf", 0.9)); scene.collection.objects.link(f)
        light((-1.0, -7.0, 6.0), 190, 6)
        shoot("lineup", 0, (0, 0, 0.93), 8.7, up=7, w=size * 2, h=round(size * 2 * 0.31))
        continue
    parts, k = build(who)
    top = max((o.matrix_world @ Vector(c)).z for o in parts for c in o.bound_box)
    mid = (0, 0, top / 2)
    print("FIGURE", who, "parts", len(parts), "tall", round(top, 2))
    for name, turn in (("front", 0), ("three", 32), ("side", 90), ("back", 180)):
        shoot(f"{who}_{name}", turn, mid, top * 1.12)
    for o in parts:
        bpy.data.objects.remove(o, do_unlink=True)
