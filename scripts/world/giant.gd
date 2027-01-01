class_name Giant
extends Ascent
## Challenge 13, Sleeping Giant. A stone giant has slept here for ages. Orange's
## sun blade bends the light that wakes his old stones, Coral's hook pulls. On his
## shoulder a smaller giant sleeps, Grum, who does not like to be woken.

const FACE := Vector3(81.5, 46, -37)

var _head: Node3D
var _lids: Array[Node3D] = []
var _mouth: Node3D
var _breath := 0.0
var _zs: Array = []


func _init() -> void:
	rule = "giant"
	back = int(Grum.BACK)
	tools = {"orange": "blade", "coral": "hook"}
	look = {"floor": ["mossy", "ruin", "ruin"], "cliff": "ruin", "hill": "mossy", "ledge": "mossy", "top": "mossy", "edge": "ruin"}


func title() -> String: return "Sleeping Giant"


func _signs_low() -> void:
	Atmosphere.add(self, Vector3(-36, -50, 0), "sunset")
	Atmosphere.clouds(self, Vector3(40, 16, 6), 60.0, 8)
	add_board("b0", Vector3(7.4, 1, -3.4), "Light and hook", "", [["Sunlight shines along some rows of the wall."], ["There, Orange can raise his blade and send it"], ["up or down. A crystal it hits wakes the stones"], ["with the same sign, as long as the light stays."], ["Coral's hook flies 4 blocks: to a gold ring she"], ["follows it, or to Orange, and he comes to her."]])


func _signs_tall() -> void:
	add_board("b2", Vector3(58.4, 16, -15.2), "On the giant's chest", "", [["Three walls, each higher than the last."], ["Two kinds of crystals wake two kinds of stones."], ["Pulling Orange away puts the light out, so stand"], ["on real rock first, Coral. And be quiet. He sleeps."]])


func _puzzle(at: Vector3) -> void:
	var m := Machines3.TotemPole.new()
	m.begin(["totem1", "totem2", "totem3"].map(func(k): return Gearplay.Totem.from(pick(k))))
	m.view_area = Rect2(25, -20, 26, 16)
	m.view_scale = 1.66
	m.view_pull = 0.72
	add_part(m, "puzzle", at + Vector3(0, 0, -0.6))
	add_knob(m, "puzzle_r", at + Vector3(9.8, 0, 2.6), -1, "START OVER", "")
	add_board("b1", at + Vector3(-9.0, 0, -4.0), "The totem", "", [["Stack the faces like the small totem."], ["Orange cuts: the top 2 or top 3 turn over,"], ["so their order is reversed."], ["Coral pulls out the lowest 1 or 2"], ["and drops them on top, in the same order."]])


func climb_task(who: String) -> String:
	return "Send the light to the crystals" if who == "orange" else "Climb the stones, then pull Orange"


func puzzle_task() -> String: return "Stack the totem like the small one"


func hint(who: String) -> String:
	if fighting():
		return parts.boss.hint(who)
	return ["The light only works where Orange hangs. So Coral goes first over the stones, finds real rock, and then brings Orange up.",
		"The hook never changes who sits next to whom, except at the ends. The blade swaps neighbours. Fix one pair at a time and turn it out of the way.",
		"Look for the row with sunlight and a crystal straight above or below. Where must Orange hang for each colour?"][mini(stage, 2)]


func _scenery() -> void:
	var t := terrain
	t.paint(8, -5, 21, -2, "ruin")
	t.paint(-3, 0, 9, 3, "ruin")
	t.paint(25, -20, 51, -18, "mossy")
	t.paint(52, -8, 78, -4, "mossy")
	for x in range(68, 96): # the shoulder line behind the summit stays low, so his face shows
		for z in range(-38, -31):
			if x >= 74 or z < back:
				t.put(x, z, 47, "mossy")
	for x in range(57, 68): # behind Grum there is only the evening sky
		for z in range(-38, back):
			t.put(x, z, 47 if (x * 7 + z * 3) % 5 else 48, "mossy")
	for x in range(25, 52): # an arm lies along the back of the totem place
		for z in range(-30, -20):
			var h := 24 - absi(z + 25) / 2
			t.put(x, z, h, "ruin" if (x * 3 + z) % 5 else "mossy")


func _after_ground() -> void:
	var t := terrain
	t.water_y = -0.6
	var w := t.add_water(Rect2(-40, -10, 160, 60), Vector3(0.2, 0, 0.2))
	var wm := w.material_override as ShaderMaterial
	wm.set_shader_parameter("deep", Color(0.20, 0.26, 0.52))
	wm.set_shader_parameter("mid", Color(0.52, 0.44, 0.66))
	wm.set_shader_parameter("light", Color(1.0, 0.76, 0.62))
	Horizon.add(self, t, "ruin", 8)
	_giant()
	var r := RandomNumberGenerator.new()
	r.seed = 13
	var b := []
	for x: float in [27.5, 33.0, 44.0, 49.5]: # broken columns
		var h := r.randf_range(2.2, 5.0)
		b.append([Vector3(x, 16.25, -18.8), Vector3(1.5, 0.5, 1.5), Color(0.72, 0.70, 0.60)])
		b.append([Vector3(x, 16.5 + h * 0.5, -18.8), Vector3(1.0, h, 1.0), Color(0.80, 0.78, 0.66)])
		b.append([Vector3(x, 16.5 + h, -18.8), Vector3(1.4, 0.4, 1.4), Color(0.72, 0.70, 0.60)])
	for q: Array in [[1.5, 1, 6.4, 2.6], [22.4, 1, 6.2, 3.4], [22.0, 1, -3.4, 4.2]]:
		b.append([Vector3(q[0], q[1] + q[3] * 0.5, q[2]), Vector3(1.0, q[3], 1.0), Color(0.80, 0.78, 0.66)])
		b.append([Vector3(q[0], q[1] + 0.2, q[2]), Vector3(1.5, 0.4, 1.5), Color(0.72, 0.70, 0.60)])
	add_child(Vox.node(b, 0.07))
	for i in 26: # moss, bushes and old trees on his body
		var x := r.randf_range(-7, 92)
		var z := r.randf_range(-34, 6)
		var h := t.height(x, z)
		if h < 1 or not is_nan(walk_height(x, z)) or z > -4 and x > 24 or x > 66 and z < -30:
			continue
		var n := MeshInstance3D.new()
		n.mesh = Props.bush_mesh() if i % 3 else Props.tree_mesh(i % 3)
		n.position = Vector3(x, h, z)
		n.scale = Vector3.ONE * r.randf_range(0.9, 1.6)
		add_child(n)
	lanterns([Vector3(1.0, 1, -4.0), Vector3(12.0, 1, 6.8), Vector3(26.4, 16, -18.0), Vector3(49.6, 16, -5.6), Vector3(53.4, 16, -15.4), Vector3(76.2, 16, -5.6), Vector3(54, 46, -22.4), Vector3(80.4, 46, -30.0)])
	Camp.decorate(self, t, Rect2(-3, -5, 27, 13), 0.24, 29, func(x: float, z: float): return not free_spot(x, z, 1.2) or z > -0.4 and z < 3.2 and x < 9, "mossy")
	Camp.decorate(self, t, Rect2(79, -31, 11, 10), 0.30, 30, func(x: float, z: float): return x < 81.0 and z < -23.5 or absf(z + 26.0) < 1.6, "mossy")
	for q: Vector3 in [Vector3(14, 6, 1), Vector3(38, 20, -11), Vector3(66, 26, -13), Vector3(68, 50, -26)]:
		var m := Fx.motes(Vector3(12, 4, 6), 40)
		m.position = q
		add_child(m)
	_summit()
	for i in 3: # sleepy letters
		var l := Glyphs.label("Z", 1.2 + i * 0.4, Color(1.0, 0.95, 0.80))
		add_child(l)
		_zs.append([l, i / 3.0])


## Grum, and the two columns with the crystals.
func _summit() -> void:
	var b := []
	for q: Vector3 in Grum.CRYSTAL:
		var s := Color(0.80, 0.78, 0.66)
		b.append([Vector3(q.x, 46.2, q.z), Vector3(1.0, 0.4, 1.0), s.darkened(0.12)])
		b.append([Vector3(q.x, 47.4, q.z), Vector3(0.52, 2.0, 0.52), s]) # slim, so nobody is hidden behind it
		b.append([Vector3(q.x, 48.5, q.z), Vector3(0.94, 0.3, 0.94), s.darkened(0.10)])
	add_child(Vox.node(b, 0.06))
	var g := Grum.new()
	g.sets = Grum.draw_sets(rng)
	var state_ := Grum.first()
	state_.merge(Grum.fresh(g.sets[0]), true)
	boss_summit(g, Grum.HOME, state_, [Vector3(63.0, 46.05, -23.1), Vector3(65.4, 46.05, -22.4)])
	parts.pack_boss.call_ = "The heap of stones wakes up!"
	parts.pack_boss.won_ = "He sleeps again. Sweet dreams!"


## Where the sun disc ends up: on the forehead of the big one.
func brow() -> Vector3: return FACE + Vector3(0, 10.2, 5.2)


## His head behind the summit, his hands left and right of the big wall.
func _giant() -> void:
	var s := Color(0.62, 0.62, 0.54)
	var m := Color(0.36, 0.56, 0.26)
	_head = Node3D.new()
	_head.position = FACE
	var b := [[Vector3(0, 6.0, 0), Vector3(13.0, 10.5, 8.0), s], [Vector3(0, 6.2, 0.6), Vector3(11.4, 9.0, 8.0), s.lightened(0.06)], [Vector3(0, 11.6, -0.2), Vector3(12.0, 2.0, 7.4), m], [Vector3(-3.4, 12.8, 0.2), Vector3(4.0, 1.6, 4.4), m.lightened(0.08)], [Vector3(3.0, 12.7, -0.6), Vector3(5.0, 1.4, 4.0), m.darkened(0.08)],
		[Vector3(0, 8.9, 4.7), Vector3(10.4, 1.0, 1.0), s.darkened(0.18)], [Vector3(0, 5.6, 5.2), Vector3(2.2, 3.2, 1.8), s.lightened(0.1)], [Vector3(0, 4.4, 5.6), Vector3(3.0, 1.0, 1.6), s.lightened(0.04)], [Vector3(-6.9, 6.2, 0.4), Vector3(1.4, 3.6, 2.4), s.darkened(0.08)], [Vector3(6.9, 6.2, 0.4), Vector3(1.4, 3.6, 2.4), s.darkened(0.08)],
		[Vector3(0, 0.9, 3.6), Vector3(9.0, 1.8, 2.6), m.darkened(0.05)], [Vector3(-3.2, 0.2, 4.2), Vector3(2.4, 2.4, 2.0), m], [Vector3(2.6, 0.0, 4.4), Vector3(3.0, 2.6, 2.0), m.lightened(0.06)], [Vector3(-4.4, 4.4, 4.7), Vector3(1.8, 0.8, 0.3), Color(0.86, 0.60, 0.50)], [Vector3(4.4, 4.4, 4.7), Vector3(1.8, 0.8, 0.3), Color(0.86, 0.60, 0.50)]]
	for e: float in [-1.0, 1.0]: # eyes under heavy lids
		b.append([Vector3(e * 3.0, 7.2, 4.62), Vector3(2.4, 1.5, 0.2), Color(0.10, 0.10, 0.14)])
		b.append([Vector3(e * 3.0, 7.2, 4.76), Vector3(1.2, 1.2, 0.2), Color(1.0, 0.84, 0.40), true])
	_head.add_child(Vox.node(b, 0.16))
	for e: float in [-1.0, 1.0]:
		var lid := Vox.node([[Vector3(0, -0.8, 0.2), Vector3(2.7, 1.8, 0.5), s.darkened(0.06)], [Vector3(0, -1.66, 0.3), Vector3(2.7, 0.24, 0.6), s.darkened(0.3)]], 0.08)
		lid.position = Vector3(e * 3.0, 8.1, 4.7)
		_head.add_child(lid)
		_lids.append(lid)
	_mouth = Vox.node([[Vector3.ZERO, Vector3(3.4, 0.36, 0.3), Color(0.22, 0.18, 0.20)]], 0.04)
	_mouth.position = Vector3(0, 2.7, 4.7)
	_head.add_child(_mouth)
	_head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_head)
	var h := []
	for q: float in [-1.0, 1.0]: # fingers over the edge of the first ledge
		for i in 4:
			h.append([Vector3(MID[2] + q * (7.6 + i * 1.35), 24.6, -16.4), Vector3(1.2, 1.6, 2.2), s.lightened(0.04 * (i % 2))])
			h.append([Vector3(MID[2] + q * (7.6 + i * 1.35), 23.2, -15.7), Vector3(1.1, 1.8, 0.9), s.darkened(0.06)])
	add_child(Vox.node(h, 0.12))


func _process(delta: float) -> void:
	super(delta)
	if _head == null:
		return
	_breath += delta
	var a := sin(_breath * TAU / 7.0) # in time with the snoring in amb_giant
	_head.position.y = FACE.y + a * 0.22
	_head.scale = Vector3(1.0, 1.0 + a * 0.012, 1.0)
	for q: Array in _zs:
		q[1] = fmod(q[1] + delta * 0.22, 1.0)
		var l: Label3D = q[0]
		l.visible = not done
		l.position = FACE + Vector3(4.0 + q[1] * 4.0 + sin(q[1] * 9.0) * 0.4, 6.0 + q[1] * 7.0, 5.4)
		l.modulate.a = sin(q[1] * PI)
		l.outline_modulate.a = l.modulate.a


## He wakes up and smiles.
func finish_look() -> void:
	Sfx.play("giant_wake", 1.0, 0.0)
	shake(0.4)
	for lid in _lids:
		lid.create_tween().tween_property(lid, "position:y", 9.6, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT).set_delay(0.4)
	var smile := Vox.node([[Vector3(0, -0.5, 0), Vector3(3.2, 0.5, 0.3), Color(0.22, 0.18, 0.20)], [Vector3(-1.9, -0.1, 0), Vector3(0.7, 0.6, 0.3), Color(0.22, 0.18, 0.20)], [Vector3(1.9, -0.1, 0), Vector3(0.7, 0.6, 0.3), Color(0.22, 0.18, 0.20)]], 0.04)
	smile.position = _mouth.position
	get_tree().create_timer(1.4).timeout.connect(func():
		if is_inside_tree():
			_mouth.visible = false
			_head.add_child(smile))
