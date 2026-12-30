class_name ClueText
extends Control
## Lines of a sign: words mixed with symbols. The symbols are big, because they are what you have to tell your friend.

var lines: Array = []
var fs := 20
var wide := 400.0
var ink := UI.INK


func _init(l: Array, wide_: float, fs_ := 20) -> void:
	lines = l
	wide = wide_
	fs = fs_
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(wide, high(l, wide_, fs_))


static func high(l: Array, wide_: float, fs_: int) -> float:
	var h := 0.0
	for line: Array in l:
		h += _flow(null, line, Vector2.ZERO, wide_, fs_, UI.INK)
	return h


func _draw() -> void:
	var y := 0.0
	for line: Array in lines:
		y += _flow(self, line, Vector2(0, y), wide, fs, ink)


## Lays out one line; returns the height it used.
static func _flow(on: ClueText, line: Array, at: Vector2, width: float, fs_: int, col: Color) -> float:
	var f := UI.body_font()
	var x := 0.0
	var y := 0.0
	var tile := fs_ * 1.62
	var lh := tile + 5.0 if line.any(func(t): return t is int) else fs_ * 1.42
	for tok: Variant in line:
		if tok is int:
			if x + tile > width:
				x = 0.0
				y += lh
			if on:
				var r := Rect2(at + Vector2(x + 1, y + (lh - tile) * 0.5), Vector2(tile, tile))
				on.draw_rect(r, Color(0.14, 0.20, 0.27))
				on.draw_rect(Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 4)), Color(0.19, 0.27, 0.35))
				Glyphs.draw(on, tok, r.get_center(), tile * 0.78)
			x += tile + 6.0
		else:
			for word: String in Cast.tell(str(tok)).split(" "):
				var w := f.get_string_size(word + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, fs_).x
				if x + w > width and x > 0.0:
					x = 0.0
					y += lh
				if on:
					on.draw_string(f, at + Vector2(x, y + lh * 0.5 + fs_ * 0.36), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_, col)
				x += w
	return y + lh
