extends Node
## Do both phones keep the same bushes and stones? One builds the level fresh, the
## other joins again in the middle: all gates open and everything already moved.
## godot --headless --fixed-fps 60 res://tools/plants_test.tscn -- <world> ...

func _ready() -> void:
	var bad := 0
	for w: String in OS.get_cmdline_user_args():
		for sd in [3, 51]:
			var fresh := await _left(w, sd, false)
			var again := await _left(w, sd, true)
			var same := fresh == again
			bad += 0 if same else 1
			print("PLANTS %-12s layout %d: %d kept, %s" % [w, sd, fresh.size(), "the same on both phones" if same else "BAD, %d after joining again" % again.size()])
	print("PLANTS-TEST %s" % ("ok" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(0 if bad == 0 else 1)


func _left(w: String, sd: int, late: bool) -> Array:
	var lv: Level = {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore, "tutorial": Tutorial}[w].new()
	lv.world_seed = sd
	lv.offline = true
	add_child(lv)
	if late: # the state of a running game arrives at once
		for id: String in lv.parts:
			var p: Part = lv.parts[id]
			if p is Gate:
				p.state = {"open": true}
				p.apply({}, true)
			elif p is Balloon:
				p.state = {"stop": 2}
				p.apply({}, true)
		lv.stage = 2
	while not lv.settled:
		await get_tree().physics_frame
	var out := []
	for n: Node in lv.find_children("*", "MultiMeshInstance3D", true, false):
		if n.has_meta("optional"):
			for t: Transform3D in n.get_meta("places"):
				out.append((t.origin * 100.0).round())
	remove_child(lv)
	lv.queue_free()
	await get_tree().process_frame
	return out
