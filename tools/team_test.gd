extends Node
## The challenge for four. Every layout in the list: there is a way, it needs all four, and no wrong move leads to where
## there is no way on. And the AIs with one person: they do their part, are never far ahead, and never make a move of the person.
## godot --headless --path . res://tools/team_test.tscn

var bad := 0


func check(what: String, ok: bool, more: Variant = "") -> void:
	bad += 0 if ok else 1
	print("  %s %s %s" % ["ok  " if ok else "BAD ", what, more])


func _ready() -> void:
	Settings.keep = false
	_layouts()
	for figure: String in ["orange", "violet"]:
		await _alone(figure)
	print("TEAM-TEST %s" % ("ok" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(0 if bad == 0 else 1)


func _layouts() -> void:
	var make := {
		"lamps1": func(): return TeamLogic.Lamps.sized(3, 3, 4), "lamps2": func(): return TeamLogic.Lamps.sized(4, 3, 6), "lamps3": func(): return TeamLogic.Lamps.sized(4, 4, 8),
		"roll1": func(): return TeamLogic.Stones.sized(6, 5, 5), "roll2": func(): return TeamLogic.Stones.sized(7, 6, 7, 1), "roll3": func(): return TeamLogic.Stones.sized(8, 6, 8, 2),
		"twin1": func(): return TeamLogic.Stones.sized(6, 6, 6, 0, 2), "twin2": func(): return TeamLogic.Stones.sized(7, 6, 7, 0, 2),
	}
	for k: String in TeamLogic.SEEDS:
		var wrong := []
		var least := 99
		var most := 0
		for s: int in TeamLogic.SEEDS[k]:
			var l: Logic = (make[k].call() as Logic).make(s)
			var way := l.solve(l.start())
			least = mini(least, way.size())
			most = maxi(most, way.size())
			if way == [-1] or not l.won(l.walk(l.start(), way)) or l.grade() == 0 or not TeamLogic.needs_all(l) or TeamLogic.FOUR.any(func(w): return not way.any(func(m): return l.who(m) == w)):
				wrong.append(s)
		check("%s: %d layouts, %d to %d moves" % [k, TeamLogic.SEEDS[k].size(), least, most], wrong.is_empty(), wrong if wrong else "")


## The person only stands there. The AIs may do a few things and then have to wait.
func _alone(figure: String) -> void:
	Net.host_room()
	Net.set_ai(true)
	Net.force_part("orange", figure)
	var lv := Ruins.new()
	lv.world_seed = 7
	lv.ai = "coral"
	add_child(lv)
	Engine.time_scale = 5.0
	var ids := ["lamps", "roll", "twin"]
	for k in 3:
		lv.stage = k
		var m: Machine = lv.parts[ids[k]]
		for who: String in lv.players:
			lv.players[who].teleport(lv.spawn(k, who) if who != figure else m.view_at + Vector3(-7.2, 0.1, 5.6))
		lv.ahead = 0
		var most := 0
		var time := 0.0
		while time < 45.0:
			await get_tree().physics_frame
			time += get_physics_process_delta_time()
			most = maxi(most, lv.ahead)
		var way := m.logic().solve(m.state.s)
		check("%s alone at %s: the AIs made %d moves and wait" % [figure, ids[k], most], not m.solved() and m.state.round == 0 and way != [-1] and way.any(func(q): return m.logic().who(q) == figure) and (k > 0 or most == Team.MOST), "left: %s" % [way.map(func(q): return m.logic().who(q))])
		for again: String in ["START OVER", "restart of the stage"]: # then they begin anew
			if again == "START OVER":
				m.press(figure, -1)
			else:
				lv.restart_stage()
				await get_tree().create_timer(0.5).timeout
				lv.players[figure].teleport(m.view_at + Vector3(-7.2, 0.1, 5.6))
			var from: Array = m.logic().start()
			var other_first: bool = TeamLogic.FOUR.any(func(w): return w != figure and m.logic().early(from, m.logic().solve(from), w) >= 0)
			time = 0.0
			while time < 30.0 and m.state.s == from:
				await get_tree().physics_frame
				time += get_physics_process_delta_time()
			check("%s at %s: after a %s they move again" % [figure, ids[k], again], m.state.s != from or not other_first)
		lv.solve_now(ids[k])
		await get_tree().create_timer(0.3).timeout
	Engine.time_scale = 1.0
	remove_child(lv)
	lv.queue_free()
	Net.leave()
	await get_tree().process_frame
