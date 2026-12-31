extends Node
## A tour through all menus with a finger one can see, for a film:
## godot --path . --write-movie <out.avi> --fixed-fps 30 --resolution 1280x720 --position 5000,3000 res://tools/menu_tour.tscn

var main: Node
var _finger: Control
var _at := Vector2(640, 800)
var _press := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.keep = false
	Settings.finished = ["grove"]
	Settings.tip_seen = true
	Net.game_port = 47971
	Net.probe_port = 47972
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var over := CanvasLayer.new()
	over.layer = 50
	add_child(over)
	_finger = Control.new()
	_finger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finger.set_anchors_preset(Control.PRESET_FULL_RECT)
	_finger.draw.connect(func():
		if _press > 0.0:
			_finger.draw_circle(_at, 20.0 + 34.0 * (1.0 - _press), Color(1, 1, 1, 0.55 * _press), true, -1.0, true)
		Icons.draw(_finger, "point", _at + Vector2(9, 40), 92.0 - 8.0 * _press))
	over.add_child(_finger)
	await wait(3.6)
	await tap(button("", "gear"))
	await wait(0.8)
	var switches: Array = main.overlay.find_children("*", "KitToggle", true, false)
	await tap(switches[1])
	await wait(0.5)
	await tap(switches[1])
	await tap(switches[4])
	await wait(0.4)
	await tap(switches[4])
	await tap(button("DONE"))
	await wait(0.4)
	await tap(button("JOIN BY CODE"))
	await wait(0.8)
	for d in "482719":
		await tap(button(d), 0.16)
	await wait(0.5)
	main._walkie.show_state("search", "Looking for your friend…", "look")
	await wait(1.4)
	main._on_join_failed("No room with that code here. Use the same Wi-Fi as your friend.")
	await wait(1.6)
	await tap(button("", "back"))
	await wait(0.8)
	await tap(button("CREATE ROOM"))
	await wait(4.4)
	await tap(button("PLAY WITH AI"))
	await wait(0.8)
	await tap(main.screen.get_meta("racks")[0]._heads.cobalt)
	await wait(1.4)
	await tap(main.screen.get_meta("racks")[1]._heads.violet)
	await wait(1.6)
	var book: ChallengeBook = main.screen.find_children("*", "ChallengeBook", true, false)[0] if main.where == "challenges" else null
	if book == null:
		await tap(button("CHALLENGES"))
		await wait(0.8)
		book = main.screen.find_children("*", "ChallengeBook", true, false)[0]
	await tap(book._cards[4])
	await wait(1.0)
	await tap_at(book._big.global_position + book._tab(3).get_center())
	await wait(1.2)
	await tap(button("PLAY"))
	await wait(3.0)
	await tap_at(main.hud.controls._pause_center(), false)
	main._ask_pause()
	await wait(1.2)
	await tap(button("RESTART STAGE"))
	await wait(1.9)
	await tap(button("NO"))
	await wait(0.7)
	await tap(button("GO ON"))
	await wait(0.6)
	main.level.done = true
	main._results(462.0)
	await wait(4.5)
	get_tree().quit()


func _process(delta: float) -> void:
	_press = maxf(_press - delta * 3.0, 0.0)
	_finger.queue_redraw()


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func button(word: String, pic := "") -> Button:
	for b: KitButton in (main.overlay if main.overlay else main.screen).find_children("*", "KitButton", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and b.text == word and (pic == "" or b.pic == pic):
			return b
	return null


func tap(c: Control, time := 0.38) -> void:
	await tap_at(c.get_global_transform() * (c.size * 0.5), true, time)


func tap_at(p: Vector2, really := true, time := 0.38) -> void:
	var t := create_tween()
	t.tween_method(func(q: Vector2): _at = q, _at, p, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	_press = 1.0
	for down: bool in [true, false]:
		if really:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = p
			e.global_position = p
			e.pressed = down
			get_viewport().push_input(e, true)
		await wait(0.12 if down else 0.05)
