extends Node
## Dev tool: pictures of chosen moments in a climbing world.
## godot --path . res://tools/look.tscn -- <world> <seed> <orange|coral> <out prefix> <shot> ...
## shots: stand:x:z   stones:x:z   wall_a:round:moves   wall_b:round:moves   puzzle:round:moves   end   ("+hud" adds the buttons, "@0.6" turns the camera)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var lv: Level = {"cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "creek": Creek, "grove": Grove, "mine": Mine, "observatory": Observatory, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail}[a[0]].new()
	lv.world_seed = int(a[1])
	lv.offline = true
	var t0 := Time.get_ticks_msec()
	add_child(lv)
	print("BUILD ", a[0], " ", Time.get_ticks_msec() - t0, " ms")
	lv.active = a[2]
	var ui := CanvasLayer.new()
	add_child(ui)
	var hud := Hud.new(lv)
	ui.add_child(hud)
	await get_tree().process_frame
	for who: String in ["orange", "coral"] if lv is Ascent else []:
		lv.set_state("tool_" + who, {"taken": true})
	for i in range(4, a.size()):
		var plain := not a[i].ends_with("+hud")
		var q := a[i].trim_suffix("+hud").get_slice("@", 0).split(":")
		lv.cam_yaw = float(a[i].trim_suffix("+hud").get_slice("@", 1)) if "@" in a[i] else 0.0
		hud.visible = not plain
		for w: String in ["wall_a", "wall_b"] if lv is Ascent and lv.parts.has("wall_a") else []:
			lv.set_state(w, {"on": [false, false], "round": 0, "s": lv.parts[w].rounds[0].start(), "won": 0})
		if q[0] == "stand":
			for who: String in ["orange", "coral"]:
				var x := float(q[1]) + (1.4 if who != lv.active else 0.0)
				lv.players[who].teleport(Vector3(x, lv.terrain.height(x, float(q[2])) + 0.05, float(q[2])))
		elif q[0] == "stones": # stones:x:z in the grove: every stone is known, one explorer stands at x, z
			for id: String in ["stones_a", "stones_b"]:
				var f: Machines2.StoneField = lv.parts[id]
				lv.set_state(id, {"s": f.f().cfg.loose.map(func(v): return 1 + int(v))})
			lv.me().teleport(Vector3(float(q[1]), 1.05, float(q[2])))
		elif q[0] == "cliff": # cliff:section 1-5:moves done; the climber waits there, the helper in the basket
			var n := int(q[1])
			lv.stage = 0 if n < 3 else 2
			for j in n - 1:
				lv.set_state("wall_%d" % (j + 1), {"won": 1, "round": 1})
			var w: FreeWall = lv.parts["wall_%d" % n]
			var s: Array = w.cl().start()
			for mv: int in w.cl().solve(s).slice(0, int(q[2])):
				s = w.cl().step(s, mv)
			var b: Balloon = lv.parts["balloon_a" if n < 3 else "balloon_b"]
			b.state = {"stop": 1 + 2 * (n - 1 if n < 3 else n - 3)}
			b.apply({}, true)
			w.state.s = [-1] + s.slice(1)
			w.apply({}, true)
			await get_tree().physics_frame
			lv.players[w.cl().helper()].teleport(b.platform().global_position + Vector3(0.3, 0.05, 0.1))
			lv.players[w.cl().helper()].facing = PI
			if s[0] >= 0:
				lv.hold_wall(w.climber(), w, w.middle(s[0]))
			else:
				lv.players[w.climber()].teleport(w.global_position + Vector3(-1.5, 0.05, 1.2))
			if q.size() > 3: # draw the tool as well
				await get_tree().create_timer(0.6).timeout
				lv.players[w.cl().helper()].start_aim()
				lv.players[w.cl().helper()].aim_pitch = float(q[3])
		elif q[0] == "fight": # fight:wave:seconds
			lv.stage = 1
			lv.players.orange.teleport(Vector3(37, 16.05, -7.6))
			lv.players.coral.teleport(Vector3(40, 16.05, -7.0))
			await get_tree().create_timer(0.3).timeout
			if q[1] == "1":
				for id: String in ["wolf_1", "wolf_2"]:
					lv.set_state(id, {"mode": "gone"})
			lv.hearts.orange = 2
			await get_tree().create_timer(float(q[2])).timeout
		elif q[0] == "ledge": # both on the first ledge, the balloon has just docked
			lv.set_state("wall_1", {"won": 1, "round": 1})
			lv.parts.balloon_a.state = {"stop": 2}
			lv.parts.balloon_a.apply({}, true)
			lv.players.orange.teleport(Vector3(13.0, 7.05, -6.2))
			lv.players.coral.teleport(Vector3(15.6, 7.05, -6.2))
		elif q[0] == "boss": # boss:mode:seconds
			lv.stage = 2
			for j in 5:
				lv.set_state("wall_%d" % (j + 1), {"won": 1, "round": 1})
			lv.players.orange.teleport(Vector3(61, 46.05, -24.6))
			lv.players.coral.teleport(Vector3(65, 46.05, -24.2))
			lv.parts.balloon_b.state = {"stop": 6} # as in a real game: it has just brought them up
			lv.parts.balloon_b.apply({}, true)
			await get_tree().create_timer(1.2).timeout
			while q[1] in ["warn", "leap", "rest"] and lv.parts.storm.state.mode != q[1]:
				await get_tree().process_frame
			if q[1] == "stun":
				lv.parts.storm.struck_by("coral", "bow", 0)
				lv.parts.storm.struck_by("coral", "bow", 1)
			await get_tree().create_timer(float(q[2])).timeout
		elif q[0] == "aim": # aim:x:z:yaw:pitch, tool drawn
			var p: Player = lv.me()
			p.teleport(Vector3(float(q[1]), lv.terrain.height(float(q[1]), float(q[2])) + 0.05, float(q[2])))
			lv.players[lv.other(lv.active)].teleport(p.global_position + Vector3(2.4, 0, -4.0))
			await get_tree().create_timer(0.4).timeout
			p.facing = float(q[3])
			lv.press_gear(true)
			p.aim_yaw = float(q[3])
			p.aim_pitch = float(q[4])
		elif q[0] == "end":
			for who: String in ["orange", "coral"]:
				lv.players[who].teleport(Vector3(82 + int(who == "coral"), 46.05, -25))
			lv.stage = 2
			lv.finish()
			await get_tree().create_timer(3.0).timeout
		else:
			var m: Machine = lv.parts[q[0]]
			lv.stage = {"wall_a": 0, "puzzle": 1, "wall_b": 2}[q[0]]
			var r := int(q[1])
			var s: Array = m.rounds[r].start()
			for move: int in m.rounds[r].solve(s).slice(0, int(q[2])):
				s = m.rounds[r].step(s, move)
			if m is Crag:
				for who: String in ["orange", "coral"]:
					lv.players[who].teleport(m.to_global(m.spot(r, s[m.idx(who)])))
				m.state = {"on": [true, true], "round": r, "s": s, "won": 0, "m": -1, "c": 0}
			else:
				for who: String in ["orange", "coral"]:
					var x := m.global_position.x + (-1.0 if who == "orange" else 1.0)
					lv.players[who].teleport(Vector3(x, 16.05, -7.0))
				m.state.merge({"round": r, "s": s, "won": 0}, true)
			m.apply({}, true)
		await get_tree().create_timer(0.05 if q[0] == "boss" and q[1] in ["warn", "leap", "rest"] else 1.5).timeout
		var file := "%s_%s.png" % [a[3], a[i].replace(":", "-").replace("@", "_").replace("+", "")]
		get_viewport().get_texture().get_image().save_png(file)
		print("SHOT ", file.get_file(), " fps=", Engine.get_frames_per_second(), " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
