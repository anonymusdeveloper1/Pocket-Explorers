class_name Glyphs
## Seven symbols, each with its own shape and colour, drawn from the same 5x5
## bitmap on signs, crates and the cards.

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


## Words and small pictures side by side, always turned to the camera. A String is the name of an icon (with a - in
## front it is mirrored), [text] or [text, colour] is written. Fills `into` anew.
static func row(into: Node3D, parts: Array, size := 0.6, col := Color(1, 0.97, 0.87)) -> void:
	for c in into.get_children():
		into.remove_child(c)
		c.queue_free()
	var wide := []
	var all := size * 0.14 * (parts.size() - 1)
	for p: Variant in parts:
		wide.append(UI.title_font().get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * size * 0.9 / 64.0 if p is Array else size)
		all += wide[-1]
	var x := -all * 0.5
	for i in parts.size():
		var at: float = x + wide[i] * 0.5
		x += wide[i] + size * 0.14
		if parts[i] is Array:
			var l := label(parts[i][0], size * 0.9, parts[i][1] if parts[i].size() > 1 else col)
			l.offset = Vector2(at / l.pixel_size, 0)
			into.add_child(l)
			continue
		var s := Sprite3D.new()
		s.flip_h = (parts[i] as String).begins_with("-")
		s.texture = Icons.tex((parts[i] as String).trim_prefix("-"))
		if s.texture:
			s.pixel_size = size / maxf(s.texture.get_width(), s.texture.get_height())
		s.offset = Vector2(at / s.pixel_size, 0)
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.shaded = false
		into.add_child(s)


## An arrow lying flat, a good half metre long, for buttons that move something that way.
static func arrow(way: Vector3, col: Color, size := 0.56) -> MeshInstance3D:
	var n := Vox.node([[Vector3(0, 0, 0.17), Vector3(0.28, 0.14, 0.66), col, true], [Vector3(0, 0, -0.14), Vector3(1.0, 0.14, 0.24), col, true], [Vector3(0, 0, -0.32), Vector3(0.62, 0.14, 0.18), col, true], [Vector3(0, 0, -0.46), Vector3(0.26, 0.14, 0.14), col, true]].map(func(q): return [q[0] * size, q[1] * size, q[2], true]), 0.0)
	n.rotation.y = atan2(-way.x, -way.z)
	return n


## A small tower of stones, the upper or the lower ones in colour.
static func tower(of: int, n: int, upper: bool, col: Color) -> MeshInstance3D:
	var b := []
	for i in of:
		var on := i >= of - n if upper else i < n
		b.append([Vector3(0, (i - (of - 1) * 0.5) * 0.21, 0), Vector3(0.54 if on else 0.44, 0.16, 0.36), col if on else Color(0.40, 0.42, 0.50)])
	var out := Vox.node(b, 0.03)
	out.set_meta("sign", true)
	return out
