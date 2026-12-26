class_name KitToggle
extends BaseButton
## A switch with a knob that slides over: green with a tick is on, brown is off.

var _k := 0.0


func _init(on := false) -> void:
	toggle_mode = true
	button_pressed = on
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(104, 50)
	_k = 1.0 if on else 0.0
	toggled.connect(func(_on: bool):
		Sfx.play("click")
		set_process(true))


func _process(delta: float) -> void:
	var to := 1.0 if button_pressed else 0.0
	_k = move_toward(_k, to, delta * 7.0)
	queue_redraw()
	if _k == to:
		set_process(false)


func _draw() -> void:
	var ci := get_canvas_item()
	var k := smoothstep(0.0, 1.0, _k)
	var r := Rect2(0, (size.y - 40.0) * 0.5, size.x, 40)
	KitBox.stamp(ci, "switch_off", r)
	KitBox.stamp(ci, "switch_on", r, Color(1, 1, 1, k))
	Icons.draw(self, "check", Vector2(29, size.y * 0.5), 26, Color(1, 1, 1, k))
	var knob := Rect2(lerpf(-1.0, size.x - 47.0, k), size.y * 0.5 - 24.0, 48, 49)
	KitBox.stamp(ci, "paper_s", knob)
	KitBox.stamp(ci, "gold_s", knob, Color(1, 1, 1, k))
