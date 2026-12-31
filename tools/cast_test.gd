extends "res://tools/menu_test.gd"
## The places in the camp and the four figures: picking them with real taps, and that names, pictures and colours follow.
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
	places()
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


func rack(place: int) -> FigureRack: return main.screen.get_meta("racks")[place]
func head(place: int, f: String) -> KitButton: return rack(place)._heads[f]
func stands(place: int) -> Avatar: return main.camp.avatars.get(Net.part_at(place)) ## the figure one sees there


## Who gets which part, for every pair there is.
func places() -> void:
	Net.mode = Net.Mode.HOST
	for mine: String in Cast.FIGURES:
		for theirs: String in Cast.FIGURES:
			if mine == theirs:
				continue
			Net._seat(mine, 99, theirs)
			var good: bool = Net.figure_of(1) == mine and Net.figure_of(99) == theirs and Net.lobby.claims.size() == 2 and Net.part_at(0) == Net.character_of(1) and Net.part_at(1) == Net.character_of(99)
			for f: Array in [[mine, 1], [theirs, 99]]:
				if f[0] in ["orange", "coral"]: # Rusty and Coral always have their own colour
					good = good and Net.character_of(f[1]) == f[0]
			if not mine in ["orange", "coral"] and not theirs in ["orange", "coral"]:
				good = good and Net.character_of(1) == "orange"
			check("%s with %s" % [mine, theirs], good, str(Net.lobby.claims))
	check("who comes gets what they were last time", Net._free("violet", "orange") == "violet")
	check("or the first free one", Net._free("violet", "violet") == "orange" and Net._free("", "orange") == "coral" and Net._free("nonsense", "coral") == "orange")
	Net.mode = Net.Mode.NONE
	Net.lobby = Net.EMPTY.duplicate(true)


func on_screen(place: int) -> void:
	for b: Control in rack(place)._heads.values():
		var r := b.get_global_rect()
		check("a head of place %d is on the screen and under nothing" % place, Rect2(Vector2.ZERO, main.get_viewport().get_visible_rect().size).encloses(r) and not main.screen.find_children("*", "KitButton", true, false).any(func(o): return o.get_parent() != rack(place) and o.is_visible_in_tree() and o.get_global_rect().intersects(r)), str(r))


func picking() -> void:
	await tap(button("CREATE ROOM"))
	await wait(0.7)
	check("the owner stands there at once, as Rusty the first time", Net.figure_of(1) == "orange" and stands(0) != null and stands(0).visible and stands(0).position.x < 0.0)
	check("and has the heads of all four", rack(0).visible and rack(0)._heads.size() == 4 and not rack(1).visible)
	check("the other place is empty", Net.part_at(1) == "" and main.screen.get_meta("nobody")[0].visible and not main.camp.avatars.coral.visible and button("CHALLENGES") == null)
	on_screen(0)
	await snap("alone")
	await tap(head(0, "coral"))
	check("alone I can be Coral too, and am the coral one then", Net.figure_of(1) == "coral" and Net.my_character() == "coral" and stands(0).position.x < 0.0)
	await tap(button("PLAY WITH AI"))
	check("the AI takes the empty place as the first free one", Net.has_ai() and Net.figure_of(Net.AI) == "orange" and stands(1).position.x > 0.0 and not main.screen.get_meta("nobody")[0].visible)
	await wait(0.4)
	check("then I can pick for both", rack(0).visible and rack(1).visible and button("CHALLENGES") != null)
	on_screen(0)
	on_screen(1)
	check("nobody can be what the other one is", head(0, "orange").disabled and head(1, "coral").disabled)
	await tap(head(0, "orange"))
	check("not by a tap either", Net.figure_of(1) == "coral")
	await tap(head(0, "cobalt"))
	check("a tap makes me Cobalt. The AI is Rusty, so I am the coral one", Net.figure_of(1) == "cobalt" and Net.my_character() == "coral" and stands(0).figure == "cobalt", str(Net.lobby.claims))
	check("and the stones below me are coral", main.camp._stones[0].coral.visible and not main.camp._stones[0].orange.visible and main.camp._stones[1].orange.visible)
	await tap(head(1, "violet"))
	check("the AI is Violet: now I am the orange one", Net.figure_of(Net.AI) == "violet" and Net.my_character() == "orange" and main.camp._stones[0].orange.visible, str(Net.lobby.claims))
	await wait(1.6)
	check("nobody is sent on to the challenges", main.where == "lobby", main.where)
	await tap(button("FRIEND"))
	check("FRIEND sends the AI away", not Net.has_ai() and Net.part_at(1) == "" and Net.figure_of(1) == "cobalt")
	await tap(button("PLAY WITH AI"))
	await wait(0.3)
	await tap(head(1, "violet"))
	await snap("camp_ai")
	await tap(button("CHALLENGES"))
	await wait(0.7)
	await tap(button("PLAY"))
	await wait(2.0)
	var l: Level = main.level
	check("in the challenge too", l != null and l.players.orange.avatar.figure == "cobalt" and l.players.coral.avatar.figure == "violet")
	check("nobody is larger or quicker", (l.players.orange.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D).shape.height == 1.5 and l.players.orange.scale == Vector3.ONE if l.players.orange.find_children("*", "CollisionShape3D", true, false) else true)
	for who: String in ["orange", "coral"]:
		var a: Avatar = l.players[who].avatar
		var m := (a.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		check("%s wears the colour of %s" % [a.figure, who], m.detail_enabled and (m.detail_albedo as ImageTexture).get_image().get_pixel(0, 0).to_html(false).similarity(Props.who_color(who).to_html(false)) > 0.4, "%s %s" % [(m.detail_albedo as ImageTexture).get_image().get_pixel(0, 0).to_html(false), Props.who_color(who).to_html(false)])
		check("%s has all clips and swings" % a.figure, a.anim.get_animation_list().size() >= 28 and Avatar.SPRINGS[a.figure].all(func(c): return a.skeleton.find_bone(c[0]) >= 0))
	Net.pick("coral")
	check("in the challenge nobody changes any more", Net.figure_of(1) == "cobalt")
	await snap("level")
	check("the game remembers who I was", Settings.figure == "cobalt")
	var g: Dictionary = main._my_copy()
	check("and a kept game knows both", g.looks == {"orange": "cobalt", "coral": "violet"}, str(g.get("looks")))
	main._to_camp()
	await wait(1.0)
	check("back in the camp both are still there", stands(0).figure == "cobalt" and stands(1).figure == "violet")
	Net.leave()
	main._home()
	await wait(0.7)
	check("on the first screen stand Rusty and Coral", main.camp.avatars.orange.figure == "orange" and main.camp.avatars.coral.figure == "coral" and main.camp.avatars.orange.visible and main.camp.avatars.coral.visible)


## A friend that is only written into the room.
func with_friend() -> void:
	await tap(button("CREATE ROOM"))
	await wait(0.7)
	check("I am Cobalt again, like last time", Net.figure_of(1) == "cobalt")
	Net.lobby.peers = 2
	Net._seat("cobalt", 99, Net._free("cobalt", "cobalt"))
	Net._push_lobby()
	await wait(0.4)
	check("a friend who would like to be Cobalt too comes as Rusty", Net.figure_of(99) == "orange" and stands(1).figure == "orange" and stands(1).visible)
	check("their heads are not mine to tap", not rack(1).visible and not Net.may_pick(99))
	Net._pick(99, "cobalt")
	check("they can't become what I am", Net.figure_of(99) == "orange")
	Net._pick(99, "violet")
	await wait(0.2)
	check("but Violet, and then she is grey for me", Net.figure_of(99) == "violet" and stands(1).figure == "violet" and head(0, "violet").disabled)
	await snap("camp_friend")
	Net.lobby.peers = 1
	Net.lobby.claims[Net.character_of(99)] = Net.AWAY
	Net._push_lobby()
	await wait(0.2)
	check("the friend is lost: the place is empty, I stay", Net.part_at(1) == "" and Net.friend_away() and stands(0).figure == "cobalt" and main.screen.get_meta("nobody")[0].visible)
	await tap(head(0, "violet"))
	check("what they were is free now", Net.figure_of(1) == "violet" and Net.figure_of(Net.AWAY) == "orange")
	Net.leave()
