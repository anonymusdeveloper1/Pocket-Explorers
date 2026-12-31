extends Node
## Penguin Pass. Every layout: there is a way, everybody has to throw, few answers. Then throwing and catching: taking the baby,
## turning, all the reasons why a throw is not possible, fish, wind, putting it down, starting again, one who stands in the ring
## and one too many. And with one person the AIs do their part, wait, and stand where that person looks.
## godot --headless --path . res://tools/toss_test.tscn

var bad := 0
var lv: PenguinPass


func check(what: String, ok: bool, more: Variant = "") -> void:
	bad += 0 if ok else 1
	print("  %s %s %s" % ["ok  " if ok else "BAD ", what, more if not ok else ""])


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func _ready() -> void:
	Settings.keep = false
	_layouts()
	Net.host_room()
	for i in 3:
		Net.add_robot()
	Engine.time_scale = 4.0
	await _throwing()
	await _fish_and_wind()
	await _alone("violet")
	Engine.time_scale = 1.0
	Net.leave()
	print("TOSS-TEST %s" % ("ok" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(0 if bad == 0 else 1)


func _layouts() -> void:
	var make := {
		"toss1": func(): return TossLogic.sized(6, 4, 1, 0, 2, 5, 3), "toss2": func(): return TossLogic.sized(7, 5, 1, 0, 3, 8, 2), "toss3": func(): return TossLogic.sized(7, 5, 1, 1, 3, 8, 2),
		"toss4": func(): return TossLogic.sized(7, 5, 1, 2, 3, 9, 2), "toss5": func(): return TossLogic.sized(7, 5, 1, 2, 3, 8, 2, true), "toss6": func(): return TossLogic.sized(7, 5, 2, 2, 3, 8, 6, true),
	}
	for k: String in TossLogic.SEEDS:
		var wrong := []
		var least := 9999
		var most := 0
		var slow := 0
		for s: int in TossLogic.SEEDS[k]:
			var l: TossLogic = make[k].call().make(s)
			var g := l.grade()
			least = mini(least, g)
			most = maxi(most, g)
			var way := l.solve(l.start())
			var fine: bool = g > 0 and way.size() == 1 + 4 * l.times and l.won(l.walk(l.start(), way)) and TeamLogic.needs_all(l)
			for i in 4: # everybody throws equally often
				fine = fine and way.filter(func(m): return m >= 8 and (m - 8) / 16 == i).size() == l.times
			var r := RandomNumberGenerator.new() # and from every wrong turn there is a way on
			r.seed = s
			var at := l.start()
			for i in 30:
				var on := range(4).filter(func(q): return not l.step(at, q).is_empty()) + l.throws(at)
				if on.is_empty() or l.won(at):
					break
				at = l.step(at, on[r.randi_range(0, on.size() - 1)])
				var u := Time.get_ticks_msec()
				var next := l.solve(at)
				slow = maxi(slow, Time.get_ticks_msec() - u)
				fine = fine and next != [-1] and l.won(l.walk(at, next))
			if not fine:
				wrong.append(s)
		check("%s: %d layouts, %d to %d ways to go wrong, at most %d ms to think" % [k, TossLogic.SEEDS[k].size(), least, most, slow], wrong.is_empty() and TossLogic.SEEDS[k].size() >= 20, wrong)


func _open(bots: bool, seed_ := 7) -> void:
	lv = PenguinPass.new()
	lv.world_seed = seed_
	lv.offline = not bots
	add_child(lv)
	await wait(0.5)


func _close() -> void:
	remove_child(lv)
	lv.queue_free()
	await get_tree().process_frame


func _calm(m: TossField) -> void:
	await get_tree().physics_frame
	while m.busy > 0.0 and m.state.get("won", 0) <= m.state.round: # at home it goes on with the next one soon
		await get_tree().physics_frame
	await wait(0.3 if m.busy <= 0.0 else 1.1)


## All but these stand in front of the ice.
func _clear(m: TossField, but := []) -> void:
	for w: String in lv.crew():
		if not w in but and not lv.players[w].seated():
			lv.players[w].teleport(m.asides[lv.crew().find(w)].global_position + Vector3(0, 0.05, 0))


## One move, by those whose it is.
func _do(m: TossField, mv: int) -> void:
	var who := m.t().who(mv)
	if mv < 4:
		m.press(who, mv)
		await _calm(m)
		return
	lv._change(who, m.id, TossField.TURN + (mv - 8) / 4 % 4)
	await wait(0.2)
	var c := m.ring()
	if c != m.t().cfg.nest:
		var them: String = lv.crew()[(mv - 8) % 4]
		_clear(m, [them])
		lv.players[them].teleport(m.stand_at(c) + Vector3(0.3, 0.05, 0))
	await wait(0.3)
	lv._use(who, m.grips[lv.crew().find(who)].id, true, lv.players[who].global_position)
	await _calm(m)


func _throwing() -> void:
	await _open(false)
	var m: TossField = lv.parts.toss1
	var l := m.t()
	var way := l.solve(l.start())
	var who := l.who(way[0])
	var p: Player = lv.players[who]
	lv.active = who
	var to := m.mound.global_position
	for d: Vector3 in [Vector3(0, 0, 1.2), Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, -1.2)]:
		if m.is_open(m.cell_of(to + d)) or m.cell_of(to + d) < 0:
			p.teleport(to + d + Vector3(0, 0.05, 0))
			break
	await wait(0.3)
	check("beside the baby penguin the button says GRAB", lv.use_label(who) == "GRAB", lv.use_label(who))
	lv.press_use(true)
	lv.press_use(false)
	await wait(1.2)
	check("a press, and it is held", m.holds() == who and p.seat == m.grips[lv.crew().find(who)] and lv.use_label(who) == "THROW", [m.state, lv.use_label(who)])
	check("it is in the hands", m._chick.global_position.distance_to(p.global_position) < 1.5 and m._chick.global_position.y > p.global_position.y + 0.3, m._chick.global_position)
	var was := p.global_position
	p.move = Vector2(1, 0)
	await wait(0.3)
	p.move = Vector2.ZERO
	await wait(0.3)
	check("the stick only turns whoever holds it", p.global_position.distance_to(was) < 0.1 and m.state.dir == 0, [p.global_position, was, m.state.dir])
	p.move = Vector2(0, -1)
	await wait(0.3)
	p.move = Vector2.ZERO
	await wait(0.4)
	check("and to every side", m.state.dir == 3, m.state.dir)
	# nobody there
	var d: int = (way[1] - 8) / 4 % 4
	lv._change(who, m.id, TossField.TURN + d)
	_clear(m)
	await wait(0.3)
	var before: Array = m.state.s.duplicate()
	lv.press_use(true)
	lv.press_use(false)
	await wait(0.4)
	check("nobody in the ring: it is not thrown", m.state.s == before and m.refusal().begins_with("Somebody has to stand"), [m.state.s, m.refusal()])
	var reasons := {}
	for q in 4:
		lv._change(who, m.id, TossField.TURN + q)
		await wait(0.15)
		var c := m.ring()
		reasons[m.refusal()] = true
		if (c < 0 or not m.is_open(c)) and m.ready_throw() >= 0:
			check("no throw into the water, against a pillar or away from the ice", false, [q, c])
	check("it says why something is not possible: %d reasons" % reasons.size(), reasons.size() >= 2, reasons.keys())
	# the right one stands there, and one more
	await _do(m, way[1])
	var j: String = lv.crew()[(way[1] - 8) % 4]
	check("somebody in the ring catches it", m.holds() == j and lv.players[j].seat == m.grips[lv.crew().find(j)] and p.seat == null, m.state.s)
	check("and stands in the middle of the place", lv.players[j].global_position.distance_to(m.stand_at(m.state.s[0])) < 0.1, lv.players[j].global_position)
	check("who has thrown can walk again", not p.seated() and p.is_on_floor())
	await wait(0.4)
	lv.active = j
	lv.players[j].press_jump()
	await wait(1.6)
	check("jump puts it down, and all begins again", m.state.s == l.start() and lv.players.values().all(func(q): return not q.seated()) and m._chick.position.distance_to(m._rest()) < 0.2, [m.state.s, m._chick.position])
	for mv: int in way:
		await _do(m, mv)
	check("four throws, and it is home", m.state.get("won", 0) == 1 and m._chick.global_position.distance_to(m._mum.global_position) < 1.6, m.state)
	await wait(3.6)
	check("the next baby waits, and nobody stands in anything", m.state.round == 1 and lv.players.values().all(func(q: Player): return not range(m.t().many()).any(func(c): return c in m.t().cfg.shut and maxf(absf(q.global_position.x - m.global_position.x - m.at(c).x), absf(q.global_position.z - m.at(c).z)) < 0.55)), lv.players.values().map(func(q): return q.global_position))
	m.press("cobalt", 2)
	await _calm(m)
	lv.bring_back()
	await wait(0.5)
	lv.restart_stage()
	await wait(0.8)
	check("a new start: the first baby again, empty hands", m.state.round == 0 and m.state.s == m.logic().start() and lv.players.values().all(func(q): return q.seat == null))
	await _close()


func _fish_and_wind() -> void:
	await _open(false)
	for k: int in [1, 2]:
		lv.stage = k
		for w: String in lv.crew():
			lv.players[w].teleport(lv.spawn(k, w))
		await wait(0.3)
		var m: TossField = lv.parts[PenguinPass.IDS[k]]
		var turned := 0
		while not m.solved():
			var r: int = m.state.round
			await _calm(m)
			for mv: int in m.t().solve(m.state.s):
				var fish: int = m.state.s[6]
				var cell: int = m.state.s[0]
				await _do(m, mv)
				if mv >= 8 and m.t().cfg.wind != Vector2i.ZERO:
					var d: Vector2i = TossLogic.WAYS[(mv - 8) / 4 % 4] * int(TossLogic.FAR[(mv - 8) / 16]) + m.t().cfg.wind
					turned += int(m.state.s[0] == cell + d.y * m.t().w + d.x)
				if mv >= 8 and fish != m.state.s[6]:
					check("stage %d: it snaps a fish on the way" % (k + 1), m._fish.any(func(q): return q[2]))
			check("stage %d, round %d: all fish, and home" % [k + 1, r + 1], m.state.get("won", 0) == r + 1 and m.state.s[6] == (1 << m.t().cfg.fish.size()) - 1, m.state)
			while not m.solved() and m.state.round == r:
				await get_tree().physics_frame
			await wait(0.6)
		if k == 2:
			check("the wind took all 12 throws one place further", turned == 12, turned)
	check("it is night at the end, with a lantern in every hand", lv.night.power > 0.8 and lv.players.values().all(func(p): return p.get_children().any(func(c): return c is NightLamp and c.visible)), lv.night.power)
	check("and the handles can be used", not lv.handle_of("orange").state.locked)
	await _close()


## One person who only stands there, and three AIs.
func _alone(figure: String) -> void:
	Net.pick(figure)
	await _open(true)
	var m: TossField = lv.parts.toss1
	var p: Player = lv.players[figure]
	p.teleport(m.global_position + Vector3(-7.6, 0.05, 0))
	var time := 0.0
	while time < 32.0:
		await get_tree().physics_frame
		time += get_physics_process_delta_time()
	var way := m.t().solve(m.state.s)
	var needed: bool = m.t().who(way[0]) == figure or way[0] >= 8 and lv.crew()[(way[0] - 8) % 4] == figure
	check("%s alone: the AIs throw until they need her" % figure, needed and m.state.round == 0, [m.state.s, way])
	# she takes it herself and looks somewhere: one of them comes and stands there
	if m.holds() != "":
		m.press(m.holds(), 4 + lv.crew().find(m.holds()))
		await _calm(m)
	m.press(figure, 3)
	await _calm(m)
	var tried := 0
	var came := 0
	for d in 4:
		if m.holds() != figure:
			break
		lv._change(figure, m.id, TossField.TURN + d)
		await wait(0.3)
		var c := m.ring()
		if c < 0 or not m.is_open(c):
			continue
		tried += 1
		time = 0.0
		while time < 14.0 and m.catcher(c) < 0:
			await get_tree().physics_frame
			time += get_physics_process_delta_time()
		came += int(m.catcher(c) >= 0)
	check("wherever she looks, one of them stands in the ring: %d of %d" % [came, tried], tried > 0 and came == tried, m.live)
	lv.set_ai(figure)
	await wait(0.5)
	check("an AI takes over somebody who holds it, and goes on holding", figure in lv.bots and lv.players[figure].seat == m.grips[3], [lv.bots, lv.players[figure].seat])
	time = 0.0
	while time < 50.0 and m.state.round == 0:
		await get_tree().physics_frame
		time += get_physics_process_delta_time()
	check("and four AIs bring it home, from a wrong start too", m.state.round == 1, m.state)
	await _close()
