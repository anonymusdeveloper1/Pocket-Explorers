extends Node
## Lily Lagoon. Every layout: there is a way, it needs all four, and nobody can get stuck. Then sitting: getting on and off, not in
## the middle of the pond, an AI that takes over somebody who rides, the pike, starting again. And with one person the AIs get on,
## do their part, and wait.
## godot --headless --path . res://tools/lagoon_test.tscn

var bad := 0
var lv: Lagoon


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
	await _riding()
	await _on_the_leaf()
	await _alone("violet")
	Engine.time_scale = 1.0
	Net.leave()
	print("LAGOON-TEST %s" % ("ok" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(0 if bad == 0 else 1)


func _layouts() -> void:
	var make := {
		"frog1": func(): return LagoonLogic.Frog.sized(6, 4, 9, 1, 1), "frog2": func(): return LagoonLogic.Frog.sized(6, 5, 10, 2, 2), "frog3": func(): return LagoonLogic.Frog.sized(6, 5, 7, 2, 1, 1),
		"frog4": func(): return LagoonLogic.Frog.sized(6, 5, 9, 2, 2, 0, true), "frog5": func(): return LagoonLogic.Frog.sized(6, 5, 7, 1, 1, 1, true),
		"leaf1": func(): return LagoonLogic.Leaf.shaped("line", 1, 3), "leaf2": func(): return LagoonLogic.Leaf.shaped("cross", 2, 2), "leaf3": func(): return LagoonLogic.Leaf.shaped("ring", 3, 2),
	}
	for k: String in LagoonLogic.SEEDS:
		var wrong := []
		var least := 99
		var most := 0
		for s: int in LagoonLogic.SEEDS[k]:
			var l: Logic = (make[k].call() as Logic).make(s)
			var way := l.solve(l.start())
			least = mini(least, way.size())
			most = maxi(most, way.size())
			if way == [-1] or not l.won(l.walk(l.start(), way)) or l.grade() == 0 or not TeamLogic.needs_all(l) or TeamLogic.FOUR.any(func(w): return not way.any(func(m): return l.who(m) == w)):
				wrong.append(s)
		check("%s: %d layouts, %d to %d moves" % [k, LagoonLogic.SEEDS[k].size(), least, most], wrong.is_empty() and LagoonLogic.SEEDS[k].size() >= 20, wrong)


## bots: do the AIs live? Without them the test moves everybody.
func _open(bots: bool, seed_ := 7) -> void:
	lv = Lagoon.new()
	lv.world_seed = seed_
	lv.offline = not bots
	add_child(lv)
	await wait(0.5)


func _close() -> void:
	remove_child(lv)
	lv.queue_free()
	await get_tree().process_frame


func _riding() -> void:
	await _open(false)
	var m: FrogPond = lv.parts.frog
	var first: Saddle = m.saddles[0]
	var p: Player = lv.players.orange
	p.teleport(first.global_position)
	await wait(0.2)
	check("beside the frog the button says RIDE", lv.use_label("orange") == "RIDE", lv.use_label("orange"))
	lv.press_use(true)
	lv.press_use(false)
	await wait(1.2)
	check("a press, and Rusty sits on it", p.seat == first and p.global_position.distance_to(m.rig.global_position) < 2.0 and lv.use_label("orange") == "HOP", [p.seat, p.global_position])
	lv.press_use(true)
	lv.press_use(false)
	await wait(0.8)
	check("it does not move before all four sit", m.state.s == m.logic().start() and not m.aboard())
	p.press_jump()
	await wait(1.5)
	check("jump: off again, on the shore", p.seat == null and not p.seated() and p.is_on_floor() and p.global_position.x < 7.0, p.global_position)
	for s in m.saddles:
		lv._use(s.only, s.id, true, s.global_position)
	await wait(1.2)
	check("all four sit, each on their own seat", m.aboard() and lv.crew().all(func(w): return lv.players[w].seat == m.saddles[lv.crew().find(w)]))
	var way := m.logic().solve(m.state.s)
	while m.state.s[0] == m.logic().cfg.first: # until it has left the shore
		m.press(lv.crew()[way[0]], way[0])
		while m.busy > 0.0:
			await get_tree().physics_frame
		way = m.logic().solve(m.state.s)
	await wait(0.6)
	check("they go where the frog goes", lv.players.values().all(func(q): return q.global_position.distance_to(m.rig.global_position) < 2.0))
	check("and nobody falls into the water", lv.players.values().all(func(q): return q.global_position.y > 1.0))
	p.press_jump()
	await wait(1.0)
	check("nobody can get off in the middle of the pond", p.seat == first)
	lv.bring_back()
	await wait(0.5)
	check("not with BRING ME BACK either", p.seat == first)
	var before: Array = m.state.s.duplicate()
	for q in 4:
		if m.l().tried(before, q).is_empty():
			m.press(lv.crew()[q], q)
			await wait(0.4)
			check("%s without anything to do it with changes nothing" % Saddle.WORDS[q], m.state.s == before)
			break
	lv.restart_stage()
	await wait(1.0)
	check("a new start: all are down, and the frog is back", lv.players.values().all(func(q): return q.seat == null and q.is_on_floor()) and m.state.s == m.logic().start() and m.saddles.all(func(s): return s.by() == ""))
	# the pike
	lv.stage = 2
	m = lv.parts.pike
	for s in m.saddles:
		lv._use(s.only, s.id, true, s.global_position)
	await wait(1.5)
	while m.state.round < 1:
		var go := m.logic().solve(m.state.s)
		m.press(lv.crew()[go[0]], go[0])
		while m.busy > 0.0:
			await get_tree().physics_frame
		await get_tree().physics_frame
	await wait(1.5)
	for q: int in _bite(m.l()):
		m.press(lv.crew()[q], q)
		while m.busy > 0.0:
			await get_tree().physics_frame
	await wait(0.5)
	check("the pike bites: the frog is back at the first pad, with all four", m.state.bit and m.state.s[0] == m.l().cfg.first and m.aboard() and m.rig.global_position.distance_to(m.cell_world(m.l().cfg.first)) < 0.4, m.state)
	await _close()


func _bite(l: LagoonLogic.Frog) -> Array:
	var ways := {l.start(): []}
	var queue := [l.start()]
	while not queue.is_empty():
		var s: Array = queue.pop_front()
		for m in 4:
			var t := l.tried(s, m)
			if l.bitten(t):
				return ways[s] + [m]
			if not t.is_empty() and not ways.has(t) and not l.won(t):
				ways[t] = ways[s] + [m]
				queue.append(t)
	return []


func _on_the_leaf() -> void:
	await _open(false)
	lv.stage = 1
	var m: LeafFloor = lv.parts.leaf
	var p: Player = lv.players.orange
	p.teleport(m.global_position + Vector3(-6.7, 1.05, 0.2))
	await wait(0.3)
	check("at the rim of the leaf the button says SIT", lv.use_label("orange") == "SIT", lv.use_label("orange"))
	lv.press_use(true)
	lv.press_use(false)
	await wait(1.2)
	var a: int = m.state.s[0]
	check("a press, and Rusty sits on the nearest cushion", a >= 0 and p.seat == m.stools[a], m.state.s)
	check("the leaf leans", m._leaf.basis.y.angle_to(Vector3.UP) > 0.02)
	p.move = Vector2(1, 0)
	await wait(0.2)
	p.move = Vector2.ZERO
	await wait(1.0)
	var b: int = m.state.s[0]
	check("the stick to the right: over to the next one", b >= 0 and b != a and m.spot(b).x > m.spot(a).x and p.seat == m.stools[b], m.state.s)
	p.press_jump()
	await wait(1.4)
	check("jump: back on firm ground", m.state.s[0] == -1 and p.seat == null and p.is_on_floor() and Vector2(p.global_position.x - 45.5, p.global_position.z).length() > 5.7, p.global_position)
	for q in 3:
		for mv: int in m.logic().solve(m.state.s):
			lv._change(m.logic().who(mv), "leaf", mv)
			await wait(0.5)
		await wait(4.0)
		check("round %d: level with all four, and everybody gets off" % (q + 1), m.state.round == q + 1 and m.state.s == [-1, -1, -1, -1] and lv.players.values().all(func(w): return not w.seated()), m.state)
	await _close()


## One person who only stands there, and three AIs.
func _alone(figure: String) -> void:
	Net.pick(figure)
	await _open(true)
	var ids := ["frog", "leaf", "pike"]
	for k in 3:
		lv.stage = k
		var m: Machine = lv.parts[ids[k]]
		for who: String in lv.players:
			lv.players[who].teleport(lv.spawn(k, who))
		lv.ahead = 0
		var time := 0.0
		while time < 22.0:
			await get_tree().physics_frame
			time += get_physics_process_delta_time()
		var others: Array = lv.others(figure)
		check("%s alone at %s: the three AIs sit down" % [figure, ids[k]], others.all(func(w): return lv.players[w].seated()), others.map(func(w): return lv.players[w].seat))
		if m is FrogPond:
			check("and wait for her", m.state.s == m.logic().start() and not m.aboard())
			lv._use(figure, m.saddles[3].id, true, m.saddles[3].global_position)
			time = 0.0
			while time < 30.0:
				await get_tree().physics_frame
				time += get_physics_process_delta_time()
			var way := m.logic().solve(m.state.s)
			check("she sits, they ride on, and stop when it is her turn", m.state.s != m.logic().start() and m.logic().who(way[0]) == figure or m.logic().who(m.logic().solve(m.logic().start())[0]) == figure, way.map(func(q): return m.logic().who(q)))
		else:
			check("and leave the last seat to her", m.state.round == 0 and m.state.s[3] == -1 and m.logic().solve(m.state.s).size() == 1, m.state.s)
	# a friend is lost while riding, as if Violet had been one
	var on: Seat = lv.players[figure].seat
	lv.set_ai(figure)
	await wait(0.5)
	check("an AI takes over somebody who rides, and she stays in her seat", on != null and lv.players[figure].seat == on and figure in lv.bots)
	await _close()
