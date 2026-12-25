class_name InkScreen
extends CanvasLayer
## Ink that runs down the edges of the screen, in blocks. It lies over the picture and under all
## buttons and texts, and leaves the middle free. Only the phone whose explorer was hit shows it.

const DARK := Color(0.09, 0.05, 0.19)
const EDGE := Color(0.25, 0.13, 0.46)
const SHINE := Color(0.46, 0.30, 0.78)

var _page := Control.new()
var _k := 0.0 ## how much of it is there
var _age := 0.0
var _way: Array = [] ## of each strip: [how far it reaches, when it starts, how fast it runs]


func _init() -> void:
	layer = 0 # the buttons and texts lie on 1
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_ink)
	add_child(_page)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 90:
		_way.append([r.randf_range(0.35, 1.0), r.randf_range(0.0, 0.35), r.randf_range(0.6, 1.2)])
	visible = false


## age: seconds since the hit, lasts: how long it stays; an age below 0 is none.
func show_ink(age: float, lasts: float) -> void:
	_age = age
	_k = clampf(age / 0.12, 0.0, 1.0) * clampf((lasts - age) / 0.9, 0.0, 1.0) if age >= 0.0 and age < lasts else 0.0
	visible = _k > 0.0
	if visible:
		_page.queue_redraw()


## How far the ink reaches from the edge at this place, 0 to 1 of the most it may.
func _reach(i: int) -> float:
	var w: Array = _way[i % _way.size()]
	return clampf((_age - float(w[1])) * 5.0, 0.0, 1.0) * float(w[0]) * _k


func _draw_ink() -> void:
	for q: Array in blocks(_page.size): # [place, colour]
		_page.draw_rect(q[0], q[1])


## Every block of it on a screen of this size.
func blocks(s: Vector2) -> Array:
	var out := []
	var u := maxf(s.y / 30.0, 12.0)
	var wide := int(ceilf(s.x / u))
	var high := int(ceilf(s.y / u))
	for i in wide: # it runs down from the upper edge, more to the sides than in the middle
		var side := absf((i + 0.5) / wide * 2.0 - 1.0)
		var most := lerpf(1.2, 7.6, pow(side, 2.2))
		var w: Array = _way[(i * 7 + 3) % _way.size()]
		var run := 1.0 + 0.55 * minf(_age * float(w[2]) * 0.4, 1.0)
		_strip(out, Vector2(i * u, 0), Vector2(0, 1), int(roundf(_reach(i * 7 + 3) * most * run)), u)
	for i in high: # and in from both sides, a little
		for left: bool in [true, false]:
			var n := i * 5 + (0 if left else 31)
			var most := 4.4 * (1.0 - 0.45 * float(i) / high)
			_strip(out, Vector2(0.0 if left else s.x - u, i * u), Vector2(1 if left else -1, 0), int(roundf(_reach(n) * most)), u)
	return out


func _strip(out: Array, from: Vector2, way: Vector2, n: int, u: float) -> void:
	for k in n:
		var last := k == n - 1
		var at := from + way * u * k
		out.append([Rect2(at, Vector2(u + 0.6, u + 0.6)), Color(EDGE if last else DARK, 0.96)])
		if last and n > 2:
			out.append([Rect2(at + Vector2(u, u) * 0.22, Vector2(u, u) * 0.26), Color(SHINE, 0.9)])
