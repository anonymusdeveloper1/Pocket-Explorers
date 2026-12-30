class_name Vox
## Builds voxel meshes from lists of boxes: [centre, size, colour], and if you like after that: does it glow, what it is
## made of, how much light its lower end gets (0 to 1), and which sides nobody will ever see (bits of LEFT, RIGHT ...).
## The material is a name in LAYER, or wood, stone, metal, cloth or plain; without it the colour decides.
## shaders/voxel.gdshaderinc paints the boxes: grain, chips, worn edges that catch the light.

const BLOCKS := preload("res://assets/blocks/blocks.png") ## the painted faces, from tools/make_blocks.py
const LAYER := {"grass": 0, "leaf": 1, "moss": 2, "snow": 3, "sand": 4, "slabs": 5, "flags": 6, "wall": 7, "rock": 8, "ruin": 9, "ice": 10, "frost": 11, "boards": 12, "bark": 13, "chips": 14, "plates": 15, "iron": 16, "wood_": 17, "stone_": 18, "metal_": 19, "cloth_": 20, "leaf_": 21} ## in the order of LAYERS there

const FOLIAGE := preload("res://shaders/foliage.gdshader")
const SHARE := 1.25 ## so much light the weaker parts of a glowing colour get, see `shine`
const EVEN := 0.0009 ## every box is a hair larger than the one before it: two faces in the same plane would flicker
const BELOW := 16 ## the side of a box that lies on something; the others are 1 left, 2 right, 4 behind, 8 in front, 32 above

static var _made := {} # what `mesh` has built, as long as somebody uses it
static var _solid: ShaderMaterial
static var _glow: Dictionary = {}


static func solid() -> ShaderMaterial:
	if _solid == null:
		_solid = ShaderMaterial.new()
		_solid.shader = preload("res://shaders/voxel.gdshader")
		_solid.set_shader_parameter("blocks", BLOCKS)
	return _solid


## The same colours in a material that can become transparent.
static func veil() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.85
	m.metallic_specular = 0.25
	return m


## The same material with a window in it (shaders/see_through.gdshaderinc), or null if there is none like that.
static func twin(m: Material) -> Material:
	if m == null:
		return null
	var known: Array = m.get_meta("twin", [])
	if not known.is_empty() and known[0] == m.get_instance_id(): # a copy of a material brings the note of the first one along
		return known[1]
	var t: ShaderMaterial = null
	if m is ShaderMaterial and m.shader:
		var p: String = m.shader.resource_path.replace(".gdshader", "_open.gdshader")
		if p != "" and not p.contains("_open_open") and ResourceLoader.exists(p):
			t = m.duplicate()
			t.shader = load(p)
	elif m is StandardMaterial3D and _glow.values().has(m):
		t = ShaderMaterial.new()
		t.shader = preload("res://shaders/glow_open.gdshader")
		t.set_shader_parameter("tint", m.albedo_color)
		t.set_shader_parameter("light", m.emission)
		t.set_shader_parameter("energy", m.emission_energy_multiplier)
	m.set_meta("twin", [m.get_instance_id(), t])
	return t


static func glow(color: Color, energy := 2.2) -> StandardMaterial3D:
	var key := color.to_html() + str(energy)
	if not _glow.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color.darkened(0.5) if energy > SHARE else color
		m.emission_enabled = true
		m.emission = shine(color, energy)
		m.emission_energy_multiplier = energy
		m.roughness = 0.6
		_glow[key] = m
	return _glow[key]


## A screen has nothing brighter than full red, green and blue. With twice the light orange would turn into yellow and
## green into white, and the colours say who may do what. So only the strongest part of a colour goes far over the top,
## which makes it shine. The others stay close to their share. The shader of the blocks does the same.
static func shine(color: Color, energy: float) -> Color:
	var c := color.srgb_to_linear()
	var top := maxf(maxf(c.r, c.g), maxf(c.b, 0.001))
	for i in 3:
		c[i] *= lerpf(minf(1.0, SHARE / energy), 1.0, smoothstep(0.35, 0.9, c[i] / top))
	return c.linear_to_srgb()


## boxes: see the head of this file. A bevel of 0 leaves out the worn edges as well, for signs and symbols.
## With a material of its own the boxes come without paint, only in their colours.
static func mesh(boxes: Array, bevel := 0.035, material: Material = null) -> ArrayMesh:
	var leaves: bool = material is ShaderMaterial and (material as ShaderMaterial).shader == FOLIAGE
	if material and not leaves:
		return _plain_mesh(boxes, bevel, material)
	# the same list of boxes gives the same mesh: a level has ten lanterns and thirty buttons
	var key := hash([boxes, bevel, material.get_instance_id() if material else 0])
	var known: WeakRef = _made.get(key)
	if known:
		var m: ArrayMesh = known.get_ref()
		if m and m.get_meta("boxes") == boxes:
			return m
	var foot := 1e9
	for b: Array in boxes:
		foot = minf(foot, b[0].y - b[1].y * 0.5)
	var buf := _Paint.new()
	for i in boxes.size():
		var b: Array = boxes[i]
		var glows: bool = b.size() > 3 and b[3]
		var size: Vector3 = b[1]
		var least := minf(size.x, minf(size.y, size.z))
		var stuff: int = LAYER.get(b[4], LAYER.get(b[4] + "_", 31)) if b.size() > 4 else (31 if glows else stuff_of(b[2]))
		var low: float = b[0].y - size.y * 0.5
		var stands := absf(low - foot) < 0.02 and foot > -0.06 # what hangs or turns has no foot
		buf.dark = b[5] if b.size() > 5 else 1.0
		buf.skip = b[6] if b.size() > 6 else 0
		buf.box(b[0], size + Vector3.ONE * EVEN * (i % 11), b[2], stuff, glows, stands and size.y > 0.12, minf(bevel, least * 0.3), (i * 37 + int(size.x * 90.0)) & 255)
	var out := ArrayMesh.new()
	if buf.v.size() > 0:
		buf.commit(out, material if material else solid())
	out.set_meta("boxes", boxes) # Level makes decorations solid from these
	_made[key] = weakref(out)
	return out


static func node(boxes: Array, bevel := 0.035, material: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(boxes, bevel, material)
	return mi


## What a box of this colour is probably made of. A fifth entry in the box says it for certain.
static func stuff_of(c: Color) -> int:
	var h := c.h * 360.0
	var s := c.s
	var v := c.v
	if s < 0.20 and v > 0.84 and c.b >= c.r:
		return LAYER.snow
	if s < 0.30:
		return LAYER.stone_ if v < 0.945 and v > 0.14 else 31
	if h >= 8.0 and h < 34.0 and s < 0.86 and v < 0.89 and v > 0.10 and not (h > 26.5 and s > 0.70): # that one is Orange
		return LAYER.wood_
	if h >= 34.0 and h < 53.0 and s > 0.6 and v > 0.55:
		return LAYER.metal_
	if h >= 62.0 and h < 150.0 and s > 0.38:
		return LAYER.leaf_
	return 31


static func _plain_mesh(boxes: Array, bevel: float, material: Material) -> ArrayMesh:
	var plain := _Buf.new()
	var lit := {}
	for b: Array in boxes:
		var buf := plain
		if b.size() > 3 and b[3]:
			var key: Color = b[2]
			if not lit.has(key):
				lit[key] = _Buf.new()
			buf = lit[key]
		_box(buf, b[0], b[1], b[2], minf(bevel, minf(b[1].x, minf(b[1].y, b[1].z)) * 0.3))
	var out := ArrayMesh.new()
	if plain.v.size() > 0:
		plain.commit(out, material)
	for key: Color in lit:
		lit[key].commit(out, glow(key))
	out.set_meta("boxes", boxes)
	return out


## Boxes for the painted shaders. Small bevels are drawn by the shader, only large ones are real.
class _Paint:
	const REAL := 0.045 ## from here on a bevel is made of triangles
	const ROUND := [0, 1, 19, 0, 19, 16, 3, 23, 2, 3, 20, 23, 4, 18, 5, 4, 17, 18, 7, 6, 22, 7, 22, 21, 0, 11, 3, 0, 8, 11, 1, 2, 15, 1, 15, 12, 4, 7, 10, 4, 10, 9, 5, 14, 6, 5, 13, 14, 16, 17, 9, 16, 9, 8, 19, 13, 18, 19, 12, 13, 20, 10, 21, 20, 11, 10, 23, 22, 14, 23, 14, 15, 0, 16, 8, 1, 12, 19, 3, 11, 20, 2, 23, 15, 4, 9, 17, 5, 18, 13, 7, 21, 10, 6, 14, 22] ## the triangles between the six sides, see _bevel
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var k := PackedInt32Array()
	var ix := PackedInt32Array()
	var dark := 1.0 # light at the lower end of the next box
	var skip := 0 # its sides that are left out
	var big := false # so large that stone shows its joints

	func box(at: Vector3, size: Vector3, col: Color, stuff: int, glows: bool, stands: bool, bevel: float, number: int) -> void:
		var h := size * 0.5
		var cut := bevel if bevel >= REAL and not glows and skip == 0 else 0.0
		var i := h - Vector3(cut, cut, cut) # the flat part
		var first := v.size()
		var q := (1 if glows else 0) | (2 if stands else 0)
		var edges := 0 if glows else int(clampf((bevel if cut == 0.0 else bevel * 0.4) * 1000.0, 0.0, 250.0))
		var hi := Color(col, 1.0)
		var lo := Color(col, dark)
		big = minf(size.x, minf(size.y, size.z)) > 0.9 # tiles and plates stay calm
		if not skip & 1:
			_side(at + Vector3(-h.x, -i.y, -i.z), Vector3(0, 0, i.z * 2.0), Vector3(0, i.y * 2.0, 0), Vector3.LEFT, Vector2(i.z, i.y) * 2.0, lo, hi, stuff, q, edges, number, true)
		if not skip & 2:
			_side(at + Vector3(h.x, -i.y, -i.z), Vector3(0, 0, i.z * 2.0), Vector3(0, i.y * 2.0, 0), Vector3.RIGHT, Vector2(i.z, i.y) * 2.0, lo, hi, stuff, q, edges, number + 7, false)
		if not skip & 4:
			_side(at + Vector3(-i.x, -i.y, -h.z), Vector3(i.x * 2.0, 0, 0), Vector3(0, i.y * 2.0, 0), Vector3.FORWARD, Vector2(i.x, i.y) * 2.0, lo, hi, stuff, q, edges, number + 13, false)
		if not skip & 8:
			_side(at + Vector3(-i.x, -i.y, h.z), Vector3(i.x * 2.0, 0, 0), Vector3(0, i.y * 2.0, 0), Vector3.BACK, Vector2(i.x, i.y) * 2.0, lo, hi, stuff, q, edges, number + 23, true)
		if not skip & 16:
			_side(at + Vector3(-i.x, -h.y, -i.z), Vector3(i.x * 2.0, 0, 0), Vector3(0, 0, i.z * 2.0), Vector3.DOWN, Vector2(i.x, i.z) * 2.0, lo, lo, stuff, q, edges, number + 31, true)
		if not skip & 32:
			_side(at + Vector3(-i.x, h.y, -i.z), Vector3(i.x * 2.0, 0, 0), Vector3(0, 0, i.z * 2.0), Vector3.UP, Vector2(i.x, i.z) * 2.0, hi, hi, stuff, q, edges, number + 41, false)
		if cut > 0.0 and skip == 0:
			_bevel(first)

	func _side(a: Vector3, r: Vector3, u: Vector3, nr: Vector3, size: Vector2, lo: Color, hi: Color, stuff: int, q: int, edges: int, number: int, turned: bool) -> void:
		var s := v.size()
		v.append(a)
		v.append(a + r)
		v.append(a + r + u)
		v.append(a + u)
		uv.append(Vector2.ZERO)
		uv.append(Vector2(size.x, 0))
		uv.append(size)
		uv.append(Vector2(0, size.y))
		c.append(lo)
		c.append(lo)
		c.append(hi)
		c.append(hi)
		var least := minf(size.x, size.y)
		if stuff == 17 and least > 0.5: # wide wood is made of boards, and a large rock of blocks
			stuff = 12
			q |= 4
		elif stuff == 18 and big and least > 1.4:
			stuff = 6 if nr.y > 0.5 else 7
		var code := stuff | q << 8 | edges << 16 | (number & 255) << 24
		for i in 4:
			n.append(nr)
			uv2.append(size)
			k.append(code)
		ix.append_array([s, s + 2, s + 1, s, s + 3, s + 2] if turned else [s, s + 1, s + 2, s, s + 2, s + 3])

	## The rounded edges between the six sides that begin at vertex `s`. They take the normals of the sides, so they
	## look round, and have corners of their own, because the shader paints them differently.
	func _bevel(s: int) -> void:
		var o := v.size() - s
		for i in 24:
			v.append(v[s + i])
			n.append(n[s + i])
			c.append(c[s + i])
			uv.append(Vector2.ZERO)
			uv2.append(Vector2.ZERO)
			k.append(k[s + i] | 31)
		for e: int in ROUND:
			ix.append(s + o + e)

	func commit(m: ArrayMesh, mat: Material) -> void:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_CUSTOM0] = k.to_byte_array()
		a[Mesh.ARRAY_INDEX] = ix
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.surface_set_material(m.get_surface_count() - 1, mat)


static func _box(buf: _Buf, c: Vector3, s: Vector3, col: Color, b: float) -> void:
	var h := s * 0.5
	var i := h - Vector3(b, b, b)
	if b < 0.004:
		i = h
	for axis in 3:
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for sgn: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var q: Array[Vector3] = []
			for k in 4:
				var p := Vector3.ZERO
				p[axis] = sgn * h[axis]
				p[u] = i[u] * (-1.0 if k == 0 or k == 3 else 1.0)
				p[w] = i[w] * (-1.0 if k < 2 else 1.0)
				q.append(c + p)
			buf.quad(q[0], q[1], q[2], q[3], n, col)
	if b < 0.004:
		return
	var edge := col.lightened(0.12)
	for axis in 3: # edges running along this axis
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for su: float in [-1.0, 1.0]:
			for sw: float in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[u] = su
				n[w] = sw
				var a := Vector3.ZERO
				a[u] = su * h[u]
				a[w] = sw * i[w]
				var d := Vector3.ZERO
				d[u] = su * i[u]
				d[w] = sw * h[w]
				var e := Vector3.ZERO
				e[axis] = i[axis]
				buf.quad(c + a - e, c + a + e, c + d + e, c + d - e, n.normalized(), edge)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var sg := Vector3(sx, sy, sz)
				buf.tri(c + sg * Vector3(h.x, i.y, i.z), c + sg * Vector3(i.x, h.y, i.z), c + sg * Vector3(i.x, i.y, h.z), sg.normalized(), edge)


class _Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()

	func tri(p0: Vector3, p1: Vector3, p2: Vector3, nr: Vector3, col: Color) -> void:
		var s := v.size()
		if (p1 - p0).cross(p2 - p0).dot(nr) > 0.0:
			var t := p1
			p1 = p2
			p2 = t
		v.append_array([p0, p1, p2])
		n.append_array([nr, nr, nr])
		c.append_array([col, col, col])
		ix.append_array([s, s + 1, s + 2])

	func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nr: Vector3, col: Color) -> void:
		var s := v.size()
		v.append_array([p0, p1, p2, p3])
		n.append_array([nr, nr, nr, nr])
		c.append_array([col, col, col, col])
		if (p1 - p0).cross(p2 - p0).dot(nr) > 0.0:
			ix.append_array([s, s + 2, s + 1, s, s + 3, s + 2])
		else:
			ix.append_array([s, s + 1, s + 2, s, s + 2, s + 3])

	func commit(m: ArrayMesh, mat: Material) -> void:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = ix
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, mat)
