"""Turns a Meshy auto-rig into a game-ready explorer.
blender -b -P build_character.py -- <orange|coral|cobalt|violet> <rig.glb> <anims.glb> <walk.glb> <run.glb> <out.glb>

 - mirrors the left limb joints to the right (the auto-rig misplaced Coral's ankle)
 - rigid weights for head and backpack, so blocks stay blocks
 - extra bones for the ponytail, scarf, backpack, sleeping bag, ears and tail (sprung in Godot)
 - Cobalt and Violet: every joint sits where the drawing (tools/concepts/explorers.py) has it
 - shares one set of clips between both explorers and adds hand-keyed ones
"""
import bpy, sys, math
from mathutils import Vector, Quaternion, Matrix, kdtree

who, rig, anims, walk, run, out = sys.argv[sys.argv.index("--") + 1:]
## Cobalt and Violet were drawn in blocks first. [how large the drawing is here, how far back its middle is in the rig]
DRAWN = {'cobalt': (0.985, 0.028), 'violet': (0.802, -0.010)}
JOINTS = {
    'cobalt': {'Shoulder': (.06, 0, .945), 'Arm': (.262, 0, .925), 'ForeArm': (.405, 0, .778), 'Hand': (.535, -.01, .635), 'tip': (.655, -.02, .47), 'UpLeg': (.13, 0, .535), 'Leg': (.14, .005, .345), 'Foot': (.15, .02, .125), 'ToeBase': (.152, -.09, .03), 'toe': (.154, -.20, .03)},
    'violet': {'Shoulder': (.05, 0, .945), 'Arm': (.232, 0, .925), 'ForeArm': (.392, 0, .748), 'Hand': (.538, -.012, .592), 'tip': (.625, -.02, .47), 'UpLeg': (.118, 0, .53), 'Leg': (.124, .005, .335), 'Foot': (.13, .02, .115), 'ToeBase': (.131, -.09, .03), 'toe': (.132, -.20, .03)},
}
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 24


def load(path):
    before = set(bpy.data.objects); acts = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    return new, next(o for o in new if o.type == 'ARMATURE'), [a for a in bpy.data.actions if a not in acts]


def purge(objs):
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)


# --- read source motion as rotations relative to the rest pose -----------------
def read(path, names):
    objs, arm, acts = load(path)
    clips = {}
    rest = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
    hip_rest = arm.data.bones['Hips'].head_local.copy()
    for act in acts:
        key = next((v for k, v in names.items() if k in act.name), None)
        if not key: continue
        arm.animation_data_create(); arm.animation_data.action = act
        if act.slots: arm.animation_data.action_slot = act.slots[0]
        for t in arm.animation_data.nla_tracks: t.mute = True
        f0, f1 = [int(round(f)) for f in act.frame_range]
        frames = []
        for f in range(max(f0, 0), f1 + 1):
            scene.frame_set(f)
            d = {pb.name: pb.matrix.to_quaternion() @ rest[pb.name].inverted() for pb in arm.pose.bones}
            frames.append((d, (arm.pose.bones['Hips'].head - hip_rest) / hip_rest.z))
        clips[key] = frames
    purge(objs)
    for a in acts: bpy.data.actions.remove(a)
    return clips


clips = read(anims, {'Wave': 'wave', 'Carry': 'carry_src', 'Idle': 'idle', 'Victory': 'cheer'})
clips.update(read(walk, {'walk': 'walk', 'Walk': 'walk'}))
clips.update(read(run, {'run': 'run', 'Run': 'run'}))
print("CLIPS", {k: len(v) for k, v in clips.items()})


def yaw(q):
    f = q @ Vector((0, -1, 0)); return math.atan2(f.x, -f.y)


# Some library clips stand turned to one side. Turn them back to face forward.
for key in clips:
    ys = [(yaw(d['Hips']) + yaw(d['Head'])) / 2 for d, h in clips[key][:max(8, len(clips[key]) if key in ('idle', 'walk', 'run') else 8)]]
    mean = sum(ys) / len(ys)
    fix = Quaternion((0, 0, 1), -mean)
    clips[key] = [({n: fix @ q for n, q in d.items()}, fix @ h) for d, h in clips[key]]
    print("YAW", key, round(math.degrees(mean), 1))
# The idle looks far to both sides. Keep the sway but let the face stay in view.
calm = []
for d, h in clips['idle']:
    chest, head = (Quaternion((0, 0, 1), -0.72 * yaw(d[n])) for n in ('Spine', 'Head'))
    calm.append(({n: (head if n in ('Head', 'neck', 'head_end', 'headfront') else chest if n.startswith('Spine') or n.endswith(('Shoulder', 'Arm', 'Hand')) else Quaternion()) @ q for n, q in d.items()}, h))
clips['idle'] = calm

# --- target rig ------------------------------------------------------------------
objs, arm, acts = load(rig)
mesh = max((o for o in objs if o.type == 'MESH'), key=lambda o: len(o.data.vertices))
purge([o for o in objs if o not in (arm, mesh)])
arm.animation_data_clear()
for a in acts: bpy.data.actions.remove(a)
for pb in arm.pose.bones: pb.matrix_basis.identity()
mw = mesh.matrix_world.copy(); mesh.parent = None; mesh.matrix_world = mw
bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT')
for o in (arm, mesh): o.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

bpy.ops.object.mode_set(mode='EDIT')
eb = arm.data.edit_bones
for n in ('head_end', 'headfront'):
    if n in eb: eb.remove(eb[n])
cx = eb['Hips'].head.x
for b in list(eb):
    if b.name.startswith('Left'):
        r = eb.get('Right' + b.name[4:])
        r.use_connect = False
        r.head = Vector((2 * cx - b.head.x, b.head.y, b.head.z)); r.tail = Vector((2 * cx - b.tail.x, b.tail.y, b.tail.z)); r.roll = -b.roll


def add(name, head, tail, parent):
    b = eb.new(name); b.head = Vector(head) / 100; b.tail = Vector(tail) / 100; b.parent = eb[parent]; return b


if who in DRAWN:
    K, OY = DRAWN[who]
    def here(p, side=1): return Vector((p[0] * K * side, p[1] * K + OY, p[2] * K))
    for n, z0, z1 in (('Hips', .56, .65), ('Spine02', .65, .75), ('Spine01', .75, .86), ('Spine', .86, .93), ('neck', .975, 1.03), ('Head', 1.03, 1.10)):
        b = eb[n]; b.use_connect = False
        r = b.z_axis.copy(); b.head = here((0, 0, z0)); b.tail = here((0, 0, z1)); b.align_roll(r)
    J = JOINTS[who]
    for side, s in (('Left', 1), ('Right', -1)):
        for n, to in (('Shoulder', 'Arm'), ('Arm', 'ForeArm'), ('ForeArm', 'Hand'), ('Hand', 'tip'), ('UpLeg', 'Leg'), ('Leg', 'Foot'), ('Foot', 'ToeBase'), ('ToeBase', 'toe')):
            b = eb[side + n]; b.use_connect = False
            b.head = here(J[n], s); b.tail = here(J[to], s)
            b.roll = eb['Left' + n].roll if s > 0 else -eb['Left' + n].roll
    cx = 0.0
    def put(name, head, tail, parent): b = eb.new(name); b.head = here(head); b.tail = here(tail); b.parent = eb[parent]
    if who == 'cobalt':
        put('Backpack', (0, .17, 1.0), (0, .29, .80), 'Spine')
    else:
        put('EarA1', (-.175, .03, 1.76), (-.205, .03, 1.95), 'Head'); put('EarA2', (-.205, .03, 1.95), (-.235, .03, 2.15), 'EarA1')
        put('EarB1', (.175, .03, 1.74), (.235, .0, 1.94), 'Head'); put('EarB2', (.235, .0, 1.94), (.405, -.05, 1.755), 'EarB1')
        put('Tail', (0, .15, .62), (0, .28, .62), 'Hips')
elif who == 'orange':
    add('Backpack', (0, 9, 94), (0, 22, 66), 'Spine')
else:
    add('Pony1', (14, 14, 153), (30, 19, 160), 'Head'); add('Pony2', (30, 19, 160), (42, 20, 138), 'Pony1'); add('Pony3', (42, 20, 138), (47, 20, 106), 'Pony2')
    add('Scarf1', (-19, 14, 100), (-23, 20, 84), 'Spine'); add('Scarf2', (-23, 20, 84), (-28, 22, 66), 'Scarf1')
bpy.ops.object.mode_set(mode='OBJECT')

bag = set()
if who == 'violet': # Meshy has grown her bag into the sleeve. It is cut loose: what has no mirror image on the other side
    from mathutils.bvhtree import BVHTree
    me = mesh.data
    twin = BVHTree.FromPolygons([(-v.co.x, v.co.y, v.co.z) for v in me.vertices], [tuple(q.vertices) for q in me.polygons])
    for q in me.polygons:
        c = q.center
        q.select = .205 < c.x / K < .44 and .40 < c.z / K < .74 and abs((c.y - OY) / K) < .17 and max(twin.find_nearest(me.vertices[v].co)[3] for v in q.vertices) > .011
    n0 = len(me.vertices)
    for v in me.vertices: v.select = False
    for e in me.edges: e.select = False
    bpy.ops.object.select_all(action='DESELECT'); mesh.select_set(True); bpy.context.view_layer.objects.active = mesh
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.split(); bpy.ops.object.mode_set(mode='OBJECT')
    bag = {v for q in me.polygons if q.select for v in q.vertices}
    print("BAG", len(bag), "new corners", len(me.vertices) - n0)

# --- weights ------------------------------------------------------------------------
me = mesh.data
for b in arm.data.bones:
    if b.name not in mesh.vertex_groups: mesh.vertex_groups.new(name=b.name)
for n in ('head_end', 'headfront'):
    g = mesh.vertex_groups.get(n)
    if g: mesh.vertex_groups.remove(g)
gname = {g.index: g.name for g in mesh.vertex_groups}
co = [v.co * 100 for v in me.vertices]
W = [{gname[g.group]: g.weight for g in v.groups if g.group in gname and g.weight > 0.01} for v in me.vertices]

# loose parts, joining vertices that glTF split at seams
parent = list(range(len(co)))
def find(i):
    while parent[i] != i:
        parent[i] = parent[parent[i]]; i = parent[i]
    return i
first = {}
for i, c in enumerate(co):
    k = (round(c.x, 1), round(c.y, 1), round(c.z, 1))
    if k in first: parent[find(i)] = find(first[k])
    else: first[k] = i
for e in me.edges:
    a, b = find(e.vertices[0]), find(e.vertices[1])
    if a != b: parent[a] = b
parts = {}
for i in range(len(co)): parts.setdefault(find(i), []).append(i)


def ramp(t): return max(0.0, min(1.0, t))


kill = set()
pony = [Vector((14, 14, 153)), Vector((30, 19, 160)), Vector((42, 20, 138)), Vector((47, 20, 106))]
for idx in parts.values() if who not in DRAWN else []:
    lo = Vector([min(co[i][a] for i in idx) for a in range(3)]); hi = Vector([max(co[i][a] for i in idx) for a in range(3)])
    if who == 'coral':
        mid = (lo + hi) / 2
        if hi.x > 40 and lo.z > 95:  # ponytail
            for i in idx:
                best = min(range(3), key=lambda s: ((co[i] - (pony[s] + pony[s + 1]) / 2).length))
                a, b = pony[best], pony[best + 1]; t = ramp((co[i] - a).dot(b - a) / (b - a).length_squared)
                w = {f'Pony{best + 1}': 1.0}
                if t > 0.7 and best < 2: k = (t - 0.7) / 0.6; w = {f'Pony{best + 1}': 1 - k, f'Pony{best + 2}': k}
                if t < 0.3 and best > 0: k = (0.3 - t) / 0.6; w = {f'Pony{best + 1}': 1 - k, f'Pony{best}': k}
                W[i] = w
            continue
        if lo.y > 3 and 100 < lo.z < 104 and hi.z < 130 and hi.x < 0:  # stray scarf lump stuck on the hair
            kill.update(idx); continue
        if lo.y > 9 and hi.z < 105 and hi.x < -10:  # scarf tail
            for i in idx:
                k = ramp((90 - co[i].z) / 12); W[i] = {'Scarf1': 1 - k, 'Scarf2': k}
            continue
        if lo.z > 86 and hi.z < 111 and hi.x - lo.x > 30:  # scarf wrap
            for i in idx: W[i] = {'Spine': 0.6, 'neck': 0.4}
            continue
    if lo.z > 99:  # hat, hair, face, ears: one solid head
        for i in idx: W[i] = {'Head': 1.0}
        continue
    if who == 'orange':
        for i in idx:
            c = co[i]
            if c.y > 8 and 44 < c.z < 103: W[i] = {'Backpack': 1.0}
            elif abs(c.x) < 24 and c.z > 74 and lo.x > -31 and hi.x < 31 and hi.x - lo.x > 12:
                W[i] = {'Spine': ramp((c.z - 74) / 14), 'Spine01': 1 - ramp((c.z - 74) / 14)}

if who in DRAWN: # one skin without loose blocks: what is stiff is told by its place in the drawing
    for i in range(len(co)):
        x, y, z = co[i].x / K / 100, (co[i].y / 100 - OY) / K, co[i].z / K / 100
        w = W[i]
        if z > 1.045 and abs(x) < .46: w = {'Head': 1.0}
        elif z > .965 and abs(x) < .33: # collar: between body and head
            t = ramp((z - .985) / .06); w = {'Head': t, 'Spine': 1 - t}
        if who == 'cobalt':
            if y > .175 and z > .755 and z < 1.045 and abs(x) < .34:
                t = ramp((y - .175) / .05); w = {'Backpack': t, 'Spine': 1 - t}
            elif y > .165 and .56 < z <= .755 and abs(x) < .20: w = {'Spine01': 1.0} # the pouch below it
        else:
            if x < -.09 and z > 1.79:
                t = ramp((z - 1.79) / .09); u = ramp((z - 1.90) / .10); w = {'Head': 1 - t, 'EarA1': t * (1 - u), 'EarA2': t * u}
            elif x > .30 and z > 1.68: w = {'EarB2': 1.0}
            elif x > .09 and z > 1.79:
                t = ramp((z - 1.79) / .08); u = ramp((x - .225) / .07); w = {'Head': 1 - t, 'EarB1': t * (1 - u), 'EarB2': t * u}
            elif y > .165 and .50 < z < .74 and abs(x) < .13:
                t = ramp((y - .165) / .04); w = {'Tail': t, 'Hips': 1 - t}
            elif i in bag: w = {'Hips': 1.0}
        if z < .09 and w is W[i]: # stiff soles
            side = 'Left' if x > 0 else 'Right'; t = ramp((-.06 - y) / .06); w = {side + 'ToeBase': t, side + 'Foot': 1 - t}
        W[i] = w

if who == 'violet': # the left sleeve moves like the right one, which no bag has disturbed
    right = [i for i in range(len(co)) if co[i].x < -20 * K and co[i].z < 98 * K]
    kd = kdtree.KDTree(len(right))
    for i in right: kd.insert(co[i], i)
    kd.balance()
    for i in range(len(co)):
        if i not in bag and co[i].x > 22 * K and 43 * K < co[i].z < 97 * K:
            _, j, dist = kd.find(Vector((-co[i].x, co[i].y, co[i].z)))
            if dist < 5: W[i] = {(n.replace('Left', '#').replace('Right', 'Left').replace('#', 'Right')): w for n, w in W[j].items()}

# right leg copies the left, mirrored
left = [i for i in range(len(co)) if co[i].x > cx * 100 and co[i].z < 70]
kd = kdtree.KDTree(len(left))
for i in left: kd.insert(co[i], i)
kd.balance()
swap = lambda n: n.replace('Left', '#').replace('Right', 'Left').replace('#', 'Right')
for i in range(len(co)):
    c = co[i]
    if c.x < cx * 100 and c.z < 52 and (who not in DRAWN or c.z < 44 * K and c.x > -25 * K):
        _, j, dist = kd.find(Vector((2 * cx * 100 - c.x, c.y, c.z)))
        if dist < 6: W[i] = {swap(n): w for n, w in W[j].items()}

for g in mesh.vertex_groups: g.remove(range(len(co)))
for i, w in enumerate(W):
    w = dict(sorted(((n, x) for n, x in w.items() if x > 0.02), key=lambda t: -t[1])[:4]); s = sum(w.values()) or 1
    if not w: w, s = {'Spine': 1.0}, 1.0
    for n, x in w.items(): mesh.vertex_groups[n].add([i], x / s, 'REPLACE')
if kill:
    import bmesh
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.verts[i] for i in kill], context='VERTS'); bm.to_mesh(me); bm.free()
mesh.parent = arm
if not any(m.type == 'ARMATURE' for m in mesh.modifiers): mesh.modifiers.new('Armature', 'ARMATURE')
next(m for m in mesh.modifiers if m.type == 'ARMATURE').object = arm
mesh.name = who.capitalize(); arm.name = 'Rig'
mat = me.materials[0]; mat.name = who
p = next((n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
if p: p.inputs['Roughness'].default_value = 0.85; p.inputs['Metallic'].default_value = 0.0

# --- clips ---------------------------------------------------------------------------
bones = [b for b in arm.data.bones]
rest = {b.name: b.matrix_local.to_quaternion() for b in bones}
ident = Quaternion()
hip_h = arm.data.bones['Hips'].head_local.z


def bake(name, frames, loop):
    act = bpy.data.actions.new(name); arm.animation_data_create(); arm.animation_data.action = act
    prev = {}
    for f, (d, h) in enumerate(frames):
        for b in bones:
            if b.name.startswith(('Pony', 'Scarf', 'Backpack', 'Ear', 'Tail')): continue
            pose = d.get(b.name, ident) @ rest[b.name]
            if b.parent: pp = d.get(b.parent.name, ident) @ rest[b.parent.name]; q = (rest[b.parent.name].inverted() @ rest[b.name]).inverted() @ pp.inverted() @ pose
            else: q = rest[b.name].inverted() @ pose
            if b.name in prev and prev[b.name].dot(q) < 0: q.negate()
            prev[b.name] = q; pb = arm.pose.bones[b.name]; pb.rotation_mode = 'QUATERNION'
            pb.rotation_quaternion = q; pb.keyframe_insert('rotation_quaternion', frame=f)
        pb = arm.pose.bones['Hips']; pb.location = rest['Hips'].inverted() @ (Vector(h) * hip_h); pb.keyframe_insert('location', frame=f)
    act.use_fake_user = True
    print("BAKED", name, len(frames))


def in_place(frames, close):
    n = len(frames) - 1; a, b = frames[0][1], frames[-1][1]
    res = [(d, Vector((h.x - a.x - (b.x - a.x) * i / n, h.y - a.y - (b.y - a.y) * i / n, h.z))) for i, (d, h) in enumerate(frames)]
    if close:  # blend the tail into the first frame so the loop has no pop
        k = min(5, n // 3)
        for j in range(k + 1):
            i = n - k + j; t = j / k; d, h = res[i]; d0, h0 = res[0]
            res[i] = ({m: d[m].slerp(d0[m], t) for m in d}, h.lerp(h0, t))
    return res


parents = {b.name: b.parent.name if b.parent else None for b in bones}
order = [b.name for b in bones]
def pose(rot, hips=(0, 0, 0)):
    """rot: bone -> (x, y, z) degrees around the character's own axes, on top of its parent.
    x negative swings a hanging limb forward. The character faces -Y, +X is its left."""
    d = {}
    for n in order:
        x, y, z = rot.get(n, (0, 0, 0))
        q = Quaternion((0, 0, 1), math.radians(z)) @ Quaternion((0, 1, 0), math.radians(y)) @ Quaternion((1, 0, 0), math.radians(x))
        d[n] = d.get(parents[n], ident) @ q if parents[n] else q
    return (d, Vector(hips))


def tween(keys):
    res = []
    for (f0, p0), (f1, p1) in zip(keys, keys[1:]):
        for f in range(f0, f1):
            t = (f - f0) / (f1 - f0); t = t * t * (3 - 2 * t)
            res.append(({n: p0[0][n].slerp(p1[0][n], t) for n in p0[0]}, p0[1].lerp(p1[1], t)))
    res.append(keys[-1][1]); return res


def both(bone, x, y, z): return {'Left' + bone: (x, y, z), 'Right' + bone: (x, -y, -z)}


bake('idle', in_place(clips['idle'], True), True)
bake('walk', in_place(clips['walk'], True), True)
bake('run', in_place(clips['run'], True), True)
bake('wave', in_place(clips['wave'], False)[:100], False)
bake('cheer', in_place(clips['cheer'], False)[:150], False)

crouch = pose({**both('UpLeg', -48, 0, 0), **both('Leg', 82, 0, 0), **both('Foot', -34, 0, 0), 'Spine02': (16, 0, 0), 'Head': (-12, 0, 0), **both('Arm', 38, 0, 0)}, (0, 0, -0.2))
up = pose({'LeftUpLeg': (-58, 0, 0), 'LeftLeg': (78, 0, 0), 'RightUpLeg': (14, 0, 0), 'RightLeg': (32, 0, 0), **both('Foot', 28, 0, 0), 'Spine02': (-7, 0, 0), 'Head': (-10, 0, 0), **both('Arm', -62, -38, 0), **both('ForeArm', -28, 0, 0)}, (0, 0, 0.03))
up2 = pose({'LeftUpLeg': (-64, 0, 0), 'LeftLeg': (88, 0, 0), 'RightUpLeg': (-12, 0, 0), 'RightLeg': (50, 0, 0), **both('Foot', 22, 0, 0), 'Spine02': (4, 0, 0), 'Head': (-2, 0, 0), **both('Arm', -46, -48, 0), **both('ForeArm', -24, 0, 0)}, (0, 0, 0.03))
bake('jump', tween([(0, crouch), (3, up), (12, up2)]), False)
fa = pose({'LeftUpLeg': (-34, 0, 0), 'LeftLeg': (44, 0, 0), 'RightUpLeg': (-6, 0, 0), 'RightLeg': (30, 0, 0), **both('Foot', 18, 0, 0), 'Spine02': (9, 0, 0), 'Head': (8, 0, 0), **both('Arm', -18, -92, 0), **both('ForeArm', 0, -18, 0)})
fb = pose({'LeftUpLeg': (-26, 0, 0), 'LeftLeg': (38, 0, 0), 'RightUpLeg': (-14, 0, 0), 'RightLeg': (38, 0, 0), **both('Foot', 18, 0, 0), 'Spine02': (9, 0, 0), 'Head': (8, 0, 0), **both('Arm', -10, -110, 0), **both('ForeArm', 0, -26, 0)})
bake('fall', tween([(0, fa), (5, fb), (10, fa)]), True)
bake('land', tween([(0, crouch), (2, crouch), (8, pose({}))]), False)

lever_legs = {'LeftUpLeg': (-40, 0, 0), 'LeftLeg': (42, 0, 0), 'LeftFoot': (-4, 0, 0), 'RightUpLeg': (24, 0, 0), 'RightLeg': (16, 0, 0), 'RightFoot': (-34, 0, 0)}
la = pose({**lever_legs, 'Spine02': (12, 0, 0), 'Spine': (6, 0, 0), 'Head': (-14, 0, 0), **both('Arm', -72, 24, 0), **both('ForeArm', -16, 14, 0)}, (0, 0, -0.07))
lb = pose({**lever_legs, 'Spine02': (5, 0, 0), 'Spine': (3, 0, 0), 'Head': (-8, 3, 0), **both('Arm', -66, 24, 0), **both('ForeArm', -26, 14, 0)}, (0, 0.035, -0.09))
bake('hold', tween([(0, la), (14, lb), (28, la)]), True)

carry = {**both('Arm', -58, 26, 0), **both('ForeArm', -34, 20, 0)}
ca = pose({**carry, 'Spine02': (-7, 0, 0), 'Head': (4, 0, 0)}); cb = pose({**carry, 'Spine02': (-9, 0, 0), 'Head': (5, 0, 0)}, (0, 0, -0.012))
bake('carry_idle', tween([(0, ca), (18, cb), (36, ca)]), True)
arms = ('Shoulder', 'Arm', 'ForeArm', 'Hand'); lower = ('UpLeg', 'Leg', 'Foot', 'ToeBase')
walkc = []
for i, (d, h) in enumerate(in_place(clips['walk'], True)):
    e = dict(ca[0]); 
    for n in order:
        if n == 'Hips' or n.endswith(lower): e[n] = d.get(n, ident)
    walkc.append((e, h))
bake('carry_walk', walkc, True)

# --- climbing and gear: limbs are aimed by direction (+x its left, -y forward, +z up) -------------
heads = {b.name: b.head_local.copy() for b in bones}
NEXT = {'Arm': 'ForeArm', 'ForeArm': 'Hand', 'UpLeg': 'Leg', 'Leg': 'Foot'}
def reach(limbs, rot=None, hips=(0, 0, 0), hands=None):
    """limbs: bone -> direction it should point. hands: bone -> (along the hand, where the gear's top points)."""
    rot, hands, d = rot or {}, hands or {}, {}
    for n in order:
        base = d.get(parents[n], ident)
        side = 'Left' if n.startswith('Left') else 'Right'
        if n in hands:
            y, z = Vector(hands[n][0]).normalized(), Vector(hands[n][1]); z = (z - y * z.dot(y)).normalized(); x = y.cross(z)
            m = Matrix((x, y, z)).transposed(); d[n] = m.to_quaternion() @ rest[n].inverted()
        elif n in limbs:
            r = (heads[side + NEXT[n[len(side):]]] - heads[n]).normalized()
            d[n] = (base @ r).rotation_difference(Vector(limbs[n]).normalized()) @ base
        else:
            x, y, z = rot.get(n, (0, 0, 0))
            d[n] = base @ (Quaternion((0, 0, 1), math.radians(z)) @ Quaternion((0, 1, 0), math.radians(y)) @ Quaternion((1, 0, 0), math.radians(x)))
    return (d, Vector(hips))


def pair(bone, x, y, z): return {'Left' + bone: (x, y, z), 'Right' + bone: (-x, y, z)}
def but(a, **k): return {**a, **k}


legs = {**pair('UpLeg', .62, -.62, -.50), **pair('Leg', .10, .42, -.90)}
grip = {**pair('Arm', .72, -.50, .48), **pair('ForeArm', .12, -.42, .90)}
back = {'Spine02': (-4, 0, 0), 'Head': (-14, 0, 0)}
hang = reach({**legs, **grip}, back)
hang2 = reach({**legs, **pair('Arm', .70, -.52, .52), **pair('ForeArm', .10, -.45, .89)}, {'Spine02': (-1, 0, 0), 'Head': (-10, 4, 0)}, (0, .02, -.035))
bake('hang', tween([(0, hang), (20, hang2), (40, hang)]), True)
for side, far, s in (('l', 'Left', 1), ('r', 'Right', -1)):
    near = 'Right' if far == 'Left' else 'Left'
    stretch = reach({**legs, far + 'Arm': (s * .50, -.38, .80), far + 'ForeArm': (s * .02, -.30, .95), near + 'Arm': (-s * .80, -.52, .02), near + 'ForeArm': (-s * .12, -.62, .78), near + 'UpLeg': (-s * .66, -.72, -.10), near + 'Leg': (-s * .05, .30, -.95), far + 'UpLeg': (s * .32, -.25, -.90), far + 'Leg': (s * .05, .35, -.93)}, {'Spine02': (0, -s * 9, s * 6), 'Head': (-16, s * 5, 0)}, (0, 0, .04))
    bake('climb_' + side, tween([(0, hang), (3, stretch), (7, hang)]), False)
over1 = reach({**legs, **pair('Arm', .62, -.70, .05), **pair('ForeArm', -.05, -.92, .10)}, {'Spine02': (16, 0, 0), 'Head': (-14, 0, 0)}, (0, 0, -.10))
over2 = reach({'LeftUpLeg': (.35, -.92, -.10), 'LeftLeg': (.05, .15, -.98), 'RightUpLeg': (-.25, .15, -.95), 'RightLeg': (-.05, .45, -.88), **pair('Arm', .55, -.35, -.75), **pair('ForeArm', .10, -.45, -.88)}, {'Spine02': (24, 0, 0), 'Head': (-12, 0, 0)}, (0, 0, -.06))
bake('mantle', tween([(0, hang), (4, over1), (8, over2), (13, pose({}))]), False)
pull = reach({'RightArm': (-.30, -.30, .90), 'RightForeArm': (.02, -.12, .99), 'LeftArm': (.80, .15, -.35), 'LeftForeArm': (.55, -.30, -.70), 'LeftUpLeg': (.35, -.30, -.88), 'LeftLeg': (.10, .55, -.82), 'RightUpLeg': (-.20, .20, -.95), 'RightLeg': (-.10, .50, -.85)}, {'Spine02': (-8, 6, 0), 'Head': (-14, 0, 0)}, (0, 0, .02))
pull2 = reach({'RightArm': (-.26, -.34, .90), 'RightForeArm': (.04, -.10, .99), 'LeftArm': (.85, -.05, -.10), 'LeftForeArm': (.60, -.35, -.50), 'LeftUpLeg': (.25, .05, -.96), 'LeftLeg': (.08, .60, -.78), 'RightUpLeg': (-.32, -.30, -.88), 'RightLeg': (-.10, .45, -.88)}, {'Spine02': (-6, -5, 0), 'Head': (-12, 0, 0)}, (0, 0, .02))
bake('pulled', tween([(0, pull), (6, pull2), (12, pull)]), True)

UP, FWD = (0, 0, 1), (0, -1, 0)
def tool(kind, wall):
    """Poses for the right hand's work. On the wall the left hand holds on."""
    low = {**legs, 'LeftArm': grip['LeftArm'], 'LeftForeArm': grip['LeftForeArm']} if wall else {'LeftUpLeg': (.30, -.45, -.85), 'LeftLeg': (.05, .20, -.98), 'RightUpLeg': (-.35, .30, -.88), 'RightLeg': (-.05, .35, -.93), 'LeftArm': (.72, -.35, -.50), 'LeftForeArm': (.15, -.85, -.10)}
    h = (0, 0, 0) if wall else (0, 0, -.05)
    def p(armd, fore, hand, spine=(0, 0, 0), head=(-8, 0, 0), more=None):
        return reach({**low, 'RightArm': armd, 'RightForeArm': fore, **(more or {})}, {'Spine02': spine, 'Head': head}, h, {'RightHand': hand})
    if kind == 'swing':
        a = p((-.55, .20, .80), (-.05, .55, .84), ((0, .55, .84), (0, .84, -.55)), (-10, 0, -14)); b = p((-.55, -.75, .30), (.10, -.95, .10), ((.10, -.98, -.10), (.05, -.30, .95)), (10, 0, 16)); c = p((-.45, -.75, -.30), (.15, -.90, -.35), ((.15, -.80, -.55), (0, -.90, .45)), (18, 0, 20))
        return [(0, a), (4, a), (7, b), (9, c), (13, c), (20, hang if wall else pose({}))]
    if kind == 'shoot': # bow in the left hand, the right one draws
        far = {'LeftArm': (.55, -.72, .42), 'LeftForeArm': (.25, -.85, .45)}
        a = reach({**low, **far, 'RightArm': (-.55, -.75, .30), 'RightForeArm': (.35, -.85, .35)}, {'Spine02': (-2, 0, 0), 'Head': (-12, 0, 0)}, h, {'LeftHand': ((.15, -.85, .45), (0, .45, .85))}); b = reach({**low, **far, 'RightArm': (-.88, -.05, .40), 'RightForeArm': (.35, -.75, .42)}, {'Spine02': (-6, 0, -16), 'Head': (-12, 0, 12)}, h, {'LeftHand': ((.15, -.85, .45), (0, .45, .85))}); c = reach({**low, **far, 'RightArm': (-.92, .25, .28), 'RightForeArm': (-.55, .55, .55)}, {'Spine02': (-6, 0, -18), 'Head': (-12, 0, 12)}, h, {'LeftHand': ((.15, -.85, .45), (0, .45, .85))})
        return [(0, a), (6, b), (10, b), (11, c), (17, c), (23, hang if wall else pose({}))]
    if kind == 'cast':
        a = p((-.65, -.45, -.10), (-.05, -.85, .40), ((0, -.95, .20), UP)); b = p((-.50, -.30, .80), (.02, -.45, .88), (FWD, UP), (-8, 0, -8), (-18, 0, 0)); c = p((-.45, -.62, .62), (.02, -.80, .58), ((0, -.98, .10), (0, -.35, .92)), (8, 0, 8), (-12, 0, 0))
        return [(0, a), (5, b), (9, b), (12, c), (18, c), (24, hang if wall else pose({}))]
    if kind == 'throw':
        a = p((-.70, .30, .55), (-.20, .55, .75), ((0, .5, .85), (0, .85, -.5)), (-8, 0, -18)); b = p((-.45, -.70, .50), (.02, -.80, .60), ((0, -.80, .60), (0, .60, .80)), (6, 0, 14), (-14, 0, 0))
        return [(0, a), (4, a), (7, b), (17, b), (23, hang if wall else pose({}))]
    a = p((-.42, -.28, .86), (.22, -.20, .95), ((0, -.10, .99), (0, .99, .10)), (-4, 0, 0), (-10, 0, 0)); b = p((-.42, -.30, .84), (.24, -.22, .94), ((0, -.14, .99), (0, .99, .14)), (0, 0, 0), (-8, 0, 0))
    if kind == 'raise': a = p((-.60, -.42, .66), (-.05, -.45, .89), (FWD, UP), (-4, 0, 0), (-10, 0, 0)); b = p((-.60, -.44, .64), (-.03, -.47, .88), (FWD, UP), (-1, 0, 0), (-8, 0, 0))
    return [(0, a), (14, b), (28, a)]


for kind in ('swing', 'shoot', 'cast', 'throw', 'guard', 'raise'):
    for wall in (False, True): bake(('wall_' if wall else '') + kind, tween(tool(kind, wall)), kind in ('guard', 'raise'))

arm.animation_data.action = None
for pb in arm.pose.bones: pb.matrix_basis.identity()
bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); mesh.select_set(True)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_optimize_animation_size=True, export_yup=True, export_image_format='AUTO')
print("DONE", who, len(me.vertices), len(me.polygons))
bpy.ops.wm.save_as_mainfile(filepath=out.replace('.glb', '.blend'))
