class_name ChallengeBook
extends Control
## Picking a challenge: one big picture with views from inside, and all challenges
## as small pictures below. Tap a small one and it grows into the big one; swipe
## the big one, or tap its arrows, to look around inside.

signal chosen(id: String)

const BIG := Vector2(880, 495)
const TOP := 20.0
const SMALL := Vector2(166, 93)
const TURN := 4.5 ## seconds until the next view comes by itself
const ROUND := "shader_type canvas_item;
uniform vec2 size = vec2(880.0, 495.0);
uniform float radius = 28.0;
uniform float shade = 1.0;
void fragment() {
	vec2 p = UV * size;
	vec2 q = abs(p - size * 0.5) - size * 0.5 + radius;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	vec4 c = texture(TEXTURE, UV);
	c.rgb *= 1.0 - shade * 0.82 * smoothstep(0.60, 1.0, UV.y);
	COLOR = vec4(c.rgb, c.a * COLOR.a * (1.0 - smoothstep(-1.0, 0.6, d)));
}"

var worlds: Array = []
var pick := 0
var view := 0
var _old: TextureRect ## the picture that is leaving
var _big: TextureRect
var _name: Label
var _about: Label
var _info: Label
var _dots: Control
var _strip: ScrollContainer
var _cards: Array[TextureButton] = []
var _frame: Panel
var _play: Button
var _wait := TURN
var _from := Vector2.INF
var _pics := {}


func _init(list: Array, first := 0) -> void:
	worlds = list
	pick = first


static func pictures(id: String) -> Array:
	var out := []
	for k in 4: # three stages, and the boss where there is one
		var p := "res://assets/ui/photos/%s_%d.webp" % [id, k + 1]
		if ResourceLoader.exists(p):
			out.append(load(p))
	return out


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_frame = Panel.new()
	var fb := StyleBoxFlat.new()
	fb.bg_color = UI.WOOD_D
	fb.set_corner_radius_all(36)
	fb.border_color = UI.WOOD
	fb.set_border_width_all(6)
	fb.shadow_color = Color(0, 0, 0, 0.35)
	fb.shadow_size = 16
	_frame.add_theme_stylebox_override("panel", fb)
	_frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_frame)
	_old = _photo()
	_big = _photo()
	_big.mouse_filter = MOUSE_FILTER_STOP
	_big.gui_input.connect(_swipe)
	_name = _text(40, true)
	_about = _text(21)
	_info = _text(18)
	_info.modulate = Color(1, 1, 1, 0.8)
	_dots = Control.new()
	_dots.mouse_filter = MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	add_child(_dots)
	_play = UI.button("PLAY", "gold", 30, Vector2(220, 74))
	_play.pressed.connect(func(): chosen.emit(worlds[pick].id))
	add_child(_play)
	_strip = ScrollContainer.new()
	_strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_strip.add_child(row)
	for i in worlds.size():
		row.add_child(_card(i))
	resized.connect(_layout)
	_layout()
	_show(false)
	await get_tree().process_frame
	_strip.scroll_horizontal = int(_scroll_for(pick))


func _photo() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.material = _round(BIG, 28.0, 1.0)
	add_child(t)
	return t


func _round(s: Vector2, r: float, shade: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = ROUND
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("size", s)
	m.set_shader_parameter("radius", r)
	m.set_shader_parameter("shade", shade)
	return m


func _text(px: int, title := false) -> Label:
	var l := UI.label("", px, UI.CREAM, title)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(l)
	return l


## A small picture with rounded corners and its name.
func _card(i: int) -> Control:
	var b := TextureButton.new()
	b.custom_minimum_size = SMALL
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
	b.texture_normal = _views(i)[0]
	b.material = _round(SMALL, 16.0, 1.0)
	b.mouse_filter = MOUSE_FILTER_PASS # so a drag moves the row
	b.pivot_offset = SMALL * 0.5
	b.pressed.connect(func(): choose(i))
	var l := UI.label(worlds[i].name, 15, UI.CREAM, true)
	l.position = Vector2(0, SMALL.y - 30)
	l.size = Vector2(SMALL.x, 28)
	b.add_child(l)
	var ring := Panel.new() # gold line around the chosen one
	var rb := StyleBoxFlat.new()
	rb.draw_center = false
	rb.border_color = UI.GOLD
	rb.set_border_width_all(5)
	rb.set_corner_radius_all(16)
	ring.add_theme_stylebox_override("panel", rb)
	ring.mouse_filter = MOUSE_FILTER_IGNORE
	ring.size = SMALL
	ring.name = "Ring"
	b.add_child(ring)
	_cards.append(b)
	return b


func _views(i: int) -> Array:
	if not _pics.has(i):
		var p := pictures(worlds[i].id)
		_pics[i] = p if not p.is_empty() else [load("res://assets/ui/world_%s.png" % worlds[i].id)]
	return _pics[i]


func _place_of() -> Rect2:
	return Rect2(Vector2((size.x - BIG.x) * 0.5, TOP), BIG)


func _layout() -> void:
	var r := _place_of()
	for t: TextureRect in [_old, _big]:
		t.position = r.position
		t.size = r.size
	_frame.position = r.position - Vector2(10, 10)
	_frame.size = r.size + Vector2(20, 20)
	_name.position = r.position + Vector2(34, BIG.y - 122)
	_about.position = r.position + Vector2(36, BIG.y - 72)
	_info.position = r.position + Vector2(36, BIG.y - 42)
	_dots.position = r.position
	_dots.size = r.size
	_play.position = r.end - Vector2(_play.custom_minimum_size.x + 26, _play.custom_minimum_size.y + 24)
	_strip.position = Vector2(24, r.end.y + 34)
	_strip.size = Vector2(size.x - 48, SMALL.y + 12)


func _scroll_for(i: int) -> float:
	return maxf(i * (SMALL.x + 12) + SMALL.x * 0.5 - _strip.size.x * 0.5, 0.0)


## The small picture grows into the big one.
func choose(i: int) -> void:
	if i == pick:
		return
	var card := _cards[i].get_global_rect()
	_old.texture = _big.texture
	_old.modulate.a = 1.0
	pick = i
	view = 0
	_show(false)
	var r := _place_of()
	_big.position = card.position - global_position
	_big.size = card.size
	_big.modulate.a = 1.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_big, "position", r.position, 0.38)
	t.tween_property(_big, "size", r.size, 0.38)
	for l: Control in [_name, _about, _info, _play, _dots]:
		l.modulate.a = 0.0
		t.tween_property(l, "modulate:a", 0.8 if l == _info else 1.0, 0.25).set_delay(0.22)
	t.tween_property(_strip, "scroll_horizontal", int(_scroll_for(i)), 0.4)


## Another view of the same challenge slides in.
func look(step: int) -> void:
	var n := _views(pick).size()
	if n < 2:
		return
	_old.texture = _big.texture
	view = posmod(view + step, n)
	_show(true)
	var r := _place_of()
	_big.size = r.size
	_big.position = r.position + Vector2(46 * step, 0)
	_big.modulate.a = 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_big, "position", r.position, 0.3)
	t.tween_property(_big, "modulate:a", 1.0, 0.3)


func _show(_slide: bool) -> void:
	_wait = TURN
	var w: Dictionary = worlds[pick]
	_big.texture = _views(pick)[view]
	_name.text = w.name
	var boss: bool = view == 3 and w.has("boss") # the fourth picture
	_about.text = "Boss: " + str(w.boss) if boss else w.about
	_about.add_theme_color_override("font_color", UI.GOLD if boss else UI.CREAM)
	_info.text = ("3 stages and a boss   ·   " if _views(pick).size() > 3 else "3 stages   ·   ") + str(w.time)
	_play.disabled = not w.open
	for k in _cards.size():
		_cards[k].get_node("Ring").visible = k == pick
		_cards[k].self_modulate = Color.WHITE if k == pick else Color(0.80, 0.80, 0.84)
	_dots.queue_redraw()


func _swipe(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_from = e.position
		elif _from != Vector2.INF:
			var d: float = e.position.x - _from.x
			if absf(d) > 40.0:
				look(-1 if d > 0 else 1)
				_wait = 12.0
			elif e.position.x < 90 or e.position.x > BIG.x - 90:
				look(-1 if e.position.x < 90 else 1)
				_wait = 12.0
			_from = Vector2.INF


func _process(delta: float) -> void:
	if _from == Vector2.INF:
		_wait -= delta
	if _wait <= 0.0:
		look(1)


func _draw_dots() -> void:
	var n := _views(pick).size()
	if n < 2:
		return
	for i in n:
		var c := Vector2(BIG.x * 0.5 + (i - (n - 1) * 0.5) * 24, 26)
		_dots.draw_circle(c, 9 if i == view else 7, Color(0, 0, 0, 0.35))
		_dots.draw_circle(c, 7 if i == view else 5, UI.GOLD if i == view else Color(1, 1, 1, 0.75))
	for s: float in [-1.0, 1.0]: # arrows
		var c := Vector2(BIG.x * 0.5 + s * (BIG.x * 0.5 - 40), BIG.y * 0.46)
		_dots.draw_circle(c, 25, Color(0.03, 0.14, 0.17, 0.55))
		_dots.draw_polyline([c + Vector2(-s * 5, -10), c + Vector2(s * 6, 0), c + Vector2(-s * 5, 10)], UI.CREAM, 5.0, true)
