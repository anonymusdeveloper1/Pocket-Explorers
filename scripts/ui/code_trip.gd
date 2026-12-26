class_name CodeTrip
extends Control
## How a friend gets in, without words: the code travels from your phone to theirs.

var code := ""
var _t := 0.0


func _init(c := "") -> void:
	code = c
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(560, 92)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	KitBox.stamp(get_canvas_item(), "glass", Rect2(Vector2.ZERO, size))
	var mid := size.y * 0.5
	var a := Vector2(46, mid)
	var b := Vector2(size.x - 46, mid)
	var k := fmod(_t * 0.42, 1.25)
	var there := k >= 1.0
	for i in 15: # a dotted way, the dots run along it
		var x := lerpf(a.x + 44, b.x - 44, fmod(i / 15.0 + _t * 0.06, 1.0))
		draw_circle(Vector2(x, mid + 10), 3.2, Color(UI.CREAM, 0.42), true, -1.0, true)
	Icons.draw(self, "phone", a, 80)
	Icons.draw(self, "camp", a + Vector2(0, -3), 29)
	var hop := absf(sin((k - 1.0) * 4.0 * PI)) * 5.0 if there else 0.0
	Icons.draw(self, "phone", b - Vector2(0, hop), 80)
	Icons.draw(self, "yes" if there else "radio", b - Vector2(0, 3 + hop), 29)
	for w: Vector2 in [a + Vector2(48, -24), b + Vector2(-48, -24)]: # both in the same Wi-Fi
		Icons.draw(self, "wifi", w, 38)
	var f := UI.title_font()
	var w := f.get_string_size(code, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 34.0
	var go := smoothstep(0.0, 1.0, clampf(k * 1.25 - 0.12, 0.0, 1.0))
	var x := lerpf(a.x + 40 + w * 0.5, b.x - 40 - w * 0.5, go)
	var fade := clampf(k * 9.0, 0.0, 1.0) * (1.0 - clampf((k - 1.0) * 9.0, 0.0, 1.0))
	var r := Rect2(x - w * 0.5, mid - 9 - 7.0 * sin(go * PI), w, 42)
	KitBox.stamp(get_canvas_item(), "chip_gold", r, Color(1, 1, 1, fade))
	UI.write(self, code, r, 24, Color(UI.INK, fade), Color(1, 1, 1, 0.5 * fade))
