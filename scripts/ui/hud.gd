class_name Hud
extends Control
## Objective card, stage pips, the friend marker, and short messages.

var level: Level
var controls: TouchControls
var _title: Label
var _goal: Label
var _pips: Array[Panel] = []
var _toast: Label
var _toast_left := 0.0
var _card: Control
var _note: NoteCard
var _book_open := false
var _book_tip: Label
var _menu: VBoxContainer
var _bubble := ""
var _bubble_left := 0.0


func _init(l: Level) -> void:
	level = l


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var m := UI.safe_margins(get_viewport())
	controls = TouchControls.new()
	controls.level = level
	add_child(controls)
	_card = Control.new()
	_card.position = Vector2(m.x + 34, 30)
	_card.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_card)
	var bg := UI.panel(Color(0.06, 0.20, 0.24, 0.92), Color(0.27, 0.14, 0.11), 14, 0, 3)
	bg.position = Vector2(34, 4)
	bg.custom_minimum_size = Vector2(478, 86)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	_card.add_child(bg)
	_title = UI.label(level.title().to_upper(), 15, Color(1.0, 0.86, 0.45), true)
	_title.position = Vector2(108, 14)
	_card.add_child(_title)
	_goal = UI.label("", 23, UI.CREAM)
	_goal.position = Vector2(108, 38)
	_goal.size = Vector2(394, 42)
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_goal.clip_text = true
	_card.add_child(_goal)
	var compass := TextureRect.new()
	compass.texture = load("res://assets/ui/compass.png")
	compass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	compass.size = Vector2(92, 94)
	_card.add_child(compass)
	for i in Level.STAGES:
		var p := Panel.new()
		p.size = Vector2(20, 12)
		p.position = Vector2(424 + i * 26, 19)
		p.mouse_filter = MOUSE_FILTER_IGNORE
		_card.add_child(p)
		_pips.append(p)
	_note = NoteCard.new()
	add_child(_note)
	_book_tip = UI.label("Tap here for your notes and a hint", 15, UI.CREAM)
	var tip := UI.box(Color(0.06, 0.20, 0.24, 0.86), Color(0.27, 0.14, 0.11), 8, 0, 2)
	tip.content_margin_top = 3
	tip.content_margin_bottom = 3
	_book_tip.add_theme_stylebox_override("normal", tip)
	_book_tip.position = Vector2(100, 94)
	_card.add_child(_book_tip)
	controls.book_pressed.connect(func():
		_book_open = not _book_open
		_book_tip.visible = false
		Sfx.play("click"))
	_toast = UI.label("", 24, UI.CREAM)
	_toast.add_theme_stylebox_override("normal", UI.box(Color(0.10, 0.26, 0.30, 0.95), Color(0.27, 0.14, 0.11), 14, 0, 3))
	_toast.modulate.a = 0.0
	add_child(_toast)
	level.objective_changed.connect(_refresh)
	level.stage_changed.connect(_on_stage)
	level.toast.connect(say)
	level.spoke.connect(_on_spoke)
	level.pinged.connect(func(who: String, _p: Vector3):
		if who != level.active:
			say("%s is pointing at something" % who.capitalize()))
	_refresh()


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
	var small := opts.size() > 7
	for o: Array in opts:
		var b := UI.button(o[0], o[2] if o.size() > 2 else "paper", 15 if small else 17, Vector2(286, 42 if small else 50))
		b.pressed.connect(func():
			toggle_ask()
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
		while size_px > 15 and UI.body_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > 390:
			size_px -= 1
		_goal.add_theme_font_size_override("font_size", size_px)
		_goal.modulate = Color(1.0, 0.85, 0.4)
		_goal.create_tween().tween_property(_goal, "modulate", Color.WHITE, 0.6)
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
	_bubble_left -= delta
	if _toast_left < 0.0:
		_toast.modulate.a = maxf(_toast.modulate.a - delta * 3.0, 0.0)
	_notes()
	queue_redraw()


## Shows the board next to you, or the whole notebook when the compass is tapped.
func _notes() -> void:
	if level.done or not level.started:
		return
	if _book_open:
		var pages := [["Hint", UI.INK, [[level.hint(level.active)]]]]
		for id: String in level.notes:
			var b: Board = level.notes[id]
			if b.only != "":
				pages.append([b.title + (" (from the AI)" if b.only == level.ai else ""), Props.who_color(b.only).darkened(0.35), b.text(b.only)])
		_note.show_pages(pages, true)
	else:
		var b := level.board_near()
		if b and level.me().carrying == "":
			var who := b.only if b.only != "" and b.only == level.ai and level.notes.has(b.id) else level.active
			_note.show_pages([[b.title, UI.INK if b.only == "" else Props.who_color(b.only).darkened(0.35), b.text(who)]], false)
		else:
			_note.show_pages([], false)


## Name tag over the friend, or an arrow at the screen edge when out of view.
func _draw() -> void:
	if not is_instance_valid(level) or level.done or level.cam == null:
		return
	var f := level.friend()
	var danger := _show_hearts()
	if danger:
		_hearts(Vector2(size.x * 0.5 - 62, 24), level.hearts[level.active], 5.0)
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


## Speech bubble, kept inside the screen.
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
	var box := Vector2(wide + 26, lines.size() * 24 + 16)
	var at := Vector2(clampf(foot.x - box.x * 0.5, 12, size.x - box.x - 130), clampf(foot.y - box.y, 152, size.y - box.y - 12))
	var st := UI.box(Color(1, 0.98, 0.92, 0.97), col, 12, 0, 3)
	st.shadow_size = 3
	draw_style_box(st, Rect2(at, box))
	for i in lines.size():
		draw_string(f, at + Vector2(14, 26 + i * 24), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.INK)


var _tags := {}


func _tag(col: Color) -> StyleBoxFlat:
	if not _tags.has(col):
		var s := UI.box(Color(0.06, 0.20, 0.24, 0.9), col, 8, 0, 2)
		s.shadow_size = 0
		_tags[col] = s
	return _tags[col]
