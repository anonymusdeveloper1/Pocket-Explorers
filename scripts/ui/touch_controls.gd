class_name TouchControls
extends Control
## Left thumb: stick. Right thumb: jump and the context action. Dragging the
## empty right side turns the camera. A short tap anywhere else points at things,
## on the left side too: there a touch only becomes the stick once it is dragged. Explorers with a tool get one more button:
## tap it to use the tool, or hold it and push the stick (or drag) to aim first.
## Keyboard works too: WASD, Space, E, F for the tool, Q, Esc.

signal pause_pressed
signal book_pressed ## compass card tapped
signal ask_pressed ## companion button
signal close_pressed ## key X: closes whatever is open

const DEAD := 0.12
const TAP_TIME := 450 ## ms; longer touches are not a tap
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
var _look_id := -1
var _look_from := Vector2.ZERO
var _look_time := 0
var blocked := Rect2() ## an open menu; touches there are not for the level
var _keys_use := false
var _label := ""
var _pulse := 0.0
var _use_scale := 0.0
var _hand: Texture2D = preload("res://assets/ui/icon_hand.png")
var _jump_tex: Texture2D = preload("res://assets/ui/btn_jump.png")
var _pause_tex: Texture2D = preload("res://assets/ui/btn_pause.png")
var _ping_tex: Texture2D = preload("res://assets/ui/btn_ping.png")
var _m := Vector4.ZERO
var zones := Callable() ## what can be closed or opened: [place, what to do, at once or only on a short tap]
var _taps := {} ## finger -> what a short tap with it closes or opens


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_m = UI.safe_margins(get_viewport())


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
		elif level.me().aim_on and (e.index == _gear_id or e.index == _look_id):
			level.aim_by(e.relative)
		elif e.index == _gear_id:
			var d: Vector2 = e.position - _gear_from
			if d.length() > 26.0 and level.me().aiming:
				level.me().aim_dir = (0 if d.x > 0 else 1) if absf(d.x) > absf(d.y) else (2 if d.y < 0 else 3)
		elif e.index == _look_id:
			level.cam_yaw = clampf(level.cam_yaw - e.relative.x * 0.006, -1.1, 1.1)
	elif e is InputEventKey and not e.echo:
		match e.physical_keycode:
			KEY_SPACE:
				_jump(e.pressed)
			KEY_E:
				if e.pressed != _keys_use:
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
				if e.pressed:
					level.ping()
			KEY_T:
				if e.pressed:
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
	if level.ai != "" and p.distance_to(_ask_center()) < 52.0:
		ask_pressed.emit()
		return
	if p.distance_to(_pause_center()) < 52.0:
		pause_pressed.emit()
	elif p.distance_to(_ping_center()) < 52.0:
		level.ping()
	elif level.me().gear != "" and p.distance_to(_gear_center()) < 66.0:
		_gear_id = i
		_gear_from = p
		level.press_gear(true)
	elif p.distance_to(_use_center()) < 88.0:
		_use_id = i
		level.press_use(true)
	elif p.distance_to(_jump_center()) < 70.0:
		_jump_id = i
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
				level.aim_by(v * 330.0 * delta)
		else:
			level.me().move = level.steer(v)
	var l := level.use_label(level.active)
	if l != _label:
		if l != "":
			_pulse = 1.0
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
	queue_redraw()


func _draw() -> void:
	var cream := Color(1, 0.96, 0.84)
	var calm := level.me().aim_on # nothing but the aim and the tool while aiming
	var c := _stick_center() if _stick_id < 0 else _stick_home
	if calm:
		_draw_gear(cream)
		_draw_aim(cream)
		_tex(_pause_tex, _pause_center(), 88.0)
		return
	draw_circle(c, 92, Color(0.05, 0.14, 0.18, 0.42))
	draw_arc(c, 92, 0, TAU, 64, cream, 3.5, true)
	draw_arc(c, 70, 0, TAU, 56, Color(cream, 0.55), 1.8, true)
	var b: Boss = level.boss() if level.me().tool_on else null
	var post := level.parts.get(level.me().holding) as TurnPost # the stick turns something now
	var sideways: bool = b and b.tool_sides(level.active) or post != null
	for i in 4:
		var d := Vector2.RIGHT.rotated(i * PI / 2 + (post.stick(1.0).angle() if post else 0.0))
		var o := Vector2(-d.y, d.x)
		if sideways and i % 2 == 0:
			var far := 104.0 + 5.0 * sin(Time.get_ticks_msec() * 0.008)
			draw_colored_polygon(PackedVector2Array([c + d * (far + 16.0), c + d * (far - 6.0) + o * 17, c + d * (far - 6.0) - o * 17]), UI.GOLD)
		elif not sideways:
			draw_colored_polygon(PackedVector2Array([c + d * 85, c + d * 77 + o * 7, c + d * 77 - o * 7]), cream)
	draw_circle(c + _knob * 48.0 + Vector2(0, 4), 42, Color(0.03, 0.10, 0.12, 0.5))
	draw_circle(c + _knob * 48.0, 42, Color(0.70, 0.79, 0.78, 0.92))
	draw_arc(c + _knob * 48.0, 42, 0, TAU, 48, cream, 3.5, true)
	if level.me().mount == null: # nothing to jump from on a climbing wall
		_tex(_jump_tex, _jump_center(), 122.0 * (0.92 if _jump_id >= 0 else 1.0))
	_draw_gear(cream)
	_tex(_pause_tex, _pause_center(), 88.0)
	_tex(_ping_tex, _ping_center(), 88.0)
	if level.ai != "":
		var a := _ask_center()
		var ac := Props.who_color(level.ai)
		draw_circle(a, 42, Color(0.05, 0.14, 0.18, 0.9))
		draw_arc(a, 41, 0, TAU, 48, ac, 5.0, true)
		draw_rect(Rect2(a + Vector2(-20, -17), Vector2(40, 26)), cream)
		draw_colored_polygon(PackedVector2Array([a + Vector2(-10, 8), a + Vector2(4, 8), a + Vector2(-11, 20)]), cream)
		for k in 3:
			draw_circle(a + Vector2(-11 + k * 11, -4), 3.4, ac.darkened(0.35))
	var u := _use_center()
	var on := _label != ""
	var r := 78.0 * _use_scale * (0.94 if _use_id >= 0 or _keys_use else 1.0) + _pulse * 9.0
	draw_circle(u + Vector2(0, 5), r, Color(0.02, 0.10, 0.12, 0.45))
	draw_circle(u, r, Color(0.03, 0.34, 0.31, 0.95 if on else 0.45))
	draw_arc(u, r, 0, TAU, 64, Color(1.0, 0.88, 0.58, 1.0 if on else 0.45), 6.0, true)
	draw_arc(u, r - 9, 0, TAU, 64, Color(0.42, 0.90, 0.72, 0.9 if on else 0.3), 2.0, true)
	if _pulse > 0.0:
		draw_arc(u, r + 26.0 * (1.0 - _pulse), 0, TAU, 64, Color(1.0, 0.88, 0.58, _pulse * 0.8), 4.0, true)
	var hs := Vector2(56, 70) * _use_scale
	draw_texture_rect(_hand, Rect2(u - Vector2(hs.x * 0.5, hs.y * (0.72 if on else 0.5)), hs), false, Color(1, 1, 1, 1.0 if on else 0.5))
	if on:
		var f := UI.title_font()
		var px := 19 # long words get smaller, so they stay inside the circle
		while px > 11 and f.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 112.0:
			px -= 1
		var w := f.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(f, u + Vector2(-w * 0.5, 44), _label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, cream)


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


func _draw_gear(cream: Color) -> void:
	var kind := level.me().gear
	if kind == "":
		return
	var c := _gear_center()
	var on := _gear_word != ""
	var aiming := level.me().aiming
	var col := Gear.color(kind)
	var r := 56.0 * _gear_scale * (0.94 if _gear_id >= 0 or _keys_gear else 1.0) + _gear_pulse * 7.0
	draw_circle(c + Vector2(0, 5), r, Color(0.02, 0.08, 0.10, 0.45))
	draw_circle(c, r, Color(0.05, 0.14, 0.18, 0.95 if on else 0.55))
	draw_arc(c, r, 0, TAU, 56, Color(col, 1.0 if on else 0.45), 5.0, true)
	if _gear_pulse > 0.0:
		draw_arc(c, r + 22.0 * (1.0 - _gear_pulse), 0, TAU, 56, Color(col, _gear_pulse * 0.8), 4.0, true)
	Gear.draw_icon(self, kind, c + Vector2(0, -9 if on else 0), 54.0 * _gear_scale, 1.0 if on else 0.55)
	if on:
		var f := UI.title_font()
		var w := f.get_string_size(_gear_word, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(f, c + Vector2(-w * 0.5, 39), _gear_word, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, cream)
	if aiming: # four arrows show that the stick aims now
		for i in 4:
			var d := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN][i] as Vector2
			var o := Vector2(-d.y, d.x)
			var lit := level.me().aim_dir == i
			draw_colored_polygon(PackedVector2Array([c + d * (r + 25), c + d * (r + 9) + o * 12, c + d * (r + 9) - o * 12]), col if lit else Color(cream, 0.45))


func _tex(t: Texture2D, c: Vector2, s: float) -> void:
	draw_texture_rect(t, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)
