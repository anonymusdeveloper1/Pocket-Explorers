class_name ElderTree
extends Ascent
## Challenge 12, Elder Tree. Orange's arrows open and close the leaves, Coral
## bats him over gaps with her shield. On the summit King Nutkin has his throne.

var _flies: Array = []


func _init() -> void:
	rule = "tree"
	tools = {"orange": "bow", "coral": "shield"}
	look = {"floor": ["grass", "bark", "bark"], "cliff": "bark", "hill": "leaf", "ledge": "bark", "top": "leaf", "edge": "bark"}


func title() -> String: return "Elder Tree"


func _signs_low() -> void:
	Atmosphere.add(self, Vector3(-44, -42, 0), "forest")
	add_board("b0", Vector3(7.4, 1, -3.4), "Leaves and shield", "", [["Orange shoots a flower in line with him. All leaves"], ["with the same sign turn: open ones fold up,"], ["folded ones open. Only open leaves carry you."], ["Stand on the block below Orange or beside him, Coral,"], ["and bat him on with your shield, over 1 or 2 blocks."]])


func _signs_tall() -> void:
	add_board("b2", Vector3(58.4, 16, -15.2), "Up into the crown", "", [["Three walls, each higher than the last."], ["Now there are two or three kinds of leaves."], ["One arrow turns every leaf of its kind, near and far."], ["Leaves that carry someone cannot fold."]])


func _puzzle(at: Vector3) -> void:
	var m := Machines3.NutTrunks.new()
	m.begin(["nuts1", "nuts2", "nuts3"].map(func(k): return Gearplay.Nuts.from(pick(k))))
	m.view_area = Rect2(25, -20, 26, 16)
	m.view_scale = 1.6
	m.view_pull = 0.74
	add_part(m, "puzzle", at + Vector3(0.2, 0, -1.8))
	add_knob(m, "puzzle_r", at + Vector3(9.8, 0, 2.6), -1, "START OVER", "")
	add_board("b1", at + Vector3(-9.6, 0, -4.4), "The squirrels' store", "", [["Fill each hollow trunk with one kind of nut."], ["Orange shoots the top nut of a trunk loose."], ["It lands on Coral's shield, and she bats it on:"], ["into an empty trunk, onto the same kind,"], ["or back where it came from. Decide together!"]])


func climb_task(who: String) -> String:
	return "Open leaves for your friend" if who == "orange" else "Bat your friend over the gaps"


func puzzle_task() -> String: return "One kind of nut in every trunk"


func hint(who: String) -> String:
	if fighting():
		return parts.boss.hint(who)
	return ["An arrow can wait. Climb first, and shoot when your friend stands on something that will not fold.",
		"Empty one trunk completely as soon as you can. A free trunk is worth more than a full one.",
		"Read the wall from the top: which leaf is the last step for Coral? It must be open at the end, so count how often its flower is hit."][mini(stage, 2)]


func _scenery() -> void:
	var t := terrain
	t.paint(8, -5, 21, -2, "path")
	t.paint(-3, 0, 9, 3, "path")
	t.paint(25, -20, 51, -18, "leaf")
	t.paint(52, -8, 78, -4, "leaf")
	t.paint(25, -14, 30, -10, "plank")
	t.paint(52, -14, 62, -10, "plank")
	for x in range(54, 74): # an alcove for the throne
		for z in range(-35, -31):
			t.put(x, z, high[3], "leaf" if (x + z) % 3 else "bark")
	barrier(52, -28.0, 74.3, KingNutkin.WALL, high[3] - 1) # up there is his place


## A heap of leaves as big as a house.
func _crown(at: Vector3, size: float, r: RandomNumberGenerator) -> void:
	var b := []
	for i in 26:
		var o := Vector3(r.randf_range(-1, 1), r.randf_range(-0.5, 0.7), r.randf_range(-0.8, 0.8))
		var q := r.randf_range(0.28, 0.62) * size
		b.append([o * size, Vector3(q, q * 0.8, q), Color(0.40, 0.70, 0.18).lightened(clampf(o.y * 0.3, 0, 0.25)).darkened(r.randf() * 0.2)])
	var n := Vox.node(b, 0.08, Props.foliage(0.004, 0.0))
	n.position = at
	add_child(n)


func _branch(a: Vector3, b: Vector3, thick: float) -> void:
	var l := []
	var n := int(a.distance_to(b) / 0.8)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n) + Vector3(0, sin(float(i) / n * PI) * 0.8, 0)
		var q := thick * lerpf(1.0, 0.45, float(i) / n)
		l.append([p, Vector3(1.0, q, q), Color(0.44, 0.29, 0.19).lightened((i % 3) * 0.04)])
	add_child(Vox.node(l, 0.08))


func _after_ground() -> void:
	var t := terrain
	t.water_y = -0.6
	t.add_water(Rect2(-40, -10, 160, 60), Vector3(0.2, 0, 0.3))
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for c: Array in [[Vector3(-4, 20, -10), 4.5], [Vector3(4, 24, -18), 5.0], [Vector3(26, 26, -23), 4.0], [Vector3(36, 30, -26), 5.5], [Vector3(47, 33, -25), 5.0], [Vector3(50, 55, -42), 6.0], [Vector3(65, 59, -47), 7.0], [Vector3(82, 56, -40), 6.5], [Vector3(91, 52, -34), 5.5], [Vector3(80, 41, -17), 3.4], [Vector3(53, 42, -16.5), 2.6]]:
		_crown(c[0], c[1], r)
	_branch(Vector3(3, 9.5, -5), Vector3(-7, 12, 1), 1.4)
	_branch(Vector3(22, 12, -5), Vector3(28, 14, 3), 1.2)
	_branch(Vector3(56, 30, -17), Vector3(48, 34, -9), 1.5)
	_branch(Vector3(76, 27, -17), Vector3(84, 31, -9), 1.4)
	_branch(Vector3(76, 38, -17), Vector3(84, 40, -10), 1.2)
	_crown(Vector3(-8, 12.6, 1), 2.2, r)
	_crown(Vector3(48, 34.4, -9), 2.4, r)
	_crown(Vector3(84.6, 31.6, -9), 2.2, r)
	var roots := [] # giant roots at the foot
	for q: Array in [[-1.6, 1.5], [22.0, 1.7], [0.6, 0.9]]:
		for i in 7:
			roots.append([Vector3(q[0] + sin(i * 0.9) * 0.4, 1.0 + (6 - i) * 0.36, -5.4 + i * 0.75), Vector3(q[1], 1.2 + (6 - i) * 0.3, 0.9), Color(0.42, 0.28, 0.19).lightened((i % 2) * 0.05)])
	add_child(Vox.node(roots, 0.08))
	_hut(Vector3(85.4, 46, -28.6))
	boss_summit(KingNutkin.new(), KingNutkin.seat_at(1), KingNutkin.first(), [Vector3(62.6, 46.05, -23.4), Vector3(65.2, 46.05, -23.4)])
	parts.pack_boss.call_ = "The king wakes up!"
	parts.pack_boss.won_ = "Long live Queen Coral!"
	for s: Array in [[Vector3(27.6, 16, -17.4), 0.5], [Vector3(49.4, 16, -17.0), -0.6], [Vector3(20.4, 1, 5.0), -0.4], [Vector3(75.6, 16, -6.4), -0.8]]:
		var n := _squirrel()
		n.position = s[0]
		n.rotation.y = s[1]
		add_child(n)
	for i in 34: # shelf mushrooms and flowers on the bark
		var x := r.randf_range(-2, 78)
		if absf(x - MID[0]) < 6.6 or absf(x - MID[2]) < 6.6 or x > 24 and x < 53:
			continue
		var y := r.randf_range(2, 15) if x < 25 else r.randf_range(18, 44)
		var z := (-4.9 if y < 7 else -6.9) if x < 25 else (-16.9 if y < 25 else (-18.9 if y < 34 else -20.9))
		var c: Color = [Color(1.0, 0.66, 0.34), Color(0.96, 0.50, 0.46), Color(0.98, 0.84, 0.52)][i % 3]
		var n := Vox.node([[Vector3(0, 0, 0.25), Vector3(1.1, 0.18, 0.7), c], [Vector3(0, 0.12, 0.2), Vector3(0.7, 0.12, 0.44), c.lightened(0.2)]], 0.03)
		n.position = Vector3(x, y, z)
		add_child(n)
	trees([[1.4, 6.4], [-2.0, 6.0, 1.1], [22.6, 6.6], [-6.0, 3.0, 1.2]])
	Camp.decorate(self, t, Rect2(-3, -5, 27, 13), 0.42, 19, func(x: float, z: float): return not free_spot(x, z, 1.2) or z > -0.4 and z < 3.2 and x < 9)
	lanterns([Vector3(1.0, 1, -4.0), Vector3(26.4, 16, -18.6), Vector3(49.6, 16, -5.6), Vector3(53.4, 16, -15.4), Vector3(76.2, 16, -8.6), Vector3(53.0, 46, -22.0), Vector3(80.4, 46, -30.0)])
	for q: Vector3 in [Vector3(14, 7, 0), Vector3(38, 20, -11), Vector3(66, 26, -13), Vector3(68, 49, -24)]:
		var m := Fx.motes(Vector3(12, 4, 6), 44)
		m.position = q
		add_child(m)
		var lv := Fx.leaves(Vector3(11, 1, 6))
		lv.position = q + Vector3(-3, 6, 0)
		add_child(lv)
	for i in 4:
		var ray := Props.sun_ray(Vector2(3.0, 22), 0.14)
		ray.position = [Vector3(5, 10, -3), Vector3(20, 11, -3.5), Vector3(44, 26, -17), Vector3(58, 34, -14)][i]
		ray.rotation_degrees = Vector3(0, 0, -30)
		add_child(ray)
	for i in 9: # butterflies
		var c: Color = [Color(0.40, 0.70, 1.0), Color(1.0, 0.80, 0.25), Color(1.0, 0.55, 0.70)][i % 3]
		var n := Node3D.new()
		for s: float in [-1.0, 1.0]:
			var w := Vox.node([[Vector3(s * 0.16, 0, 0), Vector3(0.28, 0.03, 0.34), c], [Vector3(s * 0.14, 0.01, 0.02), Vector3(0.12, 0.03, 0.14), Color.WHITE]], 0.0)
			n.add_child(w)
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(n)
		_flies.append([n, i * 1.7, [Vector3(10, 3, 3), Vector3(18, 5, 2), Vector3(5, 4, 1), Vector3(34, 18.5, -9), Vector3(44, 18.5, -10), Vector3(56, 19, -10), Vector3(74, 22, -11), Vector3(60, 48.5, -24), Vector3(84, 49, -26)][i]])


func _hut(at: Vector3) -> void:
	var b := [[Vector3(0, 1.3, 0), Vector3(3.6, 2.6, 2.8), Props.WOOD], [Vector3(0, 1.0, 1.42), Vector3(1.0, 1.9, 0.12), Props.WOOD_D], [Vector3(1.2, 1.5, 1.42), Vector3(0.7, 0.7, 0.12), Props.GLOW, true], [Vector3(-1.2, 1.5, 1.42), Vector3(0.7, 0.7, 0.12), Props.GLOW, true]]
	for i in 5:
		b.append([Vector3(0, 2.8 + i * 0.42, 0), Vector3(4.4 - i * 0.9, 0.44, 3.6 - i * 0.6), Color(0.86, 0.36, 0.28).darkened((i % 2) * 0.1)])
	var n := Vox.node(b, 0.05)
	n.position = at
	add_child(n)


func _squirrel() -> Node3D:
	var c := Color(0.82, 0.44, 0.22)
	return Vox.node([[Vector3(0, 0.30, 0), Vector3(0.36, 0.44, 0.40), c], [Vector3(0, 0.30, 0.16), Vector3(0.24, 0.34, 0.12), Color(1.0, 0.90, 0.74)], [Vector3(0, 0.66, 0.08), Vector3(0.36, 0.30, 0.36), c], [Vector3(0.11, 0.86, 0.05), Vector3(0.10, 0.14, 0.08), c], [Vector3(-0.11, 0.86, 0.05), Vector3(0.10, 0.14, 0.08), c], [Vector3(0.10, 0.69, 0.27), Vector3(0.06, 0.08, 0.04), Color.BLACK], [Vector3(-0.10, 0.69, 0.27), Vector3(0.06, 0.08, 0.04), Color.BLACK], [Vector3(0, 0.44, -0.30), Vector3(0.26, 0.62, 0.22), c.lightened(0.12)], [Vector3(0, 0.80, -0.40), Vector3(0.30, 0.34, 0.26), c.lightened(0.2)], [Vector3(0, 0.38, 0.28), Vector3(0.18, 0.18, 0.16), Props.WOOD_D]], 0.025)


func _process(delta: float) -> void:
	super(delta)
	for q: Array in _flies:
		q[1] += delta
		var n: Node3D = q[0]
		var a: float = q[1]
		n.position = q[2] + Vector3(sin(a * 0.7) * 2.6, sin(a * 1.9) * 0.7, cos(a * 0.5) * 1.8)
		n.rotation.y = a * 0.6
		for i in 2:
			n.get_child(i).rotation.z = sin(a * 16.0) * 0.9 * (1.0 if i else -1.0)


func finish_look() -> void:
	Sfx.play("leaves", 0.8)
	for i in 5: # the crown blooms
		var c: Color = Glyphs.COLORS[i]
		Fx.burst(self, Vector3(80 + i * 2, 51, -28), {"size": 0.24, "amount": 40, "life": 3.4, "speed": 6.0, "spread": 70.0, "gravity": -2.4, "damp": 1.0, "colors": [c, c.lightened(0.4), Color.WHITE]})
