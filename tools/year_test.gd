extends Node
## Season Shore. Every layout: there is a way, everybody has to ring, and neither the beanstalk nor the cracks are only for show.
## Then the lake: closed paths, bells that bring one's own season, the wave, who falls in, cracks that carry only one, the beanstalk,
## the lifebuoy, a new round. And with one person the AIs do their part and wait.
## godot --headless --path . res://tools/year_test.tscn [-- layouts year1 year2 | lake | alone]

var bad := 0
var lv: SeasonShore


func check(what: String, ok: bool, more: Variant = "") -> void:
	bad += 0 if ok else 1
	print("  %s %s %s" % ["ok  " if ok else "BAD ", what, more if not ok else ""])


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func _ready() -> void:
	Settings.keep = false
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or a[0] == "layouts":
		_layouts(a.slice(1) if a.size() > 1 else YearLogic.SEEDS.keys())
	if a.is_empty() or a[0] == "lake":
		Engine.time_scale = 3.0
		await _paths()
		await _cracks()
		await _beanstalk()
		await _rounds()
	if a.is_empty() or a[0] == "alone":
		Net.host_room()
		for i in 3:
			Net.add_robot()
		Engine.time_scale = 4.0
		await _alone()
		Net.leave()
	Engine.time_scale = 1.0
	print("YEAR-TEST %s" % ("ok" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(0 if bad == 0 else 1)


func _layouts(kinds: Array) -> void:
	var make := {
		"year1": func(): return YearLogic.sized(6, 1), "year2": func(): return YearLogic.sized(7, 2), "year3": func(): return YearLogic.sized(8, 2, 2),
		"year4": func(): return YearLogic.sized(9, 2, 3), "year5": func(): return YearLogic.sized(8, 2, 0, 3), "year6": func(): return YearLogic.sized(9, 2, 2, 3),
	}
	for k: String in kinds:
		var wrong := []
		var least := 99
		var most := 0
		var slow := 0
		for s: int in YearLogic.SEEDS[k]:
			var l: YearLogic = make[k].call().make(s)
			var g := l.grade()
			least = mini(least, g)
			most = maxi(most, g)
			var way := l.solve(l.start())
			var fine: bool = g > 0 and l.won(l.walk(l.start(), way)) and TeamLogic.needs_all(l)
			var r := RandomNumberGenerator.new() # and from every wrong turn there is a way on
			r.seed = s
			var at := l.start()
			for i in 24:
				var on := range(l.moves()).filter(func(q): return not l.step(at, q).is_empty())
				if on.is_empty() or l.won(at):
					break
				at = l.step(at, on[r.randi_range(0, on.size() - 1)])
				if i % 4 < 3:
					continue
				var u := Time.get_ticks_msec()
				var next := l.solve(at)
				slow = maxi(slow, Time.get_ticks_msec() - u)
				fine = fine and next != [-1] and l.won(l.walk(at, next))
			if not fine:
				wrong.append(s)
		check("%s: %d layouts, %d to %d rings, at most %d ms to think" % [k, YearLogic.SEEDS[k].size(), least, most, slow], wrong.is_empty() and YearLogic.SEEDS[k].size() >= 30, wrong)


func _open(bots := false, seed_ := 7) -> void:
	lv = SeasonShore.new()
	lv.world_seed = seed_
	lv.offline = not bots
	add_child(lv)
	await wait(0.6)


func _close() -> void:
	remove_child(lv)
	lv.queue_free()
	await get_tree().process_frame


## The first lake with a layout made for this test.
func _made(path: Array, goal: Array, more := {}) -> YearField:
	await _open()
	var l := YearLogic.new()
	l.cfg = {"path": path, "thin": [], "bell": [0, 4], "goal": goal, "first": YearLogic.SUMMER, "care": [], "vine": -1, "order": []}
	l.cfg.merge(more, true)
	l._ways()
	var m := lv.field(0)
	m.rounds = [l]
	m.state = {"round": 0, "s": l.start()}
	m.apply({}, true)
	await wait(1.0)
	return m


func _put(m: YearField, who: String, place: int) -> Player:
	var p: Player = lv.players[who]
	p.teleport(m.global_position + YearField.corner(place, lv.crew().find(who)) + Vector3(0, 0.05, 0))
	return p


## Like somebody who holds the stick in one direction.
func _push(p: Player, way: Vector2, time: float, jump := false) -> void:
	p.move = way
	var t := 0.0
	while t < time:
		if jump and p.is_on_floor():
			p.press_jump()
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	p.move = Vector2.ZERO
	await wait(0.2)


func _paths() -> void:
	# from the left shore to island 4 in winter, from there to 5 in spring
	var m := await _made([[8, YearLogic.WINTER], [2, YearLogic.SPRING]], [4, 4, 5, 5])
	var o: Player = lv.players.orange
	var at := m.global_position
	o.teleport(at + Vector3(-0.9, 0.05, 1.0))
	await _push(o, Vector2(1, 0), 1.6, true)
	check("a path that is not there lets nobody through, not even with a jump", m.place_of(o.global_position) == 0 and o.global_position.x < at.x + 0.3, o.global_position - at)
	o.teleport(at + Vector3(-0.9, 0.05, -2.0))
	await _push(o, Vector2(1, 0), 1.2, true)
	check("and nobody gets into the water", o.global_position.x < at.x + 0.3 and m.state.s[0] == 0, o.global_position - at)
	var c := _put(m, "cobalt", 0)
	c.teleport(m.bells[0].global_position + Vector3(0, 0.05, 1.3))
	await wait(0.3)
	check("at the bell the button says RING", lv.use_label("cobalt") == "RING", lv.use_label("cobalt"))
	lv.active = "cobalt"
	lv.press_use(true)
	lv.press_use(false)
	await wait(0.1)
	check("Cobalt rings, and winter comes", m.state.s[4] == YearLogic.WINTER, m.state)
	check("it runs over the land like a wave", m.season_at(Vector3(19, 0, 0)) == YearLogic.SUMMER and m.season_at(m._from) == YearLogic.WINTER, [m.season_at(Vector3(19, 0, 0)), m.season_at(m._from)])
	await wait(1.8)
	check("until it is everywhere", m.season_at(Vector3(19, 0, 0)) == YearLogic.WINTER and lv.year.season == YearLogic.WINTER, m.season_at(Vector3(19, 0, 0)))
	check("the same season again can't be rung", lv.use_label("cobalt") == "", lv.use_label("cobalt"))
	o.teleport(at + Vector3(-0.9, 0.05, 1.0))
	await _push(o, Vector2(1, 0), 1.5)
	check("now one can walk over", m.place_of(o.global_position) == 4 and m.state.s[0] == 4, [o.global_position - at, m.state.s])
	o.teleport(at + YearField.isle(4) + Vector3(1.0, 0.05, 0))
	await _push(o, Vector2(1, 0), 1.2, true)
	check("but not on where it takes spring", m.place_of(o.global_position) == 4, o.global_position - at)
	# somebody is still on the ice when it melts
	c.teleport(at + Vector3(1.0, 0.05, 1.0))
	var v := _put(m, "violet", 4)
	await wait(0.4)
	check("whoever is over the water still counts as where they were", m.state.s[2] == 0 and m.on_the_way(), m.state.s)
	v.teleport(m.bells[4].global_position + Vector3(1.0, 0.05, 1.0))
	await wait(0.4)
	check("Violet is on the island with a bell", lv.use_label("violet") == "RING", [lv.use_label("violet"), m.state.s])
	lv._use("violet", m.bells[4].id, true, v.global_position)
	await wait(1.0)
	check("Violet rings, and who was on the ice is back at the shore", m.place_of(c.global_position) == 0 and c.global_position.x < at.x and m.state.s[2] == 0, [c.global_position - at, m.state])
	# the lifebuoy
	o.teleport(at + YearField.isle(4) + Vector3(1.3, 0.05, 1.3))
	await wait(0.3)
	check("at the lifebuoy the button says SWIM", lv.use_label("orange") == "SWIM", lv.use_label("orange"))
	lv._use("orange", m.buoys[3].id, true, o.global_position)
	await wait(0.8)
	check("and one swims back to the shore", m.place_of(o.global_position) == 0 and m.state.s[0] == 0, [o.global_position - at, m.state.s])
	check("nobody was hurt", lv.hearts.values().all(func(h): return h == Level.HEARTS), lv.hearts)
	await _close()


func _cracks() -> void:
	var m := await _made([[8, YearLogic.WINTER], [2, YearLogic.SPRING]], [4, 4, 5, 5], {"thin": [0]})
	var at := m.global_position
	m.press("cobalt", 2)
	await wait(2.0)
	var o: Player = lv.players.orange
	var c: Player = lv.players.coral
	o.teleport(at + Vector3(-0.6, 0.05, 1.0))
	c.teleport(at + Vector3(-1.7, 0.05, 1.0))
	o.move = Vector2(1, 0)
	await wait(0.35)
	await _push(c, Vector2(1, 0), 1.6, true)
	o.move = Vector2.ZERO
	check("over a cracked path only the first one gets", m.place_of(o.global_position) == 4 and m.place_of(c.global_position) == 0 and c.global_position.x < at.x + 0.3, [o.global_position - at, c.global_position - at])
	check("then it is used up", m.state.s[6] == 1 and not m.there(8), m.state.s)
	c.teleport(at + Vector3(-0.9, 0.05, 1.0))
	await _push(c, Vector2(1, 0), 1.0, true)
	check("and carries nobody any more", m.place_of(c.global_position) == 0, c.global_position - at)
	lv.players.cobalt.teleport(m.bells[0].global_position + Vector3(0, 0.05, 1.3))
	await wait(0.3)
	check("Cobalt may ring winter once more", lv.use_label("cobalt") == "RING", lv.use_label("cobalt"))
	lv._use("cobalt", m.bells[0].id, true, lv.players.cobalt.global_position)
	await wait(0.6)
	c.teleport(at + Vector3(-0.9, 0.05, 1.0))
	await _push(c, Vector2(1, 0), 1.5)
	check("and it carries the next one", m.place_of(c.global_position) == 4 and m.state.s.slice(0, 2) == [4, 4], [c.global_position - at, m.state.s])
	await _push(c, Vector2(-1, 0), 1.6, true)
	check("nobody walks back over it", m.place_of(c.global_position) == 4, c.global_position - at)
	await _close()


func _beanstalk() -> void:
	var m := await _made([[8, YearLogic.WINTER], [2, YearLogic.ALWAYS]], [5, 5, 5, 5], {"care": [4, 5], "vine": 1, "order": [YearLogic.SPRING, YearLogic.AUTUMN]})
	_put(m, "violet", 0)
	m.press("coral", YearLogic.SPRING)
	await wait(0.7)
	check("with nobody beside it the beanstalk doesn't grow", m.state.s[5] == 0, m.state.s)
	m.press("cobalt", YearLogic.WINTER)
	await wait(1.6)
	_put(m, "violet", 4)
	await wait(0.6)
	m.press("coral", YearLogic.SPRING)
	await wait(0.7)
	check("with somebody beside it, it grows when its season comes", m.state.s[5] == 1 and m._bean_step == 1, m.state.s)
	m.press("cobalt", YearLogic.WINTER)
	await wait(0.7)
	check("a wrong season, and it begins again", m.state.s[5] == 0, m.state.s)
	for mv: int in [YearLogic.SPRING, YearLogic.AUTUMN]:
		m.press(lv.crew()[mv], mv)
		await wait(0.7)
	check("both in the right order, and it is grown", m.state.s[5] == 2 and m.there(2), m.state.s)
	var v: Player = lv.players.violet
	v.teleport(m.global_position + YearField.isle(4) + Vector3(0.6, 0.05, 0))
	await _push(v, Vector2(1, 0), 1.7)
	check("its leaves are a path", m.place_of(v.global_position) == 5, v.global_position - m.global_position)
	m.press("cobalt", YearLogic.WINTER)
	await wait(1.8)
	check("in every season", m.there(2) and m.state.s[5] == 2, m.state.s)
	for w: String in lv.crew():
		_put(m, w, 5)
	await wait(1.4)
	check("all four at their flags, and it is solved", m.state.get("won", 0) == 1, m.state)
	await wait(3.4)
	check("then every path is there", m.solved() and m.there(8) and m.there(2), m.state)
	await _close()


func _rounds() -> void:
	await _open()
	var m := lv.field(0)
	for who: String in lv.crew():
		_put(m, who, m.y().cfg.goal[lv.crew().find(who)])
	await wait(1.6)
	check("a round is done", m.state.get("won", 0) == 1, m.state)
	await wait(4.2)
	check("the next one washes everybody ashore", m.state.round == 1 and m.state.s == m.y().start() and lv.players.values().all(func(p): return m.place_of(p.global_position) == 0), [m.state, lv.players.values().map(func(p): return p.global_position - m.global_position)])
	check("it begins in its own season", lv.year.season == m.y().cfg.first, [lv.year.season, m.y().cfg.first])
	await _close()


## One person who does nothing at first, and then their part.
func _alone() -> void:
	await _open(true, 5)
	lv.set_meta("bot", true)
	var m := lv.field(0)
	var me_ := lv.active
	lv.players[me_].teleport(m.global_position + Vector3(-1.6, 0.05, 6.0))
	var k: int = lv.crew().find(me_)
	var stuck := 0.0
	var waited := false
	var was := []
	var t := 0.0
	while m.state.round == 0 and t < 150.0:
		await wait(0.5)
		t += 0.5
		stuck = stuck + 0.5 if was == m.state.s else 0.0
		was = m.state.s.duplicate()
		if stuck < 7.0 or m.finished():
			continue
		waited = true
		var way := m.y().solve(m.state.s)
		var i := m.y().early(m.state.s, way, me_)
		if i < 0:
			continue
		if way[i] >= 8:
			_put(m, me_, (way[i] - 8) % YearLogic.NODES)
		else:
			m.press(me_, way[i])
		stuck = 0.0
	check("the three AIs wait for you, and with your part it gets solved", m.state.round == 1 and waited, [m.state, t, waited])
	check("and nobody had to swim", m.state.get("swam", [0])[0] == 0, m.state)
	await _close()
