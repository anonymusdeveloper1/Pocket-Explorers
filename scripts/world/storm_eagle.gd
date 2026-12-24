class_name StormEagle
extends Creature
## The boss of Eagle Cliff. High in the air only arrows reach it: Coral ties a rope
## to each of its legs, and two ropes pull it down. On the ground only the hammer
## helps: Orange hits the golden crown. After three rounds it gives up.
## It attacks by falling on a spot that glows red just before.

const HOVER := [3.6, 3.0, 2.5] ## seconds in the air, shorter every round
const RING := 1.75

var _from := Vector3.ZERO
var _wings: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _ring: Node3D
var _cords: Array[Node3D] = []
var _beat := 0.0


func _init() -> void:
	kind = "storm"


func fact(k: String) -> float:
	return {"hp": 3.0, "speed": 4.2, "near": 5.0, "warn": 1.0, "leap": 9.0, "rest": 1.3, "size": 1.3}[k]


func heart() -> Vector3: return spot + Vector3(0, 1.3, 0)
func air() -> bool: return state.mode in ["prowl", "warn"]
func round_() -> int: return clampi(3 - int(state.hp), 0, 2)


func aim_spots(who: String) -> Array:
	var out := []
	if level.players[who].gear == "hammer":
		if state.mode == "stun":
			out.append([id, spot + Vector3(sin(yaw) * 1.1, 1.7, cos(yaw) * 1.1), 0.95])
	elif air():
		for i in 2:
			if not state.get("ropes", 0) >> i & 1:
				out.append(["%s@%d" % [id, i], foot(i), 0.62])
	return out


func foot(i: int) -> Vector3:
	return spot + Vector3(cos(yaw), 0, -sin(yaw)) * (0.45 if i else -0.45) + Vector3(0, 0.15, 0)


func struck_by(who: String, tool: String, m: int) -> void:
	if tool == "hammer" and state.mode == "stun":
		var hp: int = state.hp - 1
		_dir = Vector3.ZERO
		_enter("flee" if hp <= 0 else "rise", {"hp": hp, "ropes": 0, "hits": state.get("hits", 0) + 1})
	elif tool != "hammer" and air():
		var r: int = state.get("ropes", 0) | 1 << m
		if r == 3:
			_enter("fall", {"ropes": r, "hits": state.get("hits", 0) + 1})
		else:
			level.set_state(id, {"ropes": r, "hits": state.get("hits", 0) + 1})
	elif tool == "hammer":
		level.event.rpc("wrong_text", id, "Too high for the hammer. Coral has to pull it down")
	else:
		level.event.rpc("wrong_text", id, "Its feathers are too thick. Orange, hit the crown!")


## From up there it sees everybody; it takes turns, so nobody is hunted all the time.
func _prey() -> Player:
	var up: Array = level.players.values().filter(func(p): return not p.down)
	return up[int(state.get("turn", 0)) % up.size()] if not up.is_empty() else null


func _enter(mode: String, more := {}) -> void:
	_from = spot
	super(mode, more)


func host_step(delta: float) -> void:
	_time += delta
	var k := level.pack()
	if k == null:
		return
	var mid := Vector3(k.area.get_center().x, k.global_position.y, k.area.get_center().y)
	match state.mode:
		"prowl": # circles over the summit, legs hanging down
			var a := level.clock * 0.55 * _side
			var at := mid + Vector3(cos(a) * 5.6, 3.5 + sin(level.clock * 2.0) * 0.3, sin(a) * 2.6 - 0.6)
			spot = spot.lerp(at, 1.0 - exp(-2.2 * delta))
			var p := _prey()
			if p:
				_to_yaw = atan2(p.global_position.x - spot.x, p.global_position.z - spot.z)
				if _time > HOVER[round_()]:
					_enter("warn", {"at": p.who, "to": Vector3(p.global_position.x, mid.y, p.global_position.z), "turn": int(state.get("turn", 0)) + 1})
		"warn": # the ring stays where the explorer was: step out of it
			var to: Vector3 = state.to
			spot = spot.lerp(to + Vector3(0, 4.6, 0), 1.0 - exp(-4.0 * delta))
			if _time > 1.15 - round_() * 0.12:
				_enter("leap")
		"leap":
			var t := clampf(_time / 0.34, 0.0, 1.0)
			spot = _from.lerp(state.to, t * t)
			if t >= 1.0 and not _bit:
				_bit = true
				for p: Player in level.players.values():
					if Vector2(p.global_position.x - spot.x, p.global_position.z - spot.z).length() < RING and p.global_position.y < spot.y + 1.2:
						level.hurt(p.who, spot)
				_enter("rest")
		"rest":
			if _time > fact("rest"):
				_side = -_side
				_enter("rise")
		"fall": # both ropes hold: down it comes
			var to := Vector3(clampf(spot.x, mid.x - 6.0, mid.x + 6.0), mid.y, clampf(spot.z, mid.z - 1.8, mid.z + 2.0))
			var t := clampf(_time / 0.7, 0.0, 1.0)
			spot = _from.lerp(to, t * t)
			if t >= 1.0:
				_enter("stun")
		"stun":
			if _time > 6.0 - round_() * 0.6: # it tears the ropes
				_enter("rise", {"ropes": 0})
		"rise":
			spot = _from + Vector3(0, 3.4, 0) * smoothstep(0.0, 1.0, clampf(_time / 0.8, 0.0, 1.0))
			if _time > 0.8:
				_enter("prowl")
		"flee":
			spot += Vector3(4.0, 6.0, -5.0) * delta
			_to_yaw = 2.5
			if _time > 2.6:
				_enter("gone")
	_goal = spot
	_send -= delta
	if _send <= 0.0 and level.linked():
		_send = 0.05
		_stream.rpc(spot, _to_yaw)


func wake() -> void:
	_side = 1.0
	spot = get_meta("home") + Vector3(6, 7, -3)
	_enter("prowl", {"hp": 3, "ropes": 0})


# --- Looks -----------------------------------------------------------------------------------

func apply(old: Dictionary, instant: bool) -> void:
	visible = state.mode != "away" and state.mode != "gone"
	if instant or old.is_empty():
		return
	if old.get("hits", 0) != state.get("hits", 0):
		_flash = 1.0
		Fx.sparkle(level, heart(), Color(1.0, 0.9, 0.5), 30)
		Sfx.play("rope" if air() or state.mode == "fall" else "stone_hit", 1.0, 2.0, spot)
	if old.get("mode", "") == state.mode:
		return
	match state.mode:
		"prowl":
			if old.get("mode", "") == "away":
				Sfx.play("eagle", 0.6, 6.0, spot)
				level.shake(0.25)
		"warn":
			Sfx.play("eagle", 0.8, 3.0, spot)
		"leap":
			Sfx.play("whoosh", 0.6, 5.0, spot)
		"rest", "stun":
			Sfx.play("stone_hit", 0.8, 5.0, spot)
			Fx.dust(level, spot, 34)
			Fx.ring(level, spot + Vector3(0, 0.1, 0), Color(1, 0.95, 0.85), RING * 2.0, 0.4)
			level.shake(0.3)
			if state.mode == "stun":
				level.toast.emit("It is down! Orange, hit the golden crown")
		"rise", "flee":
			Sfx.play("roar", 1.3, 2.0, spot)
			Fx.dust(level, spot, 20)


func _build_storm() -> void:
	var b := Color(0.20, 0.24, 0.42)
	var l := Color(0.36, 0.44, 0.70)
	var w := Color(0.95, 0.96, 1.0)
	var glow := Color(0.45, 0.85, 1.0)
	_body.add_child(Vox.node([[Vector3(0, 1.15, -0.10), Vector3(1.25, 1.10, 1.90), b], [Vector3(0, 1.30, 0.62), Vector3(1.40, 1.25, 0.80), b.lightened(0.07)], [Vector3(0, 0.95, 0.80), Vector3(1.00, 0.70, 0.62), l], [Vector3(0, 1.20, 1.03), Vector3(0.24, 0.50, 0.10), glow, true], [Vector3(0, 1.20, -1.35), Vector3(0.90, 0.24, 0.90), b.darkened(0.1)], [Vector3(-0.42, 1.18, -1.95), Vector3(0.40, 0.16, 0.90), l], [Vector3(0.42, 1.18, -1.95), Vector3(0.40, 0.16, 0.90), l], [Vector3(0, 1.20, -2.10), Vector3(0.40, 0.18, 1.00), w], [Vector3(0.45, 1.76, 0.0), Vector3(0.24, 0.14, 1.20), glow, true], [Vector3(-0.45, 1.76, 0.0), Vector3(0.24, 0.14, 1.20), glow, true]], 0.06))
	_head = Node3D.new()
	_head.position = Vector3(0, 1.95, 1.05)
	_head.add_child(Vox.node([[Vector3(0, 0, 0.05), Vector3(0.92, 0.84, 0.86), w], [Vector3(0, -0.40, -0.10), Vector3(1.04, 0.30, 0.80), w.darkened(0.08)], [Vector3(0, -0.06, 0.66), Vector3(0.40, 0.36, 0.52), Props.GOLD], [Vector3(0, -0.22, 0.90), Vector3(0.24, 0.30, 0.22), Props.GOLD.darkened(0.12)], [Vector3(0.32, 0.12, 0.47), Vector3(0.18, 0.15, 0.08), Color(1.0, 0.55, 0.15), true], [Vector3(-0.32, 0.12, 0.47), Vector3(0.18, 0.15, 0.08), Color(1.0, 0.55, 0.15), true], [Vector3(0.32, 0.27, 0.47), Vector3(0.30, 0.10, 0.12), b], [Vector3(-0.32, 0.27, 0.47), Vector3(0.30, 0.10, 0.12), b]], 0.05))
	var crown := [[Vector3(0, 0.46, 0), Vector3(0.80, 0.16, 0.72), Props.GOLD]]
	for q: Array in [[-0.32, 0.30], [0.0, 0.42], [0.32, 0.30]]:
		crown.append([Vector3(q[0], 0.52 + q[1] * 0.5, 0.26), Vector3(0.18, q[1], 0.16), Props.GOLD])
		crown.append([Vector3(q[0], 0.56 + q[1], 0.26), Vector3(0.12, 0.12, 0.12), Color(1.0, 0.95, 0.6), true])
	_gem = Node3D.new()
	_gem.add_child(Vox.node(crown, 0.03))
	_head.add_child(_gem)
	_body.add_child(_head)
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		n.position = Vector3(s * 0.62, 1.55, 0.25)
		var q := []
		for i in 4: # broad steps of feathers, lighter toward the tips
			var x := 0.55 + i * 0.86
			q.append([Vector3(s * x, 0.0, -0.10 * i), Vector3(0.90, 0.22 - i * 0.03, 1.50 - i * 0.16), b.lerp(l, i * 0.22)])
			q.append([Vector3(s * x, -0.04, -0.92 - i * 0.02), Vector3(0.74, 0.12, 0.52), l.lightened(i * 0.08)])
		q.append([Vector3(s * 1.7, 0.13, 0.36), Vector3(2.9, 0.06, 0.14), glow, true])
		n.add_child(Vox.node(q, 0.04))
		_body.add_child(n)
		_wings.append(n)
	for s: float in [-1.0, 1.0]:
		var f := Node3D.new()
		f.position = Vector3(s * 0.45, 0.70, 0.10)
		f.add_child(Vox.node([[Vector3(0, -0.22, 0), Vector3(0.24, 0.50, 0.24), Props.GOLD], [Vector3(0, -0.52, 0.14), Vector3(0.44, 0.16, 0.52), Props.GOLD.darkened(0.1)], [Vector3(0, -0.36, 0), Vector3(0.40, 0.10, 0.40), Color(1.0, 0.36, 0.33)]], 0.03))
		_body.add_child(f)
		_feet.append(f)
		var c := Vox.node([[Vector3(0, -2.0, 0), Vector3(0.10, 4.0, 0.10), Color(0.95, 0.80, 0.52)]], 0.0)
		c.position = Vector3(0, -0.4, 0)
		c.visible = false
		f.add_child(c)
		_cords.append(c)
	_ring = Vox.node(range(28).map(func(i): return [Vector3(cos(TAU * i / 28.0), 0, sin(TAU * i / 28.0)) * RING, Vector3(0.26, 0.06, 0.26), Color(1.0, 0.22, 0.16), true]) + [[Vector3.ZERO, Vector3(0.5, 0.05, 0.5), Color(1.0, 0.22, 0.16), true]], 0.0)
	_ring.visible = false
	add_child(_ring)


func _process(delta: float) -> void:
	if not visible:
		_ring.visible = false
		return
	if not level.is_host():
		spot = spot.lerp(_goal, 1.0 - exp(-16.0 * delta))
	yaw = lerp_angle(yaw, _to_yaw, 1.0 - exp(-6.0 * delta))
	var mode: String = state.mode
	_beat += delta * (9.0 if mode in ["rise", "warn", "flee"] else 5.0)
	var low := mode in ["rest", "stun"]
	_body.global_position = spot
	_body.rotation = Vector3({"leap": 0.8, "stun": 0.18}.get(mode, 0.0), yaw, sin(_beat * 1.7) * 0.07 if mode == "stun" else 0.0)
	_flash = maxf(_flash - delta * 4.0, 0.0)
	_body.scale = Vector3.ONE * (1.15 + _flash * 0.10)
	for i in 2:
		var s := 1.0 if i else -1.0
		var a := -0.45 if low else (0.9 if mode == "leap" else sin(_beat) * 0.55 + 0.12)
		_wings[i].rotation.z = lerpf(_wings[i].rotation.z, a * s, 1.0 - exp(-12.0 * delta))
		_feet[i].rotation.x = 0.0 if low else sin(_beat * 0.7 + i) * 0.25
		_cords[i].visible = bool(state.get("ropes", 0) >> i & 1)
	_gem.scale = Vector3.ONE * (1.0 + (0.18 + sin(Time.get_ticks_msec() * 0.012) * 0.12 if mode == "stun" else 0.0))
	_ring.visible = mode in ["warn", "leap"]
	if _ring.visible:
		_ring.global_position = (state.to as Vector3) + Vector3(0, 0.08, 0)
		_ring.rotation.y += delta * 2.0
	_mark.visible = false
