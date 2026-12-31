class_name PicRow
extends Control
## A sentence of pictures (see Phrases) in one line. `paint` draws one into any other control.

const DARK := Color(0.23, 0.10, 0.07)
const HOP := 0.13 ## seconds between two pictures that hop

var pics: Array = []
var px := 60.0
var _t := 9.0 ## seconds since it was shown anew; each picture hops once


func _init(p: Array = [], size_ := 60.0) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)
	put(p, size_)


func put(p: Array, size_ := 0.0, hop := false) -> void:
	pics = p
	px = size_ if size_ > 0.0 else px
	custom_minimum_size = Vector2(wide(pics, px), px)
	size = custom_minimum_size
	if hop:
		_t = 0.0
		set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _t > pics.size() * HOP + 0.6:
		_t = 9.0
		set_process(false)
	queue_redraw()


func _draw() -> void: paint(self, pics, Vector2(0, size.y * 0.5), px, 1.0, _t)


## How wide one picture is, as part of its height.
static func _part(n: String) -> float:
	if n == ">":
		return 0.46
	if n == "+":
		return 0.36
	if n.begins_with("both_face"):
		return 1.42
	if n.begins_with("four_face"):
		return 2.5
	return 0.72 if n.begins_with("#") else 1.0


static func wide(p: Array, s: float) -> float:
	var w := 0.0
	for n: String in p:
		w += (_part(n) + 0.06) * s
	return maxf(w - 0.06 * s, 0.0)


## at: the left end, half way up. since: seconds since it was shown, for the hop
static func paint(on: CanvasItem, p: Array, at: Vector2, s: float, alpha := 1.0, since := 9.0) -> void:
	var x := at.x
	for i in p.size():
		var n: String = p[i]
		var w := _part(n) * s
		var u := clampf((since - i * HOP) / 0.42, 0.0, 1.0)
		if u > 0.0:
			one(on, n, Vector2(x + w * 0.5, at.y - sin(u * PI) * s * 0.22), s * (0.4 + 0.6 * minf(u * 2.6, 1.0)), alpha)
		x += w + 0.06 * s


static func one(on: CanvasItem, n: String, c: Vector2, s: float, alpha := 1.0) -> void:
	var tint := Color(1, 1, 1, alpha)
	if n == ">":
		Icons.draw(on, "right", c, s * 0.46, tint)
		return
	if n == "+":
		Icons.draw(on, "plus", c, s * 0.34, tint)
		return
	var a := n.split("/")
	if a[0] == "both_face":
		Icons.draw(on, "coral_face", c + Vector2(s * 0.23, 0), s * 0.96, tint)
		Icons.draw(on, "orange_face", c - Vector2(s * 0.23, 0), s * 0.96, tint)
		c.x += s * 0.2
	elif a[0] == "four_face":
		for i in 4:
			Icons.draw(on, TeamLogic.FOUR[3 - i] + "_face", c + Vector2(s * 0.50 * (1.5 - i), 0), s * 0.94, tint)
		c.x += s * 0.76
	elif a[0].begins_with("#"):
		number(on, a[0].substr(1), c, s * 0.62, alpha)
	else:
		Icons.draw(on, a[0], c, s, tint)
	if a.size() > 1:
		badge(on, a[1], c + Vector2(s * 0.29, s * 0.27), s * 0.54, alpha)


## A small sign on a picture: what one does with it, how many, right or wrong.
static func badge(on: CanvasItem, n: String, c: Vector2, s: float, alpha := 1.0) -> void:
	if n.begins_with("#"):
		number(on, n.substr(1), c, s, alpha)
		return
	if n in ["yes", "no"]:
		Icons.draw(on, n, c, s * 0.92, Color(1, 1, 1, alpha))
		return
	RoundKey.disc(on, c, s * 0.5, Color(DARK, alpha))
	RoundKey.disc(on, c, s * 0.5 - maxf(s * 0.07, 1.5), Color(UI.CREAM, alpha))
	Icons.draw(on, n, c, s * 0.76, Color(1, 1, 1, alpha))


static func number(on: CanvasItem, t: String, c: Vector2, s: float, alpha := 1.0) -> void:
	RoundKey.disc(on, c, s * 0.5, Color(DARK, alpha))
	RoundKey.disc(on, c, s * 0.5 - maxf(s * 0.08, 1.6), Color(UI.GOLD, alpha))
	UI.write(on, t, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)).grow(-s * 0.10), int(s * 0.62), Color(DARK, alpha))
