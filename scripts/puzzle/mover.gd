class_name Mover
extends Part
## A lift or ferry platform. The host moves `at` (x = progress, y = lane) and
## streams it; each phone moves its own copy so riders stay put.

var from := Vector3.ZERO
var to := Vector3.ZERO
var size := Vector3(2.7, 0.3, 2.7)
var at := Vector2.ZERO
var goal := Vector2.ZERO
var dir := 1.0
var lane_target := 0.0
var _body: AnimatableBody3D
var _sent := Vector2.INF
var _wait := 0.0
var _again := 0.0 ## also at rest it says now and then where it is: the last news may have got lost
var hum := "loop_lift"
var stop := "thunk"


func _ready() -> void:
	from = position
	position = Vector3.ZERO
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	_body.set_meta("platform", id)
	var s := BoxShape3D.new()
	s.size = size
	var c := CollisionShape3D.new()
	c.shape = s
	c.position.y = -size.y * 0.5
	_body.add_child(c)
	var b := []
	var n := 5
	for i in n:
		b.append([Vector3((i + 0.5) * size.x / n - size.x * 0.5, -0.12, 0), Vector3(size.x / n - 0.03, 0.22, size.z - 0.2), Color(0.86, 0.47, 0.20).darkened((i % 2) * 0.1)])
	for sx: float in [-1.0, 1.0]:
		b.append([Vector3(sx * (size.x * 0.5 - 0.09), -0.10, 0), Vector3(0.20, 0.30, size.z), Props.GOLD])
		b.append([Vector3(0, -0.10, sx * (size.z * 0.5 - 0.09)), Vector3(size.x, 0.30, 0.20), Props.GOLD])
	b.append([Vector3(0, 0.0, 0), Vector3(0.7, 0.05, 0.16), Props.GLOW, true])
	b.append([Vector3(0, 0.0, 0), Vector3(0.16, 0.05, 0.7), Props.GLOW, true])
	_body.add_child(Vox.node(b, 0.03))
	add_child(_body)
	_body.position = from
	Hum.on(_body, hum, 0.0, 1.6, stop)
	goal = at


func platform() -> Node3D:
	return _body


func where() -> Vector3:
	return from.lerp(to, at.x) + Vector3(0, 0, at.y)


func reset() -> void:
	at = Vector2(0, state.get("lane", 0.0))
	goal = at
	lane_target = at.y
	dir = 1.0
	_sent = Vector2.INF


func apply(_old: Dictionary, instant: bool) -> void:
	if instant:
		reset()
		if state.has("at"):
			at = state.at
			goal = at
			lane_target = at.y
		_body.position = where()
		_body.reset_physics_interpolation()


## Host: advance while its control is held. Returns true while moving.
func drive(delta: float, secs: float, limit := 1.0) -> bool:
	var next := clampf(goal.x + dir * delta / secs, 0.0, limit)
	var moving := next != goal.x
	goal.x = next
	return moving


func _physics_process(delta: float) -> void:
	if level.is_host():
		goal.y = move_toward(goal.y, lane_target, delta * 2.6)
		at = goal
		_wait -= delta
		_again -= delta
		if (at != _sent or _again <= 0.0) and _wait <= 0.0 and level.linked():
			_wait = 0.05
			_again = 0.5
			_sent = at
			_stream.rpc(at)
	else:
		at = at.lerp(goal, 1.0 - exp(-14.0 * delta))
		if at.distance_to(goal) < 0.0015:
			at = goal
	_body.position = where()


@rpc("authority", "call_remote", "unreliable_ordered")
func _stream(v: Vector2) -> void:
	goal = v
