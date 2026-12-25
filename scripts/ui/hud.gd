class_name Hud
extends Control
## Everything that is written on the screen while you play: the task, short messages,
## what the AI says, signs and the notebook. Each of them has a cross and goes away when
## you tap it, and what you have closed stays closed until you ask for it:
##  - the task folds into the compass; a gold dot on the compass says that there is a new one
##  - a sign you have closed opens again with READ on the hand button
##  - a sentence of the AI you have tapped away is not said again in this challenge

const DARK := Color(0.13, 0.36, 0.41)

var level: Level
var controls: TouchControls
var _title: Label
var _goal: Label
var _pips: Array[Panel] = []
var _toast: Label
var _toast_left := 0.0
var _card: Control
var _sheet: Control ## the part of the task card that folds away
var _compass: TextureRect
var _open := 1.0 ## how far it is unfolded
var _news := false ## a task you have not seen yet, while the card is folded
var _hop := 0.0
var _note: NoteCard
var _book_open := false
var _book_tip: Label
var _front: Control ## crosses and dots, over everything else
var _shut := {} ## signs that were closed by hand
var _reading := "" ## a sign that was opened with READ
var _menu: VBoxContainer
var _bubble := ""
var _bubble_left := 0.0
var _bubble_at := Rect2()
var _hushed := {} ## sentences that were tapped away
var _hp := 3 ## of the boss, to see when it loses one
var _hp_hop := 0.0
var _asked := -99.0 ## until when a sentence of the AI is an answer to you: those are always shown


func _init(l: Level) -> void:
	level = l


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var m := UI.safe_margins(get_viewport())
	controls = TouchControls.new()
	controls.level = level
	controls.zones = zones
	add_child(controls)
	_card = Control.new()
	_card.position = Vector2(m.x + 34, 30)
	_card.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_card)
	_sheet = Control.new()
	_sheet.mouse_filter = MOUSE_FILTER_IGNORE
	_card.add_child(_sheet)
	var bg := UI.panel(Color(0.06, 0.20, 0.24, 0.92), Color(0.27, 0.14, 0.11), 14, 0, 3)
	bg.position = Vector2(34, 4)
	bg.custom_minimum_size = Vector2(478, 86)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	_sheet.add_child(bg)
	_title = UI.label(level.title().to_upper(), 15, Color(1.0, 0.86, 0.45), true)
	_title.position = Vector2(108, 14)
	_sheet.add_child(_title)
	_goal = UI.label("", 23, UI.CREAM)
	_goal.position = Vector2(108, 38)
	_goal.size = Vector2(346, 42)
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_goal.clip_text = true
	_sheet.add_child(_goal)
	_compass = TextureRect.new()
	_compass.texture = load("res://assets/ui/compass.png")
	_compass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_compass.size = Vector2(92, 94)
	_compass.pivot_offset = Vector2(46, 47)
	_card.add_child(_compass)
	for i in Level.STAGES:
		var p := Panel.new()
		p.size = Vector2(20, 12)
		p.position = Vector2(376 + i * 26, 19)
		p.mouse_filter = MOUSE_FILTER_IGNORE
		_sheet.add_child(p)
		_pips.append(p)
	_note = NoteCard.new()
	add_child(_note)
	_book_tip = UI.label("Tap here for your notes and a hint", 15, UI.CREAM)
	var tip := UI.box(Color(0.06, 0.20, 0.24, 0.86), Color(0.27, 0.14, 0.11), 8, 0, 2)
	tip.content_margin_top = 3
	tip.content_margin_bottom = 3
	tip.content_margin_right = 38
	_book_tip.add_theme_stylebox_override("normal", tip)
	_book_tip.position = Vector2(100, 94)
	_book_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT # in the middle the text would slip under the cross
	_card.add_child(_book_tip)
	controls.book_pressed.connect(toggle_book)
	controls.close_pressed.connect(close_top)
	_toast = UI.label("", 24, UI.CREAM)
	var box := UI.box(Color(0.10, 0.26, 0.30, 0.95), Color(0.27, 0.14, 0.11), 14, 0, 3)
	box.content_margin_right = 52
	_toast.add_theme_stylebox_override("normal", box)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_toast.modulate.a = 0.0
	add_child(_toast)
	_front = Control.new()
	_front.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_front.mouse_filter = MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	_open = 1.0 if Settings.task_open else 0.0
	level.objective_changed.connect(_refresh)
	level.stage_changed.connect(_on_stage)
	level.toast.connect(say)
	level.spoke.connect(_on_spoke)
	level.read_sign.connect(func(id: String):
		_reading = id
		_book_open = false
		Sfx.play("open"))
	level.pinged.connect(func(who: String, _p: Vector3):
		if who == level.active: # with the AI this is an order
			_asked = maxf(_asked, level.clock + 2.5)
		else:
			say("%s is pointing at something" % who.capitalize()))
	_refresh()
	_news = false


# --- Closing and opening ---------------------------------------------------------------------

## What a finger can close or open now: [place, what happens, at once or only on a short
## tap]. The first one under the finger counts.
func zones() -> Array:
	if not is_instance_valid(level) or level.done or not controls.visible:
		return []
	var z := []
	if _toast_left > 0.0: # it lies on top of the notebook
		z.append([_toast.get_rect().grow(8), close_toast, false])
	if _note.shown() and _menu == null:
		if _note.pin.size.x > 0.0:
			z.append([_note.pin.grow(8), pin_task, true])
		z.append([_around(_note.cross, 40.0), close_note, true])
		z.append([_note.place, close_note, false])
	if _bubble_at.size.x > 0.0:
		z.append([_bubble_at.grow(8), close_bubble, false])
	var c := _card.position
	if Settings.task_open:
		if _book_tip.visible:
			var r := Rect2(c + _book_tip.position, _book_tip.size)
			z.append([Rect2(r.end.x - 46, r.position.y, 62, r.size.y + 16), close_tip, true])
			z.append([Rect2(r.position, r.size + Vector2(-46, 10)), toggle_book, true])
		z.append([Rect2(c + Vector2(450, -8), Vector2(82, 104)), fold, true])
		z.append([Rect2(c + Vector2(-4, -6), Vector2(454, 102)), toggle_book, true])
	else:
		z.append([Rect2(c + Vector2(-8, -8), Vector2(108, 110)), toggle_book, true])
	if _menu: # anywhere beside it
		z.append([Rect2(Vector2.ZERO, size), toggle_ask, false])
	return z


func _around(c: Vector2, r: float) -> Rect2: return Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)


func toggle_book() -> void:
	_book_open = not _book_open
	_reading = ""
	_news = false
	if not Settings.tip_seen:
		Settings.tip_seen = true
		Settings.save()
	Sfx.play("open" if _book_open else "close")


## The notebook, or the sign you stand at. A closed sign stays closed.
func close_note() -> void:
	if _book_open:
		_book_open = false
	else:
		var b := level.board_near()
		if b:
			_shut[b.id] = hash(_says(b))
		_reading = ""
	Sfx.play("close")


func close_toast() -> void:
	_toast_left = 0.0
	_toast.modulate.a = 0.0
	Sfx.play("close")


func close_bubble() -> void:
	_hushed[_bubble] = true
	_bubble_left = 0.0
	_bubble_at = Rect2()
	Sfx.play("close")


func close_tip() -> void:
	Settings.tip_seen = true
	Settings.save()
	Sfx.play("close")


## The task goes into the compass, and stays there in the next challenges too.
func fold() -> void:
	Settings.task_open = false
	Settings.tip_seen = true
	Settings.save()
	_news = false
	say("Your task is in the compass now")
	Sfx.play("close")


func pin_task() -> void:
	Settings.task_open = true
	Settings.save()
	_book_open = false
	Sfx.play("open")


## Key X: whatever lies on top.
func close_top() -> void:
	if _menu:
		toggle_ask()
	elif _note.shown():
		close_note()
	elif _toast_left > 0.0:
		close_toast()
	elif _bubble_at.size.x > 0.0:
		close_bubble()
	elif Settings.task_open:
		fold()


## Menu of things the companion can do right now.
func toggle_ask() -> void:
	if _menu:
		_menu.queue_free()
		_menu = null
		controls.blocked = Rect2()
		return
	if level.companion == null:
		return
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 5)
	var opts := level.companion.options()
	var small := opts.size() > 6
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var t := UI.label("Ask %s" % level.ai.capitalize(), 18, UI.CREAM, true)
	var tb := UI.box(Color(0.06, 0.20, 0.24, 0.92), Props.who_color(level.ai), 10, 0, 3)
	tb.content_margin_top = 4
	tb.content_margin_bottom = 4
	t.add_theme_stylebox_override("normal", tb)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var x := UI.button("X", "red", 18, Vector2(50, 42 if small else 46))
	x.pressed.connect(toggle_ask)
	top.add_child(x)
	_menu.add_child(top)
	for o: Array in opts:
		var b := UI.button(o[0], o[2] if o.size() > 2 else "paper", 15 if small else 17, Vector2(286, 42 if small else 50))
		b.pressed.connect(func():
			toggle_ask()
			_asked = level.clock + 12.0 # it may have to think
			if level.companion:
				level.companion.take(o[1]))
		_menu.add_child(b)
	add_child(_menu)
	_menu.reset_size()
	var m := UI.safe_margins(get_viewport())
	var at := Vector2(size.x - m.z - 142.0 - _menu.size.x, clampf(300.0 - _menu.size.y * 0.5, 26.0, maxf(26.0, size.y - _menu.size.y - 14.0)))
	_menu.position = at
	controls.blocked = Rect2(at - Vector2(8, 8), _menu.size + Vector2(16, 16))


func _on_spoke(who: String, text: String) -> void:
	if text.contains("notebook") and not _book_open: # nothing is lost: the compass says that something is new
		_news = true
	var asked := level.clock < _asked
	if _hushed.has(text) and not asked:
		return
	if not Settings.bubbles:
		if asked:
			say(text)
			_toast_left = 3.2 + text.length() * 0.035
		return
	_bubble = text
	_bubble_left = 3.2 + text.length() * 0.035
	Sfx.play("talk", 1.15 if who == "coral" else 0.92)


func say(t: String) -> void:
	_toast.text = t
	_toast.reset_size()
	_toast.position = Vector2((size.x - _toast.size.x) * 0.5, 142)
	_toast_left = 2.4
	_toast.modulate.a = 1.0


func hide_all() -> void:
	controls.visible = false
	_card.visible = false
	_note.visible = false
	_toast.visible = false
	_front.visible = false
	if _menu:
		toggle_ask()


func _on_stage(n: int) -> void:
	if n > 0:
		say("Stage %d complete!" % n)
		Sfx.jingle("stage", 2.6)
	_refresh()


func _refresh() -> void:
	var t := level.objective(level.active)
	if t != _goal.text:
		_goal.text = t
		var size_px := 23
		while size_px > 14 and UI.body_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > 342:
			size_px -= 1
		_goal.add_theme_font_size_override("font_size", size_px)
		_goal.modulate = Color(1.0, 0.85, 0.4)
		_goal.create_tween().tween_property(_goal, "modulate", Color.WHITE, 0.6)
		if not Settings.task_open and not _book_open:
			_news = true
			_hop = 1.0
	for i in _pips.size():
		var c := Color(0.62, 0.74, 0.74)
		if i < level.stage or level.done:
			c = Color(0.35, 0.90, 0.60)
		elif i == level.stage:
			c = UI.GOLD
		var s := UI.box(c, c.darkened(0.3), 4, 0, 1)
		s.shadow_size = 0
		_pips[i].add_theme_stylebox_override("panel", s)


func _process(delta: float) -> void:
	_toast_left -= delta
	_bubble_left = _bubble_left - delta if Settings.bubbles else 0.0
	if _toast_left < 0.0:
		_toast.modulate.a = maxf(_toast.modulate.a - delta * 3.0, 0.0)
	_open = move_toward(_open, 1.0 if Settings.task_open else 0.0, delta * 5.0)
	var k := smoothstep(0.0, 1.0, _open)
	_sheet.visible = k > 0.01
	_sheet.modulate.a = k
	_sheet.position.x = -46.0 * (1.0 - k)
	_hop = maxf(_hop - delta * 1.8, 0.0)
	_compass.scale = Vector2.ONE * (lerpf(0.86, 1.0, k) + 0.16 * absf(sin(_hop * TAU)) * _hop)
	_book_tip.visible = not Settings.tip_seen and k > 0.95 and not level.fighting()
	_notes()
	queue_redraw()
	_front.queue_redraw()


## Shows the sign next to you, or the whole notebook when the compass is tapped.
func _notes() -> void:
	level.sign_near = ""
	if level.done:
		_note.show_pages([], false)
		if _menu:
			toggle_ask()
	if level.done or not level.started:
		return
	var b := level.board_near()
	if b == null or b.id != _reading:
		_reading = ""
	if _book_open:
		var task := level.objective(level.active)
		var hint := level.tip(level.active)
		var pages := [["Task", UI.INK, [[task]]]]
		if hint != task:
			pages.append(["Hint", UI.INK, [[hint]]])
		for id: String in level.notes:
			var n: Board = level.notes[id]
			if n.only != "":
				pages.append([n.title + (" (from the AI)" if n.only == level.ai else ""), Props.who_color(n.only).darkened(0.35), n.text(n.only)])
		_note.show_pages(pages, true, "" if Settings.task_open else "KEEP THE TASK ON THE SCREEN")
	elif b and level.me().carrying == "" and (_reading == b.id or Settings.signs and not level.fighting() and _shut.get(b.id, 0) != hash(_says(b))): # with a new rule on it a closed sign opens again
		_note.show_pages([[b.title, UI.INK if b.only == "" else Props.who_color(b.only).darkened(0.35), _says(b)]], false)
	else:
		_note.show_pages([], false)
		if b and level.me().carrying == "":
			level.sign_near = b.id


## What a sign says to you now.
func _says(b: Board) -> Array:
	return b.text(b.only if b.only != "" and b.only == level.ai and level.notes.has(b.id) else level.active)


## Crosses on everything that can be closed, and a gold dot for a new task or new clues.
func _draw_front() -> void:
	if not is_instance_valid(level) or level.done:
		return
	if _sheet.visible:
		UI.cross(_front, _card.position + _sheet.position + Vector2(483, 47), 16.0, DARK, UI.CREAM, _sheet.modulate.a)
	if _book_tip.visible:
		UI.cross(_front, _card.position + _book_tip.position + Vector2(_book_tip.size.x - 18, _book_tip.size.y * 0.5), 10.0, DARK, UI.CREAM)
	if _toast.modulate.a > 0.0:
		UI.cross(_front, _toast.position + Vector2(_toast.size.x - 27, _toast.size.y * 0.5), 13.0, DARK, UI.CREAM, _toast.modulate.a)
	if _news:
		var c := _card.position + Vector2(80, 14)
		_front.draw_circle(c, 13.0 + sin(Time.get_ticks_msec() * 0.006) * 1.2, Color(0.27, 0.14, 0.11))
		_front.draw_circle(c, 9.5, UI.GOLD)


## Name tag over the friend, or an arrow at the screen edge when out of view.
func _draw() -> void:
	_bubble_at = Rect2()
	if not is_instance_valid(level) or level.done or level.cam == null:
		return
	var f := level.friend()
	var danger := _show_hearts()
	if danger:
		_hearts(Vector2(size.x * 0.5 - 62, 24), level.hearts[level.active], 5.0)
	_boss_plate()
	var at := f.get_global_transform_interpolated().origin + Vector3(0, 2.15, 0)
	var col := Props.who_color(f.who)
	var behind := level.cam.is_position_behind(at)
	var p := level.cam.unproject_position(at)
	var inner := Rect2(Vector2(70, 130), size - Vector2(140, 210))
	var font := UI.title_font()
	if not behind and p.x > 24 and p.y > 24 and p.x < size.x - 24 and p.y < size.y - 24:
		var name_t := f.who.capitalize()
		var w := font.get_string_size(name_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var r := Rect2(p - Vector2(w * 0.5 + 11, 26), Vector2(w + 22, 26))
		draw_style_box(_tag(col), r)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -1), p + Vector2(6, -1), p + Vector2(0, 7)]), Color(0.06, 0.20, 0.24, 0.9))
		draw_string(font, r.position + Vector2(11, 19), name_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.CREAM)
		if danger:
			_hearts(r.position + Vector2(r.size.x * 0.5 - 30, -18), level.hearts[f.who], 2.4)
		if _bubble_left > 0.0:
			_talk(p + Vector2(0, -34), col)
	else:
		var mid := size * 0.5
		var d := (p - mid) * (-1.0 if behind else 1.0)
		if d.length() < 1.0:
			d = Vector2.RIGHT
		d = d.normalized()
		var k := minf(absf(inner.size.x * 0.5 / d.x) if absf(d.x) > 0.001 else 9999.0, absf(inner.size.y * 0.5 / d.y) if absf(d.y) > 0.001 else 9999.0)
		var e := inner.get_center() + d * k
		var o := Vector2(-d.y, d.x)
		draw_circle(e, 25, Color(0.06, 0.20, 0.24, 0.9))
		draw_arc(e, 25, 0, TAU, 40, col, 4, true)
		draw_colored_polygon(PackedVector2Array([e + d * 43, e + d * 27 + o * 12, e + d * 27 - o * 12]), col)
		draw_string(font, e + Vector2(-8, 8), f.who.substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.CREAM)
		if _bubble_left > 0.0:
			_talk(e + Vector2(0, -34), col)


## Who you are fighting, and a golden stone for every hit it still takes.
func _boss_plate() -> void:
	var k := level.pack()
	var foe: Creature = k.foes()[0] if k else null
	if foe == null or not (foe is Boss or foe is StormEagle) or not foe.fighting():
		_hp = 3
		return
	var n: int = foe.state.hp
	if n < _hp:
		_hp_hop = 1.0
	_hp = n
	_hp_hop = maxf(_hp_hop - get_process_delta_time() * 1.6, 0.0)
	var t: String = (foe as Boss).title.to_upper() if foe is Boss else "STORM EAGLE"
	var f := UI.title_font()
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var r := Rect2(size.x - UI.safe_margins(get_viewport()).z - 148.0 - w - 112.0, 26, w + 112.0, 40)
	draw_style_box(_tag(Color(0.27, 0.14, 0.11)), r)
	draw_string(f, r.position + Vector2(14, 27), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.CREAM)
	for i in 3:
		var c := r.position + Vector2(w + 36.0 + i * 25.0, 20)
		var u := 9.5 * (1.0 + (0.9 * _hp_hop if i == n else 0.0))
		var gold := i < n or i == n and _hp_hop > 0.75
		draw_colored_polygon(PackedVector2Array([c - Vector2(0, u + 2.5), c + Vector2(u + 2.5, 0), c + Vector2(0, u + 2.5), c - Vector2(u + 2.5, 0)]), Color(0.10, 0.06, 0.08))
		draw_colored_polygon(PackedVector2Array([c - Vector2(0, u), c + Vector2(u, 0), c + Vector2(0, u), c - Vector2(u, 0)]), UI.GOLD if gold else Color(0.26, 0.28, 0.32))
		if gold:
			draw_colored_polygon(PackedVector2Array([c - Vector2(0, u), c + Vector2(u * 0.35, -u * 0.35), c, c - Vector2(u, 0)]), Color(1.0, 0.93, 0.62))


## Hearts of pixels: big ones for you, small ones over the friend. Only where
## something can hit you, or while one is missing.
func _hearts(at: Vector2, n: int, u: float) -> void:
	const SHAPE := [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
	for i in Level.HEARTS:
		var o := at + Vector2(i * u * 8.4, 0)
		for y in 6:
			for x in 7:
				if SHAPE[y][x] == "#":
					draw_rect(Rect2(o + Vector2(x, y) * u - Vector2(1.5, 1.5), Vector2(u + 3, u + 3)), Color(0.10, 0.06, 0.08, 0.75))
		for y in 6:
			for x in 7:
				if SHAPE[y][x] == "#":
					var c := Color(0.96, 0.27, 0.30) if i < n else Color(0.28, 0.24, 0.30)
					if i < n and y == 1 and x in [1, 2]:
						c = Color(1.0, 0.72, 0.70)
					draw_rect(Rect2(o + Vector2(x, y) * u, Vector2(u + 0.6, u + 0.6)), c)


func _show_hearts() -> bool:
	return level.fighting() or level.hearts.values().any(func(n): return n < Level.HEARTS) or level.parts.values().any(func(p): return p is Swooper and p.state.mode != "away")


## Speech bubble, kept inside the screen and away from the buttons.
func _talk(foot: Vector2, col: Color) -> void:
	var f := UI.body_font()
	var lines := []
	var line := ""
	for w: String in _bubble.split(" "):
		if f.get_string_size(line + w, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > 300 and line != "":
			lines.append(line)
			line = ""
		line += w + " "
	lines.append(line)
	var wide := 0.0
	for l: String in lines:
		wide = maxf(wide, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x)
	var box := Vector2(wide + 52, lines.size() * 24 + 16)
	var m := controls._m # the buttons at the side move inwards when the phone has a camera hole there
	var at := Vector2(clampf(foot.x - box.x * 0.5, 12 + m.x, size.x - box.x - 130 - m.z), clampf(foot.y - box.y, 196 if _toast_left > 0.0 else 152, size.y - box.y - 12)) # below a message
	for i in 2:
		for b: Array in controls.busy():
			var c: Vector2 = b[0]
			var r: float = b[1]
			if c.distance_to(c.clamp(at, at + box)) < r: # the shorter way out: up, or to the middle
				var up := at.y + box.y - c.y + r
				var aside := at.x + box.x - c.x + r if c.x > size.x * 0.5 else c.x + r - at.x
				at += Vector2(0, -up) if up < aside else Vector2(-aside if c.x > size.x * 0.5 else aside, 0)
	var st := UI.box(Color(1, 0.98, 0.92, 0.97), col, 12, 0, 3)
	st.shadow_size = 3
	draw_style_box(st, Rect2(at, box))
	for i in lines.size():
		draw_string(f, at + Vector2(14, 26 + i * 24), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.INK)
	UI.cross(self, at + Vector2(box.x - 20, 20), 10.0, Color(0.45, 0.24, 0.14), UI.CREAM)
	_bubble_at = Rect2(at, box)


var _tags := {}


func _tag(col: Color) -> StyleBoxFlat:
	if not _tags.has(col):
		var s := UI.box(Color(0.06, 0.20, 0.24, 0.9), col, 8, 0, 2)
		s.shadow_size = 0
		_tags[col] = s
	return _tags[col]
