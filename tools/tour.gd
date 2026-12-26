extends Node
## A film of the game as a person plays it: a finger you can see taps through the menus, an explorer runs about, and the
## camera follows. Parts: menu edge window hint worlds. Record it with sound:
## godot --path . --write-movie tour.avi --fixed-fps 60 --resolution 1280x720 res://tools/tour.tscn -- <part> ...

var main: Node
var hand: Control
var at := Vector2(640, 420)
var down := false
var _press := 0.0


func _ready() -> void:
	Settings.keep = false
	Settings.tip_seen = true
	Settings.lessons = FirstSteps.LESSONS.map(func(l): return l[0])
	var a := OS.get_cmdline_user_args()
	var top := CanvasLayer.new()
	top.layer = 60
	add_child(top)
	hand = Control.new()
	hand.set_anchors_preset(Control.PRESET_FULL_RECT)
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand.draw.connect(_draw_hand)
	top.add_child(hand)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.4)
	for part: String in a:
		if has_method(part):
			await call(part)
	await wait(0.3)
	get_tree().quit()


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _process(delta: float) -> void:
	_press = move_toward(_press, 1.0 if down else 0.0, delta * 9.0)
	hand.queue_redraw()


func _draw_hand() -> void:
	if _press > 0.02:
		hand.draw_circle(at, lerpf(46.0, 30.0, _press), Color(1, 1, 1, 0.34 * _press))
		hand.draw_arc(at, lerpf(50.0, 33.0, _press), 0, TAU, 48, Color(1, 1, 1, 0.9 * _press), 4.0, true)


# --- The finger ---------------------------------------------------------------------------------

func touch(p: Vector2, on: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = on
	Input.parse_input_event(e)
	if i == 0:
		at = p
		down = on


func slide(p: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.relative = p - at if i == 0 else Vector2.ZERO
	e.position = p
	Input.parse_input_event(e)
	if i == 0:
		at = p


func tap(p: Vector2) -> void:
	touch(p, true)
	await wait(0.16)
	touch(p, false)
	await wait(0.10)


## The button with this word on it, wherever it is.
func press(word: String) -> void:
	for n: Node in get_tree().root.find_children("*", "BaseButton", true, false):
		if not (n as Control).is_visible_in_tree() or n.is_queued_for_deletion():
			continue
		var t: String = str(n.get("text")) if "text" in n else ""
		for l: Node in n.find_children("*", "Label", true, false):
			t += " " + l.text
		if t.to_upper().contains(word):
			await tap((n as Control).get_global_rect().get_center())
			return
	print("TOUR no button ", word)


# --- Playing --------------------------------------------------------------------------------------

func me() -> Player: return main.level.me()


## The thumb on the stick: directions in the world as [x, z, seconds], one after the other without letting go. "jump" jumps.
func run(way: Array) -> void:
	var c: Vector2 = main.hud.controls._stick_center()
	touch(c, true, 1)
	var now := Vector2.ZERO
	for w: Variant in way:
		if w is String:
			me().press_jump()
			me().jump_held = true
			continue
		var t := 0.0
		while t < w[2]:
			var want := Vector2(w[0], w[1]).limit_length(1.0).rotated(main.level.eye.heading()) if main.level.eye else Vector2(w[0], w[1])
			now = now.lerp(want, 1.0 - exp(-11.0 * get_process_delta_time()))
			slide(c + now * 74.0, 1)
			await get_tree().process_frame
			t += get_process_delta_time()
		me().jump_held = false
	touch(c, false, 1)


## A finger on the empty right side turns the camera.
func turn(by: Vector2, seconds: float) -> void:
	var from := Vector2(760, 330)
	touch(from, true)
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		slide(from + by * smoothstep(0.0, 1.0, t / seconds))
	touch(at, false)


func launch(world: String, seed_ := 7) -> void:
	Net.set_ai(false)
	Net.leave()
	Net.host_room()
	Net.set_ai(true)
	Net.toggle_claim("orange")
	Net.choose_world(world)
	Net.set_ready(true)
	Net.start_game(seed_)
	while main.level == null or not main.level.started:
		await get_tree().process_frame
	await wait(0.2)


func quiet() -> void: # the friend waits, so nothing else happens in the picture
	if main.level.companion:
		main.level.companion._pause = true


func put(x: float, z: float, facing := 0.0) -> void:
	me().teleport(Vector3(x, main.level.terrain.height(x, z) + 0.05, z))
	me().facing = facing
	main.level.eye.snap()


# --- Parts of the film ------------------------------------------------------------------------------

func menu() -> void:
	await wait(1.7)
	await press("AI")
	await wait(1.5)
	await press("SELECT")
	await wait(1.3)
	await wait(1.6)
	var book: Node = get_tree().root.find_children("*", "ChallengeBook", true, false)[0]
	for i: int in [5, 3, 0]:
		await tap((book._cards[i] as Control).get_global_rect().get_center())
		await wait(1.25)
	await press("PLAY")
	while main.level == null:
		await get_tree().process_frame
	await wait(3.0)


func edge() -> void:
	await launch("creek")
	quiet()
	put(0.5, 0.6, -PI / 2)
	await wait(0.8)
	await run([[-1, 0, 1.25], "jump", [-1, 0, 0.6], "jump", [-1, 0.2, 0.6], "jump", [-1, 0.6, 0.6], "jump", [-0.8, 1, 0.7], [1, 0, 1.2]])
	await wait(0.4)


## Help: how it works, a hint, SHOW ME, and off over the bridge to where the arrow hops.
func hint() -> void:
	await launch("creek")
	var hud: Hud = main.hud
	await wait(2.4)
	await tap(hud._card.position + TaskCard.COMPASS)
	await wait(3.2)
	if hud._note.tabs.has("bulb"):
		await tap((hud._note.tabs.bulb as Rect2).get_center())
	await wait(2.0)
	await tap(hud._note.eye.get_center())
	await wait(2.6)
	var goal := hud.guide.first()
	await go_to(Vector3(9.4, 1, 0.0), 0.5, false)
	await go_to(Vector3(17.8, 1, 0.0), 0.5, false)
	await go_to(goal, 0.9)
	await wait(1.2)


## The thumb steers to a place, and lets go there if it is the last one.
func go_to(to: Vector3, near: float, last := true) -> void:
	var c: Vector2 = main.hud.controls._stick_center()
	touch(c, true, 1)
	var now := Vector2.ZERO
	var t := 0.0
	while t < 6.0:
		var d := to - me().global_position
		var v := Vector2(d.x, d.z)
		if v.length() < near:
			break
		now = now.lerp(v.limit_length(1.0).rotated(main.level.eye.heading()), 1.0 - exp(-9.0 * get_process_delta_time()))
		slide(c + now * 74.0, 1)
		await get_tree().process_frame
		t += get_process_delta_time()
	if last:
		touch(c, false, 1)


func window() -> void:
	await launch("creek")
	quiet()
	main.level.set_state("gate_a", {"open": true})
	main.level.players.coral.teleport(Vector3(38, 1.05, 1.0))
	put(18.5, 0.0, PI / 2)
	await wait(0.5)
	await run([[1, 0, 1.75], [0.35, 1, 0.62], [1, 0.02, 1.7], [0.2, -1, 0.5], [-1, 0, 0.9]])
	await turn(Vector2(-250, -30), 1.0)
	await wait(0.2)
	await turn(Vector2(300, 50), 1.1)
	await wait(0.4)


func worlds() -> void:
	Settings.bubbles = false
	for w: Array in [["grove", 3.0, 3.4, [[1, -0.2, 1.1], [1, 0.5, 0.8], [0.4, -1, 0.7]]], ["observatory", 2.0, 3.0, [[1, -0.3, 1.0], [1, 0.4, 0.9], [0.2, -1, 0.6]]], ["lighthouse", 26.6, 2.6, [[0.6, 1, 0.6], [1, 0.05, 1.7]]], ["mine", 2.0, 3.0, [[1, -0.1, 1.2], [1, -0.4, 1.0]]], ["falls", 2.0, 2.4, [[1, -0.1, 1.2], [0.8, -0.7, 1.0]]], ["tree", 3.0, 3.6, [[1, -0.25, 1.2], [0.8, -0.6, 1.0]]]]:
		await launch(w[0])
		quiet()
		put(w[1], w[2], PI / 2)
		await run(w[3])
