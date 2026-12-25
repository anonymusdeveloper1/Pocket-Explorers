class_name WalkerRig
extends BossRig
## The body of a boss on four legs: Ursa, Tundro, Mossback, Valvejaw on land.
## Joints every pose can use: lean (the trunk forward round the hips), sink (down, in metres), tilt
## (to its left), chest, neck, head (all down and up), chest_y, neck_y (to its left), spread (feet
## further out, in metres), front and hind (1: those legs hang free), reach (how far they point
## ahead), paddle (1: hanging legs kick).

var stride := 0.55
var step_time := 0.34
var step_high := 0.30
var gallop := false ## both front feet, then both hind feet, instead of crosswise
var bob := 0.06 ## how much the trunk goes up and down with the steps


func _init() -> void:
	super()
	joints = {
		"lean": [1.5, 0.62], "sink": [1.9, 0.52], "tilt": [1.6, 0.50], "chest": [1.8, 0.58], "chest_y": [1.7, 0.60], "neck": [1.9, 0.58], "neck_y": [1.9, 0.62], "head": [2.2, 0.55],
		"spread": [2.0, 0.80], "front": [2.6, 0.95], "hind": [2.6, 0.95], "reach": [1.9, 0.48], "paddle": [2.0, 0.90],
	}


func _setup() -> void:
	for q: Array in [["FL", 0], ["BR", 0], ["FR", 1], ["BL", 1]]:
		add_foot("Leg" + q[0], "Foot" + q[0], q[1])


func _move(dt: float) -> void:
	for f in feet:
		var fore := f.leg.contains("F")
		f.group = (0 if fore else 1) if gallop else (0 if f.leg.ends_with("FL") or f.leg.ends_with("BR") else 1)
		f.free = clampf(a.front if fore else a.hind, 0.0, 1.0)
		f.hang = a.reach + a.paddle * sin(_t * (6.5 + feet.find(f) * 0.7) + feet.find(f) * 2.0) * 0.6
		f.out = Vector3(signf(f.home.x) * a.spread, 0, a.spread * (0.5 if fore else -0.35))
	# the trunk rises over the feet that stand and leans over them
	var up := 0.0
	var side := 0.0
	var tip := 0.0
	for f in feet:
		up += f.high
		side += f.high * signf(f.home.x)
		tip += f.high * signf(f.home.z)
	var fast := Vector2(speed.x, speed.z).length()
	var lean: float = a.lean + clampf(push.dot(Vector3(sin(_yaw_was), 0, cos(_yaw_was))) * -0.010, -0.12, 0.12) - tip * (0.10 if gallop else 0.05)
	var roll := go("roll", clampf(-aside * 0.03 - spin * fast * 0.02, -0.16, 0.16), dt)
	_turn("Root", Basis(Vector3.BACK, a.tilt + roll + side * 0.10) * Basis(Vector3.RIGHT, lean), Vector3(0, -a.sink - a.dip * 0.10 + up * bob + life(0.0) * 0.012, 0))
	if has_bone("Chest"):
		_turn("Chest", Basis(Vector3.UP, a.chest_y - spin * 0.10) * Basis(Vector3.RIGHT, a.chest + a.nod * 0.10 + life(1.0) * 0.012) * Basis(Vector3.BACK, -side * 0.06))
	_body(dt)
	walk(dt, stride, step_time, step_high)


## Head, tail and what else a boss has.
func _body(dt: float) -> void:
	var l := look(dt, "Neck", 0.8, 0.4)
	_turn("Neck", Basis(Vector3.UP, a.neck_y + l.x * 0.45) * Basis(Vector3.RIGHT, a.neck + l.y * 0.4 + a.nod * 0.20))
	_turn("Head", Basis(Vector3.UP, l.x * 0.55) * Basis(Vector3.RIGHT, a.head + l.y * 0.6 + a.nod * 0.25 + life(2.0) * 0.02))
