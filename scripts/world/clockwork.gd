class_name Clockwork
extends Ascent
## Challenge 11, Clockwork Tower. Orange has a grapple hook, Coral a hammer that
## turns the wheels of the clock, with Orange on them if need be. On the summit
## Ticktock waits for somebody to wind it up.

var _turning: Array = [] # [node, speed]
var _pendulum: Node3D
var _hands: Array[Node3D] = []
var _tick_t := 0.0
var _swing := 0.0


func _init() -> void:
	rule = "clock"
	back = int(Ticktock.BACK)
	tools = {"orange": "hook", "coral": "hammer"}
	look = {"floor": ["plank", "brass", "plank"], "cliff": "iron", "hill": "iron", "ledge": "brass", "top": "brass", "edge": "iron"}


func title() -> String: return "Clockwork Tower"


func _signs_low() -> void:
	Atmosphere.add(self, Vector3(-48, -26, 0), "clock")
	add_board("b0", Vector3(7.4, 1, -3.4), "Hook and wheels", "", [["Orange's hook flies up to 4 blocks in a line:"], ["to a gold ring, and he follows, or to Coral,"], ["and she comes to the block next to him."], ["Coral's hammer turns the wheel beside her"], ["a quarter. Whoever hangs on it turns along."]])


func _signs_tall() -> void:
	add_board("b2", Vector3(58.4, 16, -15.2), "Behind the clock face", "", [["Three walls, each higher than the last."], ["Green knobs are the only grips on a wheel."], ["Look where they will be after each quarter turn."], ["Coral can never turn the wheel she hangs on."], ["The hook needs a free grip next to Orange."]])


func _puzzle(at: Vector3) -> void:
	var m := Machines3.HeavyYard.new()
	m.begin(["heavy1", "heavy2", "heavy3"].map(func(k): return Gearplay.Heavy.from(pick(k))))
	m.view_area = Rect2(25, -20, 26, 16)
	m.view_scale = 1.72
	m.view_pull = 0.78
	add_part(m, "puzzle", at + Vector3(0.0, 0, -0.1))
	add_knob(m, "puzzle_r", at + Vector3(10.6, 0, 3.6), -1, "START OVER", "")
	add_board("b1", at + Vector3(-9.8, 0, -4.6), "Brass weights", "", [["Bring the gold weight to rest on the green plate."], ["A weight slides until something stops it."], ["Orange's hook pulls the nearest weight in his line"], ["toward him, Coral's hammer knocks it away from her."], ["The arrows show the way. Use the others as stops."]])


func climb_task(who: String) -> String:
	return "Hook rings, or pull your friend" if who == "orange" else "Turn the wheels for your friend"


func puzzle_task() -> String: return "Slide the gold weight onto green"


func hint(who: String) -> String:
	if fighting():
		return parts.boss.hint(who)
	return ["A knob moves one corner of the wheel with every hit. Count the hits until it is where your friend can use it.",
		"Where must something stand so that the gold weight stops on the plate? Bring another weight there first.",
		"Ask which ledge or ring Orange must reach so that Coral is exactly in his line. Pull her only when the block next to him is a grip."][mini(stage, 2)]


func _gear(at: Vector3, r: float, speed: float, c: Color) -> void:
	var b := []
	var n := int(r * 11)
	for k in n:
		var a := TAU * k / n
		b.append([Vector3(cos(a), sin(a), 0) * r, Vector3(0.55, 0.55, 0.5), c.darkened((k % 2) * 0.12), false, "metal"])
	for k in int(r * 3.0):
		var a := TAU * k / int(r * 3.0)
		b.append([Vector3(cos(a), sin(a), 0) * (r + 0.42), Vector3(0.6, 0.6, 0.42), c.darkened(0.2), false, "metal"])
	for k in 3:
		var a := PI * k / 3.0
		for s in int(r * 3.4):
			var q := -r + 0.4 + s * 0.6
			if absf(q) < r - 0.2:
				b.append([Vector3(cos(a), sin(a), 0) * q, Vector3(0.62, 0.62, 0.3), c.darkened(0.28), false, "metal"])
	b.append([Vector3.ZERO, Vector3(1.0, 1.0, 0.8), c.lightened(0.2), false, "metal"])
	var g := Vox.node(b, 0.04)
	g.position = at
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(g)
	_turning.append([g, speed * 0.6])


## The clock face: warm glass seen from inside, with hands that move.
func _face(at: Vector3, r: float) -> void:
	var b := []
	for x in range(-int(r), int(r) + 1):
		for y in range(-int(r), int(r) + 1):
			var d := Vector2(x, y).length()
			if d < r - 0.3:
				b.append([Vector3(x, y, 0), Vector3(0.94, 0.94, 0.2), Color(1.0, 0.84, 0.52).lerp(Color(1.0, 0.70, 0.36), d / r), true])
			elif d < r + 1.0:
				b.append([Vector3(x, y, 0.15), Vector3(1.0, 1.0, 0.7), Color(0.72, 0.48, 0.20), false, "metal"])
	var n := Vox.node(b, 0.0)
	n.position = at
	add_child(n)
	var m := []
	for k in 12:
		var a := TAU * k / 12.0
		m.append([Vector3(cos(a), sin(a), 0) * (r - 1.2) + Vector3(0, 0, 0.3), Vector3(0.5, 0.5, 0.3) if k % 3 else Vector3(0.9, 0.9, 0.3), Color(0.24, 0.15, 0.13)])
	var marks := Vox.node(m, 0.03)
	marks.position = at
	add_child(marks)
	for k in 2:
		var h := Vox.node([[Vector3(0, (r - 2.6 - k * 1.6) * 0.5, 0.5 + k * 0.2), Vector3(0.45, r - 2.2 - k * 1.6, 0.22), Color(0.22, 0.13, 0.13)], [Vector3(0, 0, 0.5 + k * 0.2), Vector3(0.9, 0.9, 0.3), Color(0.72, 0.48, 0.20)]], 0.03)
		h.position = at
		h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(h)
		_hands.append(h)
	add_child(Props.light(at + Vector3(0, 0, 4), Color(1.0, 0.76, 0.42), 2.6, 18.0))


func _scenery() -> void:
	var t := terrain
	t.paint(8, -5, 21, -2, "brass")
	t.paint(-3, 0, 9, 3, "iron")
	t.paint(25, -14, 51, -10, "plank")
	t.paint(52, -14, 62, -10, "brass")
	for x in range(-9, END + 6): # straight tower walls behind everything
		for z in range(-38, -4):
			var k := Vector2i(x, z)
			if t.cols[k][1] == look.hill:
				var top: int = high[1] + 12 if x < 52 else high[3] + 14
				if x >= 78 and z >= -21: # in front of the last room it is open, as everywhere on the side of the camera
					top = high[3] + 1 if z == -21 else high[3] - 1
				t.cols[k] = [top if z > -36 else top + 2, "iron"]


func _after_ground() -> void:
	var t := terrain
	t.water_y = -9.0
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var brass := Color(0.86, 0.60, 0.24)
	var copper := Color(0.78, 0.42, 0.26)
	for g: Array in [[Vector3(3.2, 11.0, -4.6), 3.4, 0.35, copper], [Vector3(-1.6, 5.2, -4.5), 2.2, -0.55, brass], [Vector3(22.2, 10.4, -4.6), 1.8, 0.6, brass], [Vector3(29.6, 24.6, -19.6), 3.0, 0.4, brass], [Vector3(34.6, 26.8, -19.5), 2.0, -0.6, copper], [Vector3(47.6, 24.4, -19.6), 2.8, -0.4, copper], [Vector3(56.2, 24.0, -16.6), 2.8, 0.4, brass], [Vector3(55.4, 31.4, -16.5), 3.6, -0.3, copper], [Vector3(57.0, 39.6, -16.6), 2.6, 0.45, brass], [Vector3(75.8, 26.0, -16.6), 2.2, 0.5, copper], [Vector3(76.4, 34.6, -16.5), 3.0, -0.35, brass]]:
		_gear(g[0], g[1], g[2], g[3])
	_face(Vector3(41.2, 25.6, -19.7), 4.0)
	_face(Vector3(84.0, 53.2, -30.7), 6.0)
	_pendulum = Node3D.new()
	_pendulum.position = Vector3(20.0, 27.0, -7.6)
	_pendulum.add_child(Vox.node([[Vector3(0, -5.0, 0), Vector3(0.3, 10.0, 0.3), brass.darkened(0.2)], [Vector3(0, -10.4, 0), Vector3(2.6, 2.0, 0.6), brass], [Vector3(0, -10.4, 0), Vector3(2.0, 2.6, 0.6), brass], [Vector3(0, -10.4, 0.35), Vector3(1.2, 1.2, 0.2), Color(1.0, 0.85, 0.5), true]], 0.05))
	_pendulum.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_pendulum)
	var b := []
	for x in range(-2, 90, 6): # beams and pipes along the walls
		var top: float = high[1] + 9.0 if x < 52 else high[3] + 10.0
		var z := -15.8 if x < 25 else (-19.8 if x < 52 else (back + 0.2 if x < 73 else -30.8))
		b.append([Vector3(x, top - 5.0, z), Vector3(0.6, 11.0, 0.6), Props.WOOD_D])
		b.append([Vector3(x + 3, top, z), Vector3(6.4, 0.6, 0.6), Props.WOOD])
		b.append([Vector3(x + 3, top - 1.4, z + 0.1), Vector3(6.2, 0.26, 0.26), copper, false, "metal"])
	for x in range(-2, 24, 5):
		b.append([Vector3(x, 8.2 if x < 8 or x > 20 else 15.6, -4.8), Vector3(5.0, 0.4, 0.4), copper, false, "metal"])
	add_child(Vox.node(b, 0.05))
	for c: Array in [[2.2, 1, 6.0, 1.0], [3.6, 1, 6.4, 0.7], [22.0, 1, 5.6, 1.1], [27.0, 16, -17.6, 1.0], [49.0, 16, -18.0, 0.9], [76.0, 16, -6.4, 1.1], [86.6, 46, -24.0, 1.0]]:
		var n := Props.crate(c[3])
		n.position = Vector3(c[0], c[1], c[2])
		n.rotation.y = r.randf()
		add_child(n)
	lanterns([Vector3(1.0, 1, -4.0), Vector3(12.0, 1, 6.6), Vector3(23.0, 1, 3.6), Vector3(26.4, 16, -18.6), Vector3(49.6, 16, -5.6), Vector3(29.0, 16, -5.6), Vector3(53.4, 16, -15.4), Vector3(76.2, 16, -9.6), Vector3(64.0, 16, -5.6), Vector3(53.0, 46, -22.0), Vector3(80.4, 46, -30.0)])
	var beetle := Ticktock.new()
	beetle.starts = Ticktock.draw_starts(rng)
	var state_ := Ticktock.first()
	state_.w = beetle.starts[0][0]
	state_.lanes = beetle.starts[0][1]
	boss_summit(beetle, Ticktock.HOME, state_, [Vector3(66.6, 46.05, -22.5), Vector3(64.0, 46.05, -22.5)], 73.4)
	parts.pack_boss.call_ = "The beetle has been wound up!"
	parts.pack_boss.won_ = "Now the clock is wound up. Well done!"
	for q: Vector3 in [Vector3(14.5, 8, 2), Vector3(38, 21, -10), Vector3(66, 24, -13), Vector3(66, 36, -14), Vector3(66, 50, -22)]:
		add_child(Props.light(q, Color(1.0, 0.80, 0.52), 1.5, 15.0))
		var m := Fx.motes(Vector3(11, 4, 5), 26)
		m.position = q
		add_child(m)


func _process(delta: float) -> void:
	super(delta)
	if _pendulum == null:
		return
	var was := _swing
	_swing += delta * 1.9
	_pendulum.rotation.z = sin(_swing) * 0.34
	if int(was / PI) != int(_swing / PI) and stage == 0:
		Sfx.play("tock", 1.0 if int(_swing / PI) % 2 else 0.88, 0.0, Vector3(20, 14, -6))
	for g: Array in _turning:
		(g[0] as Node3D).rotation.z += g[1] * delta
	_tick_t += delta * (14.0 if done else 1.0)
	for i in _hands.size():
		_hands[i].rotation.z = -floorf(_tick_t) * TAU / 60.0 * (1.0 if i % 2 == 0 else 0.4) - i


## The room behind the last gate is small and its walls are high: the two stand in front of the great clock
## face, and the camera as far back as the room allows.
func victory_spot(mid: Vector3) -> Vector3: return Vector3(84.6, mid.y, -29.2)
func camera_back(at: Vector3) -> Vector3: return Vector3(0, 0.7, 6.4) if done else super(at)
func _lift(at: Vector3) -> float: return 0.9 if done else super(at)


func finish_look() -> void:
	for i in 4:
		get_tree().create_timer(0.5 + i * 0.8).timeout.connect(func():
			if is_inside_tree():
				Sfx.play("bell", 0.5, 4.0))
