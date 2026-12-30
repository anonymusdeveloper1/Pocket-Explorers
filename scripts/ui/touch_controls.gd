class_name TouchControls
extends Control
## Left thumb: stick. Right thumb: jump and the context action. Dragging the
## empty right side turns the camera. A short tap anywhere else points at things,
## on the left side too: there a touch only becomes the stick once it is dragged. Explorers with a tool get one more button:
## tap it to use the tool, or hold it and push the stick (or drag) to aim first.
## Keyboard works too: WASD, Space, E, F for the tool, Q, Esc.
## Every button shows a picture of what it does; the word below it is small.

signal pause_pressed
signal book_pressed ## compass card tapped
signal ask_pressed ## companion button
signal close_pressed ## key X: closes whatever is open

const DEAD := 0.12
const TAP_TIME := 450 ## ms; longer touches are not a tap
const REACH := 84.0 ## the thumb never has to come back further than this: the stick goes along with it
const PULL := 22.0 ## so far a thumb slides off a button before it turns the camera
const TAP_MOVE := 16.0 ## a finger always wobbles a little

var level: Level
var _stick_id := -1
var _stick_home := Vector2.ZERO
var _stick_at := Vector2.ZERO
var _knob := Vector2.ZERO
var _maybe_id := -1 ## touch on the left side: a tap, or the start of a drag
var _maybe_from := Vector2.ZERO
var _maybe_time := 0
var _jump_id := -1
var _use_id := -1
var _gear_id := -1
var _gear_from := Vector2.ZERO
var _gear_word := ""
var _gear_pulse := 0.0
var _gear_scale := 0.8
var _keys_gear := false
var _key_from := {} ## finger on the jump or hand button -> where it came down; once it has slid away, INF
var _aimed := Vector2.ZERO ## how far a finger has moved since the last picture while aiming
var _look_id := -1
var _look_from := Vector2.ZERO
var _look_time := 0
var blocked := Rect2() ## an open menu; touches there are not for the level
var _keys_use := false
var _label := ""
var _pulse := 0.0
var _use_scale := 0.0
var meant := "" ## this button would help now: use, gear or jump. It sends out rings
var _last := "hold" ## the picture on the hand button; it stays while the button fades
var _keys := {} ## the round buttons by name
var _pad: Control ## the ring round the stick
var _pad_look := []
var later := {} ## buttons that are not there yet: the tutorial brings them in one after the other
var _busy := false ## something moves in the drawing on top
var _m := Vector4.ZERO
var zones := Callable() ## what can be closed or opened: [place, what to do, at once or only on a short tap]
var _taps := {} ## finger -> what a short tap with it closes or opens


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_m = UI.safe_margins(get_viewport())
	_pad = Control.new()
	_pad.mouse_filter = MOUSE_FILTER_IGNORE
	_pad.draw.connect(_draw_pad)
	_pad.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_pad)
	for q: Array in [["knob", 45.0], ["jump", 59.0], ["gear", 58.0], ["pause", 42.0], ["pin", 42.0], ["ask", 42.0], ["use", 80.0]]:
		_keys[q[0]] = RoundKey.new(q[1])
		add_child(_keys[q[0]])
	_keys.ask.badge = "bulb"


func _side(x: float) -> float:
	return size.x - x if Settings.left_handed else x


func _stick_center() -> Vector2: return Vector2(_side(_m.x + 142.0), size.y - 138.0)
func _use_center() -> Vector2: return Vector2(_side(size.x - _m.z - 118.0), size.y - 158.0)
func _jump_center() -> Vector2: return Vector2(_side(size.x - _m.z - 270.0), size.y - 104.0)
func _gear_center() -> Vector2: return Vector2(_side(size.x - _m.z - 268.0), size.y - 256.0)
## Where the thumbs are: nothing to read may be drawn there. [center, radius]
func busy() -> Array:
	var out := [[_stick_center(), 98.0], [_use_center(), 82.0], [_jump_center(), 60.0]]
	return out + [[_gear_center(), 60.0]] if level.me().gear != "" else out


func _pause_center() -> Vector2: return Vector2(size.x - _m.z - 74.0, 76.0)
func _ping_center() -> Vector2: return Vector2(size.x - _m.z - 74.0, 188.0)


func _input(e: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_press(e.index, e.position)
		else:
			if e.index == _look_id and _is_tap(_look_from, e.position, _look_time) or e.index == _maybe_id and _is_tap(_maybe_from, e.position, _maybe_time):
				if _taps.has(e.index):
					_taps[e.index].call() # something to close was under the finger
				else:
					level.ping_at(e.position) # a short tap points at things
			_taps.erase(e.index)
			_release(e.index)
	elif e is InputEventScreenDrag:
		if e.index == _maybe_id and e.position.distance_to(_maybe_from) > TAP_MOVE and _stick_id < 0:
			_stick_id = _maybe_id # dragged: now the stick comes to the thumb
			_stick_home = _maybe_from
			_maybe_id = -1
		if e.index == _stick_id:
			_stick_at = e.position
			if _stick_at.distance_to(_stick_home) > REACH:
				_stick_home = _stick_at + (_stick_home - _stick_at).normalized() * REACH
		elif level.me().aim_on and (e.index == _gear_id or e.index == _look_id):
			_aimed += e.relative
		elif _key_from.has(e.index): # the same thumb jumps and looks round
			if _key_from[e.index] == Vector2.INF:
				level.turn_camera(e.relative)
			elif e.position.distance_to(_key_from[e.index]) > PULL:
				_key_from[e.index] = Vector2.INF
		elif e.index == _gear_id:
			var d: Vector2 = e.position - _gear_from
			if d.length() > 26.0 and level.me().aiming:
				level.me().aim_dir = (0 if d.x > 0 else 1) if absf(d.x) > absf(d.y) else (2 if d.y < 0 else 3)
		elif e.index == _look_id:
			level.turn_camera(e.relative)
	elif e is InputEventKey and not e.echo:
		match e.physical_keycode:
			KEY_SPACE:
				if not later.has("jump") or not e.pressed:
					_jump(e.pressed)
			KEY_E:
				if e.pressed != _keys_use and not (later.has("use") and e.pressed):
					_keys_use = e.pressed
					level.press_use(e.pressed)
			KEY_F:
				if e.pressed != _keys_gear:
					_keys_gear = e.pressed
					level.press_gear(e.pressed)
			KEY_N:
				if e.pressed:
					book_pressed.emit()
			KEY_X:
				if e.pressed:
					close_pressed.emit()
			KEY_Q:
				if e.pressed and not later.has("pin"):
					level.ping()
			KEY_T:
				if e.pressed and not later.has("ask"):
					ask_pressed.emit()
			KEY_ESCAPE:
				if e.pressed:
					pause_pressed.emit()


func _is_tap(from: Vector2, to: Vector2, since: int) -> bool:
	return from.distance_to(to) <= TAP_MOVE and Time.get_ticks_msec() - since < TAP_TIME


func _ask_center() -> Vector2: return Vector2(size.x - _m.z - 74.0, 300.0)


func _press(i: int, p: Vector2) -> void:
	_taps.erase(i)
	var under: Array = zones.call().filter(func(z): return (z[0] as Rect2).has_point(p)) if zones.is_valid() else []
	for z: Array in under:
		if z[2]:
			z[1].call()
			return
	if blocked.has_point(p):
		return
	if not under.is_empty(): # a drag that starts here still steers or looks; only a tap closes
		_taps[i] = under[0][1]
	if level.ai != "" and not later.has("ask") and p.distance_to(_ask_center()) < 52.0:
		ask_pressed.emit()
		return
	if p.distance_to(_pause_center()) < 52.0:
		pause_pressed.emit()
	elif not later.has("pin") and p.distance_to(_ping_center()) < 52.0:
		level.ping()
	elif level.me().gear != "" and p.distance_to(_gear_center()) < 66.0:
		_gear_id = i
		_gear_from = p
		level.press_gear(true)
	elif not later.has("use") and p.distance_to(_use_center()) < 88.0:
		_use_id = i
		_key_from[i] = p
		level.press_use(true)
	elif not later.has("jump") and p.distance_to(_jump_center()) < 70.0:
		_jump_id = i
		_key_from[i] = p
		_jump(true)
	elif p.distance_to(_stick_center()) < 110.0 and _stick_id < 0:
		_stick_id = i
		_stick_home = _stick_center()
		_stick_at = p
	elif (_side(p.x) < size.x * 0.45) and _stick_id < 0 and _maybe_id < 0:
		_maybe_id = i
		_maybe_from = p
		_maybe_time = Time.get_ticks_msec()
	elif _look_id < 0:
		_look_id = i
		_look_from = p
		_look_time = Time.get_ticks_msec()


func _release(i: int) -> void:
	_key_from.erase(i)
	if i == _stick_id:
		_stick_id = -1
	if i == _maybe_id:
		_maybe_id = -1
	if i == _jump_id:
		_jump_id = -1
		_jump(false)
	if i == _use_id:
		_use_id = -1
		level.press_use(false)
	if i == _gear_id:
		_gear_id = -1
		level.press_gear(false)
	if i == _look_id:
		_look_id = -1


## All fingers and keys are let go, but no tool is used by that: somebody has only pressed Pause.
func release_all() -> void:
	_taps.clear()
	var p := level.me()
	p.aiming = false
	if p.aim_on:
		level._raise.rpc(level.active, false, false)
	for i in [_stick_id, _maybe_id, _jump_id, _use_id, _gear_id, _look_id]:
		if i >= 0:
			_release(i)
	if _keys_use:
		_keys_use = false
		level.press_use(false)
	if _keys_gear:
		_keys_gear = false
		level.press_gear(false)
	_jump(false)


func _jump(down: bool) -> void:
	var p := level.me()
	p.jump_held = down
	if down:
		p.press_jump()


func _process(delta: float) -> void:
	if not is_instance_valid(level) or not level.is_inside_tree():
		return
	var v := Vector2.ZERO
	if _stick_id >= 0:
		v = ((_stick_at - _stick_home) / 74.0).limit_length(1.0)
		if v.length() < DEAD:
			v = Vector2.ZERO
	var kb := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if kb != Vector2.ZERO:
		v = kb.normalized()
	_knob = _knob.lerp(v, 1.0 - exp(-22.0 * delta))
	if not level.has_meta("bot"):
		if level.me().aim_on: # keys and the stick aim too
			level.me().move = Vector2.ZERO
			if v != Vector2.ZERO:
				level.aim_stick(v, delta)
			if _aimed != Vector2.ZERO:
				level.aim_finger(_aimed, delta)
		else:
			level.me().move = level.steer(v)
	_aimed = Vector2.ZERO
	var l := level.use_label(level.active)
	if l != _label:
		if l != "":
			_pulse = 1.0
			_last = Phrases.button(l)
		_label = l
	_pulse = maxf(_pulse - delta * 2.5, 0.0)
	var g := level.gear_label(level.active)
	if g != _gear_word:
		if g != "":
			_gear_pulse = 1.0
		_gear_word = g
	_gear_pulse = maxf(_gear_pulse - delta * 2.5, 0.0)
	_gear_scale = lerpf(_gear_scale, 1.0 if g != "" else 0.8, 1.0 - exp(-14.0 * delta))
	_use_scale = lerpf(_use_scale, 1.0 if _label != "" else 0.72, 1.0 - exp(-14.0 * delta))
	_show_keys()
	var busy_ := level.me().aim_on or level.me().aiming or _pulse > 0.0 or _gear_pulse > 0.0 or meant != ""
	if busy_ or _busy:
		queue_redraw()
	_busy = busy_


## Puts every button where it is now, with the picture of what it does.
func _show_keys() -> void:
	for n: String in _keys:
		_keys[n].visible = false
	_keys.pause.put(_pause_center(), 42.0, RoundKey.CREAM, "pause")
	var kind := level.me().gear
	if kind != "":
		var col := Gear.color(kind)
		_keys.gear.put(_gear_center(), 58.0 * _gear_scale + _gear_pulse * 7.0, col if _gear_word != "" else col.darkened(0.3), kind, _gear_word, clampf((_gear_scale - 0.8) / 0.2, 0.0, 1.0), _gear_id >= 0 or _keys_gear)
	_pad.visible = not level.me().aim_on
	if level.me().aim_on: # nothing but the aim and the tool while aiming
		return
	_show_stick()
	if level.me().mount == null and not later.has("jump"): # nothing to jump from on a climbing wall
		_keys.jump.put(_jump_center(), 59.0, RoundKey.CREAM, "jump", "", 1.0, _jump_id >= 0)
	if not later.has("pin"):
		_keys.pin.put(_ping_center(), 42.0, RoundKey.CREAM, "pin")
	if level.ai != "" and not later.has("ask"): # the head of the AI, and that it can be asked
		_keys.ask.put(_ask_center(), 42.0, Props.who_color(level.ai), level.ai + "_face")
	if later.has("use"):
		return
	var on := clampf((_use_scale - 0.72) / 0.28, 0.0, 1.0)
	_keys.use.put(_use_center(), 80.0 * _use_scale + _pulse * 9.0, UI.GOLD if _label != "" else RoundKey.CREAM.darkened(0.2), _last, _label, on, _use_id >= 0 or _keys_use, RoundKey.FACE.lerp(Color(0.05, 0.44, 0.42), snappedf(on, 0.125)))


func _show_stick() -> void:
	var c := _stick_center() if _stick_id < 0 else _stick_home
	_pad.position = c
	var b: Boss = level.boss() if level.me().tool_on else null
	var post := level.parts.get(level.me().holding) as TurnPost # the stick turns something now
	var look := [b != null and b.tool_sides(level.active) or post != null, snappedf(post.stick(1.0).angle(), 0.02) if post else 0.0]
	if look != _pad_look or look[0]:
		_pad_look = look
		_pad.queue_redraw()
	_keys.knob.put(c + _knob * 48.0, 45.0, RoundKey.CREAM, "", "", 1.0, _stick_id >= 0, Color(0.62, 0.74, 0.74))


func _draw_pad() -> void:
	RoundKey.disc(_pad, Vector2.ZERO, 94, Color(RoundKey.LINE, 0.55))
	RoundKey.disc(_pad, Vector2.ZERO, 90, Color(0.05, 0.16, 0.20, 0.50))
	RoundKey.layer(_pad, RoundKey.PAD, Vector2.ZERO, 91, RoundKey.CREAM)
	if _pad_look and _pad_look[0]: # two big arrows: only these ways help now
		for i in 2:
			var d := Vector2.RIGHT.rotated(i * PI + float(_pad_look[1]))
			var o := Vector2(-d.y, d.x)
			var far := 106.0 + 5.0 * sin(Time.get_ticks_msec() * 0.008)
			for k in 2:
				var g := 5.0 * (1 - k)
				_pad.draw_colored_polygon(PackedVector2Array([d * (far + 18.0 + g * 1.4), d * (far - 8.0 - g) + o * (19 + g), d * (far - 8.0 - g) - o * (19 + g)]), RoundKey.LINE if k == 0 else UI.GOLD)


## What moves: rings that run out from a button, the aim, and the arrows round the tool.
func _draw() -> void:
	if level.me().aim_on:
		_draw_aim(RoundKey.CREAM)
	else:
		if _pulse > 0.0 and not later.has("use"):
			RoundKey.wave(self, _use_center(), 80.0, UI.GOLD, _pulse)
		_draw_meant("use", _use_center(), 80.0 * _use_scale, UI.GOLD)
		_draw_meant("jump", _jump_center(), 59.0, UI.GOLD)
	var kind := level.me().gear
	if kind == "":
		return
	var c := _gear_center()
	var col := Gear.color(kind)
	if _gear_pulse > 0.0:
		RoundKey.wave(self, c, 58.0, col, _gear_pulse)
	_draw_meant("gear", c, 58.0, col)
	if level.me().aiming: # four arrows show that the stick aims now
		for i in 4:
			var d := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN][i] as Vector2
			var o := Vector2(-d.y, d.x)
			var lit := level.me().aim_dir == i
			draw_colored_polygon(PackedVector2Array([c + d * 87.0, c + d * 66.0 + o * 15, c + d * 66.0 - o * 15]), RoundKey.LINE)
			draw_colored_polygon(PackedVector2Array([c + d * 83.0, c + d * 69.0 + o * 10, c + d * 69.0 - o * 10]), col if lit else Color(RoundKey.CREAM, 0.6))


## Rings run out from the button that would help now.
func _draw_meant(n: String, c: Vector2, r: float, col: Color) -> void:
	if meant == n:
		for i in 2:
			RoundKey.wave(self, c, r, col, 1.0 - fmod(Time.get_ticks_msec() * 0.0011 + i * 0.5, 1.0))


## Aiming point in the middle: four marks close in while the bow is drawn, and
## it turns to the colour of the tool over something that can be hit.
func _draw_aim(cream: Color) -> void:
	var c := size * 0.5
	var p := level.me()
	var hot := level.locked != ""
	var col := Gear.color(p.gear) if hot else cream
	var far := lerpf(40.0, 13.0 if hot else 17.0, smoothstep(0.0, 1.0, p.draw))
	for pass_ in 2:
		var ink := Color(0.03, 0.08, 0.10, 0.55) if pass_ == 0 else col
		var w := 8.0 if pass_ == 0 else 4.0
		for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(c + d * far, c + d * (far + 15.0), ink, w, true)
		draw_circle(c, 5.5 if pass_ == 0 else 3.2, ink)
	if hot:
		draw_arc(c, far + 22.0, 0, TAU, 48, Color(col, 0.9), 3.5, true)
	draw_arc(c, 62.0, -PI / 2, -PI / 2 + TAU * p.draw, 48, Color(cream, 0.35 if p.draw < 1.0 else 0.0), 3.0, true)
