extends "res://tools/together_test.gd"
## A film of two phones side by side: picking a challenge together, a wish, a broken line, and going on. Both games run
## in step, picture by picture, although each of them writes its own film. Use tools/together_film.sh.

var _pen: Control
var _at := Vector2(640, 820)
var _press := 0.0
var _show := 0.0
var _step: PacketPeerUDP
var _n := 0
var _theirs := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	var a := OS.get_cmdline_user_args()
	host = a[0] == "--host"
	file = a[1]
	Settings.keep = false
	Settings.tutorial = "done"
	Settings.tip_seen = true
	Settings.lessons = ["use", "walk", "look", "jump", "gear", "help"]
	Settings.finished = ["creek", "switchworks", "grove"] if host else ["creek", "lighthouse", "skyrail", "mine"]
	Net.game_port = int(a[2])
	Net.probe_port = Net.game_port + 1
	_step = PacketPeerUDP.new()
	_step.bind(Net.game_port + (20 if host else 21), "127.0.0.1")
	_step.set_dest_address("127.0.0.1", Net.game_port + (21 if host else 20))
	set_meta("seed", 9)
	main = load("res://scenes/main.tscn").instantiate()
	main.set_meta("seed", 9)
	add_child(main)
	var over := CanvasLayer.new()
	over.layer = 50
	add_child(over)
	_pen = Control.new()
	_pen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pen.draw.connect(func():
		if _press > 0.0:
			_pen.draw_circle(_at, 20.0 + 34.0 * (1.0 - _press), Color(1, 1, 1, 0.6 * _press), true, -1.0, true)
		_pen.draw_circle(_at, 26.0 - 5.0 * _press, Color(1, 1, 1, 0.45 * _show), true, -1.0, true)
		_pen.draw_arc(_at, 26.0 - 5.0 * _press, 0, TAU, 40, Color(0.1, 0.2, 0.25, 0.7 * _show), 3.0, true))
	over.add_child(_pen)
	if host:
		await _left()
	else:
		await _right()
	get_tree().paused = false
	get_tree().quit()


## One picture here, one picture there.
func _process(delta: float) -> void:
	_press = maxf(_press - delta * 3.0, 0.0)
	_pen.queue_redraw()
	_n += 1
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 40000:
		_step.put_packet(str(_n).to_utf8_buffer())
		while _step.get_available_packet_count() > 0:
			_theirs = maxi(_theirs, _step.get_packet().get_string_from_utf8().to_int())
		if _theirs >= _n - 1:
			break
		OS.delay_msec(2)


## A fingertip one can see glides there and taps.
func tap_at(p: Vector2) -> void:
	if _show == 0.0:
		_at = Vector2(p.x, minf(p.y + 160.0, 780.0))
	var t := create_tween()
	t.tween_property(self, "_show", 1.0, 0.12)
	t.parallel().tween_property(self, "_at", p, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	_press = 1.0
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = down
		get_viewport().push_input(e, true)
		await wait(0.16 if down else 0.05)
	create_tween().tween_property(self, "_show", 0.0, 0.35).set_delay(0.25)


func say(what: String) -> void: print("FILM %s %d %s" % ["left" if host else "right", _n, what])


func _left() -> void:
	main._create_room()
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(Net.code)
	f.close()
	await until("friend", func(): return Net.friend_present(), 90.0)
	Net.toggle_claim("orange")
	await until("both", func(): return Net.both_claimed(), 60.0)
	say("action")
	await wait(2.2)
	await tap(button("CHALLENGES"))
	await wait(1.6)
	await tap(card("lighthouse"))
	await wait(1.5)
	await tap_at(book()._big.global_position + book()._tab(3).get_center())
	await wait(1.6)
	await tap(card("floodworks"))
	await until("wish", func(): return Net.lobby.wish != "", 60.0)
	await wait(1.7)
	await tap(book()._theirs.get_node("Bubble"))
	await wait(1.6)
	await tap(button("PLAY"))
	await until("ready", func(): return main.where == "ready")
	await wait(1.0)
	await tap(button("I'M READY"))
	await until("start", func(): return button("START") != null, 60.0)
	await wait(0.5)
	await tap(button("START"))
	await until("level", func(): return main.level != null and main.level.started, 90.0)
	say("level")
	await until("lost", func(): return main._wait != null, 60.0)
	await until("back", func(): return main._wait == null, 90.0)
	await wait(1.9)
	main.level.press_use(true)
	main.level.press_use(false)
	await wait(5.0)
	say("cut")
	await wait(1.0)


func _right() -> void:
	main._join()
	Net.join_failed.connect(func(_w: String):
		await wait(1.0)
		Net.join_room(FileAccess.get_file_as_string(file)))
	Net.join_room(FileAccess.get_file_as_string(file))
	await until("lobby", func(): return main.where == "lobby", 90.0)
	Net.toggle_claim("coral")
	await until("book", func(): return book() != null, 60.0)
	await until("floodworks", func(): return book().worlds[book().pick].id == "floodworks", 60.0)
	await wait(1.3)
	await tap(card("grove"))
	await wait(1.4)
	await tap(button("I WANT THIS"))
	await until("ready", func(): return main.where == "ready", 60.0)
	await wait(1.7)
	await tap(button("I'M READY"))
	await until("level", func(): return main.level != null and main.level.started, 90.0)
	await wait(3.4)
	Net._on_server_gone() # the Wi-Fi is gone
	Net._probe_wait = 4.6
	await until("back", func(): return not Net.seeking and main.level != null and main.level.started and main._wait == null, 90.0)
	await wait(3.6)
	main.level.press_use(true)
	main.level.press_use(false)
	await wait(4.2)
