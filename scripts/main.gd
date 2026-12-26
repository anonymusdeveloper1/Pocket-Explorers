extends Node
## Screen flow: home > room > lobby > challenge > ready > level > results.
## Dev flags after "--": --auto-host <file>, --auto-guest <file>, --fast, --shots <dir>

const WORLDS := [
	{"id": "creek", "name": "Creek Crossing", "time": "10-15 min", "about": "Bridges, scales and rafts", "boss": "Mossback, the bridge that walks", "open": true},
	{"id": "switchworks", "name": "Switchworks", "time": "10-15 min", "about": "Clues, crates and dials", "boss": "Switchclaw, the copper crab", "open": true},
	{"id": "lighthouse", "name": "Lighthouse Cove", "time": "10-15 min", "about": "Locks, mirrors and code", "boss": "Lanterna, the octopus with the lamp", "open": true},
	{"id": "floodworks", "name": "Floodworks", "time": "10-15 min", "about": "Tanks, canals and balance", "boss": "Valvejaw, the crocodile in the lock", "open": true},
	{"id": "skyrail", "name": "Skyrail", "time": "10-15 min", "about": "Tracks, switches and carts", "boss": "Captain Puff, the flying puffer fish", "open": true},
	{"id": "grove", "name": "Glow Grove", "time": "12-18 min", "about": "Light caps, loose stones, flower rings", "boss": "Shroomshell, the glowing snail", "open": true},
	{"id": "mine", "name": "Crystal Mine", "time": "15-20 min", "about": "A golem, a hidden picture, heavy slabs", "boss": "Digmore, the mole in the dark", "open": true},
	{"id": "observatory", "name": "Star Observatory", "time": "15-20 min", "about": "Star lines, planet discs, star grid", "boss": "Ursa, the star bear", "open": true},
	{"id": "cliff", "name": "Eagle Cliff", "time": "15-20 min", "about": "Hammer and bow: pegs, ropes, snowballs", "boss": "The storm eagle", "open": true},
	{"id": "falls", "name": "Frozen Falls", "time": "15-20 min", "about": "Shield and frost staff: ice that melts again", "boss": "Tundro, the mammoth", "open": true},
	{"id": "clockwork", "name": "Clockwork Tower", "time": "15-20 min", "about": "Hook and hammer: turning wheels, heavy brass", "boss": "Ticktock, the wind-up beetle", "open": true},
	{"id": "tree", "name": "Elder Tree", "time": "15-20 min", "about": "Bow and shield: leaves that open and close", "boss": "King Nutkin, the squirrel king", "open": true},
	{"id": "giant", "name": "Sleeping Giant", "time": "15-20 min", "about": "Sun blade and hook: light wakes old stones", "boss": "Grum, the stone giant", "open": true},
]

var camp: Camp
var level: Level
var ui: CanvasLayer
var screen: Control
var overlay: Control
var hud: Hud
var where := ""
var _code_text := ""
var _pick := 0
var _refresh := Callable()
var _out := Callable() ## what closes the window that is open, for the back button
var _way_back := Callable() ## where the arrow of this screen leads
var _fade: ColorRect
var _rejoin := false
var _last_seed := 0
var _last_world := "creek"


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	ui = CanvasLayer.new()
	add_child(ui)
	var top := CanvasLayer.new()
	top.layer = 10
	add_child(top)
	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.14, 0.18, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_fade)
	Net.lobby_changed.connect(_lobby_changed)
	Net.join_failed.connect(_on_join_failed)
	Net.join_progress.connect(func(t: String): _status(t, false))
	Net.joined.connect(func():
		Sfx.play("join")
		if not Net.in_game:
			_lobby())
	Net.friend_connected.connect(_on_friend)
	Net.friend_lost.connect(_on_friend_lost)
	Net.room_closed.connect(_on_room_closed)
	Net.launch.connect(_on_launch)
	_open_camp()
	_home()
	_dev_flags()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: # Android's back button, or a swipe in from the side
		if overlay: # some windows want an answer
			if _out.is_valid():
				_out.call()
		elif where == "level":
			_ask_pause()
		elif where == "home":
			get_tree().quit()
		elif _way_back.is_valid():
			_way_back.call()


# --- Screens --------------------------------------------------------------------

func _open_camp() -> void:
	if camp == null:
		camp = Camp.new()
		camp.process_mode = PROCESS_MODE_PAUSABLE
		add_child(camp)
	Sfx.place("camp")


func _swap(name_: String) -> Control:
	if screen:
		screen.queue_free()
	_close_overlay()
	where = name_
	_refresh = Callable()
	_way_back = Callable()
	screen = Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(screen)
	screen.modulate.a = 0.0
	screen.create_tween().tween_property(screen, "modulate:a", 1.0, 0.22)
	return screen


func _place(c: Control, anchor: Vector2, offset: Vector2, parent: Control = null) -> void:
	(parent if parent else screen).add_child(c)
	c.reset_size()
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	var s := c.get_combined_minimum_size().max(c.size)
	c.offset_left = offset.x - s.x * anchor.x
	c.offset_right = c.offset_left + s.x
	c.offset_top = offset.y - s.y * anchor.y
	c.offset_bottom = c.offset_top + s.y


func _back(action: Callable) -> void:
	_way_back = action
	var b := UI.image_button("res://assets/ui/btn_back.png", Vector2(76, 78))
	var m := UI.safe_margins(get_viewport())
	_place(b, Vector2.ZERO, Vector2(34 + m.x, 28))
	b.pressed.connect(func(): Sfx.play("back"); action.call())


func _home() -> void:
	camp.show_view("home")
	_swap("home")
	var m := UI.safe_margins(get_viewport())
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(545, 270)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(logo, Vector2.ZERO, Vector2(46 + m.x, 44))
	logo.pivot_offset = Vector2(270, 135)
	var bob := logo.create_tween().set_loops()
	bob.tween_property(logo, "rotation", 0.012, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(logo, "rotation", -0.012, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var sign_ := TextureRect.new()
	sign_.texture = load("res://assets/ui/sign.png")
	sign_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sign_.custom_minimum_size = Vector2(465, 378)
	_place(sign_, Vector2(0, 1), Vector2(50 + m.x, 0))
	for i in 2: # the boards are drawn on the sign, these are their touch areas
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.position = Vector2(4, 4 + i * 128)
		b.size = Vector2(450, 122)
		sign_.add_child(b)
		b.button_down.connect(func(): Sfx.play("click"); sign_.modulate = Color(0.88, 0.88, 0.88))
		b.button_up.connect(func(): sign_.modulate = Color.WHITE)
		b.pressed.connect(_create_room if i == 0 else _join)
	var gear := UI.image_button("res://assets/ui/btn_gear.png", Vector2(84, 88))
	_place(gear, Vector2(1, 0), Vector2(-34 - m.z, 28))
	gear.pressed.connect(_settings)


func _create_room() -> void:
	if Net.host_room():
		Sfx.play("join")
		_lobby()


func _join() -> void:
	camp.show_view("home")
	_swap("join")
	_back(_leave_room)
	_code_text = ""
	var radio := UI.panel(UI.GOLD, Color(0.36, 0.17, 0.08), 26, 10, 5)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	radio.add_child(v)
	v.add_child(UI.label("JOIN BY CODE", 26, UI.INK, true))
	var lcd := UI.panel(Color(0.08, 0.30, 0.31), Color(0.35, 0.17, 0.09), 12, 0, 4)
	var lv := VBoxContainer.new()
	lcd.add_child(lv)
	lv.add_child(UI.label("ROOM CODE", 13, Color(0.62, 0.95, 0.85), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	lv.add_child(row)
	var cells: Array[Label] = []
	for i in 6:
		var l := UI.label("", 36, Color(0.72, 1.0, 0.90), true)
		l.custom_minimum_size = Vector2(50, 56)
		var s := UI.box(Color(0.05, 0.22, 0.24), Color(0.05, 0.22, 0.24), 6, 0, 0)
		s.shadow_size = 0
		l.add_theme_stylebox_override("normal", s)
		row.add_child(l)
		cells.append(l)
	v.add_child(lcd)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var show_code := func():
		for i in 6:
			cells[i].text = _code_text[i] if i < _code_text.length() else ("_" if i == _code_text.length() else "")
	for d in [1, 2, 3, 4, 5, 6, 7, 8, 9, 0]:
		var b := UI.button(str(d), "paper", 26, Vector2(72, 60))
		b.set_meta("sound", "key")
		b.pressed.connect(func():
			if _code_text.length() < 6:
				_code_text += str(d)
				show_code.call())
		grid.add_child(b)
	v.add_child(grid)
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 8)
	var del := UI.button("<", "red", 28, Vector2(72, 64))
	del.pressed.connect(func(): _code_text = _code_text.left(-1); show_code.call())
	last.add_child(del)
	var go := UI.button("JOIN ROOM", "teal", 24, Vector2(310, 64))
	go.pressed.connect(func():
		if _code_text.length() == 6:
			Net.join_room(_code_text)
		else:
			_status("Enter all six digits", true))
	last.add_child(go)
	v.add_child(last)
	var note := UI.label("Use the same Wi-Fi or hotspot as your friend.", 16, UI.INK)
	note.name = "Status"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(380, 44)
	v.add_child(note)
	_place(radio, Vector2(0, 0.5), Vector2(128 + UI.safe_margins(get_viewport()).x, 8))
	show_code.call()


func _status(t: String, bad: bool) -> void:
	var l := screen.find_child("Status", true, false) as Label if screen else null
	if l:
		l.text = t
		l.add_theme_color_override("font_color", Color(0.72, 0.12, 0.08) if bad else UI.INK)
	if bad:
		Sfx.play("wrong")


func _on_join_failed(reason: String) -> void:
	if where == "join":
		_status(reason, true)
	else:
		_notice("No room", reason, [["OK", "teal", _close_overlay]], _close_overlay)


func _leave_room() -> void:
	Net.leave()
	_close_level()
	_open_camp()
	_home()


func _lobby() -> void:
	_close_level()
	_open_camp()
	camp.show_view("lobby")
	_swap("lobby")
	_back(_leave_room)
	var m := UI.safe_margins(get_viewport())
	var sign_ := UI.panel(UI.WOOD, UI.WOOD_D, 16, 7, 5)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", -4)
	sv.add_child(UI.label("ROOM CODE", 16, UI.CREAM, true))
	var digits := UI.label(Net.code, 42, Color.WHITE, true)
	digits.add_theme_constant_override("outline_size", 8)
	digits.add_theme_color_override("font_outline_color", UI.WOOD_D)
	digits.custom_minimum_size = Vector2(260, 50)
	sv.add_child(digits)
	sign_.add_child(sv)
	_place(sign_, Vector2(0.5, 0), Vector2(0, 20))
	var count := UI.panel(UI.NAVY, Color(0.03, 0.13, 0.16), 14, 5, 4)
	var cl := UI.label("1 / 2", 26, UI.CREAM, true)
	cl.custom_minimum_size = Vector2(130, 44)
	count.add_child(cl)
	_place(count, Vector2(1, 0), Vector2(-34 - m.z, 30))
	var btns := {}
	var tags := {}
	for who: String in ["orange", "coral"]:
		var x := 0.27 if who == "orange" else 0.73
		var b := UI.button("SELECT", "gold", 24, Vector2(250, 70))
		_place(b, Vector2(x, 1), Vector2(0, -92))
		b.offset_left = -125
		b.offset_right = 125
		b.pressed.connect(func(): Net.toggle_claim(who))
		btns[who] = b
		var tag := UI.panel(Color(0.06, 0.22, 0.26, 0.94), Color(0.03, 0.12, 0.15), 10, 0, 3)
		var tv := UI.label(who.capitalize(), 22, UI.CREAM, true)
		tv.custom_minimum_size = Vector2(170, 34)
		tag.add_child(tv)
		screen.add_child(tag)
		tags[who] = tv
	var next := UI.button("CHALLENGES  >", "teal", 26, Vector2(360, 72))
	_place(next, Vector2(0.5, 1), Vector2(0, -14))
	next.pressed.connect(_challenges)
	var wait := UI.label("", 20, UI.CREAM)
	wait.add_theme_stylebox_override("normal", UI.box(Color(0.06, 0.22, 0.26, 0.92), Color(0.03, 0.12, 0.15), 12, 0, 3))
	wait.custom_minimum_size = Vector2(500, 52)
	_place(wait, Vector2(0.5, 1), Vector2(0, -24))
	var ai := UI.button("PLAY WITH AI", "teal", 24, Vector2(330, 70))
	_place(ai, Vector2(0.5, 1), Vector2(0, -92))
	ai.pressed.connect(func(): Net.set_ai(not Net.has_ai()))
	var before := {"orange": Net.lobby.claims.get("orange", 0), "coral": Net.lobby.claims.get("coral", 0)}
	_refresh = func():
		var mine := Net.my_character()
		cl.text = "%d / 2" % Net.lobby.peers
		for who: String in btns:
			var o: int = Net.lobby.claims.get(who, 0)
			if o != before[who]:
				before[who] = o
				if o != 0:
					camp.celebrate(who)
					Sfx.play("chime", 1.0 if who == "orange" else 1.12, -4.0)
			var b: Button = btns[who]
			b.disabled = o != 0 and o != Net.my_id() and o != Net.AI
			b.text = "DESELECT" if o == Net.my_id() else ("CLAIMED" if o != 0 and o != Net.AI else ("SWITCH" if mine != "" else "SELECT"))
			(tags[who] as Label).text = who.capitalize() + (" · YOU" if o == Net.my_id() else (" · AI" if o == Net.AI else (" · FRIEND" if o != 0 else "")))
		var ready_ := Net.both_claimed()
		next.visible = ready_ and Net.is_host()
		wait.visible = not next.visible
		ai.visible = Net.is_host() and multiplayer.get_peers().is_empty()
		ai.text = "WAIT FOR FRIEND" if Net.has_ai() else "PLAY WITH AI"
		if not Net.friend_present():
			wait.text = "Share the code with a friend, or play with AI" if Net.online else "Friends can't join here right now, but AI can"
		elif mine == "":
			wait.text = "Pick your explorer"
		elif not ready_:
			wait.text = "Waiting for your friend to choose"
		else:
			wait.text = "Your friend is picking a challenge"
	screen.set_meta("tags", tags)
	_refresh.call()


func _process(_delta: float) -> void:
	if where == "lobby" and screen and screen.has_meta("tags") and camp:
		var tags: Dictionary = screen.get_meta("tags")
		for who: String in tags:
			var panel: Control = (tags[who] as Label).get_parent()
			var p := camp.cam.unproject_position((camp.avatars[who] as Avatar).global_position + Vector3(0, 1.98, 0))
			panel.reset_size()
			panel.position = p - Vector2(panel.size.x * 0.5, panel.size.y)


func _challenges() -> void:
	camp.show_view("lobby")
	_swap("challenges")
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.10, 0.12, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dim)
	var book := ChallengeBook.new(WORLDS, _pick)
	screen.add_child(book)
	_back(_lobby)
	book.chosen.connect(func(id: String):
		_pick = book.pick
		Net.choose_world(id))
	UI.pop(book)


func _ready_screen() -> void:
	camp.show_view("lobby")
	_swap("ready")
	_back(func():
		if Net.is_host():
			Net.choose_world("")
		else:
			Net.set_ready(false)
			Net.toggle_claim(Net.my_character()))
	var world: Dictionary = WORLDS[0]
	for w: Dictionary in WORLDS:
		if w.id == Net.lobby.world:
			world = w
	var tag := UI.panel(UI.WOOD, UI.WOOD_D, 14, 6, 5)
	var tl := UI.label(world.name.to_upper(), 30, UI.CREAM, true)
	tl.custom_minimum_size = Vector2(420, 50)
	tag.add_child(tl)
	_place(tag, Vector2(0.5, 0), Vector2(0, 26))
	var wood := UI.panel(UI.WOOD, UI.WOOD_D, 18, 8, 5)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	wood.add_child(v)
	var paper := UI.panel(UI.PAPER, Color(0.45, 0.24, 0.14), 10, 0, 3)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	paper.add_child(h)
	var states := {}
	for who: String in ["orange", "coral"]:
		var l := UI.label("", 22, UI.INK)
		l.custom_minimum_size = Vector2(260, 60)
		h.add_child(l)
		states[who] = l
	v.add_child(paper)
	var rb := UI.button("I'M READY", "teal", 26, Vector2(520, 70))
	v.add_child(rb)
	var sb := UI.button("START CHALLENGE", "gold", 26, Vector2(520, 70))
	v.add_child(sb)
	_place(wood, Vector2(0.5, 1), Vector2(0, -22))
	rb.pressed.connect(func(): Net.set_ready(not Net.lobby.ready.get(Net.my_id(), false)))
	sb.pressed.connect(func(): Net.start_game(int(get_meta("seed", -1))))
	_refresh = func():
		for who: String in states:
			var o: int = Net.lobby.claims.get(who, 0)
			var ok: bool = Net.lobby.ready.get(o, false)
			var l: Label = states[who]
			l.text = "%s\n%s · %s" % [who.capitalize(), "You" if o == Net.my_id() else ("AI" if o == Net.AI else "Friend"), "Ready" if ok else "Not ready"]
			l.add_theme_color_override("font_color", Color(0.02, 0.45, 0.35) if ok else UI.INK)
		rb.text = "NOT READY" if Net.lobby.ready.get(Net.my_id(), false) else "I'M READY"
		sb.visible = Net.is_host()
		sb.disabled = not Net.can_start()
	_refresh.call()


func _lobby_changed() -> void:
	if Net.in_game:
		return
	if Net.lobby.world != "" and Net.both_claimed():
		if where in ["lobby", "challenges"]:
			_ready_screen()
	elif where == "ready":
		_lobby()
	elif where == "challenges" and not Net.both_claimed():
		_lobby()
	if _refresh.is_valid():
		_refresh.call()


# --- Overlays -------------------------------------------------------------------------

func _open_overlay() -> Control:
	_close_overlay()
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.09, 0.12, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	ui.add_child(overlay)
	Sfx.play("open")
	return overlay


func _close_overlay() -> void:
	_out = Callable()
	if overlay:
		overlay.queue_free()
		overlay = null
		Sfx.play("close")


## A window with buttons; with `close` it also has a cross.
func _notice(title: String, text: String, buttons: Array, close := Callable()) -> void:
	var o := _open_overlay()
	_out = close
	var b := UI.board(title.to_upper(), 520, close)
	var v: VBoxContainer = b[1]
	if text != "":
		var l := UI.label(text, 21)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(420, 40)
		v.add_child(l)
	for x: Array in buttons:
		var bt := UI.button(x[0], x[1], 23, Vector2(410, 66))
		bt.pressed.connect(x[2])
		v.add_child(bt)
	_place(b[0], Vector2(0.5, 0.5), Vector2.ZERO, o)
	UI.pop(b[0])


## back: where it leads to when it is closed, nothing for the picture behind it
func _settings(back := Callable()) -> void:
	var leave := back if back.is_valid() else _close_overlay
	var o := _open_overlay()
	_out = leave
	var b := UI.board("SETTINGS", 580, leave)
	var v: VBoxContainer = b[1]
	for item: Array in [["Music", "music"], ["Sound effects", "sfx"]]:
		var row := HBoxContainer.new()
		var l := UI.label(item[0], 22)
		l.custom_minimum_size = Vector2(190, 48)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(l)
		var blocks: Array[Button] = []
		var paint := func():
			for i in blocks.size():
				var on: bool = Settings.get(item[1]) > (i + 0.5) / 8.0
				var s := UI.box(UI.TEAL if on else Color(0.72, 0.55, 0.38), Color(0.36, 0.20, 0.12), 5, 0, 2)
				s.shadow_size = 0
				for st in ["normal", "hover", "pressed"]:
					blocks[i].add_theme_stylebox_override(st, s)
		for i in 8:
			var c := Button.new()
			c.custom_minimum_size = Vector2(34, 44)
			c.focus_mode = Control.FOCUS_NONE
			c.pressed.connect(func():
				var val := (i + 1) / 8.0
				Settings.set(item[1], 0.0 if i == 0 and Settings.get(item[1]) <= 0.13 and Settings.get(item[1]) > 0.0 else val)
				Settings.save()
				paint.call()
				Sfx.play("click"))
			row.add_child(c)
			blocks.append(c)
		paint.call()
		v.add_child(row)
	v.add_theme_constant_override("separation", 6)
	for item: Array in [["Vibration", "vibration"], ["Left-handed controls", "left_handed"], ["Task always on the screen", "task_open"], ["Signs open by themselves", "signs"], ["Speech bubbles of the AI", "bubbles"]]:
		var row := HBoxContainer.new()
		var l := UI.label(item[0], 22)
		l.custom_minimum_size = Vector2(330, 56)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(l)
		var t := UI.button("ON" if Settings.get(item[1]) else "OFF", "teal" if Settings.get(item[1]) else "paper", 20, Vector2(120, 54))
		t.pressed.connect(func():
			Settings.set(item[1], not Settings.get(item[1]))
			Settings.save()
			_settings(back))
		row.add_child(t)
		v.add_child(row)
	var d := UI.button("DONE", "gold", 24, Vector2(300, 64))
	d.pressed.connect(leave)
	v.add_child(d)
	_place(b[0], Vector2(0.5, 0.5), Vector2.ZERO, o)


# --- Playing ------------------------------------------------------------------------------

func _on_launch(world: String, seed_value: int) -> void:
	Net.be_patient(true) # both phones are silent now until their level stands
	print("LOADS ", world)
	_last_seed = seed_value
	Sfx.play("whoosh")
	_close_overlay()
	get_tree().paused = false
	_fade.color.a = 1.0
	_refresh = Callable() # it belongs to the screen that goes away here
	if screen:
		screen.queue_free()
		screen = null
	if camp:
		camp.queue_free()
		camp = null
	if level:
		remove_child(level)
		level.queue_free()
	if hud:
		hud.queue_free()
	where = "level"
	level = _make_level(world)
	_last_world = world
	level.world_seed = seed_value
	level.ai = Net.character_of(Net.AI) if Net.has_ai() else ""
	level.process_mode = PROCESS_MODE_PAUSABLE
	add_child(level)
	level.finished.connect(_results)
	hud = Hud.new(level)
	ui.add_child(hud)
	ui.move_child(hud, 0)
	hud.controls.pause_pressed.connect(_ask_pause)
	hud.controls.ask_pressed.connect(hud.toggle_ask)
	Sfx.place(world)
	_fade.create_tween().tween_property(_fade, "color:a", 0.0, 0.6)
	print("LAUNCH ", world, " seed ", seed_value)


func _make_level(world: String) -> Level:
	match world:
		"switchworks": return Switchworks.new()
		"lighthouse": return Lighthouse.new()
		"floodworks": return Floodworks.new()
		"skyrail": return Skyrail.new()
		"grove": return Grove.new()
		"mine": return Mine.new()
		"observatory": return Observatory.new()
		"cliff": return Cliff.new()
		"falls": return Falls.new()
		"clockwork": return Clockwork.new()
		"tree": return ElderTree.new()
		"giant": return Giant.new()
	return Creek.new()


func _close_level() -> void:
	get_tree().paused = false
	if hud:
		hud.queue_free()
		hud = null
	if level:
		remove_child(level)
		level.queue_free()
		level = null


func _ask_pause() -> void:
	if level and not level.done and overlay == null:
		_set_pause.rpc(true)


@rpc("any_peer", "call_local", "reliable")
func _set_pause(on: bool) -> void:
	if level == null:
		return
	if on:
		hud.controls.release_all()
		_pause_window()
		get_tree().paused = true
	else:
		get_tree().paused = false
		_close_overlay()


func _pause_window() -> void:
	var on := func(): _set_pause.rpc(false)
	_notice("Paused", "Both explorers are paused" if level.ai == "" else "The game is paused", [["RESUME", "teal", on], ["RESTART STAGE", "gold", func(): _set_pause.rpc(false); level.restart_stage()], ["SETTINGS", "paper", func(): _settings(_pause_window)], ["RETURN TO CAMP", "paper", func(): _to_camp.rpc()]], on)


@rpc("any_peer", "call_local", "reliable")
func _to_camp() -> void:
	_close_level()
	Net.end_game()
	_lobby()


func _results(seconds: float) -> void:
	hud.hide_all()
	var b := UI.board("CHALLENGE COMPLETE", 520)
	var v: VBoxContainer = b[1]
	v.add_child(UI.label(level.title(), 32, UI.INK, true))
	var ticks := HBoxContainer.new()
	ticks.alignment = BoxContainer.ALIGNMENT_CENTER
	ticks.add_theme_constant_override("separation", 14)
	for i in 3:
		var p := UI.panel(Color(0.12, 0.72, 0.52), Color(0.04, 0.30, 0.26), 10, 5, 4)
		var l := UI.label(str(i + 1), 28, UI.CREAM, true)
		l.custom_minimum_size = Vector2(34, 38)
		p.add_child(l)
		ticks.add_child(p)
	v.add_child(ticks)
	v.add_child(UI.label("All 3 stages complete", 21))
	v.add_child(UI.label("%02d:%02d" % [int(seconds) / 60, int(seconds) % 60], 34, UI.NAVY, true))
	if not Net.both_claimed():
		v.add_child(UI.label("Your friend has left", 21))
	elif Net.is_host():
		var again := UI.button("PLAY AGAIN", "gold", 24, Vector2(400, 66))
		again.pressed.connect(func():
			_replay.rpc(randi() % 100000))
		v.add_child(again)
	var c := UI.button("BACK TO CAMP", "teal", 24, Vector2(400, 66))
	c.pressed.connect(func(): _to_camp.rpc())
	v.add_child(c)
	_close_overlay()
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(overlay)
	_place(b[0], Vector2(0, 0.5), Vector2(60 + UI.safe_margins(get_viewport()).x, 0), overlay)
	UI.pop(b[0])


@rpc("authority", "call_local", "reliable")
func _replay(seed_value: int) -> void:
	Net._launch_data = {"world": _last_world, "seed": seed_value} # a friend who drops out now has to come back to this one
	_on_launch(_last_world, seed_value)


# --- Friend comes and goes -----------------------------------------------------------------

func _on_friend() -> void:
	Sfx.play("join")
	if level and Net.in_game:
		if level.ai != "":
			level.set_ai("")
			hud.say("Your friend takes over from the AI")
		level.started = false # clock and fight wait until the friend's phone has built the level, see Level._begin
		get_tree().paused = false
		if level.done:
			_results(level.clock) # with the buttons for a new game
		else:
			_close_overlay()


func _on_friend_lost(can_rejoin: bool) -> void:
	if level and level.done: # all is won: the result stays, and nobody can come back into this game
		Net.end_game()
		if overlay:
			_results(level.clock)
	elif level:
		if can_rejoin:
			hud.controls.release_all() # fingers that are lifted during the pause would never be noticed
			level.friend_gone()
			_notice("Friend lost", "They can rejoin with code %s. The room stays open for %d seconds." % [Net.code, int(Net.REJOIN_GRACE)], [["GO ON WITH AI", "teal", _ai_steps_in], ["RETURN TO CAMP", "paper", func(): _to_camp()]])
			get_tree().paused = true
		else:
			_to_camp()


func _ai_steps_in() -> void:
	var who := level.other(level.active)
	Net.lobby.claims[who] = Net.AI
	Net.lobby.ai = true
	Net.lobby.peers = 2
	Net._grace_left = 0.0
	level.set_ai(who)
	get_tree().paused = false
	_close_overlay()


func _on_room_closed(reason: String) -> void:
	_close_level()
	_open_camp()
	_home()
	_notice("Room closed", reason, [["OK", "teal", _close_overlay]], _close_overlay)


# --- Dev and automated checks ------------------------------------------------------------------

func _dev_flags() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		return
	var shots := a[a.find("--shots") + 1] if a.has("--shots") else ""
	if a.has("--seed"):
		set_meta("seed", int(a[a.find("--seed") + 1]))
	if a.has("--world"):
		set_meta("world", a[a.find("--world") + 1])
	if a.has("--port"):
		Net.game_port = int(a[a.find("--port") + 1])
		Net.probe_port = Net.game_port + 1
	if a.has("--fast"):
		Engine.time_scale = 5.0
		Engine.max_physics_steps_per_frame = 32
	if a.has("--watch"): # prints what this phone sees, for the rejoin checks
		var tag := a[a.find("--watch") + 1]
		var tm := Timer.new()
		tm.process_mode = PROCESS_MODE_ALWAYS
		tm.wait_time = 0.5
		tm.ignore_time_scale = true
		tm.autostart = true
		add_child(tm)
		tm.timeout.connect(func():
			if a.has("--stall") and level and level.clock > 4.0 and not has_meta("stalled"): # as if the phone was put away for a moment
				set_meta("stalled", true)
				OS.delay_msec(int(a[a.find("--stall") + 1]))
			var st := "no level"
			if level:
				st = "at=%.2f " % Time.get_unix_time_from_system() + "stage=%d clock=%.2f paused=%s orange=%s coral=%s ai=%s bridge=%s" % [level.stage, level.clock, get_tree().paused, level.players.orange.global_position.snappedf(0.1), level.players.coral.global_position.snappedf(0.1), level.ai, level.parts.bridge.state if level is Creek else {}]
				if level.parts.has("boss") and level.parts.boss is Boss: # the same boss at the same place on both phones
					var b: Boss = level.parts.boss
					st += " boss=%s hp=%d fails=%d x=%.1f z=%.1f pose=%s door=%s rail=%s hearts=%s" % [b.state.mode, b.state.hp, b.state.fails, b.spot.x, b.spot.z, b.pose(), level.parts.gate_boss.state.open if level.parts.has("gate_boss") else "-", level.parts.boss_fence.state.up if level.parts.has("boss_fence") else "-", level.hearts]
				if level is Cliff:
					var st_: Array = level.cliffs.map(func(w): return [w.state.round, w.state.s])
					st += " tools=%s,%s walls=%s hearts=%s hanging=%s" % [level.players.orange.gear, level.players.coral.gear, st_, level.hearts, level.players.values().any(func(p): return p.cling != null)]
				if level is Ascent and not level.free_aim(): # the same on both phones, whoever comes and goes
					var w: Crag = level.parts["wall_a" if level.stage == 0 else "wall_b"]
					st += " tools=%s,%s wall=%d:%s on=%s hanging=%s" % [level.players.orange.gear, level.players.coral.gear, w.state.round, w.state.s, w.state.on, level.players.orange.mount == w and level.players.coral.mount == w]
			print("WATCH ", tag, " peers=", Net.lobby.peers, " me=", Net.my_character(), " ", st))
	if a.has("--buttons"): # prints every second which buttons this phone shows in a window
		var tag := a[a.find("--buttons") + 1]
		var t := Timer.new()
		t.wait_time = 1.0
		t.autostart = true
		t.process_mode = Node.PROCESS_MODE_ALWAYS
		t.timeout.connect(func():
			print("BUTTONS %s peers=%d %s" % [tag, Net.lobby.peers, overlay.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion()).map(func(b): return b.text) if overlay else []]))
		add_child(t)
	if a.has("--ai-game"): # --ai-game orange|coral [--ai-test]: a game with the companion
		await get_tree().create_timer(0.3).timeout
		_create_room()
		Net.set_ai(true)
		Net.toggle_claim(a[a.find("--ai-game") + 1])
		Net.choose_world(str(get_meta("world", "creek")))
		Net.set_ready(true)
		Net.start_game(int(get_meta("seed", 7)))
		print("ROOM ", Net.code)
		if a.has("--at-boss"): # straight to the summit of Eagle Cliff, for videos of the last fight
			await get_tree().process_frame
			level.skip_to_boss()
		if a.has("--ai-back"): # the AI steps in as soon as the friend is gone
			Net.friend_lost.connect(func(_r: bool): _ai_steps_in.call_deferred())
		if a.has("--ai-end"): # all is won at once, the result is shown
			await get_tree().create_timer(2.0).timeout
			level._finish.rpc(level.clock)
		if a.has("--ai-camp"): # back to camp and into a second game
			await get_tree().create_timer(4.0).timeout
			_to_camp.rpc()
			await get_tree().create_timer(1.0).timeout
			print("AI-CAMP lobby=", where, " ai=", Net.has_ai(), " claims=", Net.lobby.claims)
			Net.choose_world("skyrail")
			Net.set_ready(true)
			Net.start_game(3)
			await get_tree().create_timer(4.0).timeout
			print("AI-CAMP second level ", level.title(), " companion=", level.companion != null, " ready=", level.companion._ready_to_walk)
			get_tree().quit()
		if a.has("--ai-test"): # the test bot plays the person and gives the orders
			level.set_meta("bot", true)
			level.finished.connect(func(_s: float):
				print("AI-GAME %s me=%s ok clock=%.1f" % [level.title(), level.active, level.clock])
				if a.has("--at-boss"): # the video still shows the result
					await get_tree().create_timer(3.0).timeout
				get_tree().quit())
			var bot := Autoplay.new()
			bot.level = level
			bot.who = level.active
			level.add_child(bot)
	if a.has("--peek"): # --ai-game who --peek x z file [book|ask]
		var i := a.find("--peek")
		await get_tree().create_timer(0.8).timeout
		level.me().teleport(Vector3(float(a[i + 1]), 1.05, float(a[i + 2])))
		await get_tree().create_timer(1.6).timeout
		if a.has("--book"):
			hud._book_open = true
			await get_tree().create_timer(0.5).timeout
		if a.has("--clean"): # picture for the challenge book
			hud.visible = false
			await get_tree().create_timer(1.4).timeout
		if a.has("--ask"):
			hud.toggle_ask()
			await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png(a[i + 3])
		get_tree().quit()
	if a.has("--lobby-shot"):
		_create_room()
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png(shots + "/lobby_alone.png")
		Net.toggle_claim("coral")
		Net.set_ai(true)
		await get_tree().create_timer(1.6).timeout
		get_viewport().get_texture().get_image().save_png(shots + "/lobby_ai.png")
		get_tree().quit()
	if a.has("--book-shot"): # the challenge menu: first look, growing, chosen, next view, and the picture of a boss
		_create_room()
		await get_tree().create_timer(0.8).timeout
		_challenges()
		var book: ChallengeBook = screen.find_children("*", "ChallengeBook", true, false)[0]
		for step: Array in [["1", 1.2, func(): book.choose(4)], ["2", 0.12, Callable()], ["3", 0.9, func(): book.look(1)], ["4", 0.9, func(): book.choose(11)], ["5", 1.0, func(): book.choose(4)], ["6", 0.9, func(): book.look(-1)], ["7", 1.0, Callable()]]:
			await get_tree().create_timer(step[1]).timeout
			get_viewport().get_texture().get_image().save_png("%s/book_%s.png" % [shots, step[0]])
			if (step[2] as Callable).is_valid():
				step[2].call()
		get_tree().quit()
	if a.has("--menu-shot"):
		for n: String in ["home", "join"]:
			if n == "join":
				_join()
			await get_tree().create_timer(1.6).timeout
			get_viewport().get_texture().get_image().save_png("%s/menu_%s.png" % [shots, n])
		get_tree().quit()
	if a.has("--rejoin"):
		Net.join_room(a[a.find("--rejoin") + 1])
		if a.has("--bot"): # and plays on
			while level == null or not level.started:
				await get_tree().process_frame
			level.set_meta("bot", true)
			level.finished.connect(func(_s: float):
				print("RESULT rejoined ok stage=", level.stage, " clock=", snappedf(level.clock, 0.1))
				get_tree().quit())
			var back := Autoplay.new()
			back.level = level
			back.who = Net.my_character()
			level.add_child(back)
	for role: String in ["--auto-host", "--auto-guest"]:
		if a.has(role):
			_autotest(role == "--auto-host", a[a.find(role) + 1], shots)


## Drives the real screens and the level with a bot, over a real connection.
func _autotest(host: bool, path: String, shots: String) -> void:
	var tag := "host" if host else "guest"
	var snap := func(n: String):
		if shots != "":
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [shots, tag, n])
	var nap := func(s: float): await get_tree().create_timer(s, true, false, true).timeout
	var over := {}
	var give_up := func(_x = null):
		if over.is_empty() and not (level and level.done): # in the lobby as well
			print("RESULT ", tag, " FAILED: the other side left")
			get_tree().quit(4)
	if not OS.get_cmdline_user_args().has("--stay"):
		Net.friend_lost.connect(give_up)
	Net.room_closed.connect(give_up)
	await nap.call(0.6)
	if host:
		_create_room()
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(Net.code)
		f.close()
	else:
		_join()
		_code_text = path if path.length() == 6 and path.is_valid_int() else FileAccess.get_file_as_string(path)
		Net.join_room(_code_text)
	while not Net.friend_present():
		await nap.call(0.1)
	Net.toggle_claim("orange" if host else "coral")
	while not Net.both_claimed():
		await nap.call(0.1)
	await nap.call(0.9)
	snap.call("lobby")
	if host:
		_challenges()
		await nap.call(0.5)
		snap.call("challenges")
		Net.choose_world(str(get_meta("world", "creek")))
	while Net.lobby.world == "":
		await nap.call(0.1)
	Net.set_ready(true)
	await nap.call(0.5)
	snap.call("ready")
	if host:
		while not Net.can_start():
			await nap.call(0.1)
		Net.start_game(int(get_meta("seed", -1)))
	while level == null:
		await get_tree().process_frame
	if OS.get_cmdline_user_args().has("--camp-again"):
		await _camp_again(host, tag, nap)
		return
	if OS.get_cmdline_user_args().has("--replays"):
		await _replays(host, tag, nap)
		return
	level.set_meta("bot", true)
	var bot := Autoplay.new()
	bot.level = level
	bot.who = Net.my_character()
	bot.shot.connect(func(n: String): snap.call(n))
	level.finished.connect(func(_s: float):
		over.won = true
		await nap.call(0.7)
		snap.call("results")
		print("RESULT ", tag, " ok stage=", level.stage, " clock=", snappedf(level.clock, 0.1))
		await nap.call(0.5)
		get_tree().quit(0))
	level.add_child(bot)


## PLAY AGAIN many times while both stand in the last stage: does everybody start at the beginning?
func _replays(host: bool, tag: String, nap: Callable) -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[a.find("--replays") + 1])
	var wrong := 0
	for i in n + 1:
		while level == null or not level.started:
			await get_tree().process_frame
		await nap.call(0.15)
		for who: String in level.players:
			var at: Vector3 = level.players[who].global_position
			if at.distance_to(level.spawn(0, who)) > 4.0:
				wrong += 1
				print("REPLAY %s, start %d: %s stands at %s" % [tag, i, who, at.snappedf(0.1)])
		var now := level.get_instance_id()
		await nap.call(6.0 if a.has("--calm") else 0.5) # or long enough for the quick limit, see Net.be_patient
		level.me().teleport(level.spawn(2, level.active))
		level.me().move = Vector2(1, 0) if i % 2 else Vector2(-1, 0)
		await nap.call(0.5 + 0.013 * i)
		if host and i < n:
			_replay.rpc(100 + i)
		while i < n and (level == null or level.get_instance_id() == now):
			await get_tree().process_frame
	print("REPLAYS %s: %d of %d starts wrong" % [tag, wrong, n])
	await nap.call(0.8)
	get_tree().quit()


## Return to camp from a level, check the lobby still works, then start again.
func _camp_again(host: bool, tag: String, nap: Callable) -> void:
	while not level.started:
		await nap.call(0.1)
	await nap.call(0.6)
	if host:
		_to_camp.rpc()
	while level != null:
		await nap.call(0.05)
	await nap.call(0.8)
	var back := where == "lobby" and Net.both_claimed() and not Net.in_game
	if host:
		await nap.call(1.0) # let the guest look at its lobby before moving on
		Net.choose_world(str(get_meta("world", "creek")))
	while Net.lobby.world == "":
		await nap.call(0.1)
	Net.set_ready(true)
	if host:
		while not Net.can_start():
			await nap.call(0.1)
		Net.start_game()
	while level == null or not level.started:
		await nap.call(0.1)
	await nap.call(0.8)
	print("CAMP ", tag, " back_in_lobby=", back, " second_level_running=", level.started and level.clock > 0.0)
	level.done = true
	await nap.call(1.0) # so both sides print before either one leaves
	get_tree().quit()
