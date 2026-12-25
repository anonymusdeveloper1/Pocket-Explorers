extends Node
## Both explorers ride the raft of Creek Crossing and the carts of Skyrail along the whole way, standing
## in the middle, at the edges, and walking about: nobody is left behind or pushed off, and a hop on the way
## does not send them back. No stored maze has a place from which the goal can't be reached any more.
## godot --headless --fixed-fps 60 --path . res://tools/ride_test.tscn

var bad := 0


func _ready() -> void:
	var traps := []
	for q: int in Bank.SEEDS.slide:
		if not Puzzles.Slide.new().make(q).safe():
			traps.append(q)
	bad += 0 if traps.is_empty() else 1
	print("  %-4s %d raft mazes, one wrong push spoils %s" % ["ok" if traps.is_empty() else "BAD", Bank.SEEDS.slide.size(), traps])
	await _docks()
	for how: String in ["still", "edge", "walk", "hop"]:
		await _ride(Creek.new(), "raft", how)
		await _ride(Skyrail.new(), "carts", how)
	print("RIDE-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


## Wherever the raft may land, the way ashore is free.
func _docks() -> void:
	var lv := Creek.new()
	lv.world_seed = 5
	lv.offline = true
	add_child(lv)
	for i in 30:
		await get_tree().physics_frame
	var shut := []
	for row in Puzzles.Slide.H:
		for side: float in [-0.3, 0.0, 0.3]:
			var from := Vector3(Creek.EXIT_X + 0.25, 1.06, Creek.MAZE.y + (row + 0.5) * SlideFerry.CELL + side)
			if (lv.players.orange as Player).test_move(Transform3D(Basis(), from), Vector3(2.4, 0, 0)):
				shut.append([row, side])
	bad += 0 if shut.is_empty() else 1
	print("  %-4s the way ashore from every place where the raft may land, blocked: %s" % ["ok" if shut.is_empty() else "BAD", shut])
	remove_child(lv)
	lv.queue_free()
	await get_tree().process_frame


func _ride(lv: Level, id: String, how: String) -> void:
	lv.world_seed = 5
	lv.offline = true
	add_child(lv)
	for i in 10:
		await get_tree().physics_frame
	lv.started = true
	lv.stage = 2
	var m: Machine = lv.parts[id]
	var fell := []
	lv.players.orange.set_process_input(false)
	for r in m.rounds.size():
		var moves := 0
		for i in 40:
			await get_tree().physics_frame
		while m.state.round == r and not m.solved() and moves < 40:
			for who: String in ["orange", "coral"]:
				var p: Player = lv.players[who]
				var base := _base(m, who)
				var s := 1.0 if who == "orange" else -1.0
				p.teleport(base.global_position + Vector3(0.35 * s if id == "raft" else 0.0, 0.12, 0.3 * s if id == "raft" else 0.0) + (Vector3(0.45 * s, 0, 0.4 * s) if how == "edge" else Vector3.ZERO))
			for i in 14:
				await get_tree().physics_frame
			var plan := m.logic().solve(m.state.s)
			if plan.is_empty() or plan[0] < 0:
				break
			var was: Array = m.state.s.duplicate()
			if how == "hop" and was != m.logic().start():
				lv.players.orange.press_jump()
				for i in 12:
					await get_tree().physics_frame
			m.press(m.logic().who(plan[0]), plan[0])
			if how == "hop" and m.state.s == m.logic().start() and was != m.logic().start():
				fell.append("a hop before move %d of round %d sends both back" % [moves, r])
			moves += 1
			var t := 0.0
			while t < 2.2:
				for who: String in ["orange", "coral"]:
					var p: Player = lv.players[who]
					p.move = Vector2(sin(t * 3.0 + (0.0 if who == "orange" else 2.0)), cos(t * 2.3)) * 0.5 if how == "walk" else Vector2.ZERO
					var d := p.global_position - _base(m, who).global_position
					var land := lv.terrain.height(p.global_position.x, p.global_position.z) > 0.5 # at the goal everybody may go ashore
					if d.y < -0.4 or maxf(absf(d.x), absf(d.z)) > 1.45 and not land:
						fell.append("%s %.1f s after move %d of round %d: %s" % [who, t, moves, r, d.snappedf(0.1)])
						t = 99.0
				await get_tree().physics_frame
				t += 1.0 / 60.0
			if m.state.s == was and not m.solved():
				fell.append("move %d of round %d was refused" % [moves, r])
				break
	var ok := fell.is_empty() and m.solved()
	bad += 0 if ok else 1
	print("  %-4s %-6s %-6s solved %s, lost %d times %s" % ["ok" if ok else "BAD", id, how, m.solved(), fell.size(), ", ".join(fell.slice(0, 4))])
	remove_child(lv)
	lv.queue_free()
	await get_tree().process_frame


func _base(m: Machine, who: String) -> Node3D:
	return m._raft if m is SlideFerry else m._carts[0 if who == "orange" else 1]
