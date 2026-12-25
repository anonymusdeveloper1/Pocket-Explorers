extends Node
## The parts of a third puzzle sink away when its boss comes to the same room (Trail.boss_room), nothing
## solid or usable is left of them, and after a restart of the whole stage they are back.
## godot --headless --fixed-fps 60 --path . res://tools/room_test.tscn

var bad := 0


func _ready() -> void:
	for w: String in ["mine", "grove", "observatory"]:
		var lv: Level = {"mine": Mine, "grove": Grove, "observatory": Observatory}[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		await wait(0.4)
		await _room(w, lv)
		remove_child(lv)
		lv.queue_free()
		await wait(0.1)
	print("ROOM-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func _room(w: String, lv: Level) -> void:
	var den: Pack = lv.parts.pack_boss
	var m: Part = null
	for p: Part in lv.parts.values():
		if p is Machine and p.get_meta("stage", -1) == 2 and m == null:
			m = p
	var y := m.position.y
	lv.stage = 2
	for i in 2:
		lv.players[["orange", "coral"][i]].teleport(den.start_at[i])
	await wait(1.0)
	check("%s: no fight before the puzzle is solved" % w, not den.state.on and m.visible and not m.has_meta("gone"))
	lv.solve_now(m.id)
	await wait(1.0)
	check("%s: a breath after the puzzle" % w, not den.state.on and lv.objective("orange") == "Something is coming...", lv.objective("orange"))
	await until(func(): return den.state.on, 4.0)
	check("%s: then the fight begins" % w, den.state.on and lv.boss() != null)
	await wait(3.0)
	var gone := lv.parts.values().filter(func(p): return p.has_meta("gone"))
	check("%s: the puzzle has sunk away, %d parts" % [w, gone.size()], gone.size() > 1 and not m.visible and m.position.y < y - 3.0 and m in gone)
	var left := []
	for p: Part in gone: # a ray down onto the place of each part must not find it
		var at := p.global_position
		var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, 6.0, at.z), Vector3(at.x, 1.02, at.z), Level.BUMP)
		var hit := lv.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and (hit.collider == p or p.is_ancestor_of(hit.collider)):
			left.append(p.id)
	check("%s: nothing solid is left of it above the floor" % w, left.is_empty(), str(left))
	check("%s: its buttons can't be used" % w, lv.usable("orange") == null or not lv.usable("orange").has_meta("gone"))
	lv._restart()
	await wait(0.3)
	check("%s: restart in the fight: the puzzle stays away" % w, m.has_meta("gone") and not m.visible)
	lv.set_state("pack_boss", {"on": true, "done": true})
	await wait(0.4)
	lv._restart()
	await wait(2.4)
	check("%s: restart of the whole stage: the puzzle is back" % w, m.visible and is_equal_approx(m.position.y, y) and not m.has_meta("gone") and not lv.puzzle_done(2), "at %.2f, was %.2f" % [m.position.y, y])


func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func until(f: Callable, s: float) -> void:
	var t := 0.0
	while not f.call() and t < s:
		await get_tree().physics_frame
		t += 1.0 / 60.0


func check(what: String, ok: bool, note := "") -> void:
	print("  %-4s %s %s" % ["ok" if ok else "BAD", what, note])
	bad += 0 if ok else 1
