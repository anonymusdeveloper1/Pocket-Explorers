class_name Glyphs
## Seven symbols, each with its own shape and colour, drawn from the same 5x5
## bitmap on signs, crates and the notebook.

const NAMES := ["Square", "Cross", "Trio", "Diamond", "Ring", "Stairs", "Bars"]
const COLORS := [Color(1.0, 0.76, 0.12), Color(0.70, 0.40, 0.96), Color(0.14, 0.80, 0.74), Color(0.98, 0.38, 0.36), Color(0.28, 0.58, 1.0), Color(0.46, 0.84, 0.22), Color(0.96, 0.94, 0.90)]
const BITS := ["1111111111111111111111111", "0010000100111110010000100", "1101111011000000111001110", "0010001110111110111000100", "0111011011100011101101110", "1000011000111001111011111", "1101111011110111101111011"]


## Boxes for a flat symbol facing +Z.
static func boxes(k: int, at: Vector3, size: float, depth := 0.08, glow := true) -> Array:
	var out := []
	var u := size / 5.0
	for y in 5:
		var x := 0
		while x < 5:
			if BITS[k][y * 5 + x] == "1":
				var n := 1
				while x + n < 5 and BITS[k][y * 5 + x + n] == "1":
					n += 1
				out.append([at + Vector3((x + n * 0.5 - 2.5) * u, (2.0 - y) * u, 0), Vector3(u * n, u, depth), COLORS[k], glow])
				x += n
			else:
				x += 1
	return out


static func node(k: int, size: float, depth := 0.08) -> MeshInstance3D:
	return Vox.node(boxes(k, Vector3.ZERO, size, depth), 0.0)


static func draw(ci: CanvasItem, k: int, c: Vector2, size: float) -> void:
	var u := size / 5.0
	for y in 5:
		for x in 5:
			if BITS[k][y * 5 + x] == "1":
				ci.draw_rect(Rect2(c + Vector2(x - 2.5, y - 2.5) * u, Vector2(u + 0.6, u + 0.6)), COLORS[k].darkened(0.08))


static func label(text: String, size := 0.42, col := Color(1, 0.97, 0.87)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UI.title_font()
	l.font_size = 64
	l.pixel_size = size / 64.0
	l.outline_size = 18
	l.modulate = col
	l.outline_modulate = Color(0.07, 0.16, 0.20)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.shaded = false
	return l
