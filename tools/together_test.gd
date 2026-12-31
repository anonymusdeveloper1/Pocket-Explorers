extends "res://tools/menu_test.gd"
## Two phones in the camp, with real taps: the friend sees what the owner looks at, wishes for a challenge but can't
## pick one, both see what each of them has won, and a broken line in the camp heals by itself.
## Run it with tools/together_test.sh: one process with --host <file>, one with --guest <file>.

var host := false
var file := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	host = a[0] == "--host"
	file = a[1]
	Settings.keep = false
	Settings.tutorial = "done"
	Settings.finished = ["creek", "grove"] if host else ["creek", "mine"]
	Net.game_port = int(a[2])
	Net.probe_port = Net.game_port + 1
	get_window().size = Vector2i(1280, 720)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.5)
	if host:
		await _host()
	else:
		await _guest()
	print("TOGETHER-TEST %s %s" % [a[0], "ok" if bad == 0 else "%d BAD" % bad])
	await wait(1.5)
	get_tree().paused = false
	get_tree().quit(1 if bad else 0)


func book() -> ChallengeBook:
	var b: Array = main.screen.find_children("*", "ChallengeBook", true, false) if main.screen and main.where == "challenges" else []
	return b[0] if not b.is_empty() else null


func until(what: String, test: Callable, limit := 20.0) -> void:
	var t := Time.get_ticks_msec()
	while not test.call() and Time.get_ticks_msec() - t < limit * 1000.0:
		await get_tree().process_frame
	check(what, test.call())


func card(id: String) -> Control: return book()._cards[book()._index(id)]


func _host() -> void:
	main._create_room()
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(Net.code)
	f.close()
	await until("a friend comes in", func(): return Net.friend_present(), 60.0)
	check("both stand there at once: I as Rusty, the friend as Coral", Net.both_claimed() and Net.figure_of(1) == "orange" and Net.figure_of(Net._friend) == "coral", str(Net.lobby.claims))
	check("what the friend has won is known here", Net.done_by("coral") == ["creek", "mine"], str(Net.done_by("coral")))
	await until("the friend has become Violet", func(): return Net.figure_of(Net._friend) == "violet")
	await wait(0.4)
	check("then she is grey for me", main.screen.get_meta("racks")[0]._heads.violet.disabled)
	await tap(main.screen.get_meta("racks")[0]._heads.cobalt)
	check("I am Cobalt", Net.figure_of(1) == "cobalt" and Net.my_character() == "orange")
	await until("the friend has tried to be Cobalt too", func(): return Net.eyes_of("coral") == "tried", 30.0)
	check("and is Violet still", Net.figure_of(Net._friend) == "violet")
	Net.pick("orange")
	Net.lobby.eyes = {}
	await wait(0.6)
	await tap(button("CHALLENGES"))
	await wait(0.6)
	check("the owner's book has PLAY", book() != null and button("PLAY") != null)
	await tap(card("floodworks"))
	await wait(1.6)
	await tap_at(book()._big.global_position + book()._tab(3).get_center())
	await until("the friend wishes for one", func(): return Net.wish_of("coral") == "grove", 30.0)
	check("a wish picks nothing", book() != null and book().worlds[book().pick].id == "floodworks" and Net.lobby.world == "")
	await wait(0.5)
	await tap(book()._theirs[0].get_node("Bubble"))
	await wait(0.6)
	check("a tap on the bubble opens the wish", book().worlds[book().pick].id == "grove")
	await tap(button("PLAY"))
	await until("PLAY asks both", func(): return main.where == "ready")
	await until("the friend goes back: both choose again", func(): return book() != null and Net.lobby.world == "", 20.0)
	await wait(1.2)
	await until("the friend is gone: the owner stays at the book, without PLAY", func(): return Net.friend_away() and book() != null and button("PLAY").disabled, 40.0)
	Net.notification(NOTIFICATION_APPLICATION_RESUMED) # this phone was put away as well: it opens its lines anew
	await until("the friend is back: PLAY again", func(): return Net.both_claimed() and book() != null and not button("PLAY").disabled, 40.0)
	await until("they are in the book again as well", func(): return FileAccess.file_exists(file + ".again"), 30.0)
	book().choose(book()._index("creek"))
	await wait(0.6)
	Settings.finished.erase("creek")
	Settings.save()
	await wait(0.4)
	await tap(button("PLAY"))
	await until("both are asked", func(): return main.where == "ready")
	await wait(0.6)
	await tap(button("I'M READY"))
	await until("START", func(): return button("START") != null, 20.0)
	await wait(0.4)
	await tap(button("START"))
	await until("the challenge begins", func(): return main.level != null and main.level.started, 60.0)
	await wait(1.0)
	main.level.finish()
	await until("the result", func(): return button("NEXT CHALLENGE") != null, 20.0)
	await wait(0.6)
	await tap(button("NEXT CHALLENGE"))
	await until("on to the next one", func(): return book() != null)
	check("won just now", "creek" in Net.done_by("orange") and "creek" in Net.done_by("coral"))
	await until("the friend has come along", func(): return FileAccess.file_exists(file + ".end"), 30.0)
	await tap(button("", "back"))
	await wait(0.5)
	check("back to the camp", main.where == "lobby")
	await wait(1.0)
	await tap(button("", "back"))


func _guest() -> void:
	main._join()
	Net.join_room(FileAccess.get_file_as_string(file))
	Net.join_failed.connect(func(_why: String): # a busy PC
		await wait(1.0)
		Net.join_room(FileAccess.get_file_as_string(file)))
	await until("in the room", func(): return main.where == "lobby", 60.0)
	await until("both stand there at once", func(): return Net.both_claimed() and Net.figure_of(Net.my_id()) == "coral")
	await wait(0.6)
	check("my heads are below my place on the right, the owner's are not mine", main.screen.get_meta("racks")[1].visible and not main.screen.get_meta("racks")[0].visible)
	await tap(main.screen.get_meta("racks")[1]._heads.violet)
	await until("I am Violet", func(): return Net.figure_of(Net.my_id()) == "violet" and main.camp.avatars.coral.figure == "violet")
	await until("the owner has become Cobalt", func(): return Net.figure_of(1) == "cobalt" and main.camp.avatars.orange.figure == "cobalt")
	Net._ask_pick.rpc_id(1, "cobalt") # as if both had tapped at the same moment
	Net._ask_eyes.rpc_id(1, "tried")
	await until("the owner is Rusty again", func(): return Net.figure_of(1) == "orange")
	check("the host has said no", Net.figure_of(Net.my_id()) == "violet")
	await until("the book opens by itself when the owner opens it", func(): return book() != null)
	check("what the owner has won is known here", Net.done_by("orange") == ["creek", "grove"] and Net.done_by("coral") == ["creek", "mine"], "%s %s" % [Net.done_by("orange"), Net.done_by("coral")])
	check("there is no PLAY for the friend", button("PLAY") == null and button("I WANT THIS") != null)
	await until("the friend sees what the owner looks at", func(): return book().worlds[book().pick].id == "floodworks")
	check("and the owner's finger", book()._hand_left > 0.0 and book()._hand.modulate.a > 0.0, str(book()._hand.position))
	await until("also which picture of it", func(): return book().view == 3)
	await tap(card("mine"))
	await wait(0.6)
	check("the friend looks around alone, and can come back", book().own and book().worlds[book().pick].id == "mine" and button("WATCH") != null)
	await tap(button("WATCH"))
	await wait(0.6)
	check("WATCH follows the owner again", not book().own and book().worlds[book().pick].id == "floodworks" and button("WATCH") == null)
	await tap(card("grove"))
	await wait(0.6)
	await tap(button("I WANT THIS"))
	await until("the wish hangs in the bubble", func(): return Net.wish_of("coral") == "grove" and book()._mine.wish == "grove" and button("MY WISH") != null)
	await until("then the friend follows by itself", func(): return book() == null or not book().own, 6.0)
	await until("the owner has picked", func(): return main.where == "ready", 30.0)
	await wait(0.6)
	check("the friend can't start it", button("START") == null)
	await tap(button("", "back"))
	await until("back: both choose again", func(): return book() != null and Net.lobby.world == "", 10.0)
	await wait(0.6)
	Net._on_server_gone() # as if the line had broken
	Net._probe_wait = 3.0 # it finds the room a little later
	check("a broken line: a window says so", main.overlay != null and main._wait != null and main._wait.mine == "coral" and button("LEAVE") != null)
	await until("the friend is in again by itself, with the same explorer and the same book", func(): return not Net.seeking and Net.my_character() == "coral" and book() != null and main.overlay == null, 40.0)
	FileAccess.open(file + ".again", FileAccess.WRITE).close()
	await until("both are asked", func(): return main.where == "ready", 30.0)
	await wait(0.6)
	await tap(button("I'M READY"))
	await until("the challenge begins", func(): return main.level != null and main.level.started, 60.0)
	await until("the result", func(): return button("CAMP") != null, 30.0)
	await until("the owner takes both on to the next one", func(): return book() != null, 30.0)
	await wait(0.4)
	check("won just now", "creek" in Net.done_by("orange") and "creek" in Net.done_by("coral"), "%s %s" % [Net.done_by("orange"), Net.done_by("coral")])
	FileAccess.open(file + ".end", FileAccess.WRITE).close()
	await until("the owner goes back to the camp, the friend with them", func(): return main.where == "lobby")
	await until("the owner closes the room: the friend knows", func(): return main.where == "home" and main.overlay != null, 20.0)
