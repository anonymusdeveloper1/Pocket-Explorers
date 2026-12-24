class_name NoteCard
extends Control
## Draws clue pages: words mixed with symbols, wrapped to the card.

var _pages: Array = []
var _alpha := 0.0
var _big := false
var _paper := UI.box(Color(1.0, 0.94, 0.79, 0.97), Color(0.45, 0.24, 0.14), 14, 0, 4)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func show_pages(p: Array, big: bool) -> void:
	if p.is_empty():
		_alpha = maxf(_alpha - get_process_delta_time() * 7.0, 0.0)
	else:
		_pages = p
		_big = big
		_alpha = minf(_alpha + get_process_delta_time() * 7.0, 1.0)
	queue_redraw()


## Lays out one line of words and symbols; returns the height it used.
func _flow(line: Array, at: Vector2, width: float, fs: int, paint: bool) -> float:
	var f := UI.body_font()
	var x := 0.0
	var y := 0.0
	var lh := fs * 1.42
	for tok: Variant in line:
		if tok is int:
			var w := fs * 1.5
			if x + w > width:
				x = 0.0
				y += lh
			if paint:
				draw_rect(Rect2(at + Vector2(x + 1, y + lh * 0.5 - fs * 0.66), Vector2(fs, fs) * 1.32), Color(0.16, 0.22, 0.28, _alpha))
				Glyphs.draw(self, tok, at + Vector2(x + 1 + fs * 0.66, y + lh * 0.5), fs * 1.02)
			x += w + 5
		else:
			for word: String in str(tok).split(" "):
				var w := f.get_string_size(word + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				if x + w > width and x > 0.0:
					x = 0.0
					y += lh
				if paint:
					draw_string(f, at + Vector2(x, y + lh * 0.5 + fs * 0.36), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UI.INK, _alpha))
				x += w
	return y + lh


func _draw() -> void:
	if _alpha <= 0.0 or _pages.is_empty():
		return
	var fs := 20
	var wide := minf(size.x * 0.42, 520.0) if not _big else minf(size.x * 0.56, 720.0)
	var h := 20.0
	for p: Array in _pages:
		h += 32.0
		for l: Array in p[2]:
			h += _flow(l, Vector2.ZERO, wide - 48, fs, false)
		h += 8.0
	var at := Vector2((size.x - wide) * 0.5, size.y - h - 18.0 + (1.0 - _alpha) * 20.0)
	if _big or h > size.y * 0.55:
		at.y = maxf((size.y - h) * 0.5 + 40.0, 132.0)
	_paper.bg_color.a = 0.97 * _alpha
	_paper.border_color.a = _alpha
	_paper.shadow_color.a = 0.22 * _alpha
	draw_style_box(_paper, Rect2(at, Vector2(wide, h)))
	var y := at.y + 12.0
	for p: Array in _pages:
		draw_string(UI.title_font(), Vector2(at.x + 24, y + 20), str(p[0]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(p[1], _alpha))
		y += 32.0
		for l: Array in p[2]:
			y += _flow(l, Vector2(at.x + 24, y), wide - 48, fs, true)
		y += 8.0
