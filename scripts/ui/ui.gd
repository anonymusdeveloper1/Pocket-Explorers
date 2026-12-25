class_name UI
## Look of the interface, taken from the menu concept: carved wood boards, cream
## paper, and chunky gold and teal buttons with a pressed lip.

const INK := Color(0.30, 0.15, 0.11)
const PAPER := Color(1.0, 0.94, 0.79)
const WOOD := Color(0.85, 0.47, 0.22)
const WOOD_D := Color(0.33, 0.16, 0.12)
const GOLD := Color(1.0, 0.76, 0.18)
const TEAL := Color(0.09, 0.74, 0.67)
const NAVY := Color(0.07, 0.23, 0.27)
const CREAM := Color(1.0, 0.97, 0.87)

static var _title: Font
static var _body: Font


static func title_font() -> Font:
	if _title == null:
		_title = load("res://assets/fonts/title.ttf")
	return _title


static func body_font() -> Font:
	if _body == null:
		_body = load("res://assets/fonts/body.ttf")
	return _body


static func box(fill: Color, border: Color, radius := 14, lip := 5, width := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.border_width_bottom = width + lip
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.22)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 8 + lip * 0.6
	s.anti_aliasing = true
	return s


static func label(text: String, size := 22, col := INK, title := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", title_font() if title else body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## kind: "gold", "teal", "paper", "red" or "navy".
static func button(text: String, kind := "gold", size := 24, min_size := Vector2(240, 66)) -> Button:
	var fills := {"gold": GOLD, "teal": TEAL, "paper": PAPER, "red": Color(0.95, 0.42, 0.28), "navy": Color(0.13, 0.36, 0.41)}
	var edges := {"gold": Color(0.42, 0.20, 0.08), "teal": Color(0.03, 0.27, 0.29), "paper": Color(0.46, 0.25, 0.15), "red": Color(0.40, 0.13, 0.10), "navy": Color(0.04, 0.16, 0.20)}
	var light := kind in ["teal", "navy", "red"]
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", title_font())
	b.add_theme_font_size_override("font_size", size)
	for st: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, CREAM if light else INK)
	b.add_theme_color_override("font_disabled_color", Color(CREAM if light else INK, 0.45))
	var f: Color = fills[kind]
	var n := box(f, edges[kind])
	var h := box(f.lightened(0.12), edges[kind])
	var p := box(f.darkened(0.08), edges[kind], 14, 0)
	p.expand_margin_top = -5
	p.content_margin_top = 14
	var d := box(f.lerp(Color(0.55, 0.52, 0.50), 0.62), edges[kind].lerp(Color(0.4, 0.38, 0.36), 0.5))
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("disabled", d)
	b.button_down.connect(func(): Sfx.play(b.get_meta("sound", "click")))
	return b


static func image_button(path: String, size: Vector2) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = load(path)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = size
	b.size = size
	b.pivot_offset = size * 0.5
	b.button_down.connect(func(): Sfx.play("click"); b.scale = Vector2.ONE * 0.92)
	b.button_up.connect(func(): b.scale = Vector2.ONE)
	return b


static func panel(fill: Color, border: Color, radius := 18, lip := 6, width := 6) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(fill, border, radius, lip, width))
	return p


## The sign for "tap to close".
static func cross(on: CanvasItem, c: Vector2, r: float, fill: Color, ink: Color, alpha := 1.0) -> void:
	on.draw_circle(c, r, Color(fill, fill.a * alpha))
	on.draw_arc(c, r, 0, TAU, 32, Color(ink, 0.85 * alpha), maxf(r * 0.13, 1.5), true)
	var d := r * 0.40
	for s: float in [-1.0, 1.0]:
		on.draw_line(c + Vector2(-d, -d * s), c + Vector2(d, d * s), Color(ink, alpha), maxf(r * 0.24, 2.0), true)


## A wood board framing a sheet of paper. Add content to the returned VBox. With
## `close` it gets a cross in the corner.
static func board(title: String, width: float, close := Callable()) -> Array:
	var root := VBoxContainer.new()
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", -20)
	var tag := panel(Color(0.13, 0.38, 0.42), Color(0.04, 0.17, 0.20), 12, 5, 4)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tag.z_index = 1
	var tl := label(title, 28, CREAM, true)
	tl.custom_minimum_size = Vector2(width * 0.62, 44)
	tag.add_child(tl)
	if close.is_valid():
		var row := HBoxContainer.new()
		row.z_index = 1
		var left := Control.new() # as wide as the cross, so the title stays in the middle
		left.custom_minimum_size = Vector2(56, 10)
		row.add_child(left)
		tag.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
		row.add_child(tag)
		var x := button("X", "red", 21, Vector2(56, 52))
		x.pressed.connect(close)
		row.add_child(x)
		root.add_child(row)
	else:
		root.add_child(tag)
	var wood := panel(WOOD, WOOD_D, 20, 8, 5)
	wood.custom_minimum_size.x = width
	var paper := panel(PAPER, Color(0.45, 0.24, 0.14), 12, 0, 3)
	(paper.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 0
	var m := MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 16)
	m.add_theme_constant_override("margin_top", 30)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	m.add_child(v)
	paper.add_child(m)
	wood.add_child(paper)
	root.add_child(wood)
	return [root, v]


static func pop(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ONE * 0.86
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel()
	t.tween_property(c, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "modulate:a", 1.0, 0.16)


## Keeps controls clear of notches and rounded corners.
static func safe_margins(view: Viewport) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var win := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var k := view.get_visible_rect().size / win
	return Vector4(maxf(safe.position.x, 0) * k.x, maxf(safe.position.y, 0) * k.y, maxf(win.x - safe.end.x, 0) * k.x, maxf(win.y - safe.end.y, 0) * k.y)
