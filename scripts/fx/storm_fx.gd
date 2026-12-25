class_name StormFx
## Effects of the storm eagle, all made of blocks: lightning, shock waves that lift the
## floor, cracks, gusts and feathers. Each one cleans up after itself.

const BOLT := Color(0.62, 1.85, 2.4) ## brighter than white, so it glows
const GOLD := Color(2.2, 1.5, 0.45)
const SNOW := [Color(0.96, 0.98, 1.0), Color(0.80, 0.86, 0.96), Color(0.62, 0.68, 0.82)]
const FEATHERS := [Color(0.09, 0.16, 0.38), Color(0.16, 0.36, 0.66), Color(0.33, 0.60, 0.88), Color(0.94, 0.96, 1.0)]


static func _light(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	m.disable_fog = true
	return m


static func _bare(at: Node, n: GeometryInstance3D, pos: Vector3) -> void:
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.top_level = true
	at.add_child(n)
	n.global_transform = Transform3D(Basis.IDENTITY, pos)


# --- Lightning -----------------------------------------------------------------------------------

static func _zigzag(a: Vector3, b: Vector3, wild: float) -> PackedVector3Array:
	var p := PackedVector3Array([a, b])
	var by := a.distance_to(b) * wild
	while p.size() < 4 or p[0].distance_to(p[1]) > 0.55 and p.size() < 34:
		var q := PackedVector3Array()
		for i in p.size() - 1:
			q.append(p[i])
			q.append((p[i] + p[i + 1]) * 0.5 + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * by)
		q.append(p[-1])
		p = q
		by *= 0.52
	return p


static func _rods(m: ImmediateMesh, p: PackedVector3Array, thick: float) -> void:
	for i in p.size() - 1:
		var d := p[i + 1] - p[i]
		if d.length() < 0.01:
			continue
		var side := d.cross(Vector3.UP if absf(d.normalized().y) < 0.9 else Vector3.RIGHT).normalized() * thick * 0.5
		var up := side.cross(d).normalized() * thick * 0.5
		var c := [side + up, side - up, -side - up, -side + up]
		for k in 4:
			var u: Vector3 = c[k]
			var w: Vector3 = c[(k + 1) % 4]
			for v: Vector3 in [p[i] + u, p[i + 1] + u, p[i + 1] + w, p[i] + u, p[i + 1] + w, p[i] + w]:
				m.surface_add_vertex(v)


## Lightning from a to b. It flickers a few times and is gone.
static func bolt(at: Node, a: Vector3, b: Vector3, thick := 0.12, forks := 2, times := 3, col := BOLT) -> void:
	if at == null or not at.is_inside_tree() or a.distance_to(b) < 0.1:
		return
	var m := ImmediateMesh.new()
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = _light(col)
	_bare(at, n, Vector3.ZERO)
	var way := [_zigzag(a, b, 0.13)]
	var draw := func(k: float):
		m.clear_surfaces()
		m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in way.size():
			_rods(m, way[i], maxf(thick * k * (1.0 if i == 0 else 0.5), 0.004))
		m.surface_end()
	var anew := func():
		way.clear()
		way.append(_zigzag(a, b, 0.13))
		var main: PackedVector3Array = way[0]
		for f in forks:
			var s: Vector3 = main[randi_range(main.size() / 5, main.size() * 3 / 4)]
			var out := (b - a).normalized() * a.distance_to(b) * randf_range(0.12, 0.28) + Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1)) * a.distance_to(b) * 0.16
			way.append(_zigzag(s, s + out, 0.16))
		draw.call(1.0)
	var t := n.create_tween()
	for i in times:
		t.tween_callback(anew)
		t.tween_interval(0.045)
	t.tween_method(draw, 1.0, 0.0, 0.13)
	t.tween_callback(n.queue_free)


## A short light, for strikes and hard hits.
static func glare(at: Node, pos: Vector3, col := Color(0.6, 0.9, 1.0), power := 6.0, reach := 9.0, time := 0.3) -> void:
	if at == null or not at.is_inside_tree():
		return
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = power
	l.omni_range = reach
	l.shadow_enabled = false
	l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	l.top_level = true
	at.add_child(l)
	l.global_position = pos
	var t := l.create_tween()
	t.tween_property(l, "light_energy", 0.0, time).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)


# --- Blocks --------------------------------------------------------------------------------------

## Many blocks whose places a function works out: move.call(number, 0 to 1) -> Transform3D
static func swarm(at: Node, pos: Vector3, count: int, size: float, cols: Array, time: float, move: Callable, glow := false) -> void:
	if at == null or not at.is_inside_tree():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Fx._mesh(size, glow)
	mm.instance_count = count
	for i in count:
		mm.set_instance_color(i, cols[randi() % cols.size()])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.custom_aabb = AABB(Vector3(-9, -3, -9), Vector3(18, 12, 18))
	_bare(at, n, pos)
	var set_ := func(t: float):
		for i in count:
			mm.set_instance_transform(i, move.call(i, t))
	set_.call(0.0)
	var t := n.create_tween()
	t.tween_method(set_, 0.0, 1.0, time)
	t.tween_callback(n.queue_free)


## The floor jumps up in rings that run outward.
static func wave(at: Node, pos: Vector3, reach := 3.6, high := 0.75, cols: Array = SNOW) -> void:
	var spots: Array[Vector3] = [] # direction x, distance, direction z
	for ring in int(reach / 0.62):
		var r := 0.62 + ring * 0.62
		var n := int(TAU * r / 0.52)
		for i in n:
			var a := TAU * (i + randf() * 0.4) / n
			spots.append(Vector3(cos(a), r + randf_range(-0.12, 0.12), sin(a)))
	var turn := range(spots.size()).map(func(_i): return Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5)))
	swarm(at, pos, spots.size(), 0.40, cols, 0.62, func(i: int, t: float) -> Transform3D:
		var s := spots[i]
		var u := clampf(t * 1.9 - s.y / reach * 0.85, 0.0, 1.0)
		var up := sin(u * PI) * high * (1.15 - s.y / reach)
		return Transform3D(Basis.from_euler(turn[i] * Vector3(u, 1, u)).scaled(Vector3.ONE * (0.55 + 0.45 * sin(u * PI)) if u > 0.0 and u < 1.0 else Vector3.ONE * 0.001), Vector3(s.x * s.y, up - 0.18, s.z * s.y)))


## Snow blown away in a circle, under strong wings.
static func gust(at: Node, pos: Vector3, reach := 2.6, strength := 1.0) -> void:
	var n := int(16 + 12 * strength)
	var rnd := range(n).map(func(_i): return Vector3(randf(), randf(), randf()))
	swarm(at, pos, n, 0.20, SNOW, 0.55, func(i: int, t: float) -> Transform3D:
		var q: Vector3 = rnd[i]
		var a := TAU * i / n + q.x * 0.5 + t * 0.5
		var r := lerpf(0.5, reach * (0.7 + q.y * 0.5), 1.0 - pow(1.0 - t, 2.4))
		var k := sin(clampf(t * 1.05, 0.0, 1.0) * PI) * (0.5 + q.z) * strength
		return Transform3D(Basis(Vector3.UP, a * 2.0).scaled(Vector3.ONE * maxf(k, 0.001)), Vector3(cos(a) * r, 0.06 + (0.15 + q.z * 0.45) * sin(t * PI), sin(a) * r)))


## Blocks of light that fly to a point while strength is gathered.
static func gather(at: Node, pos: Vector3, reach := 3.0, time := 0.5) -> void:
	var from := range(14).map(func(_i): return Vector3(randf_range(-1, 1), randf_range(-0.7, 1), randf_range(-1, 1)).normalized() * reach * randf_range(0.6, 1.0))
	swarm(at, pos, 14, 0.13, [Color(0.35, 0.95, 1.0), Color.WHITE], time, func(i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, t * 9.0).scaled(Vector3.ONE * (0.2 + t) * (1.0 if t < 0.98 else 0.0)), (from[i] as Vector3).rotated(Vector3.UP, t * 1.6) * (1.0 - t * t)), true)


## A ring of light in all directions, for a hit that counts.
static func burst(at: Node, pos: Vector3, cols: Array, count := 30, reach := 3.4, size := 0.17) -> void:
	var way := range(count).map(func(i): return Vector3(cos(TAU * i / count), sin(TAU * i / count), randf_range(-0.5, 0.5)).normalized() * randf_range(0.7, 1.1))
	swarm(at, pos, count, size, cols, 0.6, func(i: int, t: float) -> Transform3D:
		var k := 1.0 - pow(1.0 - t, 3.0)
		return Transform3D(Basis(Vector3(1, 1, 0).normalized(), t * 8.0 + i).scaled(Vector3.ONE * (1.0 - t)), (way[i] as Vector3) * reach * k - Vector3(0, t * t * 0.9, 0)), true)


static func debris(at: Node, pos: Vector3, amount := 26, speed := 8.5) -> void:
	Fx.burst(at, pos + Vector3(0, 0.2, 0), {"size": 0.24, "amount": amount, "life": 1.0, "speed": speed, "spread": 52.0, "gravity": -19.0, "box": Vector3(0.8, 0.05, 0.8), "colors": SNOW + [Color(0.42, 0.44, 0.56)]})
	Fx.burst(at, pos + Vector3(0, 0.1, 0), {"size": 0.34, "amount": amount, "life": 0.75, "speed": 4.6, "spread": 88.0, "gravity": 1.4, "damp": 5.0, "box": Vector3(1.0, 0.05, 1.0), "colors": [Color(0.98, 0.99, 1.0), Color(0.86, 0.91, 0.98)]})


static func feathers(at: Node, pos: Vector3, amount := 12, speed := 5.0) -> void:
	if at == null or not at.is_inside_tree():
		return
	var p := Fx.emitter({"amount": amount, "life": 2.8, "speed": speed, "spread": 180.0, "gravity": -1.5, "damp": 3.4, "box": Vector3(0.7, 0.5, 0.4), "colors": FEATHERS, "shape": [Vector2(0, 1), Vector2(0.8, 1), Vector2(1, 0)]})
	var m := BoxMesh.new()
	m.size = Vector3(0.13, 0.025, 0.44)
	m.material = (Fx._mesh(0.2) as BoxMesh).material
	p.mesh = m
	p.angular_velocity_min = -260.0
	p.angular_velocity_max = 260.0
	p.emitting = false
	at.add_child(p)
	p.global_position = pos
	p.reset_physics_interpolation()
	p.restart()
	p.emitting = true
	at.get_tree().create_timer(3.4).timeout.connect(p.queue_free)


static var _split: Array = [] ## the pieces of the cracks: seven arms, each dark and glowing


## Builds what is needed in the first moment of a strike, while the level is still loading.
static func prepare() -> void:
	if not _split.is_empty():
		return
	for arm in 7:
		var b := []
		var g := []
		var x := 0.0
		var z := 0.25
		var long := 2.6 * randf_range(0.6, 1.0)
		while z < long:
			var d := randf_range(0.26, 0.44)
			var w := lerpf(0.17, 0.05, z / long)
			b.append([Vector3(x, 0, z + d * 0.5), Vector3(w, 0.02, d), Color.WHITE])
			g.append([Vector3(x, 0.012, z + d * 0.5), Vector3(w * 0.45, 0.02, d), Color.WHITE])
			z += d
			var side := randf_range(-0.20, 0.20)
			b.append([Vector3(x + side * 0.5, 0, z), Vector3(absf(side) + w, 0.02, w), Color.WHITE])
			x += side
		_split.append([Vox.mesh(b, 0.0), Vox.mesh(g, 0.0)])


## Cracks in the floor with a last glow in them; they close after a while.
static func cracks(at: Node, pos: Vector3, reach := 2.6, hot := Color(0.35, 1.5, 2.0), cold := Color(0.20, 0.23, 0.36)) -> void:
	if at == null or not at.is_inside_tree():
		return
	prepare()
	var hub := Node3D.new()
	hub.top_level = true
	at.add_child(hub)
	hub.global_position = pos + Vector3(0, 0.012, 0)
	hub.scale = Vector3(reach / 2.6, 1, reach / 2.6)
	var turn := randf() * TAU
	var first := randi() % 7
	var glow := _light(hot)
	var dark := _light(cold)
	for arm in 7:
		for k in 2:
			var n := MeshInstance3D.new()
			n.mesh = _split[(arm + first) % 7][k]
			n.material_override = glow if k else dark
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			n.rotation.y = turn + TAU * arm / 7.0 + randf_range(-0.2, 0.2)
			hub.add_child(n)
			n.scale = Vector3(1, 1, 0.1)
			var t := n.create_tween()
			t.tween_property(n, "scale:z", 1.0, 0.10).set_ease(Tween.EASE_OUT)
			t.tween_interval(0.5 if k else 1.9)
			t.tween_property(n, "scale:x", 0.01, 0.45 if k else 0.7)
	at.get_tree().create_timer(3.4).timeout.connect(hub.queue_free)
