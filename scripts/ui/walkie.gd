class_name Walkie
extends Control
## Joining a friend: a walkie-talkie. The code goes in with the keys, the bars move while it searches,
## and with a wrong code the display turns red and the whole thing shakes its head.

signal send(code: String)

const BODY := Rect2(14, 96, 454, 524)
const GLOW := Color(0.72, 1.0, 0.90)

var code := ""
var state := "idle" ## idle, search, found, bad
var _t := 0.0
var _cells: Array[Label] = []
var _lcd: Panel
var _go: KitButton
var _bars: Control
var _hint: HBoxContainer


func _init() -> void:
	custom_minimum_size = Vector2(474, 630)
	size = custom_minimum_size
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	var t := UI.label("JOIN BY CODE", 28, UI.INK, true)
	t.position = Vector2(56, 114)
	add_child(t)
	_bars = Control.new()
	_bars.position = Vector2(332, 114)
	_bars.size = Vector2(96, 40)
	_bars.mouse_filter = MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	add_child(_bars)
	_lcd = Panel.new()
	_lcd.position = Vector2(40, 158)
	_lcd.size = Vector2(402, 124)
	_lcd.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_lcd)
	var small := UI.label("ROOM CODE", 14, Color(0.62, 0.95, 0.85), true)
	small.position = Vector2(24, 14)
	_lcd.add_child(small)
	for i in 6:
		var l := UI.label("", 40, GLOW, true)
		l.position = Vector2(24 + i * 60, 40)
		l.size = Vector2(54, 64)
		l.pivot_offset = l.size * 0.5
		_lcd.add_child(l)
		_cells.append(l)
	for i in 10:
		var d := str((i + 1) % 10)
		var b := UI.button(d, "paper", 30, Vector2(74, 66))
		b.position = Vector2(40 + (i % 5) * 82, 292 + (i / 5) * 73)
		b.set_meta("sound", "key")
		b.pressed.connect(type.bind(d))
		add_child(b)
	var del := UI.button("", "red", 26, Vector2(74, 72), "backspace")
	del.position = Vector2(40, 440)
	del.pressed.connect(rub)
	add_child(del)
	_go = UI.button("JOIN ROOM", "teal", 27, Vector2(320, 72))
	_go.go = true
	_go.position = Vector2(122, 440)
	_go.pressed.connect(func(): send.emit(code))
	add_child(_go)
	_hint = HBoxContainer.new()
	_hint.position = Vector2(40, 518)
	_hint.size = Vector2(402, 60)
	_hint.alignment = BoxContainer.ALIGNMENT_CENTER
	_hint.add_theme_constant_override("separation", 12)
	add_child(_hint)
	show_state("idle")


func type(d: String) -> void:
	if state in ["search", "found"]:
		return
	if state == "bad": # a new try starts with an empty display
		code = ""
	if code.length() < 6:
		code += d
		var c := _cells[code.length() - 1]
		c.scale = Vector2.ONE * 1.35
		c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.16)
	show_state("idle")


func rub() -> void:
	if not state in ["search", "found"]:
		code = code.left(-1)
		show_state("idle")


## text is short; pic says the same without words.
func show_state(s: String, text := "Same Wi-Fi as your friend", pic := "phones") -> void:
	state = s
	_lcd.add_theme_stylebox_override("panel", KitBox.make("lcd_bad" if s == "bad" else "lcd", Vector4.ZERO, 0.0))
	for i in 6:
		var st := KitBox.make("cell_on" if i == code.length() and s == "idle" else "cell", Vector4.ZERO, 0.0)
		_cells[i].add_theme_stylebox_override("normal", st)
		_cells[i].text = code[i] if i < code.length() else ""
		_cells[i].add_theme_color_override("font_color", Color(1.0, 0.80, 0.72) if s == "bad" else GLOW)
	var full := code.length() == 6
	_go.disabled = not full or s in ["search", "found"]
	_go.pic = "wait" if s == "search" else ""
	_go.text = "" if s == "search" else "JOIN ROOM"
	UI.wink(_go, full and s == "idle")
	for c in _hint.get_children():
		c.queue_free()
	var p := Icons.rect(pic, 58)
	_hint.add_child(p)
	var l := UI.label(text, 18, Color(0.62, 0.10, 0.06) if s == "bad" else UI.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(minf(UI.body_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 6.0, 300.0), 56)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hint.add_child(l)
	if s == "bad":
		UI.shake(self)
	_bars.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if state == "search":
		_bars.queue_redraw()
		for i in 6:
			_cells[i].modulate.a = 0.55 + 0.45 * sin(_t * 7.0 - i * 0.7)
	elif _cells[0].modulate.a != 1.0:
		for c in _cells:
			c.modulate.a = 1.0


func _draw() -> void:
	var ci := get_canvas_item()
	KitBox.stamp(ci, "grip", Rect2(0, 226, 24, 130))
	KitBox.stamp(ci, "antenna", Rect2(56, 0, 56, 122))
	KitBox.stamp(ci, "dial", Rect2(322, 60, 108, 46))
	var b := KitBox.make("radio", Vector4.ZERO, 0.7)
	b.screws = 4
	b.inset = 25.0
	b.draw(ci, BODY)


## Four bars that run up while it searches, and a lamp: yellow, red or green.
func _draw_bars() -> void:
	var n := {"idle": 0, "bad": 0, "found": 4, "search": int(_t * 6.0) % 5}[state] as int
	for i in 4:
		var h := 10.0 + i * 8.0
		var r := Rect2(i * 15.0, 35.0 - h, 11.0, h)
		_bars.draw_rect(r.grow(2.0), Color(0.36, 0.17, 0.08))
		_bars.draw_rect(r, UI.TEAL if i < n else Color(0.62, 0.36, 0.10))
		if i < n:
			_bars.draw_rect(Rect2(r.position, Vector2(3.5, h)), Color(0.56, 0.96, 0.88))
	KitBox.stamp(_bars.get_canvas_item(), {"idle": "led_wait", "bad": "led_off", "found": "led_on", "search": "led_wait" if fmod(_t, 0.5) < 0.25 else "led_on"}[state], Rect2(68, 9, 24, 24))


func _unhandled_key_input(e: InputEvent) -> void: # on a PC the keyboard types too
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.keycode
		if k >= KEY_0 and k <= KEY_9 or k >= KEY_KP_0 and k <= KEY_KP_9:
			type(str(k - (KEY_0 if k <= KEY_9 else KEY_KP_0)))
			Sfx.play("key")
		elif k == KEY_BACKSPACE:
			rub()
		elif k in [KEY_ENTER, KEY_KP_ENTER] and not _go.disabled:
			send.emit(code)
