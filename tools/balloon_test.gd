extends Node
## Does the balloon take the right one along? It must wait while the climber is still
## in the basket or at its edge, leave with the helper alone, and come back if the
## climber is on board after all, or if the helper is not.
## godot --headless --fixed-fps 60 res://tools/balloon_test.tscn

var lv: Cliff
var b: Balloon
var bad := 0


func _ready() -> void:
	lv = Cliff.new()
	lv.world_seed = 9
	lv.offline = true
	add_child(lv)
	await _wait(0.3)
	for who: String in ["orange", "coral"]:
		lv.set_state("tool_" + who, {"taken": true})
	b = lv.parts.balloon_a
	await _left()
	lv.set_state("wall_1", {"won": 1, "round": 1})
	b.state = {"stop": 2}
	b.apply({}, true)
	var w := lv.section()
	var up := w.climber()
	var help := w.cl().helper()
	print("section 2: %s climbs, %s helps" % [up, help])
	_put(help, Vector3(0, 0.05, 0.4))
	_put(up, Vector3(0.6, 0.05, -0.3))
	await _wait(3.0)
	_check("waits while the climber is in the basket", b.state.stop == 2)
	_put(up, Vector3(0.0, 0.05, -1.45))
	await _wait(3.0)
	_check("waits while the climber stands at its edge", b.state.stop == 2)
	_check("tells the climber to step away", "Step away" in lv.task(0, up))
	_put(up, Vector3(2.7, 0.05, -2.4))
	await _wait(2.0)
	_check("leaves with the helper alone", b.state.stop == 3 and b.aboard(help) and not b.aboard(up))
	await _wait(6.0)
	_put(up, Vector3(0.6, 0.05, -0.3))
	await _wait(1.6)
	_check("comes back with the climber", b.state.stop == 2)
	await _wait(8.0)
	_put(up, Vector3(2.7, 0.05, -2.4))
	await _wait(8.0)
	_check("leaves again", b.state.stop == 3)
	lv.players[help].teleport(Vector3(lv.section().global_position.x, lv.section().global_position.y + 0.1, lv.section().global_position.z + 1.2))
	await _wait(3.2)
	_check("comes back for a helper who is not on board", b.state.stop == 2)
	b.state = {"stop": 4} # the last ledge: from here it sinks away
	b.apply({}, true)
	for who: String in ["orange", "coral"]:
		_put(who, Vector3(2.7 if who == "orange" else -2.7, 0.05, -2.4))
	await _wait(2.0)
	_check("sinks away from the last ledge", b.state.stop == 5)
	await _wait(1.5)
	_put("orange", Vector3(0, 0.05, 0))
	await _wait(1.4)
	_check("brings back whoever jumped after it", b.state.stop == 4)
	await _wait(8.0)
	_check("and lets them out", b.docked() and b._rails[3].disabled)
	print("BALLOON-TEST %s" % ("ok" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(0 if bad == 0 else 1)


## The first section is climbed while the balloon still stands at its foot.
func _left() -> void:
	var low := lv.section().cl().helper()
	var high := lv.section().climber()
	for inside: bool in [true, false]:
		b.state = {"stop": 0}
		b.apply({}, true)
		lv.set_state("wall_1", {"won": 0, "round": 0})
		_put(low, Vector3(0, 0.05, -0.95) if inside else Vector3(2.7, 0.05, 1.0))
		lv.players[high].teleport(b.stops[2] + Vector3(2.7, 0.05, -2.4))
		await _wait(0.1)
		lv.set_state("wall_1", {"won": 1, "round": 1})
		if inside:
			await _wait(3.0)
			_check("climbed without the balloon: it waits for whoever stands in its door", b.state.stop == 0 and b.left_behind(low) and not b.left_behind(high))
			_check("and says so", "All the way in" in lv.task(0, low))
			_put(low, Vector3(0, 0.05, 0.4))
		var t := 0.0
		while t < 20.0 and not (b.state.stop == 2 and b.docked()):
			await _wait(0.25)
			t += 0.25
		_check("it takes the helper up to the next ledge" if inside else "it comes to the next ledge by itself, and nobody is left below", b.state.stop == 2 and b.docked() and lv.players[low].global_position.y > 6.0 and (not inside or b.aboard(low)))


func _wait(s: float) -> void: await get_tree().create_timer(s).timeout


func _put(who: String, at: Vector3) -> void:
	lv.players[who].teleport(b.platform().global_position + at)


func _check(what: String, ok: bool) -> void:
	bad += 0 if ok else 1
	print("%s  %s (stop %d)" % ["ok " if ok else "BAD", what, b.state.stop])
