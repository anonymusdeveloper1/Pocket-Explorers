"""Turns the one-piece storm eagle from Meshy into a model with a skeleton.
blender -b --factory-startup --python-exit-code 1 -P tools/build_boss.py -- tools/source_models/storm_eagle_raw.glb assets/bosses/storm_eagle.glb [work.blend]

 - one skin over 20 bones: Root, Chest, Neck, Head, Jaw, Crown, Tail1-2, and on each side Wing1-4, Leg, Foot
 - soft joints: the weights come from the place of a point, so wings and neck bend like one piece
 - extra cuts across wings, neck, body and tail, so they bend round instead of with a kink
 - splits the beak, so it can open
 - points the normals along the nearest axis, so the blocks look like real cubes
 - a smaller texture, and a second one for the lightning lines and the eyes
 - point colours for the shader: red = way from the middle to the tip of a wing, green = height
 - HEIGHT metres tall with the feet at zero; it looks along +Z in Godot
"""
import bpy, bmesh, sys
import numpy as np
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, out = args[0], args[1]
HEIGHT, SIZE = 3.6, 1024
MID_Y = -.062
SHOULDER = .109
WING = [.105, .195, .285, .375, .479] # the joints of a wing, and its tip
MOUTH = (.149, -.2075, -.139) # height of the split, back of the hook, front of the face

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ob = next(o for o in bpy.data.objects if o.type == 'MESH')
ob.data.transform(ob.matrix_world); ob.parent = None; ob.matrix_world.identity()
img = next(i for i in bpy.data.images if i.size[0] > 0)
W, H = img.size
full = np.empty(W * H * 4, np.float32); img.pixels.foreach_get(full); full = full.reshape(H, W, 4)


def shade(u, v): return full[int(v % 1 * (H - 1)), int(u % 1 * (W - 1)), :3]


bm = bmesh.new(); bm.from_mesh(ob.data); uv = bm.loops.layers.uv.active
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
print("RAW    %5d tris, %d open edges" % (len(bm.faces), sum(e.is_boundary for e in bm.edges)))
bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
for _ in range(20): # what is still open are cracks thinner than a hair: pinch them shut
    open_ = [e for e in bm.edges if e.is_boundary and e.calc_length() < .03]
    if not open_: break
    bmesh.ops.collapse(bm, edges=open_[:1], uvs=False)
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
print("CLOSED %5d tris, %d open edges" % (len(bm.faces), sum(e.is_boundary for e in bm.edges)))


def tone(f):
    q = sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
    return shade(q.x, q.y)


def golden(f): r, g, b = tone(f); return r > .6 and r - b > .25


def on_top(c): return abs(c.x) < .07 and -.13 < c.y < .02


gold = [f for f in bm.faces if f.calc_center_median().z > .17 and on_top(f.calc_center_median()) and tone(f)[0] > .75 and .45 < tone(f)[1] < .92 and tone(f)[2] < .45]
CROWN = float(np.percentile([v.co.z for f in gold for v in f.verts], 3))


def cut(co, no, where):
    faces = [f for f in bm.faces if where(f.calc_center_median()) or any(where(v.co) for v in f.verts)]
    geom = list({e for f in faces for e in f.edges} | {v for f in faces for v in f.verts}) + faces
    return bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no, dist=1e-6)


# --- more points where it bends -----------------------------------------------------------------
for s in (1, -1):
    for x in np.arange(.112, .470, .0225):
        cut((s * x, 0, 0), (1, 0, 0), lambda c: c.z > -.09 and c.x * s > .10)
for z in (-.10, -.07, -.04, -.01, .055, .075, .095, .115): cut((0, 0, z), (0, 0, 1), lambda c: abs(c.x) < .112 and c.y < .06)
for y in (.05, .08, .11, .14, .17): cut((0, y, 0), (0, 1, 0), lambda c: c.y > .03 and c.z < -.09)
for z in (-.15, -.176, -.225): cut((0, 0, z), (0, 0, 1), lambda c: c.z < -.11 and c.y < .05)
cut((0, 0, CROWN), (0, 0, 1), lambda c: c.z > .17 and on_top(c))

# --- the beak -----------------------------------------------------------------------------------
Z, HOOK, FACE = MOUTH
front = lambda c: c.y < -.125 and abs(c.x) < .04 and .10 < c.z < .19
cut((0, 0, Z), (0, 0, 1), front); cut((0, HOOK, 0), (0, 1, 0), front); cut((0, FACE, 0), (0, 1, 0), front)
part = bm.faces.layers.int.new("part"); uv = bm.loops.layers.uv.active # 1 the crown, 2 the lower beak, 3 yellow legs
for f in bm.faces:
    c = f.calc_center_median(); gold_ = golden(f)
    f[part] = 1 if c.z > CROWN and on_top(c) else 3 if c.z < -.17 and gold_ else 2 if HOOK < c.y < FACE + .004 and .10 < c.z < Z and abs(c.x) < .052 and gold_ else 0
near_eye = [(float(tone(f)[0] - tone(f)[1]), f) for f in bm.faces if .15 < f.calc_center_median().z < .185 and -.16 < f.calc_center_median().y < -.10 and abs(f.calc_center_median().x) < .08]
eye = max(near_eye, key=lambda q: q[0])[1].loops[0][uv].uv.copy() # the inside of the beak gets the colour of the eyes


def apart(k): # no shared points with the rest, so each keeps to its own bones
    bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if len({f[part] == k for f in e.link_faces}) == 2])


def hull(q): # the outline of flat points
    q = sorted(set(q)); h = []
    for run in (q, q[::-1]):
        s = []
        for u in run:
            while len(s) > 1 and (s[-1][0] - s[-2][0]) * (u[1] - s[-2][1]) - (s[-1][1] - s[-2][1]) * (u[0] - s[-2][0]) <= 0: s.pop()
            s.append(u)
        h += s[:-1]
    return h


bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[part] == 2], context='FACES') # the lower beak is built anew, so it is closed all round
front = lambda c: c.y < -.125 and abs(c.x) < .06 and .10 < c.z < .19
rim = [v.co.copy() for e in bm.edges if e.is_boundary and all(front(v.co) for v in e.verts) for v in e.verts]
dark = min((l[uv].uv.copy() for f in bm.faces if abs(f.calc_center_median().x) < .05 and -.06 < f.calc_center_median().z < 0 for l in f.loops[:1]), key=lambda q: float(shade(q.x, q.y).sum()))
yellow = sorted((l[uv].uv.copy() for f in bm.faces if front(f.calc_center_median()) and golden(f) for l in f.loops[:1]), key=lambda q: float(shade(q.x, q.y)[0] - shade(q.x, q.y)[2]))
yellow = yellow[int(len(yellow) * .7)]
r4 = lambda *q: tuple(round(float(u), 4) for u in q)
PLATES = [([(u, v_, Z) for u, v_ in hull([r4(c.x, c.y) for c in rim if c.z > Z - .001])], 0, eye, (0, 0, -1)), # the roof of the mouth
    ([(u, HOOK, v_) for u, v_ in hull([r4(c.x, c.z) for c in rim if c.y < HOOK + .001])], 0, yellow, (0, 1, 0)), # the back of the hook
    ([(u, FACE - .001, v_) for u, v_ in ((-.052, .112), (.052, .112), (.052, Z + .002), (-.052, Z + .002))], 0, dark, (0, -1, 0))] # a dark throat
for x_, y0, y1, z0 in ((.041, -.172, FACE - .003, .1205), (.0285, HOOK + .0015, -.172, .1255)): # the new lower beak, two blocks
    q = [(-x_, y0), (x_, y0), (x_, y1), (-x_, y1)]
    PLATES += [([(u, v_, Z - .0008) for u, v_ in q], 2, eye, (0, 0, 1)), ([(u, v_, z0) for u, v_ in q], 2, yellow, (0, 0, -1))]
    PLATES += [([(q[i][0], q[i][1], z0), (q[(i + 1) % 4][0], q[(i + 1) % 4][1], z0), (q[(i + 1) % 4][0], q[(i + 1) % 4][1], Z - .0008), (q[i][0], q[i][1], Z - .0008)], 2, yellow, (0, -1, 0) if i == 0 else (1, 0, 0) if i == 1 else (0, 1, 0) if i == 2 else (-1, 0, 0)) for i in range(4)]
print("BEAK   rebuilt with %d faces, colours %s %s %s" % (len(PLATES), shade(eye.x, eye.y).round(2), shade(dark.x, dark.y).round(2), shade(yellow.x, yellow.y).round(2)))
bmesh.ops.triangulate(bm, faces=bm.faces)
bmesh.ops.dissolve_degenerate(bm, dist=2e-5, edges=bm.edges)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
for pts, k, colour, way in PLATES: # the beak from inside, and a dark throat behind it
    f = bm.faces.new([bm.verts.new(q) for q in pts]); f[part] = k; f.normal_update()
    if f.normal.dot(Vector(way)) < 0: f.normal_flip()
    for l in f.loops: l[uv].uv = colour
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
apart(1); apart(3)
bm.verts.index_update(); bm.faces.index_update()
of = np.zeros(len(bm.verts), int)
for f in bm.faces:
    for v in f.verts: of[v.index] = f[part]
me = bpy.data.meshes.new("StormEagle"); bm.to_mesh(me); bm.free()

# --- who moves what ------------------------------------------------------------------------------
n = len(me.vertices); co = np.empty(n * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3).astype(float)
x, y, z = np.abs(co[:, 0]), co[:, 1], co[:, 2]; side = np.where(co[:, 0] > 0, "L", "R")


def ss(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


names = ["Root", "Chest", "Neck", "Head", "Jaw", "Crown", "Tail1", "Tail2"] + [b + s for s in "LR" for b in ("Wing1", "Wing2", "Wing3", "Wing4", "Leg", "Foot")]
w = {b: np.zeros(n) for b in names}; w["Root"] += 1


def over(bone, k): # this bone takes the share k away from all the others
    for b in names: w[b] *= 1 - k
    w[bone] += k


body = (of == 0)
wing = body & (z > -.085) & ((x > .1125) | (np.abs(y + .048) < .032) & (z < .088) & (z > -.064)) & (x > .096)
over("Chest", ss(-.105, .005, z) * (of != 3))
top = body & ~wing & (y < .05)
over("Neck", ss(.045, .085, z) * top)
over("Head", np.maximum(ss(.095, .130, z), ss(-.126, -.146, y) * ss(.085, .105, z)) * top)
over("Tail1", ss(.028, .075, y) * (body & ~wing & (z < -.085)))
over("Tail2", ss(.105, .165, y) * (body & ~wing & (z < -.085)))
for s in "LR":
    me_side = side == s
    k = ss(.098, .126, x) * (wing & me_side)
    over("Wing1" + s, k)
    for i in range(1, 4): over("Wing%d%s" % (i + 1, s), ss(WING[i] - .045, WING[i] + .045, x) * (wing & me_side) * (k > .99))
    over("Leg" + s, np.where(of == 3, 1.0, ss(-.120, -.185, z) * (y < .03) * (x > .03)) * me_side * ((of == 3) | body & ~wing))
    over("Foot" + s, ss(-.219, -.236, z) * (of == 3) * me_side)
over("Jaw", (of == 2) * 1.0)
over("Crown", (of == 1) * 1.0)
m = np.stack([w[b] for b in names]); m[m < .012] = 0
keep = np.argsort(-m, axis=0)[4:]; np.put_along_axis(m, keep, 0, axis=0); m /= m.sum(0)
print("SKIN   %d points, %.2f bones each, at most %d" % (n, (m > 0).sum() / n, (m > 0).sum(0).max()))

lo, hi = z.min(), z.max(); k = HEIGHT / (hi - lo); base = np.array([0, MID_Y, lo])
ax = np.stack([np.clip(x / .479, 0, 1), np.clip((z - lo) / (hi - lo), 0, 1), of / 3.0, np.ones(n)], 1)
col = me.color_attributes.new("flow", 'FLOAT_COLOR', 'POINT'); col.data.foreach_set("color", ax.astype(np.float32).ravel()); me.color_attributes.active_color = col
me.vertices.foreach_set("co", ((co - base) * k).astype(np.float32).ravel()); me.update()
ns = []
for p in me.polygons: # the nearest axis; a real slant stays one
    p.use_smooth = True
    a = np.array(p.normal); i = int(np.argmax(np.abs(a))); t = np.zeros(3); t[i] = np.sign(a[i])
    ns += [tuple(t if abs(a[i]) > .80 else a)] * len(p.loop_indices)
me.normals_split_custom_set(ns)

# --- pictures ------------------------------------------------------------------------------------
small = full.reshape(SIZE, H // SIZE, SIZE, W // SIZE, 4).mean(axis=(1, 3))
c = small[..., :3]; r, g, b_ = c[..., 0], c[..., 1], c[..., 2]
line = np.clip((np.minimum(g, b_) - r - .30) * 5, 0, 1) * (g > .62) # the cyan lines
eyes = np.clip((r - g - .35) * 6, 0, 1) * (r > .75) * (b_ < .35)
glow = np.ones_like(small); glow[..., 0] = line; glow[..., 1] = eyes; glow[..., 2] = 0 # the shader colours them


def image(name, px, data=False):
    i = bpy.data.images.new(name, SIZE, SIZE, is_data=data); i.pixels.foreach_set(px.astype(np.float32).ravel()); i.update(); i.pack(); return i


mat = bpy.data.materials.new("StormEagle"); nt = mat.node_tree
bs = next(q for q in nt.nodes if q.type == 'BSDF_PRINCIPLED')
for name, px, sock in (("eagle_color", small, "Base Color"), ("eagle_glow", glow, "Emission Color")):
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = image(name, px); nt.links.new(t.outputs['Color'], bs.inputs[sock])
bs.inputs['Emission Strength'].default_value = 1.0; bs.inputs['Roughness'].default_value = .85; bs.inputs['Metallic'].default_value = 0
me.materials.clear(); me.materials.append(mat)

# --- skeleton -----------------------------------------------------------------------------------
JOINT = {"Root": (0, -.055, -.100), "Chest": (0, -.058, -.045), "Neck": (0, -.052, .062), "Head": (0, -.060, .112), "Jaw": (0, -.140, .150), "Crown": (0, -.062, CROWN), "Tail1": (0, .035, -.130), "Tail2": (0, .130, -.195)}
OVER = {"Chest": "Root", "Neck": "Chest", "Head": "Neck", "Jaw": "Head", "Crown": "Head", "Tail1": "Root", "Tail2": "Tail1"}
for s, q in (("L", 1), ("R", -1)):
    for i, hz in enumerate((.045, .080, .118, .148)): # along the arm of the wing
        JOINT["Wing%d%s" % (i + 1, s)] = (q * WING[i], -.048, hz); OVER["Wing%d%s" % (i + 1, s)] = "Wing%d%s" % (i, s) if i else "Chest"
    JOINT["Leg" + s] = (q * .072, -.050, -.160); JOINT["Foot" + s] = (q * .072, -.050, -.230); OVER["Leg" + s] = "Root"; OVER["Foot" + s] = "Leg" + s
arm = bpy.data.armatures.new("Rig"); rig = bpy.data.objects.new("Rig", arm); bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
for b in names: # all bones point up and lie alike, so the game can turn them round the axes of the model
    e = arm.edit_bones.new(b); p = Vector((np.array(JOINT[b]) - base) * k); e.head = p; e.tail = p + Vector((0, 0, .25)); e.roll = 0
for b, p in OVER.items(): arm.edit_bones[b].parent = arm.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
eagle = bpy.data.objects.new("Eagle", me); bpy.context.scene.collection.objects.link(eagle); eagle.parent = rig
for i, b in enumerate(names):
    vg = eagle.vertex_groups.new(name=b)
    for j in np.nonzero(m[i])[0]: vg.add([int(j)], float(m[i, j]), 'REPLACE')
mod = eagle.modifiers.new("Rig", 'ARMATURE'); mod.object = rig
for o in list(bpy.data.objects):
    if o not in (rig, eagle): bpy.data.objects.remove(o, do_unlink=True)
bpy.context.view_layer.update(); bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True, export_yup=True, export_image_format='WEBP', export_image_quality=90, export_animations=False, export_skins=True, export_vertex_color='ACTIVE')
if len(args) > 2: bpy.ops.wm.save_as_mainfile(filepath=args[2])
print("DONE   %d tris, %d bones, scale %.2f, crown from %.3f" % (len(me.polygons), len(names), k, CROWN))
