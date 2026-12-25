class_name CaptainPuffRig
extends BossRig
## Captain Puff, the airship: he bobs like a balloon and is as springy as one. `puff` blows up his
## body; cap, propellers, lamps and parcels keep their size and only move apart. His bell hangs on
## a rope under him, swings late, and is pulled up under his chin when `hang` is 1.
## `whirl` spins him round, `prop_l` and `prop_r` are turns per second. The point between his feet
## is right under him, so the game says how high he floats.
## Eyelids and an open mouth are not part of the model; they hang on the bone of his body.

const BIG := 0.42 ## how much bigger he is when he has breathed in
const ROPE := 0.66 ## how long his rope is
const BELL := 1.30 ## how much bigger the bell is than in the model

var whirl := 0.0 ## radians
var parcels_off := false ## the stolen parcels have fallen off
var cap_off := false
var _turn_l := 0.0
var _turn_r := 0.0
var _own := 1.0 ## size of what hangs on him, as his body hands its own size on to it
var _lids: Array[Node3D] = []
var _mouth: Node3D
var _blink := 2.0


func _init() -> void:
	super()
	kind = "captain_puff"
	joints = {
		"tip": [1.3, 0.34], "bank": [1.3, 0.34], "puff": [1.9, 0.24], "cheek": [2.6, 0.26], "fins": [2.4, 0.36], "tail": [1.6, 0.34], "sag": [1.2, 0.30],
		"bell": [0.85, 0.05], "bell_r": [0.85, 0.05], "hang": [1.7, 0.30], "cap": [1.9, 0.12], "cap_r": [1.7, 0.12], "prop_l": [0.9, 1.0], "prop_r": [0.9, 1.0], "parcel": [2.0, 0.16], "tremble": [2.0, 0.9],
		"lid": [3.4, 0.62], "open": [3.0, 0.34],
	}
	poses = {
		"nap": {"lid": 1.0, "open": 0.10, "tip": 0.16, "puff": -0.10, "cheek": -0.2, "sag": 0.35, "hang": 0.0, "fins": -0.35, "prop_l": 0.10, "prop_r": 0.06},
		"float": {"puff": -0.05, "prop_l": 2.0, "prop_r": 2.0},
		"fly": {"tip": 0.12, "puff": -0.05, "prop_l": 4.0, "prop_r": 4.0},
		"breath": {"open": 0.75, "tip": -0.30, "puff": 0.04, "cheek": 1.0, "sag": -0.05, "hang": 0.10, "fins": 0.5, "prop_l": 2.5, "prop_r": 2.5},
		"spit": {"open": 1.0, "lid": 0.45, "tip": 0.26, "puff": -0.09, "cheek": -0.45, "sag": 0.08, "fins": -0.5, "prop_l": 2.0, "prop_r": 2.0},
		"puffed": {"tip": -0.05, "puff": BIG, "cheek": 0.7, "sag": 0.62, "hang": 1.0, "fins": -0.6, "prop_l": 1.0, "prop_r": 1.0},
		"blow": {"open": -0.2, "lid": 0.30, "tip": -0.16, "puff": BIG + 0.05, "cheek": 1.4, "sag": 0.58, "hang": 1.0, "fins": -0.8, "prop_l": 1.0, "prop_r": 1.0},
		"slip_l": {"bank": -0.34, "tip": 0.05, "puff": -0.05, "prop_l": 1.0, "prop_r": 7.0},
		"slip_r": {"bank": 0.34, "tip": 0.05, "puff": -0.05, "prop_l": 7.0, "prop_r": 1.0},
		"big_l": {"bank": -0.26, "puff": BIG, "cheek": 0.7, "sag": 0.62, "hang": 1.0, "fins": -0.6, "prop_l": 1.0, "prop_r": 7.0},
		"big_r": {"bank": 0.26, "puff": BIG, "cheek": 0.7, "sag": 0.62, "hang": 1.0, "fins": -0.6, "prop_l": 7.0, "prop_r": 1.0},
		"fright": {"open": 0.9, "tip": -0.30, "puff": BIG - 0.06, "cheek": 0.2, "sag": 0.50, "hang": 1.0, "fins": 1.0, "tremble": 1.0, "prop_l": 5.0, "prop_r": 5.0},
		"startle": {"open": 0.9, "tip": -0.26, "puff": 0.06, "cheek": -0.2, "hang": 0.30, "fins": 1.0, "tremble": 1.0, "prop_l": 5.0, "prop_r": 5.0},
		"laugh": {"open": 0.65, "lid": 0.85, "tip": -0.26, "puff": 0.02, "cheek": 0.5, "hang": 0.35, "fins": 0.4, "prop_l": 2.0, "prop_r": 2.0},
		"hit": {"open": 1.0, "lid": 1.0, "tip": -0.34, "puff": -0.14, "cheek": 0.5, "sag": 0.35, "tremble": 1.0, "prop_l": 0.6, "prop_r": 0.6},
		"dizzy": {"open": 0.3, "lid": 0.55, "tip": 0.10, "bank": 0.12, "puff": -0.08, "sag": 0.30, "prop_l": 0.5, "prop_r": 0.9},
		"leak": {"open": 0.9, "tip": -0.20, "puff": -0.22, "cheek": -0.5, "tremble": 1.0, "prop_l": 7.0, "prop_r": 3.0},
	}
	set_meta("show", [["fly", 2.6, 1.8], ["breath", 1.0, 0.0], ["spit", 0.5, 0.0], ["puffed", 1.4, 0.0], ["float", 1.0, 0.0], ["hit", 0.7, 0.0]])


func _setup() -> void:
	var at := BoneAttachment3D.new()
	at.bone_name = "Root"
	bones.add_child(at)
	var back := bones.get_bone_global_rest(_i.Root).affine_inverse()
	var skin_ := Color(0.93, 0.43, 0.02)
	for x: float in [0.53, -0.53]:
		var lid := Vox.node([[Vector3(0, -0.20, 0), Vector3(0.54, 0.40, 0.20), skin_], [Vector3(0, -0.41, 0.02), Vector3(0.50, 0.06, 0.22), Color(0.30, 0.12, 0.06)]], 0.015)
		lid.transform = back * Transform3D(Basis(), Vector3(x, 2.88, 1.52))
		lid.set_meta("at", lid.transform)
		at.add_child(lid)
		_lids.append(lid)
	_mouth = Vox.node([[Vector3(0, 0, 0.02), Vector3(1.0, 1.0, 0.10), Color(0.34, 0.09, 0.09)], [Vector3(0, -0.26, 0.05), Vector3(0.60, 0.34, 0.10), Color(0.80, 0.32, 0.30)], [Vector3(0, 0, -0.03), Vector3(1.34, 1.30, 0.10), Color(0.90, 0.74, 0.50)]], 0.0)
	_mouth.transform = back * Transform3D(Basis(), Vector3(0, 2.19, 1.70))
	_mouth.set_meta("at", _mouth.transform)
	at.add_child(_mouth)


## The face: he blinks now and then, and his mouth opens when he breathes, toots or shouts.
func _face(dt: float) -> void:
	_blink -= dt
	if _blink < -0.13:
		_blink = randf_range(1.6, 4.6)
	var shut := clampf(maxf(a.lid, 1.0 if _blink < 0.0 else 0.0), 0.0, 1.0)
	for l in _lids:
		l.visible = shut > 0.04
		l.transform = (l.get_meta("at") as Transform3D) * Transform3D(Basis().scaled(Vector3(1.0, maxf(shut, 0.05), 1.0)), Vector3.ZERO)
	var o := clampf(a.open, 0.0, 1.3)
	_mouth.visible = o > 0.06
	_mouth.transform = (_mouth.get_meta("at") as Transform3D) * Transform3D(Basis().scaled(Vector3(0.22 + 0.20 * o, 0.14 + 0.38 * o, 1.0)), Vector3.ZERO)


func _move(dt: float) -> void:
	_face(dt)
	var f_ahead := push.dot(Vector3(sin(_yaw_was), 0, cos(_yaw_was)))
	var f_side := push.dot(Vector3(cos(_yaw_was), 0, -sin(_yaw_was)))
	var l := look(dt, "Root", 0.15, 0.12, 0.8)
	var alive := 1.0 - asleep * 0.7
	var shake: float = sin(_t * 47.0) * 0.02 * a.tremble
	var bank: float = a.bank - aside * 0.03 + sin(_t * 1.3) * 0.060 * alive + whirl * 0.03 * sin(_t * 9.0)
	var tip: float = a.tip + l.y * 0.5 + ahead * 0.03 + a.nod * 0.06 + sin(_t * 1.7 + 1.0) * 0.045 * alive
	var body := Basis(Vector3.BACK, bank) * Basis(Vector3.RIGHT, tip)
	_turn("Root", Basis(Vector3.UP, l.x + shake + whirl) * body, Vector3(0, -a.sag + sin(_t * 2.1) * 0.11 * alive - a.dip * 0.06 + a.hop * 0.05, 0))
	var k: float = maxf(1.0 + a.puff + sin(_t * 2.1 + 0.6) * 0.010 + sin(_t * 1.15) * 0.030 * asleep + a.squash * 0.22, 0.4)
	bones.set_bone_pose_scale(_i.Root, Vector3(k, k * (1.0 - a.squash * 0.12), k))
	_own = (1.0 + (k - 1.0) * 0.18) / k
	var apart := 1.0 - 1.0 / k
	for s: String in ["L", "R"]:
		var q := 1.0 if s == "L" else -1.0
		_turn("Cheek" + s, Basis.IDENTITY, Vector3(q * a.cheek * 0.10, 0, a.cheek * 0.14))
		bones.set_bone_pose_scale(_i["Cheek" + s], Vector3.ONE * (1.0 + a.cheek * 0.16))
		_turn("Fin" + s, Basis(Vector3.UP, q * (a.fins + sin(_t * 5.0) * 0.16 * alive)) * Basis(Vector3.RIGHT, sin(_t * 5.0 + 0.7) * 0.10 * alive))
		_turn("Lamp" + s, Basis(Vector3.BACK, a.parcel * 0.1))
		for b: String in ["Fin", "Lamp"]:
			bones.set_bone_pose_scale(_i[b + s], Vector3.ONE * _own)
	_turn_l = fmod(_turn_l + dt * a.prop_l * TAU, TAU)
	_turn_r = fmod(_turn_r + dt * a.prop_r * TAU, TAU)
	_turn("PropL", Basis(Vector3.BACK, _turn_l), Vector3(-0.52 * apart, 0, 0))
	_turn("PropR", Basis(Vector3.BACK, -_turn_r), Vector3(0.52 * apart, 0, 0))
	var par := go("parcel", clampf(f_side * 0.04, -0.3, 0.3) + a.hop * 0.2, dt)
	_turn("ParcelL", Basis(Vector3.BACK, par), Vector3(0, a.dip * 0.02, 0))
	_turn("ParcelR", Basis(Vector3.BACK, par), Vector3(0, a.dip * 0.02, 0))
	_turn("Tail", Basis(Vector3.UP, sin(_t * 3.2) * 0.22 * alive + go("tail", clampf(-spin * 0.3 - aside * 0.06, -0.5, 0.5), dt)))
	_turn("TopFin", Basis(Vector3.RIGHT, -a.fins * 0.6 + sin(_t * 2.6) * 0.08))
	_turn("LowFin", Basis(Vector3.RIGHT, a.fins * 0.6 + sin(_t * 2.6 + 0.5) * 0.08))
	var cap := go("cap", clampf(-f_ahead * 0.03, -0.25, 0.25) - tip * 0.4 + a.nod * 0.12 - a.hop * 0.10, dt)
	var cap_r := go("cap_r", clampf(f_side * 0.03, -0.3, 0.3) - bank * 0.5, dt)
	_turn("Cap", Basis(Vector3.BACK, cap_r) * Basis(Vector3.RIGHT, cap), Vector3(0, absf(a.hop) * 0.22 + maxf(-a.squash, 0.0) * 0.3 + 0.10 * apart, 0))
	for b: String in ["PropL", "PropR", "Tail", "TopFin", "LowFin"]:
		bones.set_bone_pose_scale(_i[b], Vector3.ONE * _own)
	bones.set_bone_pose_scale(_i.Cap, Vector3.ONE * (0.001 if cap_off else _own))
	for b: String in ["ParcelL", "ParcelR"]:
		bones.set_bone_pose_scale(_i[b], Vector3.ONE * (0.001 if parcels_off else _own))
	# the bell is a pendulum: it hangs straight down, whichever way he leans, and swings late
	var up := clampf(a.hang, -0.4, 1.15)
	var loose := clampf(1.0 - up, 0.0, 1.0)
	var swing := Basis(Vector3.BACK, go("bell_r", clampf(-f_side * 0.045, -0.6, 0.6), dt) * loose) * Basis(Vector3.RIGHT, go("bell", clampf(f_ahead * 0.045, -0.6, 0.6), dt) * loose)
	var rope := body.inverse() * swing * Vector3(0, -ROPE / k * (1.0 - minf(up, 1.0)), 0)
	_turn("Gold", (body.inverse() * swing).slerp(Basis.IDENTITY, clampf(up, 0.0, 1.0)), rope + Vector3(0, 1.36, 0.52) * maxf(up, 0.0))


func step(dt: float, at: Vector3, yaw: float, pose: String, quick := 1.0) -> void:
	super(dt, at, yaw, pose, quick)
	if not gold_off:
		bones.set_bone_pose_scale(_i.Gold, Vector3.ONE * _own * BELL)


## The middle of the bell.
func gold_at() -> Vector3: return at_bone("Gold", Vector3(0, -0.42, 0))
## Where the rope begins, and where it ends.
func rope_at() -> Array: return [at_bone("Root", Vector3(0, -1.18, 1.12)), at_bone("Gold", Vector3(0, -0.02, 0))]
func mouth() -> Vector3: return at_bone("Root", Vector3(0, 0.10, 1.66))
func middle() -> Vector3: return at_bone("Root")
