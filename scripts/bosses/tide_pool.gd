class_name TidePool
extends Node3D
## Lanterna brings her own sea: a row of stones rises across the floor, and with her splash the back
## of the room fills with shallow water. Unseen walls over the stones keep explorers in front of it,
## another one keeps them on the quay. It only shows things; the boss says how full it is.

const LEFT := 60.4
const RIGHT := 77.6
const BACK := -7.95
const FRONT := 0.50 ## where the water ends
const KERB := 0.95 ## where the stones end: explorers stay in front of it
const QUAY := 6.3 ## nobody goes nearer to the edge of the quay: there the picture ends
const WEST := 61.4 ## the rails to both sides of the explorers
const EAST := 76.6
const FOAM := [Color(0.92, 0.99, 1.0), Color(0.72, 0.92, 1.0), Color(0.36, 0.76, 0.95)]
const LEVEL_ := 1.17 ## of the water

var level: Level
var full := 0.0 ## how much water there is
var stones := 0.0 ## how far the stones are up
var _water: MeshInstance3D
var _kerb: Node3D
var _front: CollisionShape3D
var _outer: Array[CollisionShape3D] = []
var _sides: Array[CollisionShape3D] = []
var _edge: CollisionShape3D
var _foam := MultiMesh.new()
var _spots: Array = []
var _t := 0.0
var _swell := 0.0
var _swell_v := 0.0
var _on := false


func build(l: Level) -> void:
	level = l
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_meta("soft", true)
	var res := 4.0
	var size := Vector2(RIGHT - LEFT, FRONT - BACK)
	var img := Image.create(int(size.x * res), int(size.y * res), false, Image.FORMAT_L8)
	for x in img.get_width():
		for y in img.get_height():
			var near := minf(minf(x, img.get_width() - 1 - x), minf(y, img.get_height() - 1 - y)) / res
			img.set_pixel(x, y, Color(clampf(1.0 - near / 0.9, 0.0, 1.0), 0, 0))
	var plane := PlaneMesh.new()
	plane.size = size
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	m.set_shader_parameter("shore", ImageTexture.create_from_image(img))
	m.set_shader_parameter("area", Vector4(LEFT, BACK, size.x, size.y))
	m.set_shader_parameter("flow", Vector3(0.12, 0, 0.30))
	m.set_shader_parameter("deep", Color(0.02, 0.20, 0.48))
	m.set_shader_parameter("mid", Color(0.04, 0.36, 0.66))
	m.set_shader_parameter("light", Color(0.30, 0.74, 0.92))
	_water = MeshInstance3D.new()
	_water.mesh = plane
	_water.material_override = m
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.position = Vector3((LEFT + RIGHT) * 0.5, 0.9, (BACK + FRONT) * 0.5)
	add_child(_water)
	# a low row of stones with things that the sea has left on them
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var b := []
	var x := LEFT - 0.35
	while x < RIGHT + 0.3:
		var w := r.randf_range(0.55, 0.95)
		var h := r.randf_range(0.32, 0.48)
		var c := Color(0.60, 0.58, 0.68).darkened(r.randf() * 0.22)
		b.append([Vector3(x + w * 0.5, h * 0.5, 0.72 + r.randf_range(-0.05, 0.05)), Vector3(w - 0.05, h, 0.46), c])
		if r.randf() < 0.30: # seaweed, shells and a starfish now and then
			b.append([Vector3(x + w * 0.5, h + 0.03, 0.74), Vector3(w * 0.6, 0.07, 0.34), Color(0.20, 0.56, 0.42).darkened(r.randf() * 0.2)])
		elif r.randf() < 0.25:
			b.append([Vector3(x + w * 0.5, h + 0.07, 0.76), Vector3(0.22, 0.14, 0.20), Color(1.0, 0.90, 0.80)])
			b.append([Vector3(x + w * 0.5, h + 0.16, 0.76), Vector3(0.12, 0.08, 0.12), Color(1.0, 0.72, 0.66)])
		elif r.randf() < 0.18:
			for d: Array in [[0.0, 0.16, 0.44, 0.13], [0.0, 0.0, 0.13, 0.36]]:
				b.append([Vector3(x + w * 0.5, h + 0.04, 0.74), Vector3(d[2], 0.08, d[3]), Color(1.0, 0.62, 0.22)])
		x += w
	for s: float in [LEFT - 0.22, RIGHT + 0.22]:
		var z := BACK
		while z < FRONT:
			var w := r.randf_range(0.55, 0.95)
			var h := r.randf_range(0.30, 0.44)
			b.append([Vector3(s, h * 0.5, z + w * 0.5), Vector3(0.46, h, w - 0.05), Color(0.60, 0.58, 0.68).darkened(r.randf() * 0.22)])
			z += w
	_kerb = Vox.node(b, 0.04)
	_kerb.position.y = 0.3
	add_child(_kerb)
	# foam where her arms lie in the water
	_foam.transform_format = MultiMesh.TRANSFORM_3D
	_foam.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(1, 0.10, 1)
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.vertex_color_is_srgb = true
	fm.roughness = 0.6
	fm.emission_enabled = true
	fm.emission = Color(0.30, 0.42, 0.55)
	fm.emission_energy_multiplier = 0.5
	box.material = fm
	_foam.mesh = box
	_foam.instance_count = 64
	for i in 64:
		var a := TAU * i / 64.0 + r.randf_range(-0.05, 0.05)
		_spots.append([a, r.randf_range(-0.25, 0.25), r.randf_range(0.14, 0.34), r.randf() * TAU])
		_foam.set_instance_color(i, FOAM[i % 2])
	var f := MultiMeshInstance3D.new()
	f.multimesh = _foam
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	f.custom_aabb = AABB(Vector3(LEFT, 0, BACK), Vector3(RIGHT - LEFT, 3, 12))
	f.name = "Foam"
	add_child(f)
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		n.set_meta("soft", true)
	var mid := (LEFT + RIGHT) * 0.5
	_front = _wall(Vector3(mid, 5.5, 0.62), Vector3(RIGHT - LEFT + 0.9, 9.0, 0.60))
	for x_: float in [LEFT - 0.22, RIGHT + 0.22]:
		_outer.append(_wall(Vector3(x_, 5.5, (BACK + FRONT) * 0.5), Vector3(0.5, 9.0, FRONT - BACK)))
	for x_: float in [WEST, EAST]: # in line with the rails
		_sides.append(_wall(Vector3(x_, 5.5, (BACK + 1.3) * 0.5), Vector3(0.3, 9.0, 1.3 - BACK)))
	_edge = _wall(Vector3(mid, 5.5, QUAY + 0.15), Vector3(EAST - WEST + 0.3, 9.0, 0.3))
	show_(0.0, HOME_, 0.0)


const HOME_ := Vector3(69, 1, -3.9)


func _wall(at: Vector3, size: Vector3) -> CollisionShape3D:
	var s := StaticBody3D.new()
	s.collision_layer = Level.UNSEEN
	s.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = size
	var c := CollisionShape3D.new()
	c.shape = box
	c.position = at
	c.disabled = true
	s.add_child(c)
	add_child(s)
	return c


## In or behind the stones, where only she may be.
static func inside(at: Vector3) -> bool: return at.z < KERB + 0.18 and at.z > BACK - 1.0 and at.x > WEST - 1.0 and at.x < EAST + 1.0


## Too far out on the quay. Whoever leans against the wall that is up already is not.
func beyond(at: Vector3) -> bool: return at.z > QUAY - (0.1 if _edge.get_meta("on", false) else 0.31)


## there: she is or was here, so nobody walks over the stones into her pool. front: the row across
## the room is up. fight: nobody leaves to the sides or to the edge of the quay either.
func walls(there: bool, front: bool, fight: bool) -> void:
	var mine := level.players.values().filter(func(p: Player): return p.local).map(func(p: Player): return p.global_position)
	var new_ := _set_wall(_front, front and not mine.any(inside)) # whoever is still behind it has to get out first
	for c in _outer:
		new_ = _set_wall(c, there) or new_
	for c in _sides:
		new_ = _set_wall(c, fight) or new_
	new_ = _set_wall(_edge, fight and not mine.any(beyond)) or new_
	if new_ and level.companion: # once for all of them, the map of a whole room is a lot of work
		level.companion.remap(Rect2(LEFT - 1.0, BACK, RIGHT - LEFT + 2.0, QUAY + 1.0 - BACK))


## True when it has changed.
func _set_wall(c: CollisionShape3D, on: bool) -> bool:
	if c.get_meta("on", false) == on:
		return false
	c.set_meta("on", on)
	c.set_deferred("disabled", not on)
	return true


## Water has been hit: it goes up and down for a while.
func rock(k: float) -> void: _swell_v += k


## In every picture. at: where she is, wet: how much of her lies in the water, 0 to 1
func show_(delta: float, at: Vector3, wet: float) -> void:
	_t += delta
	_swell_v += (-_swell * 60.0 - _swell_v * 2.6) * delta
	_swell += _swell_v * delta
	_kerb.visible = stones > 0.01
	_kerb.position.y = 1.0 - 0.75 * (1.0 - DigSite.pop(stones))
	_water.visible = full > 0.01
	_water.position.y = lerpf(0.93, LEVEL_, smoothstep(0.0, 1.0, full)) + clampf(_swell, -0.05, 0.12) + 0.012 * sin(_t * 1.3)
	var f: Node3D = get_node("Foam")
	f.visible = full > 0.5 and wet > 0.02
	if not f.visible:
		return
	for i in _spots.size():
		var s: Array = _spots[i]
		var a: float = s[0]
		var arm := pow(absf(cos(a * 4.0 + 0.4)), 3.0) # further out where an arm lies
		var r := (1.75 + 2.35 * arm + float(s[1]) + 0.10 * sin(_t * 1.7 + float(s[3]))) * wet
		var p := Vector3(at.x + cos(a) * r, _water.position.y + 0.02 + 0.015 * sin(_t * 2.6 + float(s[3])), at.z + sin(a) * r)
		var k: float = float(s[2]) * wet * (0.8 + 0.2 * sin(_t * 2.1 + float(s[3]) * 2.0))
		if p.z > FRONT - 0.1 or p.z < BACK + 0.1:
			k = 0.001
		_foam.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(s[3])).scaled(Vector3(k, 1, k)), p))


## Water flies up. k: 1 is a big splash
static func splash(l: Level, at: Vector3, k: float) -> void:
	StormFx.wave(l, Vector3(at.x, LEVEL_ - 0.05, at.z), 1.6 + 2.6 * k, 0.45 + 0.75 * k, FOAM)
	Fx.burst(l, Vector3(at.x, LEVEL_ + 0.1, at.z), {"size": 0.26, "amount": int(16 + 44 * k), "life": 0.7 + 0.6 * k, "speed": 4.0 + 7.5 * k, "spread": 42.0, "gravity": -17.0, "box": Vector3(0.6 + 1.2 * k, 0.05, 0.5 + 0.9 * k), "colors": FOAM})
	var n := int(26 + 30 * k)
	var reach := 2.6 + 3.2 * k
	var off := range(n).map(func(_i): return Vector2(randf_range(0.82, 1.10), randf_range(0.5, 1.0)))
	StormFx.swarm(l, Vector3(0, LEVEL_ + 0.03, 0), n, 0.34, [FOAM[0], FOAM[1]], 0.9 + 0.3 * k, func(i: int, t: float) -> Transform3D: # a ring of foam runs outward on the water
		var a := TAU * i / n
		var r: float = reach * (off[i] as Vector2).x * (1.0 - pow(1.0 - t, 2.2))
		var x := at.x + cos(a) * r
		var z := at.z + sin(a) * r
		var s: float = (off[i] as Vector2).y * sin(clampf(t * 1.1 + 0.12, 0.0, 1.0) * PI) if x > LEFT + 0.1 and x < RIGHT - 0.1 and z > BACK + 0.1 and z < FRONT - 0.1 else 0.0
		return Transform3D(Basis(Vector3.UP, a * 3.0).scaled(Vector3(maxf(s, 0.001), maxf(s * 0.35, 0.001), maxf(s, 0.001))), Vector3(x, 0.05 * sin(t * PI), z)))
