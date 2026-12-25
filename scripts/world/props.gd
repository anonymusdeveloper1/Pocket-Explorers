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
const TEAL := Color(0.10, 0.70, 0.64)
const LEAF := Color(0.45, 0.72, 0.12)

static var _cache := {}


static func who_color(who: String) -> Color:
	return ORANGE if who == "orange" else CORAL


static func foliage(sway := 0.02, base := 0.0) -> ShaderMaterial:
	var key := "fol%s_%s" % [sway, base]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/foliage.gdshader")
		m.set_shader_parameter("sway", sway)
		m.set_shader_parameter("base", base)
		_cache[key] = m
	return _cache[key]


static func _cached(key: String, make: Callable) -> Mesh:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func tree_mesh(variant: int, far := false) -> Mesh:
	return _cached("tree%d%s" % [variant, far], func():
		var r := RandomNumberGenerator.new()
		r.seed = 100 + variant * 17
		var b := []
		var h := 2.6 + variant * 0.45
		for i in 4:
			b.append([Vector3(0, h * (i + 0.5) / 4.0, 0), Vector3(0.62 - i * 0.03, h / 4.0 - 0.015, 0.62 - i * 0.03), WOOD_D.lightened(r.randf() * 0.12)])
		for d: Vector3 in [Vector3(0.45, 0.12, 0), Vector3(-0.42, 0.10, 0.1), Vector3(0.05, 0.12, 0.44)]:
			b.append([d, Vector3(0.36, 0.26, 0.36), WOOD_D])
		var blobs := [[Vector3(0, h + 0.55, 0), 1.45], [Vector3(0.95, h + 0.25, 0.25), 0.95], [Vector3(-0.9, h + 0.35, -0.2), 1.0], [Vector3(0.1, h + 0.2, 0.95), 0.9], [Vector3(-0.1, h + 0.3, -0.9), 0.9], [Vector3(0.1, h + 1.35, 0.05), 0.9]]
		for blob: Array in blobs:
			var c: Vector3 = blob[0]
			var s: float = blob[1]
			b.append([c, Vector3(s, s * 0.8, s) * 1.05, LEAF.darkened(0.06 + r.randf() * 0.12)])
			for k in 6:
				var o := Vector3(r.randf_range(-1, 1), r.randf_range(-0.45, 0.75), r.randf_range(-1, 1)) * s * 0.62
				var q := r.randf_range(0.42, 0.72)
				b.append([c + o, Vector3(q, q, q), LEAF.lightened(clampf(o.y * 0.35, 0.0, 0.22)).darkened(r.randf() * 0.16)])
		return Vox.mesh(b, 0.0 if far else 0.045, foliage(0.012, 1.8)))


static func bush_mesh() -> Mesh:
	return _cached("bush", func():
		var r := RandomNumberGenerator.new()
		r.seed = 5
		var b := []
		for i in 9:
			var q := r.randf_range(0.26, 0.5)
			b.append([Vector3(r.randf_range(-0.45, 0.45), q * 0.5 + r.randf() * 0.2, r.randf_range(-0.4, 0.4)), Vector3(q, q, q), LEAF.darkened(r.randf() * 0.2)])
		return Vox.mesh(b, 0.03, foliage(0.03)))


static func tuft_mesh() -> Mesh:
	return _cached("tuft", func():
		var r := RandomNumberGenerator.new()
		r.seed = 9
		var b := []
		for i in 7:
			var h := r.randf_range(0.14, 0.42)
			b.append([Vector3(r.randf_range(-0.26, 0.26), h * 0.5, r.randf_range(-0.26, 0.26)), Vector3(0.10, h, 0.10), LEAF.lightened(r.randf() * 0.18).darkened(r.randf() * 0.12)])
		return Vox.mesh(b, 0.0, foliage(0.10)))


static func flower_mesh(col: Color, core := Color(1.0, 0.75, 0.15)) -> Mesh:
	return _cached("flower" + col.to_html(), func():
		var r := RandomNumberGenerator.new()
		r.seed = int(col.r * 90 + col.b * 700)
		var b := []
		for i in 3:
			var p := Vector3(r.randf_range(-0.24, 0.24), 0, r.randf_range(-0.24, 0.24))
			var h := r.randf_range(0.34, 0.66)
			b.append([p + Vector3(0, h * 0.5, 0), Vector3(0.07, h, 0.07), Color(0.30, 0.58, 0.12)])
			b.append([p + Vector3(0.09, h * 0.35, 0), Vector3(0.14, 0.10, 0.08), Color(0.36, 0.64, 0.14)])
			var c := p + Vector3(0, h + 0.05, 0)
			b.append([c + Vector3(0, 0.05, 0), Vector3(0.12, 0.12, 0.12), core])
			for d: Vector3 in [Vector3(0.12, 0, 0), Vector3(-0.12, 0, 0), Vector3(0, 0, 0.12), Vector3(0, 0, -0.12)]:
				b.append([c + d, Vector3(0.14, 0.13, 0.14), col.darkened(r.randf() * 0.1)])
		return Vox.mesh(b, 0.018, foliage(0.09)))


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


static func cloud_mesh(variant: int) -> Mesh:
	return _cached("cloud%d" % variant, func():
		var r := RandomNumberGenerator.new()
		r.seed = 70 + variant
		var b := []
		for i in 9:
			var q := r.randf_range(2.0, 4.2)
			b.append([Vector3(r.randf_range(-6, 6), r.randf_range(-0.5, 1.2), r.randf_range(-2, 2)), Vector3(q * 1.7, q * 0.7, q), Color(1, 1, 1).darkened(r.randf() * 0.05)])
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.emission_enabled = true
		m.emission = Color(0.62, 0.74, 0.95)
		m.emission_energy_multiplier = 0.55
		m.disable_fog = true
		return Vox.mesh(b, 0.2, m))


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
		b.append([Vector3(side * 0.62, 3.52, 0), Vector3(0.84, 0.70, 0.98), CREAM.darkened(r.randf() * 0.08)])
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
	n.add_child(Vox.node(b, 0.05))
	for i in 4: # the same symbol on every side, so it can be read from any angle
		var face := Vox.node(shape_boxes(shape, 0.37, true), 0.01)
		face.rotation = Vector3(PI / 2, 0, 0)
		var holder := Node3D.new()
		holder.position = Vector3(0, 0.40, 0)
		holder.rotation.y = i * PI / 2
		face.scale = Vector3(0.8, 1, 0.8)
		holder.add_child(face)
		n.add_child(holder)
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


## how: "soft" things, like grass and flowers, can be walked through; "optional" ones,
## like bushes, only stay where they leave the ways open (Level._settle_plants).
## The places are kept in a meta as well: without a window Godot forgets those inside
## a MultiMesh, and then the tests would run in a world without plants.
static func scatter(parent: Node3D, m: Mesh, xforms: Array, shadows := true, how := "") -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.set_meta("places", xforms)
	if how != "":
		node.set_meta(how, true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(node)


static func waterfall(width: float, h: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(width, h)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/waterfall.gdshader")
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
				b.append([Vector3(side * (0.12 + t * 1.72), 2.5 - t * 2.3, -1.2 + k * 0.6), Vector3(0.40, 0.42, 0.60), col])
		b.append([Vector3(side * 1.0, 1.25, 1.52), Vector3(0.2, 0.2, 0.14), WOOD])
	b.append([Vector3(0, 2.68, 0), Vector3(0.26, 0.26, 3.4), WOOD])
	b.append([Vector3(0, 1.35, -1.45), Vector3(0.2, 2.7, 0.2), WOOD_D])
	b.append([Vector3(0, 0.28, -0.2), Vector3(1.3, 0.34, 2.0), CREAM])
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
