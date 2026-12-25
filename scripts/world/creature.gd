class_name Creature
extends Part
## A wild animal. The host moves it and decides what it does; both phones show it.
## It never attacks out of nowhere: first it prowls, then it crouches with a red
## mark above it, and only then it jumps. That is the moment to hit it or to dodge.

const KINDS := {
	"wolf": {"hp": 2, "speed": 3.6, "near": 3.6, "warn": 0.75, "leap": 7.5, "rest": 1.5, "size": 0.62},
	"ram": {"hp": 3, "speed": 2.6, "near": 6.4, "warn": 1.05, "leap": 10.5, "rest": 1.6, "size": 0.95},
	"boar": {"hp": 3, "speed": 2.8, "near": 6.0, "warn": 0.95, "leap": 9.0, "rest": 2.2, "size": 0.72},
}

var kind := "wolf"
var spot := Vector3.ZERO ## now, on every phone
var yaw := 0.0
var _goal := Vector3.ZERO
var _goal_v := Vector3.ZERO ## guest: how fast it was going when the host last told
var _quiet := 0.0 ## guest: seconds since then
var _to_yaw := 0.0
var _time := 0.0 ## host: seconds in this mode
var _dir := Vector3.ZERO
var _side := 1.0
var _bit := false
var _send := 0.0
var _body: Node3D
var _bulk: AnimatableBody3D ## what explorers bump into, so nobody walks through an animal
var _legs: Array[Node3D] = []
var _head: Node3D
var _mark: Node3D
var _gem: Node3D ## the weak spot of a guardian
var _walked := 0.0
var _flash := 0.0
var _slump := 0.0


func fact(k: String) -> float: return KINDS[kind][k]
func fighting() -> bool: return state.mode != "away" and state.mode != "gone"
func over() -> bool: return state.mode == "gone" ## beaten, the fight can end
func heart() -> Vector3: return spot + Vector3(0, 0.62, 0)


func _ready() -> void:
	reach = 0.0
	spot = global_position
	set_meta("home", spot)
	_goal = spot
	position = Vector3.ZERO
	_side = 1.0 if hash(id) % 2 else -1.0
	_body = Node3D.new()
	_body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # it glides by itself, twice would stutter
	add_child(_body)
	call("_build_" + kind)
	_bulk = AnimatableBody3D.new()
	_bulk.sync_to_physics = false
	_bulk.collision_layer = Level.BEAST
	_bulk.collision_mask = 0
	_bulk.position = spot # from the first moment where it belongs: a body that jumps takes along whoever touches it
	add_child(_bulk)
	_build_bulk()
	_mark = Vox.node([[Vector3(0, 0.30, 0), Vector3(0.15, 0.42, 0.15), Color(1.0, 0.25, 0.18), true], [Vector3(0, -0.06, 0), Vector3(0.15, 0.15, 0.15), Color(1.0, 0.25, 0.18), true]], 0.0)
	_mark.visible = false
	add_child(_mark)
	visible = false


## Taller than it looks, so nobody hops onto its back.
func _build_bulk() -> void:
	var c := CapsuleShape3D.new()
	c.radius = fact("size") * 0.72
	c.height = maxf(2.6, c.radius * 2.2)
	_bump(c, Vector3(0, c.height * 0.5, 0))


func _bump(s: Shape3D, at: Vector3) -> CollisionShape3D:
	var n := CollisionShape3D.new()
	n.shape = s
	n.position = at
	n.disabled = true
	_bulk.add_child(n)
	return n


## In a leap it is stopped by its own steps, and must not push anybody ahead of it.
func _physics_process(_delta: float) -> void:
	var on: bool = visible and fighting() and not state.mode in ["leap", "flee"]
	_bulk.global_transform = Transform3D(Basis(Vector3.UP, yaw), spot)
	for n: CollisionShape3D in _bulk.get_children():
		n.disabled = not on or n.has_meta("only") and not state.mode in n.get_meta("only")


# --- What the tools do --------------------------------------------------------------------

func aim_spots(who: String) -> Array:
	if not fighting() or state.mode == "flee":
		return []
	if kind == "ram": # the hammer stops it at the head, the arrow has to hit the crystal
		var tool: String = level.players[who].gear
		if tool == "hammer":
			return [[id, spot + Vector3(sin(yaw), 0.95, cos(yaw)) * Vector3(0.8, 1, 0.8), 0.7]] if state.mode != "stun" else []
		return [[id, spot + Vector3(0, 1.75, 0), 0.6]] if state.mode == "stun" else [[id, heart() + Vector3(0, 0.4, 0), 0.7]]
	return [[id, heart(), fact("size")]]


func struck_by(who: String, tool: String, _m: int) -> void:
	if not fighting() or state.mode == "flee":
		return
	var hp: int = state.hp - (2 if tool == "hammer" else 1)
	var from: Vector3 = level.players[who].global_position
	if kind == "ram":
		if tool == "hammer" and state.mode != "stun":
			_dir = Vector3.ZERO
			_enter("stun", {"hits": state.get("hits", 0) + 1})
		elif tool != "hammer" and state.mode == "stun":
			hp = state.hp - 1
			_dir = (spot - from).normalized() * Vector3(1, 0, 1)
			_enter("flee" if hp <= 0 else "prowl", {"hp": hp, "hits": state.get("hits", 0) + 1})
		else:
			level.event.rpc("wrong_text", id, "Too hard! Orange has to stop it first" if tool != "hammer" else "Now Coral has to hit the crystal")
		return
	_dir = (spot - from) * Vector3(1, 0, 1)
	_dir = _dir.normalized() if _dir.length() > 0.1 else Vector3.FORWARD
	_enter("flee" if hp <= 0 else "stun", {"hp": maxi(hp, 0), "hits": state.get("hits", 0) + 1})


# --- Host: what it does ----------------------------------------------------------------------

func wake() -> void:
	spot = get_meta("home")
	_enter("prowl", {"hp": int(fact("hp"))})


func _enter(mode: String, more := {}) -> void:
	_time = 0.0
	_bit = false
	var s := {"mode": mode}
	s.merge(more, true)
	level.set_state(id, s)


func host_step(delta: float) -> void:
	_time += delta
	var prey := _prey()
	match state.mode:
		"prowl": # circles around the closer explorer and looks for a chance
			if prey == null:
				return
			var d := (prey.global_position - spot) * Vector3(1, 0, 1)
			var far := d.length()
			var f := d.normalized()
			var round_ := f.cross(Vector3.UP) * _side
			var v := f * clampf((far - fact("near")) * 0.8, -1.0, 1.0) + round_ * 0.75
			_move(v.normalized() * fact("speed"), delta)
			_to_yaw = atan2(f.x, f.z)
			if _time > 1.4 + float(hash(id) % 7) * 0.22 and far < fact("near") + 1.4 and level.may_attack(self):
				_dir = f
				_enter("warn", {"at": prey.who})
		"warn":
			var p: Player = level.players[state.at]
			var d := (p.global_position - spot) * Vector3(1, 0, 1)
			if _time < fact("warn") * 0.7: # the last bit it no longer follows, so a step aside helps
				_dir = d.normalized()
			_to_yaw = atan2(_dir.x, _dir.z)
			if _time > fact("warn"):
				_enter("leap")
		"leap":
			_move(_dir * fact("leap"), delta)
			for p: Player in level.players.values():
				if not _bit and level.place_of(p.who).distance_to(spot) < fact("size") + 0.45:
					_bit = true
					level.hurt(p.who, spot)
					_dir = (spot - p.global_position) * Vector3(1, 0, 1) # bounces off, never through
					_dir = _dir.normalized() * 0.55 if _dir.length() > 0.05 else -_dir
			if _time > 0.55:
				_side = -_side
				_enter("rest")
		"rest":
			if _time > fact("rest"):
				_enter("prowl")
		"stun":
			_move(_dir * maxf(5.0 - _time * 14.0, 0.0), delta)
			if _time > (4.5 if kind == "ram" else 1.0):
				_enter("prowl")
		"flee":
			var out: Vector3 = (spot - level.players.orange.global_position) * Vector3(1, 0, 1)
			_move((out.normalized() + _dir * 0.6).normalized() * fact("speed") * 1.7, delta, true)
			_to_yaw = atan2(out.x, out.z)
			if _time > 1.5:
				_enter("gone")
	_send -= delta
	if _send <= 0.0 and level.linked():
		_send = 0.066
		_stream.rpc(spot, _to_yaw)


func _prey() -> Player:
	var best: Player = null
	for p: Player in level.players.values():
		if not p.down and absf(p.global_position.y - spot.y) < 2.5 and (best == null or p.global_position.distance_to(spot) < best.global_position.distance_to(spot)):
			best = p
	return best


## One step over walkable ground, sliding along what is in the way.
func _move(v: Vector3, delta: float, out := false) -> void:
	for d: Vector3 in [v, Vector3(v.x, 0, 0), Vector3(0, 0, v.z)]:
		var to := spot + d * delta
		if not out and level.players.values().any(func(p): return p.global_position.distance_to(to) < fact("size") + 0.30 and p.global_position.distance_to(to) < p.global_position.distance_to(spot)):
			continue # an explorer stands there
		var y := level.walk_height(to.x, to.z)
		if not is_nan(y) and absf(y - spot.y) < 0.6 and (out or level.creature_fits(self, to)):
			spot = to
			_goal = spot
			return
	if not out:
		_side = -_side


@rpc("authority", "call_remote", "unreliable_ordered")
func _stream(p: Vector3, y: float, v := Vector3.ZERO) -> void:
	_goal = p
	_goal_v = v
	_to_yaw = y
	_quiet = 0.0


# --- Looks -----------------------------------------------------------------------------------

func apply(old: Dictionary, instant: bool) -> void:
	visible = state.mode != "away" and state.mode != "gone"
	if instant or old.get("mode", "") == state.mode and old.get("hits", 0) == state.get("hits", 0):
		return
	match state.mode:
		"prowl":
			if old.get("mode", "") == "away":
				Fx.dust(level, spot, 10)
				Sfx.play("growl", randf_range(0.9, 1.1), 0.0, spot)
		"warn":
			Sfx.play("growl", 1.2, 2.0, spot)
		"leap":
			Sfx.play("whoosh", 1.1, 0.0, spot)
		"stun", "flee":
			_flash = 1.0
			if kind == "ram":
				Sfx.play("stone_hit", randf_range(0.95, 1.05), 2.0, spot)
			else:
				Sfx.play("yelp", randf_range(0.95, 1.1), 0.0, spot)
			Fx.sparkle(level, heart(), Color(1, 0.95, 0.7), 16)
			Fx.dust(level, spot, 10)
			level.shake(0.06)
		"gone":
			Fx.dust(level, spot, 14)


func _process(delta: float) -> void:
	if not visible:
		return
	var was := spot
	if not level.is_host():
		spot = spot.lerp(_goal, 1.0 - exp(-14.0 * delta))
	yaw = lerp_angle(yaw, _to_yaw, 1.0 - exp(-10.0 * delta))
	var mode: String = state.mode
	var hop := 0.0
	if mode == "leap":
		_slump = move_toward(_slump, -0.25, delta * 6.0)
		hop = 0.35
	elif mode == "warn":
		_slump = move_toward(_slump, 0.22, delta * 2.0)
	else:
		_slump = move_toward(_slump, 0.30 if mode == "stun" else 0.0, delta * 3.0)
	_body.global_position = _body.global_position.lerp(spot + Vector3(0, hop - maxf(_slump, 0.0) * 0.4, 0), 1.0 - exp(-20.0 * delta)) if _body.global_position.distance_to(spot) < 3.0 else spot
	_body.rotation = Vector3(_slump * 0.5, yaw, sin(Time.get_ticks_msec() * 0.03) * 0.10 if mode == "stun" else 0.0)
	_walked += (Vector2(spot.x - was.x, spot.z - was.z).length() if not level.is_host() else fact("speed") * delta * (0.0 if mode in ["warn", "rest", "stun"] else (2.0 if mode in ["leap", "flee"] else 1.0)))
	for i in _legs.size():
		_legs[i].rotation.x = sin(_walked * 3.4 + (0.0 if i in [0, 3] else PI)) * 0.7
	if _head:
		_head.rotation.x = lerpf(_head.rotation.x, 0.35 if mode == "warn" else 0.0, delta * 8.0)
	_mark.visible = mode == "warn"
	if _gem:
		_gem.scale = Vector3.ONE * (1.0 + (0.25 + sin(Time.get_ticks_msec() * 0.012) * 0.15 if mode == "stun" else 0.0))
	_mark.global_position = spot + Vector3(0, (2.3 if kind == "ram" else 1.55) + sin(Time.get_ticks_msec() * 0.02) * 0.06, 0)
	_flash = maxf(_flash - delta * 5.0, 0.0)
	_body.scale = Vector3.ONE * (1.0 + _flash * 0.16)


func _leg(at: Vector3, size: Vector3, c: Color) -> void:
	var n := Node3D.new()
	n.position = at
	n.add_child(Vox.node([[Vector3(0, -size.y * 0.5, 0), size, c], [Vector3(0, -size.y + 0.05, 0.04), Vector3(size.x + 0.03, 0.10, size.z + 0.08), c.darkened(0.3)]], 0.02))
	_body.add_child(n)
	_legs.append(n)


func _build_wolf() -> void:
	var g := Color(0.44, 0.46, 0.56)
	var l := Color(0.74, 0.76, 0.84)
	_body.add_child(Vox.node([[Vector3(0, 0.62, -0.05), Vector3(0.44, 0.42, 0.95), g], [Vector3(0, 0.66, 0.26), Vector3(0.54, 0.52, 0.46), g.lightened(0.08)], [Vector3(0, 0.46, 0.10), Vector3(0.36, 0.16, 0.70), l], [Vector3(0, 0.78, -0.62), Vector3(0.18, 0.18, 0.46), g], [Vector3(0, 0.80, -0.88), Vector3(0.14, 0.14, 0.20), l]], 0.035))
	_head = Node3D.new()
	_head.position = Vector3(0, 0.90, 0.52)
	_head.add_child(Vox.node([[Vector3(0, 0, 0.06), Vector3(0.42, 0.38, 0.38), g.lightened(0.05)], [Vector3(0, -0.07, 0.34), Vector3(0.22, 0.20, 0.28), l], [Vector3(0, -0.01, 0.49), Vector3(0.11, 0.09, 0.06), Color(0.10, 0.10, 0.14)], [Vector3(0.14, 0.26, 0.0), Vector3(0.12, 0.20, 0.10), g.darkened(0.15)], [Vector3(-0.14, 0.26, 0.0), Vector3(0.12, 0.20, 0.10), g.darkened(0.15)], [Vector3(0.12, 0.06, 0.26), Vector3(0.08, 0.07, 0.04), Color(1.0, 0.80, 0.20), true], [Vector3(-0.12, 0.06, 0.26), Vector3(0.08, 0.07, 0.04), Color(1.0, 0.80, 0.20), true]], 0.03))
	_body.add_child(_head)
	for z: float in [0.32, -0.38]:
		for x: float in [-0.15, 0.15]:
			_leg(Vector3(x, 0.46, z), Vector3(0.14, 0.46, 0.15), g.darkened(0.1))


func _build_boar() -> void:
	var g := Color(0.42, 0.29, 0.22)
	_body.add_child(Vox.node([[Vector3(0, 0.62, -0.05), Vector3(0.62, 0.58, 1.05), g], [Vector3(0, 0.95, 0.05), Vector3(0.16, 0.16, 0.85), g.darkened(0.35)], [Vector3(0, 0.72, -0.62), Vector3(0.07, 0.07, 0.22), g.darkened(0.2)]], 0.04))
	_head = Node3D.new()
	_head.position = Vector3(0, 0.62, 0.56)
	_head.add_child(Vox.node([[Vector3(0, 0, 0.08), Vector3(0.48, 0.46, 0.40), g.lightened(0.06)], [Vector3(0, -0.10, 0.36), Vector3(0.28, 0.24, 0.24), Color(0.86, 0.58, 0.50)], [Vector3(0.17, -0.10, 0.42), Vector3(0.07, 0.20, 0.07), Color(1, 0.98, 0.9)], [Vector3(-0.17, -0.10, 0.42), Vector3(0.07, 0.20, 0.07), Color(1, 0.98, 0.9)], [Vector3(0.18, 0.24, -0.02), Vector3(0.14, 0.14, 0.08), g.darkened(0.2)], [Vector3(-0.18, 0.24, -0.02), Vector3(0.14, 0.14, 0.08), g.darkened(0.2)], [Vector3(0.15, 0.08, 0.29), Vector3(0.07, 0.07, 0.04), Color(1.0, 0.35, 0.20), true], [Vector3(-0.15, 0.08, 0.29), Vector3(0.07, 0.07, 0.04), Color(1.0, 0.35, 0.20), true]], 0.03))
	_body.add_child(_head)
	for z: float in [0.34, -0.38]:
		for x: float in [-0.20, 0.20]:
			_leg(Vector3(x, 0.38, z), Vector3(0.16, 0.38, 0.17), g.darkened(0.2))


## A guardian of stone: a wall in front, a glowing crystal on its back.
func _build_ram() -> void:
	var g := Color(0.52, 0.52, 0.60)
	var m := Color(0.42, 0.62, 0.30)
	_body.add_child(Vox.node([[Vector3(0, 0.95, -0.10), Vector3(0.95, 0.85, 1.45), g], [Vector3(0, 1.05, 0.45), Vector3(1.12, 1.00, 0.60), g.lightened(0.07)], [Vector3(0.30, 1.42, -0.30), Vector3(0.40, 0.14, 0.60), m], [Vector3(-0.28, 1.44, -0.05), Vector3(0.36, 0.14, 0.44), m.lightened(0.08)], [Vector3(0, 1.10, -0.90), Vector3(0.24, 0.24, 0.24), g.darkened(0.15)]], 0.05))
	_head = Node3D.new()
	_head.position = Vector3(0, 1.10, 0.92)
	var b := [[Vector3(0, 0, 0.06), Vector3(0.62, 0.62, 0.50), g.lightened(0.10)], [Vector3(0, -0.16, 0.36), Vector3(0.42, 0.30, 0.22), g], [Vector3(0.18, 0.08, 0.33), Vector3(0.12, 0.09, 0.05), Color(0.45, 0.95, 1.0), true], [Vector3(-0.18, 0.08, 0.33), Vector3(0.12, 0.09, 0.05), Color(0.45, 0.95, 1.0), true]]
	for s: float in [-1.0, 1.0]: # curled horns
		for q: Array in [[0.38, 0.30, -0.02, 0.30], [0.58, 0.22, -0.10, 0.28], [0.66, 0.00, -0.04, 0.26], [0.62, -0.18, 0.12, 0.22], [0.52, -0.24, 0.28, 0.18]]:
			b.append([Vector3(s * q[0], q[1], q[2]), Vector3.ONE * q[3], Color(0.86, 0.78, 0.62)])
	_head.add_child(Vox.node(b, 0.04))
	_body.add_child(_head)
	for z: float in [0.42, -0.58]:
		for x: float in [-0.32, 0.32]:
			_leg(Vector3(x, 0.60, z), Vector3(0.28, 0.60, 0.28), g.darkened(0.12))
	_gem = Node3D.new()
	_gem.position = Vector3(0, 1.62, -0.30)
	_gem.add_child(Vox.node([[Vector3(0, 0.14, 0), Vector3(0.26, 0.50, 0.26), Color(0.40, 0.92, 1.0), true], [Vector3(0.18, 0.02, 0.05), Vector3(0.16, 0.30, 0.16), Color(0.40, 0.92, 1.0), true], [Vector3(-0.17, 0.0, -0.06), Vector3(0.15, 0.26, 0.15), Color(0.40, 0.92, 1.0), true]], 0.02))
	_body.add_child(_gem)
