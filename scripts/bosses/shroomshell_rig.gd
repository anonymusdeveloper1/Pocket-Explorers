class_name ShroomshellRig
extends BossRig
## Shroomshell, the snail: a wave runs through its foot, the body stretches and shortens, the shell
## lags behind and rocks. `tuck` pulls head and eyes against the shell, `roll_over` tips the whole
## snail onto its left side round the edge of its foot, `curl` and `curl_t` bend the front and the
## tail to its left. Each eye turns on its own stalk and points exactly at `gaze`.

const FULL := 1.50 ## radians: it lies on its side, the golden mushroom hangs as low as it can
const EDGE := 0.62 ## how far the edge it tips over is from the middle

var stare := 0.0 ## 1: it stares, the stalks get longer and tremble
var pressed := 0.0 ## 1: the golden mushroom is pushed down flat
var _beat := 0.0
var _sag := 0.0
var _squash_gold := Vector3.ONE


func _init() -> void:
	super()
	kind = "shroomshell"
	joints = {
		"lean": [1.7, 0.46], "lift": [3.0, 0.60], "neck": [1.6, 0.44], "neck_y": [1.5, 0.55], "head": [1.8, 0.42], "head_y": [1.7, 0.50], "tuck": [2.0, 0.52], "eyes": [2.2, 0.26], "eye_l": [2.0, 0.40], "eye_r": [2.0, 0.40],
		"shell": [1.2, 0.30], "shell_r": [1.2, 0.30], "squat": [2.6, 0.34], "roll_over": [1.35, 0.46], "sway": [1.3, 0.50], "crawl": [1.6, 0.90], "tail": [1.5, 0.44], "curl": [1.1, 0.60], "curl_t": [1.0, 0.55], "shake": [2.0, 0.14], "shake_r": [2.0, 0.14],
	}
	poses = {
		"rest": {"crawl": 0.25, "curl": 0.42, "curl_t": 0.62, "neck_y": 0.42, "neck": 0.10},
		"crawl": {"crawl": 1.0, "neck": 0.12, "neck_y": 0.16},
		"wake": {"neck": -0.16, "tuck": -0.45, "lift": 0.05, "eyes": -0.20, "neck_y": 0.30, "crawl": 0.3},
		"nod": {"crawl": 0.12, "curl": 0.46, "curl_t": 0.62, "neck_y": 0.78, "neck": 0.62, "head": 0.34, "eye_l": 0.55, "eye_r": 0.80, "eyes": 0.15},
		"limp": {"crawl": 0.12, "curl": 0.40, "curl_t": 0.95, "neck_y": 0.46, "neck": 0.16, "tail": -0.25, "eye_l": 0.10, "eye_r": 0.30},
		"tuck": {"tuck": 1.0, "neck": -0.10, "neck_y": 0.40, "curl": 0.30, "curl_t": 0.40, "eyes": 0.50, "squat": 0.45, "crawl": 0.0},
		"jump": {"tuck": 0.8, "lift": 1.0, "lean": -0.10, "neck_y": 0.40, "curl": 0.20, "curl_t": 0.20, "eyes": -0.30, "crawl": 0.0},
		"slam": {"tuck": 0.5, "squat": 1.0, "eyes": 0.70, "neck": 0.16, "neck_y": 0.40, "curl": 0.42, "curl_t": 0.62, "crawl": 0.0},
		"yawn": {"neck": -0.30, "head": -0.36, "tuck": -0.60, "eyes": 0.10, "eye_l": 0.25, "eye_r": 0.25, "neck_y": 0.55, "head_y": 0.20, "curl": 0.42, "curl_t": 0.62, "crawl": 0.1},
		"sway_l": {"sway": 1.0, "neck": 0.24, "head": 0.26, "neck_y": 0.55, "eye_l": 0.70, "eye_r": 0.45, "eyes": 0.4, "curl": 0.30, "curl_t": 0.40, "crawl": 0.1},
		"sway_r": {"sway": -1.0, "neck": 0.10, "head": 0.10, "neck_y": 0.30, "eye_l": 0.55, "eye_r": 0.85, "eyes": 0.4, "curl": 0.20, "curl_t": 0.20, "crawl": 0.1},
		"tipped": {"roll_over": 1.0, "neck": 0.20, "head": 0.24, "eye_l": 1.0, "eye_r": 1.0, "eyes": 0.8, "crawl": 0.12, "tail": 0.3},
		"roll_up": {"neck": -0.10, "tuck": 0.3, "neck_y": 0.30, "curl": 0.20, "curl_t": 0.30, "crawl": 0.3},
		"den": {"tuck": 0.95, "neck": 0.26, "head": 0.30, "neck_y": 0.30, "eye_l": 1.05, "eye_r": 1.0, "eyes": 0.6, "crawl": 0.10, "squat": 0.35},
		"pillow": {"tuck": 0.10, "neck": 0.86, "head": 0.52, "neck_y": 0.95, "curl": 0.50, "curl_t": 0.95, "eye_l": 1.05, "eye_r": 0.95, "eyes": 0.5, "crawl": 0.10, "squat": 0.45},
	}
	set_meta("show", [["crawl", 3.4, 0.9], ["wake", 0.9, 0.0], ["tuck", 0.7, 0.0], ["jump", 0.2, 0.0], ["slam", 0.5, 0.0]])


func _setup() -> void:
	for k: Array in [["turn_L", 1.9, 0.36], ["turn_R", 1.7, 0.36], ["nod_L", 2.1, 0.40], ["nod_R", 1.9, 0.40], ["pop", 3.4, 0.16], ["flat", 3.6, 0.17], ["reach", 1.6, 0.40], ["see_y", 1.2, 0.75], ["see_p", 1.3, 0.75]]:
		_s[k[0]] = Spring.new(k[1], k[2])
		a[k[0]] = 0.0


## Shell and foot from the ground: 0 stands, 1 lies on its side. It bounces when it hits the floor.
func _over() -> float:
	var x: float = a.roll_over
	return (x if x < 1.0 else 1.0 - (x - 1.0) * 0.45) * FULL


func _move(dt: float) -> void:
	var turned := Vector3(sin(_yaw_was), 0, cos(_yaw_was))
	var f_ahead := push.dot(turned)
	_beat = fmod(_beat + dt * TAU * (0.42 + absf(ahead) * 0.30), TAU * 100.0)
	var c: float = a.crawl
	var over := _over()
	var up := 1.0 - clampf(a.roll_over, 0.0, 1.0)
	var alive := (1.0 - asleep) * up # she never sits quite still
	var side: float = a.sway * 0.13 + life(6.0, 0.55) * 0.022 * alive
	var all := over + side
	var e := EDGE if all >= 0.0 else -EDGE
	var tip := Vector3(e - cos(all) * e, sin(absf(all)) * EDGE, 0)
	_turn("Root", Basis(Vector3.BACK, -all) * Basis(Vector3.RIGHT, a.lean), Vector3(tip.x, tip.y - a.dip * 0.04 + a.lift * 0.34, 0))
	# the foot: a wave runs through it, and it stretches when it pushes off
	var s := sin(_beat) * 0.10 * c
	var far := go("reach", clampf(f_ahead * 0.024, -0.26, 0.26), dt)
	_turn("Foot1", Basis(Vector3.UP, a.curl + spin * 0.10) * Basis(Vector3.RIGHT, -absf(s) * 0.5 - a.lift * 0.10), Vector3(0, maxf(s, 0.0) * 0.25, sin(_beat + 0.8) * 0.14 * c + far * 0.7))
	_turn("Foot3", Basis(Vector3.UP, -a.curl_t - spin * 0.12 + life(8.0, 0.9) * 0.16 * alive) * Basis(Vector3.RIGHT, a.tail * 0.3 + sin(_beat - 1.6) * 0.05 * c + a.lift * 0.14), Vector3(0, 0, sin(_beat - 1.6) * 0.14 * c - far * 0.6))
	# neck and head follow what it looks at slowly, the eyes do the rest at once
	var see := Vector2.ZERO
	if gaze != Vector3.INF:
		var d := global_basis.orthonormalized().inverse() * (gaze - at_bone("Neck"))
		see = Vector2(atan2(d.x, d.z), atan2(-d.y, Vector2(d.x, d.z).length()))
	var y := go("see_y", clampf(see.x - a.curl - a.neck_y, -0.5, 1.1) if gaze != Vector3.INF else 0.0, dt)
	var p := go("see_p", clampf(see.y, -0.35, 0.35), dt)
	_turn("Neck", Basis(Vector3.UP, a.neck_y + y * 0.42 + life(9.0, 0.45) * 0.07 * alive) * Basis(Vector3.RIGHT, a.neck + p * 0.25 + a.nod * 0.10 + sin(_beat + 1.4) * 0.05 * c + far * 0.5 + life(10.0, 0.6) * 0.05 * alive), Vector3(0, -a.tuck * 0.10, -a.tuck * 0.32))
	_turn("Head", Basis(Vector3.UP, a.head_y + y * 0.42) * Basis(Vector3.RIGHT, a.head + p * 0.4 + a.nod * 0.14 + life(2.0) * 0.03), Vector3(0, -a.tuck * 0.12, -a.tuck * 0.22))
	var pop := go("pop", 0.0, dt)
	for q: String in ["L", "R"]:
		var k := 1.0 if q == "L" else -1.0
		var to := Vector2.ZERO
		if gaze != Vector3.INF:
			var d := lies("Head").inverse() * (gaze - at_bone("Eye" + q, Vector3(0, 0.70, 0)))
			to = Vector2(clampf(atan2(d.x, d.z), -2.3, 2.3), atan2(-d.y, Vector2(d.x, d.z).length()))
		var ty := go("turn_" + q, to.x, dt)
		var tp := go("nod_" + q, to.y, dt)
		var droop: float = a["eye_l" if q == "L" else "eye_r"]
		var i: int = _i["Eye" + q]
		_turn("Eye" + q, Basis(Vector3.BACK, -k * (0.10 + life(3.0 + k, 0.7) * 0.08 * (1.0 - stare))) * Basis(Vector3.UP, ty) * Basis(Vector3.RIGHT, tp + a.eyes * 0.8 + droop * 1.1 + a.nod * 0.25 + life(5.0 + k, 0.8) * 0.08 * (1.0 - stare)), Vector3(0, -a.tuck * 0.16, 0))
		bones.set_bone_pose_scale(i, Vector3(1.0 + pop * 0.12, 1.0 + stare * (0.14 + 0.02 * sin(_t * 31.0 + k)) + pop * 0.22, 1.0 + pop * 0.12))
	# the shell rocks late, and the mushrooms on it even later
	var sp := go("shell", clampf(-f_ahead * 0.020, -0.16, 0.16) + sin(_beat - 0.8) * 0.030 * c + a.dip * 0.03, dt)
	var sr := go("shell_r", clampf(aside * 0.04 + spin * 0.06, -0.14, 0.14) + sin(_beat * 0.5) * 0.02 * c - a.sway * 0.05, dt)
	_turn("Shell", Basis(Vector3.BACK, sr) * Basis(Vector3.RIGHT, sp), Vector3(0, -a.squat * 0.20 * up + life(7.0, 0.8) * 0.02 * alive, 0))
	var sh := go("shake", clampf(-f_ahead * 0.05, -0.4, 0.4) + a.hop * 0.5, dt)
	var shr := go("shake_r", life(1.0, 0.8) * 0.05 + a.hop * 0.3 - a.sway * 0.10, dt)
	for n in 4:
		_turn("Shroom%d" % (n + 1), Basis(Vector3.RIGHT, sh * (1.0 - 0.15 * n)) * Basis(Vector3.BACK, shr * (1.0 if n % 2 else -1.0)), Vector3(0, absf(a.hop) * 0.06, 0))
	_turn("Gold", Basis(Vector3.RIGHT, sh * 0.6) * Basis(Vector3.BACK, shr * 0.8))
	var flat := go("flat", pressed, dt)
	_squash_gold = Vector3(1.0 + flat * 0.26, clampf(1.0 - flat * 0.46, 0.35, 1.7), 1.0 + flat * 0.26)


func step(dt: float, at: Vector3, yaw: float, pose: String, quick := 1.0) -> void:
	super(dt, at, yaw, pose, quick)
	if not gold_off:
		bones.set_bone_pose_scale(_i.Gold, _squash_gold)


## The middle of the front of an eye in the world, `q` is L or R.
func eye(q: String) -> Vector3: return at_bone("Eye" + q, Vector3(0.0 if q == "R" else -0.03, 0.72, 0.22))


## The whole mushroom and not just its foot, however flat it is now.
func gold_at() -> Vector3: return at_bone("Gold", Vector3(0, 0.45, 0))
