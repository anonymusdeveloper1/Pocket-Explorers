extends Node
## Walks through all menus with a finger, the way a player does: every tap goes to a place on the screen,
## so it also shows when something lies on top of a button.
## godot --headless --path . res://tools/menu_test.tscn

var main: Node
var bad := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.keep = false
	Settings.finished = []
	Net.game_port = 47951
	Net.probe_port = 47952
	get_window().size = Vector2i(1280, 720) # without a window it would be a square
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(1.0)
	await with_the_ai()
	await pause_and_result()
	await wrong_code()
	await with_a_friend()
	await settings()
	print("MENU-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().paused = false
	get_tree().quit(1 if bad else 0)


## The shortest way for somebody who can't read: robot, explorer, PLAY.
func with_the_ai() -> void:
	await tap(button("PLAY WITH AI"))
	check("PLAY WITH AI leads to the explorers", main.where == "lobby" and Net.has_ai() and Net.my_character() == "")
	await wait(0.7)
	await tap(main.screen.get_meta("areas").coral)
	check("a tap on an explorer chooses it, the AI takes the other", Net.my_character() == "coral" and Net.character_of(Net.AI) == "orange", str(Net.lobby.claims))
	await tap(main.screen.get_meta("areas").coral)
	check("a second tap on it changes nothing", Net.my_character() == "coral")
	await wait(1.4)
	check("then the challenges come by themselves", main.where == "challenges", main.where)
	await tap(button("", "back"))
	check("the arrow leads back to the explorers", main.where == "lobby" and Net.my_character() == "coral", main.where)
	await wait(1.6)
	check("and one can stay there", main.where == "lobby", main.where)
	await tap(button("CHANGE"))
	check("CHANGE swaps with the AI", Net.my_character() == "orange" and Net.character_of(Net.AI) == "coral", str(Net.lobby.claims))
	await wait(0.7)
	await tap(button("CHALLENGES"))
	await wait(0.7)
	check("CHALLENGES opens the book", main.where == "challenges", main.where)
	await tap(button("PLAY"))
	await wait(0.2)
	check("PLAY begins at once, nobody has to be ready", main.where == "level" and main.level != null and main.level.ai == "coral", main.where)


func pause_and_result() -> void:
	await wait(1.2)
	main._ask_pause()
	await wait(0.7)
	check("the pause is there", get_tree().paused and button("GO ON") != null)
	await tap(button("RESTART STAGE"))
	await wait(0.7)
	check("a new start asks first", button("YES") != null and button("NO") != null)
	await tap(button("NO"))
	await wait(0.7)
	check("NO leads back to the pause", get_tree().paused and button("GO ON") != null)
	await tap(button("TO CAMP"))
	await wait(0.7)
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(0.7)
	check("Android's back button too", get_tree().paused and button("GO ON") != null)
	await tap(button("RESTART STAGE"))
	await wait(0.7)
	await tap(button("YES"))
	check("YES goes on with the stage from its beginning", not get_tree().paused and main.overlay == null and main.level != null)
	if main.level.has_method("bring_back"): # the lifebuoy
		var me: Player = main.level.me()
		me.teleport(me.global_position + Vector3(0, 30, -160))
		main._ask_pause()
		await wait(0.7)
		await tap(button("BRING ME BACK"))
		await wait(1.5)
		check("the lifebuoy brings a lost explorer back and goes on", not get_tree().paused and me.global_position.z > -60.0, str(me.global_position.snappedf(0.1)))
	main.level.finish()
	await wait(4.2)
	check("the result has its buttons", button("NEXT CHALLENGE") != null and button("AGAIN") != null and button("CAMP") != null)
	check("the challenge is marked as done", "creek" in Settings.finished, str(Settings.finished))
	await tap(button("NEXT CHALLENGE"))
	await wait(0.7)
	check("NEXT CHALLENGE leads to the book", main.where == "challenges" and main.level == null, main.where)
	var book: ChallengeBook = main.screen.find_children("*", "ChallengeBook", true, false)[0]
	check("with a tick on it", not book._cards[0].find_children("*", "KitTick", true, false).is_empty() and book._cards[1].find_children("*", "KitTick", true, false).is_empty())
	await tap(book._cards[3])
	await wait(0.6)
	check("a small picture grows into the big one", book.pick == 3)
	await tap_at(book._big.global_position + book._tab(3).get_center())
	await wait(0.5)
	check("the crown shows the boss", book.view == 3)
	await tap(button("", "back"))
	await wait(0.7)
	await tap(button("", "back"))
	check("back again to the first screen", main.where == "home" and Net.mode == Net.Mode.NONE, main.where)


func wrong_code() -> void:
	await wait(0.7)
	await tap(button("JOIN BY CODE"))
	await wait(0.7)
	var w: Walkie = main._walkie
	check("JOIN BY CODE shows the walkie-talkie", main.where == "join" and w != null)
	for d in "12345":
		await tap(button(d))
	check("the digits stand in the display", w.code == "12345", w.code)
	check("JOIN ROOM waits for all six", button("JOIN ROOM").disabled)
	await tap(button("", "backspace"))
	check("the red key takes the last one away", w.code == "1234", w.code)
	for d in "56":
		await tap(button(d))
	check("now it can be pressed", not button("JOIN ROOM").disabled)
	w.code = "%06d" % 0
	while RoomCode.decode_octet(w.code) >= 0: # one that cannot be a room
		w.code = "%06d" % (w.code.to_int() + 1)
	await tap(button("JOIN ROOM"))
	await wait(0.5)
	check("a wrong code turns red and stays readable", w.state == "bad" and w.code.length() == 6)
	await tap(button("7"))
	check("the next digit begins a new code", w.code == "7" and w.state == "idle", w.code)
	await tap(button("", "back"))
	check("back to the first screen", main.where == "home", main.where)


## A friend that is only written into the room: what does this phone show?
func with_a_friend() -> void:
	await wait(0.7)
	await tap(button("CREATE ROOM"))
	await wait(0.7)
	check("alone: the code is shown and the way it takes", main.where == "lobby" and shown("CodeTrip"))
	await tap(button("PLAY WITH AI"))
	check("the AI can fill in", Net.has_ai())
	await tap(button("WITH A FRIEND"))
	check("and leave again", not Net.has_ai() and shown("CodeTrip"))
	room({"coral": 99}, {})
	await wait(0.2)
	check("a friend has come: the help goes away", not shown("CodeTrip"))
	check("what the friend has taken can't be pressed", button("TAKEN") != null and button("TAKEN").disabled)
	await tap(main.screen.get_meta("areas").coral)
	check("not by a tap on the explorer either", Net.lobby.claims.coral == 99)
	await tap(button("SELECT"))
	check("the other one can", Net.my_character() == "orange")
	await wait(0.3)
	room({"orange": 1, "coral": 99}, {}, "mine")
	await wait(0.5)
	check("a chosen challenge asks if both are ready", main.where == "ready" and button("I'M READY") != null, main.where)
	await tap(button("I'M READY"))
	check("one is", Net.lobby.ready.get(1, false) and button("WAITING") != null and main.level == null)
	room({"orange": 1, "coral": 99}, {1: true, 99: true}, "mine")
	await wait(0.3)
	check("both are: START", button("START") != null)
	await tap(button("", "back"))
	await wait(0.3)
	check("the arrow leads back to the room", main.where == "lobby" and Net.lobby.world == "", main.where)
	Net.leave()
	main._home()
	await wait(0.7)


func settings() -> void:
	Settings.left_handed = false
	Settings.sfx = 0.5
	await tap(button("", "gear"))
	await wait(0.7)
	var t: Array = main.overlay.find_children("*", "KitToggle", true, false)
	check("every switch is there", t.size() == main.SWITCHES.size())
	await tap(t[1])
	check("a switch slides over", Settings.left_handed)
	await tap(t[1])
	check("and back", not Settings.left_handed)
	var bar: KitBar = main.overlay.find_children("*", "KitBar", true, false)[1]
	await tap_at(bar.global_position + Vector2(bar.size.x - 20, bar.size.y * 0.5))
	check("the last block is the loudest", is_equal_approx(Settings.sfx, 1.0), str(Settings.sfx))
	await tap_at(bar.global_position + Vector2(30, bar.size.y * 0.5))
	await tap_at(bar.global_position + Vector2(30, bar.size.y * 0.5))
	check("the first one twice is silence", Settings.sfx == 0.0, str(Settings.sfx))
	await tap(button("DONE"))
	check("DONE closes them", main.overlay == null)


func room(claims: Dictionary, ready_: Dictionary, world := "") -> void:
	Net.lobby = {"claims": claims, "ready": ready_, "world": world, "peers": 2, "ai": false}
	Net.lobby_changed.emit()


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func shown(type: String) -> bool:
	return main.screen.find_children("*", type, true, false).any(func(c): return c.is_visible_in_tree())


## The button with this word, or with this picture when it has no word, in the window that is on top.
func button(word: String, pic := "") -> Button:
	for b: KitButton in (main.overlay if main.overlay else main.screen).find_children("*", "KitButton", true, false) if main.overlay or main.screen else []:
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and b.text == word and (pic == "" or b.pic == pic):
			return b
	return null


func tap(c: Control) -> void:
	if c == null:
		check("something to tap is missing", false)
		return
	await tap_at(c.get_global_transform() * (c.size * 0.5))


func tap_at(p: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = down
		get_viewport().push_input(e, true)
		await wait(0.04)
	await wait(0.06)


func check(what: String, ok: bool, note := "") -> void:
	print("  %-4s %s %s" % ["ok" if ok else "BAD", what, note])
	bad += 0 if ok else 1
