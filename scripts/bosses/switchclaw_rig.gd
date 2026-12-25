class_name SwitchclawRig
extends CrawlerRig
## Switchclaw, the copper crab: quick patters sideways, light bulbs for eyes that swing on their
## stalks, one giant claw. big and small raise a claw, big_y and small_y turn it outwards, open and
## snap spread its fingers; lever1 to 3 flip the levers on its shell, main the golden switch.


func _init() -> void:
	super()
	kind = "switchclaw"
	joints.merge({
		"big": [2.0, 0.52], "big_y": [2.0, 0.55], "hand": [2.4, 0.46], "open": [4.5, 0.50], "small": [2.4, 0.50], "small_y": [2.4, 0.55], "snap": [5.0, 0.50],
		"shell": [2.0, 0.36], "bulb": [1.8, 0.16], "bulb_p": [1.8, 0.16], "lever1": [4.0, 0.32], "lever2": [4.0, 0.32], "lever3": [4.0, 0.32], "main": [3.6, 0.36]})
	poses = {
		"stand": {"big": 0.06, "open": 0.16, "small": 0.05, "snap": 0.10},
		"walk": {"big": 0.24, "big_y": -0.10, "open": 0.12, "small": 0.20, "snap": 0.10, "sink": 0.06},
		"slam_up": {"lean": -0.20, "tilt": 0.20, "sink": 0.10, "big": 1.30, "big_y": -0.10, "hand": 0.35, "open": 0.55, "small": 0.10, "small_y": 0.30},
		"slam": {"lean": 0.20, "tilt": -0.10, "sink": 0.42, "big": -0.30, "big_y": 0.05, "hand": -0.18, "open": 0.02, "small": 0.30, "small_y": 0.45},
		"stuck": {"lean": 0.12, "tilt": -0.06, "sink": 0.36, "big": -0.24, "hand": -0.12, "open": 0.02, "small": 0.55, "small_y": 0.35, "snap": 0.35},
		"pinch_up": {"lean": -0.10, "tilt": 0.10, "big": 0.95, "hand": 0.30, "open": 0.60, "small": 0.10},
		"pinch": {"lean": 0.12, "tilt": -0.05, "sink": 0.12, "big": -0.20, "hand": -0.12, "open": -0.02, "small": 0.25, "small_y": 0.40},
		"pinch_up_s": {"lean": -0.10, "tilt": -0.10, "small": 0.95, "snap": 0.60, "big": 0.12, "big_y": -0.20},
		"pinch_s": {"lean": 0.08, "tilt": 0.05, "sink": 0.12, "small": -0.06, "small_y": 0.16, "snap": -0.02, "big": 0.25, "big_y": -0.30},
		"rise": {"sink": -0.34, "lean": -0.08, "big": 0.70, "big_y": -0.50, "open": 0.60, "small": 0.75, "small_y": 0.50, "snap": 0.45},
		"shock": {"sink": -0.24, "spread": 0.32, "big": 0.95, "big_y": -0.75, "open": 0.65, "small": 1.0, "small_y": 0.75, "snap": 0.55},
		"off": {"sink": 0.74, "lean": 0.10, "spread": 0.30, "big": -0.16, "big_y": -0.25, "open": 0.45, "small": -0.10, "small_y": 0.25, "snap": 0.35, "main": 0.0},
		"fold": {"sink": 0.04, "lean": 1.05, "spread": 0.62, "big": 0.95, "big_y": -0.95, "open": 0.45, "small": 1.05, "small_y": 1.15, "snap": 0.35},
		"fold_hit": {"sink": 0.02, "lean": 1.10, "spread": 0.66, "big": 0.95, "big_y": -1.0, "open": 0.6, "small": 1.05, "small_y": 1.2, "snap": 0.5, "main": 1.0},
		"sleep": {"sink": 0.52, "spread": 0.40, "big": 0.16, "big_y": -0.50, "open": 0.05, "small": 0.20, "small_y": 0.80, "snap": 0.04},
	}
	set_meta("show", [["walk", 2.2, 2.2], ["slam_up", 0.8, 0.0], ["slam", 0.3, 0.0], ["stuck", 0.6, 0.0], ["rise", 0.7, 0.0]])


func _body(dt: float) -> void:
	var f_ahead := push.dot(Vector3(sin(_yaw_was), 0, cos(_yaw_was)))
	var f_side := push.dot(Vector3(cos(_yaw_was), 0, -sin(_yaw_was)))
	_turn("Shell", Basis(Vector3.BACK, go("shell", clampf(f_side * 0.012, -0.12, 0.12), dt)) * Basis(Vector3.RIGHT, a.dip * 0.05), Vector3(0, -a.dip * 0.05, 0))
	var b := go("bulb", clampf(f_side * 0.05, -0.6, 0.6), dt)
	var p := go("bulb_p", clampf(-f_ahead * 0.05, -0.6, 0.6) + (0.55 if _pose in ["off", "sleep"] else 0.0) + a.nod * 0.12, dt)
	_turn("EyeL", Basis(Vector3.BACK, b + a.hop * 0.3) * Basis(Vector3.RIGHT, p))
	_turn("EyeR", Basis(Vector3.BACK, b - a.hop * 0.3) * Basis(Vector3.RIGHT, p * 1.1))
	var tremble := sin(_t * 71.0) * 0.05 if _pose == "shock" else 0.0
	_turn("BigArm", Basis(Vector3.UP, a.big_y + tremble) * Basis(Vector3.RIGHT, -a.big + life(1.0) * 0.03))
	_turn("BigHand", Basis(Vector3.RIGHT, -a.hand - a.big * 0.15 + life(2.0) * 0.03))
	_turn("BigFinger", Basis(Vector3.RIGHT, -maxf(a.open, -0.03) - maxf(life(7.0, 1.4) - 0.7, 0.0) * 0.4))
	_turn("SmallArm", Basis(Vector3.UP, a.small_y - tremble) * Basis(Vector3.RIGHT, -a.small + life(3.0) * 0.03))
	_turn("SmallHand", Basis(Vector3.RIGHT, -a.small * 0.2 + life(4.0) * 0.04))
	_turn("SmallFinger", Basis(Vector3.RIGHT, -maxf(a.snap, -0.02) - maxf(life(8.0, 1.7) - 0.6, 0.0) * 0.5))
	for i in 3:
		_turn("Lever%d" % (i + 1), Basis(Vector3.BACK, -a["lever%d" % (i + 1)] * 0.9))
	_turn("Gold", Basis(Vector3.RIGHT, -a.main * 1.05), Vector3(0, absf(a.hop) * 0.06, 0))
