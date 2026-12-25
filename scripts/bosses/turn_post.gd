class_name TurnPost
extends Lever
## A post that turns something: hold it and push the stick to the left or right. The phone that
## holds it turns it at once and tells the others. With `stops` it catches there. Whoever knocks
## it aside (host) calls `knock`; the hand opens then.

var speed := 45.0 ## degrees a second with the stick right at the edge
var least := -180.0
var most := 180.0
var stops: Array = [] ## degrees
var top: Node3D ## what turns with it; its own arm turns anyway
var angle := 0.0 ## where it is on this phone
var _wait := 0.0
var _told := 0.0
var _last_stop := 0
var _idle := 0.0


func _ready() -> void:
	super()
	angle = state.get("angle", 0.0)
	_told = angle


## How much this stick would turn it, -1 to 1.
func push_of(move: Vector2) -> float: return move.x


var pushed := false ## the stick was already pushed when the button was pressed, on the phone of whoever holds it


## The angle at which the hand leaves it.
func left_at() -> float: return angle


## Where the stick has to point for this push, for the companion and the test bot.
func stick(push: float) -> Vector2: return Vector2(push, 0)


## Every step of the physics on the phone whose explorer holds it. push: -1 to 1, right is positive
func turn(push: float, delta: float) -> void:
	_wait -= delta
	var was := angle
	if absf(push) > 0.12:
		angle = clampf(angle + push * absf(push) * speed * delta, least, most)
		_idle = 0.0
	else:
		_idle += delta
		if not stops.is_empty() and _idle > 0.05: # it slips into the closest stop
			angle = move_toward(angle, _stop(), 90.0 * delta)
	if not stops.is_empty():
		var n := stops.find(_stop())
		if n != _last_stop:
			_last_stop = n
			Sfx.play("dial", 1.0, 0.0, global_position)
			if level.active == state.by:
				Settings.buzz(15)
	if absf(angle - _told) > 0.15 and (_wait <= 0.0 or was == angle):
		_wait = 0.1
		_told = angle
		level.turned(id, angle)


func _stop() -> float:
	var best: float = stops[0]
	for s: float in stops:
		best = s if absf(s - angle) < absf(best - angle) else best
	return best


## Host: something pushes it to another place, and nobody holds it any more.
func knock(to: float) -> void:
	level.set_state(id, {"by": "", "angle": clampf(to, least, most), "knocks": state.get("knocks", 0) + 1})


func apply(old: Dictionary, instant: bool) -> void:
	super(old, instant)
	var by: String = state.get("by", "")
	if by == "" or not level.players[by].local or old.get("knocks", 0) != state.get("knocks", 0) or instant:
		_told = state.get("angle", 0.0)
		if instant or by != "" and level.players[by].local:
			angle = _told


func _process(delta: float) -> void:
	var by: String = state.get("by", "")
	if by == "" or not level.players[by].local:
		angle = lerpf(angle, state.get("angle", 0.0), 1.0 - exp(-14.0 * delta))
	if top:
		top.rotation.y = deg_to_rad(-angle)
	_arm.rotation = Vector3(0, deg_to_rad(-angle), 0)
