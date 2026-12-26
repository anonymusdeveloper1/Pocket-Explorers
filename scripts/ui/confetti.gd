class_name Confetti
extends Control
## Small coloured blocks that rain down for a few seconds when a challenge is won.

const COLORS := [Color("ffc22e"), Color("17bda7"), Color("f7665c"), Color("a06be0"), Color("ff8c1a"), Color("35c98a"), Color("fff0c9")]
const LAST := 6.5

var _t := 0.0
var _bits := [] ## [x, start, speed, swing, turn, size, colour]


func _init(n := 60) -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in n:
		_bits.append([randf(), randf() * 2.6, randf_range(150.0, 290.0), randf_range(10.0, 42.0), randf_range(-5.0, 5.0), randf_range(7.0, 14.0), COLORS[i % COLORS.size()]])


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t > LAST:
		queue_free()


func _draw() -> void:
	var fade := clampf((LAST - _t) * 1.2, 0.0, 1.0)
	for b: Array in _bits:
		var t: float = _t - b[1]
		if t < 0.0:
			continue
		var y: float = -20.0 + t * b[2]
		if y > size.y + 20.0:
			continue
		var a: float = t * b[4]
		var s: float = b[5]
		draw_set_transform(Vector2(b[0] * size.x + sin(t * 2.2 + b[1] * 5.0) * b[3], y), a, Vector2(1.0, 0.35 + 0.65 * absf(cos(t * 3.1 + b[1])))) # it tumbles
		draw_rect(Rect2(-s * 0.5, -s * 0.5, s, s), Color(b[6], fade))
	draw_set_transform(Vector2.ZERO)
