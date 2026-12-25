class_name BipedRig
extends BossRig
## The body of a boss on two legs: Digmore, King Nutkin and Grum. Joints every pose can use: lean
## (forward round the hips), sink (down, in metres), tilt and twist (to its left), chest, head
## (down), head_y; for each arm up (how far it is raised ahead, half a turn is straight up), out
## (sideways), in (a raised arm in front of the body) and bend (the lower arm); spread (feet further out).

var stride := 0.45
var step_time := 0.34
var step_high := 0.22
var bob := 0.06
var sway := 0.10 ## how far it leans over the foot that stands


func _init() -> void:
	super()
	joints = {
		"lean": [1.7, 0.58], "sink": [2.0, 0.50], "tilt": [1.7, 0.50], "twist": [1.7, 0.55], "chest": [1.9, 0.55], "head": [2.2, 0.52], "head_y": [2.2, 0.60], "head_r": [2.0, 0.50],
		"up_l": [2.1, 0.50], "out_l": [2.0, 0.50], "bend_l": [2.4, 0.46], "up_r": [2.1, 0.50], "out_r": [2.0, 0.50], "bend_r": [2.4, 0.46], "in_l": [2.1, 0.50], "in_r": [2.1, 0.50], "spread": [2.2, 0.80], "limp": [2.6, 0.95],
	}


func _setup() -> void:
	add_foot("LegL", "FootL" if has_bone("FootL") else "", 0)
	add_foot("LegR", "FootR" if has_bone("FootR") else "", 1)


func _move(dt: float) -> void:
	var side := 0.0
	var up := 0.0
	for f in feet:
		side += f.high * signf(f.home.x)
		up += f.high
		f.free = clampf(a.limp, 0.0, 1.0)
		f.out = Vector3(signf(f.home.x) * a.spread, 0, 0)
	var f_ahead := push.dot(Vector3(sin(_yaw_was), 0, cos(_yaw_was)))
	var roll := go("roll", side * sway / maxf(step_high, 0.05) - spin * 0.02, dt) # over the foot that stands
	_turn("Root", Basis(Vector3.UP, a.twist * 0.4) * Basis(Vector3.BACK, a.tilt + roll) * Basis(Vector3.RIGHT, a.lean + clampf(-f_ahead * 0.012, -0.14, 0.14)), Vector3(-roll * 0.5, -a.sink - a.dip * 0.09 + up * bob + life(0.0) * 0.012, 0))
	_turn("Chest", Basis(Vector3.UP, a.twist * 0.6 - spin * 0.08) * Basis(Vector3.BACK, -roll * 0.5) * Basis(Vector3.RIGHT, a.chest + a.nod * 0.10 + life(1.0) * 0.02))
	_body(dt)
	walk(dt, stride, step_time, step_high)


## An arm: side "L" or "R", lower the bone of its lower part.
func arm(side: String, upper: String, lower: String, dt: float) -> void:
	var s := 1.0 if side == "L" else -1.0
	var k := "l" if side == "L" else "r"
	if not _s.has("swing_" + k): # hangs loose, so it swings against the steps
		_s["swing_" + k] = Spring.new(1.2, 0.30)
	var swing := go("swing_" + k, clampf(-push.dot(Vector3(sin(_yaw_was), 0, cos(_yaw_was))) * 0.03, -0.4, 0.4) + (feet[1 if s > 0.0 else 0].high - feet[0 if s > 0.0 else 1].high) * 0.9, dt)
	var up: float = a["up_" + k] - swing * (1.0 - clampf(absf(a["up_" + k]), 0.0, 1.0)) + life(4.0 + s) * 0.03
	_turn(upper, Basis(Vector3.UP, -s * a["in_" + k]) * Basis(Vector3.BACK, s * a["out_" + k]) * Basis(Vector3.RIGHT, -up))
	if lower != "":
		_turn(lower, Basis(Vector3.RIGHT, -a["bend_" + k] - swing * 0.3 + life(6.0 + s) * 0.03))


func _body(_dt: float) -> void: pass
