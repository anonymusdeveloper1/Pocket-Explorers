class_name Falls
extends Ascent
## Challenge 10, Frozen Falls. Orange carries a round shield, Coral a frost
## staff. Water becomes ice to climb on, but only a few blocks stay frozen. On the
## summit Tundro, the mammoth, sleeps under a heap of snow.

var _penguins: Array = []


func _init() -> void:
	rule = "falls"
	tools = {"orange": "shield", "coral": "staff"}
	look = {"floor": ["snow", "frost", "snow"], "cliff": "ice", "hill": "ice", "ledge": "snow", "top": "snow", "edge": "frost"}


func title() -> String: return "Frozen Falls"


func _signs_low() -> void:
	Atmosphere.add(self, Vector3(-46, -30, 0), "ice")
	Atmosphere.clouds(self, Vector3(40, 16, 6), 60.0, 6)
	add_board("b0", Vector3(7.4, 1, -3.4), "Ice and shield", "", [["Coral freezes flowing water in line with her."], ["Only 2 blocks stay frozen. A new one melts the"], ["oldest. The numbers show which goes first: 1."], ["Ice falls below the red and white marks. Coral may"], ["only be there below Orange's raised shield."], ["Orange cannot move while he holds it up."]])


func _signs_tall() -> void:
	add_board("b2", Vector3(58.4, 16, -15.2), "The great fall", "", [["Three walls, each higher than the last."], ["The first wall keeps 3 blocks frozen,"], ["the other two only 2. Number 1 melts first."], ["Nothing melts while someone hangs on it:"], ["the staff refuses. Move your friend first."]])


func _puzzle(at: Vector3) -> void:
	var m := Machines3.FrostFloor.new()
	m.begin(["frost1", "frost2", "frost3"].map(func(k): return Gearplay.Frost.from(pick(k))))
	m.view_area = Rect2(25, -20, 26, 16)
	m.view_scale = 1.62
	m.view_pull = 0.74
	add_part(m, "puzzle", at + Vector3(0.4, 0, 0.1))
	add_knob(m, "puzzle_r", at + Vector3(9.6, 0, 3.4), -1, "START OVER", "")
	add_board("b1", at + Vector3(-9.2, 0, -4.4), "Frost picture", "", [["Tiles with gold corners must be ice,"], ["all the others must be water."], ["Coral freezes a whole row or column at once."], ["Orange's shield shatters a whole row or column."], ["The last one over a tile wins. Think backwards!"]])


func climb_task(who: String) -> String:
	return "Raise your shield above your friend" if who == "orange" else "Freeze the water to make holds"


func puzzle_task() -> String: return "Ice on gold corners, water elsewhere"


func free_spot(x: float, z: float, far := 1.7) -> bool:
	return not (x > 52 and x < 75 and z < -21) and super(x, z, far) # there the mammoth needs room


func hint(who: String) -> String:
	if fighting():
		return parts.boss.hint(who)
	return ["Freeze from below, while you still stand safely. Ice that your friend has left is ice you can let melt.",
		"Which row or column already looks all the same in the finished picture? That one can be your very last move. Cover it with your hand and look again.",
		"Count the ice you will need for the next three steps. If it is more than can stay frozen, one of you has to reach rock first."][mini(stage, 2)]


func _scenery() -> void:
	var t := terrain
	t.paint(8, -5, 21, -2, "frost")
	t.paint(-3, 0, 9, 3, "frost")
	t.paint(52, -14, 62, -10, "frost")
	t.paint(25, -20, 51, -18, "snow")


## A frozen waterfall: ribs of ice in front of the cliff.
func _curtain(x0: float, x1: float, y0: float, y1: float, z: float, r: RandomNumberGenerator) -> void:
	var b := []
	var x := x0
	while x < x1:
		var w := r.randf_range(0.5, 1.0)
		var low := y0 + r.randf_range(0.0, (y1 - y0) * 0.35)
		var c := Color(0.62, 0.86, 1.0).lerp(Color(0.92, 0.98, 1.0), r.randf())
		b.append([Vector3(x + w * 0.5, (low + y1) * 0.5, z + r.randf() * 0.4), Vector3(w * 0.94, y1 - low, 0.6 + r.randf() * 0.5), c])
		b.append([Vector3(x + w * 0.5, low - 0.4, z + 0.2), Vector3(w * 0.5, 0.8, 0.4), c.lightened(0.2)])
		x += w
	add_child(Vox.node(b, 0.06))


func _after_ground() -> void:
	var t := terrain
	t.water_y = -0.6
	var w := t.add_water(Rect2(-40, -10, 160, 60), Vector3(0.15, 0, 0.1))
	var wm := w.material_override as ShaderMaterial
	wm.set_shader_parameter("deep", Color(0.08, 0.36, 0.60))
	wm.set_shader_parameter("mid", Color(0.24, 0.62, 0.82))
	wm.set_shader_parameter("light", Color(0.75, 0.96, 1.0))
	Horizon.add(self, t, "snow", 7)
	var r := RandomNumberGenerator.new()
	r.seed = 10
	_curtain(-2.5, 8.4, 1.4, 16.0, -5.0, r)
	_curtain(20.6, 24.0, 1.4, 16.0, -5.0, r)
	_curtain(25.2, 51.0, 17.6, 24.0, -20.0, r)
	_curtain(52.2, 60.4, 17.0, 46.0, -17.2, r)
	_curtain(72.6, 78.0, 17.0, 46.0, -17.2, r)
	for i in 34: # ice crystals
		var x := r.randf_range(-6, 92)
		var z := r.randf_range(-35, 6)
		var h := t.height(x, z)
		if h < 1 or not is_nan(walk_height(x, z)) and not free_spot(x, z, 2.2) or z > -4 and x > 24:
			continue
		var b := []
		for k in 4:
			var q := r.randf_range(0.6, 2.2)
			b.append([Vector3(r.randf_range(-0.5, 0.5), q * 0.5, r.randf_range(-0.4, 0.4)), Vector3(0.34, q, 0.34), Color(0.36, 0.76, 1.0).lightened(r.randf() * 0.25), i % 3 == 0, "ice"])
		var n := Vox.node(b, 0.0)
		n.position = Vector3(x, h, z)
		n.rotation.z = r.randf_range(-0.2, 0.2)
		add_child(n)
	for s: Array in [[Vector3(18.6, 1, 4.6), 0.4], [Vector3(20.4, 1, 5.4), -0.3], [Vector3(21.6, 1, 3.8), 0.9], [Vector3(27.6, 16, -17.2), 0.2], [Vector3(48.2, 16, -17.6), -0.6], [Vector3(75.0, 16, -7.0), -0.4], [Vector3(76.6, 16, -8.4), 0.6], [Vector3(86.0, 46, -28.6), -0.2], [Vector3(87.4, 46, -27.4), 0.3], [Vector3(84.4, 46, -29.2), 0.1]]:
		var n := _penguin()
		n.position = s[0]
		n.rotation.y = s[1]
		add_child(n)
		_penguins.append([n, r.randf() * 9.0, s[0]])
	_igloo(Vector3(2.6, 1, 5.6))
	lanterns([Vector3(1.0, 1, -4.0), Vector3(23.0, 1, 6.6), Vector3(26.4, 16, -18.6), Vector3(49.6, 16, -5.6), Vector3(53.4, 16, -15.4), Vector3(76.2, 16, -5.6), Vector3(52.9, 46, -22.0), Vector3(80.4, 46, -30.0)])
	boss_summit(Tundro.new(), Tundro.HOME, Tundro.first(), [Vector3(69.4, 46.05, -25.2), Vector3(69.4, 46.05, -26.8)], Tundro.EDGE)
	parts.pack_boss.call_ = "The snow heap wakes up!"
	parts.pack_boss.won_ = "The bell has a new home. Well done!"
	for q: Array in [[Vector3(14, 6, 0), 1], [Vector3(38, 22, -12), 16], [Vector3(66, 30, -14), 16]]:
		var m := Fx.motes(Vector3(12, 5, 6), 40)
		m.position = q[0]
		add_child(m)


func _igloo(at: Vector3) -> void:
	var b := []
	for k in 4:
		var s: float = [3.0, 2.8, 2.2, 1.2][k]
		for i in 10:
			var a := TAU * i / 10.0
			if k < 2 and absf(angle_difference(a, 0.35)) < 0.35:
				continue
			b.append([Vector3(cos(a) * s * 0.5, 0.28 + k * 0.50, sin(a) * s * 0.5), Vector3(0.95 * s / 3.0, 0.50, 0.95 * s / 3.0), Color(0.90, 0.96, 1.0).darkened((i + k) % 2 * 0.08)])
	b.append([Vector3(0, 2.0, 0), Vector3(0.9, 0.3, 0.9), Color(0.92, 0.97, 1.0)])
	b.append([Vector3(1.5, 0.1, 0.5), Vector3(0.8, 0.16, 1.0), Props.CORAL])
	var n := Vox.node(b, 0.05)
	n.position = at
	add_child(n)
	var s := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var q := CylinderShape3D.new()
	q.radius = 1.7
	q.height = 6.0
	c.shape = q
	s.add_child(c)
	s.position = at + Vector3(0, 3, 0)
	s.collision_layer = THIN # so nobody hops onto it; what you see of it is solid anyway
	add_child(s)


func _penguin() -> Node3D:
	var dark := Color(0.17, 0.20, 0.32)
	return Vox.node([[Vector3(0, 0.42, 0), Vector3(0.56, 0.66, 0.50), dark], [Vector3(0, 0.40, 0.14), Vector3(0.40, 0.56, 0.28), Color.WHITE], [Vector3(0, 0.90, 0), Vector3(0.48, 0.40, 0.44), dark], [Vector3(0, 0.86, 0.16), Vector3(0.34, 0.24, 0.18), Color.WHITE], [Vector3(0, 0.84, 0.30), Vector3(0.16, 0.10, 0.18), Props.GOLD], [Vector3(0.12, 0.93, 0.25), Vector3(0.07, 0.09, 0.05), Color.BLACK], [Vector3(-0.12, 0.93, 0.25), Vector3(0.07, 0.09, 0.05), Color.BLACK], [Vector3(0.33, 0.44, 0), Vector3(0.12, 0.48, 0.30), dark.lightened(0.08)], [Vector3(-0.33, 0.44, 0), Vector3(0.12, 0.48, 0.30), dark.lightened(0.08)], [Vector3(0.14, 0.05, 0.10), Vector3(0.20, 0.10, 0.30), Props.GOLD], [Vector3(-0.14, 0.05, 0.10), Vector3(0.20, 0.10, 0.30), Props.GOLD]], 0.03)


func _process(delta: float) -> void:
	super(delta)
	for q: Array in _penguins: # they waddle, and hop when it is time to cheer
		q[1] += delta
		var n: Node3D = q[0]
		n.rotation.z = sin(q[1] * 3.0) * 0.10
		n.position.y = q[2].y + (absf(sin(q[1] * 6.0)) * 0.5 if done else maxf(sin(q[1] * 1.3) - 0.9, 0.0) * 2.0)


func finish_look() -> void:
	Sfx.play("freeze", 0.8)
	for i in 3:
		Fx.burst(self, Vector3(84, 52, -27), {"size": 0.12, "amount": 60, "life": 3.0, "speed": 6.0, "spread": 180.0, "gravity": -2.0, "colors": [Color.WHITE, Color(0.6, 0.9, 1.0)]})
