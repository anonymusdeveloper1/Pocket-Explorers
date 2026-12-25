class_name GrumRig
extends BipedRig
## Grum, the stone giant: every step is a long shift of weight, and when he strikes his whole body
## falls after the fist. The golden sun disc hangs on a spring of its own once it is loose.

var loose := 0.0 ## 1: the disc has come loose


func _init() -> void:
	super()
	kind = "grum"
	stride = 0.70
	step_time = 0.62
	step_high = 0.34
	bob = 0.08
	sway = 0.17
	joints.merge({"disc": [1.4, 0.14], "disc_r": [1.4, 0.14], "fist_l": [2.2, 0.46], "fist_r": [2.2, 0.46]})
	for k: String in ["lean", "tilt", "twist", "chest", "up_l", "up_r", "out_l", "out_r"]:
		joints[k] = [1.35, 0.55]
	poses = {
		"nap": {"lean": 0.10, "sink": 0.62, "chest": 0.34, "head": 0.50, "up_l": 0.42, "up_r": 0.42, "in_l": 0.35, "in_r": 0.35, "bend_l": 0.35, "bend_r": 0.35, "spread": 0.30},
		"stand": {"up_l": 0.10, "up_r": 0.10, "bend_l": 0.10, "bend_r": 0.10},
		"walk": {"lean": 0.05, "bend_l": 0.15, "bend_r": 0.15},
		"heap": {"lean": 0.42, "sink": 0.34, "chest": 0.40, "head": 0.42, "up_l": 0.75, "up_r": 0.75, "in_l": 0.45, "in_r": 0.45, "bend_l": 0.55, "bend_r": 0.55, "spread": 0.26},
		"wake": {"lean": -0.16, "chest": -0.20, "head": -0.24, "up_l": 0.7, "up_r": 0.7, "out_l": 0.7, "out_r": 0.7, "bend_l": 0.5, "bend_r": 0.5, "spread": 0.10},
		"fist_up_r": {"lean": -0.22, "twist": -0.42, "chest": -0.12, "head_y": 0.30, "up_r": 2.75, "bend_r": 0.30, "out_r": 0.12, "up_l": 0.55, "out_l": 0.45, "bend_l": 0.35, "spread": 0.10},
		"fist_up_l": {"lean": -0.22, "twist": 0.42, "chest": -0.12, "head_y": -0.30, "up_l": 2.75, "bend_l": 0.30, "out_l": 0.12, "up_r": 0.55, "out_r": 0.45, "bend_r": 0.35, "spread": 0.10},
		"blow_r": {"lean": 0.52, "sink": 0.10, "twist": 0.30, "chest": 0.24, "head": -0.16, "up_r": 0.72, "bend_r": 0.05, "up_l": -0.45, "out_l": 0.4, "spread": 0.18},
		"blow_l": {"lean": 0.52, "sink": 0.10, "twist": -0.30, "chest": 0.24, "head": -0.16, "up_l": 0.72, "bend_l": 0.05, "up_r": -0.45, "out_r": 0.4, "spread": 0.18},
		"held_r": {"lean": 0.36, "sink": 0.20, "twist": 0.26, "chest": 0.10, "head": -0.12, "up_r": 0.70, "bend_r": 0.0, "up_l": 1.0, "in_l": 0.95, "bend_l": 0.4, "spread": 0.22},
		"held_l": {"lean": 0.36, "sink": 0.20, "twist": -0.26, "chest": 0.10, "head": -0.12, "up_l": 0.70, "bend_l": 0.0, "up_r": 1.0, "in_r": 0.95, "bend_r": 0.4, "spread": 0.22},
		"crouch": {"lean": 0.26, "sink": 0.24, "chest": 0.16, "head": -0.10, "up_l": -0.55, "up_r": -0.55, "out_l": 0.45, "out_r": 0.45, "bend_l": 0.5, "bend_r": 0.5, "spread": 0.12},
		"leap": {"lean": -0.10, "chest": -0.14, "head": 0.10, "up_l": 2.0, "up_r": 2.0, "out_l": 0.55, "out_r": 0.55, "bend_l": 0.35, "bend_r": 0.35, "spread": 0.08},
		"peer_l": {"lean": 0.16, "twist": 0.34, "tilt": -0.10, "chest": 0.12, "head": 0.16, "head_y": 0.10, "up_l": -0.20, "out_l": 0.30, "bend_l": 0.35, "up_r": 0.55, "bend_r": 0.75, "in_r": 0.35, "spread": 0.10},
		"peer_r": {"lean": 0.16, "twist": -0.34, "tilt": 0.10, "chest": 0.12, "head": 0.16, "head_y": -0.10, "up_r": -0.20, "out_r": 0.30, "bend_r": 0.35, "up_l": 0.55, "bend_l": 0.75, "in_l": 0.35, "spread": 0.10},
		"sit": {"lean": 0.06, "sink": 0.34, "chest": 0.18, "head": 0.24, "up_l": 0.95, "up_r": 0.95, "in_l": 0.1, "in_r": 0.1, "bend_l": 0.6, "bend_r": 0.6, "spread": 0.22},
		"shield": {"lean": 0.06, "chest": 0.04, "head": 0.02, "up_l": 0.42, "up_r": 0.42, "in_l": 1.05, "in_r": 1.05, "bend_l": 0.85, "bend_r": 0.85},
		"pulled": {"lean": 0.22, "sink": 0.10, "chest": 0.10, "head": -0.18, "up_l": 0.75, "up_r": 0.75, "out_l": 0.95, "out_r": 0.95, "bend_l": 0.7, "bend_r": 0.7, "spread": 0.14},
		"look_down": {"chest": 0.16, "head": 0.46, "up_l": 0.35, "up_r": 0.35, "out_l": 0.2, "out_r": 0.2, "bend_l": 0.6, "bend_r": 0.6},
		"yawn": {"lean": -0.18, "chest": -0.22, "head": -0.34, "up_l": 2.4, "up_r": 2.4, "out_l": 0.75, "out_r": 0.75, "bend_l": 0.4, "bend_r": 0.4},
	}
	set_meta("show", [["walk", 3.2, 0.9], ["fist_up_r", 1.0, 0.0], ["blow_r", 0.6, 0.0], ["held_r", 0.8, 0.0]])


## Behind the disc his chest is hollow: a dark plate closes it, which shows when the disc is gone.
func _setup() -> void:
	super()
	var b := BoneAttachment3D.new()
	b.bone_name = "Chest"
	bones.add_child(b)
	var at: Vector3 = _rest["Gold"]
	var s := Color(0.36, 0.34, 0.31)
	var q := []
	for x in 5:
		for y in 5:
			if absi(x - 2) + absi(y - 2) < 4:
				q.append([Vector3((x - 2) * 0.24, (y - 2) * 0.24, -0.02 * ((x * 3 + y) % 3)), Vector3(0.25, 0.25, 0.30), s.darkened(0.12 * ((x + y) % 2))])
	var n := Vox.node(q, 0.02)
	n.transform = bones.get_bone_global_rest(bones.find_bone("Chest")).affine_inverse() * Transform3D(Basis(), at + Vector3(0, 0.12, -0.20))
	b.add_child(n)


func _body(dt: float) -> void:
	for k: String in ["up_l", "up_r", "bend_l", "bend_r", "sink", "lean", "chest"]: # sitting down his heavy arms don't swing on into the floor
		_s[k].d = 1.0 if _pose in ["sit", "nap"] else joints[k][1]
	var l := look(dt, "Head", 0.75, 0.35, 0.7)
	_turn("Head", Basis(Vector3.UP, a.head_y + l.x) * Basis(Vector3.RIGHT, a.head + l.y + a.nod * 0.16 + life(2.0, 0.6) * 0.02))
	arm("L", "ArmL", "ForeL", dt)
	arm("R", "ArmR", "ForeR", dt)
	_turn("HandL", Basis(Vector3.RIGHT, -a.bend_l * 0.35 - a.fist_l))
	_turn("HandR", Basis(Vector3.RIGHT, -a.bend_r * 0.35 - a.fist_r))
	var f_ahead := push.dot(Vector3(sin(_yaw_was), 0, cos(_yaw_was)))
	var d := go("disc", clampf(f_ahead * 0.04, -0.5, 0.5) * loose - a.lean * loose, dt)
	var r := go("disc_r", clampf(aside * 0.10, -0.4, 0.4) * loose, dt)
	_turn("Gold", Basis(Vector3.RIGHT, d) * Basis(Vector3.BACK, r + a.hop * 0.10), Vector3(0, -0.06 * loose, (0.10 + absf(d) * 0.2) * loose))
