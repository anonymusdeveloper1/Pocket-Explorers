extends Node
## Walks through a world and takes a picture every few metres, as the player sees it, to look for things that are out of place.
## godot --path . --resolution 960x540 res://tools/walk_view.tscn -- <folder> <world> [seed] [--every 7]

func _ready() -> void:
	Settings.keep = false
	Settings.lessons = ["use", "walk", "look", "jump", "gear", "help"]
	var a := OS.get_cmdline_user_args()
	var lv: Level = {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "tutorial": Tutorial}[a[1]].new()
	lv.world_seed = int(a[2]) if a.size() > 2 and a[2].is_valid_int() else 7
	lv.offline = true
	add_child(lv)
	while not lv.settled:
		await get_tree().physics_frame
	for id: String in lv.parts:
		if lv.parts[id] is Gate:
			lv.set_state(id, {"open": true})
	var every := float(a[a.find("--every") + 1]) if a.has("--every") else 7.0
	var x := 1.0
	var n := 0
	var last := -99.0
	while x < 150.0:
		var at := Vector3.INF
		for z: float in [0.5, 2.5, -1.5, 4.5, -3.5, 5.8, -5.5, -8.5, -11.5, -14.5, -18.0, -24.0, -27.0]:
			var y := lv.walk_height(x, z)
			if not is_nan(y) and lv.on_way(Vector3(x, y, z)) and lv._fits_at(Vector2i(floori(x * 2.0), floori(z * 2.0)), {}):
				at = Vector3(x, y + 0.05, z)
				break
		if at != Vector3.INF and at.x - last > every * 0.8:
			last = at.x
			for k in 3:
				if lv.spawn(k, "orange").x <= at.x + 2.0:
					lv.stage = k
			lv.players.orange.teleport(at)
			lv.players.orange.facing = 0.9
			lv.players.coral.teleport(at + Vector3(-1.1, 0, 0.5))
			await get_tree().create_timer(0.25).timeout
			lv.eye.snap()
			await get_tree().create_timer(0.35).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [a[0], a[1], n])
			print("PIC %02d x=%.1f z=%.1f" % [n, at.x, at.z])
			n += 1
		x += 1.0
	get_tree().quit()
