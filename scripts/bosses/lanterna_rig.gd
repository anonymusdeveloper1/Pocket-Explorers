class_name LanternaRig
extends BossRig
## Lanterna, the octopus with the lamp room. She is soft: her head breathes, swings out and wobbles
## when she stops, and it gets longer when she leaps and flat when she lands. Each arm is a row of
## three joints, every one with springs of its own, later and looser than the one before it, so a
## movement runs through the arm to its tip. The arms lie on the floor whatever the head does; they
## can't be pressed into it. In the air (`lift`) they trail behind her.
## In a pose `r1` to `r8` lift one arm, `w1` to `w8` bend its tip, `s1` to `s8` swing it aside; `lift`,
## `curl` and `wave` move all of them. Arm 1 points ahead, 2 and 3 to her right, 8 and 7 to her left.

const WAYS := [-1.35, -2.35, -3.09, 2.38, 1.50, 0.75, 0.15, -0.79] ## where each arm points, as an angle from its left towards its back
const LATE := [[2.4, 0.52], [1.75, 0.40], [1.35, 0.30]] ## turns a second and damping of the three joints
const REAR := {3: 1.25, 4: 1.60, 5: 1.25} ## her back arms stand up behind her: so one sees all of her, and there is not much room
const QUICK := {"leap": 1.7, "land": 2.4, "flinch": 2.2, "hit": 1.9, "swell": 1.3, "throw_2": 2.2, "throw_8": 2.2, "throw_both": 2.2, "push": 1.6}

var lift := 0.0 ## metres above the floor
var strain := 0.0 ## 0 to 1: light flows into her lamp, and she can't stand it; more than 1: it is about to burst
var wiggle := 0.0 ## 0 to 1: the tip of the raised arm waves at you
var laugh := 0.0 ## 0 to 1
var giddy := 0.0 ## 0 to 1
var _arms: Array = [] ## for each arm and joint: [spring up, spring aside]
var _long: Array = [] ## lengths of the three pieces of each arm
var _beat := 0.0
var _rise := 0.0 ## metres a second up, smoothed
var _high := 0.0


func _init() -> void:
	super()
	kind = "lanterna"
	joints = {
		"lean": [1.7, 0.42], "tilt": [1.6, 0.40], "sink": [1.9, 0.44], "squash_m": [2.0, 0.30], "mantle": [1.6, 0.34], "mantle_y": [1.6, 0.50], "lamp": [1.8, 0.20], "lamp_r": [1.8, 0.20],
		"curl": [1.4, 0.44], "lift": [1.9, 0.50], "wave": [1.4, 0.80],
	}
	for i in 8:
		joints["r%d" % (i + 1)] = [2.3, 0.50]
		joints["w%d" % (i + 1)] = [2.4, 0.40]
		joints["s%d" % (i + 1)] = [1.9, 0.50]
	poses = {
		"sit": {"wave": 1.0},
		"rise": {"lean": 0.10, "sink": 0.14, "mantle": -0.10, "lift": 0.55, "wave": 1.6, "r1": 0.5, "r2": 0.6, "r8": 0.6},
		"push": {"sink": 0.42, "squash_m": -0.16, "mantle": 0.10, "lift": 0.10, "wave": 0.4},
		"leap": {"sink": -0.10, "squash_m": 0.10, "mantle": 0.10, "lift": -1.15, "wave": 0.7},
		"land": {"sink": 0.36, "squash_m": -0.20, "mantle": 0.16, "lift": 0.12, "wave": 0.3},
		"wind_2": {"lean": -0.10, "tilt": -0.22, "sink": 0.12, "mantle": -0.12, "mantle_y": -0.30, "squash_m": -0.06, "r2": 1.40, "w2": 0.0, "s2": -0.80, "r8": 0.25, "wave": 0.7},
		"throw_2": {"lean": 0.20, "tilt": 0.22, "mantle": 0.22, "mantle_y": -0.10, "squash_m": 0.10, "r2": 0.80, "w2": -0.45, "s2": 0.35, "wave": 0.9},
		"wind_8": {"lean": -0.10, "tilt": 0.22, "sink": 0.12, "mantle": -0.12, "mantle_y": 0.30, "squash_m": -0.06, "r8": 1.40, "w8": 0.0, "s8": 0.80, "r2": 0.25, "wave": 0.7},
		"throw_8": {"lean": 0.20, "tilt": -0.22, "mantle": 0.22, "mantle_y": 0.10, "squash_m": 0.10, "r8": 0.80, "w8": -0.45, "s8": -0.35, "wave": 0.9},
		"creep": {"sink": 0.05, "mantle": 0.06, "wave": 1.3},
		"shade_2": {"lean": 0.04, "tilt": 0.07, "mantle_y": 0.16, "r2": 1.75, "w2": 0.10, "s2": 0.35, "wave": 0.8},
		"shade_8": {"lean": 0.04, "tilt": -0.07, "mantle_y": -0.16, "r8": 1.75, "w8": 0.10, "s8": -0.35, "wave": 0.8},
		"strain": {"lean": -0.05, "sink": 0.28, "mantle": -0.12, "squash_m": 0.05, "lift": 0.22, "wave": 1.2, "w1": 0.7, "w2": 0.7, "w3": 0.8, "w4": 0.6, "w5": 0.6, "w6": 0.6, "w7": 0.8, "w8": 0.7},
		"swell": {"lean": -0.04, "sink": 0.26, "mantle": -0.10, "squash_m": 0.17, "lift": 0.55, "wave": 1.4, "w1": 0.8, "w2": 0.8, "w3": 0.8, "w7": 0.8, "w8": 0.8},
		"flinch": {"lean": -0.22, "sink": 0.20, "mantle": -0.34, "squash_m": 0.10, "lift": 0.75, "wave": 0.6},
		"hit": {"lean": -0.32, "sink": 0.24, "mantle": -0.46, "squash_m": -0.10, "lift": 1.25, "wave": 0.8, "w1": 0.4, "w2": 0.4, "w8": 0.4},
		"wind_both": {"lean": -0.24, "sink": 0.06, "mantle": -0.30, "squash_m": 0.04, "r2": 1.45, "w2": 0.0, "s2": -0.75, "r8": 1.45, "w8": 0.0, "s8": 0.75, "wave": 0.7},
		"throw_both": {"lean": 0.28, "mantle": 0.30, "squash_m": 0.10, "r2": 0.80, "w2": -0.45, "s2": 0.35, "r8": 0.80, "w8": -0.45, "s8": -0.35, "wave": 0.9},
		"giddy": {"lean": 0.04, "sink": 0.34, "mantle": 0.14, "squash_m": -0.14, "wave": 0.5, "r2": 0.55, "s2": 1.25, "w2": -0.2, "r8": 0.30, "s8": -1.25, "w8": 0.1},
		"laugh": {"lean": -0.08, "mantle": -0.16, "wave": 1.6, "r2": 0.9, "w2": 0.6, "r8": 0.9, "w8": 0.6},
		"yawn": {"lean": -0.16, "sink": 0.26, "mantle": -0.40, "squash_m": 0.16, "lift": 0.50, "wave": 0.7, "w2": 0.5, "w8": 0.5, "w3": 0.6, "w7": 0.6},
		"bare": {"lean": 0.05, "sink": 0.12, "mantle": 0.10, "wave": 1.0, "r2": 1.75, "s2": 0.30, "w2": 0.55, "r8": 1.75, "s8": -0.30, "w8": 0.55},
		"sleep": {"lean": 0.03, "sink": 0.34, "mantle": 0.20, "mantle_y": 0.26, "squash_m": -0.10, "curl": 1.35, "wave": 0.25},
	}
	set_meta("show", [["creep", 2.4, 0.8], ["wind_2", 0.9, 0.0], ["throw_2", 0.5, 0.0], ["strain", 0.8, 0.0], ["hit", 0.6, 0.0], ["giddy", 1.0, 0.0]])


func _setup() -> void:
	for i in 8:
		var row := []
		var n := "Arm%d" % (i + 1)
		for k in 3:
			row.append([Spring.new(LATE[k][0], LATE[k][1]), Spring.new(LATE[k][0] * 0.9, LATE[k][1])])
		_arms.append(row)
		var p := [n + "a", n + "b", n + "c"].map(func(b): return _rest[b])
		var last: float = (p[2] as Vector3).distance_to(p[1])
		_long.append([(p[1] as Vector3).distance_to(p[0]), last, last * 1.05])


func step(dt: float, at: Vector3, yaw: float, pose: String, quick := 1.0) -> void:
	super(dt, at + Vector3(0, lift, 0), yaw, pose, quick * float(QUICK.get(pose, 1.0)))


func place(at: Vector3, yaw: float, pose := "") -> void:
	super(at, yaw, pose)
	_high = lift
	_rise = 0.0
	for row: Array in _arms:
		for s: Array in row:
			for q: Spring in s:
				q.x = 0.0
				q.v = 0.0


func _move(dt: float) -> void:
	var turned := Basis(Vector3.UP, _yaw_was).inverse()
	var v := turned * speed * Vector3(1, 0, 1)
	var f := turned * push * Vector3(1, 0, 1)
	_rise = lerpf(_rise, clampf((lift - _high) / dt, -20.0, 20.0), 1.0 - exp(-14.0 * dt))
	_high = lift
	var fly := smoothstep(0.05, 0.9, lift)
	var calm := 1.0 - asleep
	var ha := absf(sin(_t * 13.0)) * laugh
	var tremble := sin(_t * 47.0) * 0.5 * strain
	var root := Basis(Vector3.BACK, a.tilt * 0.4) * Basis(Vector3.RIGHT, a.lean * 0.35)
	var low: float = a.sink * 0.35 + a.dip * 0.05
	_turn("Root", root, Vector3(0, -low, 0))
	# her head: it breathes, lags behind and is squeezed by every start and stop
	var l := look(dt, "Mantle", 0.7, 0.25, 0.8)
	var breath: float = a.squash_m + (sin(_t * 1.5) * 0.026 + sin(_t * 3.7 + 1.0) * 0.008) * (1.0 + asleep * 0.8) - a.dip * 0.02 + clampf(_rise * 0.016, -0.12, 0.20) + ha * 0.05 + tremble * 0.02
	giddy = move_toward(giddy, 1.0 if _pose == "giddy" else 0.0, dt * 2.5) # her head goes round in circles
	var round_ := Vector2(sin(_t * 4.4), cos(_t * 4.4)) * 0.20 * giddy
	var m := Basis(Vector3.UP, a.mantle_y + l.x) * Basis(Vector3.BACK, round_.x + a.tilt + clampf(f.x * 0.03, -0.30, 0.30) + clampf(v.x * 0.02, -0.12, 0.12) + tremble * 0.05) * Basis(Vector3.RIGHT, round_.y + a.mantle + l.y * 0.6 + a.nod * 0.16 + clampf(-f.z * 0.03, -0.25, 0.25) - ha * 0.10 + life(4.0, 0.5) * 0.04 * calm)
	_turn("Mantle", m, Vector3(0, -a.sink * 0.5 + breath * 1.2, 0))
	bones.set_bone_pose_scale(_i.Mantle, Vector3(1.0 - breath * 0.6, 1.0 + breath, 1.0 - breath * 0.6))
	_turn("Gold", Basis(Vector3.RIGHT, go("lamp", -a.mantle * 0.25 + clampf(-f.z * 0.02, -0.2, 0.2), dt)) * Basis(Vector3.BACK, go("lamp_r", clampf(f.x * 0.02, -0.2, 0.2) + a.hop * 0.08 + ha * 0.10, dt)))
	# the arms
	var pace := clampf(v.length(), 0.0, 1.6) * (1.0 - fly)
	_beat = fmod(_beat + dt * (1.4 + v.length() * 3.4), TAU * 100.0)
	var way := v.normalized()
	for i in 8:
		var w: float = WAYS[i]
		var over := Vector3(cos(w), 0, -sin(w)) # the way the arm points
		var axis := over.cross(Vector3.UP).normalized() # turning round this lifts it
		var perp := Vector3.UP.cross(over) # to this side it swings
		var n := i + 1
		var rear: float = REAR.get(i, 0.0) * (1.0 - clampf(a.curl, 0.0, 1.0))
		var raise: float = (a["r%d" % n] as float) + rear
		var whip: float = (a["w%d" % n] as float) + rear * 0.2
		var up_ := clampf(raise - rear - 0.6, 0.0, 1.0) # a raised arm swings aside from its root, a lying one with all of its length
		var step_ := _beat + i * 2.4
		var y := 0.0 # how high the arm is so far, seen from its root
		var up := 0.0 # its slope so far
		for k in 3:
			var late := _t * 1.6 - k * 0.9 + i * 0.83
			var wave: float = (sin(late) * (0.05 + 0.05 * k) + sin(late * 1.7 + 1.0) * 0.035 * k) * a.wave
			var tip: float = sin(_t * 11.0 - k * 1.1) * wiggle * (0.10 + 0.30 * k) * clampf((a["r%d" % n] as float) - 0.8, 0.0, 1.0)
			var bend: float = [0.55, 0.32, 0.24][k] * (raise + a.lift * 0.8) + [0.0, 0.5, 0.85][k] * whip + a.hop * 0.12 * (k + 1) + maxf(wave, -0.02)
			bend += maxf(cos(step_ - k * 0.7), 0.0) * 0.26 * pace * (1.0 if k == 0 else 0.55) # creeping: it lifts, and swings ahead
			bend += [0.18, 0.30, 0.42][k] * (clampf(-_rise * 0.16, -1.2, 1.3)) * fly
			bend += strain * 0.10 * sin(_t * 39.0 + i * 1.7 + k) + ha * 0.10 * k
			var side: float = sin(late * 0.7 + 2.0) * (0.05 + 0.06 * k) * a.wave + a.curl * (0.35 + 0.25 * k) + (a["s%d" % n] as float) * lerpf([0.62, 0.30, 0.18][k], [1.0, 0.05, 0.0][k], up_) + tip
			side += sin(step_ - k * 0.7) * 0.30 * pace * way.dot(perp) * (1.0 if k == 0 else 0.4)
			side -= clampf(v.dot(perp) * 0.055 + f.dot(perp) * 0.012, -0.55, 0.55) * [0.35, 0.8, 1.2][k]
			var s: Array = _arms[i][k]
			bend = s[0].go(bend, dt)
			side = s[1].go(side, dt)
			var long: float = _long[i][k]
			var least := asin(clampf((-lift / size - 0.03 - y) / long, -1.0, 1.0)) # it can't go into the floor
			if up + bend < least:
				bend = least - up
				s[0].x = lerpf(s[0].x, bend, 0.35)
			up += bend
			y += sin(up) * long
			var r := Basis(Vector3.UP, side) * Basis(axis, bend)
			if k == 0: # whatever the body does, its arms lie on the floor
				_turn("Arm%da" % n, root.inverse() * r, root.inverse() * Vector3(0, low, 0))
			else:
				_turn("Arm%d%s" % [n, "bc"[k - 1]], r)


## The middle of the whole lamp room, for the stars and the light on it.
func gold_at() -> Vector3: return at_bone("Gold", Vector3(0, 0.62, 0))


## The middle of the light in her lamp.
func lamp_at() -> Vector3: return at_bone("Gold", Vector3(0, 0.58, 0))


## The tip of an arm, 1 to 8.
func tip(n: int) -> Vector3:
	var w: float = WAYS[n - 1]
	return at_bone("Arm%dc" % n, Vector3(cos(w), 0.12, -sin(w)) * Vector3(_long[n - 1][2], 1, _long[n - 1][2]))
