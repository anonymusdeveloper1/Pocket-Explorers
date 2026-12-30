class_name Fx
## Small voxel particle effects. Everything is cubes, so it matches the world.

static var _cube := {}


static func _mesh(size: float, glow := false) -> BoxMesh:
	var key := "%.3f%s" % [size, glow]
	if not _cube.has(key):
		var m := BoxMesh.new()
		m.size = Vector3.ONE * size
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.9
		if glow:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(1.5, 1.5, 1.5)
		m.material = mat
		_cube[key] = m
	return _cube[key]


## Blocks that drift about everywhere, like snow. Right in front of the camera a small
## one would look like a giant cube, so there they fade away.
static func shy(p: CPUParticles3D, from := 3.0, to := 7.0) -> CPUParticles3D:
	var m: BoxMesh = p.mesh.duplicate()
	var mat: StandardMaterial3D = m.material.duplicate()
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	mat.distance_fade_min_distance = from
	mat.distance_fade_max_distance = to
	m.material = mat
	p.mesh = m
	return p


static func _curve(points: Array) -> Curve:
	var c := Curve.new()
	for p: Vector2 in points:
		c.add_point(p)
	return c


static func _ramp(cols: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array()
	g.colors = PackedColorArray()
	var off := PackedFloat32Array()
	var pc := PackedColorArray()
	for i in cols.size():
		off.append(float(i) / maxf(cols.size() - 1, 1))
		pc.append(cols[i])
	g.offsets = off
	g.colors = pc
	return g


static func emitter(o: Dictionary) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _mesh(o.get("size", 0.14), o.get("glow", false))
	p.amount = o.get("amount", 12)
	p.lifetime = o.get("life", 0.7)
	p.one_shot = o.get("once", true)
	p.explosiveness = o.get("burst", 1.0 if p.one_shot else 0.0)
	p.direction = o.get("dir", Vector3.UP)
	p.spread = o.get("spread", 60.0)
	p.initial_velocity_min = o.get("speed", 3.0) * 0.6
	p.initial_velocity_max = o.get("speed", 3.0)
	p.gravity = Vector3(0, o.get("gravity", -9.0), 0)
	p.damping_min = o.get("damp", 0.0)
	p.damping_max = o.get("damp", 0.0)
	p.angle_max = 360.0
	p.particle_flag_rotate_y = true
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.25
	p.scale_amount_curve = _curve(o.get("shape", [Vector2(0, 0.7), Vector2(0.2, 1), Vector2(1, 0)]))
	if o.has("box"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = o.box
	if o.has("colors"):
		p.color_initial_ramp = _ramp(o.colors)
	if o.has("fade"):
		p.color_ramp = _ramp(o.fade)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func burst(at: Node, pos: Vector3, o: Dictionary) -> void:
	if at == null or not at.is_inside_tree():
		return
	var p := emitter(o)
	p.emitting = false
	at.add_child(p)
	p.global_position = pos
	p.reset_physics_interpolation()
	p.restart()
	p.emitting = true
	at.get_tree().create_timer(p.lifetime + 0.5).timeout.connect(p.queue_free)


static func dust(at: Node, pos: Vector3, amount := 8) -> void:
	burst(at, pos, {"size": 0.17, "amount": amount, "life": 0.5, "speed": 2.2, "spread": 80.0, "gravity": 1.0, "damp": 4.0, "box": Vector3(0.2, 0.02, 0.2), "colors": [Color(0.93, 0.88, 0.78), Color(0.72, 0.82, 0.45)]})


static func splash(at: Node, pos: Vector3) -> void:
	burst(at, pos, {"size": 0.22, "amount": 34, "life": 1.0, "speed": 7.0, "spread": 38.0, "gravity": -16.0, "box": Vector3(0.35, 0.05, 0.35), "colors": [Color(0.85, 0.98, 1), Color(0.25, 0.75, 0.95)]})
	ring(at, pos + Vector3(0, 0.12, 0), Color(0.9, 1, 1), 2.4)


static func sparkle(at: Node, pos: Vector3, col: Color, amount := 22) -> void:
	burst(at, pos, {"size": 0.13, "glow": true, "amount": amount, "life": 0.9, "speed": 4.5, "spread": 180.0, "gravity": -4.0, "damp": 2.0, "colors": [col, Color.WHITE, col.lightened(0.4)]})


static func confetti(at: Node, pos: Vector3) -> void:
	for k in 2:
		burst(at, pos + Vector3(k * 3.0 - 1.5, 0, 0), {"size": 0.17, "amount": 80, "life": 2.6, "speed": 11.0, "spread": 32.0, "gravity": -7.0, "damp": 1.5, "burst": 0.8, "colors": [Color(1, 0.75, 0.1), Color(0.97, 0.4, 0.36), Color(0.1, 0.78, 0.7), Color(0.66, 0.4, 0.95), Color.WHITE], "shape": [Vector2(0, 1), Vector2(0.7, 1), Vector2(1, 0)]})


## Small voxel hearts that rise and turn toward the camera.
static func hearts(at: Node, pos: Vector3, col: Color, amount := 2) -> void:
	if at == null or not at.is_inside_tree():
		return
	var q := 0.062
	var b := []
	for r: Array in [[-1, 2, 1], [1, 2, 1], [0, 0.5, 5, 2], [0, -1, 3], [0, -2, 1]]: # middle x and y, width and height, in squares
		b.append([Vector3(r[0], r[1], 0) * q, Vector3(r[2], r[3] if r.size() > 3 else 1, 1.4) * q, col, true])
	var cam := at.get_viewport().get_camera_3d()
	for i in amount:
		var n := Vox.node(b, 0.0)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		at.add_child(n)
		n.global_position = pos + Vector3(randf_range(-0.3, 0.3), randf_range(-0.1, 0.2), randf_range(-0.2, 0.2))
		n.rotation.y = cam.global_rotation.y if cam else 0.0
		n.scale = Vector3.ONE * 0.05
		var time := randf_range(0.9, 1.25)
		var tw := n.create_tween().set_parallel()
		tw.tween_property(n, "global_position", n.global_position + Vector3(randf_range(-0.35, 0.35), randf_range(0.8, 1.2), 0), time).set_delay(i * 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(n, "scale", Vector3.ONE * randf_range(0.9, 1.2), 0.22).set_delay(i * 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(n, "scale", Vector3.ONE * 0.02, 0.25).set_delay(i * 0.09 + time - 0.25)
		tw.chain().tween_callback(n.queue_free)


## Expanding square ring on the ground, for landings, pings and plates.
static func ring(at: Node, pos: Vector3, col: Color, size := 1.6, time := 0.45) -> void:
	if at == null or not at.is_inside_tree():
		return
	var b := []
	for i in 12:
		var a := TAU * i / 12.0
		b.append([Vector3(cos(a), 0, sin(a)) * 0.5, Vector3(0.12, 0.05, 0.12), Color.WHITE])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	var n := Vox.node(b, 0.0, m)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	at.add_child(n)
	n.global_position = pos
	n.scale = Vector3.ONE * 0.3
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "scale", Vector3(size, 1, size), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(n.queue_free)


static func fire() -> CPUParticles3D:
	var p := emitter({"size": 0.30, "glow": true, "once": false, "amount": 26, "life": 0.8, "speed": 1.9, "spread": 12.0, "gravity": 1.5, "box": Vector3(0.24, 0.05, 0.24), "fade": [Color(1, 0.92, 0.45), Color(1, 0.62, 0.12), Color(0.95, 0.28, 0.08)]})
	p.position.y = 0.25
	return p


static func mist(width: float) -> CPUParticles3D:
	return emitter({"size": 0.34, "once": false, "amount": int(width * 9), "life": 1.0, "speed": 2.4, "spread": 45.0, "gravity": -3.5, "box": Vector3(width * 0.5, 0.05, 0.25), "colors": [Color(0.86, 0.98, 1), Color(0.62, 0.90, 1)]})


## Slow glowing motes that drift over the level.
static func motes(area: Vector3, amount := 40) -> CPUParticles3D:
	var p := emitter({"size": 0.06, "glow": true, "once": false, "amount": amount, "life": 6.0, "speed": 0.35, "spread": 180.0, "gravity": 0.03, "box": area, "colors": [Color(1, 0.95, 0.6), Color(0.85, 1, 0.7)], "shape": [Vector2(0, 0), Vector2(0.3, 1), Vector2(0.7, 1), Vector2(1, 0)]})
	p.preprocess = 6.0
	return shy(p, 2.5, 5.0)


static func leaves(area: Vector3) -> CPUParticles3D:
	var p := emitter({"size": 0.11, "once": false, "amount": 16, "life": 7.0, "speed": 0.7, "spread": 60.0, "dir": Vector3(1, -0.4, 0.3), "gravity": -0.25, "box": area, "colors": [Color(0.62, 0.82, 0.2), Color(0.95, 0.75, 0.2)], "shape": [Vector2(0, 0), Vector2(0.1, 1), Vector2(0.9, 1), Vector2(1, 0)]})
	p.preprocess = 7.0
	return shy(p, 2.5, 5.0)
