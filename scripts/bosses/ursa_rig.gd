class_name UrsaRig
extends WalkerRig
## Ursa, the star bear: heavy shoulders, a head that swings late, and it can stand up, sit down like
## a teddy bear and curl up. As soon as it goes ahead faster than a trot it gallops in big bounds:
## both hind paws push, it flies stretched out, both front paws land, and the back bends while the
## hind paws swing far under it.
## More joints than other walkers: kick (how far hanging hind legs point ahead), fz and hz (front and
## hind paws are set down further ahead), slide (1: the paws slip along with the body), shake (1: like
## a wet dog), twist (head to the side), scrape (one paw digs), ears.

const BEAT := 0.44 ## seconds of one bound
const DOWN := 0.27 ## for this part of it a paw stays on the ground
const LANDS := [0.50, 0.08, 0.60, 0.0] ## when each paw lands: front left, hind right, front right, hind left

var ground := -INF ## height of the floor below it, so hanging paws stop there
var bound := -1.0 ## how far this bound is, 0 to 1; below 0 it does not gallop
var _phase := 0.0
var _late := [0.0, 0.0, 0.0, 0.0] ## how far a swing already was when it began


func _init() -> void:
	super()
	kind = "ursa"
	stride = 0.62
	step_time = 0.40
	step_high = 0.34
	short = 0.42
	set_meta("show", [["walk", 2.6, 1.7], ["scrape", 0.7, 0.0], ["run", 1.3, 8.0, true], ["brake", 0.6, 1.2]])
	joints.merge({"ears": [3.0, 0.30], "scrape": [2.4, 0.7], "kick": [2.0, 0.55], "fz": [2.2, 0.8], "hz": [2.2, 0.8], "slide": [4.0, 1.0], "shake": [3.2, 0.9], "twist": [1.9, 0.5]})
	joints.sink = [1.9, 0.60]
	poses = {
		"stand": {"neck": 0.05},
		"walk": {"neck": 0.14, "head": 0.06},
		"sniff": {"lean": 0.07, "sink": 0.16, "chest": 0.08, "neck": 0.26, "head": -0.06, "ears": 0.2},
		"scrape": {"lean": 0.07, "sink": 0.22, "chest": 0.08, "neck": 0.20, "head": -0.04, "ears": -0.5, "scrape": 1.0},
		"crouch": {"lean": 0.05, "sink": 0.42, "chest": 0.04, "neck": -0.12, "head": -0.06, "ears": -0.5},
		"leap": {"lean": -0.34, "chest": -0.08, "neck": 0.16, "head": 0.04, "front": 1.0, "reach": 1.05, "hind": 1.0, "kick": -0.95, "ears": -0.7},
		"drop": {"lean": 0.14, "chest": 0.10, "neck": -0.10, "front": 1.0, "reach": 0.60, "hind": 1.0, "kick": 0.35, "ears": 0.6},
		"run": {"lean": 0.02, "sink": 0.14, "neck": 0.06, "head": -0.06, "ears": -0.7},
		"brake": {"lean": -0.17, "sink": 0.34, "chest": -0.08, "neck": -0.12, "head": -0.08, "spread": 0.18, "fz": 0.42, "hz": 0.42, "slide": 1.0, "ears": 0.5},
		"rear": {"lean": -1.02, "sink": -0.10, "chest": -0.14, "neck": 0.46, "head": 0.40, "front": 1.0, "reach": 0.75, "ears": -0.4},
		"stamp": {"lean": 0.08, "sink": 0.34, "chest": 0.08, "neck": -0.04, "head": -0.04, "spread": 0.20, "ears": 0.3},
		"tug_l": {"lean": -0.14, "sink": 0.30, "tilt": 0.20, "chest": -0.12, "chest_y": 0.24, "neck": -0.26, "neck_y": 0.40, "head": -0.16, "twist": 0.30, "spread": 0.26, "ears": -0.5},
		"tug_r": {"lean": -0.14, "sink": 0.30, "tilt": -0.20, "chest": -0.12, "chest_y": -0.24, "neck": -0.26, "neck_y": -0.40, "head": -0.16, "twist": -0.30, "spread": 0.26, "ears": -0.5},
		"caught": {"lean": 0.0, "sink": 0.70, "chest": 0.06, "neck": 0.24, "head": -0.06, "spread": 0.45, "fz": 0.30, "ears": 0.8},
		"teddy": {"lean": -0.80, "sink": 0.80, "chest": 0.12, "neck": 0.34, "head": 0.30, "front": 1.0, "reach": 0.60, "hind": 1.0, "kick": 0.86, "ears": 0.2},
		"shake": {"sink": 0.14, "neck": 0.10, "spread": 0.20, "shake": 1.0, "ears": 0.4},
		"yawn": {"lean": -0.10, "sink": 0.10, "chest": -0.08, "neck": -0.34, "head": -0.34, "ears": -0.6},
		"sleep": {"lean": 0.0, "sink": 0.70, "chest": 0.05, "chest_y": 0.70, "neck": 0.22, "neck_y": 0.84, "head": 0.02, "twist": 0.12, "spread": 0.10, "hz": 0.25, "ears": 0.5},
	}


func _setup() -> void:
	super()
	_s["bounding"] = Spring.new(2.4, 0.9)
	a["bounding"] = 0.0


func place(at: Vector3, yaw: float, pose := "") -> void:
	if ground == -INF:
		ground = at.y
	super(at, yaw, pose)


func _move(dt: float) -> void:
	var on: bool = ahead > (3.0 if bound >= 0.0 else 4.2) and a.front < 0.5 and a.slide < 0.5
	if on and bound < 0.0: # off it goes: the hind paws are about to push
		bound = 0.24
	elif not on and bound >= 0.0:
		bound = -1.0
		for f in feet:
			f.t = -1.0
			f.high = 0.0
	if bound >= 0.0:
		bound = fposmod(bound + dt / BEAT, 1.0)
		_phase = bound * TAU
	var g := go("bounding", 1.0 if bound >= 0.0 else 0.0, dt)
	var turn := Basis(Vector3.UP, _yaw_was)
	for i in 4:
		var f := feet[i]
		var fore := i % 2 == 0
		f.free = clampf(a.front if fore else a.hind, 0.0, 1.0)
		f.hang = (a.reach if fore else a.kick) + a.paddle * sin(_t * (6.5 + i * 0.7) + i * 2.0) * 0.6
		f.out = Vector3(signf(f.home.x) * a.spread, 0, a.spread * (0.5 if fore else -0.35) + (a.fz if fore else a.hz))
		f.group = 0 if i < 2 else 1
	# the trunk rises over the feet that stand and leans over them; in a bound it swings as a whole
	var up := 0.0
	var side := 0.0
	var tip := 0.0
	for f in feet:
		up += f.high
		side += f.high * signf(f.home.x)
		tip += f.high * signf(f.home.z)
	var calm := 1.0 - clampf(g, 0.0, 1.0)
	var fast := Vector2(speed.x, speed.z).length()
	var swing := cos(_phase - 0.30 * TAU) * g ## 1: the hind paws have pushed, nose up
	var lean: float = a.lean + clampf(push.dot(turn * Vector3.BACK) * -0.010, -0.12, 0.12) - tip * 0.05 * calm - swing * 0.22
	var roll := go("roll", clampf(-aside * 0.03 - spin * fast * 0.022, -0.24, 0.24), dt)
	var wet: float = sin(_t * TAU * 5.2) * a.shake
	var high := cos(_phase - 0.42 * TAU) * g * 0.28 + g * 0.16
	var breath := sin(_t * 1.3) * asleep * 0.018
	_turn("Root", Basis(Vector3.BACK, a.tilt + roll + side * 0.10 * calm + wet * 0.15) * Basis(Vector3.RIGHT, lean), Vector3(0, -a.sink - a.dip * 0.10 + up * bob * calm + high + breath + life(0.0) * 0.012, 0))
	var bend := cos(_phase - 0.88 * TAU) * g ## 1: bent, all paws under it
	_turn("Chest", Basis(Vector3.UP, a.chest_y - spin * 0.10) * Basis(Vector3.RIGHT, a.chest + a.nod * 0.10 + life(1.0) * 0.012 + bend * 0.19) * Basis(Vector3.BACK, -side * 0.06 * calm + wet * 0.10), Vector3(0, 0, -bend * 0.07))
	_body(dt)
	var l := look(dt, "Neck", 0.8, 0.4)
	_turn("Neck", Basis(Vector3.UP, a.neck_y + l.x * 0.45 - spin * 0.08) * Basis(Vector3.RIGHT, a.neck + l.y * 0.4 + a.nod * 0.20 + swing * 0.17) * Basis(Vector3.BACK, -wet * 0.18))
	_turn("Head", Basis(Vector3.UP, l.x * 0.55) * Basis(Vector3.BACK, a.twist - wet * 0.34) * Basis(Vector3.RIGHT, a.head + l.y * 0.6 + a.nod * 0.25 + life(2.0) * 0.02 - bend * 0.08))
	if bound >= 0.0:
		for i in 4:
			_swing_foot(i)
		return
	for f in feet:
		if f.free > 0.5 or a.slide > 0.5: # in the air, or slipping: it stays right below
			var to := _was + turn * (f.home + f.out) * size
			f.at = f.at.lerp(to, 1.0 - exp(-26.0 * dt)) if f.free < 0.5 and f.at.distance_to(to) < 2.0 else to
			f.t = -1.0
			f.high = 0.0
	if a.slide > 0.5:
		for f in feet:
			f.at.y = _was.y
			_set_leg(f)
	else:
		walk(dt, stride, step_time, step_high)


## A paw in the gallop. It lands, stays on its spot while the body flies over it, and swings on.
func _swing_foot(i: int) -> void:
	var f := feet[i]
	var fore := i % 2 == 0
	var v := Vector3(speed.x, 0, speed.z) * BEAT
	var home := _was + Basis(Vector3.UP, _yaw_was) * (f.home + Vector3(-signf(f.home.x) * 0.14, 0, 0.06 if fore else 0.22)) * size
	var p := fposmod(bound - LANDS[i], 1.0)
	if p < DOWN:
		if f.t >= 0.0:
			f.t = -1.0
			f.high = 0.0
			f.at = home + v * (DOWN * 0.5 - p)
			if on_step.is_valid():
				on_step.call(i, Vector3(f.at.x, _was.y, f.at.z), 2.0)
	else:
		var q := (p - DOWN) / (1.0 - DOWN)
		if f.t < 0.0:
			f.from = f.at
			_late[i] = minf(q, 0.85)
		f.t = q
		var u := clampf((q - _late[i]) / (1.0 - _late[i]), 0.0, 1.0)
		f.at = f.from.lerp(home + v * ((1.0 - q) * (1.0 - DOWN) + DOWN * 0.5), smoothstep(0.0, 1.0, u))
		f.high = sin(PI * u) * (0.58 if fore else 0.52) * size
	f.at.y = _was.y
	_set_leg(f)


## As every boss sets its legs, but one that hangs in the air folds up before the paw is in the floor.
func _set_leg(f: Foot) -> void:
	super(f)
	if f.free < 0.02 or ground == -INF:
		return
	var low := at_bone(f.foot).y - ground - (_rest[f.foot] as Vector3).y * size * 0.96
	if low >= 0.0:
		return
	var i: int = _i[f.leg]
	var pose := bones.get_bone_pose(i)
	var down := maxf(at_bone(f.leg).y - at_bone(f.foot).y, 0.1)
	var k := clampf((down + low) / down, 0.25, 1.0)
	var foot := bones.get_bone_global_pose(_i[f.foot])
	bones.set_bone_pose(i, Transform3D(pose.basis * Basis.from_scale(Vector3(1, k, 1)), pose.origin))
	_lift(f.foot, foot, -low / size)


func _lift(b: String, pose: Transform3D, by: float) -> void:
	var i: int = _i[b]
	pose.origin += bones.global_basis.orthonormalized().inverse() * Vector3.UP * by
	bones.set_bone_pose(i, bones.get_bone_global_pose(bones.get_bone_parent(i)).affine_inverse() * pose)


## Ears, the moon, and the paw that digs.
func _body(_dt: float) -> void:
	var ear: float = a.ears + a.hop * 1.4 + life(5.0, 1.6) * 0.05
	var flap: float = sin(_t * TAU * 5.2 + 1.2) * a.shake * 0.7
	_turn("EarL", Basis(Vector3.RIGHT, -ear) * Basis(Vector3.BACK, -absf(a.hop) * 0.6 + flap))
	_turn("EarR", Basis(Vector3.RIGHT, -ear) * Basis(Vector3.BACK, absf(a.hop) * 0.6 + flap))
	if not gold_off:
		_turn("Gold", Basis(Vector3.BACK, a.hop * 0.7), Vector3(0, absf(a.hop) * 0.12, 0))
	var dig := feet[2]
	if a.scrape > 0.05 and bound < 0.0:
		var u := fposmod(_t * 1.9, 1.0)
		dig.out.z += a.scrape * (0.42 * cos(u * TAU))
		if dig.t < 0.0:
			dig.at = _was + Basis(Vector3.UP, _yaw_was) * (dig.home + dig.out) * size
			dig.high = a.scrape * maxf(sin(u * TAU), 0.0) * 0.30
	elif dig.t < 0.0:
		dig.high = 0.0


## Runs after its goal quickly in a gallop, so it follows a bend, and calmly on the spot.
func quick_turn(on: bool) -> void:
	(_s.yaw as Spring).w = (2.4 if on else 1.4) * TAU


## The point of its nose on the floor, and the end of its back: what is between them is bear.
func nose(at: Vector3, yaw: float) -> Vector3: return at + Vector3(sin(yaw), 0, cos(yaw)) * 2.95 * size
func rump(at: Vector3, yaw: float) -> Vector3: return at - Vector3(sin(yaw), 0, cos(yaw)) * 1.90 * size
