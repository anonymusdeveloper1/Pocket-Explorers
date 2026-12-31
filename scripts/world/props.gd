class_name Props
## The reusable voxel kit. Every prop is a list of boxes, built once and shared.

const WOOD := Color(0.68, 0.38, 0.18)
const WOOD_D := Color(0.45, 0.25, 0.15)
const GOLD := Color(1.0, 0.76, 0.12)
const GREY := Color(0.60, 0.57, 0.66)
const GREY_D := Color(0.38, 0.35, 0.44)
const CREAM := Color(0.93, 0.85, 0.79)
const GLOW := Color(1.0, 0.84, 0.30)
const ORANGE := Color(1.0, 0.55, 0.10)
const CORAL := Color(0.97, 0.40, 0.36)
const COBALT := Color(0.20, 0.48, 1.0) ## a part of their own only in challenges for four
const VIOLET := Color(0.66, 0.38, 1.0)
const TEAL := Color(0.10, 0.70, 0.64)
const LEAF := Color(0.45, 0.72, 0.12)
const LEAVES: Array[Color] = [Color(0.20, 0.42, 0.13), Color(0.38, 0.60, 0.15), Color(0.62, 0.77, 0.21)] ## a tree or a bush: below, middle, above
const TRUNK := Color(0.47, 0.27, 0.18)

static var _cache := {}


static func who_color(who: String) -> Color:
	return {"orange": ORANGE, "cobalt": COBALT, "violet": VIOLET}.get(who, CORAL)


static func foliage(sway := 0.02, base := 0.0) -> ShaderMaterial:
	var key := "fol%s_%s" % [sway, base]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = Vox.FOLIAGE
		m.set_shader_parameter("blocks", Vox.BLOCKS)
		m.set_shader_parameter("sway", sway)
		m.set_shader_parameter("base", base)
		_cache[key] = m
	return _cache[key]


static func _cached(key: String, make: Callable) -> Mesh:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


## A heap of leafy cubes: large ones round a core, smaller ones that stick out of them, dark below and light above.
static func heap(r: RandomNumberGenerator, at: Vector3, size: Vector3, large: int, small: int, shades := LEAVES) -> Array:
	var b := [[at - Vector3(0, 0.04, 0) * size, size * Vector3(0.56, 0.74, 0.56)]]
	for i in large:
		var a := TAU * (i + r.randf_range(-0.2, 0.2)) / large
		b.append([at + Vector3(cos(a) * 0.30, r.randf_range(-0.20, 0.08), sin(a) * 0.30) * size, Vector3(r.randf_range(0.28, 0.38), r.randf_range(0.38, 0.54), r.randf_range(0.28, 0.38)) * size])
	b.append([at + Vector3(r.randf_range(-0.06, 0.06), 0.34, r.randf_range(-0.06, 0.06)) * size, Vector3(0.40, 0.36, 0.38) * size])
	for i in small:
		var a := i * 2.4 + r.randf_range(-0.3, 0.3)
		var up := lerpf(-0.34, 0.46, (i + 0.5) / small)
		var out := sqrt(maxf(1.0 - pow(up / 0.60, 2.0), 0.1)) * r.randf_range(0.40, 0.48)
		var q := r.randf_range(0.14, 0.23) * minf(size.x, size.z)
		b.append([at + Vector3(cos(a) * out, up, sin(a) * out) * size, Vector3(q, q * r.randf_range(0.7, 0.95), q * r.randf_range(0.85, 1.1))])
	return b.map(func(c: Array):
		var h: float = clampf((c[0].y + c[1].y * 0.3 - at.y) / size.y + 0.5 + r.randf_range(-0.12, 0.12), 0.0, 1.0)
		var col := shades[0].lerp(shades[1], minf(h * 2.0, 1.0)).lerp(shades[2], maxf(h * 2.0 - 1.0, 0.0))
		return [c[0], c[1], col, false, "leaf_", 0.50 if c[1].x > 0.27 * size.x else 0.66, Vox.BELOW if c[0].y > at.y else 0])


static func tree_mesh(variant: int, far := false, shades := LEAVES) -> Mesh:
	return _cached("tree%d%s%d" % [variant, far, hash(shades)], func():
		var r := RandomNumberGenerator.new()
		r.seed = 100 + variant * 17
		var h := 2.6 + variant * 0.45
		var b := [[Vector3(0, h * 0.28, 0), Vector3(0.62, h * 0.56, 0.62), TRUNK, false, "bark", 0.62, Vox.BELOW], [Vector3(0.02, h * 0.78, 0), Vector3(0.52, h * 0.48, 0.54), TRUNK.darkened(0.08), false, "bark", 1.0, Vox.BELOW]]
		if not far:
			for d: Vector3 in [Vector3(0.45, 0.12, 0), Vector3(-0.42, 0.10, 0.1), Vector3(0.05, 0.12, 0.44)]:
				b.append([d, Vector3(0.36, 0.26, 0.36), TRUNK.darkened(0.12), false, "bark", 0.6, Vox.BELOW])
			for d: Array in [[0.52, 0.62, 0.05], [-0.50, 0.72, 0.12]]: # two arms that carry the crown
				b.append([Vector3(d[0], h * d[1] + 0.35, d[2]), Vector3(0.70, 0.26, 0.28), TRUNK.darkened(0.14), false, "wood"])
				b.append([Vector3(d[0] * 1.5, h * d[1] + 0.62, d[2]), Vector3(0.26, 0.44, 0.27), TRUNK.darkened(0.10), false, "wood"])
		var wide: float = [3.1, 3.3, 3.0][variant]
		b.append_array(heap(r, Vector3(0.05, h + 0.62, 0.02), Vector3(wide, 2.0 + variant * 0.12, wide * 0.94), 3 if far else 7, 6 if far else 19, shades))
		return Vox.mesh(b, 0.02 if far else 0.04, foliage(0.012, 1.8)))


## A pine: four tiers that end in uneven boughs, with snow on them if you like.
static func pine_mesh(snowy := false, far := false, green := Color(0.15, 0.40, 0.27)) -> Mesh:
	return _cached("pine%s%s%s" % [snowy, far, green.to_html()], func():
		var r := RandomNumberGenerator.new()
		r.seed = 8
		var white := Color(0.95, 0.97, 1.0)
		var b := [[Vector3(0, 0.55, 0), Vector3(0.48, 1.1, 0.48), TRUNK, false, "bark", 0.6, Vox.BELOW]]
		for i in 4:
			var q := 2.5 - i * 0.58
			var y := 1.25 + i * 0.82
			var c := green.lightened(i * 0.05)
			b.append([Vector3(0, y, 0), Vector3(q * 0.86, 0.60, q * 0.86), c, false, "leaf_", 0.45])
			b.append([Vector3(0, y + 0.40, 0), Vector3(q * 0.62, 0.30, q * 0.62), c.lightened(0.10), false, "leaf_", 0.6, Vox.BELOW])
			if snowy:
				b.append([Vector3(0.03, y + 0.33, -0.02), Vector3(q * 0.80, 0.12, q * 0.78), white, false, "snow", 0.8, Vox.BELOW])
				b.append([Vector3(0, y + 0.585, 0), Vector3(q * 0.50, 0.10, q * 0.52), white, false, "snow", 0.8, Vox.BELOW])
			for k in 0 if far else (8 if i < 2 else 4):
				var a := TAU * (k + (0.5 if i % 2 else 0.0)) / (8 if i < 2 else 4)
				var out := Vector3(clampf(cos(a) * 1.5, -1.0, 1.0), 0, clampf(sin(a) * 1.5, -1.0, 1.0)) * q * 0.40
				var w := q * r.randf_range(0.20, 0.27)
				var low := r.randf_range(0.10, 0.22)
				b.append([Vector3(out.x, y - low, out.z), Vector3(w, 0.46, w), c.darkened(r.randf() * 0.10), false, "leaf_", 0.55, Vox.BELOW])
				if snowy and r.randf() < 0.7:
					b.append([Vector3(out.x * 1.02, y - low + 0.26, out.z * 1.02), Vector3(w * 0.9, 0.08, w * 0.9), white, false, "snow", 0.9, Vox.BELOW])
		b.append([Vector3(0, 4.42, 0), Vector3(0.30, 0.42, 0.30), white if snowy else green.lightened(0.25), false, "snow" if snowy else "leaf_", 0.8, Vox.BELOW])
		return Vox.mesh(b, 0.03, foliage(0.006, 1.0)))


static func bush_mesh() -> Mesh:
	return _cached("bush", func():
		var r := RandomNumberGenerator.new()
		r.seed = 5
		return Vox.mesh(heap(r, Vector3(0, 0.27, 0), Vector3(1.24, 0.70, 1.10), 4, 9), 0.03, foliage(0.03)))


## Blades of grass, light at their tips.
static func tuft_mesh() -> Mesh:
	return _cached("tuft", func():
		var r := RandomNumberGenerator.new()
		r.seed = 9
		var b := []
		for i in 7:
			var a := TAU * i / 6.0
			var h := r.randf_range(0.14, 0.34) if i < 6 else 0.46
			var d := r.randf_range(0.12, 0.26) if i < 6 else 0.02
			var q := r.randf_range(0.09, 0.13)
			b.append([Vector3(cos(a) * d, h * 0.5, sin(a) * d), Vector3(q, h, q), LEAVES[1].lerp(LEAVES[2], r.randf_range(0.25, 1.0)), false, "plain", 0.42, Vox.BELOW])
		return Vox.mesh(b, 0.02, foliage(0.10)))


static func flower_mesh(col: Color, core := Color(1.0, 0.75, 0.15)) -> Mesh:
	return _cached("flower" + col.to_html(), func():
		var r := RandomNumberGenerator.new()
		r.seed = int(col.r * 90 + col.b * 700)
		var b := []
		var bell := col.b > 0.9 and col.g < 0.6 # purple ones grow like little towers, the others open to a star
		for i in 3:
			var a := TAU * (i + r.randf_range(-0.2, 0.2)) / 3.0
			var p := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.13, 0.24)
			var h := r.randf_range(0.32, 0.62)
			var stem := LEAVES[1].darkened(0.12)
			b.append([p + Vector3(0, h * 0.5, 0), Vector3(0.07, h, 0.07), stem, false, "plain", 0.45, Vox.BELOW | 32])
			b.append([p + Vector3(0.10, h * 0.22, 0.02), Vector3(0.16, h * 0.44, 0.08), LEAVES[1].lerp(LEAVES[2], 0.4), false, "plain", 0.45, Vox.BELOW])
			var c := p + Vector3(0, h + 0.05, 0)
			if bell:
				for q: Array in [[Vector3(0, 0.02, 0), 0.20, 0.0], [Vector3(0.10, -0.09, 0.05), 0.15, 0.10], [Vector3(-0.09, -0.12, -0.04), 0.14, 0.16], [Vector3(0.02, 0.15, 0.01), 0.13, -0.14]]:
					b.append([c + q[0], Vector3(q[1], q[1] * 0.95, q[1]), col.darkened(q[2]) if q[2] > 0.0 else core.lerp(col, 0.4), false, "plain", 0.72])
				continue
			b.append([c, Vector3(0.40, 0.11, 0.15), col, false, "plain", 0.78])
			b.append([c + Vector3(0, 0.004, 0), Vector3(0.15, 0.11, 0.40), col.darkened(0.03), false, "plain", 0.78])
			b.append([c + Vector3(0, 0.07, 0), Vector3(0.14, 0.09, 0.14), core, false, "plain", 0.8, Vox.BELOW])
		return Vox.mesh(b, 0.016, foliage(0.09)))


static func rock_mesh(variant := 0) -> Mesh:
	return _cached("rock%d" % variant, func():
		var r := RandomNumberGenerator.new()
		r.seed = 40 + variant
		var b := []
		for i in 3 + variant:
			var q := r.randf_range(0.35, 0.8)
			b.append([Vector3(r.randf_range(-0.35, 0.35), q * 0.36, r.randf_range(-0.35, 0.35)), Vector3(q, q * 0.8, q * 0.95), GREY.darkened(r.randf() * 0.18)])
		return Vox.mesh(b, 0.06))


static func fence_mesh() -> Mesh:
	return _cached("fence", func(): return Vox.mesh([
		[Vector3(-0.85, 0.42, 0), Vector3(0.28, 0.84, 0.28), WOOD_D.lightened(0.08)], [Vector3(0.85, 0.42, 0), Vector3(0.28, 0.84, 0.28), WOOD_D.lightened(0.08)],
		[Vector3(0, 0.60, 0), Vector3(1.5, 0.16, 0.14), WOOD], [Vector3(0, 0.30, 0), Vector3(1.5, 0.16, 0.14), WOOD.darkened(0.1)]]))


## Clouds: flat below, white cubes on top. They glow a little, so they are bright on every side.
static func cloud_mesh(variant: int) -> Mesh:
	return _cached("cloud%d" % variant, func():
		var r := RandomNumberGenerator.new()
		r.seed = 70 + variant
		var b := []
		for i in 11:
			var u := i / 10.0 * 2.0 - 1.0 if i < 6 else r.randf_range(-0.7, 0.7)
			var q := lerpf(4.2, 2.0, absf(u)) * r.randf_range(0.8, 1.1) * (1.0 if i < 6 else 0.62)
			var y := -0.4 if i < 6 else r.randf_range(0.6, 1.7) * (1.1 - absf(u))
			b.append([Vector3(u * 6.2, y + q * 0.16, r.randf_range(-1.6, 1.6)), Vector3(q * 1.5, q * 0.62, q), Color(0.80, 0.86, 0.98).lerp(Color.WHITE, clampf(0.35 + y * 0.45 + r.randf() * 0.2, 0.0, 1.0))])
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.emission_enabled = true
		m.emission = Color(0.62, 0.74, 0.95)
		m.emission_energy_multiplier = 0.55
		m.disable_fog = true
		return Vox.mesh(b, 0.0, m))


static func lantern() -> Node3D:
	var n := Node3D.new()
	n.add_child(Vox.node([
		[Vector3(0, 0.45, 0), Vector3(0.26, 0.9, 0.26), WOOD_D], [Vector3(0, 0.95, 0), Vector3(0.50, 0.12, 0.50), WOOD],
		[Vector3(0, 1.18, 0), Vector3(0.34, 0.36, 0.34), GLOW, true], [Vector3(0, 1.42, 0), Vector3(0.50, 0.14, 0.50), WOOD_D],
		[Vector3(0.21, 1.18, 0.21), Vector3(0.07, 0.36, 0.07), WOOD_D], [Vector3(-0.21, 1.18, 0.21), Vector3(0.07, 0.36, 0.07), WOOD_D],
		[Vector3(0.21, 1.18, -0.21), Vector3(0.07, 0.36, 0.07), WOOD_D], [Vector3(-0.21, 1.18, -0.21), Vector3(0.07, 0.36, 0.07), WOOD_D]]))
	n.add_child(light(Vector3(0, 1.3, 0), Color(1.0, 0.72, 0.35), 1.5, 4.5))
	return n


static func light(pos: Vector3, col: Color, energy: float, radius: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = radius
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 28.0
	return l


## Stone arch with glowing keystones, like the exit gate in the concept art.
static func arch() -> Node3D:
	var n := Node3D.new()
	var b := []
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for side: float in [-1.0, 1.0]:
		for i in 4:
			b.append([Vector3(side * (1.62 + r.randf() * 0.08), 0.36 + i * 0.72, 0), Vector3(0.86, 0.70, 0.95), CREAM.darkened(r.randf() * 0.10)])
		b.append([Vector3(side * 1.30, 3.10, 0), Vector3(0.92, 0.72, 0.98), CREAM.darkened(r.randf() * 0.08)])
		b.append([Vector3(side * 0.62, 3.52, 0), Vector3(0.84, 0.70, 1.01), CREAM.darkened(r.randf() * 0.08)])
		b.append([Vector3(side * 1.62, 1.84, 0), Vector3(0.52, 0.52, 1.12), GOLD])
		b.append([Vector3(side * 1.62, 1.84, 0), Vector3(0.32, 0.32, 1.18), GLOW, true])
	b.append([Vector3(0, 3.66, 0), Vector3(0.72, 0.78, 1.06), GOLD])
	b.append([Vector3(0, 3.66, 0), Vector3(0.42, 0.44, 1.14), GLOW, true])
	n.add_child(Vox.node(b, 0.06))
	return n


static func gate_doors() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for side: float in [-1.0, 1.0]:
		var b := []
		for i in 3:
			b.append([Vector3(side * (0.2 + i * 0.4), 1.4, 0), Vector3(0.12, 2.8, 0.14), GOLD])
		for y: float in [0.35, 1.4, 2.45]:
			b.append([Vector3(side * 0.6, y, 0), Vector3(1.2, 0.14, 0.18), GOLD.darkened(0.1)])
		out.append(Vox.node(b, 0.025))
	return out


## The keyed weights. Each has its own shape as well as its own colour.
const SHAPES := {"cube": Color(1.0, 0.78, 0.15), "cross": Color(0.68, 0.38, 0.95), "tower": Color(0.18, 0.80, 0.78)}


## "cube" and friends, "g0".."g6" for a symbol, "p1".."p6" for a number of pips.
static func shape_color(shape: String) -> Color:
	if shape.begins_with("g"):
		return Glyphs.COLORS[int(shape.substr(1))]
	return GOLD if shape.begins_with("p") else SHAPES[shape]


static func pip_boxes(n: int, y: float) -> Array:
	var spots: Array = [[], [4], [0, 8], [0, 4, 8], [0, 2, 6, 8], [0, 2, 4, 6, 8], [0, 2, 3, 5, 6, 8]][n]
	return spots.map(func(k): return [Vector3((k % 3 - 1) * 0.2, y, (k / 3 - 1) * 0.2), Vector3(0.15, 0.06, 0.15), GLOW, true])


static func shape_boxes(shape: String, y: float, flat := false) -> Array:
	if shape.begins_with("p"):
		return pip_boxes(int(shape.substr(1)), y)
	if shape.begins_with("g"):
		return Glyphs.boxes(int(shape.substr(1)), Vector3.ZERO, 0.52, 0.06).map(func(b): return [Vector3(b[0].x, y, -b[0].y), Vector3(b[1].x, 0.06, b[1].y), b[2], true])
	var c: Color = SHAPES[shape]
	var t := 0.06 if flat else 0.30
	match shape:
		"cube":
			return [[Vector3(0, y, 0), Vector3(0.44, t, 0.44), c, true]]
		"cross":
			return [[Vector3(0, y, 0), Vector3(0.62, t, 0.20), c, true], [Vector3(0, y, 0), Vector3(0.20, t, 0.62), c, true]]
	return [[Vector3(-0.19, y, 0.19), Vector3(0.22, t, 0.22), c, true], [Vector3(0.19, y, 0.19), Vector3(0.22, t, 0.22), c, true], [Vector3(0, y, -0.17), Vector3(0.24, t, 0.24), c, true]]


static func weight(shape: String) -> Node3D:
	var n := Node3D.new()
	var c := shape_color(shape)
	var b := [[Vector3(0, 0.40, 0), Vector3(0.72, 0.72, 0.72), WOOD if shape.begins_with("g") else GREY]]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.append([Vector3(sx * 0.31, 0.40, sz * 0.31), Vector3(0.18, 0.80, 0.18), GREY_D])
	b.append_array(shape_boxes(shape, 0.78, true))
	for q: Array in shape_boxes(shape, 0.37, true): # the same symbol on every side, so it can be read from any angle
		for i in 4:
			var turn := Basis(Vector3.UP, i * PI / 2)
			var at := turn * Vector3(q[0].x * 0.8, -q[0].z * 0.8, q[0].y)
			var size := (turn * Vector3(q[1].x * 0.8, q[1].z * 0.8, q[1].y)).abs()
			b.append([at + Vector3(0, 0.40, 0), size, q[2], true])
	n.add_child(Vox.node(b, 0.05))
	if shape.begins_with("p"):
		var l := Glyphs.label(shape.substr(1), 0.62, GOLD.lightened(0.3))
		l.position.y = 1.18
		n.add_child(l)
	else:
		n.add_child(light(Vector3(0, 0.9, 0), c, 0.7, 2.2))
	return n


static func socket(shape: String) -> Node3D:
	var n := Node3D.new()
	var c := shape_color(shape)
	n.add_child(Vox.node([[Vector3(0, 0.05, 0), Vector3(1.5, 0.10, 1.5), GREY_D], [Vector3(0, 0.10, 0), Vector3(1.24, 0.08, 1.24), c.darkened(0.35)], [Vector3(0, 0.13, 0), Vector3(1.02, 0.06, 1.02), GREY_D.darkened(0.3)]], 0.03))
	var sym := Vox.node(shape_boxes(shape, 0.17, true), 0.01)
	sym.name = "Symbol"
	sym.scale = Vector3(1.25, 1, 1.25)
	n.add_child(sym)
	return n


static func pad(col: Color) -> Node3D:
	return Vox.node([[Vector3(0, 0.04, 0), Vector3(1.1, 0.08, 1.1), GREY], [Vector3(0, 0.07, 0), Vector3(0.86, 0.06, 0.86), col]], 0.025)


const PIECE := 28.0 ## metres


## how: "soft" things, like grass and flowers, can be walked through; "optional" ones,
## like bushes, only stay where they leave the ways open (Level._settle_plants).
## The places are kept in a meta as well: without a window Godot forgets those inside
## a MultiMesh, and then the tests would run in a world without plants.
## Many heavy ones come in pieces of PIECE metres, because all of a piece is drawn as soon as a part of it is in the picture.
static func scatter(parent: Node3D, m: Mesh, xforms: Array, shadows := true, how := "") -> void:
	var triangles := 0
	for s in m.get_surface_count() if m is ArrayMesh else 0:
		triangles += (m as ArrayMesh).surface_get_array_index_len(s) / 3
	var cut := triangles * xforms.size() * (2 if shadows else 1) > 6000
	var pieces := {}
	for t: Transform3D in xforms:
		var k := floori(t.origin.x / PIECE) if cut else 0
		if not pieces.has(k):
			pieces[k] = []
		pieces[k].append(t)
	for k: int in pieces:
		var some: Array = pieces[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = some.size()
		for i in some.size():
			mm.set_instance_transform(i, some[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.set_meta("places", some)
		if how != "":
			node.set_meta(how, true)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		parent.add_child(node)


static func waterfall(width: float, h: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(width, h)
	var m := ShaderMaterial.new()
	m.shader = Terrain.WATERFALL
	m.set_shader_parameter("height", h)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func sun_ray(size: Vector2, strength := 0.16, tint := Color(1.0, 0.92, 0.65)) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ray.gdshader")
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("tint", tint)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func tent() -> Node3D:
	var n := Node3D.new()
	var b := []
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for side: float in [-1.0, 1.0]:
		for i in 7:
			for k in 5:
				var t := (i + 0.5) / 7.0
				var col := Color(0.97, 0.62, 0.20) if r.randf() < 0.62 else CREAM.lerp(Color(0.98, 0.80, 0.50), 0.5)
				b.append([Vector3(side * (0.12 + t * 1.72), 2.5 - t * 2.3, -1.2 + k * 0.6), Vector3(0.40, 0.42, 0.60), col, false, "cloth"])
		b.append([Vector3(side * 1.0, 1.25, 1.52), Vector3(0.2, 0.2, 0.14), WOOD])
	b.append([Vector3(0, 2.68, 0), Vector3(0.26, 0.26, 3.4), WOOD])
	b.append([Vector3(0, 1.35, -1.45), Vector3(0.2, 2.7, 0.2), WOOD_D])
	b.append([Vector3(0, 0.28, -0.2), Vector3(1.3, 0.34, 2.0), CREAM, false, "cloth"])
	b.append([Vector3(0, 0.12, -0.2), Vector3(1.4, 0.2, 2.1), WOOD])
	b.append([Vector3(0, 1.0, -1.4), Vector3(2.4, 2.0, 0.08), WOOD_D.darkened(0.3)])
	n.add_child(Vox.node(b, 0.03))
	return n


static func campfire() -> Node3D:
	var n := Node3D.new()
	var b := []
	for i in 10:
		var a := TAU * i / 10.0
		b.append([Vector3(cos(a) * 0.72, 0.14, sin(a) * 0.72), Vector3(0.36, 0.28, 0.36), GREY.darkened((i % 3) * 0.07)])
	b.append([Vector3(0, 0.16, 0), Vector3(1.0, 0.18, 0.2), WOOD_D])
	b.append([Vector3(0, 0.22, 0), Vector3(0.2, 0.18, 1.0), WOOD_D])
	n.add_child(Vox.node(b, 0.04))
	n.add_child(Fx.fire())
	var l := light(Vector3(0, 0.9, 0), Color(1.0, 0.55, 0.2), 2.4, 6.5)
	l.name = "FireLight"
	n.add_child(l)
	return n


static func crate(s := 1.0) -> Node3D:
	var b := [[Vector3(0, 0.5, 0), Vector3(0.92, 0.92, 0.92), WOOD]]
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			b.append([Vector3(sx * 0.42, 0.5 + sy * 0.42, 0), Vector3(0.17, 0.17, 1.0), WOOD_D])
			b.append([Vector3(0, 0.5 + sy * 0.42, sx * 0.42), Vector3(1.0, 0.17, 0.17), WOOD_D])
			b.append([Vector3(sx * 0.42, 0.5, sy * 0.42), Vector3(0.17, 1.0, 0.17), WOOD_D])
			for sz: float in [-1.0, 1.0]:
				b.append([Vector3(sx * 0.42, 0.5 + sy * 0.42, sz * 0.42), Vector3(0.24, 0.24, 0.24), GREY])
	var n := Vox.node(b, 0.03)
	n.scale = Vector3.ONE * s
	return n


## A barrel of dark staves with golden hoops.
static func barrel() -> Node3D:
	var b := []
	for q: Array in [[0.70, 0.46], [0.46, 0.70], [0.60, 0.60]]:
		b.append([Vector3(0, 0.46, 0), Vector3(q[0], 0.92, q[1]), WOOD_D.lightened(0.10), false, "wood"])
		b.append([Vector3(0, 0.94, 0), Vector3(q[0] - 0.12, 0.05, q[1] - 0.12), WOOD.darkened(0.1), false, "wood"])
		for y: float in [0.20, 0.72]:
			b.append([Vector3(0, y, 0), Vector3(q[0] + 0.05, 0.10, q[1] + 0.05), GOLD.darkened(0.08), false, "metal"])
	return Vox.node(b, 0.025)


## A wooden post with a lantern that hangs from its arm.
static func lamp_post() -> Node3D:
	var n := Node3D.new()
	n.add_child(Vox.node([
		[Vector3(0, 0.18, 0), Vector3(0.52, 0.36, 0.52), GREY], [Vector3(0, 1.45, 0), Vector3(0.28, 2.70, 0.28), WOOD_D.lightened(0.08)], [Vector3(-0.42, 2.62, 0), Vector3(1.50, 0.22, 0.22), WOOD],
		[Vector3(-0.30, 2.30, 0), Vector3(0.42, 0.14, 0.14), WOOD_D], [Vector3(0, 2.86, 0), Vector3(0.36, 0.14, 0.36), WOOD],
		[Vector3(-0.98, 2.38, 0), Vector3(0.05, 0.30, 0.05), GREY_D, false, "metal"], [Vector3(-0.98, 2.20, 0), Vector3(0.40, 0.09, 0.40), WOOD_D], [Vector3(-0.98, 1.98, 0), Vector3(0.28, 0.36, 0.28), GLOW, true], [Vector3(-0.98, 1.77, 0), Vector3(0.40, 0.08, 0.40), WOOD_D],
		[Vector3(-0.81, 1.98, 0.17), Vector3(0.06, 0.38, 0.06), WOOD_D], [Vector3(-1.15, 1.98, 0.17), Vector3(0.06, 0.38, 0.06), WOOD_D], [Vector3(-0.81, 1.98, -0.17), Vector3(0.06, 0.38, 0.06), WOOD_D], [Vector3(-1.15, 1.98, -0.17), Vector3(0.06, 0.38, 0.06), WOOD_D]]))
	n.add_child(light(Vector3(-0.98, 2.0, 0.3), Color(1.0, 0.72, 0.35), 1.5, 5.0))
	return n


## Flat stones in the grass. at: where each one lies, in metres.
static func stepping_stones(at: Array) -> Node3D:
	var r := RandomNumberGenerator.new()
	r.seed = 6
	var b := []
	for p: Vector2 in at: # two or three pieces each, so no edge is straight
		var c := Color(0.80, 0.72, 0.69).darkened(r.randf() * 0.12)
		var s := Vector2(r.randf_range(0.46, 0.66), r.randf_range(0.34, 0.48))
		b.append([Vector3(p.x, 0.025, p.y), Vector3(s.x, 0.09, s.y), c, false, "stone"])
		b.append([Vector3(p.x + s.x * r.randf_range(0.25, 0.4), 0.02, p.y + s.y * r.randf_range(-0.2, 0.2)), Vector3(s.x * 0.5, 0.085, s.y * 0.66), c.darkened(0.03), false, "stone"])
		b.append([Vector3(p.x - s.x * r.randf_range(0.0, 0.3), 0.015, p.y + s.y * (0.4 if r.randf() < 0.5 else -0.4)), Vector3(s.x * 0.6, 0.08, s.y * 0.4), c.lightened(0.04), false, "stone"])
	return Vox.node(b, 0.03)


static func bench() -> Node3D:
	return Vox.node([[Vector3(0, 0.40, 0), Vector3(1.4, 0.18, 0.46), WOOD], [Vector3(-0.5, 0.16, 0), Vector3(0.24, 0.32, 0.38), WOOD_D], [Vector3(0.5, 0.16, 0), Vector3(0.24, 0.32, 0.38), WOOD_D]])


static func pedestal(col: Color) -> Node3D:
	var b := []
	for x in 4:
		for z in 4:
			b.append([Vector3(-1.2 + x * 0.8, 0.22, -1.2 + z * 0.8), Vector3(0.79, 0.44, 0.79), CREAM.darkened(0.12 + ((x * 5 + z * 3) % 4) * 0.03)])
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.append([Vector3(sx * 1.56, 0.27, sz * 1.56), Vector3(0.62, 0.54, 0.62), col])
		b.append([Vector3(sx * 1.62, 0.20, 0), Vector3(0.36, 0.40, 2.5), GREY_D])
		b.append([Vector3(0, 0.20, sx * 1.62), Vector3(2.5, 0.40, 0.36), GREY_D])
	b.append([Vector3(0, 0.26, 1.64), Vector3(0.9, 0.46, 0.44), col])
	return Vox.node(b, 0.05)
