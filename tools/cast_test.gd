extends "res://tools/menu_test.gd"
## Cobalt and Violet: picking them in the camp with real taps, and that names, pictures and colours follow.
## godot --headless --path . res://tools/cast_test.tscn [-- <folder>]   with a window and a folder it saves pictures

var _shots := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	_shots = a[0] if a else ""
	Settings.keep = false
	Settings.finished = []
	Settings.figure = ""
	Settings.tutorial = "done"
	Net.game_port = 47961
	Net.probe_port = 47962
	get_window().size = Vector2i(1280, 720)
	words()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(1.0)
	await picking()
	await with_friend()
	print("CAST-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().paused = false
	get_tree().quit(1 if bad else 0)


func snap(n: String) -> void:
	if _shots != "":
		await wait(1.2)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, n])


## What a sentence becomes. The usual two change nothing.
func words() -> void:
	for q: Array in [["Orange goes first, until Coral is in line with him. Then he pulls her.", "Rusty goes first, until Coral is in line with him. Then he pulls her."],
		["Orange's hook pulls the nearest weight in his line", "Rusty's hook pulls the nearest weight in his line"], ["Orange tiles for Orange, coral for Coral", "Orange tiles for Rusty, coral for Coral"], ["Load both scales", "Load both scales"], ["ASK ORANGE", "ASK RUSTY"]]:
		check("\"%s\"" % q[1], Cast.tell(q[0]) == q[1], "" if Cast.tell(q[0]) == q[1] else "but: " + Cast.tell(q[0]))
	var left := []
	for r: Array in Phrases.RULES: # nobody reads the old name any more, except where it is the colour
		for t: String in [r[0], r[3] if r.size() > 3 else ""]:
			if "Orange" in Cast.tell(t).replace("Orange tiles", ""):
				left.append(t)
	check("the old name is gone from all sentences", left.is_empty(), str(left))
	Net.lobby = {"claims": {}, "looks": {"orange": "violet", "coral": "cobalt"}}
	for q: Array in [
		["Orange goes first, until Coral is in line with him. Then he pulls her.", "Violet goes first, until Cobalt is in line with her. Then she pulls him."],
		["Coral's hammer turns the wheel beside her", "Cobalt's hammer turns the wheel beside him"],
		["Keep her stone lit!", "Keep his stone lit!"],
		["Orange holds his blade into the sunlight", "Violet holds her blade into the sunlight"],
		["Her hook: to a gold ring, or it pulls Orange up", "His hook: to a gold ring, or it pulls Violet up"],
		["He is dizzy: Coral bats her nut at the crown", "He is dizzy: Cobalt bats his nut at the crown"],
		["Orange tiles for Orange, coral for Coral", "Orange tiles for Violet, coral for Cobalt"],
		["Call him! I freeze the third one while he slides", "Call him! I freeze the third one while he slides"],
		["ASK ORANGE", "ASK VIOLET"]]:
		check("\"%s\"" % q[1], Cast.tell(q[0]) == q[1], "" if Cast.tell(q[0]) == q[1] else "but: " + Cast.tell(q[0]))
	check("pictures follow", Cast.picture("orange_head") == "violet_face" and Cast.picture("coral_face") == "cobalt_face" and Cast.picture("=coral_face") == "coral_face" and Cast.picture("sign_orange") == "sign_orange")
	check("and are there", ["cobalt_face", "violet_face", "cobalt_whole", "violet_whole"].all(func(n): return Icons.has(n)))
	Net.lobby = Net.EMPTY.duplicate(true)


func rack(who: String) -> FigureRack: return main.screen.get_meta("racks")[who]
func head(who: String, f: String) -> KitButton: return rack(who)._heads[f]


func picking() -> void:
	await tap(button("PLAY WITH AI"))
	await wait(0.7)
	check("nobody has chosen: no heads to pick", not rack("orange").visible and not rack("coral").visible)
	await tap(main.screen.get_meta("areas").orange)
	await wait(0.4)
	main.screen.set_meta("stay", true)
	check("chosen: heads beside both, mine and the AI's", rack("orange").visible and rack("coral").visible)
	await snap("room")
	await tap(head("orange", "cobalt"))
	check("a tap makes Orange Cobalt", Cast.figure("orange") == "cobalt" and main.camp.avatars.orange.figure == "cobalt", str(Net.lobby.looks))
	check("he keeps the part and its colour", Net.my_character() == "orange" and main.camp.avatars.orange.who == "orange")
	await wait(1.6)
	check("whoever picks a figure is not sent on to the challenges", main.where == "lobby", main.where)
	check("the AI can't be Cobalt too", head("coral", "cobalt").disabled)
	await tap(head("coral", "cobalt"))
	check("not by a tap either", Cast.figure("coral") == "coral")
	await tap(head("coral", "violet"))
	check("but Violet", Cast.figure("coral") == "violet")
	await snap("camp_ai")
	for who: String in ["orange", "coral"]:
		for b: Control in rack(who)._heads.values():
			var r := b.get_global_rect()
			check("the heads are on the screen and under nothing (%s)" % who, Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(r) and not main.screen.find_children("*", "KitButton", true, false).any(func(o): return o.get_parent() != rack(who) and o.is_visible_in_tree() and o.get_global_rect().intersects(r)), str(r))
	await tap(button("CHANGE"))
	await wait(0.3)
	check("CHANGE: I stay Cobalt and play coral, the AI stays Violet", Net.my_character() == "coral" and Cast.figure("coral") == "cobalt" and Cast.figure("orange") == "violet", str(Net.lobby.looks))
	await wait(0.5)
	await tap(button("CHALLENGES"))
	await wait(0.7)
	await tap(button("PLAY"))
	await wait(2.0)
	var l: Level = main.level
	check("in the challenge too", l != null and l.players.coral.avatar.figure == "cobalt" and l.players.orange.avatar.figure == "violet")
	check("nobody is larger or quicker", l.players.coral.scale == Vector3.ONE and (l.players.coral.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D).shape.height == 1.5 if l.players.coral.find_children("*", "CollisionShape3D", false, false) else true)
	for who: String in ["orange", "coral"]:
		var a: Avatar = l.players[who].avatar
		var m := (a.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		check("%s wears the colour of %s" % [a.figure, who], m.detail_enabled and (m.detail_albedo as ImageTexture).get_image().get_pixel(0, 0).to_html(false).similarity(Props.who_color(who).to_html(false)) > 0.4, "%s %s" % [(m.detail_albedo as ImageTexture).get_image().get_pixel(0, 0).to_html(false), Props.who_color(who).to_html(false)])
		check("%s has all clips and swings" % a.figure, a.anim.get_animation_list().size() >= 28 and Avatar.SPRINGS[a.figure].all(func(c): return a.skeleton.find_bone(c[0]) >= 0))
	await snap("level")
	check("the game remembers who I was", Settings.figure == "cobalt")
	var g: Dictionary = main._my_copy()
	check("and a kept game knows both", g.looks == {"coral": "cobalt", "orange": "violet"}, str(g.get("looks")))
	main._to_camp()
	await wait(1.0)
	check("back in the camp both are still there", main.camp.avatars.coral.figure == "cobalt" and main.camp.avatars.orange.figure == "violet")
	Net.leave()
	main._home()
	await wait(0.7)
	check("on the first screen stand the usual two", main.camp.avatars.orange.figure == "orange" and main.camp.avatars.coral.figure == "coral")


## A friend that is only written into the room.
func with_friend() -> void:
	await tap(button("CREATE ROOM"))
	await wait(0.7)
	Net.lobby = {"claims": {"coral": 99}, "ready": {}, "world": "", "peers": 2, "ai": false, "looks": {"coral": "violet"}}
	Net.lobby_changed.emit()
	await wait(0.3)
	check("the friend's figure stands there", main.camp.avatars.coral.figure == "violet" and not rack("coral").visible)
	await tap(button("SELECT"))
	check("I am Cobalt again, like last time", Net.my_character() == "orange" and Cast.figure("orange") == "cobalt")
	await wait(0.3)
	check("what the friend is I can't be", head("orange", "violet").disabled and not Net.may_dress("coral"))
	Net._dress("coral", "cobalt")
	check("and the other way round", Cast.figure("coral") == "violet")
	Net._ask_dress("coral", "coral")
	check("nobody dresses somebody else", Cast.figure("coral") == "violet")
	await tap(head("orange", "orange"))
	check("back to the usual one", Cast.figure("orange") == "orange" and Settings.figure == "")
	await snap("camp_friend")
	Net._claim(99, "coral")
	check("who gives up the place takes the figure along", Cast.figure("coral") == "coral" and not Net.lobby.looks.has("coral"))
	Net.leave()
