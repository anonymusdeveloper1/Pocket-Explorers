class_name WayStrip
extends Control
## The way through a challenge as round pictures: stage 1, 2, 3 and the boss at the end.

## Where the boss looks out of the fourth photograph: middle across, middle down, size (parts of the height).
const FACES := {"creek": [0.46, 0.51, 0.50], "switchworks": [0.50, 0.46, 0.50], "lighthouse": [0.50, 0.45, 0.44], "floodworks": [0.43, 0.31, 0.46], "skyrail": [0.475, 0.36, 0.56], "grove": [0.43, 0.48, 0.54], "mine": [0.505, 0.47, 0.38], "observatory": [0.52, 0.63, 0.42], "cliff": [0.50, 0.38, 0.38], "falls": [0.505, 0.43, 0.42], "clockwork": [0.52, 0.51, 0.40], "tree": [0.48, 0.47, 0.42], "giant": [0.53, 0.42, 0.42]}

var px := 92.0
var gap := 46.0
var _n := 0
var _front: Control
var _ticks: Array[KitTick] = []


func _init(id: String, px_ := 92.0, gap_ := 46.0, done := 0) -> void:
	px = px_
	gap = gap_
	mouse_filter = MOUSE_FILTER_IGNORE
	for k in 4:
		var at := "res://assets/ui/photos/%s_%d.webp" % [id, k + 1]
		if not ResourceLoader.exists(at):
			continue
		var p := UI.photo(ChallengeBook.small(at), Vector2(px, px), px * 0.5, "") if k < 3 else boss(id, px)
		p.position = Vector2(_n * (px + gap), 6)
		add_child(p)
		_n += 1
	custom_minimum_size = Vector2(_n * px + (_n - 1) * gap, px + 30)
	_front = Control.new()
	_front.mouse_filter = MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	for i in done:
		var t := UI.check_tile(true, px * 0.42)
		t.position = Vector2(i * (px + gap) + px * 0.70, -2)
		add_child(t)
		_ticks.append(t)


static func view(id: String, k: int) -> Texture2D:
	var p := "res://assets/ui/photos/%s_%d.webp" % [id, k + 1]
	return load(p) if ResourceLoader.exists(p) else null


## The boss's head, cut round: photographed on its own if there is such a picture, else out of the photo of the fight.
static func boss(id: String, px_: float) -> Control:
	var own := "res://assets/ui/things/boss_%s.webp" % id
	if ResourceLoader.exists(own):
		var c := Control.new()
		c.custom_minimum_size = Vector2(px_, px_)
		c.size = c.custom_minimum_size
		c.mouse_filter = MOUSE_FILTER_IGNORE
		var t: Texture2D = load(own)
		c.draw.connect(func():
			c.draw_circle(c.size * 0.5, px_ * 0.5, Color(0.33, 0.20, 0.45), true, -1.0, true)
			c.draw_circle(c.size * 0.5 + Vector2(0, px_ * 0.10), px_ * 0.36, Color(0.55, 0.36, 0.72), true, -1.0, true)
			c.draw_texture_rect(t, Rect2(Vector2(px_, px_) * 0.06, Vector2(px_, px_) * 0.88), false))
		return c
	var a := AtlasTexture.new()
	a.atlas = view(id, 3)
	var s := a.atlas.get_size()
	var f: Array = FACES.get(id, [0.5, 0.45, 0.5])
	var w: float = s.y * f[2]
	a.region = Rect2(s.x * f[0] - w * 0.5, s.y * f[1] - w * 0.5, w, w)
	return round_piece(a, px_)


## A piece of a bigger picture, cut round. The shader needs places inside the piece, so it is drawn by hand.
static func round_piece(a: AtlasTexture, px_: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px_, px_)
	c.size = c.custom_minimum_size
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var full := a.atlas.get_size()
		for i in 48:
			var d := Vector2.from_angle(TAU * i / 48.0) * 0.5 + Vector2(0.5, 0.5)
			pts.append(d * px_)
			uvs.append((a.region.position + d * a.region.size) / full)
		c.draw_colored_polygon(pts, Color.WHITE, uvs, a.atlas))
	return c


func _draw() -> void:
	for i in _n - 1: # dots from one to the next
		for k in 4:
			var x := (i + 1) * px + i * gap + (k + 0.5) * gap / 4.0
			draw_circle(Vector2(x, 6 + px * 0.5), 3.6, Color(0.55, 0.30, 0.14), true, -1.0, true)


func _draw_front() -> void:
	for i in _n:
		var c := Vector2(i * (px + gap) + px * 0.5, 6 + px * 0.5)
		var last := i == 3
		_front.draw_arc(c, px * 0.5 + 1.0, 0, TAU, 64, UI.WOOD_D, 9.0, true)
		_front.draw_arc(c, px * 0.5 + 1.0, 0, TAU, 64, UI.GOLD if last else UI.WOOD, 4.6, true)
		_front.draw_arc(c, px * 0.5 + 1.8, PI * 1.05, PI * 1.95, 40, Color(1, 1, 1, 0.45), 1.8, true)
		var foot := c + Vector2(0, px * 0.5 + 4)
		if last:
			Icons.draw(_front, "crown", foot + Vector2(0, -1), 40)
		else:
			KitBox.stamp(_front.get_canvas_item(), "chip_gold", Rect2(foot - Vector2(17, 16), Vector2(34, 33)))
			UI.write(_front, str(i + 1), Rect2(foot - Vector2(17, 16), Vector2(34, 32)), 19, UI.INK, Color(1, 1, 1, 0.5))
