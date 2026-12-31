class_name Terrain
extends Node3D
## A map of 1 m columns turned into meshes, box colliders and a water plane.
## The faces are painted by shaders/terrain.gdshaderinc with the tiles of tools/make_blocks.py.

const GRASS := Color(0.59, 0.72, 0.20)
const STONE := Color(0.55, 0.50, 0.60)
const DARK := Color(0.42, 0.38, 0.49)
const PATH := Color(0.86, 0.77, 0.71)
const WOOD := Color(0.58, 0.34, 0.20)
const SAND := Color(0.95, 0.83, 0.58)
const FLOOR_Y := -2
const CHUNK := 24 ## the ground is cut into pieces of so many metres, so the camera only draws what it sees

const CLIFF := [STONE, Color(0.60, 0.47, 0.49), "wall"]
## What each kind looks like: colour, second colour, painted material (Vox.LAYER).
## top; side: the first block below the edge; deep: everything under that, else like side.
## hang: a soft cover that hangs so far over the edge, in metres. rank: which one grows over which.
const LOOK := {
	"grass": {"top": [GRASS, Color(0.75, 0.80, 0.26), "grass"], "side": CLIFF, "hang": 0.72, "rank": 5},
	"path": {"top": [PATH, Color(0.80, 0.66, 0.62), "slabs"], "side": [Color(0.70, 0.62, 0.64), Color(0.66, 0.54, 0.56), "wall"], "deep": CLIFF},
	"stone": {"top": [Color(0.62, 0.58, 0.67), Color(0.58, 0.51, 0.60), "flags"], "side": CLIFF},
	"dark": {"top": [DARK, Color(0.46, 0.36, 0.44), "flags"], "side": [DARK, Color(0.46, 0.36, 0.44), "wall"]},
	"moss": {"top": [Color(0.20, 0.50, 0.38), Color(0.30, 0.66, 0.50), "moss"], "side": [Color(0.36, 0.29, 0.44), Color(0.42, 0.30, 0.46), "rock"], "hang": 0.80, "rank": 4},
	"slate": {"top": [Color(0.47, 0.45, 0.60), Color(0.42, 0.40, 0.58), "flags"], "side": [Color(0.36, 0.33, 0.47), Color(0.40, 0.33, 0.48), "rock"]},
	"rock": {"top": [Color(0.37, 0.34, 0.48), Color(0.42, 0.33, 0.48), "rock"], "side": [Color(0.36, 0.33, 0.47), Color(0.41, 0.33, 0.47), "rock"]},
	"snow": {"top": [Color(0.93, 0.95, 1.0), Color(0.80, 0.87, 1.0), "snow"], "side": [Color(0.50, 0.54, 0.70), Color(0.48, 0.48, 0.66), "wall"], "hang": 0.52, "rank": 6},
	"ice": {"top": [Color(0.66, 0.80, 0.96), Color(0.92, 0.97, 1.0), "ice"], "side": [Color(0.55, 0.71, 0.91), Color(0.90, 0.97, 1.0), "ice"], "shine": 0.6},
	"wood": {"top": [WOOD, Color(0.46, 0.25, 0.14), "boards"], "side": [WOOD, Color(0.46, 0.25, 0.14), "boards"]},
	"sand": {"top": [SAND, Color(0.97, 0.75, 0.48), "sand"], "side": [Color(0.66, 0.58, 0.58), Color(0.68, 0.54, 0.50), "wall"], "deep": CLIFF, "hang": 0.36, "rank": 3},
	"frost": {"top": [Color(0.80, 0.90, 1.0), Color(0.96, 0.99, 1.0), "frost"], "side": [Color(0.66, 0.82, 0.98), Color(0.94, 0.98, 1.0), "ice"], "deep": [Color(0.46, 0.66, 0.88), Color(0.86, 0.95, 1.0), "ice"], "shine": 0.35},
	"brass": {"top": [Color(0.66, 0.53, 0.35), Color(0.48, 0.34, 0.22), "plates"], "side": [Color(0.72, 0.48, 0.22), Color(0.50, 0.30, 0.15), "plates"], "deep": [Color(0.33, 0.23, 0.19), Color(0.44, 0.25, 0.17), "iron"], "shine": 0.4},
	"plank": {"top": [Color(0.55, 0.38, 0.27), Color(0.42, 0.26, 0.17), "boards"], "side": [Color(0.48, 0.30, 0.19), Color(0.38, 0.21, 0.12), "boards"], "deep": [Color(0.33, 0.23, 0.19), Color(0.44, 0.25, 0.17), "iron"]},
	"iron": {"top": [Color(0.32, 0.26, 0.29), Color(0.42, 0.26, 0.20), "iron"], "side": [Color(0.34, 0.27, 0.29), Color(0.46, 0.27, 0.19), "iron"], "deep": [Color(0.27, 0.21, 0.22), Color(0.38, 0.22, 0.16), "iron"], "shine": 0.3},
	"bark": {"top": [Color(0.66, 0.49, 0.34), Color(0.55, 0.37, 0.24), "chips"], "side": [Color(0.46, 0.30, 0.20), Color(0.56, 0.36, 0.23), "bark"], "deep": [Color(0.42, 0.27, 0.19), Color(0.50, 0.32, 0.21), "bark"]},
	"leaf": {"top": [Color(0.38, 0.55, 0.21), Color(0.60, 0.69, 0.27), "leaf"], "side": [Color(0.42, 0.28, 0.19), Color(0.50, 0.33, 0.21), "bark"], "hang": 1.0, "rank": 5},
	"ruin": {"top": [Color(0.68, 0.67, 0.57), Color(0.46, 0.58, 0.28), "ruin"], "side": [Color(0.58, 0.58, 0.51), Color(0.40, 0.52, 0.26), "ruin"], "deep": [Color(0.46, 0.48, 0.46), Color(0.36, 0.46, 0.28), "ruin"]},
	"mossy": {"top": [Color(0.41, 0.62, 0.31), Color(0.60, 0.72, 0.34), "grass"], "side": [Color(0.46, 0.48, 0.46), Color(0.36, 0.46, 0.28), "ruin"], "hang": 0.78, "rank": 4},
	"crag": {"top": [Color(0.61, 0.54, 0.57), Color(0.56, 0.45, 0.50), "rock"], "side": [Color(0.54, 0.47, 0.51), Color(0.54, 0.41, 0.45), "rock"]}}
const TURN := {"grass": 2, "leaf": 2, "moss": 2, "snow": 2, "sand": 2, "boards": 3} ## how freely the tiles of a floor turn, else 1

const WATER := preload("res://shaders/water.gdshader")
const WATERFALL := preload("res://shaders/waterfall.gdshader")


## The noise that water is made of. Every water has it, also those that are built elsewhere.
static func _static_init() -> void:
	for f: Shader in [WATER, WATERFALL]:
		f.set_default_texture_parameter("waves", preload("res://assets/blocks/water.png"))


var cols := {} # Vector2i -> [height, kind]
var decks := {} ## Vector2i -> height, where something else than the ground carries, like a path over water
var shader: Shader = preload("res://shaders/terrain.gdshader") ## what paints the ground, to be changed before `build`
var water_y := -0.35
var min_safe := -99.0 ## lowest ground that counts as a respawn spot
var floating := false ## islands in the sky: undersides taper off
var bare: Array[Rect2] = [] ## stretches, seen from above, where nothing may stick out of the walls because a thing stands in front of them
var rng := RandomNumberGenerator.new()


func fill(x0: int, z0: int, x1: int, z1: int, h: int, kind := "grass") -> void:
	for x in range(x0, x1):
		for z in range(z0, z1):
			cols[Vector2i(x, z)] = [h, kind]


func put(x: int, z: int, h: int, kind := "grass") -> void:
	cols[Vector2i(x, z)] = [h, kind]


func clear(x0: int, z0: int, x1: int, z1: int) -> void:
	for x in range(x0, x1):
		for z in range(z0, z1):
			cols.erase(Vector2i(x, z))


func paint(x0: int, z0: int, x1: int, z1: int, kind: String) -> void:
	for x in range(x0, x1):
		for z in range(z0, z1):
			if cols.has(Vector2i(x, z)):
				cols[Vector2i(x, z)][1] = kind


func height(x: float, z: float) -> float:
	var c: Array = cols.get(Vector2i(floori(x), floori(z)), [])
	return float(c[0]) if c else float(decks.get(Vector2i(floori(x), floori(z)), FLOOR_Y))


func is_land(x: float, z: float) -> bool:
	return height(x, z) > water_y


## True when the ground is level around a point, so it is safe to respawn there.
func is_safe(p: Vector3, r := 0.8) -> bool:
	var h := height(p.x, p.z)
	if h < water_y or h < min_safe or absf(p.y - h) > 0.3:
		return false
	for o: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if height(p.x + o.x, p.z + o.y) < h - 0.5:
			return false
	return true


func build() -> void:
	_mesh()
	_collide()


# --- Looks -------------------------------------------------------------------------------------------

const NONE := -999 ## no column there
const LIP := Vector3i(7, 8, 9) ## floors on walls of these materials end in uneven slabs: wall, rock, ruin
const CUTS := [[0.5, 0.5], [0.625, 0.375], [0.375, 0.625], [0.5, 0.125, 0.375], [0.375, 0.125, 0.5], [0.375, 0.25, 0.375]] ## cubes on one metre of edge

var _plain: ShaderMaterial
var _holed: ShaderMaterial
var _ground: Array[MeshInstance3D] = []
var _h := PackedInt32Array() # all heights as one field with a margin, much faster than asking `cols`
var _k := PackedByteArray() # and the kinds, as places in `_looks`
var _w := 0 # width of the field
var _x0 := 0
var _z0 := 0
var _looks: Array = [] # [top, side, deep, how far it hangs, rank] of each kind
var _dice := RandomNumberGenerator.new() # only for looks


## One look in the form the shader wants it.
class Face:
	var col: Color
	var to: Variant = null # the colour it takes on three metres below `top`
	var top := 0.0
	var two := 0 # second colour and shine
	var layer := 0
	var turn := 0

	static func of(look: Array, shine: float, floor_: bool) -> Face:
		var f := Face.new()
		f.col = look[0]
		f.two = Color(look[1], shine).to_abgr32()
		f.layer = Vox.LAYER[look[2]]
		f.turn = Terrain.TURN.get(look[2], 1) if floor_ else {"boards": 3, "bark": 4}.get(look[2], 0)
		return f


## The vertices of one piece of the ground.
class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var k0 := PackedInt32Array()
	var k1 := PackedInt32Array()
	var k2 := PackedInt32Array()
	var k3 := PackedInt32Array()
	var ix := PackedInt32Array()
	var wall := 0 ## what comes now sticks out of a wall: 1 to 4 for the side it faces. From behind that wall you don't see it

	## a: the corner with the smallest coordinates, r and u from there to the right (x, or z on a side that faces x)
	## and up (y, or z on a floor). ao: light at the four corners. edge: bits of the sides (left, right, below, above)
	## where the block ends; grow: bits of the sides and corners where `over` grows in, `far` metres.
	func quad(a: Vector3, r: Vector3, u: Vector3, nr: Vector3, size: Vector2, f: Face, ao: Vector4, edge: int, over: Face = null, grow := 0, far := 0.0) -> void:
		var up := f.col
		var low := f.col
		if f.to: # it goes over into the colour of the depth
			up = up.lerp(f.to, clampf((f.top - a.y - size.y) * 0.3, 0.0, 1.0))
			low = low.lerp(f.to, clampf((f.top - a.y) * 0.3, 0.0, 1.0))
		var s := v.size()
		v.append(a)
		v.append(a + r)
		v.append(a + r + u)
		v.append(a + u)
		low.a = ao.x
		c.append(low)
		low.a = ao.y
		c.append(low)
		up.a = ao.z
		c.append(up)
		up.a = ao.w
		c.append(up)
		uv.append(Vector2.ZERO)
		uv.append(Vector2(size.x, 0.0))
		uv.append(size)
		uv.append(Vector2(0.0, size.y))
		var q0 := f.layer | wall << 5 | (31 if over == null else over.layer) << 8 | grow << 16 | (edge | f.turn << 4) << 24
		var q2 := 0 if over == null else Color(over.col, far).to_abgr32()
		var q3 := 0 if over == null else over.two
		for i in 4:
			n.append(nr)
			uv2.append(size)
			k0.append(q0)
			k1.append(f.two)
			k2.append(q2)
			k3.append(q3)
		var turned := nr.x < 0.0 or nr.z > 0.0
		if ao.x + ao.z > ao.y + ao.w: # the fold runs through the darker corners, then the shading looks round
			ix.append_array([s, s + 3, s + 1, s + 1, s + 3, s + 2] if turned else [s, s + 1, s + 3, s + 1, s + 2, s + 3])
		else:
			ix.append_array([s, s + 2, s + 1, s, s + 3, s + 2] if turned else [s, s + 1, s + 2, s, s + 2, s + 3])

	func done(mat: Material) -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_CUSTOM0] = k0.to_byte_array()
		arr[Mesh.ARRAY_CUSTOM1] = k1.to_byte_array()
		arr[Mesh.ARRAY_CUSTOM2] = k2.to_byte_array()
		arr[Mesh.ARRAY_CUSTOM3] = k3.to_byte_array()
		arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		var bytes := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT | Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT | Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, bytes)
		m.surface_set_material(0, mat)
		return m


func _mesh() -> void:
	if cols.is_empty():
		return
	for g in _ground: # built a second time
		g.queue_free()
	_ground.clear()
	_dice.seed = 11
	var place := {}
	_looks.clear()
	for kind: String in LOOK:
		var l: Dictionary = LOOK[kind]
		var shine: float = l.get("shine", 0.0)
		place[kind] = _looks.size()
		var deep: Array = l.get("deep", l.side)
		_looks.append([Face.of(l.top, shine, true), Face.of(l.side, shine, false), Face.of(deep, shine, false), l.get("hang", 0.0), l.get("rank", 0)])
		if deep[2] == l.side[2] and deep[0] != l.side[0]:
			_looks[-1][2] = _looks[-1][1]
			_looks[-1][1].to = deep[0]
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := -lo
	for key: Vector2i in cols:
		lo = lo.min(key)
		hi = hi.max(key)
	_x0 = lo.x - 3
	_z0 = lo.y - 3
	_w = hi.x - lo.x + 7
	_h.resize(_w * (hi.y - lo.y + 7))
	_h.fill(NONE)
	_k.resize(_h.size())
	var pieces := {}
	for key: Vector2i in cols:
		var i := (key.y - _z0) * _w + key.x - _x0
		var col: Array = cols[key]
		_h[i] = col[0]
		_k[i] = place.get(col[1], 0)
		var at := floori(float(key.x) / CHUNK)
		if not pieces.has(at):
			pieces[at] = []
		pieces[at].append(i)
	var near := _near_the_way()
	_plain = ShaderMaterial.new()
	_plain.shader = shader
	_plain.set_shader_parameter("blocks", Vox.BLOCKS)
	_plain.render_priority = 1 # first the things, then the ground, then the water: nothing is painted that you don't see
	_holed = Vox.twin(_plain)
	for at: int in pieces:
		var b := Buf.new()
		for i: int in pieces[at]:
			_column(b, i, near[i] > 0)
		var mi := MeshInstance3D.new()
		mi.name = "Ground" if _ground.is_empty() else "Ground%d" % _ground.size()
		mi.mesh = b.done(_plain)
		add_child(mi)
		_ground.append(mi)
	var dot := MeshInstance3D.new() # so the graphics card knows this shader before it is needed
	var tiny := Buf.new()
	tiny.quad(Vector3.ZERO, Vector3(0.01, 0, 0), Vector3(0, 0, 0.01), Vector3.UP, Vector2.ONE * 0.01, _looks[0][0], Vector4.ONE, 0)
	dot.mesh = tiny.done(_holed)
	dot.position = Vector3(0, FLOOR_Y - 1.0, 0)
	add_child(dot)


## Columns no further than two metres from a flat piece of floor: there the edges get real cubes.
func _near_the_way() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(_h.size())
	for z in range(2, _h.size() / _w - 2):
		for x in range(2, _w - 2):
			var i := z * _w + x
			var h := _h[i]
			if h == NONE or _h[i + 1] != h or _h[i - 1] != h or _h[i + _w] != h or _h[i - _w] != h or _h[i + _w + 1] != h or _h[i - _w - 1] != h or _h[i + _w - 1] != h or _h[i - _w + 1] != h:
				continue
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					out[i + dz * _w + dx] = 1
	return out


## Does something else stand in front of this metre of wall?
func _is_bare(at: Vector3, way: Vector3) -> bool:
	at += way * 0.5
	for r in bare:
		if r.has_point(Vector2(at.x, at.z)):
			return true
	return false


func _column(b: Buf, i: int, near: bool) -> void:
	var h := _h[i]
	var look: Array = _looks[_k[i]]
	var x := float(i % _w + _x0)
	var z := float(i / _w + _z0)
	# the eight neighbours: left, right, behind, in front, and the corners between them
	var at := PackedInt32Array([i - 1, i + 1, i - _w, i + _w, i - _w - 1, i - _w + 1, i + _w - 1, i + _w + 1])
	var nh := PackedInt32Array([_h[at[0]], _h[at[1]], _h[at[2]], _h[at[3]], _h[at[4]], _h[at[5]], _h[at[6]], _h[at[7]]])
	var hangs: bool = near and look[3] > 0.0
	# the top
	var l := 0.25 if nh[0] > h else 0.0
	var r := 0.25 if nh[1] > h else 0.0
	var u := 0.25 if nh[2] > h else 0.0
	var d := 0.25 if nh[3] > h else 0.0
	var ao := Vector4(1.0 - l - u - (0.25 if nh[4] > h else 0.0), 1.0 - r - u - (0.25 if nh[5] > h else 0.0), 1.0 - r - d - (0.25 if nh[7] > h else 0.0), 1.0 - l - d - (0.25 if nh[6] > h else 0.0))
	var edge := 0
	for k in 4:
		if nh[k] < h and not (hangs and k != 2):
			edge |= 1 << k
	var grow := 0
	var other := -1
	for k in 8: # does something softer grow in from beside it?
		if nh[k] == h and _k[at[k]] != _k[i] and (other < 0 or other == _k[at[k]]) and _looks[_k[at[k]]][4] > look[4]:
			other = _k[at[k]]
			grow |= 1 << k
	var top := Vector3(x, h, z)
	if other < 0:
		b.quad(top, Vector3.RIGHT, Vector3.BACK, Vector3.UP, Vector2.ONE, look[0], ao, edge)
	else:
		b.quad(top, Vector3.RIGHT, Vector3.BACK, Vector3.UP, Vector2.ONE, look[0], ao, edge, _looks[other][0], grow, 0.55 if look[4] == 0 else 0.35)
	if near:
		for k in 3: # not where the wall hides it
			var from := top + (Vector3.RIGHT if k == 1 else Vector3.ZERO)
			if nh[k] > h and not _is_bare(from, Vector3.BACK if k < 2 else Vector3.RIGHT):
				_foot(b, look, _looks[_k[at[k]]], from, [1, 0, 3][k])
	# the four sides
	(look[1] as Face).top = h
	var under := FLOOR_Y - (absi(int(x) * 7 + int(z) * 5) % 3 if floating else 0)
	for k in 4:
		var n := nh[k] if nh[k] != NONE else under
		if n >= h:
			continue
		var along := k < 2 # it faces left or right, so it runs along z
		var nr: Vector3 = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][k]
		var way := Vector3.BACK if along else Vector3.RIGHT
		var foot := Vector3(x + (1.0 if k == 1 else 0.0), 0, z + (1.0 if k == 3 else 0.0))
		# what stands at its two ends: in the same row, and one row in front of it
		var bl := nh[2] if along else nh[0]
		var br := nh[3] if along else nh[1]
		var fl := nh[5 if k == 1 else (6 if k == 3 else 4)]
		var fr := nh[5 if k == 2 else (6 if k == 0 else 7)]
		var y0 := n
		while y0 < h:
			var y1 := h
			var face: Face = look[1]
			if y0 < h - 1:
				face = look[2]
				y1 = h - 1 if y0 > n or n <= FLOOR_Y else y0 + 1
			var low := 0.45 if y0 == n and n > FLOOR_Y else 1.0
			var light := Vector4(low * (0.62 if fl > y0 else 1.0), low * (0.62 if fr > y0 else 1.0), 0.62 if fr > y1 else (0.8 if fr == y1 else 1.0), 0.62 if fl > y1 else (0.8 if fl == y1 else 1.0))
			var ends := (8 if y1 == h else 0) | (1 if bl <= y0 and fl <= y0 else 0) | (2 if br <= y0 and fr <= y0 else 0)
			if y1 == h and look[3] > 0.0:
				b.quad(foot + Vector3(0, y0, 0), way, Vector3(0, y1 - y0, 0), nr, Vector2(1, y1 - y0), face, light, ends, look[0], 8, look[3])
			else:
				b.quad(foot + Vector3(0, y0, 0), way, Vector3(0, y1 - y0, 0), nr, Vector2(1, y1 - y0), face, light, ends)
			y0 = y1
		if not near or k == 2 or _is_bare(foot, way):
			continue
		if hangs:
			_hanging(b, look, foot + Vector3(0, h, 0), k, h - n, bl < h, br < h)
		_stones(b, look, foot, k, n, h)


## A box on a side of the ground, without its back. at: the corner of its front with the smallest coordinates, on the
## wall; it stands out from there by `out`. low: light at its lower end.
func _box(b: Buf, at: Vector3, k: int, size: Vector2, out: float, f: Face, low := 0.7, below := false) -> void:
	var nr: Vector3 = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][k]
	var way := Vector3.BACK if k < 2 else Vector3.RIGHT
	var wide := way * size.x
	var high := Vector3(0, size.y, 0)
	var side := nr.abs() * out
	var a := at + (nr * out if k == 0 or k == 2 else Vector3.ZERO)
	var light := Vector4(low, low, 1, 1)
	b.wall = k + 1
	b.quad(at + nr * out, wide, high, nr, size, f, light, 15)
	b.quad(a, side, high, -way, Vector2(out, size.y), f, light, 8)
	b.quad(a + wide, side, high, way, Vector2(out, size.y), f, light, 8)
	if k > 1:
		b.quad(a + high, wide, side, Vector3.UP, Vector2(size.x, out), f, Vector4.ONE, 8)
	else:
		b.quad(a + high, side, wide, Vector3.UP, Vector2(out, size.x), f, Vector4.ONE, 1 if k == 0 else 2)
	if below:
		if k > 1:
			b.quad(a, wide, side, Vector3.DOWN, Vector2(size.x, out), f, Vector4.ONE * 0.4, 0)
		else:
			b.quad(a, side, wide, Vector3.DOWN, Vector2(out, size.x), f, Vector4.ONE * 0.4, 0)
	b.wall = 0


## Near the way a wall is not flat: here and there a stone sticks out of it, slabs end unevenly over the water, and
## icicles hang below the snow. foot: where this metre of wall begins, n and h: from which height to which.
func _stones(b: Buf, look: Array, foot: Vector3, k: int, n: int, h: int) -> void:
	var side: Face = look[1]
	var wet := k == 3 and side.col == DARK # waterfalls run down there
	var way := Vector3.BACK if k < 2 else Vector3.RIGHT
	if look[3] == 0.0 and h - n >= 1 and side.layer in [LIP.x, LIP.y, LIP.z]: # the uneven end of a floor
		var f := Face.new()
		f.two = side.two
		f.layer = Vox.LAYER.stone_
		var x := 0.0
		while x < 0.99:
			var w := minf([0.5, 0.75, 1.0][_dice.randi() % 3], 1.0 - x)
			f.col = (look[0] as Face).col.darkened(0.04 + _dice.randf() * 0.10)
			var high := _dice.randf_range(0.16, 0.30)
			var out := _dice.randf_range(0.03, 0.10)
			if not wet:
				_box(b, foot + way * (x + 0.01) + Vector3(0, h - high, 0), k, Vector2(w - 0.02, high), out, f, 0.75)
			x += w
	if look[3] > 0.0 and (look[0] as Face).layer == Vox.LAYER.snow: # icicles
		var f := Face.new()
		f.col = Color(0.80, 0.92, 1.0)
		f.two = Color(1.0, 1.0, 1.0, 0.6).to_abgr32()
		f.layer = Vox.LAYER.ice
		for i in _dice.randi() % 3:
			var long := minf(_dice.randf_range(0.18, 0.55), h - n - 0.5)
			var w := _dice.randf_range(0.06, 0.10)
			if long > 0.1 and not wet:
				_box(b, foot + way * _dice.randf_range(0.05, 0.85) + Vector3(0, h - 0.20 - long, 0), k, Vector2(w, long), w * 0.9, f, 1.0)
	if wet or not (side.layer == Vox.LAYER.wall or side.layer == Vox.LAYER.rock or side.layer == Vox.LAYER.ruin or side.layer == Vox.LAYER.bark):
		return
	for y in range(maxi(n, FLOOR_Y), mini(h - (1 if look[3] > 0.0 else 0), n + 4)):
		if _dice.randf() > 0.17:
			continue
		var f := Face.new()
		f.two = side.two
		f.col = side.col.lerp(Color(side.two & 255, side.two >> 8 & 255, side.two >> 16 & 255) / 255.0, _dice.randf() * 0.6).lightened(_dice.randf() * 0.06)
		var size := Vector2([0.5, 0.625, 0.75, 0.875][_dice.randi() % 4], [0.25, 0.375, 0.5, 0.625][_dice.randi() % 4])
		if side.layer == Vox.LAYER.bark:
			f.layer = side.layer
			f.turn = side.turn
			size = Vector2(0.25, _dice.randf_range(0.5, 0.95))
		else:
			f.layer = Vox.LAYER.stone_
		_box(b, foot + way * _dice.randf_range(0.02, 0.98 - size.x) + Vector3(0, y + _dice.randf_range(0.04, 0.96 - size.y), 0), k, size, _dice.randf_range(0.05, 0.12), f, 0.66)


## Where a wall meets the floor near the way: low clumps of grass, moss or snow, or some rubble on a floor of stone.
## at: where this metre of wall begins, k: the side to which the wall faces.
func _foot(b: Buf, look: Array, wall: Array, at: Vector3, k: int) -> void:
	var way := Vector3.BACK if k < 2 else Vector3.RIGHT
	var soft: bool = look[3] > 0.0
	if _dice.randf() > (0.72 if soft else 0.13):
		return
	var f := Face.new()
	f.two = (look[0] as Face).two
	f.layer = (look[0] as Face).layer
	f.turn = 2
	if not soft:
		var side: Face = wall[1]
		if not side.layer in [LIP.x, LIP.y, LIP.z]:
			return
		f.two = side.two
		f.layer = Vox.LAYER.stone_
		f.turn = 0
	var x := _dice.randf_range(0.0, 0.3)
	for i in 1 + _dice.randi() % 2:
		var size := Vector2(_dice.randf_range(0.28, 0.56), _dice.randf_range(0.09, 0.32)) if soft else Vector2(_dice.randf_range(0.14, 0.32), _dice.randf_range(0.08, 0.20))
		if x + size.x > 1.0:
			break
		f.col = ((look[0] if soft else wall[1]) as Face).col.darkened(_dice.randf() * 0.10)
		_box(b, at + way * x, k, size, _dice.randf_range(0.10, 0.26) if soft else _dice.randf_range(0.06, 0.12), f, 0.78) # feet come as near as 0.12
		x += size.x + _dice.randf_range(0.0, 0.12)


## Real cubes of grass, moss or snow that hang over one metre of an edge.
## at: where the edge begins, k: which side, room: how deep it goes down there, l and r: the edge ends here.
func _hanging(b: Buf, look: Array, at: Vector3, k: int, room: int, l: bool, r: bool) -> void:
	var soft: Face = look[0]
	var f := Face.new()
	f.two = soft.two
	f.layer = soft.layer
	f.turn = 2
	var nr: Vector3 = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][k]
	var way := Vector3.BACK if k < 2 else Vector3.RIGHT
	var cut: Array = CUTS[_dice.randi() % CUTS.size()]
	var x := 0.0
	var was := Vector2.ZERO # how far the last one stood out and hung down
	for q in cut.size():
		var low := minf(look[3] * _dice.randf_range(0.46, 1.0), room - 0.12)
		var out := _dice.randf_range(0.05, 0.15)
		if cut[q] < 0.2: # a notch
			low *= 0.55
			out *= 0.6
		var from := x - (out if q == 0 and l and k == 3 else 0.0) # round a corner
		x += cut[q]
		var to := x + (out if q == cut.size() - 1 and r and k == 3 else 0.0)
		f.col = soft.col.darkened(_dice.randf() * 0.10)
		var wide := way * (to - from)
		var deep := Vector3(0, low, 0)
		var a := at + way * from + (nr * out if k == 0 else Vector3.ZERO) # smallest coordinates of its top
		b.wall = k + 1
		b.quad(at + way * from + nr * out - deep, wide, deep, nr, Vector2(to - from, low), f, Vector4(0.62, 0.62, 1, 1), 15)
		b.wall = 0
		if k == 3:
			b.quad(a, wide, Vector3(0, 0, out), Vector3.UP, Vector2(to - from, out), f, Vector4.ONE, 8)
		else:
			b.quad(a, Vector3(out, 0, 0), wide, Vector3.UP, Vector2(out, to - from), f, Vector4.ONE, 1 if k == 0 else 2)
		# its two flanks, where they can be seen
		var side := Vector3(0, 0, out) if k == 3 else Vector3(out, 0, 0)
		b.wall = k + 1
		if was.x < out or was.y < low:
			b.quad(a - deep, side, deep, -way, Vector2(out, low), f, Vector4(0.6, 0.6, 0.9, 0.9), 8)
		b.quad(a - deep + wide, side, deep, way, Vector2(out, low), f, Vector4(0.6, 0.6, 0.9, 0.9), 8)
		b.wall = 0
		was = Vector2(out, low)


## The visible pieces of the ground. SeeThrough opens a window in them.
func grounds() -> Array[MeshInstance3D]: return _ground


## Merges equal-height columns into as few boxes as possible.
func _collide() -> void:
	var body := StaticBody3D.new()
	body.name = "GroundBody"
	add_child(body)
	var done := {}
	var keys := cols.keys()
	keys.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for key: Vector2i in keys:
		if done.has(key):
			continue
		var h: int = cols[key][0]
		var w := 1
		while _same(key + Vector2i(w, 0), h, done):
			w += 1
		var d := 1
		while true:
			var ok := true
			for i in w:
				if not _same(key + Vector2i(i, d), h, done):
					ok = false
					break
			if not ok:
				break
			d += 1
		for i in w:
			for j in d:
				done[key + Vector2i(i, j)] = true
		var shape := BoxShape3D.new()
		shape.size = Vector3(w, h - FLOOR_Y + 1, d)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = Vector3(key.x + w * 0.5, (h + FLOOR_Y - 1) * 0.5, key.y + d * 0.5)
		body.add_child(cs)


func _same(k: Vector2i, h: int, done: Dictionary) -> bool:
	return cols.has(k) and not done.has(k) and cols[k][0] == h


## The water, and a map of how close the next land is: 1 at the shore, 0 more than a metre away.
func add_water(rect: Rect2, flow := Vector3(0, 0, 0.6)) -> MeshInstance3D:
	const RES := 4
	var wide := roundi(rect.size.x * RES)
	var high := roundi(rect.size.y * RES)
	var map := PackedByteArray()
	map.resize(wide * high)
	var spots := {} # which neighbours are land -> the distances in this square metre
	for key: Vector2i in cols: # only round the land there is something to paint
		if cols[key][0] <= water_y:
			continue
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				spots[key + Vector2i(dx, dz)] = true
	var known := {}
	for at: Vector2i in spots:
		var px := roundi((at.x - rect.position.x) * RES)
		var pz := roundi((at.y - rect.position.y) * RES)
		if px <= -RES or pz <= -RES or px >= wide or pz >= high:
			continue
		var land := 0
		for i in 9:
			if float(cols.get(at + Vector2i(i % 3 - 1, i / 3 - 1), [FLOOR_Y])[0]) > water_y:
				land |= 1 << i
		if not known.has(land):
			var l := PackedByteArray()
			for y in RES:
				for x in RES:
					var near := 9.0
					for i in 9:
						if land & 1 << i:
							var q := Vector2((x + 0.5) / RES, (y + 0.5) / RES)
							var c := Vector2(i % 3 - 1, i / 3 - 1)
							near = minf(near, q.distance_to(q.clamp(c, c + Vector2.ONE)))
					l.append(roundi(255.0 * clampf(1.0 - near / 1.3, 0.0, 1.0)))
			known[land] = l
		var part: PackedByteArray = known[land]
		for y in RES:
			for x in RES:
				if px + x >= 0 and px + x < wide and pz + y >= 0 and pz + y < high:
					map[(pz + y) * wide + px + x] = part[y * RES + x]
	var img := Image.create_from_data(wide, high, false, Image.FORMAT_L8, map)
	var plane := PlaneMesh.new()
	plane.size = rect.size
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.render_priority = 2
	mat.set_shader_parameter("shore", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("area", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	mat.set_shader_parameter("flow", flow)
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(rect.get_center().x, water_y, rect.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
