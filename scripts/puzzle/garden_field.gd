class_name GardenField
extends SpotField
## The garden at night (MeadowLogic.Garden). Everybody's lantern lights the floor in its own way and in its own colour, at every
## moment, so one sees at once which flower opens and which animal wakes up.

const NIGHT := Color(0.13, 0.20, 0.27)
const KINDS := ["bunny", "mouse", "duck"]

var _tiles: MultiMeshInstance3D ## four small plates on every cell, for the colours of those who light it
var _now := PackedColorArray()
var _flowers: Array = [] ## [node, the bud, the open flower, its pips, how far it is open]
var _asleep: Array[Sleeper] = []


func g() -> MeadowLogic.Garden: return logic() as MeadowLogic.Garden


func _scenery() -> void:
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * (CELL * 0.5 - 0.10)
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	q.material = skin
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = spots.size() * 4
	_tiles = MultiMeshInstance3D.new()
	_tiles.multimesh = mm
	_tiles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tiles.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_tiles)


static func flower(large: bool) -> Array:
	var n := Node3D.new()
	var u := 1.35 if large else 0.95
	var stem := Color(0.16, 0.44, 0.36)
	n.add_child(Vox.node([[Vector3(0, 0.14, 0) * u, Vector3(0.14, 0.28, 0.14) * u, stem], [Vector3(0.20, 0.07, 0.05) * u, Vector3(0.30, 0.07, 0.18) * u, stem.lightened(0.1)], [Vector3(-0.18, 0.06, -0.07) * u, Vector3(0.28, 0.07, 0.18) * u, stem.lightened(0.05)]], 0.02))
	var dull := Color(0.42, 0.46, 0.66)
	var bud := Vox.node([[Vector3(0, 0.20, 0) * u, Vector3(0.30, 0.38, 0.30) * u, dull], [Vector3(0, 0.40, 0) * u, Vector3(0.20, 0.16, 0.20) * u, dull.lightened(0.12)], [Vector3(0, 0.06, 0) * u, Vector3(0.36, 0.14, 0.36) * u, stem.lightened(0.08)]], 0.03)
	bud.position.y = 0.26 * u
	n.add_child(bud)
	var b := [[Vector3(0, 0.12, 0) * u, Vector3(0.26, 0.20, 0.26) * u, Props.GOLD, true]]
	for i in 8:
		var a := TAU * i / 8.0
		var c := Color(0.62, 0.92, 1.0) if i % 2 else Color(0.90, 0.98, 1.0)
		var far := 0.34 if i % 2 else 0.30
		b.append([Vector3(cos(a) * far, 0.03 + 0.05 * (i % 2), sin(a) * far) * u, Vector3(0.24, 0.09, 0.24) * u, c, true])
		b.append([Vector3(cos(a) * (far + 0.16), 0.10 + 0.05 * (i % 2), sin(a) * (far + 0.16)) * u, Vector3(0.15, 0.09, 0.15) * u, c, true])
	var open := Vox.node(b, 0.0)
	open.position.y = 0.28 * u
	n.add_child(open)
	var pips := []
	if large:
		for i in 2:
			var p := Vox.node([[Vector3.ZERO, Vector3(0.17, 0.17, 0.17), Color.WHITE]], 0.0)
			p.position = Vector3(-0.17 + 0.34 * i, 1.35, 0)
			n.add_child(p)
			pips.append(p)
	return [n, bud, open, pips, 0.0]


static func bush_boxes(seed_: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return Props.heap(r, Vector3(0, 0.62, 0), Vector3(1.75, 1.35, 1.75), 6, 9, [Color(0.08, 0.24, 0.24), Color(0.14, 0.38, 0.32), Color(0.26, 0.54, 0.40)])


func _dress(instant: bool) -> void:
	_flowers.clear()
	_asleep.clear()
	var b := []
	for c in g().many():
		b.append([at(c) + Vector3(0, 0.02, 0), Vector3(CELL - 0.06, 0.06, CELL - 0.06), NIGHT.lightened(0.05 * ((c % g().w + c / g().w) % 2)), false, "moss"])
	b.append([Vector3(0, -0.01, 0), Vector3(g().w * CELL + 0.30, 0.06, g().h * CELL + 0.30), Color(0.30, 0.34, 0.46), false, "stone"])
	_base.add_child(Vox.node(b, 0.03))
	for i in g().cfg.bush.size():
		var n := Vox.node(bush_boxes(g().cfg.bush[i] + 5), 0.05)
		n.position = at(g().cfg.bush[i])
		rise(n, instant, 0.04 * i)
		block(g().cfg.bush[i], 1.45, 1.5)
	for i in g().cfg.flower.size():
		var f := flower(g().wants(i) > 1)
		f[0].position = at(g().cfg.flower[i])
		rise(f[0], instant, 0.2 + 0.05 * i)
		block(g().cfg.flower[i], 1.0 if g().wants(i) > 1 else 0.8, 1.0)
		_flowers.append(f)
	for i in g().cfg.asleep.size():
		var c: int = g().cfg.asleep[i]
		var s := Sleeper.new()
		s.level = level
		s.kind = KINDS[c % 3]
		s.coat = c / 3
		var n := Node3D.new()
		n.position = at(c) + Vector3(0, 0.05, 0)
		n.rotation.y = -0.5 + 0.25 * (c % 5)
		n.add_child(s)
		rise(n, instant, 0.3 + 0.05 * i)
		block(c, 0.9, 1.0)
		_asleep.append(s)
	_now.resize(_tiles.multimesh.instance_count)
	_now.fill(Color(0, 0, 0, 0))
	for i in _now.size():
		_tiles.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -40, 0)))


static func tint(k: int) -> Color: return Props.who_color(TeamLogic.FOUR[k]).lerp(Color(1.0, 0.95, 0.80), 0.18)


func _process(delta: float) -> void:
	if level.stage != get_meta("stage", -1) or _flowers.is_empty():
		return
	var over := not active()
	var by := {} # cell -> whose light falls on it
	for k in 4:
		for c: int in g().shine(k, live[k]):
			by[c] = by.get(c, []) + [k]
	var quick := 1.0 - exp(-13.0 * delta)
	for c in g().many():
		var on: Array = by.get(c, [])
		var bad: bool = c in g().cfg.asleep and not on.is_empty()
		for i in 4:
			var n := c * 4 + i
			var want := Color(0, 0, 0, 0)
			if not on.is_empty():
				want = tint(on[[0, 1, 1, 0][i] % on.size() if on.size() < 3 else i % on.size()])
				if bad and fmod(level.clock, 0.5) < 0.25:
					want = Color(1.0, 0.16, 0.12)
			var was := _now[n]
			if was.a < 0.004 and want.a == 0.0:
				continue
			var now := was.lerp(want, quick) if was.a > 0.004 or want.a == 0.0 else Color(want, 0.02).lerp(want, quick)
			_now[n] = now
			var there := at(c) + Vector3((i % 2 - 0.5) * CELL * 0.5, 0.062, (i / 2 - 0.5) * CELL * 0.5)
			_tiles.multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * maxf(now.a, 0.001)), there))
			_tiles.multimesh.set_instance_color(n, Color(now.r, now.g, now.b) * 0.92)
	for i in _flowers.size():
		var f: Array = _flowers[i]
		var light: int = (by.get(g().cfg.flower[i], []) as Array).size()
		var open := over or light >= g().wants(i)
		if open and f[4] == 0.0:
			Sfx.play("chime", 0.9 + 0.09 * i, -5.0, f[0].global_position)
			Fx.sparkle(level, f[0].global_position + Vector3(0, 0.7, 0), Color(0.75, 0.95, 1.0), 10)
		f[4] = move_toward(f[4], 1.0 if open else 0.0, delta * 4.0)
		var k := ease(f[4], 0.4)
		f[1].scale = Vector3.ONE * maxf(1.0 - k, 0.001)
		f[2].scale = Vector3(maxf(k, 0.001), maxf(k, 0.001), maxf(k, 0.001)) * (1.0 + (0.12 * sin(level.clock * 7.0 + i) if over else 0.0))
		for q in f[3].size():
			f[3][q].material_override = Vox.glow(Props.GOLD if light > q or over else Color(0.20, 0.20, 0.32), 2.2 if light > q or over else 0.06)
			f[3][q].rotation.y = level.clock * 1.6
	for i in _asleep.size():
		_asleep[i].wake(not over and by.has(g().cfg.asleep[i]))
