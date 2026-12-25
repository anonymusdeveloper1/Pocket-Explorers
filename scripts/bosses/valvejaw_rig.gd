class_name ValvejawRig
extends WalkerRig
## Valvejaw, the crocodile. In the water a wave runs from his chest to the tip of his tail, he leans
## into every curve, and the tail is drawn along behind him like a rope, so it follows the way he
## came. It stays level in the water or on the ground, whatever the trunk does. On land he crawls, or
## lies on his side like a beetle. In the model his tail lies curled to his left; `straight` 1 lays it
## out behind.
## More joints than others: wet (1: he floats), wave (how much he snakes), fury (he thrashes about),
## over (rolled onto his side, in radians; `lay` says onto which one), lift (tail up), tail_y (to his
## right), firm (1: nothing of him sinks into the ground), lies (1: he lies on the ground, not over it).

const REST := [0.0, 0.68, 1.78, 2.53, 2.79] ## where each part of the tail points at rest: from straight back to his left
const DIPS := [-0.446, -0.345, -0.088, -0.077, -0.180] ## how much it slopes at rest
const LIFTS := [0.0, 0.05, 0.42, 0.18, 0.34] ## how much `lift` raises each part
const PARTS := [0.765, 0.65, 0.68, 0.78, 1.12] ## how long each part is
const UNDER := [0.75, 0.64, 0.58, 0.52, 0.33] ## how far it reaches below its middle, at the end of each part
const WIDE := [0.52, 0.42, 0.38, 0.36, 0.20] ## and to the side
const OUT: Array[Vector3] = [Vector3(1, 1, 0.7), Vector3(-1, 1, 0.7), Vector3(1, -1, 0.7), Vector3(-1, -1, 0.7), Vector3(1, 1, -0.7), Vector3(-1, 1, -0.7), Vector3(1, -1, -0.7), Vector3(-1, -1, -0.7), Vector3(1, 0.1, 0.1), Vector3(-1, 0.1, 0.1), Vector3(1, 0.1, -0.1), Vector3(-1, 0.1, -0.1), Vector3(0, -1, 0)] ## the corners of a part lie in these directions
const LEFT := 0.62 ## how far the rope may bend at one joint
const RIGHT := 0.42

var lay := 1.0 ## he rolls over to his left (1) or to his right (-1)
var keep := Callable() ## keeps the tail in the water: called with a place seen from above, returns one that is allowed
var ground := Callable() ## how high the ground is at x, z; without it the ground is where he stands
var _phase := 0.0
var _rope: Array[Vector2] = []
var _bend := PackedFloat32Array([0, 0, 0, 0, 0])
var _ends := PackedVector3Array() ## where the parts of the tail end, in the world
var _wheel := 0.0
var _low := {} ## bone -> its corners, from its joint
var _raised := 0.0


func _init() -> void:
	super()
	kind = "valvejaw"
	stride = 0.45
	step_time = 0.30
	step_high = 0.20
	bob = 0.03
	short = 0.50
	joints.merge({"jaw": [4.5, 0.55], "straight": [1.1, 0.70], "lift": [1.4, 0.44], "tail_y": [1.5, 0.40], "wave": [1.6, 0.90], "wet": [1.8, 0.95], "fury": [2.4, 0.90], "over": [1.5, 0.42], "valve": [2.7, 0.36], "firm": [5.0, 1.0], "lies": [2.0, 1.0]})
	var afloat := {"wet": 1.0, "straight": 1.0, "front": 1.0, "hind": 1.0, "reach": -1.25, "lift": 1.0}
	var over_edge := {"wet": 0.4, "firm": 1.0, "straight": 1.0, "front": 1.0, "hind": 1.0, "lift": 0.8}
	var on_land := {"firm": 1.0, "lies": 1.0}
	poses = {
		"stand": {"straight": 0.6, "neck": -0.05},
		"walk": {"straight": 0.85, "neck": -0.06, "wave": 0.45},
		"swim": afloat.merged({"wave": 1.0, "neck": -0.08, "head": -0.05}),
		"glide": afloat.merged({"wave": 0.5, "neck": -0.12, "head": -0.02}),
		"sniff": afloat.merged({"wave": 0.4, "neck": -0.30, "head": 0.20, "jaw": 0.05}),
		"lurk": afloat.merged({"wave": 0.35, "sink": 0.14, "neck": -0.02, "head": -0.03}),
		"coil": afloat.merged({"wave": 0.6, "sink": 0.42, "lean": 0.08, "neck": -0.10, "head": -0.06, "jaw": 0.12, "lift": 1.6}, true),
		"snap": over_edge.merged({"reach": 0.9, "lean": -0.50, "chest": -0.10, "neck": -0.06, "head": -0.20, "jaw": 0.52, "fury": 0.3}),
		"bite": over_edge.merged({"reach": 0.9, "lean": -0.38, "neck": 0.30, "head": 0.24, "jaw": -0.02}),
		"hang": over_edge.merged({"reach": 0.8, "lean": -0.32, "neck": 0.20, "head": 0.06, "jaw": 0.06, "paddle": 0.5}),
		"roar": afloat.merged({"wave": 0.5, "lean": -0.24, "neck": -0.34, "head": -0.34, "jaw": 0.55, "sink": -0.10}),
		"bonk": afloat.merged({"wave": 0.4, "lean": -0.10, "neck": -0.42, "head": -0.26, "jaw": 0.30}),
		"laugh": afloat.merged({"wave": 0.5, "lean": -0.12, "neck": -0.36, "head": 0.10, "jaw": 0.26}),
		"thrash": afloat.merged({"wave": 0.8, "fury": 1.0, "neck": -0.16, "head": -0.06, "jaw": 0.24, "paddle": 1.0, "reach": -0.5}, true),
		"slap": afloat.merged({"wave": 0.4, "fury": 0.4, "lean": 0.16, "neck": -0.20, "jaw": 0.30, "lift": 2.7}, true),
		"spout": afloat.merged({"wave": 0.4, "lean": -0.26, "neck": -0.40, "head": -0.16, "jaw": 0.40}),
		"fly": {"firm": 1.0, "straight": 1.0, "front": 1.0, "hind": 1.0, "reach": 0.2, "paddle": 1.0, "spread": 0.3, "lean": -0.10, "neck": -0.20, "jaw": 0.44, "lift": 1.7, "over": 0.45, "sink": -0.2, "wave": 0.5},
		"belly": on_land.merged({"straight": 0.9, "sink": 0.24, "front": 1.0, "hind": 1.0, "reach": 0.7, "paddle": 0.5, "neck": -0.16, "head": -0.10, "jaw": 0.36, "lift": 0.8, "wave": 0.3, "over": 0.25}),
		"crouch": on_land.merged({"straight": 0.9, "sink": 0.10, "front": 1.0, "hind": 1.0, "reach": -0.4, "lean": 0.06, "neck": -0.16, "head": -0.06, "jaw": 0.16, "lift": 1.4, "wave": 0.4}),
		"rolled": on_land.merged({"straight": 0.86, "over": 1.54, "sink": -0.40, "front": 1.0, "hind": 1.0, "paddle": 0.9, "reach": 0.25, "neck": -0.14, "head": -0.04, "jaw": 0.18, "wave": 0.5, "lift": 0.3}),
		"rock": on_land.merged({"straight": 0.8, "over": 1.05, "sink": -0.36, "front": 1.0, "hind": 1.0, "paddle": 1.3, "reach": 0.1, "neck": -0.24, "head": -0.10, "jaw": 0.30, "wave": 0.6, "fury": 0.7, "lift": 0.8}),
		"gasp": on_land.merged({"straight": 0.86, "over": 1.58, "sink": -0.40, "front": 1.0, "hind": 1.0, "paddle": 0.4, "reach": 0.5, "neck": -0.34, "head": -0.24, "jaw": 0.55, "wave": 0.2, "lift": 0.8}),
		"yawn": on_land.merged({"straight": 0.8, "sink": 0.16, "spread": 0.30, "neck": -0.34, "head": -0.30, "jaw": 0.55}),
		"stranded": on_land.merged({"straight": 0.8, "sink": 0.18, "spread": 0.40, "neck": -0.10, "head": -0.06, "wave": 0.35, "tail_y": 0.3, "jaw": 0.12}),
		"hosed": on_land.merged({"straight": 0.9, "sink": 0.24, "spread": 0.46, "neck": 0.10, "head": 0.06}),
		"sleep": on_land.merged({"straight": 0.0, "sink": 0.20, "spread": 0.36, "neck": 0.02, "head": 0.02}),
		"doze": afloat.merged({"wave": 0.10, "straight": 0.75, "sink": 0.10, "neck": 0.10, "head": 0.04, "lift": 0.8, "reach": -0.7}, true),
	}
	set_meta("show", [["walk", 2.6, 1.5], ["swim", 2.2, 3.0], ["coil", 0.6, 0.0], ["snap", 0.35, 2.0], ["hang", 0.6, 0.0]])


## Finds the corners of every part of his body, to lay him down exactly.
func _setup() -> void:
	var mesh: MeshInstance3D = find_children("*", "MeshInstance3D", true, false)[0]
	var arr: Array = mesh.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var of: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := of.size() / v.size()
	var names := []
	for i in _skin.get_bind_count():
		var b := _skin.get_bind_bone(i)
		names.append(bones.get_bone_name(b) if b >= 0 else str(_skin.get_bind_name(i)))
	var most := {} # bone -> how far its corners are out
	for i in range(0, v.size(), 7):
		for k in per:
			if w[i * per + k] < 0.75:
				continue
			var b: String = names[of[i * per + k]]
			if b.begins_with("Tail") or b == "Gold":
				break
			if not most.has(b):
				most[b] = PackedFloat32Array()
				_low[b] = PackedVector3Array()
				for c in OUT.size():
					most[b].append(-99.0)
					_low[b].append(Vector3.ZERO)
			var at: Vector3 = v[i] - (_rest[b] as Vector3)
			for c in OUT.size():
				var out := at.dot(OUT[c])
				if out > most[b][c]:
					most[b][c] = out
					_low[b][c] = at
			break
	super()


## Turns the golden wheel to an angle; it swings a little past it.
func wheel(angle: float) -> void: _wheel = angle


func place(at: Vector3, yaw: float, pose := "") -> void:
	super(at, yaw, pose)
	_rope.clear()
	_raised = 0.0
	if _s.has("valve"):
		_s.valve.x = _wheel
		_s.valve.v = 0.0


func _move(dt: float) -> void:
	var wet := clampf(a.wet, 0.0, 1.0)
	var fast := Vector2(speed.x, speed.z).length()
	var fury: float = a.fury
	_phase = fmod(_phase + dt * TAU * (0.40 + minf(fast, 4.5) * 0.25 + fury * 1.15), TAU * 64.0)
	var w: float = a.wave * (0.50 + minf(fast, 3.2) * 0.20) + fury * 0.75
	var up := 0.0
	var side := 0.0
	var tip := 0.0
	for f in feet:
		var fore := f.leg.contains("F")
		f.group = 0 if f.leg.ends_with("FL") or f.leg.ends_with("BR") else 1
		f.free = clampf(a.front if fore else a.hind, 0.0, 1.0)
		f.hang = a.reach + a.paddle * sin(_t * (7.5 + feet.find(f) * 0.9) + feet.find(f) * 2.0) * 0.6 + sin(_phase + feet.find(f) * 1.6) * 0.10 * w * wet
		f.out = Vector3(signf(f.home.x) * a.spread, 0, a.spread * (0.5 if fore else -0.35))
		up += f.high
		side += f.high * signf(f.home.x)
		tip += f.high * signf(f.home.z)
	var gas := push.dot(Vector3(sin(_yaw_was), 0, cos(_yaw_was)))
	var lean: float = a.lean - clampf(gas * lerpf(0.010, 0.022, wet), -0.15, 0.15) - tip * 0.05
	var roll := go("roll", clampf(-spin * lerpf(0.02 * fast, 0.17, wet) - aside * 0.03 * (1.0 - wet), -0.34, 0.34), dt)
	var afloat := (sin(_t * 1.9) * 0.040 + sin(_t * 1.13 + 1.0) * 0.030) * wet # he bobs up and down
	var rolled: float = a.tilt - a.over * lay + roll + side * 0.10 + (sin(_phase * 0.5) * 0.05 + sin(_t * 1.3) * 0.02) * wet + sin(_t * 9.0) * 0.12 * fury
	_turn("Root", Basis(Vector3.UP, sin(_phase + 0.2) * 0.055 * w) * Basis(Vector3.BACK, rolled) * Basis(Vector3.RIGHT, lean), Vector3(0, -a.sink - a.dip * 0.10 + up * bob + life(0.0) * 0.010 + afloat, 0))
	# the wave from the chest forward: the head leads into the curve and stays steadier than the tail
	var into := clampf(spin * 0.16, -0.30, 0.30) * wet - clampf(spin * 0.08, -0.2, 0.2) * (1.0 - wet)
	_turn("Chest", Basis(Vector3.UP, a.chest_y + sin(_phase + 0.8) * 0.080 * w + into * 0.7) * Basis(Vector3.RIGHT, a.chest + a.nod * 0.08 + life(1.0) * 0.012) * Basis(Vector3.BACK, -side * 0.06))
	var l := look(dt, "Neck", 0.7, 0.3)
	_turn("Neck", Basis(Vector3.UP, a.neck_y + l.x * 0.45 - sin(_phase + 0.4) * 0.075 * w + into) * Basis(Vector3.RIGHT, a.neck + l.y * 0.4 + a.nod * 0.16))
	_turn("Head", Basis(Vector3.UP, l.x * 0.40 - sin(_phase) * 0.055 * w + into * 0.8 + sin(_t * 13.0) * 0.10 * fury) * Basis(Vector3.RIGHT, a.head + l.y * 0.5 + a.nod * 0.14))
	_turn("Jaw", Basis(Vector3.RIGHT, clampf(a.jaw + a.hop * 0.3 + maxf(life(6.0, 0.5) - 0.6, 0.0) * 0.12 + absf(sin(_t * 8.0)) * 0.16 * fury, -0.02, 0.58)))
	_turn("Gold", Basis(Vector3.UP, go("valve", _wheel, dt)) * Basis(Vector3.BACK, a.hop * 0.25))
	if a.firm < 0.05:
		walk(dt, stride, step_time, step_high)
	else: # first the trunk finds its height, then the legs that hang are looked at too
		_settle(["Root", "Chest", "Neck", "Head", "Jaw"])
		walk(dt, stride, step_time, step_high)
		if a.front > 0.05:
			_settle(["LegFL", "LegFR", "FootFL", "FootFR", "LegBL", "LegBR", "FootBL", "FootBR"], false)
	_tail(dt, w, wet, rolled)


func _floor(p: Vector3) -> float: return float(ground.call(p.x, p.z)) if ground.is_valid() else _was.y


## Lifts him until nothing of these parts is in the ground; whoever lies is also let down to it.
func _settle(parts: Array, down := true) -> void:
	var least := 99.0
	for b: String in parts:
		if _low.has(b):
			for off: Vector3 in _low[b]:
				var p := at_bone(b, off)
				least = minf(least, p.y - _floor(p) - 0.07)
	var by := 0.0
	if least < 0.0:
		by = -least * clampf(a.firm, 0.0, 1.0)
	elif down and least < 2.0:
		by = -least * clampf(a.lies, 0.0, 1.0)
	var i: int = _i.Root
	bones.set_bone_pose_position(i, bones.get_bone_pose_position(i) + Vector3(0, by / size, 0))


## The tail is a rope of five parts, seen from above: each is drawn along by the one before it, and the
## wave runs through it. Up and down it follows its own height, never into the ground.
func _tail(dt: float, w: float, wet: float, rolled: float) -> void:
	var p := at_bone("Tail1")
	var root := Vector2(p.x, p.z)
	var back := -Vector2(sin(_yaw_was), cos(_yaw_was))
	if _rope.is_empty() or _rope[0].distance_to(root) > 2.5:
		_rope = [root]
		for i in 5:
			_rope.append(_rope[i] + back * float(PARTS[i]) * size)
			_bend[i] = 0.0
	_rope[0] = root
	var before := back
	var soft := 1.0 - exp(-lerpf(4.0, 1.1, wet) * dt)
	for i in 5:
		var d := _rope[i + 1] - _rope[i]
		var bent := clampf(before.angle_to(d) * (1.0 - soft) if d.length() > 0.01 else 0.0, -RIGHT, LEFT) # to his left is positive
		var way := before.rotated(bent)
		if keep.is_valid():
			var to: Vector2 = _rope[i] + way * float(PARTS[i]) * size
			var may: Vector2 = keep.call(to)
			if may.distance_squared_to(to) > 0.0001:
				bent = clampf(before.angle_to(may - _rope[i]), -RIGHT * 1.5, LEFT * 1.5)
				way = before.rotated(bent)
		_rope[i + 1] = _rope[i] + way * float(PARTS[i]) * size
		_bend[i] = lerpf(_bend[i], bent, 1.0 - exp(-24.0 * dt))
		before = way
	_ends.resize(5)
	var turn := 0.0 # from straight back to his left, all bends so far
	for i in 5:
		turn += _bend[i] - sin(_phase - 0.45 - i * 0.66) * (0.095 + 0.050 * i) * w - a.tail_y * 0.2
		var to_left: float = turn + REST[i] * (1.0 - clampf(a.straight, 0.0, 1.1))
		var flat := Vector3(sin(to_left), 0, -cos(to_left)) # in the axes of the model
		var slope: float = DIPS[i] + a.lift * LIFTS[i] - a.dip * 0.04 * i + sin(_t * 10.0 - i * 0.8) * 0.07 * fury_()
		var lean_: float = rolled * [0.75, 0.50, 0.30, 0.15, 0.05][i]
		var long: float = PARTS[i] * size
		var end := p + Basis(Vector3.UP, _yaw_was) * (flat * cos(slope) + Vector3(0, sin(slope), 0)) * long
		var least: float = _floor(end) + lerpf(UNDER[i], WIDE[i], clampf(absf(sin(lean_)), 0.0, 1.0)) * size
		if end.y < least and wet < 0.95:
			slope = maxf(slope, asin(clampf((least - p.y) / long, -1.0, 0.8)))
			end = p + Basis(Vector3.UP, _yaw_was) * (flat * cos(slope) + Vector3(0, sin(slope), 0)) * long
		var dir := flat * cos(slope) + Vector3(0, sin(slope), 0)
		_world("Tail%d" % (i + 1), Basis(dir, -lean_) * Basis(flat.cross(Vector3.UP).normalized(), slope - float(DIPS[i])) * Basis(Vector3.UP, REST[i] - to_left), Vector3.INF)
		p = end
		_ends[i] = p


func fury_() -> float: return a.fury


## Points along his body for the water: from the nose to the tip of the tail, x, z and half width.
func outline() -> PackedVector3Array:
	var out := PackedVector3Array()
	for q: Array in [["Head", Vector3(0, 0, 1.55), 0.36], ["Head", Vector3(0, 0, 0.1), 0.66], ["Chest", Vector3(0, 0, -0.3), 1.12], ["Root", Vector3(0, 0, -0.5), 1.05]]:
		var p := at_bone(q[0], q[1])
		out.append(Vector3(p.x, p.z, q[2] * size))
	for q: Array in [[0, 0.58], [2, 0.38], [4, 0.14]]:
		var p := _ends[q[0]] if _ends.size() == 5 else global_position
		out.append(Vector3(p.x, p.z, q[1] * size))
	return out
