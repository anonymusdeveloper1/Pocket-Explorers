class_name Eye
extends Camera3D
## The camera of this phone. In every moment it has one wish: behind the explorer, a puzzle as a whole, a wall, a
## fight, along the bow. It goes there like something with weight: it sets off softly, swings round in an arc
## and comes to rest without a jolt, also when the wish changes on the way.
## Nothing pushes it close to the explorer. What stands in between gets a window (SeeThrough), and over the wall of a
## gate it rises a little.

const HEAD := 0.95 ## it looks at this height of an explorer
const SIDE := 0.22 ## it stands a little to the left, so you see the front of things
const ROOM := 2.6 ## it rises over ground that is not more than this above it
const SWINGS := [0.0, 0.16, -0.16, 0.32, -0.32, 0.48, -0.48, 0.66, -0.66] ## so far it steps aside when a hill hides you

var level: Level
var window: SeeThrough
var kind := "" ## what it shows now: walk, machine:<id>, wall, own, fight, aim, glance or end
var lower := 0.0 ## 1 while a card covers the upper half of the screen...
var _low := 0.0 ## ...and a moment later
var thumbs := [] ## [middle, radius] of the stick and the buttons on the screen: nobody shall stand behind them
var _there := Vector3.ZERO ## what it looks over at...
var _glance := 0.0 ## ...and for how much longer
var _since := 99.0 ## seconds since it began to show that
var _at := Vector3.ZERO ## where it looks...
var _at_v := Vector3.ZERO ## ...and how fast that moves
var _yaw := 0.0 ## from which side
var _yaw_v := 0.0
var _tilt := 0.6 ## how steeply from above
var _tilt_v := 0.0
var _far := 8.7 ## how far away
var _far_v := 0.0
var _wide := 45.0 ## its field of view
var _wide_v := 0.0
var _finger := Vector2.ZERO ## where the finger has turned it, a moment later
var _finger_v := Vector2.ZERO
var _hand := 0.0 ## for so long after a finger has turned it, it follows at once instead of gliding
var _ahead := Vector3.ZERO ## it looks a little to where you go
var _ahead_v := Vector3.ZERO
var _ground := 0.0 ## the height you stood on last: a jump does not move the camera
var _was := Vector3.INF ## where the explorer was in the last picture
var _machine: Machine
var _inside := 0.0 ## seconds at a machine, or away from it
var _swing := 0.0 ## how far it has stepped aside because of a hill...
var _patience := 0.0 ## ...and for how long it would have been better somewhere else
var _costs := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0] ## how bad each of the SWINGS is
var _trying := 0
var _tops := {} ## the highest ground in every patch of 4 x 4 metres
var _near := 1.0 ## while aiming: how much of the way back over the shoulder is free
var _you := Vector3.ZERO ## the explorer, a moment later: for the distance the camera keeps...
var _you_v := Vector3.ZERO
var _keep := 1.0 ## ...as long as it is not meant to be close
var _keep_v := 0.0


## Halfway to the goal in a good third of `time`, there after twice that, and never with a jolt.
static func glide(x: float, to: float, v: float, time: float, dt: float) -> Vector2:
	var w := 2.0 / maxf(time, 0.001)
	var e := exp(-w * dt)
	var d := x - to
	var t := (v + w * d) * dt
	return Vector2(to + (d + t) * e, (v - w * t) * e)


static func glide3(x: Vector3, to: Vector3, v: Vector3, time: float, dt: float) -> Array:
	var w := 2.0 / maxf(time, 0.001)
	var e := exp(-w * dt)
	var d := x - to
	var t := (v + w * d) * dt
	return [to + (d + t) * e, (v - w * t) * e]


func _init(l: Level) -> void:
	level = l
	window = SeeThrough.new(l)


func _ready() -> void:
	fov = 45
	far = 160.0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## The direction in which "up" on the stick leads.
func heading() -> float: return _yaw


## A finger turns it now: it has to stick to the finger.
func by_hand() -> void: _hand = 0.45


## It shows a place of its own: a fight, a wall, a basket.
func own_view() -> bool: return kind in ["own", "fight"] and _since > 0.25


## Looks over at something for a moment, for "show me". It comes back at once when the explorer moves on.
func glance(at: Vector3, seconds := 1.8) -> void:
	_there = at
	_glance = seconds


## There at once, for the beginning and for pictures.
func snap() -> void:
	_was = Vector3.INF
	step(0.0)


# --- What it wants to show -------------------------------------------------------------------

## [what, where it looks, from there to the camera, field of view, seconds it follows behind]
func _wish(p: Player, x: Vector3) -> Array:
	var here := Vector3(x.x, _ground + HEAD, x.z)
	if level.done: # all explorers, with room for the results
		var all: Array = level.players.values()
		var mid: Vector3 = all.reduce(func(sum, q): return sum + (x if q == p else q.global_position), Vector3.ZERO) / all.size() - x + (Vector3(-1.2, 0, 0.9) if all.size() == 2 else Vector3(-3.1, 0, 1.6))
		return ["end", here + mid + Vector3(0, level._lift(p.global_position), 0), _turn(level.camera_back(p.global_position), _finger.x - SIDE, 0.0), 45.0, 0.55]
	if p.aim_on:
		return _aim(p, x)
	var own := level.camera_for(p, x)
	if not own.is_empty():
		var back: Vector3 = own[0] - own[1]
		var beasts := level.pack()
		if beasts:
			back = _round(beasts, own[0]) - own[1]
		return ["fight" if beasts else "own", own[1], back, 45.0, 0.24]
	if p.mount:
		var w := level._wall_view(p.mount, x)
		return ["wall", w[0], w[1], 45.0, 0.34]
	here += _ahead + Vector3(0, level._lift(p.global_position), 0)
	var back := level.camera_back(p.global_position)
	if _glance > 0.0:
		var there := here.lerp(_there + Vector3(0, 0.6, 0), clampf(_there.distance_to(x) / 5.0, 0.45, 1.0)) # what is close stays in one picture with you
		return ["glance", there, _rise(there, _turn(back, _finger.x - SIDE, _finger.y)), 45.0, 0.34]
	if _machine:
		var at := here.lerp(_machine.view_at + Vector3(0, 0.5, 0), _machine.view_pull)
		var from := _turn(back * _machine.view_scale, _finger.x, _finger.y)
		for i in 6: # it looks at the machine, but whoever stands at its edge shall not be right before the camera
			if (at + from).distance_to(here) > back.length() * 0.85:
				break
			from *= 1.1
		from *= 1.0 + clampf(_with_you(at, from, p, x).distance_to(at) / from.length() * 0.6, 0.0, 0.2) # at its edge it takes in a little more
		from = _steep(_with_you(at, from, p, x), from)
		from = _rise(_with_you(at, from, p, x), from)
		return ["machine:" + _machine.id, _with_you(at, from, p, x), from, 45.0, 0.36]
	return ["walk", here, _rise(here, _steep(here, _turn(back, _finger.x - SIDE + _swing, _finger.y))), 45.0, 0.17]


## A picture of a puzzle never loses you: it moves over as far as needed, so that you stay well inside, also when you run
## to its edge, and do not stand behind the stick or a button.
func _with_you(at: Vector3, back: Vector3, p: Player, x: Vector3) -> Vector3:
	var s := get_viewport().get_visible_rect().size
	var high := tan(deg_to_rad(45.0) * 0.5)
	var wide := high * s.x / maxf(s.y, 1.0)
	var z := back.normalized()
	var right := Vector3.UP.cross(z).normalized()
	var up := z.cross(right)
	var soon := x + Vector3(p.velocity.x, 0, p.velocity.z) * 0.32
	for h: float in [1.8, 0.0]:
		var d := Vector3(soon.x, _ground + h, soon.z) - at - back
		var deep := maxf(-d.dot(z), 1.0)
		var sx := d.dot(right) / deep / wide
		var sy := d.dot(up) / deep / high
		at += right * (sx - clampf(sx, -0.80, 0.80)) * deep * wide + up * (sy - clampf(sy, -0.80, 0.90)) * deep * high
	for t: Array in thumbs:
		var feet := Vector3(soon.x, _ground, soon.z) - at - back
		var head := feet + Vector3(0, 1.8, 0)
		var a := maxf(-feet.dot(z), 1.0)
		var b := maxf(-head.dot(z), 1.0)
		var low := (1.0 - feet.dot(up) / a / high) * 0.5 * s.y # where they are on the screen
		var top := (1.0 - head.dot(up) / b / high) * 0.5 * s.y
		var off := maxf(maxf(t[0].y - low, top - t[0].y), 0.0) # how far that is above or below its middle
		var room: float = t[1] + 28.0
		if off < room:
			var gap := sqrt(room * room - off * off)
			var one := (feet.dot(right) / a / wide + 1.0) * 0.5 * s.x
			var two := (head.dot(right) / b / wide + 1.0) * 0.5 * s.x
			var over: float = minf(minf(one, two) - t[0].x - gap, 0.0) if t[0].x < s.x * 0.5 else maxf(maxf(one, two) - t[0].x + gap, 0.0)
			at += right * over / s.x * 2.0 * a * wide
	return at


static func _turn(back: Vector3, yaw: float, tilt: float) -> Vector3:
	return back.rotated(Vector3.RIGHT, -tilt).rotated(Vector3.UP, yaw)


## Close over the right shoulder, looking where the tool points.
func _aim(p: Player, x: Vector3) -> Array:
	var look := p.aim_dir3()
	var head := x + Vector3(0, 1.5, 0)
	var eye := x + Vector3(0, 1.62, 0) + Vector3(-cos(p.aim_yaw), 0, sin(p.aim_yaw)) * 1.16 - look * 2.55
	eye = head.lerp(eye, _near)
	return ["aim", eye + look * 9.0, look * -9.0, 52.0, 0.05]


## A machine takes the camera when you stand at it for a moment, and lets go when you are really away.
func _look_for_machine(p: Player, delta: float) -> void:
	var m: Machine = null
	if level.started and not level.done and not p.mount and not p.cling and not level.fighting():
		var at := p.global_position
		for q: Part in level.parts.values():
			if q is Machine and not q.solved() and absf(at.y - q.global_position.y) < 3.0:
				var a: Rect2 = q.view_area
				if a.size.x > 0.0 and a.grow(0.8 if q == _machine else 0.0).has_point(Vector2(at.x, at.z)):
					m = q
					if q == _machine:
						break
	_inside = 0.0 if m == _machine else _inside + delta
	if m != _machine and (_inside > 0.18 or delta <= 0.0):
		_machine = m


## Close to a hill the camera steps aside, to where the ground does not hide you. Not for the moment in which you walk
## through a gate: there the wall gets a window. It tries two places in every picture and decides after a full round.
func _step_aside(p: Player, x: Vector3, delta: float) -> void:
	var back := level.camera_back(p.global_position)
	var here := Vector3(x.x, _ground, x.z)
	var soon := here # and where you are in a moment: the camera needs some time for its way
	for t: float in [0.25, 0.5, 0.75]:
		var q := here + Vector3(p.velocity.x, 0, p.velocity.z) * t
		if not level.on_way(q):
			break
		soon = q
	_patience += delta
	if delta <= 0.0: # all places of here, and none of where you were before
		_trying = 0
	for i in SWINGS.size() if delta <= 0.0 else 2:
		var s: float = SWINGS[_trying]
		var plain := _turn(back, _finger.x - SIDE + s, _finger.y)
		if _low_land(here, soon + plain, _ground + 0.4): # mostly there is nothing to look out for
			_costs[_trying] = absf(s) * 0.5
			_trying = (_trying + 1) % SWINGS.size()
			if _trying == 0:
				_decide(delta)
			continue
		var up := _steep(soon + Vector3(0, HEAD, 0), plain)
		var from := Vector3(0, HEAD, 0) + up
		_costs[_trying] = absf(s) * 0.5 + (_ground_between(here, here + from) + _ground_between(soon, soon + from)) * 0.5 + _in_hill(soon + from) * 0.4 + (up.y - plain.y) / back.length() * 0.3
		_trying = (_trying + 1) % SWINGS.size()
		if _trying == 0:
			_decide(delta)


func _decide(delta: float) -> void:
	var best := _costs.find(_costs.min())
	if _costs[SWINGS.find(_swing)] - _costs[best] < 0.12: # it stays where it is unless it is clearly better elsewhere
		_patience = 0.0
	elif delta <= 0.0 or _patience > 0.15:
		_swing = SWINGS[best]
		_patience = 0.0


## Is all ground between these two places, and round them, lower than that? Asks only a few numbers.
func _low_land(a: Vector3, b: Vector3, y: float) -> bool:
	if _tops.is_empty():
		for c: Vector2i in level.terrain.cols:
			var k := Vector2i(floori(c.x / 4.0), floori(c.y / 4.0))
			_tops[k] = maxf(_tops.get(k, -99.0), level.terrain.cols[c][0])
	for x in range(floori((minf(a.x, b.x) - 2.0) / 4.0), floori((maxf(a.x, b.x) + 2.0) / 4.0) + 1):
		for z in range(floori((minf(a.z, b.z) - 2.0) / 4.0), floori((maxf(a.z, b.z) + 2.0) / 4.0) + 1):
			if _tops.get(Vector2i(x, z), -99.0) > y:
				return false
	return true


## Does the camera touch a hill there that is too high to rise over? 0 to 1.
func _in_hill(eye: Vector3) -> float:
	var out := 0.0
	for d: Vector2 in [Vector2.ZERO, Vector2(1.1, 0), Vector2(-1.1, 0), Vector2(0, 1.1), Vector2(0, -1.1)]:
		if level.terrain.height(eye.x + d.x, eye.z + d.y) > eye.y + 0.6:
			out += 0.2
	return out


## How much of an explorer the ground hides from there, with more and more room on both sides toward the camera, because what
## is close to it covers a lot: 0 nothing, 1 all.
func _ground_between(x: Vector3, eye: Vector3) -> float:
	var t := level.terrain
	var out := 0.0
	var way := eye - x
	var side := Vector3(way.z, 0, -way.x).normalized()
	for w: float in [-1.0, 0.0, 1.0]:
		for h: float in [0.5, 1.5]:
			var to := x + Vector3(0, h, 0)
			for i in range(1, 14): # further away the line is above all hills that matter
				var q := to.lerp(eye, i * 0.06) + side * w * (0.12 + i * 0.085)
				if t.height(q.x, q.z) > q.y + 0.02:
					out += 1.0 / 6.0
					break
	return out


## Where a high wall is in the way, the camera looks more steeply from above instead of standing in it: it moves along the
## wall or away from it, whatever needs less, and stays as far away as ever.
func _steep(at: Vector3, back: Vector3) -> Vector3:
	if not _walled(at + back, 0.7):
		return back
	var far := back.length()
	for room: float in [0.7, 0.3]: # close to a wall there is not much of it
		var best := Vector3.INF
		for way: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1)]:
			for i in range(1, 12):
				var d := Vector3(back.x, 0, back.z) * (Vector3.ONE - way * minf(i * 0.09, 0.98))
				var up := Vector3(d.x, sqrt(far * far - d.length_squared()), d.z)
				if up.y >= best.y:
					break
				if not _walled(at + up, room):
					best = up
					break
		if best != Vector3.INF:
			return best
	return back


func _walled(eye: Vector3, room: float) -> bool:
	for d: Vector2 in [Vector2.ZERO, Vector2(room, 0), Vector2(-room, 0), Vector2(0, room), Vector2(0, -room)]:
		if level.terrain.height(eye.x + d.x, eye.z + d.y) > eye.y + ROOM - 0.8: # over lower ones it rises, see below
			return true
	return false


## The camera passes above low walls, like that of a gate. The nearer they are, the more it rises, so it is up there in
## time. Of high ones the window takes care.
func _rise(at: Vector3, back: Vector3) -> Vector3:
	var eye := at + back
	var up := 0.0
	if _low_land(eye - Vector3(1.5, 0, 1.5), eye + Vector3(1.5, 0, 1.5), eye.y - 0.8):
		return back
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var h := level.terrain.height(eye.x + dx, eye.z + dz) + 0.8 - eye.y
			if h > up and h < ROOM:
				var off := Vector2(maxf(absf(floorf(eye.x + dx) + 0.5 - eye.x) - 0.5, 0.0), maxf(absf(floorf(eye.z + dz) + 0.5 - eye.z) - 0.5, 0.0)).length()
				up = maxf(up, h * smoothstep(2.4, 0.5, off))
	return back + Vector3(0, up, 0)


## Round an animal, never through it.
func _round(beasts: Pack, eye: Vector3, part := 1.0) -> Vector3:
	for c: Creature in beasts.foes():
		if c.fighting():
			var room := (3.3 if c is StormEagle else (2.4 if c is Boss else 1.1)) * part
			var out := eye - c.heart()
			if out.length() < room:
				eye = c.heart() + (out.normalized() if out.length() > 0.01 else Vector3.UP) * room
	return eye


# --- Every picture ----------------------------------------------------------------------------------

## delta 0: be there at once.
func step(delta: float) -> void:
	var p := level.me()
	var x := p.get_global_transform_interpolated().origin
	var at_once := delta <= 0.0 or _was == Vector3.INF or x.distance_to(_was) > 25.0
	if p.grounded() or p.mount or p.cling or p.platform_id != "" or at_once:
		_ground = x.y
	else: # in the air: it goes along when you fall, and when you are higher than a jump
		_ground = clampf(_ground, x.y - 1.75, x.y)
	if not at_once and x.distance_to(_was) > 2.0: # brought back to safe ground, for example: it follows calmly
		_since = 0.0
	_was = x
	_look_for_machine(p, 0.0 if at_once else delta)
	if not p.aim_on and not p.mount and not p.cling and _machine == null and not level.done:
		_step_aside(p, x, 0.0 if at_once else delta)
	var way := Vector3(p.velocity.x, 0, p.velocity.z) * 0.30 if p.platform_id == "" else Vector3.ZERO
	if p.holding != "": # look toward the friend while standing at a control
		way = ((level.friend().global_position - x) * Vector3(1, 0, 1) * 0.32).limit_length(3.4)
	var finger := Vector2(level.cam_yaw, level.cam_tilt)
	_hand -= delta
	var direct := smoothstep(0.0, 0.25, _hand)
	if at_once:
		_ahead = way
		_ahead_v = Vector3.ZERO
		_finger = finger
		_finger_v = Vector2.ZERO
	else:
		var a := glide3(_ahead, way, _ahead_v, 0.42, delta)
		_ahead = a[0]
		_ahead_v = a[1]
		for i in 2:
			var f := glide(_finger[i], finger[i], _finger_v[i], lerpf(0.13, 0.035, direct), delta)
			_finger[i] = f.x
			_finger_v[i] = f.y
	if p.aim_on:
		var head := x + Vector3(0, 1.5, 0)
		var full := x + Vector3(0, 1.62, 0) + Vector3(-cos(p.aim_yaw), 0, sin(p.aim_yaw)) * 1.16 - p.aim_dir3() * 2.55
		var free := maxf(level.free_way(head, full), 0.25)
		_near = free if at_once else lerpf(_near, free, 1.0 - exp(-(22.0 if free < _near else 5.0) * delta))
	else:
		_near = 1.0
	_glance = 0.0 if p.move.length() > 0.25 or p.jump_held or p.aim_on else _glance - delta
	var w := _wish(p, x)
	if w[0] != kind:
		kind = w[0]
		_since = 0.0
	_since += delta
	var back: Vector3 = w[2]
	var far_ := maxf(back.length(), 0.3)
	var yaw := atan2(back.x, back.z)
	var tilt := asin(clampf(back.y / far_, -1.0, 1.0))
	if at_once:
		_since = 99.0
		_at = w[1]
		_at_v = Vector3.ZERO
		_yaw = yaw
		_tilt = tilt
		_far = far_
		_wide = w[3]
		_you = x
		_you_v = Vector3.ZERO
		_keep = 1.0 if kind == "walk" or kind.begins_with("machine") else 0.0
		_keep_v = 0.0
		_yaw_v = 0.0
		_tilt_v = 0.0
		_far_v = 0.0
		_wide_v = 0.0
	else: # right after a change it takes its time, then it follows closely
		var calm := 1.0 - smoothstep(0.0, 1.0, _since / (0.55 if kind == "aim" else 1.1))
		var time: float = lerpf(w[4], 0.24 if kind == "aim" else 0.62, calm)
		var flat := glide3(_at * Vector3(1, 0, 1), (w[1] as Vector3) * Vector3(1, 0, 1), _at_v * Vector3(1, 0, 1), time, delta)
		var high := glide(_at.y, w[1].y, _at_v.y, maxf(time, 0.05 if kind == "aim" else 0.26), delta)
		_at = flat[0] + Vector3(0, high.x, 0)
		_at_v = flat[1] + Vector3(0, high.y, 0)
		var slow := time if kind in ["aim", "fight", "own"] else maxf(time, 0.20 if absf(angle_difference(_yaw, yaw)) < 0.06 and absf(_yaw_v) < 0.3 or _finger_v.length() > 0.2 else 0.42) # a step aside is a calm one
		if kind in ["walk", "glance", "wall"] or kind.begins_with("machine"):
			slow = lerpf(slow, 0.045, direct)
		var y := glide(0.0, angle_difference(_yaw, yaw), _yaw_v, slow, delta)
		_yaw = wrapf(_yaw + y.x, -PI, PI)
		_yaw_v = y.y
		var t := glide(_tilt, tilt, _tilt_v, slow, delta)
		_tilt = t.x
		_tilt_v = t.y
		var f := glide(_far, far_, _far_v, slow, delta)
		_far = f.x
		_far_v = f.y
		var v := glide(_wide, w[3], _wide_v, maxf(time, 0.18), delta)
		_wide = v.x
		_wide_v = v.y
		var you := glide3(_you, x, _you_v, lerpf(0.10, 0.5, calm), delta)
		_you = you[0]
		_you_v = you[1]
		var keep := glide(_keep, 1.0 if kind == "walk" or kind.begins_with("machine") else 0.0, _keep_v, 0.35, delta)
		_keep = keep.x
		_keep_v = keep.y
	var eye := _at + Vector3(sin(_yaw) * cos(_tilt), sin(_tilt), cos(_yaw) * cos(_tilt)) * _far
	if kind == "fight" and level.pack():
		eye = _round(level.pack(), eye, 0.8)
	elif _keep > 0.01: # also on its way from one wish to the next it keeps away from you
		var head := _you + Vector3(0, HEAD, 0)
		var d := eye.distance_to(head)
		var least := level.camera_back(p.global_position).length() * 0.74 * _keep
		if d < least + 12.0: # softly: nothing changes far away, and at `least` it is half a metre
			eye = head + (eye - head) / maxf(d, 0.01) * lerpf(d, least + 0.6 * log(1.0 + exp(maxf((d - least) / 0.6, -30.0))), _keep)
	var s := Time.get_ticks_msec() * 0.001 # a swinging shake is softer to the eye than pure chance
	var j := Vector3(sin(s * 61.0) + sin(s * 37.0 + 1.0), sin(s * 53.0 + 2.0) + sin(s * 43.0), 0) * level.trembling() * 0.32
	fov = _wide
	global_position = eye + j
	look_at(_at + j * 0.5)
	_low = lerpf(_low, lower, 1.0 - exp(-7.0 * delta))
	if _low > 0.002: # a card covers the upper half of the screen: everything moves down a tenth of it
		var up := global_basis.y * _low * 0.2 * tan(deg_to_rad(_wide * 0.5)) * _far
		global_position += up
		eye += up
	window.look(x, eye, kind, delta, _ground)
