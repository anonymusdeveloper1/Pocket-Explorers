extends "res://tools/cast_test.gd"
## The camp with real taps: it begins with two places and grows to four with the third one, a friend or an AI, and is small again
## when only two are left. AIs for the free places, friends who take theirs, and the book only shows the challenges for so many.
## godot --headless --path . res://tools/four_test.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.keep = false
	Settings.finished = []
	Settings.figure = ""
	Settings.tutorial = "done"
	Net.game_port = 47971
	Net.probe_port = 47972
	get_window().size = Vector2i(1280, 720)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(1.0)
	await alone()
	await friends()
	await play()
	print("FOUR-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().paused = false
	get_tree().quit(1 if bad else 0)


## The button under a place: on: ADD AI, else the cross. null when it doesn't show.
func ai_button(place: int, on: bool) -> KitButton:
	for u: Array in main.screen.get_meta("under"):
		if u[1] == place and u[0] is KitButton and u[0].get_meta("on") == on and u[0].is_visible_in_tree():
			return u[0]
	return null


func who_is_there() -> Array: return range(4).map(Net.part_at)
func empty_places() -> Array: return main.screen.get_meta("nobody").map(func(n): return n.visible)


## Everything one can tap or read is on the screen, and nothing lies on anything else.
func nothing_overlaps(when: String) -> void:
	await wait(0.8)
	var all := Rect2(Vector2.ZERO, main.get_viewport().get_visible_rect().size)
	var c: Array = main.screen.find_children("*", "KitButton", true, false).filter(func(b): return b.is_visible_in_tree()) + main.screen.get_meta("tags").filter(func(t): return t.visible)
	var out := c.filter(func(b): return not all.encloses(b.get_global_rect().grow(-1.0)))
	check("%s: all is on the screen" % when, out.is_empty(), str(out.map(func(b): return [b, b.get_global_rect()])))
	var on := []
	for i in c.size():
		for k in i:
			if c[i].get_global_rect().grow(-2.0).intersects(c[k].get_global_rect().grow(-2.0)):
				on.append([c[i], c[i].get_global_rect(), c[k], c[k].get_global_rect()])
	check("%s: nothing lies on anything else" % when, on.is_empty(), str(on.slice(0, 2)))


func size_is(many: int) -> bool: return Net.size() == many and main.screen.get_meta("tags").size() == many and main.screen.get_meta("nobody").size() == many - 1
func number() -> String: return main.screen.find_children("*", "Label", true, false).filter(func(l): return "/" in l.text and l.is_visible_in_tree()).map(func(l): return l.text)[0]


func alone() -> void:
	await tap(button("CREATE ROOM"))
	await wait(0.7)
	check("two places, I stand on the first one", size_is(2) and number() == "1/2" and stands(0).visible and empty_places() == [true], number())
	check("no third place yet", button("ADD AI") == null and main.camp._four.all(func(s): return s.values().all(func(p): return not p.visible)))
	await tap(button("PLAY WITH AI"))
	await wait(0.4)
	check("an AI: two of two", size_is(2) and number() == "2/2" and button("CHALLENGES") != null, number())
	await nothing_overlaps("two of two")
	await tap(button("CHALLENGES"))
	await wait(0.6)
	check("the book shows the challenges for two", ids().size() == 13 and not "ruins" in ids(), str(ids()))
	main._lobby()
	await wait(1.0)
	var near: Vector3 = main.camp.cam.position
	await tap(button("ADD AI"))
	check("the third one makes the room grow: three of four", size_is(4) and number() == "3/4" and empty_places() == [false, false, true] and button("CHALLENGES") == null, number())
	var low: float = stands(2).position.y
	await wait(0.8)
	check("its place comes out of the ground", low < Camp.SPOTS4[2].y - 0.5 and stands(2).position.y > low, "%.2f, then %.2f" % [low, stands(2).position.y])
	await wait(3.6)
	check("the camera has gone back", main.camp.cam.position.z > near.z + 1.5, "%.1f to %.1f" % [near.z, main.camp.cam.position.z])
	check("everybody stands on their place, on stones in their own colour", range(3).all(func(i): return stands(i).visible and stands(i).position.distance_to(Camp.SPOTS4[i]) < 0.01 and main.camp._four[i][Net.part_at(i)].visible and main.camp._four[i].values().filter(func(s): return s.visible).size() == 1))
	check("the buttons are under their places", range(4).all(func(i): return main.camp.settled(Camp.SPOTS4[i]).distance_to(main.camp.cam.unproject_position(Camp.SPOTS4[i])) < 24.0), str(range(4).map(func(i): return [main.camp.settled(Camp.SPOTS4[i]), main.camp.cam.unproject_position(Camp.SPOTS4[i])])))
	for s: Vector2i in [Vector2i(1280, 720), Vector2i(960, 720), Vector2i(1560, 720)]:
		get_window().size = s
		await nothing_overlaps("three of four, %dx%d" % [s.x, s.y])
	get_window().size = Vector2i(1280, 720)
	await wait(0.5)
	await tap(ai_button(3, true))
	check("ADD AI: all four are there", who_is_there() == ["orange", "coral", "cobalt", "violet"] and number() == "4/4" and Net.has_ai() and button("CHALLENGES") != null, str(who_is_there()))
	await nothing_overlaps("with three AIs")
	await tap(head(0, "violet"))
	check("I become Violet, and her AI becomes Rusty", who_is_there() == ["violet", "coral", "cobalt", "orange"], str(who_is_there()))
	await tap(ai_button(2, false))
	check("the cross sends one away: three of four", size_is(4) and who_is_there() == ["violet", "coral", "", "orange"] and not main.camp.avatars.cobalt.visible, str(who_is_there()))
	await tap(ai_button(3, false))
	check("one more: only two are left, the room is small again", size_is(2) and number() == "2/2" and Net.has_ai() and Net.figure_of(1) == "violet" and Net.figure_of(Net.AI) == "coral", str(Net.lobby.claims))
	await wait(3.5)
	check("and the camera is close again", absf(main.camp.cam.position.z - near.z) < 0.4 and stands(0).position.distance_to(Camp.SPOTS[0]) < 0.01 and stands(1).position.distance_to(Camp.SPOTS[1]) < 0.01)


## As if a friend had come in, without a second phone. tools/playtest.sh does it with real ones.
func comes(id: int, likes: String) -> void:
	Net._guests[id] = {"ip": "", "since": 0, "bye": false}
	Net.lobby.done[id] = []
	if not Net.four() and Net._guests.size() > 1:
		Net._resize(4)
	if Net.four():
		Net._sit(Net._place_for(likes), id, likes)
		Net._count()
	else:
		Net._seat(Net.figure_of(1), id, Net._free(likes, Net.figure_of(1)))
		Net.lobby.ai = false
		Net.lobby.peers = 2
	Net._push_lobby()
	await wait(0.4)


func goes(id: int) -> void:
	Net._on_peer_disconnected(id)
	await wait(0.4)


func book() -> ChallengeBook: return main.screen.find_children("*", "ChallengeBook", true, false)[-1]
func ids() -> Array: return book().worlds.map(func(w): return w.id)


func friends() -> void:
	await comes(91, "cobalt")
	check("a friend takes the place of the AI: still two of two", size_is(2) and Net.figure_of(91) == "cobalt" and not Net.has_ai() and number() == "2/2", str(Net.lobby.claims))
	await tap(button("CHALLENGES"))
	await wait(0.6)
	check("both look at the challenges for two", book().role == "owner" and book().mates == ["coral"] and ids().size() == 13, str(book().mates))
	await comes(92, "cobalt")
	check("a third one comes meanwhile: back in the camp, three of four", main.where == "lobby" and size_is(4) and number() == "3/4" and Net.lobby.places.slice(0, 3) == [1, 91, 92], str(Net.lobby.places))
	check("everybody is still who they were, the third one is somebody else", Net.figure_of(1) == "violet" and Net.figure_of(91) == "cobalt" and Net.figure_of(92) == "orange", str(who_is_there()))
	await tap(ai_button(3, true))
	check("an AI for the last place", number() == "4/4" and Net.is_ai(Net.lobby.places[3]) and not Net.has_ai())
	check("what a friend is, is grey for me, what the AI is, is not", head(0, "cobalt").disabled and head(0, "orange").disabled and not head(0, "coral").disabled)
	Net._pick(91, "violet")
	check("they can't become what I am", Net.figure_of(91) == "cobalt")
	Net._pick(92, "coral")
	check("but swap with the AI", Net.figure_of(92) == "coral" and Net.part_at(3) == "orange", str(who_is_there()))
	await tap(button("CHALLENGES"))
	await wait(0.6)
	check("now the book shows only the challenges for four, to three people", ids() == ["ruins", "lagoon", "meadow", "penguins", "seasons"] and book().mates == ["cobalt", "coral"], str([ids(), book().mates]))
	Net.lobby.wishes[92] = "ruins"
	Net._push_lobby()
	await wait(0.2)
	check("a wish hangs at the friend who has it", book()._theirs[1].wish == "ruins" and book()._theirs[0].wish == "")
	await comes(93, "")
	check("a fourth one takes the place of the AI and is at the book too", main.where == "challenges" and book().mates.size() == 3 and Net.lobby.places == [1, 91, 92, 93], str(book().mates))
	await goes(93)
	check("they go again: back to the camp, their place is free", main.where == "lobby" and size_is(4) and empty_places() == [false, false, true] and button("CHALLENGES") == null, main.where)
	await goes(91)
	check("one more goes: two of two, and the other one is still Coral", size_is(2) and number() == "2/2" and Net.figure_of(92) == "coral" and Net.figure_of(1) == "violet", str(Net.lobby.claims))
	Net._guests.clear()
	main._leave_room()
	await wait(0.8)


func play() -> void:
	await tap(button("PLAY WITH AI"))
	await wait(0.7)
	check("PLAY WITH AI: one AI, as before", size_is(2) and Net.has_ai() and Net.both_claimed())
	await tap(button("ADD AI"))
	await wait(0.5)
	await tap(ai_button(3, true))
	await tap(button("CHALLENGES"))
	await wait(0.6)
	check("the book shows only the challenges for four", ids() == ["ruins", "lagoon", "meadow", "penguins", "seasons"], str(ids()))
	await tap(button("PLAY"))
	await wait(2.0)
	var l: Level = main.level
	check("it begins at once, with three AIs", l is Ruins and l.started and l.bots.size() == 3 and l.active == Net.figure_of(1), str(l))
