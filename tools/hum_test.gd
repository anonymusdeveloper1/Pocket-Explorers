extends Node
## Every part that moves for a while must sound for as long as it moves and be
## silent soon after it stops. Moves each of them for 3.5 seconds and listens.
## godot --headless res://tools/hum_test.tscn -- [world ...] [--control]
## --control turns looping off; then the sounds must be reported as too short.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Settings.sfx = maxf(Settings.sfx, 0.5)
	var all := {"creek": Creek, "switchworks": Switchworks, "floodworks": Floodworks, "skyrail": Skyrail, "mine": Mine, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant}
	var some := Array(a).filter(func(w): return all.has(w))
	for w: String in some if not some.is_empty() else all.keys():
		var lv: Level = all[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		await get_tree().create_timer(1.0).timeout # things settle
		lv.process_mode = Node.PROCESS_MODE_DISABLED # only the test moves things now
		var hums: Array = lv.find_children("*", "Hum", true, false)
		var seen := {}
		var list := []
		for h: Hum in hums: # one of each kind is enough
			var key: String = h.stream.get_meta("n") + "/" + h.get_parent().get_class() + str(h.gain)
			if not seen.has(key):
				seen[key] = true
				list.append(h)
				h.process_mode = Node.PROCESS_MODE_ALWAYS
				if a.has("--control"):
					h.stream = h.stream.duplicate()
					(h.stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
		var quiet_before := list.filter(func(h: Hum): return not h.playing).size()
		var t := 0.0
		var gaps := {}
		while t < 3.5:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			for h: Hum in list:
				(h.get_parent() as Node3D).position += Vector3(1.6, 0, 0) * get_physics_process_delta_time()
				if t > 0.3 and not h.playing:
					gaps[h] = true
		await get_tree().create_timer(0.5).timeout
		var still := list.filter(func(h: Hum): return h.playing).size()
		print("HUM%s %-11s %2d moving parts, %d kinds: silent before %d/%d, broke off while moving %d, still sounding after the stop %d  %s" % [" (control)" if a.has("--control") else "", w, hums.size(), list.size(), quiet_before, list.size(), gaps.size(), still, "ok" if quiet_before == list.size() and gaps.is_empty() and still == 0 and list.size() > 0 else "BAD"])
		remove_child(lv)
		lv.queue_free()
	get_tree().quit()
