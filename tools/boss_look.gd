extends Node
## Pictures of a boss fight as you see it on a phone, texts and buttons included: one for every
## moment in SCENES of tools/boss_rules/<world>.gd. To find the right camera try one with --eye x,y,z --at x,y,z.
## godot --path . --resolution 1280x720 res://tools/boss_look.tscn -- <world> <folder> [name,name]
## With --photo it takes the picture for the challenge menu instead: PHOTO in the same file says which
## moment, from where, and where the two stand. No texts, no buttons (tools/photos.sh does this).

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var world: String = a[0]
	var only: PackedStringArray = a[2].split(",") if a.size() > 2 and not a[2].begins_with("--") else PackedStringArray()
	Settings.tip_seen = true # as after the first challenge
	var layer := CanvasLayer.new()
	add_child(layer)
	var own: Dictionary = (load("res://tools/boss_rules/%s.gd" % world) as GDScript).get_script_constant_map()
	var photo: Dictionary = own.get("PHOTO", {}).duplicate() if a.has("--photo") else {}
	for k: String in ["scene", "eye", "at", "fov", "orange", "coral", "wait"] if not photo.is_empty() or a.has("--try") else []: # to try others: --photo --eye 1,2,3
		if a.has("--" + k):
			var v := a[a.find("--" + k) + 1]
			var f := v.split_floats(",")
			photo[k] = Vector3(f[0], f[1], f[2]) if f.size() == 3 else (v if k == "scene" else f[0])
	if photo.has("scene"):
		only = PackedStringArray([photo.scene])
		layer.visible = false
	for n: String in own.SCENES:
		if not only.is_empty() and not n in only:
			continue
		var s: Array = own.SCENES[n].duplicate()
		if not photo.is_empty():
			s[1] = photo.get("orange", s[1])
			s[2] = photo.get("coral", s[2])
			s[4] = photo.get("wait", s[4])
		var lv: Level = preload("res://tools/boss_test.gd").world_(world)
		lv.world_seed = 7
		lv.offline = true
		add_child(lv)
		lv.active = s[5]
		var hud := Hud.new(lv)
		layer.add_child(hud)
		await wait(0.1)
		lv.skip_to_boss()
		if lv.parts.has("gate_boss"):
			lv.set_state("gate_boss", {"open": false})
		lv.set_state("pack_boss", {"on": true, "wave": 0})
		var b: Boss = lv.parts.boss
		lv.set_state("boss", {"mode": own.get("READY", "still"), "since": lv.clock}) # now the hands can take hold
		lv.players.orange.teleport(s[1] + Vector3(0, 0.05, 0))
		lv.players.coral.teleport(s[2] + Vector3(0, 0.05, 0))
		await wait(0.05)
		for id: String in s[3]:
			if id in lv.players: # {"orange": "keep"}: holds the tool up
				lv.keep_tool(id, true)
			else:
				lv._use(s[3][id], id, true, lv.players[s[3][id]].global_position)
		var st: Dictionary = s[0].duplicate()
		st["since"] = lv.clock
		for k: String in st:
			if st[k] is String and (st[k] as String).begins_with("+"):
				st[k] = lv.clock + float(st[k])
		if st.has("_air"): # nuts: [kind, x, z, thrown, landing], both counted from now
			st["air"] = st._air.map(func(q): return [q[0], q[1], q[2], lv.clock + q[3], lv.clock + q[4]])
			st.erase("_air")
		if st.has("_cog"):
			st["cog"] = [st._cog[0], lv.clock + st._cog[1]]
			st.erase("_cog")
		if st.has("_spot"): # where it is in this moment
			b.spot = st._spot
			b._was = b.spot
			b._goal = b.spot
			st.erase("_spot")
		lv.set_state("boss", st)
		if own.get("STAGED", false): # what else has to be prepared for a picture of this boss
			await (load("res://tools/boss_rules/%s.gd" % world) as GDScript).stage(lv, s)
		var rules: GDScript = load("res://tools/boss_rules/%s.gd" % world)
		if rules.get_script_method_list().any(func(m): return m.name == "prepare"): # other parts that belong to this moment
			rules.prepare(lv, n)
		for i in 90: # the camera is there at once
			lv._place_camera(0.2)
		if a.has("--eye") and photo.is_empty() or photo.has("eye"):
			if photo.is_empty():
				var e := a[a.find("--eye") + 1].split_floats(",")
				var t := a[a.find("--at") + 1].split_floats(",")
				photo = {"eye": Vector3(e[0], e[1], e[2]), "at": Vector3(t[0], t[1], t[2])}
			lv.process_priority = -10
			var c := Camera3D.new()
			c.fov = photo.get("fov", 45.0)
			lv.add_child(c)
			c.look_at_from_position(photo.eye, photo.at)
			for l: Label3D in lv.find_children("*", "Label3D", true, false) if photo.has("scene") else []: # no words and numbers
				l.layers = 0
			for id: String in photo.get("hide", []): # what stands right in front of the camera
				lv.parts[id].visible = false
			for who: String in ["orange", "coral"] if photo.has("scene") else []: # both look at the boss
				var d: Vector3 = b.spot - lv.players[who].global_position
				lv.players[who].facing = atan2(d.x, d.z)
			c.make_current()
			lv.cam = c
			lv.set_process(false)
		await wait(s[4])
		var tips := {}
		for bone: String in ["BigHand", "BigFinger", "SmallHand", "SmallFinger"]:
			if b.rig.has_bone(bone):
				tips[bone] = b.rig.at_bone(bone).snappedf(0.1)
		print("%s: golden thing at %s, boss at %s, pose %s %s" % [n, b.rig.gold_at().snappedf(0.01), b.spot.snappedf(0.01), b.pose(), tips])
		if photo.has("scene"): # nothing points anywhere
			hud.guide._hide()
		await RenderingServer.frame_post_draw
		if photo.has("scene"):
			get_viewport().get_texture().get_image().save_png("%s/%s_4.png" % [a[1], world])
		else:
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [a[1], world, n], 0.92)
		hud.queue_free()
		remove_child(lv)
		lv.queue_free()
		await wait(0.05)
	get_tree().quit()


func wait(s: float) -> void: await get_tree().create_timer(s).timeout
