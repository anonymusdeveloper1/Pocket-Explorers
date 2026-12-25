"""Turns the one-piece models from Meshy into bosses with a skeleton.
blender -b --factory-startup --python-exit-code 1 -P tools/build_bosses.py -- <folder with raw models> <name> [stress <folder for pictures>]

The result is assets/bosses/<name>.glb: one skin over at most 32 bones that all point up and lie alike, so the game can
turn them round the axes of the model. It stands with its feet at zero and looks along +Z in Godot. What is special about
a boss stands in tools/bosses/<name>.py, in the units of the raw model (it looks along -Y, its left side is +X):
  RAW, TURN, HEIGHT, MID   the raw file, degrees to turn it, height in metres, the point between its feet (x, y)
  JOINT, OVER              where each joint sits, and which bone it hangs on (nothing: Root)
  part(c, rgb)             number of a stiff piece that is cut loose, 0 for the soft rest; 1 is always the golden thing
  CUTS                     [(point, direction, where)] more points where it bends
  skin(q, over)            who moves what; q has x, y, z, ax = |x|, left, r, g, b and part of every point
  LINES, EYES              functions of (r, g, b) from 0 to 1: what glows, for the shader
  FILL                     [(middle, radii, colour above, colour below, height of the change)] a round body inside, where the skin has holes
  flow(q)                  the way the light runs, 0 at the heart to 1 at the tips
The storm eagle has its own, older tool: tools/build_boss.py.
"""
import bpy, bmesh, sys, os, math, importlib.util
import numpy as np
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
RAWS, NAME = args[0], args[1]
HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location(NAME, os.path.join(HERE, "bosses", NAME + ".py")); S = importlib.util.module_from_spec(spec)
SIZE = 1024


def ss(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def box(q, x0=-9, x1=9, y0=-9, y1=9, z0=-9, z1=9): return (q.x >= x0) & (q.x <= x1) & (q.y >= y0) & (q.y <= y1) & (q.z >= z0) & (q.z <= z1)


def along(q, a, b): # how far a point is along the way from a to b, 0 to 1, and its distance from that line
    a, b = np.array(a, float), np.array(b, float); d = b - a
    p = np.stack([q.x, q.y, q.z], 1) - a; t = np.clip(p @ d / (d @ d), 0, 1)
    return t, np.linalg.norm(p - t[:, None] * d, axis=1)


S.ss, S.box, S.along, S.np, S.math = ss, box, along, np, math
spec.loader.exec_module(S)
get = lambda k, d: getattr(S, k, d)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(RAWS, S.RAW, "raw.glb"))
ob = next(o for o in bpy.data.objects if o.type == 'MESH')
ob.data.transform(Matrix.Rotation(math.radians(get("TURN", 0)), 4, 'Z') @ ob.matrix_world); ob.parent = None; ob.matrix_world.identity()
img = next(i for i in bpy.data.images if i.size[0] > 0)
W, H = img.size
full = np.empty(W * H * 4, np.float32); img.pixels.foreach_get(full); full = full.reshape(H, W, 4)

bm = bmesh.new(); bm.from_mesh(ob.data); uv = bm.loops.layers.uv.active
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
raw_tris, raw_open = len(bm.faces), sum(e.is_boundary for e in bm.edges)
patches = {f.index for f in bm.faces}; bm.faces.index_update(); before = len(bm.faces)
bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
bm.faces.index_update(); bm.faces.ensure_lookup_table(); patches = [bm.faces[i] for i in range(before, len(bm.faces))]; new = set(patches)


def spot(f): return sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)


for f in patches: # a patch gets one even colour, the most usual one round it
    round_ = [g for e in f.edges for g in e.link_faces if g not in new]
    if not round_: continue
    tones = np.array([full[int(spot(g).y % 1 * (H - 1)), int(spot(g).x % 1 * (W - 1)), :3] for g in round_]); best = round_[int(np.argmin(np.abs(tones - np.median(tones, 0)).sum(1)))]
    to = spot(best)
    for l in f.loops: l[uv].uv = to
for _ in range(60): # what is still open are cracks thinner than a hair: pinch them shut
    open_ = [e for e in bm.edges if e.is_boundary and e.calc_length() < .03]
    if not open_: break
    bmesh.ops.collapse(bm, edges=open_[:1], uvs=False)
bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1.0), verts=bm.verts, edges=bm.edges, delimit={'UV', 'SEAM'}) # flat patches need no inner points
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
bmesh.ops.dissolve_degenerate(bm, dist=2e-5, edges=bm.edges)
print("RAW    %5d tris, %d open edges; now %d tris, %d open" % (raw_tris, raw_open, len(bm.faces), sum(e.is_boundary for e in bm.edges)))


def tone(f):
    q = sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
    return full[int(q.y % 1 * (H - 1)), int(q.x % 1 * (W - 1)), :3]


for co, no, where in get("CUTS", []):
    faces = [f for f in bm.faces if where(f.calc_center_median()) or any(where(v.co) for v in f.verts)]
    geom = list({e for f in faces for e in f.edges} | {v for f in faces for v in f.verts}) + faces
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no, dist=1e-6)
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])

part = bm.faces.layers.int.new("part"); uv = bm.loops.layers.uv.active
for f in bm.faces: f[part] = int(S.part(f.calc_center_median(), tone(f)))


def pixel(rgb): # a place on the picture with about this colour, in the middle of an even patch
    d = np.abs(full[::8, ::8, :3] - np.array(rgb)).sum(2); d = d + np.roll(d, 1, 0) + np.roll(d, -1, 0) + np.roll(d, 1, 1) + np.roll(d, -1, 1)
    i, j = np.unravel_index(np.argmin(d), d.shape); return Vector(((j * 8 + 4) / W, (i * 8 + 4) / H))


for mid, rad, above, below, level in get("FILL", []): # blocks inside, so nobody looks through a hole
    h, n = .03, [int(math.ceil(r / .03)) for r in rad]; inside = lambda i, j, k: ((i * h / rad[0]) ** 2 + (j * h / rad[1]) ** 2 + (k * h / rad[2]) ** 2) <= 1
    for i in range(-n[0], n[0] + 1):
        for j in range(-n[1], n[1] + 1):
            for k in range(-n[2], n[2] + 1):
                if not inside(i, j, k): continue
                for a in range(3):
                    for s in (1, -1):
                        o = [i, j, k]; o[a] += s
                        if inside(*o): continue
                        c = Vector((mid[0] + i * h, mid[1] + j * h, mid[2] + k * h)); u, w_ = Vector((0, 0, 0)), Vector((0, 0, 0)); u[(a + 1) % 3] = h / 2; w_[(a + 2) % 3] = h / 2; c[a] += s * h / 2
                        q = [c - u - w_, c + u - w_, c + u + w_, c - u + w_]
                        f = bm.faces.new([bm.verts.new(p) for p in (q if s > 0 else q[::-1])]); f[part] = 0
                        t = pixel(above if c.z > level else below)
                        for l in f.loops: l[uv].uv = t
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if len({f[part] for f in e.link_faces}) > 1]) # stiff pieces share no points with the rest
bm.verts.index_update(); bm.faces.index_update()


class Q: pass


n = len(bm.verts); q = Q(); q.part = np.zeros(n, int); rgb = np.zeros((n, 3)); cnt = np.zeros(n)
for f in bm.faces:
    t = tone(f)
    for v in f.verts: q.part[v.index] = f[part]; rgb[v.index] += t; cnt[v.index] += 1
rgb /= np.maximum(cnt, 1)[:, None]
piece = np.full(n, -1) # points that hang together
for v0 in bm.verts:
    if piece[v0.index] >= 0: continue
    todo = [v0]; piece[v0.index] = v0.index
    while todo:
        v = todo.pop()
        for e in v.link_edges:
            o = e.other_vert(v)
            if piece[o.index] < 0: piece[o.index] = v0.index; todo.append(o)
me = bpy.data.meshes.new(NAME); bm.to_mesh(me); bm.free()
co = np.empty(n * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3).astype(float)
q.x, q.y, q.z = co.T; q.ax = np.abs(q.x); q.left = q.x > 0; q.r, q.g, q.b = rgb.T; q.piece = piece


def whole(mask, share=.6): # the loose pieces that lie at least this much inside a mask, complete
    out = np.zeros(n, bool)
    for p in np.unique(piece[mask]):
        m_ = piece == p
        if mask[m_].mean() >= share: out |= m_
    return out


S.whole = whole; q.whole = whole
names = list(S.JOINT); assert names[0] == "Root" and len(names) <= 32, len(names)
w = {b: np.zeros(n) for b in names}; w["Root"] += 1


def over(bone, k): # this bone takes the share k away from all the others
    k = np.asarray(k, float) * np.ones(n)
    for b in names: w[b] *= 1 - k
    w[bone] += k


S.skin(q, over)
m = np.stack([w[b] for b in names]); m[m < .012] = 0
keep = np.argsort(-m, axis=0)[4:]; np.put_along_axis(m, keep, 0, axis=0); m /= m.sum(0)
print("SKIN   %d points, %.2f bones each; points per bone: %s" % (n, (m > 0).sum() / n, " ".join("%s %d" % (b, (m[i] > .5).sum()) for i, b in enumerate(names))))
empty = [b for i, b in enumerate(names) if (m[i] > .5).sum() < 8 and b not in ("Root", "Body") + tuple(get("BARE", ()))]
assert not empty, "bones that move nothing: %s" % empty

lo, hi = q.z.min(), q.z.max(); k = S.HEIGHT / (hi - lo); base = np.array([S.MID[0], S.MID[1], lo])
if hasattr(S, "flow"): way = np.clip(S.flow(q), 0, 1)
else: d = np.linalg.norm(co - np.array(S.JOINT["Root"]), axis=1); way = d / d.max()
ax = np.stack([way, (q.z - lo) / (hi - lo), np.where(q.part == 1, 1 / 3, np.where(q.part > 1, 2 / 3, 0)), np.ones(n)], 1)
col = me.color_attributes.new("flow", 'FLOAT_COLOR', 'POINT'); col.data.foreach_set("color", ax.astype(np.float32).ravel()); me.color_attributes.active_color = col
me.vertices.foreach_set("co", ((co - base) * k).astype(np.float32).ravel()); me.update()
ns = []
for p in me.polygons: # the nearest axis; a real slant stays one
    p.use_smooth = True
    a = np.array(p.normal); i = int(np.argmax(np.abs(a))); t = np.zeros(3); t[i] = np.sign(a[i])
    ns += [tuple(t if abs(a[i]) > get("SQUARE", .80) else a)] * len(p.loop_indices)
me.normals_split_custom_set(ns)

# --- pictures ------------------------------------------------------------------------------------
small = full.reshape(SIZE, H // SIZE, SIZE, W // SIZE, 4).mean(axis=(1, 3))
r, g, b_ = small[..., 0], small[..., 1], small[..., 2]
glow = np.ones_like(small); glow[..., 0] = np.clip(S.LINES(r, g, b_), 0, 1); glow[..., 1] = np.clip(get("EYES", lambda r, g, b: r * 0)(r, g, b_), 0, 1); glow[..., 2] = 0
print("GLOW   lines on %.1f %% of the picture, eyes on %.1f %%" % ((glow[..., 0] > .5).mean() * 100, (glow[..., 1] > .5).mean() * 100))


def image(name, px):
    i = bpy.data.images.new(name, SIZE, SIZE); i.pixels.foreach_set(px.astype(np.float32).ravel()); i.update(); i.pack(); return i


mat = bpy.data.materials.new(NAME); nt = mat.node_tree
bs = next(o for o in nt.nodes if o.type == 'BSDF_PRINCIPLED')
for name, px, sock in ((NAME + "_color", small, "Base Color"), (NAME + "_glow", glow, "Emission Color")):
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = image(name, px); nt.links.new(t.outputs['Color'], bs.inputs[sock])
bs.inputs['Emission Strength'].default_value = 1.0; bs.inputs['Roughness'].default_value = .85; bs.inputs['Metallic'].default_value = 0
me.materials.clear(); me.materials.append(mat)

# --- skeleton -----------------------------------------------------------------------------------
arm = bpy.data.armatures.new("Rig"); rig = bpy.data.objects.new("Rig", arm); bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
for b in names:
    e = arm.edit_bones.new(b); p = Vector((np.array(S.JOINT[b]) - base) * k); e.head = p; e.tail = p + Vector((0, 0, .25)); e.roll = 0
for b in names[1:]: arm.edit_bones[b].parent = arm.edit_bones[S.OVER.get(b, "Root")]
bpy.ops.object.mode_set(mode='OBJECT')
body = bpy.data.objects.new("Body", me); bpy.context.scene.collection.objects.link(body); body.parent = rig
for i, b in enumerate(names):
    vg = body.vertex_groups.new(name=b)
    for j in np.nonzero(m[i])[0]: vg.add([int(j)], float(m[i, j]), 'REPLACE')
mod = body.modifiers.new("Rig", 'ARMATURE'); mod.object = rig
for o in list(bpy.data.objects):
    if o not in (rig, body): bpy.data.objects.remove(o, do_unlink=True)
bpy.context.view_layer.update(); bpy.ops.object.select_all(action='SELECT')
out = os.path.join(HERE, "..", "assets", "bosses", NAME + ".glb")
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True, export_yup=True, export_image_format='WEBP', export_image_quality=88, export_animations=False, export_skins=True, export_vertex_color='ACTIVE')
size = np.array(body.dimensions)
print("DONE   %s: %d tris, %d bones, %.1f wide, %.1f long, %.1f tall, %.2f MB" % (NAME, len(me.polygons), len(names), size[0], size[1], size[2], os.path.getsize(out) / 1e6))

# --- does it tear? ---------------------------------------------------------------------------------
if len(args) > 3 and args[2] == "stress": # every bone is turned once; pictures, and how far edges are pulled
    edges = np.empty(len(me.edges) * 2, int); me.edges.foreach_get("vertices", edges); edges = edges.reshape(-1, 2)
    rest = np.empty(n * 3, np.float32); me.vertices.foreach_get("co", rest); rest = rest.reshape(-1, 3); long0 = np.linalg.norm(rest[edges[:, 0]] - rest[edges[:, 1]], axis=1)
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'TEXTURE'; sc.display.shading.show_backface_culling = False; sc.display.shading.background_type = 'VIEWPORT'; sc.display.shading.background_color = (.75, .79, .83)
    sc.render.resolution_x = sc.render.resolution_y = 300; sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = False
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(size) * 1.25; sc.collection.objects.link(cam); sc.camera = cam
    turns = get("TURNS", {}); bad = []
    for i, b in enumerate(names):
        pb = rig.pose.bones[b]; pb.rotation_mode = 'XYZ'
        v = Vector((-.62 if S.JOINT[b][0] - S.MID[0] < -.1 else .62, .72 if S.JOINT[b][1] - S.MID[1] > .22 else -.72, .42)).normalized(); cam.location = Vector((0, 0, size[2] * .48)) + v * 30; cam.rotation_euler = (-v).to_track_quat('-Z', 'Y').to_euler() # from the side where the joint is
        a = turns.get(b, (25, 0, 15)); pb.rotation_euler = (math.radians(a[0]), math.radians(a[2]), math.radians(a[1])) # the bone's Y is up
        bpy.context.view_layer.update()
        ev = body.evaluated_get(bpy.context.evaluated_depsgraph_get()).data; now = np.empty(n * 3, np.float32); ev.vertices.foreach_get("co", now); now = now.reshape(-1, 3)
        pull = (np.linalg.norm(now[edges[:, 0]] - now[edges[:, 1]], axis=1) - long0); j = int(np.argmax(pull)); at = rest[edges[j, 0]] / k + base
        if pull[j] > .30: bad.append("%s %.2f m at (%.2f %.2f %.2f)" % (b, pull[j], *at))
        sc.render.filepath = os.path.join(args[3], "%s_%02d_%s.png" % (NAME, i, b)); bpy.ops.render.render(write_still=True)
        pb.rotation_euler = (0, 0, 0)
    print("PULL   ", "; ".join(bad) if bad else "nothing is pulled more than 30 cm")
