class_name KitTick
extends Control
## A tile that is empty until something is done; then it turns green and gets its tick.

var on := false
var _k := 0.0 ## the tick jumps in


func _init(done := false, px := 44.0) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(px, px * 1.1)
	on = done
	_k = 1.0
	set_process(false)


func turn(done: bool) -> void:
	if done != on:
		on = done
		_k = 0.0
		set_process(true)
		queue_redraw()


func _process(delta: float) -> void:
	_k = minf(_k + delta * 3.4, 1.0)
	queue_redraw()
	if _k >= 1.0:
		set_process(false)


func _draw() -> void:
	var ci := get_canvas_item()
	if not on:
		KitBox.stamp(ci, "slot", Rect2(1, 1, size.x - 2, size.y - 4))
		return
	var hop := 1.0 + 0.28 * sin(_k * PI) * (1.0 - _k * 0.4)
	KitBox.stamp(ci, "slot", Rect2(1, 1, size.x - 2, size.y - 4))
	KitBox.stamp(ci, "green_s", Rect2(size * 0.5 * (1.0 - hop), size * hop), Color(1, 1, 1, minf(_k * 4.0, 1.0)))
	Icons.draw(self, "check", Vector2(size.x * 0.5, size.y * 0.46), size.x * 0.72 * hop, Color(1, 1, 1, minf(_k * 4.0, 1.0)))
