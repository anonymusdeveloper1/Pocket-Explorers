extends Node
## The picture at the end of every challenge, all explorers and the room for the results board, on one sheet
## of pictures; prints where the two stand and what is between them and the camera.
## godot --path . --resolution 1280x720 res://tools/victory_view.tscn -- <folder> [world ...]
## With --headless it only checks that nothing hides them.

var bad := 0

## The name of a tree or bush between two places, or "".
func _plant(lv: Level, a: Vector3, b: Vector3) -> String:
	for n: MultiMeshInstance3D in lv.find_children("*", "MultiMeshInstance3D", true, false):
		var box := n.multimesh.mesh.get_aabb()
		if box.size.y < 1.0:
			continue
		for t: Transform3D in n.get_meta("places", []):
			if t.origin.distance_to(b) < 16.0 and (t * box).intersects_segment(a, b):
				return "a plant at %s" % t.origin.snappedf(0.1)
	return ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless": # there the screen would be a square, and no phone is
		get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	var all := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "tutorial": Tutorial, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore}
	for w: String in all:
		if a.size() > 1 and not w in a.slice(1):
			continue
		var lv: Level = all[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		await get_tree().create_timer(0.3).timeout
		lv.active = "orange"
		if lv.has_method("skip_to_boss"):
			lv.skip_to_boss()
		lv.stage = 2
		var g: Vector3 = (lv.parts.get("gate_2", lv.parts.get("gate_c")) as Part).global_position
		if lv.parts.has("boss"): # it sleeps already
			lv.set_state("pack_boss", {"on": true, "wave": 0, "done": true})
			lv.set_state("boss", {"mode": "asleep", "hp": 0})
			lv.parts.boss.apply({}, true)
		for q: Part in [lv.parts.get("gate_2", lv.parts.get("gate_c"))]:
			lv.set_state(q.id, {"open": true})
		for i in lv.crew().size():
			lv.players[lv.crew()[i]].teleport(g + Vector3(2.0 - 0.1 * i, 0.05, 0.6 - 1.2 * (i % 2) + 1.2 * signf(0.5 - i % 2) * (i / 2)))
		await get_tree().create_timer(1.0).timeout
		lv._finish(100.0)
		await get_tree().create_timer(2.6).timeout
		var out := []
		for who: String in lv.crew():
			var p: Vector3 = lv.players[who].global_position
			var h := lv.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), lv.cam.global_position, Level.SOLID | Level.THIN))
			var hides := _plant(lv, p + Vector3(0, 1.0, 0), lv.cam.global_position) if h.is_empty() else str(h.collider.get_parent().name)
			var seen := lv.cam.is_position_in_frustum(p + Vector3(0, 0.8, 0))
			bad += int(hides != "" or not seen)
			out.append("%s %.1f past the gate%s%s" % [who, p.x - g.x, "" if hides == "" else ", HIDDEN by " + hides, "" if seen else ", NOT IN THE PICTURE"])
		print("VICTORY %-12s %s" % [w, out])
		if a.size() > 0 and DisplayServer.get_name() != "headless":
			get_viewport().get_texture().get_image().save_jpg("%s/end_%s.jpg" % [a[0], w], 0.9)
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("VICTORY-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)
