class_name KitChip
extends Control
## A small tag: a picture, a word, or both. Kinds: green (you), paper (friend), teal, gold, navy, red, grey, glass.

var kind := "paper": set = _kind
var pic := "": set = _pic
var text := "": set = _text
var px := 18


func _init(text_ := "", kind_ := "paper", pic_ := "", px_ := 18) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	px = px_
	kind = kind_
	pic = pic_
	text = text_


func _kind(k: String) -> void:
	kind = k
	queue_redraw()


func _pic(p: String) -> void:
	pic = p
	_fit()


func _text(t: String) -> void:
	text = t
	_fit()


func _fit() -> void:
	var w := UI.title_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x if text != "" else 0.0
	var i := px * 1.75 if pic != "" else 0.0
	custom_minimum_size = Vector2(w + i + (px * 1.3 if text != "" else px * 0.7) + (px * 0.15 if text != "" and pic != "" else 0.0), px * 2.05)
	queue_redraw()


func _draw() -> void:
	KitBox.stamp(get_canvas_item(), "glass" if kind == "glass" else "chip_" + kind, Rect2(Vector2.ZERO, size))
	var i := px * 1.75
	var x := px * 0.65
	if pic != "":
		Icons.draw(self, pic, Vector2(size.x * 0.5 if text == "" else px * 0.4 + i * 0.5, size.y * 0.49), i)
		x = px * 0.55 + i
	if text != "":
		var light := kind in ["navy", "glass", "red"]
		UI.write(self, text, Rect2(x, 0, size.x - x - px * 0.6, size.y - 1.0), px, UI.CREAM if light else Color(0.09, 0.32, 0.27) if kind == "green" else UI.INK, Color(0, 0, 0, 0.35) if light else Color(1, 1, 1, 0.5))
