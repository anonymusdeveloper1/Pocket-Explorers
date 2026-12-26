class_name PicTile
extends KitButton
## A tile of the kit with a whole picture sentence instead of one picture, and a short word below it.

var pics: Array = []


func _init(pics_: Array, word: String, kind_ := "paper", least := Vector2(118, 112), px := 15) -> void:
	super(word, kind_, px, least)
	pics = pics_
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var sunk := get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED
	var face := Rect2(0, lip if sunk else 0.0, size.x, size.y - lip)
	var px := get_theme_font_size("font_size")
	var line := px * 1.35
	var s := minf(face.size.y - line - 16.0, 88.0)
	while PicRow.wide(pics, s) > size.x - 18.0 and s > 20.0:
		s -= 1.0
	PicRow.paint(self, pics, Vector2((size.x - PicRow.wide(pics, s)) * 0.5, face.position.y + 7.0 + (face.size.y - line - 12.0) * 0.5), s)
	_word(Rect2(7, face.end.y - line - 6.0, size.x - 14, line), px)
