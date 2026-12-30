class_name UI
## Look of the interface, taken from the menu concept: carved wood boards with screws, cream paper,
## chunky gold and teal buttons that sink when you press them, and a picture on nearly everything.
## The painted pieces come from KitBox, the pictures from Icons.

const INK := Color(0.30, 0.15, 0.11)
const PAPER := Color(1.0, 0.94, 0.79)
const WOOD := Color(0.85, 0.47, 0.22)
const WOOD_D := Color(0.33, 0.16, 0.12)
const GOLD := Color(1.0, 0.76, 0.18)
const TEAL := Color(0.09, 0.74, 0.67)
const NAVY := Color(0.07, 0.23, 0.27)
const CREAM := Color(1.0, 0.97, 0.87)
const ROUND := "shader_type canvas_item;
uniform vec2 size = vec2(100.0);
uniform float radius = 20.0;
uniform float shade = 0.0;
uniform bool cut = false; // the picture is wider than its place: UV doesn't run from 0 to 1 then
varying vec2 at;
void vertex() {
	at = VERTEX;
}
void fragment() {
	vec2 p = cut ? at : UV * size;
	vec2 q = abs(p - size * 0.5) - size * 0.5 + radius;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	vec4 c = texture(TEXTURE, UV);
	c.rgb *= 1.0 - shade * 0.82 * smoothstep(0.60, 1.0, UV.y);
	COLOR = vec4(c.rgb, c.a * COLOR.a * (1.0 - smoothstep(-1.0, 0.6, d)));
}"

static var _title: Font
static var _body: Font
static var _round: Shader


static func title_font() -> Font:
	if _title == null:
		_title = load("res://assets/fonts/title.ttf")
	return _title


static func body_font() -> Font:
	if _body == null:
		_body = load("res://assets/fonts/body.ttf")
	return _body


# --- Words -----------------------------------------------------------------------------------

## A plain box in any colour. For buttons, boards and tags there are painted ones: KitBox.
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
	l.text = Cast.tell(text)
	l.add_theme_font_override("font", title_font() if title else body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if title and col.get_luminance() > 0.55: # light words stand on something dark or in the open: a hard little shadow
		l.add_theme_color_override("font_shadow_color", Color(0.12, 0.06, 0.05, 0.6))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", maxi(1, roundi(size * 0.09)))
		l.add_theme_constant_override("shadow_outline_size", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Paints a word into a rect, smaller if it doesn't fit, with a small shadow. For use in _draw.
static func write(on: CanvasItem, text: String, r: Rect2, px: int, col: Color, under := Color.TRANSPARENT, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	text = Cast.tell(text)
	var f := title_font()
	while px > 10 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x:
		px -= 1
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(r.position.x + ((r.size.x - w) * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 0.0), r.position.y + r.size.y * 0.5 + px * 0.355)
	if under.a > 0.0:
		on.draw_string(f, at + Vector2(0, maxf(1.0, px * 0.085)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, under)
	on.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


# --- Buttons ------------------------------------------------------------------------------------

## kind: "gold", "teal", "paper", "red", "navy", "wood" or "green". icon: a name from Icons, shown at the left;
## without a word it stands in the middle.
static func button(text: String, kind := "gold", size := 24, min_size := Vector2(240, 66), icon := "") -> KitButton:
	return KitButton.new(text, kind, size, min_size, icon)


## A big picture with a short word below it.
static func tile(icon: String, text: String, kind := "paper", min_size := Vector2(150, 150), size := 19) -> KitButton:
	var b := KitButton.new(text, kind, size, min_size, icon)
	b.tall = true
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


## The sign for "tap to close".
static func cross(on: CanvasItem, c: Vector2, r: float, fill: Color, ink: Color, alpha := 1.0) -> void:
	on.draw_circle(c + Vector2(0, r * 0.14), r * 1.10, Color(0.08, 0.04, 0.04, 0.30 * alpha), true, -1.0, true)
	on.draw_circle(c, r * 1.10, Color(fill.darkened(0.55), alpha), true, -1.0, true)
	on.draw_circle(c, r * 0.94, Color(fill, fill.a * alpha), true, -1.0, true)
	on.draw_arc(c, r * 0.80, PI * 1.08, PI * 1.92, 20, Color(1, 1, 1, 0.38 * alpha), maxf(r * 0.10, 1.2), true)
	var d := r * 0.40
	for s: float in [-1.0, 1.0]:
		on.draw_line(c + Vector2(-d, -d * s), c + Vector2(d, d * s), Color(ink, alpha), maxf(r * 0.24, 2.0), true)


## A switch that slides. changed is called with true or false.
static func toggle(on: bool, changed := Callable()) -> KitToggle:
	var t := KitToggle.new(on)
	if changed.is_valid():
		t.toggled.connect(changed)
	return t


# --- Boards and tags --------------------------------------------------------------------------------

## A plate in any colour, with a light edge and a soft gradient.
static func panel(fill: Color, border: Color, radius := 18, lip := 6, width := 6) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(fill, border, radius, lip, width))
	p.draw.connect(func(): gloss(p, Rect2(Vector2(width, width), p.size - Vector2(width * 2, width * 2 + lip)), maxf(radius - width, 2.0)))
	return p


## The light that lies on a flat box: brighter at the top, a little darker at the bottom, a thin line of light on its edge.
static func gloss(on: CanvasItem, r: Rect2, radius: float, strength := 1.0) -> void:
	radius = minf(radius, minf(r.size.x, r.size.y) * 0.5)
	if r.size.x < 4.0 or r.size.y < 4.0:
		return
	var up := PackedVector2Array([Vector2(r.position.x, r.get_center().y)])
	for i in 6:
		up.append(r.position + Vector2(radius, radius) + Vector2.from_angle(PI + PI * 0.5 * i / 5.0) * radius)
	for i in 6:
		up.append(Vector2(r.end.x - radius, r.position.y + radius) + Vector2.from_angle(PI * 1.5 + PI * 0.5 * i / 5.0) * radius)
	up.append(Vector2(r.end.x, r.get_center().y))
	var down := PackedVector2Array()
	for p in up:
		down.append(Vector2(p.x, r.position.y + r.end.y - p.y))
	var h := r.size.y * 0.5
	var a := PackedColorArray()
	var b := PackedColorArray()
	var c := PackedColorArray()
	for p in up:
		var k := clampf((r.get_center().y - p.y) / h, 0.0, 1.0)
		a.append(Color(1, 1, 1, 0.15 * k * strength))
		b.append(Color(0, 0, 0, 0.13 * k * strength))
		c.append(Color(1, 1, 1, 0.42 * k * k * strength))
	on.draw_polygon(up, a)
	on.draw_polygon(down, b)
	var line := PackedVector2Array()
	for p in up:
		line.append(p.move_toward(r.get_center(), 1.0))
	on.draw_polyline_colors(line, c, 1.8, true)


## A painted plate for signs and tags: "wood", "navy", "gold", "teal", "paper"... with a screw at each side.
static func plate(kind := "wood", pad := Vector4(34, 8, 34, 16), screws := true) -> PanelContainer:
	var p := PanelContainer.new()
	var b := KitBox.make(kind, pad)
	b.grain = KitBox.Grain.PLATE if kind == "wood" else KitBox.Grain.NONE
	b.screws = 2 if screws else 0
	p.add_theme_stylebox_override("panel", b)
	return p


## A small tag with a picture, a word or both. kind: "green", "paper", "teal", "gold", "navy", "red", "grey", "glass".
static func chip(text: String, kind := "paper", icon := "", size := 18) -> KitChip:
	return KitChip.new(text, kind, icon, size)


## A tile that turns green and gets a tick: turn(true).
static func check_tile(on := false, size := 44.0) -> KitTick:
	return KitTick.new(on, size)


## A wood board framing a sheet of paper. Add content to the returned VBox. With
## `close` it gets a cross in the corner, with `icon` a picture in front of the title.
static func board(title: String, width: float, close := Callable(), icon := "") -> Array:
	var root := VBoxContainer.new()
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", -26)
	var tag := plate("navy", Vector4(38, 6, 38, 14))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tag.z_index = 1
	var words := HBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 10)
	if icon != "":
		words.add_child(Icons.rect(icon, 40))
	words.add_child(label(title, 28, CREAM, true))
	words.custom_minimum_size = Vector2(width * 0.5, 46)
	tag.add_child(words)
	if close.is_valid():
		var row := HBoxContainer.new()
		row.z_index = 1
		var left := Control.new() # as wide as the cross, so the title stays in the middle
		left.custom_minimum_size = Vector2(62, 10)
		row.add_child(left)
		tag.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
		row.add_child(tag)
		var x := button("", "red", 21, Vector2(62, 62), "cross")
		x.pic_size = 30.0
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		x.pressed.connect(close)
		row.add_child(x)
		root.add_child(row)
	else:
		root.add_child(tag)
	var f := frame(Vector4(20, 34, 20, 18)) # the title reaches into it
	f[0].custom_minimum_size.x = width
	root.add_child(f[0])
	return [root, f[1]]


## A frame of wood around a sheet of paper, without a title. Add content to the returned VBox.
static func frame(pad := Vector4(22, 16, 22, 16)) -> Array:
	var wood := PanelContainer.new()
	var b := KitBox.make("frame", Vector4(20, 20, 20, 32), 0.5)
	b.grain = KitBox.Grain.FRAME
	b.screws = 4
	wood.add_theme_stylebox_override("panel", b)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", KitBox.make("sheet", pad, 0.0))
	wood.add_child(paper)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	paper.add_child(v)
	return [wood, v]


# --- Pictures ---------------------------------------------------------------------------------------

## A row of pictures with arrows between them: first this, then that. A picture is a name from Icons, a
## texture, or anything you have built yourself.
static func steps(pics: Array, size := 72.0, gap := 8) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", gap)
	for i in pics.size():
		if i > 0:
			var a := Icons.rect("right", size * 0.42)
			a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(a)
		var c: Control
		if pics[i] is Control:
			c = pics[i]
		elif pics[i] is Texture2D:
			c = photo(pics[i], Vector2(size * 1.6, size), 12.0)
		else:
			c = Icons.rect(pics[i], size)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(c)
	return row


## Cuts a picture round; shade darkens its lower part, for words on it.
static func rounded(size: Vector2, radius: float, shade := 0.0) -> ShaderMaterial:
	if _round == null:
		_round = Shader.new()
		_round.code = ROUND
	var m := ShaderMaterial.new()
	m.shader = _round
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("shade", shade)
	return m


## A photograph with round corners in a frame of wood ("photo") or gold ("ring"); "" is without.
static func photo(tex: Texture2D, size: Vector2, radius := 14.0, frame := "photo") -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := TextureRect.new()
	t.name = "Picture"
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var m := rounded(size, radius)
	m.set_shader_parameter("cut", true)
	t.material = m
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(t)
	if frame != "":
		var p := Panel.new()
		p.name = "Frame"
		p.add_theme_stylebox_override("panel", KitBox.make(frame, Vector4.ZERO, 0.0))
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -4)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(p)
	return c


# --- Movement -------------------------------------------------------------------------------------------

static func pop(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ONE * 0.86
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel()
	t.tween_property(c, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "modulate:a", 1.0, 0.16)


## Breathes a little: this is the one to tap next. wink(c, false) ends it.
static func wink(c: Control, on := true) -> void:
	if c.has_meta("wink"):
		if on:
			return
		(c.get_meta("wink") as Tween).kill()
		c.remove_meta("wink")
		c.scale = Vector2.ONE
	if on:
		var t := c.create_tween().set_loops()
		t.tween_callback(func(): c.pivot_offset = c.size * 0.5)
		t.tween_property(c, "scale", Vector2.ONE * 1.045, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(c, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		c.set_meta("wink", t)


## Shakes its head: no.
static func shake(c: Control) -> void:
	if c.has_meta("shake") and (c.get_meta("shake") as Tween).is_running(): # still at it
		return
	var x := c.position.x
	var t := c.create_tween()
	c.set_meta("shake", t)
	for d: float in [-16.0, 14.0, -11.0, 8.0, -4.0, 0.0]:
		t.tween_property(c, "position:x", x + d, 0.055).set_trans(Tween.TRANS_SINE)


## Keeps controls clear of notches and rounded corners.
static func safe_margins(view: Viewport) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var win := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var k := view.get_visible_rect().size / win
	return Vector4(maxf(safe.position.x, 0) * k.x, maxf(safe.position.y, 0) * k.y, maxf(win.x - safe.end.x, 0) * k.x, maxf(win.y - safe.end.y, 0) * k.y)
