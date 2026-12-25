class_name DigmoreRig
extends BipedRig
## Digmore, the mole: a wobbly belly, heavy claws and a helmet that slips over his eyes. He leaves the
## floor and dives into it: `lift` and `fore` move his whole body, `kick` lets his feet paddle in the
## air, `loose` lets his lamp dangle.

const QUICK := {"rise": 2.0, "crouch": 1.7, "dive": 1.9, "windup": 1.5, "strike": 2.8, "jolt": 1.8, "dizzy": 1.5, "sit": 1.2} ## poses he takes faster than others
const TIPS := {"HandL": Vector3(0.23, -1.13, 0.72), "HandR": Vector3(-0.23, -1.13, 0.72), "LegL": Vector3(0.15, -0.51, -0.35), "LegR": Vector3(-0.15, -0.51, -0.35)} ## his longest claws and his heels, seen from their bones

var lift := 0.0 ## metres above the floor, below 0 he is in it
var fore := 0.0 ## metres ahead of his place
var kick := 0.0 ## 0 to 1
var loose := 0.0 ## 0 to 1
var ground := INF ## the floor on which his claws and heels come to rest; INF: they may go into it


func _init() -> void:
	super()
	kind = "digmore"
	stride = 0.34
	step_time = 0.30
	step_high = 0.18
	sway = 0.14
	joints.merge({"nose": [3.4, 0.24], "helmet": [2.6, 0.22], "slip": [2.2, 0.60], "belly": [2.3, 0.13], "hang": [2.0, 0.60], "lamp": [1.5, 0.10], "lamp_r": [1.3, 0.10]})
	poses = {
		"stand": {"up_l": 0.10, "up_r": 0.10},
		"walk": {"lean": 0.06, "up_l": 0.20, "up_r": 0.20},
		"rise": {"lean": -0.06, "sink": -0.12, "chest": -0.12, "head": -0.34, "up_l": 2.45, "up_r": 2.45, "in_l": 0.10, "in_r": 0.10, "limp": 1.0, "hang": -0.35},
		"burst": {"lean": -0.12, "sink": -0.35, "chest": -0.16, "head": -0.24, "up_l": 2.30, "up_r": 2.30, "out_l": 0.30, "out_r": 0.30, "limp": 1.0},
		"growl": {"lean": 0.14, "sink": 0.02, "chest": 0.06, "head": -0.40, "up_l": 0.95, "up_r": 0.95, "out_l": 0.62, "out_r": 0.62, "bend_l": 0.25, "bend_r": 0.25, "spread": 0.12},
		"windup": {"lean": -0.20, "sink": 0.04, "chest": -0.20, "head": 0.16, "up_l": 2.55, "up_r": 2.55, "out_l": 0.22, "out_r": 0.22, "bend_l": 0.35, "bend_r": 0.35},
		"strike": {"lean": 0.60, "sink": -0.05, "chest": 0.30, "head": -0.42, "up_l": 0.84, "up_r": 0.84, "bend_l": 0.10, "bend_r": 0.10, "slip": 0.7, "spread": 0.10},
		"mock": {"lean": -0.16, "chest": -0.10, "head": -0.16, "up_l": 0.55, "up_r": 0.55, "in_l": 0.62, "in_r": 0.62, "bend_l": 0.55, "bend_r": 0.55, "spread": 0.06},
		"blinded": {"lean": -0.22, "chest": -0.10, "head": 0.30, "head_y": 0.22, "up_l": 1.50, "in_l": 1.30, "bend_l": 0.90, "up_r": 1.05, "out_r": 0.80, "bend_r": 0.25, "slip": 0.2},
		"blinded_r": {"lean": -0.16, "chest": -0.10, "head": 0.30, "head_y": -0.22, "up_r": 1.50, "in_r": 1.30, "bend_r": 0.90, "up_l": 1.05, "out_l": 0.80, "bend_l": 0.25, "slip": 0.2},
		"flinch": {"lean": -0.26, "chest": -0.22, "head": -0.30, "up_l": 1.55, "up_r": 1.55, "in_l": 0.62, "in_r": 0.62, "bend_l": 0.95, "bend_r": 0.95, "slip": -0.8},
		"dizzy": {"lean": 1.36, "sink": -0.16, "chest": -0.02, "head": -0.74, "up_l": 1.66, "up_r": 1.66, "out_l": 0.40, "out_r": 0.40, "slip": 0.9, "limp": 1.0, "hang": -0.42},
		"jolt": {"lean": -0.10, "chest": -0.20, "head": -0.40, "up_l": 1.2, "up_r": 1.2, "out_l": 0.7, "out_r": 0.7, "slip": -0.6},
		"grope_l": {"lean": 0.12, "twist": -0.34, "chest": 0.08, "head": -0.12, "head_y": -0.30, "up_l": 1.52, "in_l": 0.18, "bend_l": 0.05, "up_r": 0.60, "out_r": 0.55, "bend_r": 0.70, "slip": 0.3},
		"grope_r": {"lean": 0.12, "twist": 0.34, "chest": 0.08, "head": -0.12, "head_y": 0.30, "up_r": 1.52, "in_r": 0.18, "bend_r": 0.05, "up_l": 0.60, "out_l": 0.55, "bend_l": 0.70, "slip": 0.3},
		"crouch": {"lean": 0.30, "sink": 0.05, "chest": 0.16, "head": -0.20, "up_l": -0.35, "up_r": -0.35, "out_l": 0.30, "out_r": 0.30, "spread": 0.10},
		"dive": {"lean": 3.00, "chest": 0.10, "head": 0.12, "up_l": 2.6, "up_r": 2.6, "in_l": 0.14, "in_r": 0.14, "limp": 1.0, "hang": -0.25},
		"yawn": {"lean": -0.20, "chest": -0.24, "head": -0.42, "up_l": 2.7, "up_r": 2.7, "out_l": 0.65, "out_r": 0.65},
		"sit": {"lean": 0.02, "sink": 0.21, "chest": 0.16, "head": 0.20, "up_l": 0.35, "up_r": 0.35, "out_l": 0.20, "out_r": 0.20, "limp": 1.0, "hang": 1.75, "spread": 0.10},
		"sleep": {"lean": 0.10, "tilt": 0.05, "sink": 0.20, "chest": 0.34, "head": 0.52, "head_r": 0.12, "up_l": 0.66, "up_r": 0.66, "in_l": 0.35, "in_r": 0.35, "slip": 0.9, "limp": 1.0, "hang": 1.80, "spread": 0.10},
	}
	set_meta("show", [["walk", 2.4, 1.2], ["windup", 0.9, 0.0], ["strike", 0.4, 0.0], ["dizzy", 0.8, 0.0]])


func step(dt: float, at: Vector3, yaw: float, pose: String, quick := 1.0) -> void:
	var to := at + Vector3(sin(yaw) * fore, lift, cos(yaw) * fore)
	super(dt, to, yaw, pose, quick * float(QUICK.get(pose, 1.0)))
	if ground == INF:
		return
	var y := INF
	for b: String in TIPS:
		y = minf(y, at_bone(b, TIPS[b]).y)
	if y < ground - 0.05: # a joint has swung too far: that lifts his body instead of going into the floor
		global_position.y += ground - 0.05 - y


## He lands, falls or laughs: the belly goes on moving after the rest of him has stopped.
func wobble(strength := 1.0) -> void: knock("belly", 3.4 * strength)


func _body(dt: float) -> void:
	var l := look(dt, "Head", 0.8, 0.4)
	var giddy: bool = _pose == "dizzy"
	var dizzy := Vector2(sin(_t * 4.2), cos(_t * 4.2)) * (0.16 if giddy else 0.0)
	_turn("Head", Basis(Vector3.UP, a.head_y + l.x + dizzy.x) * Basis(Vector3.RIGHT, a.head + l.y + a.nod * 0.26 + dizzy.y * 0.6) * Basis(Vector3.BACK, a.head_r + dizzy.x))
	var twitch := maxf(sin(_t * 1.1) - 0.72, 0.0) * sin(_t * 31.0) * 0.5
	_turn("Nose", Basis(Vector3.RIGHT, go("nose", a.nod * 0.12, dt) + twitch * 0.4) * Basis(Vector3.UP, twitch * 0.3))
	var h := go("helmet", a.nod * 0.05 + a.dip * 0.06, dt)
	_turn("Helmet", Basis(Vector3.RIGHT, a.slip * 0.30 + h) * Basis(Vector3.BACK, h * 0.5), Vector3(0, absf(a.hop) * 0.16, a.slip * 0.13))
	# the lamp hangs on a spring of its own; it swings out when he stops
	var s := go("lamp", (sin(_t * 5.2) * 0.34 if giddy else 0.0) * loose - clampf(aside * 0.10, -0.5, 0.5), dt)
	var q := go("lamp_r", (cos(_t * 4.1) * 0.20 if giddy else 0.0) * loose + a.nod * 0.10, dt)
	_turn("Gold", Basis(Vector3.BACK, s * (0.25 + loose)) * Basis(Vector3.RIGHT, q * (0.2 + loose)), Vector3(s * 0.16, 0.02, 0.10) * loose)
	arm("L", "ArmL", "HandL", dt)
	arm("R", "ArmR", "HandR", dt)
	for w: String in ["L", "R"]:
		_turn("Crystal" + w, Basis(Vector3.BACK, (0.05 if w == "L" else -0.05) * (a.dip + a.hop)))
	for i in feet.size():
		feet[i].hang = a.hang + sin(_t * 17.0 + i * PI) * 0.75 * kick
	var b: float = clampf(a.belly * 0.16 + life(3.0, 0.8) * 0.008, -0.14, 0.16)
	var fat := Vector3(1.0 + b, 1.0 - b * 0.5, 1.0 + b * 1.25)
	bones.set_bone_pose_scale(_i.Root, fat)
	bones.set_bone_pose_scale(_i.Chest, Vector3.ONE / fat)
