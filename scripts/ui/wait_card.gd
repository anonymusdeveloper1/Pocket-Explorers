class_name WaitCard
extends Control
## Two phones and the line between them. While one is away, small dots run from yours toward it and it stays grey;
## as soon as it is back, it lights up and gets its tick.

const WIDE := 430.0
const HIGH := 158.0

var mine := "orange" ## whose head is on your phone...
var theirs := "coral" ## ...and on the other one
var back := false
var _t := 0.0
var _hop := 0.0


func _init(mine_: String, theirs_: String) -> void:
	mine = mine_
	theirs = theirs_
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(WIDE, HIGH)
	size_flags_horizontal = SIZE_SHRINK_CENTER


func found() -> void:
	if not back:
		back = true
		_hop = 1.0


func _process(delta: float) -> void:
	_t += delta
	_hop = maxf(_hop - delta * 1.8, 0.0)
	queue_redraw()


func _draw() -> void:
	var y := HIGH * 0.5
	var a := Vector2(66, y)
	var b := Vector2(WIDE - 66, y)
	for i in 6: # the line
		var x := a.x + 62.0 + i * (b.x - a.x - 124.0) / 5.0
		var on := fposmod(_t * 5.0 - i, 9.0) < 2.4
		var c := UI.TEAL if back or on else Color(UI.WOOD_D, 0.22)
		draw_circle(Vector2(x, y), 8.5 if on and not back else 6.5, c, true, -1.0, true)
	_phone(a, mine, 1.0, 0.0)
	var up := sin(_hop * PI) * 14.0
	_phone(b, theirs, 1.0 if back else 0.42, up)
	if back:
		Icons.draw(self, "check", b + Vector2(40, 50 - up), 50)
	else:
		Icons.draw(self, "wifi_off", b + Vector2(40, 48 + sin(_t * 3.0) * 2.0), 52)


func _phone(c: Vector2, who: String, light: float, up: float) -> void:
	c.y -= up
	Icons.draw(self, "phone", c, 142, Color(1, 1, 1, lerpf(0.55, 1.0, light)))
	Icons.draw(self, who + "_head", c - Vector2(0, 7), 50, Color(light, light, light, lerpf(0.6, 1.0, light)))
