class_name MossbackRig
extends WalkerRig
## Mossback, the bridge turtle: very slow and heavy, the shell rolls against the steps and the
## little trees sway late. `pull` draws the head into the shell, below zero it stretches out.


func _init() -> void:
	super()
	kind = "mossback"
	short = 0.40 ## his legs fold up under the shell
	stride = 0.50
	step_time = 0.52
	step_high = 0.26
	bob = 0.04
	joints.merge({"pull": [1.8, 0.62], "shell": [1.3, 0.34], "shell_p": [1.2, 0.34], "sway": [1.1, 0.16], "sway_p": [1.1, 0.16], "ring": [2.8, 0.12]})
	poses = {
		"stand": {"neck": 0.04},
		"walk": {"neck": 0.08, "head": -0.04, "pull": -0.05},
		"windup": {"sink": 0.27, "lean": -0.05, "pull": 0.62, "neck": 0.05, "spread": 0.10},
		"run": {"sink": 0.14, "lean": 0.05, "pull": -0.32, "neck": 0.10, "head": -0.10},
		"brake": {"sink": 0.20, "lean": -0.12, "pull": 0.10, "neck": -0.22, "head": -0.10, "spread": 0.20},
		"caught": {"sink": 0.27, "spread": 0.42, "pull": -0.18, "neck": -0.28, "head": -0.12},
		"lifted": {"sink": -0.25, "front": 1.0, "hind": 1.0, "paddle": 1.0, "pull": -0.35, "neck": 0.40, "head": 0.18, "tilt": 0.10},
		"gargle": {"sink": 0.06, "lean": -0.10, "pull": 0.10, "neck": -0.42, "head": -0.34},
		"spit": {"sink": 0.10, "lean": 0.08, "pull": -0.40, "neck": 0.10, "head": 0.02},
		"drink": {"sink": 0.08, "lean": 0.12, "pull": -0.42, "neck": 0.42, "head": 0.30},
		"tipped": {"tilt": -1.72, "sink": -1.28, "front": 1.0, "hind": 1.0, "paddle": 0.8, "pull": -0.25, "neck": -0.18, "head": -0.25},
		"wade": {"sink": 0.25, "neck": -0.10, "head": -0.05, "pull": -0.20},
		"sleep": {"sink": 0.62, "spread": 0.34, "pull": -0.12, "neck": 0.30, "head": 0.16},
	}
	set_meta("show", [["walk", 3.4, 1.1], ["windup", 0.8, 0.0], ["run", 1.0, 5.0, true], ["brake", 0.6, 1.0]])


func _body(dt: float) -> void:
	var side := 0.0
	for f in feet:
		side += f.high * signf(f.home.x)
	var f_ahead := push.dot(Vector3(sin(_yaw_was), 0, cos(_yaw_was)))
	var f_side := push.dot(Vector3(cos(_yaw_was), 0, -sin(_yaw_was)))
	var r := go("shell", -side * 0.30 + clampf(f_side * 0.02, -0.10, 0.10), dt)
	var p := go("shell_p", clampf(-f_ahead * 0.014, -0.12, 0.14) + a.dip * 0.05, dt)
	_turn("Shell", Basis(Vector3.BACK, r) * Basis(Vector3.RIGHT, p), Vector3(0, -absf(r) * 0.12, 0))
	var sr := go("sway", clampf(f_side * 0.05 - side * 0.4, -0.4, 0.4) + life(1.0, 0.7) * 0.05, dt)
	var sp := go("sway_p", clampf(-f_ahead * 0.045, -0.4, 0.4) + life(2.0, 0.6) * 0.04 + a.hop * 0.4, dt)
	for i in 3:
		_turn("Tree%d" % (i + 1), Basis(Vector3.BACK, sr * (1.0 + i * 0.15)) * Basis(Vector3.RIGHT, sp * (1.0 - i * 0.1)))
	var l := look(dt, "Neck", 0.7, 0.4, 0.8)
	_turn("Neck", Basis(Vector3.UP, a.neck_y + l.x * 0.5) * Basis(Vector3.RIGHT, a.neck + l.y * 0.4 + a.nod * 0.12), Vector3(0, 0, -a.pull * 0.55))
	_turn("Head", Basis(Vector3.UP, l.x * 0.5) * Basis(Vector3.RIGHT, a.head + l.y * 0.6 + a.nod * 0.20 + life(3.0) * 0.02), Vector3(0, 0, -a.pull * 0.45))
	var ring := go("ring", 0.0, dt)
	_turn("Gold", Basis(Vector3.BACK, ring) * Basis(Vector3.RIGHT, ring * 0.6), Vector3(0, absf(a.hop) * 0.10, 0))
