class_name PenguinPass
extends Team
## Penguin Pass, the fourth challenge for four: a baby penguin has to get home to its mother, thrown from friend to friend.
## Easy: once each, over holes and round pillars of ice. Medium: it is hungry and snaps fish on the way. Hard: wind takes it one
## place further. It begins on a bright afternoon and ends at night, under northern lights.

const WATER := 0.5
const DARK := [0.0, 0.62, 0.97] ## how dark it is in every stage
const IDS := ["toss1", "toss2", "toss3"]

var night: Dusk
var _lights: Array[MeshInstance3D] = [] ## the northern lights
var _family: Array[Chick] = [] ## behind the last gate


func title() -> String: return "Penguin Pass"


func seed_of(kind: String) -> int:
	var b: Array = TossLogic.SEEDS[kind]
	return b[rng.randi_range(0, b.size() - 1)]


func _build() -> void:
	rooms = [[0, 30, 0], [31, 61, 0], [62, 92, 0]]
	wall_kind = "ice"
	end_yaw = -0.12
	terrain.water_y = WATER
	Atmosphere.add(self, Vector3(-44, -46, 0), "ice")
	night = Dusk.new(self)
	night.quick = 0.25
	night.low = 0.34
	night.moon = 0.26
	add_child(night)
	for k in 3:
		floor_room(k, -8, 8, "snow")
		close_room(k, -8, 8)
	_toss(0, 15.5, [TossLogic.sized(6, 4, 1, 0, 2, 5, 3).make(seed_of("toss1")), TossLogic.sized(7, 5, 1, 0, 3, 8, 2).make(seed_of("toss2"))])
	add_board("b0", Vector3(4.2, 1, -5.4), "Home, little one", "", [["Throw the baby penguin into the nest of its mother."], ["Violet throws 1 far, Coral 2, Orange 3, Cobalt 4."], ["Somebody has to stand in the ring to catch it."], ["Each of you has to throw it once. Pillars are too high."]])
	_toss(1, 46.5, [TossLogic.sized(7, 5, 1, 1, 3, 8, 2).make(seed_of("toss3")), TossLogic.sized(7, 5, 1, 2, 3, 9, 2).make(seed_of("toss4"))])
	add_board("b1", Vector3(35.2, 1, -5.4), "Hungry", "", [["Now it is hungry: it wants every fish."], ["It snaps a fish when it flies over its hole."], ["Lost your way? Jump puts it down, and it starts again."]])
	_toss(2, 77.5, [TossLogic.sized(7, 5, 1, 2, 3, 8, 2, true).make(seed_of("toss5")), TossLogic.sized(7, 5, 2, 2, 3, 8, 6, true).make(seed_of("toss6"))])
	add_board("b2", Vector3(66.2, 1, -5.4), "Wind", "", [["The wind takes every throw one place further, its way."], ["The flags and the arrows show where it blows."], ["On the last ice everybody has to throw twice."]])
	_land()


func _toss(k: int, x: float, rounds: Array) -> void:
	_building = k
	var m := TossField.new()
	m.begin(rounds)
	m.view_area = rect(k)
	m.view_at = Vector3(x, 1, 0.2)
	m.view_scale = 1.84
	m.view_pull = 0.86
	add_part(m, IDS[k], Vector3(x, 1, 0))


func puzzle_done(s: int) -> bool: return parts[IDS[s]].solved()
func task(s: int, _who: String) -> String: return ["Throw the baby penguin home, everybody once", "First all the fish, then home", "Throw it home through the wind"][s]
func hint(_who: String) -> String: return ["Think backwards: from where can the last one reach the nest?", "Who has to throw so that it flies over the fish?", "Add the wind to every throw. With it one can get round a pillar."][mini(stage, 2)]


func _ready() -> void:
	super()
	for p: Player in players.values():
		NightLamp.give(p).night = night
	night.want = DARK[mini(stage, 2)]
	night.jump()


func _process(delta: float) -> void:
	super(delta)
	if cam:
		night.global_position = Vector3(cam.global_position.x, -2.0, 4.0)
	if not done:
		night.want = DARK[mini(stage, 2)]
	var u := 0.5 + 0.5 * sin(clock * 0.23) # green and violet by turns
	night.tint = Color(0.42, 0.74, 0.98).lerp(Color(0.60, 0.54, 1.0), u)
	if night.power > 0.5 and night.power == night.want:
		night._show()
	for i in _lights.size():
		var n := _lights[i]
		n.visible = night.power > 0.5
		n.position.x = night.global_position.x + (i - 1) * 9.0 + 3.0 * sin(clock * 0.17 + i * 2.0)
		(n.material_override as StandardMaterial3D).albedo_color.a = smoothstep(0.5, 0.95, night.power) * (0.42 + 0.22 * sin(clock * 0.5 + i * 1.7))


## The mother and all the babies you have brought home come waddling after you.
func finish_look() -> void:
	if not _family.is_empty():
		return
	for i in 7:
		var c := Chick.mother() if i == 0 else Chick.baby()
		c.level = self
		c.mood = "walk"
		add_child(c)
		c.global_position = Vector3(94.5 - 0.9 * i, 1.0, -4.6 - 0.3 * (i % 2))
		c.turn = PI * 0.5
		_family.append(c)
		var t := create_tween()
		t.tween_property(c, "global_position", Vector3(102.6 - 0.95 * i, 1.0, -4.6 - 0.35 * (i % 2)), 2.2 + 0.1 * i)
		t.tween_callback(func():
			c.mood = "wait"
			c.turn = 0.0
			c.cheer()
			c.peep())


func _land() -> void:
	var t := terrain
	finish_ground(-8, 8, "snow")
	var r := RandomNumberGenerator.new()
	r.seed = 1201
	for x in range(-8, 104):
		for z in range(-15, -8):
			t.put(x, z, 2 + int((-8 - z) * 0.7) + r.randi_range(0, 1) + (1 if (x / 6) % 3 == 0 else 0), "ice" if (x / 5 + z) % 3 == 0 else "snow")
	for x in range(-8, 0):
		for z in range(-8, 8):
			t.put(x, z, 1 if x >= -2 else 3 + mini(-3 - x, 3) + r.randi_range(0, 1), "snow")
	for x in range(-2, 93):
		t.put(x, 8, 2, "ice")
	barrier(-3, 7.95, 104, 8.2)
	t.build()
	var w := t.add_water(Rect2(-40, -30, 196, 70), Vector3(0.12, 0, 0.06))
	night.water = [w.material_override]
	lanterns([Vector3(1.4, 1, -6.6), Vector3(27.6, 1, 6.6), Vector3(33.0, 1, 6.6), Vector3(58.6, 1, -6.6), Vector3(64.0, 1, 6.6), Vector3(89.6, 1, -6.8)])
	var pines := []
	for q: Array in [[4.0, -10.4, 1.0], [15.0, -10.6, 0.9], [26.0, -10.2, 1.1], [39.0, -10.5, 0.95], [52.0, -10.3, 1.05], [68.0, -10.4, 1.0], [80.0, -10.5, 0.9], [98.0, -10.2, 1.1]]:
		pines.append(Transform3D(Basis(Vector3.UP, q[0]).scaled(Vector3.ONE * q[2]), Vector3(q[0], t.height(q[0], q[1]), q[1])))
	Props.scatter(self, Props.pine_mesh(true), pines)
	for i in 20: # crystals and lumps of ice
		var x := r.randf_range(-6.0, 100.0)
		var z := r.randf_range(-14.0, -9.0)
		var b := []
		for k in 4:
			var q := r.randf_range(0.5, 1.7)
			b.append([Vector3(r.randf_range(-0.5, 0.5), q * 0.5, r.randf_range(-0.4, 0.4)), Vector3(0.32, q, 0.32), Color(0.36, 0.76, 1.0).lightened(r.randf() * 0.25), i % 3 == 0, "ice"])
		var n := Vox.node(b, 0.0)
		n.position = Vector3(x, t.height(x, z), z)
		add_child(n)
	var flat := StandardMaterial3D.new() # northern lights: curtains far behind the hills
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	flat.disable_fog = true
	for i in 3:
		var g := Gradient.new()
		var c: Color = [Color(0.30, 1.0, 0.62), Color(0.35, 0.85, 1.0), Color(0.75, 0.50, 1.0)][i]
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.85, 1.0])
		g.colors = PackedColorArray([Color(c, 0.0), Color(c, 0.45), Color(c, 1.0), Color(c, 0.0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill_from = Vector2.ZERO
		tex.fill_to = Vector2(0, 1)
		tex.width = 8
		tex.height = 128
		var skin := flat.duplicate() as StandardMaterial3D
		skin.albedo_texture = tex
		var q := QuadMesh.new()
		q.size = Vector2(26.0, 13.0)
		var n := MeshInstance3D.new()
		n.mesh = q
		n.material_override = skin
		n.position = Vector3(0, 15.0 + i * 2.0, -46.0 - i * 3.0)
		n.rotation.y = -0.25 + 0.25 * i
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		n.set_meta("optional", true)
		add_child(n)
		_lights.append(n)
	Camp.decorate(self, t, Rect2(0, -8, 103, 16), 0.10, 61, func(x: float, z: float): return absf(z) < 3.6 or x > 92.0 or busy(x, z) or absf(z) < 6.6 and (x > 6.6 and x < 25.0 or x > 37.6 and x < 56.0 or x > 68.6 and x < 87.0), "snow")
	var m := Fx.motes(Vector3(48, 2.4, 7), 120)
	m.position = Vector3(48, 2.8, 0)
	add_child(m)
