extends Node
## Pictures of the things that are only for fun: every animal with both explorers beside it, as one sees it in the game.
## godot --path . --resolution 1280x720 res://tools/toy_view.tscn -- <folder> [world ...] [five]
## A film of it with the AI as Coral, with sound: godot --path . --write-movie toys.avi --fixed-fps 60 --resolution 1280x720 res://tools/toy_view.tscn -- . film [world]
## The picture for the guide: ... -- <folder> guide

func _ready() -> void:
	Settings.keep = false
	Settings.lessons = ["use", "walk", "look", "jump", "gear", "help"]
	var a := OS.get_cmdline_user_args()
	var worlds := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant}
	if "film" in a or "guide" in a:
		var name_: String = a[-1] if worlds.has(a[-1]) else "creek"
		if "film" in a:
			await _film(worlds[name_].new(), name_)
		else:
			await _guide(worlds[name_].new(), a[0])
		get_tree().quit()
		return
	for w: String in worlds:
		if a.size() > 1 and not w in a:
			continue
		var lv: Level = worlds[w].new()
		lv.world_seed = 7
		lv.offline = true
		add_child(lv)
		var ui := CanvasLayer.new()
		add_child(ui)
		var hud := Hud.new(lv)
		ui.add_child(hud)
		while not lv.settled:
			await get_tree().physics_frame
		for k in 3:
			var p := lv.pals[k]
			if not p.state.has("at"):
				continue
			lv.stage = k
			var at := p.global_position + Vector3(0, 0.05, 0)
			lv.players.orange.teleport(at + Vector3(-0.75, 0, 0.75))
			lv.players.coral.teleport(at + Vector3(1.0, 0, 0.55))
			lv.eye.snap()
			await get_tree().create_timer(0.9).timeout
			await _save("%s/%s_%d_near.png" % [a[0], w, k + 1])
			lv._use("orange", p.id, true, lv.players.orange.global_position)
			await get_tree().create_timer(0.35).timeout
			await _save("%s/%s_%d_pet.png" % [a[0], w, k + 1])
			lv._use("coral", p.id, true, lv.players.coral.global_position)
			await get_tree().create_timer(0.98).timeout
			await _save("%s/%s_%d_trick.png" % [a[0], w, k + 1])
		if "five" in a:
			lv.stage = 0
			for who: String in ["orange", "coral"]:
				lv.players[who].teleport(lv.spawn(0, who))
			lv.eye.snap()
			await get_tree().create_timer(2.0).timeout
			await _save("%s/%s_five_0.png" % [a[0], w])
			lv._use("coral", "five", true, lv.players.coral.global_position)
			await get_tree().create_timer(0.6).timeout
			await _save("%s/%s_five_1.png" % [a[0], w])
			lv._use("orange", "five", true, lv.players.orange.global_position)
			for i in 3:
				await get_tree().create_timer(0.10).timeout
				await _save("%s/%s_five_%d.png" % [a[0], w, i + 2])
		remove_child(lv)
		lv.queue_free()
		ui.queue_free()
	print("VIEW ok")
	get_tree().quit()


func _open(lv: Level) -> Hud:
	lv.world_seed = 7
	lv.offline = true
	add_child(lv)
	lv.set_meta("bot", true)
	var ui := CanvasLayer.new()
	add_child(ui)
	var hud := Hud.new(lv)
	ui.add_child(hud)
	while not lv.settled:
		await get_tree().physics_frame
	return hud


func _nap(s: float) -> void: await get_tree().create_timer(s).timeout


func _press(lv: Level) -> void:
	lv.press_use(true)
	await _nap(0.12)
	lv.press_use(false)


func _walk(lv: Level, to: Vector3, near: float) -> void:
	var p: Player = lv.players.orange
	var t := 0.0
	while t < 6.0:
		var d := (to - p.global_position) * Vector3(1, 0, 1)
		if d.length() < near:
			break
		p.move = Vector2(d.x, d.z).normalized() * clampf(d.length(), 0.5, 1.0)
		await get_tree().physics_frame
		t += 1.0 / 60.0
	p.move = Vector2.ZERO


func _film(lv: Level, world: String) -> void:
	Sfx.place(world)
	await _open(lv)
	lv.set_ai("coral")
	lv.eye.snap()
	create_tween().tween_property(lv, "cam_yaw", 0.75, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _nap(0.75) # she is off to her work soon
	await _press(lv) # your hand goes up, she claps it
	await _nap(2.6)
	create_tween().tween_property(lv, "cam_yaw", 0.15, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var a := lv.pals[0].global_position
	await _walk(lv, a + Vector3(-2.2, 0, 1.6), 0.4) # through the flowers
	await _walk(lv, a, 1.15)
	await _nap(0.7)
	await _press(lv)
	await _nap(6.0) # Coral comes and pets it too
	await _walk(lv, a + Vector3(-1.6, 0, 2.2), 0.4)
	create_tween().tween_property(lv, "cam_yaw", 0.75, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	lv.set_state("gate_a" if lv is Creek else "gate_0", {"open": true}) # a stage is solved
	var t := 0.0
	while lv.five.state.up != "coral" and t < 6.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	await _nap(1.0)
	await _press(lv)
	await _nap(2.2)


func _guide(lv: Level, folder: String) -> void:
	var hud := await _open(lv)
	hud.visible = false
	var a := lv.pals[0].global_position + Vector3(0, 0.05, 0)
	lv.players.orange.teleport(Vector3(1.2, 1.05, 1.0))
	lv.players.coral.teleport(Vector3(1.2, 1.05, -0.7))
	lv.cam_yaw = 1.0
	lv.eye.snap()
	await _nap(1.6)
	lv._use("coral", "five", true, lv.players.coral.global_position)
	await _nap(0.5)
	await _save(folder + "/guide_0.png")
	lv._use("orange", "five", true, lv.players.orange.global_position)
	for i in 5:
		await _nap(0.05)
		await _save(folder + "/guide_1%s.png" % ["_a", "_b", "_c", "", "_e"][i])
	lv.players.orange.teleport(a + Vector3(-0.8, 0, 0.75))
	lv.players.coral.teleport(a + Vector3(1.0, 0, 0.5))
	lv.cam_yaw = 0.0
	lv.eye.snap()
	await _nap(1.8)
	lv._use("orange", "pal_0", true, lv.players.orange.global_position)
	await _nap(0.3)
	lv._use("coral", "pal_0", true, lv.players.coral.global_position)
	await _nap(0.92)
	await _save(folder + "/guide_2.png")


func _save(to: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(to)
