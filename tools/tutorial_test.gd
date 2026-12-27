extends Node
## Plays the tutorial with nothing but fingers on the screen, the way somebody does who has the game for the first time:
## the stick, dragging, the buttons, a tap on a sign. It looks where the hand of the Coach points and what the task says,
## and complains when one of them is missing.
## godot --headless --fixed-fps 60 --path . res://tools/tutorial_test.tscn -- [play clumsy skip again stuck] [--seed n] [--shots <folder>]
##   play    first start, all ten lessons, the end, and the second start
##   clumsy  everything that can go wrong: water, letting go too early, wrong button, wrong weight, every apple hits
##   hand    somebody who does only what the hand shows, exactly in its rhythm: that has to lead through all ten lessons
##   ways    from every place where one can stand the way of the hand leads out of the room: nobody may be led against a stone.
##           And there are no gaps into which one can only jump
##   silly   somebody who runs about, taps and pushes at random, and in between does only what the hand shows. Other --seed, other nonsense
##   skip    SKIP at the first start and in every lesson
##   again   from the settings: at home and out of a game with the AI
##   stuck   places where nobody could go on once: Coral pushed off the meadow, both on the floor, keys pressed too early
##   film    all of it in one go for a film: first start, the lessons, once more from the settings, SKIP
## --left plays with the left hand. --fingers draws every finger, for films: with a window and --write-movie <file.avi>

const PARTS := ["play", "clumsy", "hand", "ways", "silly", "skip", "again", "stuck"]
var main: Node
var bad := 0
var fine := false ## --fine: looks at more places
var shots := ""
var _n := 0
var _seed := 5
var _stick := false ## finger 0 is on the stick
var _said := {} ## what Coral has said
var _hands := {} ## lesson -> the hands that were shown in it
var _down := {} ## finger -> where it is, for films


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	Settings.keep = false
	Net.game_port = int(a[a.find("--port") + 1]) if a.has("--port") else 47961
	Net.probe_port = Net.game_port + 1
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(1280, 720) # without a window it would be a square
	if a.has("--shots"):
		shots = a[a.find("--shots") + 1]
	Settings.left_handed = a.has("--left")
	fine = a.has("--fine")
	if a.has("--fingers"):
		var layer := CanvasLayer.new()
		layer.layer = 50
		add_child(layer)
		var dots := Control.new()
		dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dots.draw.connect(func():
			for i: Variant in _down:
				dots.draw_circle(_down[i], 30.0, Color(1, 1, 1, 0.42), true, -1.0, true)
				dots.draw_arc(_down[i], 30.0, 0, TAU, 40, Color(0.1, 0.1, 0.1, 0.55), 3.0, true))
		get_tree().process_frame.connect(dots.queue_redraw)
		layer.add_child(dots)
	if a.has("--seed"):
		_seed = int(a[a.find("--seed") + 1])
	var some := PARTS.filter(func(p): return p in a)
	if "film" in a:
		some = ["film"]
	for p: String in some if some else PARTS:
		print("- ", p)
		await call(p)
	print("TUTORIAL-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().paused = false
	get_tree().quit(1 if bad else 0)


# --- The four rounds -------------------------------------------------------------------------------

func play() -> void:
	await open("")
	check("the first start offers the tutorial", button("START") != null and button("SKIP") != null)
	await shoot("welcome")
	await tap(button("START"))
	await till(func(): return main.level is Tutorial, "the tutorial begins")
	check("without a room", Net.mode == Net.Mode.NONE and main.level.offline and main.level.ai == "coral")
	await run()
	await wait(4.6)
	await shoot("end")
	check("at the end there is one way on", button("LET'S PLAY") != null)
	check("it is remembered", Settings.tutorial == "done", Settings.tutorial)
	check("nobody shows the first steps once more", ["walk", "look", "jump", "use", "help"].all(func(l): return l in Settings.lessons), str(Settings.lessons))
	check("it is no finished challenge", Settings.finished.is_empty(), str(Settings.finished))
	await tap(button("LET'S PLAY"))
	await wait(0.6)
	check("it leads home", main.where == "home" and main.level == null, main.where)
	await open("done")
	check("the second start does not offer it again", main.overlay == null)


func clumsy() -> void:
	await open("")
	await tap(button("START"))
	await till(func(): return main.level is Tutorial, "the tutorial begins")
	await run(true)
	await wait(4.6)
	check("clumsy players get to the end, too", button("LET'S PLAY") != null)


## Copies the hand and thinks of nothing else. From some lessons it begins once more at an awkward place.
func hand() -> void:
	for q: Array in [[0, Vector3.INF], [2, Vector3(8.9, 1.05, 0.4)], [2, Vector3(9.6, 1.05, -2.0)], [2, Vector3(13.9, 1.05, -0.1)], [2, Vector3(9.05, 1.05, -4.2)], [2, Vector3(3.6, 1.05, 6.1)], [2, Vector3(13.4, 1.05, -3.8)], [2, Vector3(11.8, 1.05, 0.4)], [2, Vector3(-6.3, 1.05, 2.5)], [2, Vector3(17.2, 1.05, 0.4)], [3, Vector3(25.0, 1.05, 4.2)], [6, Vector3(56.0, 1.05, 3.5)], [6, Vector3(52.7, 1.7, 5.8)], [7, Vector3(83.6, 1.05, 0.6)]]:
		Settings.tutorial = "skipped"
		await open("skipped")
		main._tutorial()
		await till(func(): return main.level is Tutorial and main.level.started and main.hud != null, "it begins")
		var lv := t()
		if q[0] > 0:
			await wait(0.4)
			jump_to(q[0])
			await wait(0.4)
			me().teleport(q[1])
			if q[0] == 6: # she holds the bridge, so she is on this side of the water
				lv.players.coral.teleport(Vector3(58.4, 1.05, -1.7))
		var to: int = 10 if q[0] == 0 else q[0] + 1
		var began := lv.clock
		while not lv.done and lv.lesson < to and lv.clock - began < (240.0 if q[0] == 0 else 60.0):
			await get_tree().physics_frame
			await _copy(main.hud.coach)
		print("  only the hand, from lesson %d %s: %s after %.0f s" % [q[0], q[1] if q[0] > 0 else "", "through" if lv.lesson >= to else "NOT through", lv.clock - began])
		check("the hand alone leads through lesson %d%s" % [q[0], "" if q[0] > 0 else " and all others"], lv.lesson >= to, "stands in lesson %d %s at %s" % [lv.lesson, lv.now(), me().global_position.snappedf(0.1)])
		lift()


## Works out the way of the hand from everywhere, with the shapes of all things but without walking it.
func ways() -> void:
	Settings.tutorial = "skipped"
	await open("skipped")
	main._tutorial()
	await till(func(): return main.level is Tutorial and main.level.started and main.hud != null, "it begins")
	await wait(0.4)
	jump_to(9)
	var lv := t()
	lv.set_state("gate_2", {"open": true})
	for q: Array in [["w_cross", 69.0], ["w_tower", 73.0]]:
		lv.set_state(q[0], {"at": "floor", "by": "", "on": "", "pos": Vector3(q[1], 1, 3.9)})
	lv.players.orange.teleport(Vector3(95, 1.05, 0))
	lv.players.coral.teleport(Vector3(96, 1.05, 2))
	await wait(2.0) # bridges and gates move
	var space := lv.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CylinderShape3D.new()
	c.radius = 0.33
	c.height = 1.6
	q.shape = c
	q.collision_mask = Level.BUMP
	var fits := func(p: Vector2) -> bool:
		q.transform = Transform3D(Basis(), Vector3(p.x, 1.95, p.y))
		return space.intersect_shape(q, 1).is_empty()
	var n := 0
	var lost := []
	var gaps := []
	for room: Array in [[-8.0, 9.8, 7.8], [17.2, 21.6, 25.5], [23.4, 32.8, 41.4], [39.2, 52.6, 56.5], [54.4, 60.8, 69.4], [67.2, 87.4, 91.5]]: # from, to, and where the hand leads from there
		var seen := {}
		var todo: Array[Vector2i] = [Vector2i(roundi((room[0] + 2.0 if room[0] > 0 else 3.4) / 0.2), 0)] # on the path
		seen[todo[0]] = true
		while not todo.is_empty(): # everything one can walk to
			var k: Vector2i = todo.pop_back()
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var p := Vector2(k + d) * 0.2
				if not seen.has(k + d) and p.x >= room[0] and p.x <= room[1] and p.y > -6.7 and p.y < 5.8 and fits.call(p):
					seen[k + d] = true
					todo.append(k + d)
		var alone := {}
		for x in range(ceili((room[0] + 0.4) / 0.2), floori((room[1] - 0.4) / 0.2)):
			for z in range(-33, 29):
				if not seen.has(Vector2i(x, z)) and fits.call(Vector2(x, z) * 0.2):
					alone[Vector2i(x, z)] = true
		while not alone.is_empty(): # what hangs together. A few single points in the tent do not count
			var group: Array[Vector2i] = [alone.keys()[0]]
			alone.erase(group[0])
			for i in 9999:
				if i >= group.size():
					break
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if alone.erase(group[i] + d):
						group.append(group[i] + d)
			if group.size() >= 6:
				gaps.append("%d points at %s" % [group.size(), Vector2(group[0]) * 0.2])
		for k: Vector2i in seen:
			if fine and (k.x + k.y) % 2 != 0 or not fine and (k.x % 2 != 0 or k.y % 2 != 0):
				continue
			n += 1
			var p := Vector2(k) * 0.2
			for turn in 14:
				var to: Vector3 = main.hud.guide.toward(Vector3(p.x, 1, p.y), Vector3(room[2], 1, 0))
				for s in 160:
					var v := Vector2(to.x, to.z) - p
					if v.length() < 0.3:
						break
					var free := [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.25, -1.25].filter(func(a): return fits.call(p + v.normalized().rotated(a) * 0.1 * cos(a))) # along a wall it slides
					if free.is_empty():
						break
					p += v.normalized().rotated(free[0]) * 0.1 * cos(free[0])
				if absf(room[2] - p.x) < 1.4 or p.x > room[1] + 0.8:
					break
			if absf(room[2] - p.x) >= 1.4 and p.x <= room[1] + 0.8:
				lost.append("%s ends at %s" % [Vector2(k) * 0.2, p.snappedf(0.1)])
	print("  %d places, the hand leads out of %d" % [n, n - lost.size()])
	check("there is no gap into which one can only jump", gaps.is_empty(), ", ".join(gaps))
	check("the way of the hand leads out from every place", n > 4000 and lost.is_empty(), "%d of %d do not: %s" % [lost.size(), n, ", ".join(lost.slice(0, 40 if fine else 12))])


## Whatever somebody has done before: from there on the hand leads to the end.
func silly() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = _seed
	for i in 3:
		Settings.tutorial = "skipped"
		await open("skipped")
		main._tutorial()
		await till(func(): return main.level is Tutorial and main.level.started and main.hud != null, "it begins")
		var lv := t()
		var past := []
		while not lv.done:
			var was := [lv.lesson, lv.stage, lv.parts["gate_%d" % lv.stage].state.open]
			var at := func() -> bool: return not lv.done and was == [lv.lesson, lv.stage, lv.parts["gate_%d" % lv.stage].state.open]
			var until := lv.clock + (r.randf_range(2.0, 16.0) if r.randf() < 0.8 else 0.0)
			while lv.clock < until and not lv.done:
				past.append(await _nonsense(r, lv))
			lift()
			was = [lv.lesson, lv.stage, lv.parts["gate_%d" % lv.stage].state.open]
			var began := lv.clock
			while at.call() and lv.clock - began < 80.0:
				await get_tree().physics_frame
				await _copy(main.hud.coach)
			if at.call():
				check("whatever one has done before, the hand leads on", false, "seed %d, lesson %d %s, orange at %s, coral at %s, before: %s | the hand shows '%s' to %s, a card is open: %s, light on %s" % [_seed, lv.lesson, lv.now(), me().global_position.snappedf(0.1), lv.players.coral.global_position.snappedf(0.1), " ".join(past.slice(-8)), main.hud.coach._now if main.hud.coach._alpha > 0.0 else "", main.hud.coach.next_corner(), main.hud._note.shown(), main.hud.guide._names])
				break
		print("  %d silly things, then the hand: the end after %.0f s" % [past.size(), lv.clock])
		check("somebody silly gets to the end, too", lv.done)
		lift()


func _nonsense(r: RandomNumberGenerator, lv: Tutorial) -> String:
	var what: String = ["run", "hop", "place", "coral", "camera", "tap", "use", "book"][r.randi() % 8]
	var a := r.randf() * TAU
	var to := me().global_position + Vector3(cos(a), 0, sin(a)) * 9.0
	if what == "place": # anywhere in the rooms that are open, also far back
		to = Vector3(lv.rooms[r.randi_range(0, lv.stage)][0] + r.randf_range(0, 30), 1, r.randf_range(-6.5, 6.0))
	match what:
		"run", "hop", "place", "coral":
			var s := r.randf_range(0.5, 5.0)
			while s > 0.0 and not lv.done:
				s -= get_physics_process_delta_time()
				steer_to(lv.players.coral.global_position if what == "coral" else to)
				if what == "hop" and me().is_on_floor() and r.randf() < 0.1:
					finger_tap(main.hud.controls._jump_center())
				await get_tree().physics_frame
			lift()
		"camera":
			var p := Vector2(760, 420) if not Settings.left_handed else Vector2(520, 420)
			var by := Vector2(r.randf_range(-20, 20), r.randf_range(-8, 8))
			finger(3, p, true)
			for i in r.randi_range(4, 30):
				p += by
				slide(3, p - by, p)
				await get_tree().physics_frame
			finger(3, p, false)
		"tap":
			await finger_tap(Vector2(r.randf_range(320, 920), r.randf_range(180, 640)))
		"use":
			await press_use()
		"book":
			await finger_tap(main.hud._card.position + TaskCard.COMPASS)
	await wait(0.2)
	return what


## One gesture, as the hand shows it.
func _copy(c: Coach) -> void:
	if c._alpha < 0.95 or c._now == "" or c.cheering() or main.hud._card.is_large():
		return
	var w := c._now
	await wait(0.9) # looks at it first
	if t().done or c._now != w or c._alpha < 0.5:
		return
	var stick: Vector2 = main.hud.controls._stick_center()
	match w:
		"walk": # until one is there, or has run past it
			var to := c.next_corner()
			finger(0, stick, true)
			slide(0, stick, stick + c._to.normalized() * 82.0)
			var s := 0.0
			var best := 1e9
			while s < 2.6:
				await get_tree().physics_frame
				s += get_physics_process_delta_time()
				var left := Vector2(to.x - me().global_position.x, to.z - me().global_position.z).length()
				if left < 0.3 or left > best + 0.2:
					break
				best = minf(best, left)
			finger(0, stick, false)
		"look":
			await _look(t(), false)
		"jump": # both thumbs in the rhythm of the hand
			await till(func(): return c._now != "jump" or fmod(c._t, 2.3) / 2.3 < 0.05, "it begins anew", 5.0)
			await wait(0.14 * 2.3)
			finger(0, stick, true)
			slide(0, stick, stick + c._to.normalized() * 82.0)
			var from := me().global_position
			await wait(maxf(c._run_up, 0.02))
			print("    jump: from %s, %.2f s after the push, at %s" % [from.snappedf(0.1), c._run_up, me().global_position.snappedf(0.1)])
			finger(1, main.hud.controls._jump_center(), true)
			await wait(0.7)
			finger(1, main.hud.controls._jump_center(), false)
			finger(0, stick, false)
			await wait(0.8)
		"hold":
			finger(1, c._spot(), true)
			await wait(0.86 * 4.8)
			finger(1, c._spot(), false)
		_:
			await finger_tap(c._spot())
	await wait(0.4)


func skip() -> void:
	await open("")
	await tap(button("SKIP"))
	await wait(0.5)
	check("skipping at the start leads home", main.where == "home" and main.overlay == null and main.level == null)
	check("and is remembered", Settings.tutorial == "skipped", Settings.tutorial)
	await shoot("where_it_is")
	await open("skipped")
	check("the next start does not offer it", main.overlay == null)
	for k in Tutorial.LESSONS.size():
		main._tutorial()
		await till(func(): return main.level is Tutorial and main.level.started and main.hud != null, "it begins")
		await wait(0.4)
		jump_to(k)
		if k == 5: # the big compass that is held up can be tapped as well
			await till(func(): return main.hud._card.is_large() and main.hud._card._held > 0.4, "the task is held up large", 4.0)
			await finger_tap(main.hud._card.position + TaskCard.COMPASS * main.hud._card.scale)
			await wait(0.5)
			check("the big compass opens the help", main.hud._note.shown())
			await finger_tap(main.hud._note.place.position + Vector2(150, 130))
			await wait(0.3)
			check("a tap on the card does not close it here", main.hud._note.shown())
			main.hud.close_note()
		await wait(2.4)
		var word: String = Tutorial.LESSONS[k][0]
		if k == 5: # with the card open there is no SKIP; when it is closed it is there again
			main.hud.toggle_book()
			await wait(0.5)
			check("the key is gone under the open card", main.hud.coach.skip_place().size.x == 0.0)
			main.hud.close_note()
			await wait(0.5)
		await finger_tap(main.hud.coach.skip_place().get_center())
		await wait(0.5)
		check("skipping in the lesson %s asks first" % word, get_tree().paused and button("GO ON") != null and button("SKIP") != null)
		if k == 1:
			await shoot("ask_skip")
			await tap(button("GO ON"))
			await wait(0.3)
			check("GO ON goes on", not get_tree().paused and main.overlay == null and main.level != null)
			main._ask_pause()
			await wait(0.5)
			await shoot("pause")
			check("the pause leads to the same question", button("SKIP TUTORIAL") != null and button("RESTART STAGE") == null)
			await tap(button("SKIP TUTORIAL"))
			await wait(0.5)
			main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
			await wait(0.4)
			check("the back button goes on, too", not get_tree().paused and main.overlay == null)
			await finger_tap(main.hud.coach.skip_place().get_center())
			await wait(0.5)
		await tap(button("SKIP"))
		await wait(0.4)
		check("and then it is over", main.where == "home" and main.level == null and not get_tree().paused, "%s paused=%s" % [main.where, get_tree().paused])
	check("skipping does not say that somebody can do it", Settings.lessons.is_empty() and Settings.tutorial == "skipped")


func again() -> void:
	await open("skipped")
	main._settings()
	await wait(0.6)
	await shoot("settings")
	check("the settings have the tutorial", button("TUTORIAL") != null and button("DONE") != null)
	await tap(button("TUTORIAL"))
	await till(func(): return main.level is Tutorial, "it begins from the settings")
	await wait(0.8)
	check("the game is not paused in it", not get_tree().paused and main.overlay == null)
	main._ask_pause()
	await wait(0.5)
	await tap(button("SETTINGS"))
	await wait(0.6)
	check("in the tutorial the settings don't offer it", button("TUTORIAL") == null and button("DONE") != null)
	await tap(button("DONE"))
	await wait(0.5)
	check("they lead back to the pause", button("GO ON") != null)
	await tap(button("GO ON"))
	await wait(0.4)
	main._skip_tutorial()
	await wait(0.4)
	# out of a game with the AI
	main._play_ai()
	main._quick = false
	Net.toggle_claim("coral")
	main._direct = true
	Net.choose_world("creek")
	Net.set_ready(true)
	Net.start_game(7)
	main._direct = false
	await till(func(): return main.level is Creek, "a game with the AI")
	await wait(1.0)
	main._ask_pause()
	await wait(0.5)
	await tap(button("SETTINGS"))
	await wait(0.6)
	await tap(button("TUTORIAL"))
	await wait(0.6)
	check("out of a game it asks first", button("YES") != null and button("NO") != null and main.level is Creek)
	await shoot("out_of_a_game")
	await tap(button("NO"))
	await wait(0.5)
	check("NO stays in the game", main.level is Creek and button("GO ON") != null)
	await tap(button("SETTINGS"))
	await wait(0.6)
	await tap(button("TUTORIAL"))
	await wait(0.6)
	await tap(button("YES"))
	await till(func(): return main.level is Tutorial, "YES begins the tutorial")
	await wait(0.6)
	check("whoever was Coral is Orange here, and the room is closed", main.level.active == "orange" and main.level.ai == "coral" and Net.mode == Net.Mode.NONE and not get_tree().paused)
	await run()
	await wait(4.6)
	await tap(button("LET'S PLAY"))
	await wait(0.6)
	check("done counts more than skipped", Settings.tutorial == "done", Settings.tutorial)
	main._tutorial()
	await till(func(): return main.level is Tutorial, "once more")
	main._skip_tutorial()
	await wait(0.3)
	check("and stays when somebody skips it later", Settings.tutorial == "done", Settings.tutorial)


func stuck() -> void:
	await open("skipped")
	main._tutorial()
	await till(func(): return main.level is Tutorial and main.level.started and main.hud != null, "it begins")
	await wait(0.4)
	for down: bool in [true, false]: # the space bar before its lesson
		var e := InputEventKey.new()
		e.physical_keycode = KEY_SPACE
		e.pressed = down
		get_viewport().push_input(e, true)
		await wait(0.1)
	check("no key works before its button is there", me().is_on_floor() and me().velocity.y <= 0.0)
	jump_to(8)
	await wait(0.3)
	var c: Player = t().players.coral
	c.teleport(Vector3(85.4, 1.05, 1.8)) # as if you had pushed her out of the ring and off the meadow
	await till(func(): return c.down, "the apple still finds Coral", 16.0)
	t()._hurt.rpc("orange", 0, me().global_position + Vector3(0.3, 0, 0), true)
	await till(func(): return not me().down and not c.down, "when both are down, both begin again", 6.0)
	await wait(0.3)
	check("behind the bridge", me().global_position.x > 67.0 and c.global_position.x > 67.0, "%s %s" % [me().global_position.snappedf(0.1), c.global_position.snappedf(0.1)])
	check("and helping up is still to be learned", t().now() == "rescue", t().now())
	await till(func(): return (t().parts.apples as Tutorial.Apples).busy(), "the next apple", 6.0)
	for i in 60: # pushes her as hard as it can
		steer_to(c.global_position + Vector3(0.6, 0, 0.1))
		await get_tree().physics_frame
	lift()
	await till(func(): return c.down, "she is hit wherever she is pushed", 6.0)
	await run(false, true)
	check("and from there it goes on to the end", t().lesson == Tutorial.LESSONS.size())
	# Coral stands in the middle of a bridge, because a tap on "Do you have an idea?" has stopped her or because you have pushed her
	for q: Array in [["bridge_b", Vector3(64.1, 1.05, 0.1), 7, 76.0, false], ["bridge_b", Vector3(63.0, 1.05, 0.6), 7, 76.0, true], ["bridge_a", Vector3(36.3, 1.05, 0.3), 5, 56.0, false], ["bridge_a", Vector3(39.0, 1.05, -0.4), 5, 56.0, false]]:
		Settings.tutorial = "skipped"
		await open("skipped")
		main._tutorial()
		await till(func(): return main.level is Tutorial and main.level.started and main.hud != null, "it begins")
		await wait(0.4)
		if q[0] == "bridge_a":
			jump_to(4)
			await wait(0.5)
			t().point_at("k%d" % t().answer, pos("k%d" % t().answer))
			await till(func(): return t().parts.gate_1.state.open, "the gate opens")
		else:
			jump_to(q[2])
			await wait(0.5)
		me().teleport(Vector3(q[3], 1.05, 0.8))
		for i in 20: # she is held there
			t().players.coral.teleport(q[1])
			await get_tree().physics_frame
		if q[4]: # and you sit on the floor
			t()._hurt.rpc("orange", 0, me().global_position, true)
		var near: float = Tutorial.BROOKS[3 if q[0] == "bridge_b" else 2][1]
		await till(func(): return t().players.coral.global_position.x > near + 0.6, "from %s she comes" % q[1], 14.0)
		if q[4]:
			await till(func(): return not me().down, "and helps you up", 9.0)
		elif q[2] == 5:
			await till(func(): return t().stage == 2, "and through the gate", 14.0)


## No test, only something to look at.
func film() -> void:
	await open("")
	await wait(1.6)
	await tap(button("START"))
	await till(func(): return main.level is Tutorial, "the tutorial begins")
	await run()
	await wait(7.4)
	await tap(button("LET'S PLAY"))
	await wait(1.6)
	await tap(button("", "gear"))
	await wait(1.8)
	await tap(button("TUTORIAL"))
	await till(func(): return main.level is Tutorial, "it begins from the settings")
	await wait(3.6)
	await finger_tap(main.hud.coach.skip_place().get_center())
	await wait(1.9)
	await tap(button("SKIP"))
	await wait(3.0)


# --- Playing it --------------------------------------------------------------------------------------

func t() -> Tutorial: return main.level
func me() -> Player: return t().me()
func pos(id: String) -> Vector3: return t().parts[id].global_position


## Straight to a lesson, as if everything before it was done.
func jump_to(k: int) -> void:
	var lv := t()
	for i in 2:
		if Tutorial.LESSONS[k][1] > i:
			lv.set_state("gate_%d" % i, {"open": true})
			lv.next_stage()
	lv.lesson = k
	for q: Array in [["latch", "w_latch", 3], ["plate", "w_cube", 6]]:
		if k > q[2]:
			lv.set_state(q[1], {"at": "socket", "by": "", "pos": pos(q[0])})
			lv.set_state(q[0], {"filled": q[1]})
	var x: float = [1.0, 5.0, 7.6, 27.0, 43.0, 55.6, 68.0, 77.0, 77.0, 82.0][k]
	lv.players.orange.teleport(Vector3(x, 1.05, 0.7))
	lv.players.coral.teleport(Vector3(x + (1.6 if k != 2 else -1.6), 1.05, -1.2))
	lv.objective_changed.emit()


## Does what the lesson asks for, until it is over. wrong: makes every mistake first.
func run(wrong := false, only_rest := false) -> void:
	var lv := t()
	_said = {}
	_hands = {}
	lv.spoke.connect(func(_w: String, s: String): _said[s] = true)
	var last := ""
	var begun := {}
	while not lv.done:
		var k := lv.now() if lv.here() else "way"
		if k != last:
			print("  %5.1fs %-7s %s" % [lv.clock, k, lv.objective("orange")])
			if main.hud.coach.cheering() and last != "" and lv.lesson in [3, 8]:
				await wait(0.5)
				await shoot("tick_" + last)
			last = k
			begun[k] = lv.clock
			await wait(2.6 if k != "way" else 1.6) # the tick and the large task
			if lv.done or (lv.now() if lv.here() else "way") != k:
				continue
			check("%s: the task is on the screen" % k, main.hud._card.text == lv.objective("orange"), "'%s'" % main.hud._card.text)
			await shoot("%s" % k)
		watch(k)
		await call("_" + k, lv, wrong)
		await get_tree().physics_frame
		if lv.clock - float(begun.get(k, 0.0)) > 90.0:
			check("the lesson %s comes to an end" % k, false, "orange at %s, coral at %s" % [me().global_position.snappedf(0.1), lv.players.coral.global_position.snappedf(0.1)])
			lift()
			lv._finish(lv.clock)
			return
	lift()
	print("  %5.1fs done" % lv.clock)
	check("all ten lessons are done", lv.lesson == Tutorial.LESSONS.size(), str(lv.lesson))
	var want := {"walk": "walk", "look": "look", "jump": "jump", "hold": "hold", "sign": "tap", "help": "compass show", "carry": "use", "rescue": "use", "gate": "hold"}
	for l: String in want if not wrong and not only_rest else {}:
		check("the hand has shown %s in %s" % [want[l], l], Array((want[l] as String).split(" ")).all(func(h): return _hands.get(l, {}).has(h)), str(_hands.get(l, {}).keys()))


## Which hand is on the screen?
func watch(k: String) -> void:
	var c: Coach = main.hud.coach
	if c._alpha > 0.5 and c._now != "":
		if not _hands.has(k):
			_hands[k] = {}
		if not _hands[k].has(c._now):
			_hands[k][c._now] = true
			shoot("hand_%s_%s" % [k, c._now])


## Stands still until the hand has been there, like somebody who waits for it.
func see(k: String, limit := 3.0) -> void:
	lift()
	var s := 0.0
	while s < limit and not _hands.get(k, {}).has(main.hud.coach._now if main.hud.coach._now != "" else "-"):
		watch(k)
		await get_tree().physics_frame
		s += get_physics_process_delta_time()


func _walk(_lv: Tutorial, _w: bool) -> void:
	await see("walk")
	await go(Tutorial.GOAL.x, Tutorial.GOAL.z, 0.4)


func _look(_lv: Tutorial, _w: bool) -> void:
	await see("look")
	var p := Vector2(420 if Settings.left_handed else 720, 420)
	finger(1, p, true)
	for i in 20:
		slide(1, p, p + Vector2(11, 0))
		p.x += 11
		await get_tree().physics_frame
	finger(1, p, false)
	await wait(0.3)


func _jump(lv: Tutorial, wrong: bool) -> void:
	var b: Array = Tutorial.BROOKS[0 if me().global_position.x < 11.0 else 1]
	if me().global_position.x < b[0] - 1.9:
		await go(b[0] - 1.6, 0.4, 0.3)
		await see("jump")
		if not wrong and b[0] == Tutorial.BROOKS[0][0]: # looks how Coral does it
			lift()
			await till(func(): return lv.players.coral.global_position.x > b[1], "Coral jumps first", 9.0)
			await wait(0.5)
	if wrong and not has_meta("wet"): # runs straight into the water
		set_meta("wet", true)
		await go(b[0] + 1.0, 0.4, 0.3, 2.0)
		lift()
		await wait(1.0)
		check("who falls in is back on dry ground", me().global_position.y > 0.9, str(me().global_position))
		return
	var s := 0.0
	var tapped := false
	while me().global_position.x < b[1] + 0.8 and s < 2.0 and not lv.done:
		steer_to(Vector3(b[1] + 3.0, 1, 0.4))
		if not tapped and me().global_position.x > b[0] - 0.6:
			tapped = true
			finger(1, main.hud.controls._jump_center(), true)
		await get_tree().physics_frame
		s += get_physics_process_delta_time()
	if tapped:
		finger(1, main.hud.controls._jump_center(), false)
	lift()


func _way(lv: Tutorial, _w: bool) -> void:
	if lv.parts["gate_%d" % lv.stage].state.open:
		await go(lv.rooms[lv.stage][1] + 3.4, 0.9, 0.5, 6.0)
		await wait(0.2)


func _hold(lv: Tutorial, wrong: bool) -> void:
	var use: Vector2 = main.hud.controls._use_center()
	if not lv.parts.bridge_a.state.latched:
		await go(pos("lever_a").x, pos("lever_a").z + 1.05, 0.35)
		await see("hold")
		finger(1, use, true)
		await wait(0.2)
		check("the lever is held", me().holding == "lever_a")
		if wrong: # lets go when she is in the middle of the bridge
			var falls := [0]
			lv.players.coral.fell.connect(func(_w: String): falls[0] += 1)
			await till(func(): return lv.players.coral.global_position.x > 35.0, "she runs across", 12.0)
			finger(1, use, false)
			await wait(4.0)
			check("Coral falls in once, and then she waits", falls[0] == 1 and lv.players.coral.global_position.x < 33.0, "%d times, %s" % [falls[0], lv.players.coral.global_position.snappedf(0.1)])
			check("and says why", _said.has("Don't let go while I am on it!"))
			finger(1, use, true)
		await till(func(): return lv.parts.bridge_a.state.latched, "Coral fixes the bridge", 25.0)
		await wait(0.4)
		await shoot("hold_done")
		finger(1, use, false)
		await wait(0.3)
	if me().global_position.x < 32.6:
		await go(32.2, 0.2, 0.4)
	await go(40.4, 0.3, 0.4)


func _sign(lv: Tutorial, wrong: bool) -> void:
	if not lv.has_read():
		await go(44.2, -2.9, 0.3)
		lift()
		await wait(1.3)
		await shoot("sign_card")
		check("the sign is open", main.hud._note.shown())
	await go(47.0, -0.4, 0.4)
	lift()
	await wait(0.5)
	await see("sign")
	if not wrong and shots != "": # after a while the hand says which one it is
		await wait(6.4)
		await shoot("sign_hand")
	var i := lv.answer
	if wrong and not has_meta("guess"):
		set_meta("guess", true)
		i = (lv.answer + 1) % 3
	await tap_sign(i)
	check("Coral has understood which one", lv.pointed == "k%d" % i, lv.pointed)
	if i == lv.answer:
		await till(func(): return lv.parts.lock.solved(), "Coral presses the right one", 12.0)
	else:
		await till(func(): return lv.parts.lock.state.s[0] == i, "Coral presses the wrong one", 12.0)
		await shoot("sign_wrong")
		await wait(0.4)
		await tap_sign(lv.answer) # at once, while it is still red
		await till(func(): return lv.parts.lock.solved(), "a quick second tap is not lost", 12.0)
		check("she says so", _said.has("Not this one. Look at your sign again"))


func tap_sign(i: int) -> void:
	var p: Vector2 = t().cam.unproject_position(pos("k%d" % i) + Vector3(0, 2.0, 0))
	check("the sign %d can be tapped" % i, Rect2(Vector2.ZERO, main.hud.size).has_point(p), str(p.round()))
	await finger_tap(p)
	await wait(0.1)


func _help(_lv: Tutorial, _w: bool) -> void:
	await see("help")
	await finger_tap(main.hud._card.position + TaskCard.COMPASS)
	await wait(0.7)
	check("the compass opens the card", main.hud._note.shown() and main.hud._note.eye.size.x > 0.0)
	await see("help")
	await shoot("help_card")
	await finger_tap(main.hud._note.eye.get_center())
	await wait(0.5)
	check("SHOW ME lights something up", main.hud.guide.left > 0.0 and not main.hud.guide.marks.is_empty())
	await wait(0.8)
	await shoot("help_shown")


func _carry(lv: Tutorial, wrong: bool) -> void:
	if me().global_position.x < Tutorial.BROOKS[3][1]:
		await go(60.2, 0.2, 0.4)
		lift()
		await till(func(): return lv.parts.bridge_b.open >= 1.0, "Coral holds the bridge", 12.0)
		await go(68.2, 0.3, 0.4)
		return
	if me().carrying == "":
		var id := "w_cube"
		if wrong and not has_meta("weight"):
			set_meta("weight", true)
			id = "w_cross"
		await go(pos(id).x, pos(id).z - 0.9, 0.35)
		if id == "w_cube":
			await see("carry")
		await press_use()
		await wait(0.3)
		check("the weight is in the hands", me().carrying == id, me().carrying)
		if id != "w_cube":
			check("with the wrong one the task does not say that it belongs on the plate", lv.objective("orange") == "Grab the weight with this sign", lv.objective("orange"))
	var was := me().carrying
	await go(pos("plate").x, pos("plate").z + 1.15, 0.35)
	if was == "w_cube":
		await see("carry")
	await press_use()
	await wait(0.4)
	if was != "w_cube":
		check("the wrong weight does not fit", lv.parts.plate.state.filled == "" and me().carrying == "")
	else:
		check("the right one does", lv.parts.plate.state.filled == "w_cube")


func _red(lv: Tutorial, wrong: bool) -> void:
	var a: Tutorial.Apples = lv.parts.apples
	if not a.busy():
		if not Tutorial.MEADOW.has_point(Vector2(me().global_position.x, me().global_position.z)):
			await go(77.0, 1.0, 0.5)
		lift()
		return
	if wrong and not has_meta("hit"): # stands in it until there are no hearts left
		lift()
		await till(func(): return not a.busy(), "the apple lands", 6.0)
		await wait(0.2)
		if me().down:
			set_meta("hit", true)
			check("three apples, then one sits on the floor, and none of them counts", lv.dodged == 0 and lv.hearts.orange == 0, str(lv.hearts))
			await shoot("red_down")
			await till(func(): return not me().down, "Coral helps up", 12.0)
			await wait(1.0)
			await shoot("red_up")
		return
	if a.ring.has(me().global_position, 0.5):
		await wait(0.5)
		await shoot("red_ring")
		var out := 1.0 if me().global_position.x < 77.0 else -1.0
		await go(a.ring.position.x + out * 2.6, me().global_position.z, 0.3, 3.0)
	lift()


## Over the second bridge once more, when both have begun the room again.
func over() -> void:
	if me().global_position.x < Tutorial.BROOKS[3][1]:
		await go(60.2, 0.2, 0.4)
		await go(68.2, 0.3, 0.4)


func _rescue(lv: Tutorial, _w: bool) -> void:
	await over()
	lift()
	if not lv.players.coral.down:
		return
	await wait(0.4)
	var c: Vector3 = lv.players.coral.global_position
	await go(c.x - 0.9, c.z + 0.5, 0.4)
	await see("rescue")
	await press_use()
	await wait(0.4)
	check("Coral is up again", not lv.players.coral.down)


func _gate(lv: Tutorial, _w: bool) -> void:
	await over()
	var c: Player = lv.players.coral
	if c.holding == "" or me().holding != "":
		if me().holding == "" and me().global_position.distance_to(pos("h2")) > 3.0:
			await go(pos("h2").x - 1.6, 1.6, 0.4)
		lift()
		return
	var id := "h1" if c.holding == "h2" else "h2"
	await go(pos(id).x, pos(id).z + (1.05 if me().global_position.z > pos(id).z else -1.05), 0.35)
	await see("gate")
	finger(1, main.hud.controls._use_center(), true)
	await till(func(): return lv.parts.gate_2.state.open, "both handles open the gate", 8.0)
	await wait(0.3)
	finger(1, main.hud.controls._use_center(), false)
	await wait(0.2)


# --- Fingers -----------------------------------------------------------------------------------------

func press_use() -> void:
	finger(1, main.hud.controls._use_center(), true)
	await wait(0.12)
	finger(1, main.hud.controls._use_center(), false)
	await wait(0.1)


## Pushes the stick so that Orange walks to this place in the world.
func steer_to(at: Vector3) -> void:
	var d := Vector2(at.x - me().global_position.x, at.z - me().global_position.z)
	var v := d.normalized().rotated(t().eye.heading()) * clampf(d.length() * 1.6, 0.4, 1.0)
	var home: Vector2 = main.hud.controls._stick_center()
	if not _stick:
		finger(0, home, true)
		_stick = true
	slide(0, home, home + v * 74.0)


func lift() -> void:
	if _stick and main.hud:
		finger(0, main.hud.controls._stick_center(), false)
	_stick = false


func go(x: float, z: float, near := 0.3, limit := 9.0) -> void:
	var s := 0.0
	var best := 1e9
	var idle := 0.0
	var aside := 0.0
	var lv := t()
	while main.level == lv and not lv.done and s < limit:
		var p := me().global_position
		var d := Vector2(x - p.x, z - p.z).length()
		if d < near or me().down:
			break
		idle = 0.0 if d < best - 0.05 else idle + get_physics_process_delta_time()
		best = minf(best, d)
		if idle > 0.5: # something is in the way: around it
			idle = 0.0
			best = 1e9
			aside = 0.45
		aside -= get_physics_process_delta_time()
		var to := Vector3(x, 1, z)
		if aside > 0.0:
			to = p + (to - p).normalized().rotated(Vector3.UP, 1.3) * 3.0
		steer_to(to)
		await get_tree().physics_frame
		s += get_physics_process_delta_time()
	lift()


func finger(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	if down:
		_down[i] = p
	else:
		_down.erase(i)
	get_viewport().push_input(e, true)


func slide(i: int, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = to
	e.relative = to - from
	_down[i] = to
	get_viewport().push_input(e, true)


func finger_tap(p: Vector2) -> void:
	finger(2, p, true)
	await wait(0.08)
	finger(2, p, false)
	await wait(0.05)


# --- Menus and helpers ----------------------------------------------------------------------------------

## The game starts anew; state: what the settings remember about the tutorial.
func open(state: String) -> void:
	if main:
		main.queue_free()
		await wait(0.2)
	Settings.tutorial = state
	Settings.lessons = []
	Settings.finished = []
	Settings.tip_seen = false
	main = load("res://scenes/main.tscn").instantiate()
	main.set_meta("first", true)
	add_child(main)
	seed(_seed)
	await wait(1.0)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func till(test: Callable, what: String, limit := 15.0) -> void:
	var s := 0.0
	while not test.call() and s < limit:
		await get_tree().physics_frame
		s += get_physics_process_delta_time()
	if s >= limit:
		check(what, false, "waited %d seconds" % limit)


func button(word: String, pic := "") -> Button:
	for b: KitButton in (main.overlay if main.overlay else main.screen).find_children("*", "KitButton", true, false) if main.overlay or main.screen else []:
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and b.text == word and (pic == "" or b.pic == pic):
			return b
	return null


func tap(c: Control) -> void:
	if c == null:
		check("something to tap is missing", false)
		return
	var p := c.get_global_transform() * (c.size * 0.5)
	for down: bool in [true, false]:
		if down:
			_down.mouse = p
		else:
			_down.erase("mouse")
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = down
		get_viewport().push_input(e, true)
		await wait(0.04)
	await wait(0.06)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		shots = ""


func shoot(name_: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	_n += 1
	var file := "%s/%02d_%s.png" % [shots, _n, name_]
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)


func check(what: String, ok: bool, note := "") -> void:
	if not ok or not what.contains(": the task is on"):
		print("  %-4s %s %s" % ["ok" if ok else "BAD", what, note])
	bad += 0 if ok else 1
