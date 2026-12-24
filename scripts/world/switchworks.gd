class_name Switchworks
extends Trail
## Challenge 2, a workshop. Sort crates from split clues, shunt a train of
## crates through two sidings, then line up six linked dials.

var clues: Clues
var stacks: Puzzles.Stacks
var gears: Puzzles.Gears
var _full := false


func title() -> String: return "Switchworks"


func _build() -> void:
	rooms = [[0, 26, 0], [27, 58, 0], [59, 90, 0]]
	wall_kind = "wood"
	terrain.water_y = -7.0
	clues = Clues.create(5, fresh("clues5"))
	stacks = Puzzles.Stacks.new().make(fresh("stacks"))
	gears = Puzzles.Gears.new().make(fresh("gears"))
	Atmosphere.add(self, Vector3(-54, -24, 0))
	Atmosphere.clouds(self, Vector3(46, 0, 0), 66.0, 8)
	for k in 3:
		floor_room(k, -8, 7, "stone" if k % 2 else "path")
		close_room(k, -8, 7)
	_first_room()
	_second_room()
	_third_room()
	_hall()


func _first_room() -> void:
	_building = 0
	var pads := [Vector3(4.5, 1, 4.6), Vector3(9.0, 1, 5.2), Vector3(13.5, 1, 4.4), Vector3(18.0, 1, 5.2), Vector3(22.0, 1, 4.6)]
	for i in 5:
		add_weight("c%d" % i, "g%d" % i, pads[(i * 2 + 1) % 5])
		var s := Slot.new()
		s.number = i + 1
		add_part(s, "bay%d" % i, Vector3(8.0 + i * 2.6, 1, -4.6))
	add_board("b0", Vector3(4.6, 1, -1.4), "Loading bays", "", [["Put one crate on each numbered plate."], ["Orange and Coral each hold half of the clues."], ["Left is number 1, right is number 5."], ["All five must be right at the same time."]])
	add_board("b0o", Vector3(9.0, 1, 1.4), "Orange's notes", "orange", OrderLock.lines(clues, "orange"))
	add_board("b0c", Vector3(17.6, 1, 1.4), "Coral's notes", "coral", OrderLock.lines(clues, "coral"))


func _second_room() -> void:
	_building = 1
	var m := Machines.Sidings.new()
	m.begin([stacks])
	m.view_area = rect(1)
	m.view_scale = 2.0
	m.view_pull = 0.8
	add_part(m, "belts", Vector3(41.5, 1, 0))
	for i in 3:
		add_knob(m, "belts_%d" % i, Vector3(34.6 + i * 2.3, 1, 2.9), i, ["to EXIT", "to A", "to B"][i], "orange")
	for i in 4:
		add_knob(m, "belts_%d" % (i + 3), Vector3(43.0 + i * 2.3, 1, 2.9), i + 3, ["A to EXIT", "B to EXIT", "A to B", "B to A"][i], "coral")
	add_knob(m, "belts_r", Vector3(53.4, 1, 2.9), -1, "START OVER", "")
	var g: Array = stacks.cfg.glyph
	add_board("b1", Vector3(30.6, 1, -3.6), "Sorting line", "", [["Orange moves the first crate of the queue."], ["Coral moves crates out of the sidings."], ["A siding gives back the last crate it got."], ["Siding A holds 3 crates, siding B holds 2."], ["Coral's board shows the order for the exit."]])
	add_board("b1c", Vector3(50.4, 1, -4.6), "Exit order", "coral", [["First out:"], [g[0], g[1], g[2], g[3]], ["then"], [g[4], g[5], g[6]]])


func _third_room() -> void:
	_building = 2
	var m := Machines.Dials.new()
	m.begin([gears])
	m.view_area = rect(2)
	m.view_scale = 1.75
	m.view_pull = 0.7
	add_part(m, "dials", Vector3(73.5, 1, -1.6))
	for i in 6:
		var p := m.spot(i)
		add_knob(m, "dials_%d" % i, Vector3(73.5 + p.x, 1, -3.0), i, "", "orange" if i % 2 == 0 else "coral", "TURN")
	add_knob(m, "dials_r", Vector3(83.8, 1, -5.0), -1, "START OVER", "")
	add_board("b2", Vector3(62.4, 1, -1.2), "Linked dials", "", [["Turn every hand to its green mark."], ["Each dial also turns the dials it is linked to."], ["Orange turns the odd dials, Coral the even ones."], ["You only know the links of your friend's dials."]])
	add_board("b2o", Vector3(68.0, 1, 3.4), "Links of Coral's dials", "orange", Machines.Dials.lines(gears, "orange"))
	add_board("b2c", Vector3(78.0, 1, 3.4), "Links of Orange's dials", "coral", Machines.Dials.lines(gears, "coral"))


func solved(s: int) -> bool:
	if s == 0:
		var all := true
		var right := true
		for i in 5:
			var h: String = parts["bay%d" % i].held()
			all = all and h != ""
			right = right and h == "c%d" % clues.cfg.answer[i]
		if all and not right and not _full:
			event.rpc("wrong_text", "bay2", "Not the right order. Compare your clues again")
		_full = all
		return right
	return parts[["", "belts", "dials"][s]].solved()


func task(s: int, _who: String) -> String:
	return ["Sort the crates onto plates 1 to 5", "Send the crates out in the right order", "Turn every hand to its green mark"][s]


func hint(_who: String) -> String:
	return ["Begin with the clue that leaves the fewest places. Say each clue out loud, then place the crate you are sure about.", "Look for the crate that must leave first. Everything before it in the queue needs a siding. Put crates that leave late at the bottom.", "Turning a dial four times changes nothing. Work out how many turns each hand still needs, then choose dials that fix two at once."][mini(stage, 2)]


func _hall() -> void:
	var t := terrain
	finish_ground(-8, 7, "grass")
	for x in range(-3, 91): # north wall with windows
		for z in range(-11, -8):
			t.put(x, z, 6 + (1 if x % 6 == 0 else 0), "wood")
	for z in range(-8, 8):
		t.put(-3, z, 5, "wood")
		t.put(-2, z, 1, "stone")
		t.put(-1, z, 1, "stone")
	t.build()
	var b := []
	for x in range(2, 90, 11):
		b.append([Vector3(x, 4.6, -7.95), Vector3(2.4, 2.4, 0.2), Props.WOOD_D])
		b.append([Vector3(x, 4.6, -7.88), Vector3(1.9, 1.9, 0.2), Color(0.50, 0.84, 1.0), true])
		b.append([Vector3(x, 4.6, -7.76), Vector3(0.14, 1.9, 0.1), Props.WOOD_D])
		b.append([Vector3(x, 4.6, -7.76), Vector3(1.9, 0.14, 0.1), Props.WOOD_D])
	for x in range(-2, 91, 2): # rail along the open side
		b.append([Vector3(x, 1.35, 6.85), Vector3(0.26, 0.8, 0.26), Props.WOOD_D])
		b.append([Vector3(x + 1, 1.55, 6.85), Vector3(1.8, 0.16, 0.14), Props.WOOD])
	add_child(Vox.node(b, 0.03))
	var rail := StaticBody3D.new()
	rail.collision_layer = Level.UNSEEN # far higher than the rail you see
	var rc := CollisionShape3D.new()
	var rs := BoxShape3D.new()
	rs.size = Vector3(94, 5, 0.3)
	rc.shape = rs
	rc.position = Vector3(44, 3, 7.0)
	rail.add_child(rc)
	add_child(rail)
	for g: Array in [[7.5, 5.2, 2.0, Props.GOLD, 0.35], [10.4, 4.0, 1.2, Color(0.70, 0.40, 0.96), -0.58], [38.0, 5.0, 1.9, Props.TEAL, 0.35], [40.8, 4.0, 1.2, Props.GOLD, -0.55], [68.0, 5.4, 1.6, Color(0.70, 0.40, 0.96), 0.4], [79.0, 5.2, 2.0, Props.GOLD, -0.32]]:
		_gear(Vector3(g[0], g[1], -7.5), g[2], g[3], g[4])
	lanterns([Vector3(1.2, 1, -6.8), Vector3(24.6, 1, -6.8), Vector3(24.4, 1, 5.8), Vector3(28.6, 1, -6.8), Vector3(56.4, 1, 5.8), Vector3(60.4, 1, -6.8), Vector3(86.0, 1, -6.8)])
	for c: Array in [[1.4, 5.6, 1.0], [2.6, 5.9, 0.7], [29.0, 5.6, 0.9], [55.8, -6.4, 1.0], [61.0, 5.4, 0.9]]:
		var n := Props.crate(c[2])
		n.position = Vector3(c[0], 1, c[1])
		add_child(n)
	trees([[94, -5], [98, 4.6], [100, -3]])
	for x: float in [12.0, 42.0, 74.0]:
		var m := Fx.motes(Vector3(13, 2.4, 6), 30)
		m.position = Vector3(x, 3.4, 0)
		add_child(m)


func _gear(at: Vector3, r: float, c: Color, speed: float) -> void:
	var b := [[Vector3.ZERO, Vector3(r * 1.35, r * 1.35, 0.36), c], [Vector3(0, 0, 0.1), Vector3(r * 0.5, r * 0.5, 0.5), Props.GREY_D]]
	for i in 12:
		var a := TAU * i / 12.0
		b.append([Vector3(cos(a), sin(a), 0) * r * 0.86, Vector3(r * 0.42, r * 0.42, 0.34), c.darkened(0.12 if i % 2 else 0.0)])
	for i in 6:
		var a := TAU * i / 6.0
		b.append([Vector3(cos(a), sin(a), 0) * r * 1.10, Vector3(r * 0.30, r * 0.30, 0.30), c])
	var n := Vox.node(b, 0.04)
	n.position = at
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)
	var t := n.create_tween().set_loops()
	t.tween_property(n, "rotation:z", TAU * signf(speed), TAU / absf(speed)).from(0.0)
