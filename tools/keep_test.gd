extends "res://tools/menu_test.gd"
## The app was closed in the middle of a challenge with a friend: what is written down, what is offered at the next
## start, and is everything where it was? With real taps.
## godot --headless --path . res://tools/keep_test.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.keep = false
	Settings.tutorial = "done"
	Settings.finished = []
	Net.game_port = 47961
	Net.probe_port = 47962
	get_window().size = Vector2i(1280, 720)
	paper()
	open()
	check("nothing was cut off: nothing is offered", main.overlay == null and main.where == "home")
	await wait(0.8)
	await play("mine")
	await play("creek")
	await as_guest()
	SavedGame.drop()
	print("KEEP-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().paused = false
	get_tree().quit(1 if bad else 0)


func open() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)


## What is on the phone: only a game of this version, not too old and not broken.
func paper() -> void:
	SavedGame.path = SavedGame.HOME
	check("tests don't touch the player's game", not SavedGame.on())
	SavedGame.path = "user://keep_test.dat"
	SavedGame.drop()
	check("nothing there", SavedGame.waiting().is_empty())
	var g := {"role": "guest", "code": "123456", "who": "coral", "world": "mine", "seed": 4}
	SavedGame.keep(g)
	check("what was kept comes back", SavedGame.waiting().get("code", "") == "123456" and SavedGame.waiting().seed == 4)
	var write := func(d: Variant):
		var f := FileAccess.open(SavedGame.path, FileAccess.WRITE)
		f.store_var(d)
		f.close()
	var old := g.duplicate()
	old.time = int(g.time) - SavedGame.DAY - 5
	write.call(old)
	check("not after a day", SavedGame.waiting().is_empty())
	var other := g.duplicate()
	other.version = "0.1/3"
	write.call(other)
	check("not from another version", SavedGame.waiting().is_empty())
	write.call({"role": "host"})
	check("not when something is missing", SavedGame.waiting().is_empty())
	var f := FileAccess.open(SavedGame.path, FileAccess.WRITE)
	f.store_string("xx")
	f.close()
	check("not a broken file", SavedGame.waiting().is_empty())
	SavedGame.keep(g, false)
	check("also when it is written beside the game", SavedGame.waiting().get("seed", 0) == 4)
	SavedGame.keep(g, false)
	SavedGame.drop()
	check("gone when it is over", SavedGame.waiting().is_empty() and not FileAccess.file_exists(SavedGame.path))


## As the host: stage 1 is won, and somebody has carried on in stage 2 when the phone closes the game.
func play(world: String) -> void:
	main._create_room()
	var code := Net.code
	room({"orange": 99, "coral": 1}, {1: true, 99: true}, world)
	Net.start_game(21)
	await wait(1.0)
	var l: Level = main.level
	l.started = true
	for id: String in l.stage_parts(0):
		if l.parts[id] is Machine:
			l.solve_now(id)
	l.next_stage()
	for p: Player in l.players.values():
		p.teleport(l.spawn(1, p.who))
	await wait(1.2)
	var m: Machine = null
	for id: String in l.stage_parts(1):
		if l.parts[id] is Machine and m == null:
			m = l.parts[id]
	if m:
		m.press(m.logic().who(m.logic().solve(m.state.s)[0]), m.logic().solve(m.state.s)[0])
	await wait(1.0)
	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	var was: Dictionary = l._all_states().duplicate(true)
	var clock := l.clock
	main.queue_free() # the phone closes the game without a word
	Net.leave()
	await wait(0.6)
	open()
	await wait(0.6)
	check("%s: at the next start it is offered" % world, main.overlay != null and button("COME BACK") != null and button("NO") != null)
	await tap(button("COME BACK"))
	await wait(1.5)
	l = main.level
	check("the same room and the same challenge", l != null and Net.code == code and Net.is_host() and Net.in_game and l.world_seed == 21 and l.active == "coral", Net.code)
	check("the same stage and time", l.stage == 1 and absf(l.clock - clock) < 1.0, "%d %.1f of %.1f" % [l.stage, l.clock, clock])
	var other := []
	var now := l._all_states()
	for id: String in was:
		if was[id] != now[id] and not id.begins_with("pal_") and id != "five":
			other.append([id, was[id], now[id]])
	var t := Time.get_ticks_usec()
	for i in 20:
		l.snapshot()
	print("  one snapshot takes %.2f ms, %d bytes" % [(Time.get_ticks_usec() - t) / 20000.0, var_to_bytes(l.snapshot()).size()])
	check("everything is where it was", other.is_empty(), str(other).left(300))
	check("it waits for the friend", get_tree().paused and main._wait != null and Net.friend_away() and button("GO ON WITH AI") != null)
	await wait(0.6)
	await tap(button("TO CAMP"))
	await wait(0.6)
	check("the way out asks first", button("YES") != null and button("NO") != null)
	await tap(button("NO"))
	await wait(0.6)
	check("NO: it goes on waiting", main._wait != null and get_tree().paused and main.level == l)
	var kept := SavedGame.waiting()
	await tap(button("GO ON WITH AI"))
	await wait(0.6)
	check("or the AI steps in", not get_tree().paused and l.ai == "orange" and l.companion != null)
	check("then nothing is kept any more", SavedGame.waiting().is_empty())
	main._leave_room()
	await wait(0.7)
	if world == "mine":
		await inherit(kept, was)


## The friend's phone has closed the app too, and the owner never comes back: it goes on from its own copy.
func inherit(kept: Dictionary, was: Dictionary) -> void:
	kept.role = "guest"
	SavedGame.keep(kept)
	main.queue_free()
	await wait(0.4)
	open()
	await wait(0.6)
	await tap(button("COME BACK"))
	await wait(0.7)
	check("the friend looks for the owner, or goes on with the AI", Net.seeking and button("GO ON WITH AI") != null and button("LEAVE") != null and button("TO CAMP") == null)
	await tap(button("GO ON WITH AI"))
	await wait(1.6)
	var l: Level = main.level
	check("this phone has the game now", l != null and Net.is_host() and Net.heir and Net.code == kept.code and l.active == "coral" and l.ai == "orange" and not get_tree().paused and main.overlay == null)
	check("in the same stage, with everything where it was", l.stage == 1 and l.stage_parts(0).all(func(id): return not l.parts[id] is Machine or l.parts[id].state.hash() == was[id].hash()), str(l.stage))
	main._leave_room()
	check("and it can be left like any other", not Net.heir and Net.mode == Net.Mode.NONE and main.where == "home")
	await wait(0.7)


func as_guest() -> void:
	SavedGame.keep({"role": "guest", "code": "123456", "who": "coral", "world": "grove", "seed": 4})
	main.queue_free()
	await wait(0.4)
	open()
	await wait(0.6)
	check("the friend's phone offers it too", button("COME BACK") != null)
	await tap(button("COME BACK"))
	await wait(0.6)
	check("without a copy of the game there is no AI to go on with", button("GO ON WITH AI") == null)
	check("and looks for the room without an end", Net.seeking and Net.mode == Net.Mode.GUEST and main._wait != null and main._wait.mine == "coral", str(Net.mode))
	Net._sought = 100.0
	await wait(0.4)
	check("still", Net.seeking and main._wait != null)
	await tap(button("LEAVE"))
	await wait(0.6)
	check("LEAVE ends it", not Net.seeking and Net.mode == Net.Mode.NONE and main.where == "home" and main.overlay == null and SavedGame.waiting().is_empty())
	SavedGame.keep({"role": "guest", "code": "123456", "who": "coral", "world": "grove", "seed": 4})
	main.queue_free()
	await wait(0.4)
	open()
	await wait(0.6)
	await tap(button("NO"))
	await wait(0.6)
	check("NO forgets it", main.overlay == null and SavedGame.waiting().is_empty() and main.where == "home")
