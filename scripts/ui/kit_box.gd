class_name KitBox
extends StyleBox
## A painted piece of the kit, stretched to any size: its corners stay as they are, only the middle
## grows. All pieces lie in one picture (assets/ui/kit.svg, made by tools/make_kit.py), so a whole
## menu costs the phone a single texture.

const PX := 2.0 ## pixels of the picture for one point of the screen

enum Grain { NONE, PLATE, FRAME }

static var _sheet: Texture2D

var piece := "gold"
var tint := Color.WHITE
var down := 0.0 ## how far the painting has sunk: a button under a finger
var gleam := 0.0 ## how strong the small light at the upper left is
var grain := Grain.NONE
var screws := 0 ## 2: one at each side, 4: one in every corner
var inset := 19.0 ## how far the screws are from the edge


static func make(name_: String, pad := Vector4(18, 8, 18, 16), gleam_ := 0.55) -> KitBox:
	var b := KitBox.new()
	b.piece = name_
	b.gleam = gleam_
	b.pad(pad)
	return b


## Room inside: left, top, right, bottom.
func pad(p: Vector4) -> void:
	content_margin_left = p.x
	content_margin_top = p.y
	content_margin_right = p.z
	content_margin_bottom = p.w


func _draw(ci: RID, rect: Rect2) -> void:
	var r := Rect2(rect.position + Vector2(0, down), rect.size - Vector2(0, down))
	stamp(ci, piece, r, tint)
	if grain == Grain.PLATE:
		_lines(ci, Rect2(r.position + Vector2(12, 7), r.size - Vector2(24, 24)), int(r.size.x * r.size.y / 2600.0), 26.0, 90.0)
	elif grain == Grain.FRAME:
		_lines(ci, Rect2(r.position + Vector2(34, 7), Vector2(r.size.x - 68, 11)), int(r.size.x / 150.0), 24.0, 80.0)
		_lines(ci, Rect2(r.position + Vector2(34, r.size.y - 31), Vector2(r.size.x - 68, 11)), int(r.size.x / 130.0), 24.0, 80.0)
		for x: float in [5.0, r.size.x - 19.0]:
			_lines(ci, Rect2(r.position + Vector2(x, 44), Vector2(14, r.size.y - 100)), int(r.size.y / 90.0), 7.0, 13.0)
	if gleam > 0.0 and r.size.x > 40.0:
		var w := clampf(r.size.x * 0.14, 12.0, 38.0)
		stamp(ci, "gleam", Rect2(r.position + Vector2(17 if r.size.x > 90.0 else 13, 4.6), Vector2(w, 5.0)), Color(1, 1, 1, gleam))
	if screws == 2:
		for x: float in [inset, r.size.x - inset]:
			stamp(ci, "screw", Rect2(r.position + Vector2(x - 7.5, (r.size.y - 8.0) * 0.5 - 8.0), Vector2(15, 16.5)))
	elif screws == 4:
		for x: float in [inset, r.size.x - inset]:
			for y: float in [inset + 1.0, r.size.y - inset - 12.0]:
				stamp(ci, "screw", Rect2(r.position + Vector2(x - 7.5, y - 8.0), Vector2(15, 16.5)))


## Paints a piece into rect; its soft shadow reaches a little further. Can be used in any _draw:
## KitBox.stamp(get_canvas_item(), "chip_green", rect)
static func stamp(ci: RID, name_: String, rect: Rect2, col := Color.WHITE) -> void:
	if _sheet == null:
		_sheet = load("res://assets/ui/kit.svg")
	var p: Array = KitMap.PIECES[name_]
	var s: Rect2 = p[0]
	var b: Vector4 = p[1]
	var o: Vector4 = p[2]
	var inner := s.size - Vector2(o.x + o.z, o.y + o.w)
	var tex := _sheet.get_rid()
	if b == Vector4.ZERO: # a small thing that has only one size
		var k := rect.size / inner
		RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(rect.position - Vector2(o.x, o.y) * k, s.size * k), tex, Rect2(s.position * PX, s.size * PX), col)
		return
	var kx := minf(1.0, rect.size.x / (b.x + b.z)) # smaller than its own borders: they shrink
	var ky := minf(1.0, rect.size.y / (b.y + b.w))
	var dx := [rect.position.x - o.x, rect.position.x + b.x * kx, rect.end.x - b.z * kx, rect.end.x + o.z]
	var dy := [rect.position.y - o.y, rect.position.y + b.y * ky, rect.end.y - b.w * ky, rect.end.y + o.w]
	var sx := _parts(s.position.x, o.x + b.x, inner.x - b.x - b.z, o.z + b.z, dx[2] - dx[1])
	var sy := _parts(s.position.y, o.y + b.y, inner.y - b.y - b.w, o.w + b.w, dy[2] - dy[1])
	for i in 3:
		for j in 3:
			var d := Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j])
			if d.size.x > 0.01 and d.size.y > 0.01:
				RenderingServer.canvas_item_add_texture_rect_region(ci, d, tex, Rect2(sx[i][0] * PX, sy[j][0] * PX, sx[i][1] * PX, sy[j][1] * PX), col, false, false) # may look beyond its edge, else one sees the seams


## Where the three parts begin in the picture and how long they are. If there is less room than the middle
## needs, only its middle is taken: squeezed together it would be blurred.
static func _parts(from: float, a: float, mid: float, b: float, room: float) -> Array:
	var m := clampf(room, 0.5, mid)
	return [[from, a], [from + a + (mid - m) * 0.5, m], [from + a + mid, b]]


## A few strokes of wood grain, light and dark. The same size always gets the same ones.
func _lines(ci: RID, area: Rect2, n: int, least: float, most: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(area.size.x * 7.0 + area.size.y * 131.0 + n)
	for i in n:
		var w := minf(r.randf_range(least, most), area.size.x)
		var at := area.position + Vector2(r.randf() * (area.size.x - w), roundf(r.randf() * area.size.y))
		RenderingServer.canvas_item_add_rect(ci, Rect2(at, Vector2(w, 2.0)), Color(1.0, 0.80, 0.55, 0.30) if i % 2 == 0 else Color(0.50, 0.20, 0.08, 0.22))
