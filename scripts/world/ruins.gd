class_name Ruins
extends Team
## Rainbow Ruins, the first challenge for four. Easy: a floor of lamps that everybody switches in their own way. Medium: a
## rolling stone that each can push in one direction only. Hard: two stones that roll at the same time. With every stage a
## band of the rainbow behind the last gate comes back.

const NAMES := {"orange": "East", "coral": "West", "cobalt": "North", "violet": "South"}

var _bands: Array[Node3D] = []


func title() -> String: return "Rainbow Ruins"


func seed_of(kind: String) -> int:
	var b: Array = TeamLogic.SEEDS[kind]
	return b[rng.randi_range(0, b.size() - 1)]


func _build() -> void:
	rooms = [[0, 28, 0], [29, 58, 0], [59, 88, 0]]
	wall_kind = "stone"
	end_yaw = -0.12
	Atmosphere.add(self, Vector3(-46, -40, 0))
	Atmosphere.clouds(self, Vector3(45, 7, 0))
	for k in 3:
		floor_room(k, -8, 8, "path" if k == 1 else "grass")
		close_room(k, -8, 8)
	_building = 0
	var a := TeamMachines.LampFloor.new()
	a.begin([TeamLogic.Lamps.sized(3, 3, 4).make(seed_of("lamps1")), TeamLogic.Lamps.sized(4, 3, 6).make(seed_of("lamps2")), TeamLogic.Lamps.sized(4, 4, 8).make(seed_of("lamps3"))])
	a.view_area = rect(0)
	a.view_at = Vector3(15, 1, -0.6)
	a.view_scale = 1.6
	a.view_pull = 0.68
	add_part(a, "lamps", Vector3(15, 1, -0.6))
	add_board("b0", Vector3(6.0, 1, -4.6), "The floor of lamps", "", [["Light every lamp. Step only on your own colour."], ["The sign on a tile shows which lamps it switches:"], ["Orange three in a row, Coral three in a column,"], ["Cobalt a whole cross, Violet just one."]])
	add_knob(a, "lamps_r", Vector3(23.4, 1, 5.4), -1, "START OVER", "")
	_building = 1
	_stones("roll", 43.5, [TeamLogic.Stones.sized(6, 5, 5).make(seed_of("roll1")), TeamLogic.Stones.sized(7, 6, 7, 1).make(seed_of("roll2")), TeamLogic.Stones.sized(8, 6, 8, 2).make(seed_of("roll3"))], 1)
	add_board("b1", Vector3(33.0, 1, -4.6), "The rolling stone", "", [["Roll the stone onto the green field."], ["It rolls on until something stops it."], ["Each of you can push it in one direction only."], ["Pick up the golden gems on the way."]])
	_building = 2
	_stones("twin", 73.5, [TeamLogic.Stones.sized(6, 6, 6, 0, 2).make(seed_of("twin1")), TeamLogic.Stones.sized(7, 6, 7, 0, 2).make(seed_of("twin2"))], 2)
	add_board("b2", Vector3(63.0, 1, -4.6), "Two stones", "", [["Now both stones roll at every push."], ["Each has to stop on a green field."], ["They stop each other, too."]])
	_land()


func _stones(id: String, x: float, rounds: Array, k: int) -> void:
	var m := TeamMachines.StoneFloor.new()
	m.begin(rounds)
	m.view_area = rect(k)
	m.view_at = Vector3(x, 1, -0.4)
	m.view_scale = 1.62
	m.view_pull = 0.74
	add_part(m, id, Vector3(x, 1, -1.6))
	for i in 4:
		var b := Knob.new()
		b.machine = m
		b.index = i
		b.only = crew()[i]
		b.label = "PUSH"
		b.caption = NAMES[crew()[i]]
		b.way = [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK][i]
		add_part(b, "%s_%d" % [id, i], Vector3(x + [3.3, -3.3, 1.1, -1.1][i], 1, 5.0))
		_whose(b, crew()[i], 1.55)
	add_knob(m, id + "_r", Vector3(x + 8.6, 1, 5.0), -1, "START OVER", "")


func puzzle_done(s: int) -> bool: return parts[["lamps", "roll", "twin"][s]].solved()
func task(s: int, _who: String) -> String: return ["Light every lamp, each in your own way", "Roll the stone onto the green field", "Bring both stones onto green fields"][s]
func hint(_who: String) -> String: return ["Violet switches only one lamp. So let the others do the big ones first, and let her put right what is left.", "Think backwards: where must the stone come from to stop on the green field?", "One stone can stop the other. Let one lie against a rock while the other still rolls."][mini(stage, 2)]


func finish_look() -> void: # the last band rises when all four are through
	await get_tree().create_timer(1.0).timeout
	for i in _bands.size():
		_wake(i)


func _wake(i: int) -> void:
	var b := _bands[i]
	if b.visible:
		return
	b.visible = true
	b.scale = Vector3(0.02, 1, 0.02)
	b.create_tween().tween_property(b, "scale", Vector3.ONE, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("chime", 0.9 + i * 0.15)


func _physics_process(delta: float) -> void:
	super(delta)
	for k in 3:
		if not _bands.is_empty() and not _bands[k].visible and (stage > k or stage == k and puzzle_done(k)):
			_wake(k)


## Overgrown walls behind the rooms, broken pillars, and the rainbow on the meadow at the end of the way.
func _land() -> void:
	var t := terrain
	finish_ground(-8, 8, "grass")
	var r := RandomNumberGenerator.new()
	r.seed = 417
	for x in range(-8, 100):
		for z in range(-15, -8):
			t.put(x, z, 3 + int((-8 - z) * 0.8) + r.randi_range(0, 1) + (1 if (x / 5) % 3 == 0 else 0), "stone" if (x / 7 + z) % 4 == 0 else "grass")
	for x in range(-8, 0):
		for z in range(-8, 8):
			t.put(x, z, 1 if x >= -2 else 3 + mini(-3 - x, 3) + r.randi_range(0, 1), "grass")
	for x in range(-2, 89): # what is left of the wall in front
		t.put(x, 8, 2, "stone")
	barrier(-3, 7.95, 100, 8.2)
	t.build()
	t.add_water(Rect2(-40, -30, 190, 70), Vector3(0.2, 0, 0.12))
	var b := []
	for q: Array in [[2.6, -6.9, 2.4], [9.0, -7.2, 1.3], [21.5, -7.1, 3.0], [26.0, -6.8, 1.8], [31.4, -7.1, 2.8], [55.0, -7.0, 2.2], [61.6, -7.1, 1.6], [85.0, -7.0, 2.9], [34.0, 6.9, 0.7], [56.0, 6.9, 0.8], [64.0, 6.9, 0.6]]: # pillars, some of them broken
		b.append([Vector3(q[0], 1.15, q[1]), Vector3(1.3, 0.30, 1.3), Props.GREY])
		b.append([Vector3(q[0], 1.3 + q[2] * 0.5, q[1]), Vector3(0.86, q[2], 0.86), Color(0.86, 0.82, 0.88)])
		barrier(q[0] - 0.65, q[1] - 0.65, q[0] + 0.65, q[1] + 0.65, 0.0)
		if q[2] > 2.0:
			b.append([Vector3(q[0], 1.4 + q[2], q[1]), Vector3(1.2, 0.28, 1.2), Props.GREY])
	add_child(Vox.node(b, 0.05))
	for i in 4: # the bands of the rainbow, one for each
		var c := Props.who_color(crew()[i])
		var arc := []
		var far := 4.9 - i * 0.74
		for x in range(-14, 15): # small tiles, so that it is round
			for z in range(-14, 3):
				var at := Vector3(x * 0.37, 0, z * 0.37)
				if absf(at.length() - far) < 0.37:
					arc.append([at, Vector3(0.37, 0.10, 0.37), c.lightened(0.10 * ((x + z) & 1)), true])
		var n := Vox.node(arc, 0.0)
		n.position = Vector3(94.6, 1.04, 1.4) # on the meadow, where the victory picture looks
		n.visible = false
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.set_meta("optional", true)
		add_child(n)
		_bands.append(n)
	lanterns([Vector3(1.4, 1, -6.6), Vector3(26.0, 1, 6.6), Vector3(30.4, 1, 6.6), Vector3(56.4, 1, -6.6), Vector3(60.4, 1, 6.6), Vector3(86.0, 1, 6.6)])
	trees([[5.0, -10.4, 1.1], [18.0, -10.2], [36.0, -10.4, 1.2], [50.0, -10.1], [68.0, -10.3], [80.0, -10.2, 1.15]])
	Camp.decorate(self, t, Rect2(0, -8, 99, 16), 0.24, 23, func(x: float, z: float): return absf(z) < 5.9 and x < 88.0 or busy(x, z) or absf(z) < 3.0 or Vector2(x - 94.6, z - 1.4).length() < 5.8)
	var m := Fx.motes(Vector3(44, 2.4, 7), 90)
	m.position = Vector3(45, 3.0, 0)
	add_child(m)
