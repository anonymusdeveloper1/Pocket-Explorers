class_name FirstSteps
extends Control
## The first steps, without words: in the first game a see-through hand shows how to walk, how to look around, how to
## jump, how to use the hand button when it lights up for the first time, and where the help is. Each one goes away as
## soon as you have done it once, or when you close it, and never comes back (Settings.lessons).

## name, when it may be shown first (seconds of the game), picture, keys for a computer
const LESSONS := [["use", 0.0, "hold", "E"], ["walk", 1.0, "run", "W A S D"], ["look", 4.0, "look", "MOUSE"], ["jump", 6.0, "jump", "SPACE"], ["gear", 0.0, "aim", "F"], ["help", 14.0, "bulb", "N"]]

var level: Level
var controls: TouchControls
var compass: TaskCard
var cross := Vector2.INF ## its small cross, for fingers
var _now := ""
var _t := 0.0
var _alpha := 0.0
var _done := 0.0 ## how much of it you have done already
var _turned := Vector2.ZERO
var _rest := 0.0


func _init(l: Level, c: TouchControls) -> void:
	level = l
	controls = c
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func skip() -> void:
	_learned()
	Sfx.play("close")


func _learned() -> void:
	if _now != "" and not _now in Settings.lessons:
		Settings.lessons.append(_now)
		Settings.save()
	_now = ""
	_rest = 0.8


## The first one that is still open and makes sense at this moment.
func _next() -> String:
	if level.has_meta("bot") or level.done or not level.started or level.me().down or level.me().aim_on or Settings.lessons.size() >= LESSONS.size():
		return ""
	for q: Array in LESSONS:
		if q[0] in Settings.lessons or level.clock < q[1]:
			continue
		match q[0]:
			"use":
				if controls._label == "" or controls._label in ["READ", "HIGH FIVE", "CLAP", "PET"] or level.me().holding != "":
					continue
			"gear":
				if controls._gear_word == "":
					continue
			"walk", "look", "jump":
				if level.fighting() or level.me().mount or level.me().cling:
					continue
			"help":
				if Settings.tip_seen or compass == null or compass.covered > 0.1 or level.fighting():
					continue
		return q[0]
	return ""


func _process(delta: float) -> void:
	_t += delta
	_rest -= delta
	_watch(delta)
	if _now == "use" and controls._label == "" or _now == "gear" and controls._gear_word == "": # you have walked away from it
		_now = ""
	var n := _next() if _rest <= 0.0 else ""
	if n != _now and (_now == "" or n == "use" or n == "gear" or n == ""):
		_now = n
		_t = 0.0
		_done = 0.0
		_turned = Vector2(level.cam_yaw, level.cam_tilt)
	_alpha = move_toward(_alpha, 1.0 if _now != "" and _t > 0.25 else 0.0, delta * 4.0)
	queue_redraw()


## Have you done it?
func _watch(delta: float) -> void:
	var p := level.me()
	match _now:
		"walk":
			if p.move.length() > 0.3:
				_done += delta
			if _done > 0.7:
				_learned()
		"look":
			if absf(level.cam_yaw - _turned.x) + absf(level.cam_tilt - _turned.y) > 0.22:
				_learned()
		"jump":
			if p.jump_held:
				_learned()
		"use":
			if controls._use_id >= 0 or controls._keys_use:
				_learned()
		"gear":
			if controls._gear_id >= 0 or controls._keys_gear:
				_learned()
		"help":
			if Settings.tip_seen:
				_learned()


func _draw() -> void:
	cross = Vector2.INF
	if _alpha <= 0.01 or _now == "":
		return
	var a := _alpha * 0.92
	var k := fmod(_t, 2.4) / 2.4
	var on := smoothstep(0.0, 0.10, k) * (1.0 - smoothstep(0.86, 1.0, k)) # the hand comes and goes
	var hand := Vector2.ZERO
	var at := Vector2.ZERO
	match _now:
		"walk": # drags the stick to the right and up
			at = controls._stick_center()
			var to := at + Vector2(72, -30)
			_trail(at, to, a)
			hand = at.lerp(to, smoothstep(0.18, 0.62, k))
		"look":
			at = Vector2(size.x * (0.40 if Settings.left_handed else 0.60), size.y * 0.72)
			var from := at - Vector2(92, -16)
			var to := at + Vector2(92, -16)
			_trail(from, to, a, true)
			hand = from.lerp(to, 0.5 - 0.5 * cos(k * TAU))
			on = 1.0
		_: # taps a button
			at = {"jump": controls._jump_center(), "use": controls._use_center(), "gear": controls._gear_center(), "help": compass.position + TaskCard.COMPASS}[_now]
			var push := smoothstep(0.30, 0.42, k) * (1.0 - smoothstep(0.62 if _now != "use" else 0.80, 0.90, k))
			hand = at + Vector2(16, 26) * (1.0 - push)
			on = 1.0
			RoundKey.wave(self, at, 62.0 if _now != "use" else 82.0, UI.GOLD, (1.0 - fmod(_t * 1.1, 1.0)) * a)
	var s := 92.0
	Icons.draw(self, "point", hand + Vector2(s * 0.16, s * 0.44), s, Color(1, 1, 1, a * maxf(on, 0.0)))
	_bubble(at, a)


## Points from where the finger comes to where it goes.
func _trail(from: Vector2, to: Vector2, a: float, both := false) -> void:
	var d := (to - from).normalized()
	for i in 6:
		RoundKey.disc(self, from.lerp(to, (i + 0.5) / 6.0), 6.0, Color(1, 1, 1, 0.55 * a))
	var o := Vector2(-d.y, d.x)
	for e: Array in [[to, d]] + ([[from, -d]] if both else []):
		draw_colored_polygon(PackedVector2Array([e[0] + e[1] * 32.0, e[0] + e[1] * 8.0 + o * 17.0, e[0] + e[1] * 8.0 - o * 17.0]), Color(1, 1, 1, 0.85 * a))


## What it does, as a picture, with a small cross. On a computer also the key.
func _bubble(at: Vector2, a: float) -> void:
	var q: Array = LESSONS.filter(func(l): return l[0] == _now)[0]
	var keys: String = q[3] if not OS.has_feature("mobile") else ""
	var pics: Array = {"walk": ["run"], "look": ["look"], "jump": ["jump"], "use": [Phrases.button(controls._label)], "gear": [level.me().gear if level.me().gear != "" else "aim"], "help": ["compass", ">", "bulb"]}[_now]
	var px := 54.0
	var w := PicRow.wide(pics, px)
	var kw := UI.title_font().get_string_size(keys, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 14.0 if keys != "" else 0.0
	var box := Vector2(w + kw + 62.0, 72.0)
	var up := {"walk": 172.0, "look": 128.0, "jump": 138.0, "use": 168.0, "gear": 138.0, "help": -186.0}[_now] as float
	var r := Rect2(Vector2(clampf(at.x - box.x * 0.5, 14.0, size.x - box.x - 14.0), clampf(at.y - up, 14.0, size.y - box.y - 14.0)), box)
	KitBox.stamp(get_canvas_item(), "paper", r, Color(1, 1, 1, a))
	PicRow.paint(self, pics, r.position + Vector2(14, 32), px, a, _t)
	if keys != "":
		UI.write(self, keys, Rect2(r.position + Vector2(w + 18.0, 0), Vector2(kw, 62)), 17, Color(UI.INK, a))
	cross = r.position + Vector2(box.x - 22.0, 20.0)
	RoundKey.cross(self, cross, 12.0, Color(0.45, 0.24, 0.14), a)
