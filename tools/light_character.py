"""Turns a heavy Meshy figure (over a million triangles) into a light one with a fresh texture.
blender -b --factory-startup -P tools/light_character.py -- <cobalt|violet> <heavy.glb> <out folder> [triangles]

Writes <who>_light.glb (figure with its colours), <who>_accent.png (white where the colour of the player's role goes)
and a .blend with both. The figure stands on z = 0, looks along -Y and has its final height.

 - the look comes from the heavy figure: its shape is thinned out, its normals and its colours are taken over
 - Cobalt: the white of the eyes came out grey and is made white again
 - the accent (Cobalt's yellow things, Violet's dark trim) loses its colour here. The game paints it: orange or coral
"""
import bpy, bmesh, sys, os, time
import numpy as np
from mathutils import Vector

who, heavy, out = sys.argv[sys.argv.index("--") + 1:][:3]
tris = int(sys.argv[sys.argv.index("--") + 4]) if len(sys.argv) > sys.argv.index("--") + 4 else 14000
HEIGHT = {"cobalt": 1.80, "violet": 1.74}[who] ## with cap, and with the ear that stands up
SIZE = 2048
t0 = time.time()


def say(*a): print("LIGHT", who, round(time.time() - t0, 1), *a, flush=True)


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=heavy)
hi = next(o for o in bpy.data.objects if o.type == 'MESH')
bpy.context.view_layer.objects.active = hi
hi.select_set(True)
mw = hi.matrix_world.copy(); hi.parent = None; hi.matrix_world = mw
for o in [o for o in bpy.data.objects if o != hi]: bpy.data.objects.remove(o)
me = hi.data
n = len(me.vertices)
co = np.empty(n * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
m = np.array(hi.matrix_world, np.float32); co = co @ m[:3, :3].T + m[:3, 3]
hi.matrix_world.identity()
k = HEIGHT / (co[:, 2].max() - co[:, 2].min())
co *= k; co[:, 2] -= co[:, 2].min(); co[:, 0] -= (co[:, 0].max() + co[:, 0].min()) / 2
feet = co[co[:, 2] < 0.10]; co[:, 1] -= (feet[:, 1].max() + feet[:, 1].min()) / 2 + 0.045 # the ankles stand over the middle
me.vertices.foreach_set("co", co.ravel()); me.update()
say("heavy", len(me.polygons), "size", co.min(0).round(3), co.max(0).round(3))

# --- what is what on the heavy figure: colours by corner, places by corner -------------------------------
img = next(i for i in bpy.data.images if i.size[0] > 500)
w, h = img.size
px = np.empty(w * h * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(h, w, 4)
nl = len(me.loops)
uv = np.empty(nl * 2, np.float32); me.uv_layers[0].uv.foreach_get("vector", uv); uv = uv.reshape(-1, 2)
vi = np.empty(nl, np.int32); me.loops.foreach_get("vertex_index", vi)
c = px[np.clip((uv[:, 1] % 1.0 * h).astype(int), 0, h - 1), np.clip((uv[:, 0] % 1.0 * w).astype(int), 0, w - 1), :3]
if img.colorspace_settings.name == 'sRGB' and img.is_float: c = np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(np.maximum(c, 1e-6), 1 / 2.4) - 0.055)
p = co[vi]
x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
mx, mn = c.max(1), c.min(1); d = np.maximum(mx - mn, 1e-5)
sat = d / np.maximum(mx, 1e-5)
r, g, b = c[:, 0], c[:, 1], c[:, 2]
hue = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6
u = HEIGHT / {"cobalt": 1.827, "violet": 2.169}[who] ## places below are those of the drawing in tools/concepts/explorers.py
if who == "cobalt":
    accent = (hue > 0.095) & (hue < 0.165) & (sat > 0.52) & (mx > 0.55) & (z < 1.12 * u)
    white = (z > 1.12 * u) & (z < 1.40 * u) & (y < -0.19 * u) & (sat < 0.22) & (mx > 0.30) & (mx < 0.92) & (x < 0.29 * u)
else:
    dark = (hue > 0.66) & (hue < 0.80) & (sat > 0.52) & (mx > 0.40) & (mx < 0.80)
    collar = (z > 0.93 * u) & (z < 1.045 * u) & (x < 0.34 * u)
    hem = (z > 0.518 * u) & (z < 0.615 * u) & (x < 0.31 * u)
    pocket = (z > 0.58 * u) & (z < 0.75 * u) & (x < 0.16 * u) & (y < 0)
    cuffs = (x > 0.46 * u) & (z > 0.50 * u) & (z < 0.74 * u)
    accent = dark & (collar | hem | pocket | cuffs | (z < 0.085 * u))
    white = np.zeros(nl, bool)
say("accent corners", int(accent.sum()), "eye white", int(white.sum()), "of", nl)
at = me.attributes.new("mark", 'FLOAT_COLOR', 'CORNER')
v = np.zeros((nl, 4), np.float32); v[:, 0] = accent; v[:, 1] = white; v[:, 3] = 1
at.data.foreach_set("color", v.ravel())
ref = float(np.percentile(mx[accent], 85)) if accent.any() else 1.0 # the lit side of the accent becomes white
say("accent brightness", round(ref, 3))

# --- thin it out ---------------------------------------------------------------------------------------------
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(me); bm.free()
lo = hi.copy(); lo.data = me.copy(); sc.collection.objects.link(lo); lo.name = who; lo.data.name = who
bpy.ops.object.select_all(action='DESELECT'); lo.select_set(True); bpy.context.view_layer.objects.active = lo
mod = lo.modifiers.new("d", 'DECIMATE'); mod.ratio = tris / len(lo.data.polygons)
bpy.ops.object.modifier_apply(modifier="d")
say("light", len(lo.data.polygons))
lo.data.attributes.remove(lo.data.attributes["mark"])
for q in lo.data.polygons: q.use_smooth = True
mod = lo.modifiers.new("n", 'DATA_TRANSFER'); mod.object = hi; mod.use_loop_data = True; mod.data_types_loops = {'CUSTOM_NORMAL'}; mod.loop_mapping = 'POLYINTERP_NEAREST'
bpy.ops.object.modifier_apply(modifier="n")

# --- fresh UVs ---------------------------------------------------------------------------------------------------
while lo.data.uv_layers: lo.data.uv_layers.remove(lo.data.uv_layers[0])
lo.data.uv_layers.new(name="UVMap")
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=np.radians(60), island_margin=0.0018, area_weight=0.3, correct_aspect=True, scale_to_bounds=False)
bpy.ops.object.mode_set(mode='OBJECT')
say("unwrapped")

# --- take the colours over ------------------------------------------------------------------------------------
src = hi.material_slots[0].material
nt = src.node_tree
tex = next(q for q in nt.nodes if q.type == 'TEX_IMAGE')
end = next(q for q in nt.nodes if q.type == 'OUTPUT_MATERIAL')
em = nt.nodes.new('ShaderNodeEmission'); nt.links.new(em.outputs[0], end.inputs['Surface'])
mark = nt.nodes.new('ShaderNodeAttribute'); mark.attribute_name = "mark"
sep = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(mark.outputs['Color'], sep.inputs[0])
# accent: only how light it is, as grey. In the light of the scene: (value / ref) ^ 2.2
hsv = nt.nodes.new('ShaderNodeSeparateColor'); hsv.mode = 'HSV'; nt.links.new(tex.outputs['Color'], hsv.inputs[0])
div = nt.nodes.new('ShaderNodeMath'); div.operation = 'DIVIDE'; div.use_clamp = True; nt.links.new(hsv.outputs[2], div.inputs[0]); div.inputs[1].default_value = ref ** 2.2
grey = nt.nodes.new('ShaderNodeCombineColor')
for i in range(3): nt.links.new(div.outputs[0], grey.inputs[i])
m1 = nt.nodes.new('ShaderNodeMix'); m1.data_type = 'RGBA'; nt.links.new(sep.outputs[0], m1.inputs['Factor']); nt.links.new(tex.outputs['Color'], m1.inputs[6]); nt.links.new(grey.outputs[0], m1.inputs[7])
m2 = nt.nodes.new('ShaderNodeMix'); m2.data_type = 'RGBA'; nt.links.new(sep.outputs[1], m2.inputs['Factor']); nt.links.new(m1.outputs[2], m2.inputs[6]); m2.inputs[7].default_value = (0.93, 0.90, 0.86, 1)
new = bpy.data.materials.new(who)
lo.data.materials.clear(); lo.data.materials.append(new)
pbr = next(q for q in new.node_tree.nodes if q.type == 'BSDF_PRINCIPLED'); pbr.inputs['Roughness'].default_value = 0.85; pbr.inputs['Metallic'].default_value = 0.0
sc.render.engine = 'CYCLES'; sc.cycles.samples = 4
try:
    pr = bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type = 'OPTIX'; pr.get_devices()
    for q in pr.devices: q.use = q.type == 'OPTIX'
    sc.cycles.device = 'GPU'
except Exception as e: say("CPU", e)
bk = sc.render.bake; bk.use_selected_to_active = True; bk.use_cage = False; bk.cage_extrusion = 0.012; bk.max_ray_distance = 0.03; bk.margin = 12
bpy.ops.object.select_all(action='DESELECT'); hi.select_set(True); lo.select_set(True); bpy.context.view_layer.objects.active = lo


def bake(name, size, colour, from_):
    im = bpy.data.images.new(name, size, size, alpha=False)
    im.colorspace_settings.name = 'sRGB' if colour else 'Non-Color'
    t = new.node_tree.nodes.new('ShaderNodeTexImage'); t.image = im; new.node_tree.nodes.active = t
    nt.links.new(from_, em.inputs[0])
    bpy.ops.object.bake(type='EMIT')
    im.filepath_raw = os.path.join(out, name + ".png"); im.file_format = 'PNG'; im.save()
    say("baked", name)
    return t


t = bake(who + "_colour", SIZE, True, m2.outputs[2])
a_ = bake(who + "_accent", SIZE // 2, False, sep.outputs[0])
new.node_tree.nodes.remove(a_)
new.node_tree.links.new(t.outputs['Color'], pbr.inputs['Base Color'])
hi.hide_render = True
bpy.ops.object.select_all(action='DESELECT'); lo.select_set(True); bpy.context.view_layer.objects.active = lo
bpy.ops.export_scene.gltf(filepath=os.path.join(out, who + "_light.glb"), export_format='GLB', use_selection=True, export_yup=True, export_image_format='AUTO', export_animations=False)
bpy.data.objects.remove(hi)
bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, who + "_light.blend"))
say("DONE")
