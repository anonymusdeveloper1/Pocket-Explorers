class_name Toast
extends Control
## A short message in the middle: its pictures, then the words. A tap closes it.

const PX := 46.0

var text := ""
var pics: Array = []
var _since := 9.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	modulate.a = 0.0


func put(t: String, p: Array) -> void:
	t = Cast.tell(t)
	text = t
	pics = p
	_since = 0.0
	var w := UI.body_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var row := PicRow.wide(pics, PX)
	if row > 0.0 and row + w > 560.0: # the words go below the pictures
		size = Vector2(maxf(row, w) + 78.0, PX + 50.0)
	else:
		size = Vector2(row + (14.0 if row > 0.0 else 0.0) + w + 78.0, PX + 22.0 if row > 0.0 else 48.0)
	modulate.a = 1.0
	queue_redraw()


func cross() -> Vector2: return Vector2(size.x - 28.0, size.y * 0.5 - 3.0)


func _process(delta: float) -> void:
	if _since < 3.0:
		_since += delta
		queue_redraw()


func _draw() -> void:
	KitBox.stamp(get_canvas_item(), "navy", Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.94))
	var row := PicRow.wide(pics, PX)
	var two := size.y > PX + 30.0
	PicRow.paint(self, pics, Vector2(20, 8.0 + PX * 0.5), PX, 1.0, _since)
	var at := Vector2(20, PX + 28.0) if two else Vector2(20.0 + (row + 14.0 if row > 0.0 else 0.0), size.y * 0.5 + 3.0)
	draw_string(UI.body_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.CREAM)
	RoundKey.cross(self, cross(), 13.0, Color(0.13, 0.36, 0.41))
