extends Node
## Midnight Meadow. Every layout: there is a way, it needs all four, and nobody can get stuck. Then what is new: lanterns that open
## flowers and wake animals, shadows, climbing onto somebody's shoulders and down again, gliding over light, starting again, and
## being brought back to the right island. And with one person the AIs do their part and wait.
## godot --headless --path . res://tools/meadow_test.tscn

var bad := 0
var lv: Meadow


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
	await _garden()
	await _shoulders()
	await _bridges()
	await _alone("violet")
	Engine.time_scale = 1.0
	Net.leave()
	print("MEADOW-TEST %s" % ("ok" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(0 if bad == 0 else 1)


func _layouts() -> void:
	var make := {
		"garden1": func(): return MeadowLogic.Garden.sized(6, 4, 4, 4, 3, 0, 8), "garden2": func(): return MeadowLogic.Garden.sized(7, 4, 5, 5, 3, 1, 4), "garden3": func(): return MeadowLogic.Garden.sized(7, 5, 6, 7, 4, 2, 2),
		"shadow1": func(): return MeadowLogic.Shadows.sized(4, 3, 3), "shadow2": func(): return MeadowLogic.Shadows.sized(5, 3, 3, 1), "shadow3": func(): return MeadowLogic.Shadows.sized(5, 3, 4, 2),
		"beams1": func(): return MeadowLogic.Beams.sized(1, 2, 5), "beams2": func(): return MeadowLogic.Beams.sized(2, 2, 8),
	}
	for k: String in MeadowLogic.SEEDS:
		var wrong := []
		var least := 99
		var most := 0
		for s: int in MeadowLogic.SEEDS[k]:
			var l: Logic = (make[k].call() as Logic).make(s)
			var way := l.solve(l.start())
			least = mini(least, way.size())
			most = maxi(most, way.size())
			var fine: bool = way != [-1] and l.won(l.walk(l.start(), way)) and l.grade() > 0 and TeamLogic.needs_all(l) and TeamLogic.FOUR.all(func(w): return way.any(func(m): return l.who(m) == w))
			if fine and l is MeadowLogic.Places: # from wherever they stand and whoever carries whom, there is always a way on
				var r := RandomNumberGenerator.new()
				r.seed = s
				var at := l.start()
				for i in 40:
					var n := l.step(at, r.randi_range(0, l.moves() - 1))
					at = n if not n.is_empty() else at
					var on := l.solve(at)
					fine = fine and on != [-1] and l.won(l.walk(at, on))
			if not fine:
				wrong.append(s)
		check("%s: %d layouts, %d to %d moves" % [k, MeadowLogic.SEEDS[k].size(), least, most], wrong.is_empty() and MeadowLogic.SEEDS[k].size() >= 20, wrong)


## bots: do the AIs live? Without them the test moves everybody.
func _open(bots: bool, seed_ := 7) -> void:
	lv = Meadow.new()
	lv.world_seed = seed_
	lv.offline = not bots
	add_child(lv)
	await wait(0.5)


func _close() -> void:
	remove_child(lv)
	lv.queue_free()
	await get_tree().process_frame


func _garden() -> void:
	await _open(false)
	var m: GardenField = lv.parts.garden
	var g := m.g()
	check("it is night, and everybody carries a lantern", lv.night.power > 0.7 and lv.players.values().all(func(p): return not p.find_children("*", "NightLamp", false, false).is_empty() or p.get_children().any(func(c): return c is NightLamp)))
	# somebody whose light falls on an animal from some cell
	var who := ""
	var there := -1
	for k in 4:
		for c in g.many():
			if g.open_(c) and there < 0 and g.shine(k, c).any(func(q): return q in g.cfg.asleep):
				who = lv.crew()[k]
				there = c
	lv.players[who].teleport(m.global_position + m.at(there) + Vector3(0, 0.05, 0))
	await wait(0.8)
	var up: Array = m._asleep.filter(func(q): return q.lit)
	check("light on an animal wakes it up", up.size() > 0, [who, there])
	check("the place counts for the rules", m.state.s[lv.crew().find(who)] == there, m.state.s)
	lv.players[who].teleport(lv.spawn(0, who))
	await wait(0.8)
	check("away from it: it sleeps again, and the place is free", m._asleep.all(func(q): return not q.lit) and m.state.s == m.logic().start(), m.state.s)
	# two in one place
	var free := range(g.many()).filter(func(c): return g.open_(c))[0] as int
	for w: String in ["orange", "coral"]:
		lv.players[w].teleport(m.global_position + m.at(free) + Vector3(0.4 if w == "coral" else -0.4, 0.05, 0))
		await wait(0.7)
	check("only one of two can have a place", m.state.s.count(free) == 1 and m.state.s[0] == free, m.state.s)
	var way := g.solve(m.state.s)
	for q in way.size() - 1:
		await _go(m, way[q])
	await wait(1.4)
	check("three are right, one is missing: not solved", m.state.round == 0)
	await _go(m, way[-1])
	await wait(1.0)
	check("all four right: solved", m.state.get("won", 0) == 1, m.state)
	await wait(3.2)
	check("the next round has other plants, and nobody stands inside one", m.state.round == 1 and _all_free(m), lv.players.values().map(func(p): return p.global_position))
	# somebody between two things that grow
	var shut: Array = m.l().cfg.shut
	var stuck := 0
	for c: int in shut.slice(0, 5):
		for d: Vector3 in [Vector3(0.85, 0, 0), Vector3(-0.85, 0, 0), Vector3(0, 0, 0.85), Vector3(0, 0, -0.85)]:
			if not m.shut_in(m.global_position + m.at(c) + d):
				continue
			lv.players.cobalt.teleport(m.global_position + m.at(c) + d + Vector3(0, 0.05, 0))
			m._load_round(false)
			for i in 30: # half a second of the game
				await get_tree().physics_frame
			stuck += int(m.shut_in(lv.players.cobalt.global_position) or not m._wait.is_empty())
	check("nobody is shut in when the next garden grows", stuck == 0, stuck)
	lv.restart_stage()
	await wait(0.8)
	check("a new start: the first round again", m.state.round == 0 and m.state.s == m.logic().start())
	await _close()


func _all_free(m: SpotField) -> bool:
	return lv.players.values().all(func(p: Player): return not range(m.l().many()).any(func(c): return c in m.l().cfg.shut and maxf(absf(p.global_position.x - m.global_position.x - m.at(c).x), absf(p.global_position.z - m.global_position.z - m.at(c).z)) < 0.55))


func _go(m: SpotField, mv: int) -> void:
	var who: String = m.logic().who(mv)
	var to: int = mv % m.l().span()
	if to < m.l().many():
		lv.players[who].teleport(m.global_position + m.at(to) + Vector3(0, 0.05, 0))
	elif to < m.l().many() + 4:
		lv.players[who].teleport(lv.players[lv.crew()[to - m.l().many()]].global_position + Vector3(0, 0.05, 0.9))
		await wait(0.2)
		lv._use(who, m.part_for(mv).id, true, lv.players[who].global_position)
		await wait(0.4)
	else:
		lv._stand(who)
	await wait(0.6)


func _shoulders() -> void:
	await _open(false)
	lv.stage = 1
	var m: ShadowField = lv.parts.shadows
	var p: Player = lv.players.orange
	var big: Player = lv.players.cobalt
	var mid := m.global_position
	big.teleport(mid + Vector3(-7.5, 0.05, 3.0))
	p.teleport(mid + Vector3(-7.5, 0.05, 3.9))
	await wait(0.3)
	check("in the first round nobody has to climb, so there is no button for it", lv.use_label("orange") != "CARRY ME", lv.use_label("orange"))
	for mv: int in m.logic().solve(m.state.s):
		await _go(m, mv)
	await wait(4.6)
	check("the first four shadows fit", m.state.round == 1, m.state)
	big.teleport(mid + Vector3(-7.5, 0.05, 3.0))
	p.teleport(mid + Vector3(-7.5, 0.05, 3.9))
	await wait(0.4)
	check("beside Cobalt the button says CARRY ME", lv.use_label("orange") == "CARRY ME", lv.use_label("orange"))
	lv.press_use(true)
	lv.press_use(false)
	await wait(1.2)
	var on: Shoulders = m.mounts.cobalt
	check("a press, and Rusty sits up there", p.seat == on and p.global_position.y > big.global_position.y + 1.0 and m.d().rides(m.state.s, 0) == 2, [p.global_position, m.state.s])
	big.move = Vector2(1, -0.3)
	await wait(1.0)
	big.move = Vector2.ZERO
	await wait(0.3)
	check("whoever is carried comes along", big.global_position.x > mid.x - 7.0 and Vector2(p.global_position.x - big.global_position.x, p.global_position.z - big.global_position.z).length() < 0.5, [p.global_position, big.global_position])
	check("nobody can climb onto a tower, or onto somebody smaller", (m.mounts.cobalt as Shoulders).prompt("violet") == "" and (m.mounts.orange as Shoulders).prompt("violet") == "" and (m.mounts.coral as Shoulders).prompt("cobalt") == "")
	big.teleport(mid + m.at(range(m.d().many()).filter(func(c): return m.d().open_(c) and c >= m.d().w * 2)[0]) + Vector3(0, 0.05, 0))
	await wait(0.8)
	var c: int = m.state.s[2] % m.d().w
	check("the shadow of both: 4 and 3 and two rows", m.d().heights(m.state.s)[c] == 9, [m.state.s, m.d().heights(m.state.s)])
	p.press_jump()
	await wait(1.4)
	check("jump: down again, beside him", p.seat == null and not p.seated() and p.is_on_floor() and p.global_position.distance_to(big.global_position) < 2.2 and m.d().rides(m.state.s, 0) < 0, [p.global_position, big.global_position])
	for r in 2:
		for mv: int in m.logic().solve(m.state.s):
			await _go(m, mv)
		await wait(4.6)
		check("round %d fits" % (r + 2), m.state.round == r + 2, m.state)
	check("at the end everybody is down", lv.players.values().all(func(q): return not q.seated() and q.is_on_floor()))
	# up again after a new start, and then the one who carries is brought back
	lv.restart_stage()
	await wait(0.8)
	check("a new start: nobody sits on anybody", m.state.round == 0 and lv.players.values().all(func(q): return q.seat == null))
	await _close()


func _bridges() -> void:
	await _open(false)
	lv.stage = 2
	for who: String in lv.crew():
		lv.players[who].teleport(lv.spawn(2, who))
	await wait(0.4)
	var one: BeamField = lv.parts.beam1
	var two: BeamField = lv.parts.beam2
	var mv: int = one.logic().solve(one.state.s)[0]
	var i: int = mv % one.b().cfg.line.size()
	var owner_: String = lv.crew()[one.b().cfg.line[i][2]]
	var pier: Pier = one.part_for(mv)
	lv.active = owner_
	lv.players[owner_].teleport(pier.global_position)
	await wait(0.2)
	lv.press_use(true)
	lv.press_use(false)
	await wait(0.8)
	check("nobody glides over their own light", one.state.s == one.logic().start() and one.refusal() == "Your own light does not carry you", [one.state.s, one.refusal()])
	lv.players[owner_].teleport(one.home(owner_))
	var who: String = one.logic().who(mv)
	lv.active = who
	var p: Player = lv.players[who]
	p.teleport(pier.global_position)
	await wait(0.2)
	check("at a bridge of another colour the button says GLIDE", lv.use_label(who) == "GLIDE", lv.use_label(who))
	lv.press_use(true)
	lv.press_use(false)
	await wait(0.9)
	check("on the way: standing on a disc of light over the water", p.seat is Glider and p.avatar.sit.k < 0.1 and p.global_position.y > 1.0, [p.seat, p.global_position])
	await wait(1.6)
	var isle: int = one.state.s[lv.crew().find(who)]
	check("over there, on firm ground", isle > 0 and not p.seated() and p.is_on_floor() and one.isle_at(p.global_position) == isle, [isle, p.global_position])
	p.teleport(lv.spawn(2, who)) # as if the phone had been away and put them somewhere else
	await wait(2.0)
	check("whoever is on the wrong island goes back to the right one", one.isle_at(p.global_position) == isle, p.global_position)
	lv.bring_back()
	await wait(1.4)
	check("BRING ME BACK leads to the middle of the same island", one.isle_at(p.global_position) == isle and p.is_on_floor(), p.global_position)
	check("the second water waits for the first", not two.open() and two.parts_are_shut())
	for m: BeamField in [one, two]:
		while not m.solved():
			var next: int = m.logic().solve(m.state.s)[0]
			var w: String = m.logic().who(next)
			var q := m.part_for(next)
			lv.players[w].teleport(q.global_position)
			await wait(0.15)
			lv._use(w, q.id, true, q.global_position)
			var t := 0.0
			while t < 3.0 and (lv.players[w].seated() or t < 0.4):
				await get_tree().physics_frame
				t += get_physics_process_delta_time()
			await wait(0.3)
		check("%s: all four are on the other side" % m.id, lv.players.values().all(func(q): return m.isle_at(q.global_position) == m.b().goal() and q.is_on_floor()), lv.players.values().map(func(q): return q.global_position))
	await wait(0.6)
	check("and now the handles can be used", not lv.handle_of("orange").state.locked)
	check("nobody fell into the water", lv.players.values().all(func(q): return q.global_position.y > 0.9))
	await _close()


## One person who only stands there, and three AIs.
func _alone(figure: String) -> void:
	Net.pick(figure)
	await _open(true)
	var ids := ["garden", "shadows", "beam1"]
	for k in 3:
		lv.stage = k
		var m: Machine = lv.parts[ids[k]]
		for who: String in lv.players:
			lv.players[who].teleport(lv.spawn(k, who))
		lv.ahead = 0
		var time := 0.0
		while time < (26.0 if k < 2 else 40.0):
			await get_tree().physics_frame
			time += get_physics_process_delta_time()
		if k < 2:
			var mine: int = lv.crew().find(figure)
			var way := m.logic().solve(m.state.s)
			check("%s alone at %s: the three AIs stand right, only she is missing" % [figure, ids[k]], m.state.round == 0 and m.state.s[mine] == -1 and way.size() == 1 and m.logic().who(way[0]) == figure, [m.state.s, way])
			lv.players[figure].teleport((m as SpotField).global_position + (m as SpotField).at(way[0] % (m as SpotField).l().span()) + Vector3(0, 0.05, 0))
			await wait(2.2)
			check("she goes there, and it is solved", m.state.get("won", 0) == 1, m.state)
		else:
			var on := m.logic().solve(m.state.s)
			check("%s alone at the bridges: the AIs stop when they need her" % figure, not m.solved() and m.logic().who(on[0]) == figure, [m.state.s, on.map(func(q): return m.logic().who(q))])
	lv.set_ai(figure)
	await wait(0.5)
	check("an AI can take over for her there", figure in lv.bots)
	await _close()
