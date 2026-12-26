class_name KitBar
extends Control
## How loud something is: eight blocks. Tap one or slide over them; left of the first one is silence.

signal changed(v: float)

const N := 8

var value := 0.0
var _held := false


func _init(v := 0.0) -> void:
	value = v
	custom_minimum_size = Vector2(320, 50)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_held = e.pressed
		if e.pressed:
			var i := _under(e.position.x)
			_put(0 if i == 1 and roundi(value * N) == 1 else i) # tapping the last block again switches it off
		accept_event()
	elif e is InputEventMouseMotion and _held:
		_put(_under(e.position.x))


func _under(x: float) -> int:
	return clampi(ceili((x - 9.0) / ((size.x - 18.0) / N)), 0, N)


func _put(i: int) -> void:
	if i == roundi(value * N):
		return
	value = i / float(N)
	queue_redraw()
	changed.emit(value)


func _draw() -> void:
	var ci := get_canvas_item()
	KitBox.stamp(ci, "track", Rect2(0, 3, size.x, size.y - 6))
	var w := (size.x - 18.0) / N
	for i in N:
		var on := i < roundi(value * N)
		KitBox.stamp(ci, "bar_on" if on else "bar_off", Rect2(9.0 + i * w + 1.5, 11, w - 3.0, size.y - 22))
