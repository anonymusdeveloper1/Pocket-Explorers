class_name KitButton
extends Button
## A button of the kit: a picture at the left, the word in the middle, and an arrow at the right when
## it leads on. `tall` puts a short word under a big picture. The word gets smaller when it doesn't fit.
## It is painted here and not by Button, because it needs its small shadow; `text` still says what it is.

const LIGHT_ON := ["teal", "navy", "red", "wood", "green", "lila"] ## cream words on these, dark ones on the others

var kind := "gold": set = set_kind
var lip := 8.0 ## how thick it is, and how deep it sinks
var pic := "": ## a name from Icons
	set(v):
		pic = v
		queue_redraw()
var go := false: ## it leads on: an arrow at the right
	set(v):
		go = v
		queue_redraw()
var tall := false ## the picture above the word
var pic_size := 0.0 ## 0: as big as it fits
var nod := 0.0: ## 0 to 1: the picture hops once and shakes a little
	set(v):
		nod = v
		queue_redraw()


func _init(word := "", kind_ := "gold", px := 24, least := Vector2(240, 66), pic_ := "") -> void:
	text = word
	custom_minimum_size = least
	pic = pic_
	clip_text = true # the word never makes the button wider
	focus_mode = Control.FOCUS_NONE
	add_theme_font_override("font", UI.title_font())
	add_theme_font_size_override("font_size", px)
	for st: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		add_theme_color_override(st, Color.TRANSPARENT)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	set_kind(kind_)
	button_down.connect(func(): Sfx.play(get_meta("sound", "click")))


func set_kind(k: String) -> void:
	kind = k
	var size_ := "_s" if custom_minimum_size.y < 56.0 else "" # a flat button gets the thinner lip
	lip = 5.0 if size_ != "" else 8.0
	var n := KitBox.make(k + size_)
	var h := KitBox.make(k + size_)
	h.tint = Color(1.06, 1.06, 1.06)
	var p := KitBox.make(k + "_in", Vector4(18, 8 + lip, 18, 8), 0.3)
	p.down = lip
	var d := KitBox.make("grey" + size_, Vector4(18, 8, 18, 8 + lip), 0.3)
	add_theme_stylebox_override("normal", n)
	add_theme_stylebox_override("hover", h)
	add_theme_stylebox_override("pressed", p)
	add_theme_stylebox_override("hover_pressed", p)
	add_theme_stylebox_override("disabled", d)
	queue_redraw()


func _draw() -> void:
	var sunk := get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED
	var face := Rect2(0, lip if sunk else 0.0, size.x, size.y - lip)
	var dim := Color(0.86, 0.84, 0.82, 0.5) if disabled else Color.WHITE
	var px := get_theme_font_size("font_size")
	var mid := face.get_center() + Vector2(0, 0.5)
	if tall:
		var line := px * 1.25 if text != "" else 0.0
		var s := pic_size if pic_size > 0.0 else minf(face.size.y - line - 20.0, face.size.x * 0.72)
		var y := face.position.y + (face.size.y - s - line - 2.0) * 0.5
		Icons.draw(self, pic, Vector2(mid.x, y + s * 0.5), s, dim)
		if text != "":
			_word(Rect2(8, y + s + 2.0, size.x - 16, line), px)
		return
	var x0 := 14.0
	var x1 := size.x - 14.0
	if pic != "":
		var s := pic_size if pic_size > 0.0 else minf(face.size.y * 0.80, 58.0)
		if text == "":
			Icons.draw(self, pic, mid, s, dim)
			return
		if nod > 0.0 and nod < 1.0:
			draw_set_transform(Vector2(x0 + s * 0.5, mid.y - 9.0 * sin(nod * PI)), 0.13 * sin(nod * TAU * 1.5) * (1.0 - nod))
			Icons.draw(self, pic, Vector2.ZERO, s, dim)
			draw_set_transform(Vector2.ZERO)
		else:
			Icons.draw(self, pic, Vector2(x0 + s * 0.5, mid.y), s, dim)
		x0 += s + 8.0
	if go:
		var s := face.size.y * 0.46
		Icons.draw(self, "next", Vector2(x1 - s * 0.42, mid.y), s, dim)
		x1 -= s * 0.9 + 4.0
	_word(Rect2(x0, face.position.y, x1 - x0, face.size.y), px)


func _word(r: Rect2, px: int) -> void:
	var col := UI.CREAM if kind in LIGHT_ON else UI.INK
	var under := Color(0.02, 0.10, 0.12, 0.55) if kind in LIGHT_ON else Color(1.0, 0.98, 0.86, 0.7)
	if disabled:
		col = Color(0.42, 0.39, 0.36)
		under = Color(1, 1, 1, 0.45)
	UI.write(self, text, r, px, col, under)
