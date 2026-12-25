class_name Swooper
extends Part
## An eagle that guards its cliff. It circles, screams, and then dives at the
## explorer on the rock. The helper can hit it before it gets there; the climber
## can leap aside in the last moment.

var spot := Vector3.ZERO
var _goal := Vector3.ZERO
var _yaw := 0.0
var _time := 0.0
var _next := 9.0
var _mark_at := Vector3.ZERO
var _from := Vector3.ZERO
var _bit := false
var _send := 0.0
var _body: Node3D
var _wings: Array[Node3D] = []
var _mark: Node3D
var _t := 0.0


func _ready() -> void:
	reach = 0.0
	spot = global_position
	_goal = spot
	position = Vector3.ZERO
	_body = Node3D.new()
	add_child(_body)
	var b := Color(0.36, 0.24, 0.18)
	_body.add_child(Vox.node([[Vector3.ZERO, Vector3(0.50, 0.42, 1.10), b], [Vector3(0, 0.16, 0.66), Vector3(0.36, 0.36, 0.38), Color(0.98, 0.97, 0.93)], [Vector3(0, 0.09, 0.93), Vector3(0.14, 0.15, 0.22), Props.GOLD], [Vector3(0.14, 0.22, 0.80), Vector3(0.08, 0.07, 0.07), Color(1.0, 0.30, 0.15), true], [Vector3(-0.14, 0.22, 0.80), Vector3(0.08, 0.07, 0.07), Color(1.0, 0.30, 0.15), true], [Vector3(0, 0, -0.76), Vector3(0.52, 0.10, 0.52), Color(0.98, 0.97, 0.93)], [Vector3(0.12, -0.28, 0.24), Vector3(0.10, 0.20, 0.18), Props.GOLD], [Vector3(-0.12, -0.28, 0.24), Vector3(0.10, 0.20, 0.18), Props.GOLD]], 0.03))
	for s: float in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(s * 0.22, 0.10, 0.05)
		w.add_child(Vox.node([[Vector3(s * 0.46, 0, 0), Vector3(0.92, 0.10, 0.70), b], [Vector3(s * 1.14, 0, -0.06), Vector3(0.54, 0.08, 0.54), b.darkened(0.15)], [Vector3(s * 1.54, 0, -0.14), Vector3(0.34, 0.06, 0.34), b.darkened(0.3)]], 0.02))
		_body.add_child(w)
		_wings.append(w)
	_mark = Vox.node(FreeWall._halo_boxes().map(func(q): return [q[0] * 1.15, q[1] * 1.3, Color(1.0, 0.25, 0.18), true]), 0.0)
	_mark.visible = false
	add_child(_mark)
	visible = false


func hunted() -> Player:
	for w: FreeWall in level.free_walls():
		if w.part_no >= 2:
			var p: Player = level.players[w.climber()]
			return p if p.cling == w else null
	return null


func aim_spots(who: String) -> Array:
	var p := hunted()
	return [[id, spot, 0.85]] if visible and state.mode in ["scream", "dive"] and p and p.who != who else []


func struck_by(_who: String, _tool: String, _m: int) -> void:
	if state.mode in ["scream", "dive"]:
		_enter("flee", {"hit": true})


func _enter(mode: String, more := {}) -> void:
	_time = 0.0
	_from = spot
	var s := {"mode": mode}
	s.merge(more, true)
	level.set_state(id, s)


func host_step(delta: float) -> void:
	_time += delta
	var p := hunted()
	match state.mode:
		"away":
			_next -= delta if p else 0.0
			if p and _next <= 0.0:
				_next = 15.0
				spot = p.global_position + Vector3(11.0 if int(level.clock) % 2 else -11.0, 5.0, 4.0)
				_bit = false
				_enter("scream")
		"scream": # hangs in the air beside the wall, so the helper has time to aim
			if p == null:
				_enter("flee", {"hit": false})
				return
			var side := signf(spot.x - p.global_position.x)
			var at := p.global_position + Vector3(side * 5.0, 3.0 + sin(_time * 3.0) * 0.4, 3.4)
			spot = spot.lerp(at, 1.0 - exp(-2.4 * delta))
			_mark_at = p.global_position + Vector3(0, 0.9, 0.2)
			if _time > 4.2:
				_enter("dive", {"to": _mark_at})
		"dive":
			var k := clampf(_time / 0.95, 0.0, 1.0)
			spot = _from.lerp(state.to, k * k)
			if p and not _bit and spot.distance_to(level.place_of(p.who) + Vector3(0, 0.9, 0)) < 1.0:
				_bit = true
				level.hurt(p.who, spot)
			if k >= 1.0:
				_enter("flee", {"hit": false})
		"flee":
			spot += Vector3(signf(spot.x - 40.0) * 5.0 if spot.x > 40 else -6.0, 6.5, 3.5) * delta
			if _time > 2.0:
				_enter("away")
	_send -= delta
	if _send <= 0.0 and level.linked():
		_send = 0.066
		_stream.rpc(spot)


@rpc("authority", "call_remote", "unreliable_ordered")
func _stream(p: Vector3) -> void:
	_goal = p


func apply(old: Dictionary, instant: bool) -> void:
	visible = state.mode != "away"
	if instant or old.get("mode", "") == state.mode:
		return
	if not level.is_host():
		_time = 0.0
	match state.mode:
		"scream":
			Sfx.play("eagle", 1.0, 3.0, spot)
			var p := hunted()
			if p and p.who != level.active:
				level.toast.emit("An eagle! Hit it before it dives")
			elif p:
				level.toast.emit("An eagle! Leap aside when it dives")
		"dive":
			Sfx.play("whoosh", 0.8, 4.0, spot)
		"flee":
			if state.get("hit", false):
				Sfx.play("yelp", 1.5, 0.0, spot)
				Fx.sparkle(level, spot, Color(0.9, 0.85, 0.75), 24)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var was := _body.global_position
	if not level.is_host():
		_time += delta # only for the red mark, which shrinks
		spot = spot.lerp(_goal, 1.0 - exp(-12.0 * delta))
	_body.global_position = spot
	var d := spot - was
	var p := hunted()
	if state.mode == "scream" and p:
		d = p.global_position - spot
	if Vector2(d.x, d.z).length() > 0.004:
		_yaw = lerp_angle(_yaw, atan2(d.x, d.z), 1.0 - exp(-8.0 * delta))
	_body.rotation = Vector3(0.7 if state.mode == "dive" else 0.1, _yaw, 0)
	for i in 2:
		_wings[i].rotation.z = (0.9 if state.mode == "dive" else sin(_t * 11.0) * 0.6) * (1.0 if i else -1.0)
	_mark.visible = state.mode in ["scream", "dive"] and p != null
	if _mark.visible:
		_mark.global_position = p.global_position + Vector3(0, 0.9, 0.45) if state.mode == "scream" else state.to as Vector3
		_mark.scale = Vector3.ONE * (1.25 - 0.45 * clampf(_time / 4.2, 0.0, 1.0) + sin(_t * 12.0) * 0.05)
