class_name CrawlerRig
extends BossRig
## The body of a boss on six legs: Switchclaw and Ticktock. Three feet stand while the other three
## step. Joints every pose can use: lean (forward), sink (down, in metres), tilt (to its left),
## spread (feet further out), limp (1: the legs hang).

var stride := 0.42
var step_time := 0.20
var step_high := 0.24
var bob := 0.05


func _init() -> void:
	super()
	short = 0.30
	joints = {"lean": [2.2, 0.55], "sink": [2.4, 0.50], "tilt": [2.0, 0.48], "spread": [2.2, 0.80], "limp": [2.6, 0.95]}


func _setup() -> void:
	for s: String in ["L", "R"]:
		for i in 3:
			add_foot("Leg%d%s" % [i + 1, s], "Foot%d%s" % [i + 1, s], (i + int(s == "R")) % 2)


func _move(dt: float) -> void:
	var up := 0.0
	var side := 0.0
	for f in feet:
		f.free = clampf(a.limp, 0.0, 1.0)
		f.hang = 0.15 * sin(_t * 7.0 + feet.find(f) * 1.7)
		f.out = Vector3(signf(f.home.x) * a.spread, 0, 0)
		up += f.high
		side += f.high * signf(f.home.x)
	var f_ahead := push.dot(Vector3(sin(_yaw_was), 0, cos(_yaw_was)))
	var f_side := push.dot(Vector3(cos(_yaw_was), 0, -sin(_yaw_was)))
	var roll := go("roll", clampf(f_side * 0.010, -0.14, 0.14), dt)
	_turn("Root", Basis(Vector3.BACK, a.tilt + roll + side * 0.05) * Basis(Vector3.RIGHT, a.lean + clampf(-f_ahead * 0.010, -0.14, 0.14) + a.nod * 0.05), Vector3(0, -a.sink - a.dip * 0.09 + up * bob + life(0.0) * 0.01, 0))
	_body(dt)
	walk(dt, stride, step_time, step_high)


func _body(_dt: float) -> void: pass
