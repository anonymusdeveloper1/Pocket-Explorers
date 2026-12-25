class_name BossPlay
extends RefCounted
## Plays one explorer in a boss fight, for the companion and for the test bot. The boss says what
## the next small step is (`plan`) and what is about to hit (`danger`); this carries it out for one
## step of the physics at a time. So it can break off whatever it does at any moment.
##
## Steps: ["wait"], ["go", place, near], ["near", id] stand ready at a part, ["hold", id] take a
## lever and keep it, ["free"] let go, ["press", id] push a button once, ["hop"],
## ["turn", id, degrees] a post, ["grab", id] a weight, ["put", place] set down what it carries.
## With tools: ["aim", id of a target, true to shoot when ready], ["keep", -1, 0 or 1] hold the tool
## up, ["tap"] use it once. ["leap", middle of its top] jump onto a stone that stands out.

var boss: Boss
var level: Level
var who := ""
var lead := false ## begins when somebody has to begin
var slow := 0.12 ## seconds until it reacts to something new
var clumsy := 0.0 ## for tests: how often it comes late, lets go too early or stands in the way, 0 to 1
var dice := RandomNumberGenerator.new()
var _slip := 0.0
var use := Callable() ## called with (id, down): how this one presses the button
var _step: Array = ["wait"]
var _new: Array = []
var _since := 0.0
var _pressed := 0.0
var _stuck := 0.0
var _best := 1e9
var _dodge := 0.0
var _side := 1.0
var _goal := Vector3.INF
var _feel: PhysicsShapeQueryParameters3D ## as wide as an explorer, to feel the way ahead
var _way := Vector2.ZERO
var _seen := []
var _blind := 0.0
var _aimed := 0.0
var _rest := 0.0 ## until the next shot or blow
var _look := 0


func _init(b: Boss, w: String, press: Callable) -> void:
	boss = b
	level = b.level
	who = w
	use = press


func me() -> Player: return level.players[who]


## One step of the physics.
func step(delta: float) -> void:
	var p := me()
	_pressed -= delta
	_rest -= delta
	if p.down or level.done:
		p.move = Vector2.ZERO
		return
	var mate: Player = level.players[level.other(who)]
	var d := boss.danger(who)
	if clumsy > 0.0:
		_slip -= delta
		if _slip < -0.5 and dice.randf() < clumsy * delta * 0.15: # its hand slips off
			_slip = 0.4
		if _slip > 0.0:
			_do(["free"], delta)
			return
		if dice.randf() < clumsy * 0.6 and d != _seen: # it does not see it coming
			_blind = 0.8
		_seen = d
		_blind -= delta
		if _blind > 0.0:
			d = []
	if not d.is_empty():
		_tools_down()
		if p.holding != "":
			_press(p.holding, false)
		if d[0] == "hop":
			p.move = Vector2.ZERO
			if p.is_on_floor():
				p.jump_held = true
				p.press_jump()
		elif d[0] == "leap":
			_leap(d[1])
		else:
			_walk(d[1], 0.25, delta)
		return
	if mate.down: # nobody is left sitting
		_tools_down()
		if p.holding != "":
			_press(p.holding, false)
		elif _flat(p.global_position, mate.global_position) > 1.3:
			_walk(mate.global_position + Vector3(0, 0, 0.8), 0.5, delta)
		else:
			p.move = Vector2.ZERO
			_press("rescue_" + mate.who, true)
		return
	var next := boss.plan(who, lead)
	if not _same(next, _new):
		_since = 0.0 if clumsy == 0.0 or dice.randf() > clumsy else -dice.randf_range(0.5, 3.5)
	_new = next
	_since += delta
	if _since > slow or next[0] == "free" and clumsy == 0.0:
		_step = next
	_do(_step, delta)


## Still the same step? A place that has only moved a little does not make it a new one.
static func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i] is Vector3 and b[i] is Vector3:
			if (a[i] as Vector3).distance_to(b[i]) > 1.2:
				return false
		elif typeof(a[i]) != typeof(b[i]) or a[i] != b[i]:
			return false
	return true


func stop() -> void:
	_tools_down()
	me().move = Vector2.ZERO
	if me().holding != "":
		_press(me().holding, false)


## Whatever it aims or holds up comes down.
func _tools_down(but := "") -> void:
	if me().aim_on and but != "aim":
		level._raise.rpc(who, false, false)
	if me().tool_on and but != "keep":
		level.keep_tool(who, false)


func _do(s: Array, delta: float) -> void:
	var p := me()
	_tools_down(s[0])
	match s[0]:
		"aim":
			_aim(s, delta)
		"keep":
			if p.holding != "":
				_press(p.holding, false)
				return
			level.keep_tool(who, true)
			p.move = Vector2(s[1], 0)
		"tap":
			p.move = Vector2.ZERO
			if _rest <= 0.0 and boss.tool_word(who) != "":
				_rest = 0.55
				level.tap_tool(who)
		"turn":
			var post: TurnPost = level.parts[s[1]]
			if p.holding != s[1]:
				_do(["hold", s[1]], delta)
				return
			var off: float = s[2] - post.angle
			var push := clampf(off / 9.0, -1.0, 1.0) if absf(off) > 0.8 else 0.0
			p.move = post.stick(0.3 * signf(off) if push != 0.0 and absf(push) < 0.3 else push)
		"grab":
			if p.carrying == s[1]:
				p.move = Vector2.ZERO
			elif p.carrying != "" or p.holding != "":
				_press(p.carrying if p.carrying != "" else p.holding, p.carrying != "")
			elif _walk(level.parts[s[1]].global_position, 0.75, delta): # closer than to any other one
				_press(s[1], true)
		"put":
			if p.carrying == "" or _walk(s[1], 0.35, delta):
				p.move = Vector2.ZERO
				if p.carrying != "":
					_press(p.carrying, true)
		"go":
			if p.holding != "":
				_press(p.holding, false)
			else:
				_walk(s[1], s[2] if s.size() > 2 else 0.3, delta)
		"near", "hold", "press":
			if p.holding == s[1]:
				p.move = Vector2.ZERO
				if s[0] != "hold":
					_press(s[1], false)
				return
			if p.holding != "":
				_press(p.holding, false)
				return
			var part: Part = level.parts[s[1]]
			var at := part.global_position
			var to := at + Vector3(0, 0, 1.05) if s[0] != "press" else at + (p.global_position - at).normalized() * 0.9 * Vector3(1, 0, 1)
			if _walk(to, 0.35, delta) and s[0] != "near" or s[0] == "press" and _flat(p.global_position, at) < part.reach - 0.3:
				p.move = Vector2.ZERO
				p.facing = atan2(at.x - p.global_position.x, at.z - p.global_position.z)
				if part.prompt(who) != "" and _pressed <= 0.0:
					_press(s[1], true)
					_step = ["wait"] # once: until the plan says it again
		"leap":
			if p.holding != "":
				_press(p.holding, false)
			elif p.platform_id == "" and p.is_on_floor() and maxf(absf(s[1].x - p.global_position.x), absf(s[1].z - p.global_position.z)) > 2.4:
				_walk(s[1], 0.2, delta)
			else:
				_leap(s[1])
		"free":
			p.move = Vector2.ZERO
			if p.holding != "":
				_press(p.holding, false)
		"hop":
			p.move = Vector2.ZERO
			if p.is_on_floor():
				p.jump_held = true
				p.press_jump()
		_:
			p.move = Vector2.ZERO


## Raises the tool, turns to the target and lets go when it is drawn. With `false` it only aims.
func _aim(s: Array, delta: float) -> void:
	var p := me()
	p.move = Vector2.ZERO
	if p.holding != "" or p.carrying != "":
		_press(p.holding if p.holding != "" else p.carrying, p.holding == "")
		return
	var to := Vector3.INF
	for t: Array in level.targets(who):
		if t[0] == s[1]:
			to = t[1]
	if to == Vector3.INF or _rest > 0.0:
		_tools_down()
		return
	if not p.aim_on:
		level._raise.rpc(who, true, false)
		_aimed = 0.0
		return
	_aimed += delta
	var eye := p.global_position + Vector3(0, 1.62, 0)
	var look := (to - eye).normalized()
	for i in 2: # the camera is over the right shoulder
		look = (to - eye - Vector3(-look.z, 0, look.x).normalized() * 1.16).normalized()
	var soft := 1.0 - exp(-9.0 * delta)
	p.aim_yaw = lerp_angle(p.aim_yaw, atan2(look.x, look.z), soft)
	p.aim_pitch = lerpf(p.aim_pitch, asin(look.y), soft)
	if _aimed > 0.60 and p.draw > 0.5 and (s.size() < 3 or s[2]):
		level._raise.rpc(who, false, true)
		level._loose.rpc(who, to, s[1])
		_rest = 0.7


func _press(id: String, down: bool) -> void:
	if _pressed > 0.0:
		return
	_pressed = 0.22
	use.call(id, down)


func _flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()


## The free way that is closest to the straight one. It keeps to the side it has once chosen.
func _free(v: Vector2, far: float) -> Vector2:
	if _feel == null:
		_feel = PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.40
		_feel.shape = s
		_feel.collision_mask = Level.BUMP | Level.BEAST
		_feel.exclude = [me().get_rid()]
	var space := level.get_world_3d().direct_space_state
	_feel.transform = Transform3D(Basis(), me().global_position + Vector3(0, 0.75, 0))
	var best := v
	var most := -1.0
	for a: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6, 2.1, -2.1]:
		var w := v.rotated(a * _side)
		var long := minf(far, 1.7 if a == 0.0 else 1.1)
		_feel.motion = Vector3(w.x, 0, w.y) * long
		var u := space.cast_motion(_feel)[0]
		if u > 0.98:
			if a < 0.0:
				_side = -_side
			return w
		if u * long > most + 0.3:
			most = u * long
			best = w
	return best


## Onto a stone: runs at it, jumps at the edge and brakes over its middle.
func _leap(to: Vector3) -> void:
	var p := me()
	var d := Vector2(to.x - p.global_position.x, to.z - p.global_position.z)
	p.jump_held = true
	if not p.is_on_floor():
		p.move = (d * 1.7).limit_length(1.0)
		return
	var edge := maxf(absf(d.x), absf(d.y)) - 0.95
	if edge < -0.05 and absf(p.global_position.y - to.y) < 0.3:
		p.move = (d * 1.5).limit_length(1.0) if d.length() > 0.3 else Vector2.ZERO
		return
	p.move = d.normalized()
	var base := level.platform_node(p.platform_id)
	var left := 9.0 if base == null else 0.95 - maxf(absf(p.global_position.x - base.global_position.x), absf(p.global_position.z - base.global_position.z))
	if edge < 0.75 or left < 0.30:
		p.press_jump()


## Goes toward a place, round whatever is in the way. True when it is there.
func _walk(to: Vector3, near: float, delta: float) -> bool:
	var p := me()
	var d := Vector2(to.x - p.global_position.x, to.z - p.global_position.z)
	if to.distance_to(_goal) > 0.5:
		_goal = to
		_best = 1e9
		_stuck = 0.0
	if d.length() < near:
		p.move = Vector2.ZERO
		return true
	_stuck = 0.0 if d.length() < _best - 0.04 else _stuck + delta
	_best = minf(_best, d.length())
	if _stuck > 0.45 and _dodge <= 0.0:
		_dodge = 0.40
		_side = -_side
		_stuck = 0.0
		_best = 1e9
	_dodge -= delta
	var v := d.normalized()
	_look -= 1
	if _look <= 0 or _way == Vector2.ZERO:
		_look = 4
		_way = _free(v, d.length())
	if _dodge > 0.0:
		p.move = v.rotated(_side * 1.35)
	else:
		p.move = _way * clampf(d.length() * 1.8, 0.35, 1.0)
	return false
