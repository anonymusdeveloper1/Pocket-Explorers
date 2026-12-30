class_name Mine
extends Trail
## Challenge 7, Crystal Mine. Easy: give a golem its list of commands. Medium:
## uncover a crystal picture. Hard: slide heavy slabs to free the gold one. Then the
## slabs sink away, and Digmore, the mole, digs his way up where they lay.

var golems: Array = []
var pictures: Array = []
var yards: Array = []


func title() -> String: return "Crystal Mine"


func _build() -> void:
	rooms = [[0, 28, 0], [29, 56, 0], [57, 87, 0]]
	wall_kind = "rock"
	terrain.water_y = -9.0
	golems = [Puzzles2.Golem.sized(4, 2).make(fresh("golem1")), Puzzles2.Golem.sized(5, 2).make(fresh("golem2")), Puzzles2.Golem.sized(6, 3).make(fresh("golem3"))]
	pictures = [Puzzles2.Picture.sized(4, 4).make(fresh("picture1")), Puzzles2.Picture.sized(5, 5).make(fresh("picture2")), Puzzles2.Picture.sized(6, 5).make(fresh("picture3"))]
	for k in ["slabs1", "slabs2", "slabs3"]:
		var b: Array = Bank.SEEDS[k]
		yards.append(Puzzles2.Slabs.from(b[rng.randi_range(0, b.size() - 1)]))
	Atmosphere.add(self, Vector3(-62, -28, 0), "cave")
	for k in 3:
		floor_room(k, -8, 7, "stone" if k % 2 else "slate")
		close_room(k, -8, 7)
	_building = 0
	var g := Machines2.GolemMap.new()
	g.begin(golems)
	g.view_area = rect(0)
	g.view_scale = 1.6
	g.view_pull = 0.75
	add_part(g, "golem", Vector3(14, 1, -0.6))
	for i in 6:
		add_knob(g, "golem_%d" % i, Vector3(14, 1, 0.75) + g.slot(i), i, "", "orange" if i % 2 == 0 else "coral", "CHANGE")
	add_knob(g, "golem_run", Vector3(21.6, 1, 3.4), 99, "GO!", "", "GO")
	add_board("b0", Vector3(4.6, 1, -2.6), "The golem", "", [["Give the golem a list of commands."], ["It must walk to the green field."], ["It repeats the whole list as often as the"], ["golden number says. Crystals block its way."], ["Arrows: ahead, turn left, turn right."]])
	_building = 1
	var p := Machines2.PictureFloor.new()
	p.cell = 2.0
	p.begin(pictures)
	p.view_area = rect(1)
	p.view_scale = 1.6
	p.view_pull = 0.68
	p.view_at = Vector3(43, 1, -1.4)
	add_part(p, "picture", Vector3(43, 1, -0.8))
	add_board("b1", Vector3(33.2, 1, -4.4), "Crystal picture", "", [["Find the hidden picture of glowing crystals."], ["Numbers give the length of each glowing group"], ["in that row or column, in order."], ["Between two groups there is at least one dark tile."], ["Touch once: glow. Twice: a cross for 'not here'."]])
	add_board("b1o", Vector3(33.2, 1, 3.6), "Orange reads the rows", "orange", [], func(): return Machines2.PictureFloor.lines(p.logic(), "orange"))
	add_board("b1c", Vector3(52.6, 1, 3.6), "Coral reads the columns", "coral", [], func(): return Machines2.PictureFloor.lines(p.logic(), "coral"))
	add_knob(p, "picture_r", Vector3(52.8, 1, -3.4), -1, "START OVER", "")
	_building = 2
	var y := Machines2.SlabYard.new()
	y.begin(yards)
	y.view_area = rect(2)
	y.view_scale = 1.6
	y.view_pull = 0.72
	y.view_at = Vector3(70.5, 1, -1.2)
	add_part(y, "yard", Vector3(70.5, 1, -1.0))
	add_board("b2", Vector3(61.4, 1, -3.8), "Heavy slabs", "", [["Slide the gold slab out through the green exit."], ["Slabs only move along their arrows."], ["Orange pushes the ones lying left to right,"], ["Coral the ones lying up and down."], ["Stand on an arrow to push that way. Three yards."]])
	add_knob(y, "yard_r", Vector3(79.8, 1, 3.6), -1, "START OVER", "")
	_mole()
	_cave()


## The boss comes to the room of the slabs. Two rails keep both explorers where he digs.
func _mole() -> void:
	var b := Digmore.new()
	gone_deep = 5.2
	var k := boss_room(b, Rect2(61.4, -7.6, 17.6, 14.2), 1.0, Digmore.HOME, Digmore.first(), ["yard", "yard_r", "b2"], [Vector3(69.6, 1.05, 5.2), Vector3(62.4, 1.05, 1.9)])
	var g := GoldGrip.new()
	g.boss = b
	add_part(g, "boss_gold", Digmore.HOME)
	for r: Array in [["boss_rail_w", 60.8], ["boss_rail_e", 79.4]]:
		var f := Fence.new()
		f.from = Vector3(r[1], 1, -7.8)
		f.to = Vector3(r[1], 1, 6.8)
		f.col = Props.WOOD
		add_part(f, r[0], f.from, {"up": false})
	k.props = ["boss_rail_w", "boss_rail_e"]
	k.call_ = "Something digs its way up!"
	k.won_ = "He sleeps, and his lamp lights the way out. Well done!"
	add_board("b3", Vector3(59.6, 1, 3.0), "What digs down there?", "", [["Nobody sees him while he digs."], ["You only see which lamp your FRIEND needs."], ["Say it! Where both lights cross he is blind."], ["One keeps him in the light, one puts out his lamp."]])


func skip_to_boss() -> void:
	solve_now("yard")
	for k in 2:
		set_state("gate_%d" % k, {"open": true})
	stage = 2
	notes.clear()
	for who: String in players:
		players[who].teleport(Vector3(66.4 if who == "orange" else 64.2, 1.05, 5.2))
	objective_changed.emit()


func puzzle_done(s: int) -> bool: return parts[["golem", "picture", "yard"][s]].solved()


func objective(who: String) -> String:
	if stage == 2 and puzzle_done(2) and not parts.pack_boss.state.on and not parts.pack_boss.state.done and not players.values().all(parts.pack_boss._inside):
		return "It rumbles in the middle. Go there!"
	return super(who)


func task(s: int, _who: String) -> String:
	return ["Program the golem to reach green", "Uncover the crystal picture", "Free the gold slab"][s]


func hint(who: String) -> String:
	if fighting():
		return parts.boss.hint(who)
	return ["Follow the list with your finger, step by step, then follow it again from where the golem stands. Which way does it face the second time?", "Start with the longest numbers: in a row of five, a group of four must cover the middle three. Mark tiles that stay dark.", "Which slab stands right in front of the gold one? Ask what blocks that slab, and what blocks the next one. Then undo the chain from the end."][mini(stage, 2)]


func _cave() -> void:
	var t := terrain
	finish_ground(-8, 7, "slate")
	var r := RandomNumberGenerator.new()
	r.seed = 105
	for x in range(-8, 99):
		for z in range(-14, -8):
			t.put(x, z, 5 + int((-8 - z) * 1.1) + r.randi_range(0, 2), "rock")
	for z in range(-8, 9):
		for x in range(-8, 0):
			t.put(x, z, 1 if x >= -2 else 4 + r.randi_range(0, 2), "slate" if x >= -2 else "rock")
	for x in range(-2, 88):
		t.put(x, 7, 2, "rock")
	barrier(-3, 6.95, 100, 7.2)
	var b := []
	for x in range(3, 90, 9): # timber frames against the wall
		b.append([Vector3(x, 3.6, -7.7), Vector3(0.5, 5.2, 0.5), Props.WOOD_D])
		b.append([Vector3(x + 4.5, 5.9, -7.68), Vector3(9.0, 0.5, 0.54), Props.WOOD])
	add_child(Vox.node(b, 0.05))
	for i in 46: # crystals
		var wall := i % 2 == 0
		var x := r.randf_range(-1, 97)
		var z := r.randf_range(-8.4, -7.4) if wall else (6.4 if i % 4 == 1 else -7.0)
		if not wall and z < 0.0 and x > 6.5 and x < 21.0: # there the golem walks
			continue
		if wall and x > 2.0: # beside a post, not behind it
			var post := 3.0 + roundf((x - 3.0) / 9.0) * 9.0
			if absf(x - post) < 1.1:
				x = post + (1.1 if x > post else -1.1)
		if busy(x, z) or x > 60.5 and x < 80.0 and (not wall or x > 66.0 and x < 75.0): # Digmore needs the floor, and his board the wall
			continue
		var c: Color = [Color(0.35, 0.80, 1.0), Color(0.80, 0.48, 1.0), Color(0.30, 0.95, 0.72)][r.randi() % 3]
		var bx := []
		for k in 4:
			var h := r.randf_range(0.5, 1.7) * (0.35 if z > 0 else 1.0) # low in front, so nobody is hidden
			bx.append([Vector3(r.randf_range(-0.4, 0.4), h * 0.5, r.randf_range(-0.25, 0.25)), Vector3(0.24, h, 0.24), c.darkened(r.randf() * 0.25), true])
		var n := Vox.node(bx, 0.0)
		n.position = Vector3(x, 1.2 + r.randf_range(2.4, 5.0) * 0.5 if wall else 1.0, z)
		t.bare.append(Rect2(x - 0.9, z - 0.9, 1.8, 1.8)) # no stone in front of it
		n.rotation.z = r.randf_range(-0.4, 0.4)
		add_child(n)
		if i % 7 == 0:
			add_child(Props.light(n.position + Vector3(0, 0.6, 1.4), c, 1.7, 8.0))
	t.build()
	for q: Array in [[89.6, -6.8, 1.3, 0], [91.2, -7.3, 0.8, 1], [96.6, -6.4, 1.5, 2], [97.2, 5.2, 1.0, 1], [95.4, 5.9, 0.6, 0], [90.2, 6.0, 0.7, 2]]: # they light the way out
		var c: Color = [Color(0.35, 0.80, 1.0), Color(0.80, 0.48, 1.0), Color(0.30, 0.95, 0.72)][q[3]]
		var bx := []
		for k in 4:
			var h: float = q[2] * r.randf_range(0.5, 1.2)
			bx.append([Vector3(r.randf_range(-0.45, 0.45), h * 0.5, r.randf_range(-0.3, 0.3)), Vector3(0.26, h, 0.26), c.darkened(r.randf() * 0.25), true])
		var n := Vox.node(bx, 0.0)
		n.position = Vector3(q[0], 1, q[1])
		n.rotation.z = r.randf_range(-0.2, 0.2)
		add_child(n)
		if q[2] > 1.2:
			add_child(Props.light(n.position + Vector3(0, 1.0, 1.2), c, 1.7, 8.0))
	lanterns([Vector3(1.4, 1, -6.6), Vector3(26.0, 1, 5.4), Vector3(26.0, 1, -6.6), Vector3(30.6, 1, -6.8), Vector3(54.4, 1, 5.4), Vector3(58.8, 1, 5.4), Vector3(84.8, 1, -6.8)])
	for c: Array in [[2.2, 5.6, 0.9], [30.4, 5.6, 0.8], [81.4, -6.6, 1.0]]:
		var n := Props.crate(c[2])
		n.position = Vector3(c[0], 1, c[1])
		add_child(n)
	for x: float in [14.0, 43.0, 72.0]:
		var m := Fx.motes(Vector3(13, 2.2, 6), 34)
		m.position = Vector3(x, 3.0, 0)
		add_child(m)
