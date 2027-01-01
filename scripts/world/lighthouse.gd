class_name Lighthouse
extends Trail
## Challenge 3, Lighthouse Cove. Two order locks from split clues, two mirror
## fields over the sea, then four rounds of a light cipher. That calls Lanterna, the octopus,
## out of the sea, and she puts on the lamp room of the lighthouse.

const TOP := Vector3(80.0, 16.8, -11.4) ## the light of the lighthouse

var locks: Array = []
var fields: Array = []
var cipher: Puzzles.Cipher
var _lamp: Node3D


func title() -> String: return "Lighthouse Cove"


func _build() -> void:
	rooms = [[0, 24, 0], [25, 55, 5], [56, 84, 0]]
	locks = [Clues.create(5, fresh("clues5")), Clues.create(5, fresh("clues5"))]
	fields = [Puzzles.Mirrors.new().make(fresh("mirrors")), Puzzles.Mirrors.new().make(fresh("mirrors"))]
	cipher = Puzzles.Cipher.new().make(fresh("cipher"))
	Atmosphere.add(self, Vector3(-46, -40, 0))
	Atmosphere.clouds(self, Vector3(44, 0, 0), 66.0, 9)
	floor_room(0, -8, 7, "sand")
	floor_room(1, 4, 8, "path")
	terrain.fill(25, -8, 29, 8, 1, "grass")
	terrain.fill(50, 1, 55, 8, 1, "grass")
	floor_room(2, -8, 7, "path")
	close_room(0, -8, 8)
	close_room(1, -9, 9)
	close_room(2, -8, 7)
	_first_room()
	_second_room()
	_third_room()
	_octopus()
	_coast()


func _first_room() -> void:
	_building = 0
	var m := OrderLock.new()
	m.begin(locks.map(func(c): return OrderLock.Rules.from(c)))
	m.view_at = Vector3(12.5, 1.6, -3.6)
	m.view_area = Rect2(5.5, -7, 14, 9)
	m.view_scale = 1.3
	add_part(m, "lock", Vector3(12.5, 1, -4.2))
	for i in 5:
		add_knob(m, "lock_%d" % i, Vector3(12.5, 1, -3.3) + m.place(i), i, "", "orange" if i % 2 == 0 else "coral", "NEXT")
	add_knob(m, "lock_5", Vector3(18.4, 1, -3.0), 5, "CHECK", "", "CHECK")
	add_board("b0", Vector3(4.4, 1, -2.4), "Harbour lock", "", [["Set five symbols in the right order."], ["Each of you holds half of the clues."], ["Orange turns dials 1, 3 and 5. Coral 2 and 4."], ["Press CHECK when you agree. Two locks in all."]])
	add_board("b0o", Vector3(7.6, 1, 3.0), "Orange's clues", "orange", [], func(): return OrderLock.lines(m.logic().clues, "orange"))
	add_board("b0c", Vector3(17.4, 1, 3.0), "Coral's clues", "coral", [], func(): return OrderLock.lines(m.logic().clues, "coral"))


func _second_room() -> void:
	_building = 1
	var m := Machines.MirrorField.new()
	m.begin(fields)
	m.view_area = rect(1)
	m.view_scale = 2.15
	m.view_pull = 0.82
	add_part(m, "mirrors", Vector3(31.6, 1, -8.4))
	for i in maxi(fields[0].moves(), fields[1].moves()):
		add_knob(m, "mirrors_%d" % i, Vector3(31.4 + i * 2.05, 1, 4.8), i, str(i + 1), "orange" if i % 2 == 0 else "coral", "ROTATE")
	add_board("b1", Vector3(27.4, 1, 2.2), "Mirrors", "", [["Send the light through all three crystals"], ["and end it in the red lamp house."], ["A mirror stands one way, the other way, or lies flat."], ["Flat mirrors let the light pass over."], ["Not every mirror is needed. Two fields in all."]])


func _third_room() -> void:
	_building = 2
	var m := Machines.CipherWall.new()
	m.begin(cipher.cfg.rounds.map(func(r): return Machines.CipherWall.Round.from(r)))
	m.view_area = Rect2(61, -7, 16, 9)
	m.view_scale = 1.6
	m.view_pull = 0.7
	add_part(m, "cipher", Vector3(69.0, 1, -2.2))
	for i in 5:
		add_knob(m, "cipher_%d" % i, Vector3(69.0, 1, -2.0) + m.slot(i) + Vector3(0, 0, 1.0), i, "", "orange" if i % 2 == 0 else "coral", "NEXT")
	for i in 2: # the check button moves with the length of the round
		add_knob(m, "cipher_c%d" % i, Vector3(75.4 if i == 0 else 62.6, 1, -1.6), 99, "CHECK", "", "CHECK")
	var rule := func():
		var words: Dictionary = {"plain": "Translate each flash with the table.", "backwards": "Translate, then enter it BACKWARDS.", "twice": "Translate every symbol TWICE.", "both": "Translate TWICE, then enter it BACKWARDS."}
		return [["Only Orange sees the flashes on the wall."], ["Only Coral has the table."], ["Round %d of 4:" % (mini(m.state.round, 3) + 1)], [words[m.logic().cfg.rule]]]
	add_board("b2", Vector3(60.0, 1, -3.0), "Light code", "", [], rule)
	add_board("b2c", Vector3(65.2, 1, 3.4), "Coral's code table", "coral", [], func(): return range(5).map(func(v): return [v, "becomes", m.logic().cfg.table[v]]))
	add_board("b2o", Vector3(72.6, 1, 3.4), "Orange's view", "orange", [], func(): return [["The wall flashes:"], m.logic().cfg.flash])


## The boss comes to the room of the light code. Two mirrors on posts rise where the boards stood.
func _octopus() -> void:
	_building = 2
	var b := Lanterna.new()
	gone_deep = 4.8
	var all := range(5).map(func(i): return "cipher_%d" % i)
	var k := boss_room(b, Rect2(62.0, -2.6, 14.0, 8.8), 1.0, Lanterna.HOME, Lanterna.first(), ["cipher", "cipher_c0", "cipher_c1", "b2", "b2c", "b2o"] + all, [Vector3(65.4, 1.05, 4.6), Vector3(72.6, 1.05, 4.6)])
	for who: String in ["orange", "coral"]:
		var p := LightPost.new()
		p.who = who
		p.boss = b
		p.speed = 27.0
		p.least = Lanterna.ENDS[0] if who == "orange" else -Lanterna.ENDS[1]
		p.most = Lanterna.ENDS[1] if who == "orange" else -Lanterna.ENDS[0]
		add_part(p, "light_" + who, Lanterna.POST[who], LightPost.first(Lanterna.START[who]))
		var c := LightPost.Rag.new() # the cloth for this mirror belongs to the friend
		c.who = other(who)
		c.post = p
		add_part(c, "rag_" + who, Lanterna.RAG[who], {"by": ""})
	for r: Array in [["boss_rail_w", TidePool.WEST], ["boss_rail_e", TidePool.EAST]]:
		var f := Fence.new()
		f.from = Vector3(r[1], 1, 1.15)
		f.to = Vector3(r[1], 1, 6.75)
		f.col = Props.WOOD
		add_part(f, r[0], f.from, {"up": false})
	k.props = ["light_orange", "light_coral", "rag_orange", "rag_coral", "boss_rail_w", "boss_rail_e"]
	k.call_ = "Something is coming out of the sea!"
	k.won_ = "She sleeps, and the lighthouse shines again. Well done!"
	add_board("b3", Vector3(58.4, 1, 3.4), "Who took the light?", "", [["She wears the lamp of the lighthouse."], ["Each of you lights the mirror of the FRIEND."], ["Then the light runs back, too bright for her."], ["Only your friend can wipe ink off your mirror."]])


func skip_to_boss() -> void:
	solve_now("cipher")
	for k in 2:
		set_state("gate_%d" % k, {"open": true})
	stage = 2
	notes.clear()
	for who: String in players:
		players[who].teleport(parts.pack_boss.start_at[0 if who == "orange" else 1])
	objective_changed.emit()


func puzzle_done(s: int) -> bool:
	return parts[["lock", "mirrors", "cipher"][s]].solved()


## No bushes and stones where the mirrors will stand.
func plant_fits(x: float, _z: float) -> bool: return x < TidePool.LEFT - 1.0 or x > TidePool.RIGHT + 1.0


func task(s: int, _who: String) -> String:
	return ["Open the lock: set the symbols in order", "Guide the light into the lamp house", "Answer the flashes in code"][s]


func objective(who: String) -> String:
	if stage == 2 and puzzle_done(2) and not parts.pack_boss.state.on and not parts.pack_boss.state.done and not players.values().all(parts.pack_boss._inside):
		return "Something is coming. Call %s here!" % other(who).capitalize() if parts.pack_boss._inside(players[who]) else "Something is coming. Go to the wall!"
	return super(who)


func hint(who: String) -> String:
	if fighting():
		return parts.boss.hint(who)
	return ["Look for symbols that cannot be first or last. Draw five boxes in your mind and fill in what is certain.", "Start at the lamp house and trace the light backwards. Which mirror could have sent it there?", "Orange names the symbols one by one, Coral answers with the translation. Do the special rule last."][mini(stage, 2)]


func _process(delta: float) -> void:
	super(delta)
	if _lamp:
		_lamp.rotation.y += delta * (1.6 if stage > 1 else 0.5)


func _coast() -> void:
	var t := terrain
	finish_ground(-8, 7)
	var r := RandomNumberGenerator.new()
	r.seed = 15
	for x in range(-10, 96): # low cliffs behind the rooms
		for z in range(-13, -8):
			if x >= 29 and x < 50:
				continue
			t.put(x, z, 2 + int((-8 - z) * 0.8) + r.randi_range(0, 1), "grass" if r.randf() > 0.1 else "stone")
	for x in range(-8, 0):
		for z in range(-8, 7):
			t.put(x, z, 2 + mini(-1 - x, 3) + r.randi_range(0, 1) if x < -2 else 1, "grass" if x < -2 else "sand")
	for i in 44: # rocks in the sea
		var x := r.randi_range(-6, 92)
		var z := r.randi_range(10, 18)
		t.put(x, z, r.randi_range(0, 1), "stone")
	for i in 5:
		var cx := r.randi_range(-10, 95)
		for x in range(cx - 4, cx + 4):
			for z in range(-44, -36):
				t.put(x, z, maxi(1, 6 - maxi(absi(x - cx), absi(z + 40)) + r.randi_range(0, 1)))
	t.build()
	t.add_water(Rect2(-60, -60, 210, 100), Vector3(0.35, 0, 0.25))
	Horizon.add(self, t, "green", 2)
	# the lighthouse itself, behind the last room
	var b := []
	for i in 9:
		b.append([Vector3(0, 0.8 + i * 1.3, 0), Vector3(4.2 - i * 0.16, 1.3, 4.2 - i * 0.16), Color(0.90, 0.26, 0.24) if i % 2 else Color(0.98, 0.95, 0.90), false, "flags"])
	b.append([Vector3(0, 12.3, 0), Vector3(4.2, 0.4, 4.2), Color(0.98, 0.96, 0.92)])
	b.append([Vector3(0, 1.3, 2.1), Vector3(1.1, 1.9, 0.2), Props.WOOD])
	var tower := Vox.node(b, 0.06)
	tower.position = Vector3(80.0, 3.4, -11.4)
	add_child(tower)
	var head := Vox.node(lamp_room(), 0.06)
	head.position = TOP
	head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(head)
	_lamp = Node3D.new()
	_lamp.position = TOP
	_lamp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_lamp)
	for s: float in [-1.0, 1.0]:
		var ray := Props.sun_ray(Vector2(3.4, 26), 0.42)
		ray.rotation = Vector3(-PI / 2, s * PI / 2, 0)
		ray.position = Vector3(s * 13, 0, 0)
		_lamp.add_child(ray)
	parts.boss.tower = head
	parts.boss.rays = _lamp
	lanterns([Vector3(1.4, 1, -6.8), Vector3(22.6, 1, 5.6), Vector3(22.6, 1, -6.6), Vector3(26.2, 1, -6.6), Vector3(53.6, 1, 2.0), Vector3(57.4, 1, 5.6), Vector3(82.6, 1, -6.8)])
	trees([[2.0, -9.8], [10.5, -10.2, 1.1], [19.0, -10.0], [26.6, -10.4, 1.2], [53.0, -10.6], [60.0, -10.2, 1.1], [62.2, -11.0], [90.0, -4.6], [94.4, -4.8], [-5.0, 3.0]])
	Camp.decorate(self, t, Rect2(-8, -13, 104, 21), 0.34, 41, busy)
	for x: float in [10.0, 40.0, 70.0]:
		var m := Fx.motes(Vector3(13, 2.4, 6), 26)
		m.position = Vector3(x, 3.4, 0)
		add_child(m)


## The upper end of the lighthouse, its light in the middle.
static func lamp_room() -> Array:
	var red := Color(0.90, 0.24, 0.24)
	var b := [[Vector3.ZERO, Vector3(1.6, 1.8, 1.6), Props.GLOW, true], [Vector3(0, 1.2, 0), Vector3(3.6, 0.5, 3.6), red], [Vector3(0, 1.7, 0), Vector3(2.2, 0.6, 2.2), red]]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.append([Vector3(sx * 1.4, 0, sz * 1.4), Vector3(0.3, 2.0, 0.3), Props.GREY_D])
	return b
