class_name Valvejaw
extends Boss
## The boss of Floodworks, a crocodile with copper pipes and a golden valve wheel on his back. He swims
## to and fro through a lock. When he is wholly inside, two arches of light close in on him: then both
## have to pull their levers at the same time, and the doors fall. The levers become pumps that only
## work in turns. When the lock is full its glass bursts, and the wave throws him on land. There he lies
## on his side, and both turn the golden wheel in turns.
## From the pools he bites over the edge at whoever stands at a lever, as far as the white line.

const SIZE := 1.1
const DRAFT := 1.08 ## how deep he lies in the water
const LOW := ValveLock.WATER - DRAFT
const HOME := Vector3(ValveLock.MID, LOW, -5.4)
const NOSE := 3.3 ## from his middle to the tip of his nose
const TAIL := 5.45 ## and to the tip of his tail
const INNER := [112.35, 123.65] ## the lock between its doors
const LANE := [-6.2, -4.7] ## west he swims further back than east
const LEVERS := [110.4, 125.6]
const LEVER_Z := -1.1
const GRIP := 0.95 ## the hands at the wheel are so far from its middle
const GRIP_Z := 2.45
const SHORE := 1.2 ## where he lies on land
const LURK := [Vector2(108.55, -5.9), Vector2(127.45, -5.9)] ## from here he bites
const BITE := 2.6 ## how far
const WEST := -PI * 0.5
const EAST := PI * 0.5
const PACE := [2.6, 3.0, 3.4]
const OPEN := [2.5, 1.7, 1.2] ## so long the arches of light need to close in
const TOGETHER := 1.1 ## both levers within this time
const LATE := 0.25 ## a pull may come so much too late
const DROP := 0.34 ## seconds a door falls
const STROKES := [6, 8, 10]
const SLAPS := [[], [3], [3, 6]] ## after these strokes his tail or a jet of water hits a lever
const BEAT := 0.35 ## a stroke or a quarter turn takes so long; only then it is the other one's turn
const TWICE := 0.20 ## whoever taps twice by mistake is forgiven
const PATIENT := 0.6 ## a hand that has pressed less than this ago is hammering
const LEAK := 2.7 ## without a stroke for so long, the water sinks
const TURNS := [2, 4, 6]
const LYING := [9.0, 11.0, 13.0]
const WARN := [1.3, 1.2, 1.1]
const RED := 1.07 ## the red lies over the kerb, the white line and the stripes, or it would flicker
const HAND := ["swim", "lurk", "snap"] ## in these modes a lever lets its door fall
const WET := [Color(0.92, 1.0, 1.0), Color(0.45, 0.85, 0.98), Color(0.16, 0.60, 0.88)]

var lock: ValveLock
var _bite: Warn
var _splash: Warn
var _field: Warn
var _arrows := {} ## who -> node
var _pips: Array = [] ## over the wheel: [dark, burning] for every quarter turn
var _pip_row := []
var _high := ValveLock.WATER ## the water in the lock on this phone
var _wild := 0.0
var _down := [0.0, 0.0] ## how far the doors are down
var _glass := 0.0 ## how far the front of the lock has come up
var _drip := 0.0
var _swum := 0.0
var _rang := false
var _dry: Tween ## the falls stop
var _washed := {} ## who is carried off by the wave
var _behind: CollisionShape3D

# host: the way he swims
var _line := PackedVector2Array()
var _heads := PackedFloat32Array()
var _far := PackedFloat32Array()
var _s := 0.0
var _pace := 0.0
var _doing := ""
var _stop_at := -1.0 ## where on the way he stops to sniff
var _chance := true ## once on every way through the lock he can be caught
var _leave := -1.0
var _feint := 0
var _pass := 0
var _landed := [true, true]
var _struck := false
var _soon := [] ## a pull that came a moment too early: which lever, and whose
var _taps := {"orange": [-9.0, -9.0], "coral": [-9.0, -9.0]} ## when each hand has pressed last, and the time before
var _slapped := 0 ## after this stroke he has hit a lever already
var _sunk := -9.0 ## when a stroke was lost because nobody pumped


static func first() -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "hero": "", "why": "", "dir": -1, "at": 0, "leg": "", "pull": [-9.0, -9.0], "stop": [0, 0], "in": -9.0, "out": -9.0,
		"k": 0, "n": 6, "next": "orange", "lead": "orange", "moved": 0.0, "clunk": [-1, -9.0], "slap": -1, "slap_at": -9.0, "q": 0, "need": 2}


func _init() -> void:
	super()
	title = "Valvejaw"


func _make() -> BossRig:
	var r := ValvejawRig.new()
	r.size = SIZE
	r.keep = _in_water
	r.ground = _ground
	return r


## Balls that go with his bones, so nobody walks into him: [bone, radius, place].
const BALLS := [["Root", 1.10, Vector3(0, 0.1, -0.1)], ["Chest", 1.10, Vector3(0, 0.1, 0.1)], ["Neck", 0.80, Vector3(0, 0, 0.1)], ["Gold", 0.46, Vector3.ZERO],
	["Head", 0.62, Vector3(0, 0.1, 0.35)], ["Head", 0.46, Vector3(0, 0.12, 1.05)], ["Head", 0.40, Vector3(0, 0.12, 1.40)], ["Jaw", 0.48, Vector3(0, -0.15, 0.7)], ["Jaw", 0.40, Vector3(0, -0.10, 1.35)],
	["Tail1", 0.78, Vector3(0, -0.3, -0.2)], ["Tail2", 0.58, Vector3.ZERO], ["Tail2", 0.46, Vector3(0, 0.42, 0)], ["Tail3", 0.46, Vector3.ZERO], ["Tail3", 0.40, Vector3(0, 0.36, 0)],
	["Tail4", 0.42, Vector3.ZERO], ["Tail5", 0.34, Vector3.ZERO], ["Tail5", 0.30, Vector3(0.20, -0.08, 0.55)], ["Tail5", 0.26, Vector3(0.36, -0.15, 0.95)],
	["LegFL", 0.36, Vector3(0, -0.35, 0)], ["LegFR", 0.36, Vector3(0, -0.35, 0)], ["LegBL", 0.36, Vector3(0, -0.35, 0)], ["LegBR", 0.36, Vector3(0, -0.35, 0)],
	["FootFL", 0.42, Vector3(0.10, -0.19, 0.22)], ["FootFR", 0.42, Vector3(-0.07, -0.19, 0.22)], ["FootBL", 0.38, Vector3(0.10, -0.16, 0)], ["FootBR", 0.38, Vector3(-0.06, -0.16, 0)]]


## In the water nobody can touch him, on land he lies on his side.
func _build_bulk() -> void:
	for q: Array in BALLS:
		_bump_bone(q[0], q[1], q[2])
		_bulk.get_child(-1).set_meta("tail", (q[0] as String).begins_with("Tail"))
	var b := BoxShape3D.new() # behind him, between his legs and the canal, nobody would be seen
	b.size = Vector3(1.9, 3.0, 9.2)
	_behind = _bump(b, Vector3.ZERO)
	_behind.set_meta("tail", false)
	_behind.set_meta("only", ["ashore", "hit", "home", "back"])


## Only while he lies still: a head or a tail that swings would fling whoever stands there.
func _firm(tail: bool) -> bool:
	match state.mode:
		"snap":
			return _t > 0.45 and _t < 1.3
		"flood":
			return false
		"ashore": # the last of the wave keeps everybody away until he lies still
			return _t > (1.2 if tail else 0.95)
		"back":
			return _t < 0.2
		"home":
			return _t < 2.9
	return true


func lever(i: int) -> Part: return level.parts["vj%d" % i]
func grip(i: int) -> Part: return level.parts["vw%d" % i]
## Whose lever stands at this door, and at which door this explorer stands.
func whose(i: int) -> String: return lever(i).state.only
func mine(who: String) -> int: return 0 if whose(0) == who else 1


## The wave takes along whoever stands on the field, on the phone of that explorer: nobody gets under him.
func _physics_process(delta: float) -> void:
	super(delta)
	_behind.position = Vector3(-1.55 * (rig as ValvejawRig).lay, 1.5, -1.1)
	for n: CollisionShape3D in _bulk.get_children():
		n.disabled = n.disabled or not _firm(n.get_meta("tail"))
	if not (state.mode == "flood" and _t >= 0.92 or state.mode == "ashore" and _t < 0.9):
		_washed.clear()
		return
	for who: String in level.players:
		var p: Player = level.players[who]
		if not p.local:
			continue
		var at := p.global_position
		if not _washed.has(who) and absf(at.x - ValveLock.MID) < 5.9 and at.z < 3.6:
			_washed[who] = true
			p.velocity.y = 4.0
		if _washed.has(who) and at.z < 4.6:
			p.velocity.z = 10.0


func helpless() -> bool: return state.mode == "ashore" and _t > 0.5
func drowsy() -> bool: return state.mode == "home" and _t > 1.9
func strokes() -> int: return strokes_of(round_(), int(state.fails))
func lying() -> float: return LYING[round_()] * ease_()
func quarters() -> int: return maxi(TURNS[round_()] - 2 * (int(state.fails) / 3), 2)
## After every third wrong try there is one blow less at the pumps, and two strokes less. A friend who only
## holds on pumps once, and once more whenever a blow has opened the hand: that must never be half of them.
static func slaps_of(r: int, fails: int) -> Array: return SLAPS[r].slice(0, maxi(SLAPS[r].size() - fails / 3, 0))
static func strokes_of(r: int, fails: int) -> int: return maxi(STROKES[r] - 2 * (fails / 3), 2 * slaps_of(r, fails).size() + 4)
## After so long at the pumps he forces the doors: time enough for everybody who takes turns.
func strong() -> float: return (10.0 + 2.2 * float(state.n)) * ease_()
## How long a door stays down that nobody helps. Whoever has failed gets a little more time.
func together() -> float: return TOGETHER + 0.15 * mini(int(state.fails), 3)
## Who has to pump or turn after so many strokes.
func turn_of(count: int) -> String: return state.lead if count % 2 == 0 else level.other(state.lead)
## May this explorer pump or turn now? The other one's stroke has to be over.
func due(who: String) -> bool: return state.next == who and level.clock >= float(state.moved) + BEAT
## Is he wholly inside now? With more: some time later still counts.
func inside(more := 0.0) -> bool: return state.mode in HAND and level.clock >= float(state["in"]) and level.clock <= float(state.out) + more
func grip_x() -> float: return rig.gold_at().x if state.mode in ["ashore", "hit"] else ValveLock.MID


## How high he has to be here: the ground, or the wall with the lamps in front of the lock.
func _ground(x: float, z: float) -> float:
	if z > ValveLock.EDGE - 0.1 and z < -1.35 and absf(x - ValveLock.MID) < 5.7:
		return ValveLock.SILL
	return level.terrain.height(x, z)


## For the tail: a place in the water that is close to this one. On land it may lie anywhere.
func _in_water(p: Vector2) -> Vector2:
	if state.mode in ["ashore", "hit"] or spot.z > -4.0 and state.mode in ["flood", "back", "home"]:
		return p
	var narrow: bool = p.x > ValveLock.DOORS[0] - 0.9 and p.x < ValveLock.DOORS[1] + 0.9
	var back := ValveLock.LOCK_Z + 1.15 if narrow else ValveLock.POOL_Z + 1.6
	return Vector2(clampf(p.x, ValveLock.WEST + 0.5, ValveLock.EAST - 0.5), clampf(p.y, back, ValveLock.EDGE - 1.0))


# --- Host: the way he swims --------------------------------------------------------------------------

## A smooth way from where he is through these places: [x, z, heading].
func _plot(stops: Array) -> void:
	stops.push_front([spot.x, spot.z, _to_yaw])
	_line.clear()
	_heads.clear()
	_far.clear()
	for k in stops.size() - 1:
		var p := Vector2(stops[k][0], stops[k][1])
		var q := Vector2(stops[k + 1][0], stops[k + 1][1])
		var m := p.distance_to(q) * 1.15
		var u := Vector2(sin(stops[k][2]), cos(stops[k][2])) * m
		var v := Vector2(sin(stops[k + 1][2]), cos(stops[k + 1][2])) * m
		for i in range(0 if k == 0 else 1, 25):
			var t := i / 24.0
			var at := p * (2.0 * t * t * t - 3.0 * t * t + 1.0) + u * (t * t * t - 2.0 * t * t + t) + q * (3.0 * t * t - 2.0 * t * t * t) + v * (t * t * t - t * t)
			var way := p * (6.0 * t * t - 6.0 * t) + u * (3.0 * t * t - 4.0 * t + 1.0) + q * (6.0 * t - 6.0 * t * t) + v * (3.0 * t * t - 2.0 * t)
			_far.append(0.0 if _line.is_empty() else _far[-1] + _line[-1].distance_to(at))
			_line.append(at)
			_heads.append(atan2(way.x, way.y) if way.length() > 0.01 else float(stops[k][2]))
	_s = 0.0


## Swims on. want: metres a second, below 0 backwards. True at the end of the way.
func _glide(want: float, gas: float, delta: float) -> bool:
	if _far.is_empty():
		return true
	_pace = move_toward(_pace, want, gas * delta)
	_s = clampf(_s + _pace * delta, 0.0, _far[-1])
	var i := clampi(_far.bsearch(_s), 1, _far.size() - 1)
	var u := clampf((_s - _far[i - 1]) / maxf(_far[i] - _far[i - 1], 0.0001), 0.0, 1.0)
	var at := _line[i - 1].lerp(_line[i], u)
	spot.x = at.x
	spot.z = at.y
	spot.y = move_toward(spot.y, LOW, 2.0 * delta)
	_to_yaw += angle_difference(_to_yaw, lerp_angle(_heads[i - 1], _heads[i], u))
	return _s >= _far[-1] - 0.01


## How long the way is until he is at this x on his lane.
func _until(x: float, from := 0.0) -> float:
	for i in range(1, _line.size()):
		if _far[i] > from and (_line[i - 1].x - x) * (_line[i].x - x) <= 0.0 and absf(sin(_heads[i])) > 0.9:
			return _far[i]
	return _far[-1]


## Through the lock into the other pool.
func _cross(from: int) -> void:
	var stops := []
	if from == 0:
		if absf(angle_difference(_to_yaw, 0.0)) > 0.8: # he still heads west: turn in a curve to his left
			stops.append([107.9, -6.0, 0.0])
		stops.append_array([[110.4, -4.8, EAST], [114.0, LANE[1], EAST], [122.0, LANE[1], EAST], [127.0, -4.9, EAST]])
	else:
		if absf(angle_difference(_to_yaw, 0.0)) > 0.8:
			stops.append_array([[129.0, -6.4, PI], [127.4, -7.6, WEST]])
		else:
			stops.append([125.9, -6.0, WEST])
		stops.append_array([[122.0, LANE[0], WEST], [114.0, LANE[0], WEST], [109.8, -6.9, WEST]])
	_plot(stops)
	var dir := 1 if from == 0 else -1
	_doing = "cross"
	_leave = -1.0
	_chance = true
	_stop_at = _until(ValveLock.MID + (TAIL - NOSE) * 0.5 * dir)
	_pass += 1
	_feint = 1 if round_() == 2 and _pass % 2 == 1 and state.fails < 3 else 0
	level.set_state(id, {"dir": dir, "in": -9.0, "out": -9.0, "leg": "out" if _under(from) != "" else "", "why": ""}) # the levers rest as long as his tail is still in the door


## To the edge of a pool, where he can bite at whoever stands at the lever. Until he sets off again no lever can
## be pulled, for nothing can be caught there. out: he comes from the lock.
func _to_bite(side: int, out := false) -> void:
	var to: Vector2 = LURK[side]
	if side == 0:
		_plot(([[113.5, -5.9, WEST], [111.0, -6.4, WEST]] if out else []) + [[to.x, to.y, 0.0]])
	else:
		_plot(([[126.6, -5.0, EAST]] if out else []) + [[129.6, -6.4, PI], [128.6, -7.4, WEST], [to.x, to.y, 0.0]])
	_doing = "bite"
	level.set_state(id, {"at": side, "in": -9.0, "out": -9.0, "leg": "out", "why": ""})


func _someone_at(side: int) -> bool:
	for who: String in level.players:
		var at := place_of(who)
		if not level.players[who].down and Vector2(at.x - LEVERS[side], at.z - ValveLock.EDGE).length() < BITE:
			return true
	return false


## Which part of him is under this door: "head", "tail" or "" for none.
func _under(i: int) -> String:
	var x: float = ValveLock.DOORS[i]
	var row := (rig as ValvejawRig).outline()
	for k in row.size():
		if absf(row[k].x - x) < 0.35 or k > 0 and (row[k - 1].x - x) * (row[k].x - x) < 0.0:
			return "head" if k < 3 else "tail"
	return ""


## His nose and the tip of his tail along the canal, the smaller one first.
func _ends() -> Vector2:
	var f := sin(_to_yaw)
	var a := spot.x + f * NOSE
	var b := spot.x - f * TAIL
	return Vector2(minf(a, b), maxf(a, b))


func _swim(delta: float) -> void:
	if _doing == "bite":
		if _glide(minf(2.3, 0.35 + (_far[-1] - _s) * 1.6), 3.4, delta):
			_enter("lurk")
		return
	if state.leg == "out" and _chance and _under(0 if state.dir > 0 else 1) == "":
		level.set_state(id, {"leg": ""})
	var cruise: float = PACE[round_()]
	var straight := absf(sin(_to_yaw)) > 0.93
	var want := cruise if straight else 2.0
	if _feint > 0:
		var turn_back := _until(ValveLock.DOORS[0 if state.dir > 0 else 1] + (2.5 - NOSE) * float(state.dir))
		match _feint:
			1: # only his head comes in
				_glide(clampf((turn_back - _s) * 2.2, 0.0, want), 4.0, delta)
				if turn_back - _s < 0.12:
					_feint = 2
					_leave = level.clock + 0.75
					level.set_state(id, {"leg": "grin"})
			2:
				_glide(0.0, 6.0, delta)
				if level.clock > _leave:
					_feint = 3
					level.set_state(id, {"leg": "back"})
			3:
				_glide(-2.6, 5.0, delta)
				if _s < maxf(turn_back - 3.4, 0.05):
					_feint = 0
					level.set_state(id, {"leg": ""})
		return
	var e := _ends()
	var in_ := e.x > INNER[0] and e.y < INNER[1]
	if in_ and _chance:
		_chance = false
		var open: float = OPEN[round_()] * ease_()
		_leave = level.clock + open + LATE + 0.15 - 0.92
		level.set_state(id, {"in": level.clock, "out": level.clock + open})
		if state.stop[0] == 0 and state.stop[1] == 0 and level.clock - minf(state.pull[0], state.pull[1]) <= together(): # both were a moment quicker than the light, and he is between the doors
			_lock_in(state.pull, state.stop, whose(0 if state.pull[0] <= state.pull[1] else 1))
			return
	if _s < _stop_at - 0.05:
		want = clampf(sqrt(5.0 * maxf(_stop_at - _s, 0.0)), 0.25, want)
	elif level.clock < _leave:
		want = 0.0
	if _glide(want, 3.0 if _s >= _stop_at - 0.05 else 6.0, delta):
		var side := 1 if state.dir > 0 else 0
		if _someone_at(side):
			_to_bite(side)
		else:
			_cross(side)


## What the falling doors do to him. The door that falls on his back jumps up again, and so does one
## that nobody helps.
func _watch_doors() -> void:
	var first_ := 0 if state.dir > 0 else 1 # the door through which he comes in
	for i in 2:
		var since: float = level.clock - float(state.pull[i])
		if since > 5.0:
			continue
		var x: float = ValveLock.DOORS[i]
		if since >= DROP * 0.8 and not _landed[i]:
			_landed[i] = true
			var part := _under(i)
			if part != "":
				var stop: Array = state.stop.duplicate()
				stop[i] = 1
				if i == first_ and part == "head" and (spot.x + sin(_to_yaw) * NOSE - x) * float(state.dir) < 0.6: # just the tip of his nose
					part = "early"
				_startle(part if i == first_ and state.leg != "out" else "left", {"stop": stop}) # he may have turned round while it fell
				return
		if _landed[i] and state.stop[i] == 0 and since < together(): # he runs into it
			var nose := spot.x + sin(_to_yaw) * NOSE
			if absf(sin(_to_yaw)) > 0.7 and absf(_pace) > 0.2 and (x - nose) * sin(_to_yaw) * _pace > 0.0 and absf(x - nose) < 0.55:
				_startle("early" if i == first_ else "one", {})
				return
		if since >= together() and lever(i).state.by != "":
			level.set_state("vj%d" % i, {"by": ""}) # the door is stronger than the hand
		if since >= together() and since < together() + 0.1 and inside(LATE) and level.clock - float(state.pull[1 - i]) > together():
			_startle("one" if float(state.pull[i]) >= float(state["in"]) - LATE else "soon", {})
			return


## A wrong try. why: "head" or "tail" was under the first door, "left": he was on his way out, "early": the
## door was shut before he came, "one": nobody helped, "soon": the lever was pulled before the light, "sunk" and "strong": too slow at the pumps.
func _startle(why: String, more: Dictionary) -> void:
	more = more.merged({"why": why, "fails": int(state.fails) + 1, "in": -9.0, "out": -9.0, "leg": "" if why in ["early", "head"] else "out"}) # on this way through he can't be caught any more, so the levers rest until he is out
	_pace = 0.0
	_leave = -1.0
	_feint = 0
	if not why in ["early", "head"] and state.leg != "out": # now he is wary and does not stop to sniff
		_chance = false
		_stop_at = -1.0
	_open_hands()
	_enter("bump", more)


func _open_hands() -> void:
	for id_: String in ["vj0", "vj1", "vw0", "vw1"]:
		if level.parts[id_].state.by != "":
			level.set_state(id_, {"by": ""})


# --- Host: the rules -----------------------------------------------------------------------------------

func wake() -> void:
	_pass = 0
	_feint = 0
	_pace = 0.0
	_doing = ""
	_far.clear()
	_landed = [true, true]
	super()


func steps(delta: float) -> void:
	match state.mode:
		"enter":
			spot.y = LOW
			if _time > 3.3:
				_enter("swim")
				_to_bite(0, true)
		"swim":
			_swim(delta)
			if state.mode == "swim":
				_watch_doors()
		"lurk":
			var side: int = state.at
			spot = spot.move_toward(Vector3(LURK[side].x, LOW - (0.0 if _time < WARN[round_()] * ease_() - 0.35 else 0.22), LURK[side].y - (0.0 if _time < WARN[round_()] * ease_() - 0.35 else 0.35)), 1.4 * delta)
			_watch_doors()
			if state.mode == "lurk" and _time > WARN[round_()] * ease_():
				_struck = false
				_enter("snap")
		"snap":
			_snap(delta)
			_watch_doors()
		"bump":
			if _time < 0.35:
				_glide(-1.5, 9.0, delta)
			else:
				_glide(0.0, 5.0, delta)
			if _time > (1.9 if state.why in ["sunk", "strong"] else 1.5):
				_pace = 0.0
				_enter("swim")
		"shut":
			_shut(delta)
		"flood":
			_flood(delta)
		"ashore":
			spot = Vector3(spot.x, 1.0, SHORE)
			_early_pull()
			if state.mode == "ashore" and _time > lying():
				_open_hands()
				_enter("back", {"fails": int(state.fails) + 1, "why": "late"})
		"hit":
			if _time > 1.7:
				if state.hp <= 0:
					_enter("home")
				else:
					_colours()
					_enter("back", {"why": ""})
		"back":
			_hop_in(_time - 0.55)
			if _time > 1.75:
				_enter("swim")
				_to_bite(0 if state.dir < 0 else 1, true)
		"home":
			_hop_in(_time - 3.0)
			if _time > 4.6:
				_enter("asleep")


func _enter(mode: String, more := {}) -> void:
	_struck = false
	_soon = []
	super(mode, more)


## Shoots up over the edge, hangs there with his chest for a moment, and slides back.
func _snap(delta: float) -> void:
	var a := Vector3(LURK[state.at].x, LOW - 0.22, LURK[state.at].y - 0.35)
	var b := Vector3(a.x, 0.14, -3.05)
	if _time < 0.28:
		var u := _time / 0.28
		spot = a.lerp(b, 1.0 - (1.0 - u) * (1.0 - u))
		spot.y += sin(u * PI) * 0.35
	elif _time < 1.25:
		spot = b
	else:
		var u := smoothstep(0.0, 1.0, minf((_time - 1.25) / 0.65, 1.0))
		spot = b.lerp(Vector3(a.x, LOW, -6.3), u)
	if _time > 0.17 and not _struck:
		_struck = true
		for who: String in ["orange", "coral"]:
			if strikes(_bite, who):
				level.hurt(who, Vector3(a.x, 1.0, -3.0))
	if _time > 1.95:
		_enter("swim")
		_pace = 0.0
		_cross(state.at)


## A lever was pulled: its door falls.
func pulled(i: int, who: String) -> void:
	if state.mode == "shut":
		_stroke(i, who)
		return
	if not state.mode in HAND or level.clock - float(state.pull[i]) < together() + 0.35: # its door is still on the way down and up again
		return
	var pull: Array = state.pull.duplicate()
	var stop: Array = state.stop.duplicate()
	pull[i] = level.clock
	stop[i] = 0
	_landed[i] = false
	if level.clock - float(state.pull[1 - i]) <= together() and state.stop[1 - i] == 0 and inside(LATE):
		_lock_in(pull, stop, whose(1 - i))
	else:
		level.set_state(id, {"pull": pull, "stop": stop})


## Both doors are down, and he is between them. one: who pulled first, and so begins to pump.
func _lock_in(pull: Array, stop: Array, one: String) -> void:
	_pace = 0.0
	_slapped = 0
	_sunk = -9.0
	_taps = {"orange": [-9.0, -9.0], "coral": [-9.0, -9.0]} # the pull that has caught him does not count
	_enter("shut", {"pull": pull, "stop": stop, "k": 0, "n": strokes(), "next": one, "lead": one, "moved": level.clock + 0.45, "slap": -1, "slap_at": -9.0, "clunk": [-1, -9.0]})
	_open_hands()


func _stroke(i: int, who: String) -> void:
	if not _in_turn(i, who, "k"):
		return
	var k: int = state.k + 1
	var more := {"k": k, "next": turn_of(k), "moved": level.clock}
	if k >= int(state.n):
		_enter("flood", more)
		_open_hands()
		return
	if k in slaps_of(round_(), int(state.fails)) and k > _slapped and state.slap < 0: # one blow at a time
		_slapped = k
		more.merge({"slap": i, "slap_at": level.clock + 1.25 * ease_()})
	level.set_state(id, more)


## Is it this explorer's turn? Whoever pulls twice in a row undoes the last stroke, so hammering the button
## leads nowhere. A single pull that comes before the other one's stroke is over counts as soon as it is, one
## of a hand that hammers does not. One that comes a moment too late, when the water has just sunk, does nothing.
func _in_turn(i: int, who: String, count: String) -> bool:
	if due(who):
		return true
	if state.next == who:
		if level.clock - float(_taps[who][1]) > PATIENT and (int(state[count]) == 0 or level.clock - float(state.moved) > 0.15): # pressing at the same moment is not taking turns
			_soon = [i, who]
		return false
	if level.clock - minf(float(state.moved), level.clock) < TWICE or level.clock - _sunk < 0.6 or level.clock - float(state.clunk[1]) < 0.3:
		return false
	var more := {"clunk": [i, level.clock]}
	if int(state[count]) > 0:
		more.merge({count: int(state[count]) - 1, "next": turn_of(int(state[count]) - 1), "moved": level.clock})
		_soon = [] # it is somebody else's turn now
	level.set_state(id, more)
	return false


## A hand has pressed a lever or the wheel.
func tap(who: String) -> void: _taps[who] = [level.clock, _taps[who][0]]


func _early_pull() -> void:
	if _soon.is_empty() or not due(_soon[1]):
		return
	var i: int = _soon[0]
	var who: String = _soon[1]
	_soon = []
	if state.mode == "shut":
		_stroke(i, who)
	else:
		turned(who)


## Locked in: the pumps lift the water and him with it.
func _shut(delta: float) -> void:
	_early_pull()
	if state.mode != "shut":
		return
	var mid := ValveLock.MID + (TAIL - NOSE) * 0.5 * float(state.dir)
	spot.x = move_toward(spot.x, mid, 1.4 * delta)
	spot.z = move_toward(spot.z, -4.95, 0.6 * delta)
	_to_yaw += angle_difference(_to_yaw, (EAST if state.dir > 0 else WEST) + sin(_time * 3.1) * 0.07) * minf(5.0 * delta, 1.0)
	var to := lerpf(ValveLock.WATER, ValveLock.FULL, float(state.k) / float(state.n)) - DRAFT
	spot.y = lerpf(spot.y, to, 1.0 - exp(-5.0 * delta))
	if state.slap >= 0 and level.clock >= float(state.slap_at):
		for who: String in ["orange", "coral"]:
			if strikes(_splash, who):
				level.hurt(who, Vector3(LEVERS[state.slap], 1.0, LEVER_Z - 1.0))
		level.set_state(id, {"slap": -1})
	var idle: float = level.clock - float(state.moved)
	var free := ""
	if idle > LEAK * ease_():
		if state.k > 0: # the last stroke is lost
			_sunk = level.clock
			level.set_state(id, {"k": int(state.k) - 1, "next": turn_of(int(state.k) - 1), "moved": level.clock - LEAK * ease_() + 0.75})
		elif idle > LEAK * ease_() + 1.4: # nothing left: the doors spring open
			free = "sunk"
	if _time > strong():
		free = "strong"
	if free != "":
		_plot([[127.0 if state.dir > 0 else 109.8, -4.9 if state.dir > 0 else -6.9, EAST if state.dir > 0 else WEST]])
		_doing = "cross"
		_startle(free, {"pull": [-9.0, -9.0], "slap": -1})


## The glass bursts, and the wave carries him on land.
func _flood(delta: float) -> void:
	if _time < 0.9:
		spot.y = lerpf(spot.y, ValveLock.FULL - DRAFT + 0.15, 1.0 - exp(-5.0 * delta))
		return
	var u := clampf((_time - 0.9) / 0.80, 0.0, 1.0)
	var a := Vector3(spot.x, ValveLock.FULL - DRAFT + 0.15, -4.95)
	spot.z = lerpf(a.z, SHORE, u)
	spot.y = lerpf(a.y, 1.0, u) + 4.0 * 1.55 * u * (1.0 - u)
	_to_yaw = EAST if state.dir > 0 else WEST
	if _time > 0.95 and not _struck:
		_struck = true
		for who: String in ["orange", "coral"]:
			if strikes(_field, who):
				level.hurt(who, Vector3(level.players[who].global_position.x, 1.0, -2.0))
	if u >= 1.0:
		_enter("ashore", {"q": 0, "need": quarters(), "next": state.lead, "moved": level.clock + 0.2, "clunk": [-1, -9.0]})


## A hand turns the wheel by a quarter.
func turned(who: String) -> void:
	if state.mode != "ashore" or not _in_turn(mine(who), who, "q"):
		return
	var q: int = state.q + 1
	if q >= int(state.need):
		score("hit", {"q": q, "hero": who, "moved": level.clock})
		_open_hands()
	else:
		level.set_state(id, {"q": q, "next": turn_of(q), "moved": level.clock})


## Throws himself back into the lock, sideways as he came. t: seconds since he jumped off
func _hop_in(t: float) -> void:
	if t < 0.0:
		spot = Vector3(spot.x, 1.0, SHORE)
		return
	var u := clampf(t / 0.72, 0.0, 1.0)
	spot.z = lerpf(SHORE, HOME.z, u)
	spot.y = lerpf(1.0, LOW, u) + 4.0 * 1.7 * u * (1.0 - u)
	if state.mode == "home" and u >= 1.0:
		spot = spot.move_toward(HOME, 0.03)


## In every round the levers belong to the other explorer.
func _colours() -> void:
	for i in 2:
		var who: String = ["orange", "coral"][(i + round_()) % 2]
		level.set_state("vj%d" % i, {"only": who})
		level.set_state("vw%d" % i, {"only": who})


# --- For the explorers -----------------------------------------------------------------------------------

func view(_p: Player, x: Vector3) -> Array:
	var off := x.x - ValveLock.MID
	var dx := clampf(off * 0.06, -0.7, 0.7) + signf(off) * maxf(absf(off) - 8.6, 0.0) # whoever goes further out than the levers stays in the picture
	return [Vector3(ValveLock.MID + dx, 10.0, 14.0), Vector3(ValveLock.MID + dx, 1.35, -2.35)]


func task(who: String) -> String:
	var turn: bool = state.next == who
	var at: Vector3 = level.players[who].global_position
	var i := mine(who)
	var far := Vector2(at.x - LEVERS[i], at.z - LEVER_Z).length() > 4.0
	match state.mode:
		"enter":
			return "Go to the lever in your colour" if far else "Wait for the arches of light"
		"swim":
			if state.why != "" and _t < 2.0: # long enough to read it
				return WHY[state.why]
			if inside():
				if level.clock - float(state.pull[i]) < together():
					return "Your friend has to pull now!"
				return "NOW! Pull your lever!"
			return "Go to the lever in your colour" if far else "Wait for the arches of light"
		"lurk", "snap":
			if _bite.has(at, 0.1):
				return "Get back behind the white line!"
			return "Stay behind the white line" if i == state.at else "Wait for the arches of light"
		"bump":
			return WHY.get(state.why, "")
		"shut":
			if state.slap == i and _splash.has(at, 0.1):
				return "Water! Step aside, then come back"
			if state.clunk[0] == i and level.clock - float(state.clunk[1]) < 1.4:
				return "Not your turn: that sucks in air"
			if turn and _t > strong() - 6.0:
				return "Quick, pump! He forces the doors"
			return "Pump! It is your turn" if turn else "Now your friend pumps"
		"flood":
			return "Off the striped field, quick!" if _field.has(at, 0.1) else "It bursts! Stay off the field"
		"ashore":
			if state.clunk[0] == i and level.clock - float(state.clunk[1]) < 1.4:
				return "Not your turn: it slips back"
			return "Turn the golden wheel!" if turn else "Now your friend turns the wheel"
		"hit", "home":
			return "Got him!"
		"back":
			return "Too slow: he is on his feet again" if state.why == "late" else "Your lever is on the other side now"
	return "Something sleeps in the lock"


const WHY := {"tail": "Too early: his tail was outside", "head": "Too early: only his head was in", "left": "Too late: he was on his way out",
	"early": "Too early: he must be in the lock", "one": "Only one door: pull together", "soon": "Too early: wait for the light", "sunk": "Too slow: the water has sunk", "strong": "Too slow: he forced the doors", "late": "Too slow: he is on his feet again"}


func hint(_who: String) -> String:
	match state.mode:
		"shut":
			return "The levers are pumps now, and they only work in turns: yours, your friend's, yours. Whoever pulls twice in a row loses a stroke." + (" When the ground turns red, step aside and come back." if round_() > 0 else "")
		"ashore":
			return "Turn the golden wheel one quarter each, in turns. The small signs show whose turn it is and how many are left. The stars show how long he stays down."
	return "He swims to and fro. When two arches of light close in on him he is wholly in the lock: now both pull at the same moment." + (" Sometimes he only puts his head in to tease you. Wait for the light." if round_() == 2 else "") + " Step back behind the white line when he comes close."


func danger(who: String) -> Array:
	for w: Warn in [_bite, _splash, _field]:
		var d := leave(w, who)
		if not d.is_empty():
			return d
	return []


func plan(who: String, lead_: bool) -> Array:
	var i := mine(who)
	var lv := "vj%d" % i
	if level.players[who].holding != "": # a pull is done: let go, so the next one is possible
		return ["free"]
	match state.mode:
		"swim", "lurk", "snap", "bump":
			if inside():
				var fresh: bool = level.clock - float(state.pull[1 - i]) < together() - 0.1
				if (lead_ and level.clock > float(state["in"]) + 0.15 or fresh) and level.clock - float(state.pull[i]) > together():
					return ["hold", lv]
				return ["near", lv]
			var here := spot.x < ValveLock.DOORS[0] + 0.6 if i == 0 else spot.x > ValveLock.DOORS[1] - 0.6
			if here or state.mode in ["lurk", "snap"] and state.at == i: # he is in this pool: behind the line
				return ["go", Vector3(LEVERS[i], 1, 1.7), 0.4]
			return ["near", lv]
		"shut":
			return ["hold", lv] if due(who) else ["near", lv]
		"flood":
			return ["wait"]
		"ashore":
			var at: Vector3 = level.players[who].global_position
			if at.z < 2.9: # round his nose or his tail
				var end := spot.x + (6.6 if at.x > spot.x else -6.6)
				return ["go", Vector3(end, 1.0, at.z) if absf(at.x - spot.x) < 6.0 and at.z < 0.4 else Vector3(end if absf(at.x - spot.x) < 6.0 else at.x, 1.0, 3.6), 0.3]
			return ["hold", "vw%d" % i] if due(who) and _t > 0.6 else ["near", "vw%d" % i]
		"back":
			return ["near", lv]
	return ["wait"]


func words(who: String) -> Array:
	if state.mode == "swim" and round_() == 0 and _t > 0.8 and state.dir > 0:
		return ["You say when, I pull with you!", "jaw1"]
	if state.mode == "back" and round_() == 1 and state.fails == 0 and _t > 0.9:
		return ["Look, now my lever is on the other side!", "jaw3"]
	if state.mode == "swim" and state.leg == "grin":
		return ["Wait, he only teases us!", "jaw4"]
	return []


## Where somebody could stand or hold on without thinking: none of it may ever be enough.
func parking() -> Array:
	return [["hold", "vj0"], ["hold", "vj1"], ["hold", "vw0"], ["hold", "vw1"], ["go", Vector3(ValveLock.MID, 1.05, 3.5)], ["go", Vector3(LEVERS[0], 1.05, 1.6)]]


func stands() -> Array: return [Vector3(LEVERS[0], 1, 1.7), Vector3(LEVERS[1], 1, 1.7)]


# --- What everybody sees ------------------------------------------------------------------------------------

func pose() -> String:
	match state.mode:
		"still", "asleep":
			return "doze"
		"enter":
			return "doze" if _t < 1.0 else ("glide" if _t < 1.35 else ("roar" if _t < 2.5 else "glide"))
		"lurk":
			return "coil" if _t > WARN[round_()] * ease_() - 0.40 else "lurk"
		"snap":
			return "snap" if _t < 0.17 else ("bite" if _t < 0.42 else ("hang" if _t < 1.8 else "glide"))
		"bump":
			return "bonk" if _t < 0.7 else "laugh"
		"shut":
			if state.slap >= 0 and level.clock > float(state.slap_at) - 0.55:
				return "slap" if _with_tail(state.slap) else "spout"
			return "thrash"
		"flood":
			return "thrash" if _t < 0.9 else ("fly" if _t < 1.6 else "belly")
		"ashore":
			return "belly" if _t < 0.30 else ("rock" if _t > lying() * 0.72 and fmod(_t, 0.9) < 0.45 else "rolled")
		"hit":
			return "gasp" if _t < 1.1 else "rolled"
		"back":
			return "rock" if _t < 0.28 else ("crouch" if _t < 0.55 else ("fly" if _t < 1.6 else "glide"))
		"home":
			return "gasp" if _t < 0.8 else ("belly" if _t < 1.5 else ("yawn" if _t < 2.75 else ("crouch" if _t < 3.0 else ("fly" if _t < 3.85 else "doze"))))
	if state.leg == "grin":
		return "laugh"
	if inside(0.3):
		return "sniff"
	return "swim" if absf(_v_seen) > 0.9 else "glide"


func _with_tail(i: int) -> bool: return (i == 0) == (state.dir > 0)


var _at_seen := Vector3.ZERO
var _v_seen := 0.0


func changed(old: Dictionary, instant: bool) -> void:
	(rig as ValvejawRig).lay = 1.0 if state.dir < 0 else -1.0
	if instant: # somebody has just come, or everything begins again
		var locked: bool = state.mode == "shut" or state.mode == "flood" and _t < 0.9
		if _dry:
			_dry.kill()
		_glass = 1.0 if locked else 0.0
		_high = spot.y + DRAFT if locked else ValveLock.WATER
		_wild = 0.0
		_down = [_door_now(0), _door_now(1)]
		lock.surge.stop()
		(rig as ValvejawRig).wheel(-PI * 0.5 * int(state.q))
		if state.mode in ["home", "asleep"]:
			give(_wheel(), ValveLock.VALVE + Vector3(0, 0, 0.32), Vector3.ZERO, true, _calm)
		else:
			lock.falls(1.0)
			lock.joy(false, true)
		return
	var caught: bool = state.mode == "shut" and old.get("mode", "") != "shut"
	for i in 2: # a door falls
		if state.pull[i] > old.get("pull", [-9.0, -9.0])[i] and not caught:
			Sfx.play("chain", 0.8, 0.0, Vector3(ValveLock.DOORS[i], 4, -4))
	if state.clunk[1] > old.get("clunk", [-1, -9.0])[1]: # pulled twice in a row: the pump sucks in air, the wheel slips back
		var at := Vector3(LEVERS[state.clunk[0]], 1.6, LEVER_Z) if state.mode == "shut" else rig.gold_at()
		Sfx.play("gulp" if state.mode == "shut" else "thunk", 1.0, 2.0, at)
		Fx.burst(level, at, {"size": 0.16, "amount": 12, "life": 0.6, "speed": 3.0, "spread": 50.0, "gravity": -3.0, "colors": [Color(0.80, 0.84, 0.90), Color(0.60, 0.66, 0.74)]})
	if state.mode == "shut" and old.get("mode", "") == "shut" and state.k != old.k:
		var full := float(state.k) / float(state.n)
		if state.k > old.k:
			lock.gush()
			_wild = 1.0
			rig.knock("hop", 2.4)
			rig.knock("squash", 1.4)
			Sfx.play("hand_pump", 0.90 + 0.25 * full, 5.0, Vector3(LEVERS[mine(turn_of(int(old.k)))], 1, LEVER_Z))
			Sfx.play("water_jet", 0.70 + 0.35 * full, 6.0, Vector3(ValveLock.MID, 2, -7))
			Sfx.play("heavy_step", 0.72, -9.0, Vector3(ValveLock.MID, 1, -3))
			if lock.creaks(full) > lock.creaks(float(old.k) / float(state.n)):
				Sfx.play("glass_creak", 1.0, 5.0, Vector3(ValveLock.MID, 2, -2))
			level.shake(0.05 + 0.10 * full)
		else:
			Sfx.play("sink", 1.1, -3.0, Vector3(ValveLock.MID, 2, -4))
	if state.mode == "ashore" and int(state.q) != int(old.get("q", 0)):
		if int(state.q) > int(old.get("q", 0)):
			_quarter()
		else:
			(rig as ValvejawRig).wheel(-PI * 0.5 * int(state.q))
	if state.leg == "grin" and old.get("leg", "") != "grin":
		Sfx.play("croc_growl", 1.12, 0.0, spot)
	if old.get("mode", "") == state.mode:
		return
	match state.mode:
		"lurk":
			Sfx.play("croc_growl", 0.95, 5.0, spot)
		"snap":
			Sfx.play("splash", 0.85, 4.0, spot)
			for i in 3:
				Fx.splash(level, Vector3(spot.x + (i - 1) * 1.1, ValveLock.WATER, -2.8))
		"bump":
			if state.why in ["sunk", "strong"]:
				Sfx.play("croc_growl", 1.05, 2.0, spot)
				Sfx.play("chain", 1.3, 2.0, Vector3(ValveLock.MID, 3, -3))
				if state.why == "strong":
					Sfx.play("door_ram", 1.0, 0.0, Vector3(ValveLock.MID, 2, -3))
			elif state.why in ["one", "soon"]:
				Sfx.play("croc_growl", 1.2, 1.0, spot)
			else: # a door has hit him, or he has hit a door
				Sfx.play("bonk", 0.72, 2.0, spot)
				Sfx.play("croc_yelp", 1.0, 0.0, spot)
				var head := rig.at_bone("Head", Vector3(0, 0.8, 0.6))
				var ahead: bool = state.why in ["early", "head", "left"]
				var x: float = ValveLock.DOORS[(0 if state.dir > 0 else 1) if state.why != "left" else (1 if state.dir > 0 else 0)]
				StormFx.burst(level, head if ahead else Vector3(x, 1.6, spot.z), [StormFx.GOLD, Color(1.6, 1.5, 1.2)], 20, 2.2, 0.15)
				rig.knock("nod", 7.0 if ahead else -4.0)
				rig.knock("squash", -3.0)
				level.shake(0.22)
		"shut":
			level.shake(0.35)
			Sfx.play("lock_doors", 1.0, -2.0, Vector3(ValveLock.MID, 2, -3))
			if round_() == 0 and state.fails == 0:
				level.toast.emit("He is locked in! Pump in turns")
		"flood":
			Sfx.play("hand_pump", 1.15, 2.0, Vector3(LEVERS[mine(turn_of(int(state.n) - 1))], 1, LEVER_Z))
			lock.gush()
		"hit":
			(rig as ValvejawRig).wheel(-PI * 0.5 * int(state.q))
			ring()
			_steam(3)
			Sfx.play("croc_yelp", 0.92, 2.0, spot)
		"back":
			if state.why == "late":
				Sfx.play("croc_roar", 1.08, -3.0, spot)
			else:
				Sfx.play("croc_growl", 1.0, 0.0, spot)
				for i in 2:
					Sfx.play("light_on", 0.9 + 0.2 * i, -4.0, Vector3(LEVERS[i], 1, 0))
					Fx.sparkle(level, Vector3(LEVERS[i], 2.0, LEVER_Z), Props.who_color(whose(i)), 26)
		"home":
			give(_wheel(), ValveLock.VALVE + Vector3(0, 0, 0.32), Vector3.ZERO, false, _calm)


## A quarter turn: the wheel jerks on, and water shoots out of his pipes.
func _quarter() -> void:
	(rig as ValvejawRig).wheel(-PI * 0.5 * int(state.q))
	var g := rig.gold_at()
	Sfx.play("valve_squeak", 0.92 + 0.05 * int(state.q), 8.0, g)
	Sfx.play("dial", 0.7, 0.0, g)
	Fx.sparkle(level, g, Color(1.0, 0.86, 0.40), 14)
	rig.knock("hop", 3.0)
	rig.knock("squash", -1.6)
	level.shake(0.10)
	_steam(1)


## Water and steam out of the pipes on his back.
func _steam(times: int) -> void:
	for i in times:
		for x: float in [-0.95, 0.95]:
			var at := rig.at_bone("Root", Vector3(x, 1.0, 0.1))
			Fx.burst(level, at, {"size": 0.22, "amount": 14, "life": 0.7, "speed": 5.5 + 2.0 * i, "spread": 24.0, "dir": Vector3(x * 0.4, 0.9, 0.5), "gravity": -9.0, "box": Vector3(0.1, 0.1, 0.1), "colors": [Color(0.95, 1.0, 1.0), Color(0.55, 0.88, 1.0)]})
	Sfx.play("steam", 1.0, 6.0 + 3.0 * minf(times - 1, 1.0), rig.gold_at())


func moments() -> void:
	match state.mode:
		"enter":
			for i in 3:
				if cue(0.2 + i * 0.28, "stir%d" % i):
					Fx.burst(level, rig.at_bone("Head", Vector3(0, 0, 1.2)) * Vector3(1, 0, 1) + Vector3(0, ValveLock.WATER, 0), {"size": 0.2, "amount": 12, "life": 0.7, "speed": 2.6, "spread": 40.0, "gravity": -6.0, "colors": WET})
					Sfx.play("gulp" if i == 1 else "splash_small", 0.7 + i * 0.1, 0.0, spot)
					(rig as ValvejawRig).wheel(-0.5 * (i + 1))
			if cue(1.45, "roar"):
				(rig as ValvejawRig).wheel(0.0)
				Sfx.play("croc_roar", 1.0, 3.0, spot)
				level.shake(0.5)
				_wild = 1.6
				_steam(3)
				for i in 6:
					var a := TAU * i / 6.0
					Fx.splash(level, Vector3(spot.x + cos(a) * 3.6, ValveLock.WATER, spot.z + sin(a) * 1.6))
		"swim": # he growls as he swims by
			for s: float in [2.4, 7.5]:
				if state.leg != "out" and not inside() and cue(s, "by%.0f" % s):
					Sfx.play("croc_growl", 0.9, 5.0, spot)
		"snap":
			if cue(0.17, "clap"):
				var at := rig.at_bone("Head", Vector3(0, 0, 1.2))
				Sfx.play("croc_snap", 1.0, 0.0, at)
				rig.knock("jaw", -9.0)
				level.shake(0.30)
				Fx.dust(level, Vector3(at.x, 1.05, at.z), 14)
			if cue(1.45, "in"):
				Fx.splash(level, Vector3(spot.x, ValveLock.WATER, -4.0))
				Sfx.play("splash", 1.0, 4.0, spot)
		"shut":
			for i in 6: # he throws himself against the doors: they will not hold for ever
				if cue(strong() - 6.0 + i, "force%d" % i):
					Sfx.play("chain", 0.62, 6.0, Vector3(ValveLock.DOORS[i % 2], 2, -3))
					Sfx.play("croc_growl", 1.05, -2.0, spot)
					rig.knock("hop", 2.0)
					level.shake(0.10)
		"bump":
			if cue(0.85, "blow"): # he blows water out of his nose at you
				var at := rig.at_bone("Head", Vector3(0, 0.5, 1.5))
				Fx.burst(level, at, {"size": 0.18, "amount": 30, "life": 0.9, "speed": 7.0, "spread": 16.0, "dir": Vector3(0.2 * float(state.dir), 1.0, 0.45), "gravity": -13.0, "colors": WET})
				Sfx.play("snort", 0.62, 4.0, at)
		"flood":
			if cue(0.22, "crack"):
				Sfx.play("glass_creak", 0.95, 6.0, Vector3(ValveLock.MID, 2, -2))
			if cue(0.55, "crack2"):
				Sfx.play("glass_creak", 0.8, 8.0, Vector3(ValveLock.MID, 2, -2))
			if cue(0.90, "burst"):
				lock.burst()
				Sfx.play("glass_burst", 1.0, 1.0, Vector3(ValveLock.MID, 2, -2))
				Sfx.play("surge", 1.0, 2.0, Vector3(ValveLock.MID, 1, 1))
				level.shake(0.6)
			if cue(1.62, "belly"):
				StormFx.wave(level, Vector3(spot.x, 1.0, SHORE), 4.8, 1.1, WET)
				Fx.burst(level, Vector3(spot.x, 1.2, SHORE + 0.8), {"size": 0.30, "amount": 60, "life": 1.1, "speed": 9.5, "spread": 58.0, "gravity": -17.0, "box": Vector3(3.0, 0.1, 0.5), "colors": WET})
				Sfx.play("belly_flop", 0.8, 2.0, spot)
				Sfx.play("croc_yelp", 0.85, 0.0, spot)
				Fx.splash(level, Vector3(spot.x - 2.0, 1.1, SHORE + 0.6))
				Fx.splash(level, Vector3(spot.x + 2.0, 1.1, SHORE + 0.6))
				rig.thump(1.3)
				level.shake(0.55)
		"back", "home":
			var off := 0.55 if state.mode == "back" else 3.0
			if cue(off, "jump"):
				Sfx.play("leap", 0.6, 3.0, spot)
				Fx.dust(level, Vector3(spot.x, 1.05, SHORE), 24)
			if cue(off + 0.62, "in"):
				for i in 5:
					Fx.splash(level, Vector3(spot.x + (i - 2) * 1.5, ValveLock.WATER, HOME.z + 0.5))
				Sfx.play("splash", 0.7, 3.0, spot)
				_wild = 1.6
				level.shake(0.35)
			if state.mode == "back" and state.why == "" and cue(1.32, "again"): # a new round
				Sfx.play("croc_roar", 0.96, -4.0, spot)
			if state.mode == "home" and cue(1.55, "yawn"):
				Sfx.play("grum_yawn", 1.25, 5.0, spot)
				Sfx.play("croc_growl", 0.66, 0.0, spot)


## How far a door is down in this moment.
func _door_now(i: int) -> float:
	var t := maxf(level.clock - float(state.pull[i]), 0.0)
	if state.mode == "shut": # they hold, but towards the end he forces them
		return _fall(t) - (0.03 + 0.03 * sin(_t * 31.0 + i) if _t > strong() - 6.0 else 0.0)
	if state.mode == "flood":
		return _fall(t)
	if state.mode == "ashore" and _t < 0.2:
		return 1.0
	if t > 2.4 or not state.mode in HAND and state.mode != "bump":
		return 0.0
	if state.stop[i] == 1: # it falls on him and jumps up again
		var low := 0.42
		return minf(t / (DROP * 0.7), 1.0) * low if t < DROP * 0.7 else low * maxf(1.0 - (t - DROP * 0.7) / 0.35, 0.0)
	if t < together():
		return _fall(t) + (sin(t * 70.0) * 0.012 if t > together() - 0.3 else 0.0)
	return -0.05 * sin(clampf((t - together() - 0.3) * 6.0, 0.0, 1.0) * PI)


func _fall(t: float) -> float:
	if t < DROP:
		return (t / DROP) * (t / DROP)
	return 1.0 - 0.07 * absf(sin((t - DROP) * 16.0)) * exp(-(t - DROP) * 9.0)


func shows(delta: float) -> void:
	_v_seen = lerpf(_v_seen, Vector2(spot.x - _at_seen.x, spot.z - _at_seen.z).length() / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	_at_seen = spot
	_swum += _v_seen * delta if state.mode in ["swim", "bump"] else 0.0
	if _swum > 1.9: # every stroke of his tail
		_swum = 0.0
		Sfx.play("croc_swish", randf_range(0.9, 1.1), 7.0, rig.at_bone("Tail3"))
	var croc := rig as ValvejawRig
	var afloat: bool = spot.y < 0.3 or state.mode in ["shut", "flood"] and _t < 0.95 or state.mode == "shut"
	# doors, glass and water
	for i in 2:
		var was: float = _down[i]
		var now_ := _door_now(i)
		_down[i] = now_ if now_ >= was else move_toward(was, now_, delta * 3.6) # it falls like an axe, and the spring pulls it up again
		lock.door(i, _down[i])
		if was < 0.96 and _down[i] >= 0.96 and state.pull[i] > 0.0 and level.clock - float(state.pull[i]) < 1.0: # it hits the water; later he only shakes it
			var at := Vector3(ValveLock.DOORS[i], 1.0, -3.2)
			if state.mode != "shut":
				Sfx.play("slab", 0.8, 1.0, at)
				Sfx.play("splash", 1.1, -4.0, at)
			for z: float in [-3.0, -5.0, -7.0]:
				Fx.splash(level, Vector3(at.x, ValveLock.WATER, z))
			level.shake(0.16)
		elif was > 0.55 and _down[i] <= 0.55 and state.mode in HAND + ["bump", "ashore"]:
			Sfx.play("chain", 1.3, 0.0, Vector3(ValveLock.DOORS[i], 4, -3))
	var shut: bool = state.mode == "shut" and _t > 0.1 or state.mode == "flood" and _t < 0.9 # the glass comes up when he is caught
	_glass = move_toward(_glass, 1.0 if shut else 0.0, delta * (3.2 if shut else 9.0))
	lock.front(smoothstep(0.0, 1.0, _glass))
	var full := float(state.k) / float(state.n) if state.mode == "shut" else (1.0 if state.mode == "flood" and _t < 0.9 else 0.0)
	if state.mode == "shut" or state.mode == "flood" and _t < 0.9:
		_high = lerpf(_high, spot.y + DRAFT, 1.0 - exp(-12.0 * delta))
	else:
		_high = move_toward(_high, ValveLock.WATER, delta * 5.5)
	_wild = move_toward(_wild, 0.35 + full * 0.55 if state.mode in ["shut", "flood"] else 0.0, delta * 1.6)
	lock.water(_high, clampf(_wild, 0.0, 1.0), full)
	lock.swimmer(croc.outline(), 1.0 if afloat else 0.0, clampf(_v_seen / 3.0, 0.0, 1.0) if state.mode != "shut" else 0.8)
	lock.bubbles(rig.at_bone("Head", Vector3(0, 0, 1.0)) * Vector3(1, 0, 1) + Vector3(0, ValveLock.WATER + 0.05, 0), state.mode in ["lurk", "bump"] or state.mode == "enter" and _t < 1.0)
	# the moment to pull
	lock.hoops((level.clock - float(state["in"])) / maxf(float(state.out) - float(state["in"]), 0.01) if inside() else -1.0, spot.x - TAIL * float(state.dir), spot.x + NOSE * float(state.dir), _t)
	for i in 2:
		lock.owner_(i, whose(i), inside() and level.clock - float(state.pull[i]) > together() or state.mode == "shut" and due(whose(i)) and fmod(_t, 0.46) < 0.25)
	lock.row(int(state.n), whose(0), state.lead)
	lock.burn(int(state.k) if state.mode in ["shut", "flood"] else 0, _t if state.mode == "shut" and due(state.next) else -1.0)
	var bell: bool = state.mode in ["shut", "ashore"] and due(state.next) and _t > 0.4
	if bell and not _rang: # the lamp of the next one lights up: now
		Sfx.play("light_on", 1.0 + 0.05 * int(state.k if state.mode == "shut" else state.q), -5.0, Vector3(LEVERS[mine(state.next)], 2, 0) if state.mode == "shut" else rig.gold_at())
	_rang = bell
	for who: String in _arrows:
		_point(who)
	# red: where he bites, where his tail comes down, where the wave throws him
	var side: int = state.at
	_bite.fill(clampf(_t / (WARN[round_()] * ease_()), 0.0, 1.0) if state.mode == "lurk" else (1.0 if state.mode == "snap" and _t < 0.30 else -1.0))
	_bite.put(Vector3(LEVERS[side], RED, ValveLock.EDGE + 0.1))
	var left: float = float(state.slap_at) - level.clock
	_splash.fill(1.0 - left / (1.25 * ease_()) if state.mode == "shut" and state.slap >= 0 else -1.0)
	if _splash.visible:
		_splash.put(Vector3(LEVERS[state.slap], RED, LEVER_Z + 0.75))
		if left < 0.42 and not _cues.has("slap%s" % state.slap_at):
			_cues["slap%s" % state.slap_at] = true
			_throw_water(state.slap)
	_field.fill(minf(_t / 0.9, 1.0) if state.mode == "flood" and _t < 1.2 else -1.0)
	# the wheel
	_count_turns()
	if helpless(): # the stars go out one after the other: so long he stays down
		var n := ceili(5.0 * (1.0 - _t / lying()))
		for i in 5:
			(_stars.get_child(i) as Node3D).visible = i < n
	rig.gaze = Vector3.INF
	if state.mode in ["lurk", "snap"]:
		rig.gaze = Vector3(LEVERS[side], 1.6, 0.2)
	rig.charge = move_toward(rig.charge, clampf(_t, 0.0, 1.0) if state.mode == "lurk" else (full if state.mode == "shut" else 0.0), delta * 2.5)
	# water runs off him
	_drip -= delta
	if _drip < 0.0 and (state.mode in ["ashore", "snap"] or state.mode == "flood" and _t > 0.9):
		_drip = 0.10
		var at := rig.at_bone(["Root", "Chest", "Head", "Tail2"][randi() % 4], Vector3(randf_range(-0.8, 0.8), 0.2, 0))
		Fx.burst(level, at, {"size": 0.13, "amount": 4, "life": 0.5, "speed": 1.2, "spread": 60.0, "gravity": -12.0, "colors": WET})


## Where this explorer has something to do now stands an arrow in their colour.
func _point(who: String) -> void:
	var n: Node3D = _arrows[who]
	var i := mine(who)
	var at := Vector3.INF
	var quick := 5.0
	match state.mode:
		"swim":
			if inside() and level.clock - float(state.pull[i]) > together():
				at = Vector3(LEVERS[i], 2.75, LEVER_Z)
				quick = 9.0
		"shut":
			if due(who):
				at = Vector3(LEVERS[i], 2.75, LEVER_Z)
				quick = 8.0
		"ashore":
			if due(who) and _t > 0.5:
				at = Vector3(grip(i).global_position.x + (i * 2 - 1) * 0.55, 3.0, SHORE + 1.9)
				quick = 8.0
		"back":
			if state.why == "" and _t > 0.4:
				at = Vector3(LEVERS[i], 2.75, LEVER_Z)
	n.visible = at != Vector3.INF
	if n.visible:
		n.global_position = at + Vector3(0, absf(sin(_t * quick)) * 0.34, 0)


## A row of small signs over the wheel: one for every quarter turn, in the colour of whoever turns it.
func _count_turns() -> void:
	var on: bool = state.mode == "ashore" and _t > 0.35
	if on and _pip_row != [state.need, state.since]:
		_pip_row = [state.need, state.since]
		for l: Array in _pips:
			for q: Node3D in l:
				q.queue_free()
		_pips.clear()
		var who: String = state.lead
		for j in int(state.need):
			var pair := []
			for lit: bool in [false, true]:
				var q := Vox.node(ValveLock.plate(who, lit, 0.72, 0.72), 0.0)
				loose(q)
				pair.append(q)
			_pips.append(pair)
			who = level.other(who)
	var g := rig.gold_at()
	for j in _pips.size():
		var lit: bool = j < int(state.q) or j == int(state.q) and due(state.next) and fmod(_t, 0.46) < 0.25
		for k in 2:
			var q: Node3D = _pips[j][k]
			q.visible = on and (k == 1) == lit
			if q.visible:
				q.global_position = Vector3(g.x + (j - (_pips.size() - 1) * 0.5) * 0.88, 5.25, SHORE + 1.8) # in front of the light


## From the lock onto a lever: his tail throws a load of water over the door, or he spits it.
func _throw_water(i: int) -> void:
	var from := rig.at_bone("Tail4") if _with_tail(i) else rig.at_bone("Head", Vector3(0, 0.2, 1.5))
	from.y = maxf(from.y, _high)
	var to := Vector3(LEVERS[i], 1.0, LEVER_Z + 0.75)
	Sfx.play("whoosh" if _with_tail(i) else "water_jet", 0.7 if _with_tail(i) else 1.0, 1.0, from)
	var way := range(46).map(func(_i): return Vector3(randf_range(-1.2, 1.2), randf_range(-0.4, 0.4), randf_range(-1.2, 1.2)))
	StormFx.swarm(level, from, 46, 0.32, WET, 0.52, func(k: int, t: float) -> Transform3D:
		var u := clampf(t * 1.25 - 0.25 * float(k) / 46.0, 0.0, 1.0)
		var at := (to - from) * u + (way[k] as Vector3) * (0.25 + 0.75 * u) + Vector3(0, 4.0 * 1.5 * u * (1.0 - u), 0)
		return Transform3D(Basis(Vector3(1, 1, 0).normalized(), u * 6.0 + k).scaled(Vector3.ONE * (1.0 if u > 0.0 and u < 1.0 else 0.001)), at))
	get_tree().create_timer(0.42).timeout.connect(func():
		if not is_inside_tree():
			return
		for q: Vector3 in [Vector3.ZERO, Vector3(-0.8, 0, 0.3), Vector3(0.8, 0, 0.3)]:
			Fx.splash(level, to + q + Vector3(0, 0.1, 0))
		StormFx.wave(level, to, 1.7, 0.5, WET)
		Sfx.play("splash", 0.8, 4.0, to)
		level.shake(0.22))


## The valve is shut: the falls run dry, and the lamps along the canal go on.
func _calm(instant: bool) -> void:
	lock.joy(true, instant)
	if instant:
		lock.falls(0.0)
		return
	Sfx.play("valve_squeak", 0.8, 8.0, ValveLock.VALVE)
	Sfx.play("run_down", 1.0, -3.0, ValveLock.VALVE)
	Sfx.play("falls_dry", 1.0, 6.0, Vector3(ValveLock.MID, 3.0, -4.0))
	var c := _prize
	var t := c.create_tween()
	t.tween_property(c, "rotation:z", -TAU * 1.5, 1.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_dry = lock.create_tween()
	_dry.tween_interval(0.35)
	_dry.tween_method(lock.falls, 1.0, 0.0, 1.1)


# --- Building -------------------------------------------------------------------------------------------------

func _build() -> void:
	_to_yaw = WEST
	lock = ValveLock.new()
	lock.level = level
	add_child(lock)
	Hum.on(rig, "loop_water", 10.0, 3.0).max_db = 6.5
	rig.on_step = func(_n: int, p: Vector3, k: float):
		Sfx.play("step_stone", 0.6, -8.0 + k * 3.0, p)
		Fx.dust(level, p, 5)
	_bite = red(Warn.fan(PI * 0.5, BITE))
	_splash = red(Warn.ring(1.55))
	_field = red(Warn.lane(2.45, 11.0))
	_field.put(Vector3(ValveLock.MID - 5.5, RED, SHORE - 0.3), EAST)
	var b := []
	var white := Color(0.97, 0.98, 1.0)
	for i in 2: # the white line: so far he can bite
		for k in 25:
			var a := PI * k / 24.0
			b.append([Vector3(LEVERS[i] + cos(a) * (BITE + 0.12), 1.015, ValveLock.EDGE + 0.1 + sin(a) * (BITE + 0.12)), Vector3(0.20, 0.03, 0.20), white])
	for k in 28: # the field where he will land
		var x := ValveLock.MID - 5.6 + k * 0.415
		for z: float in [SHORE - 2.25, SHORE + 2.25]:
			b.append([Vector3(x, 1.012, z), Vector3(0.405, 0.024, 0.20), white if k % 2 else Color(0.22, 0.52, 0.86)])
	for k in 11:
		for x: float in [ValveLock.MID - 5.7, ValveLock.MID + 5.7]:
			b.append([Vector3(x, 1.012, SHORE - 2.05 + k * 0.41), Vector3(0.20, 0.024, 0.40), white if k % 2 else Color(0.22, 0.52, 0.86)])
	add_child(Vox.node(b, 0.0))
	for who: String in ["orange", "coral"]:
		var n := ValveLock.arrow(who)
		loose(n)
		_arrows[who] = n


static func _wheel() -> Array:
	var g := Color(1.0, 0.76, 0.22)
	var b := [[Vector3.ZERO, Vector3(0.34, 0.34, 0.26), g.darkened(0.1)], [Vector3.ZERO, Vector3(1.24, 0.16, 0.14), g.lightened(0.08)], [Vector3.ZERO, Vector3(0.16, 1.24, 0.14), g.lightened(0.08)]]
	for k in 12:
		var a := TAU * k / 12.0
		b.append([Vector3(cos(a), sin(a), 0) * 0.70, Vector3(0.32, 0.32, 0.22), g if k % 2 else g.lightened(0.14)])
	return b


## The lever at a door of the lock. In the fight it lets the door fall, and once he is locked in it is a pump.
class Pull extends Lever:
	var boss: Valvejaw
	var index := 0
	var _hands := {}
	var _rod: Node3D

	func _ready() -> void:
		super()
		for who: String in ["orange", "coral"]:
			var c := Props.who_color(who)
			var b := [[Vector3(0, 0.80, 0), Vector3(0.80, 0.30, 0.34), c]]
			if who == "coral":
				b.append([Vector3(0, 0.80, 0.02), Vector3(0.40, 0.20, 0.36), Color(1, 1, 1)])
			_hands[who] = Vox.node(b, 0.04)
			_arm.add_child(_hands[who])
		var s := 1.0 if index == 0 else -1.0 # the pump stands on the side of the lock
		add_child(Vox.node([[Vector3(s * 1.05, 0.40, -0.05), Vector3(0.62, 0.80, 0.62), ValveLock.COPPER], [Vector3(s * 1.05, 0.12, -0.05), Vector3(0.78, 0.24, 0.78), ValveLock.COPPER_D], [Vector3(s * 1.05, 0.82, -0.05), Vector3(0.74, 0.12, 0.74), ValveLock.COPPER_D], [Vector3(s * 1.05, 0.32, -0.55), Vector3(0.30, 0.30, 0.70), ValveLock.COPPER_D]], 0.03))
		body(Vector3(0.70, 1.0, 0.70), Vector3(s * 1.05, 0.5, -0.05)).collision_layer = Level.THIN
		_rod = Vox.node([[Vector3(0, 0.26, 0), Vector3(0.14, 0.60, 0.14), Props.GREY], [Vector3(0, 0.58, 0), Vector3(0.46, 0.12, 0.46), Props.GOLD]], 0.02)
		_rod.position = Vector3(s * 1.05, 0.80, -0.05)
		add_child(_rod)
		_paint()

	func _paint() -> void:
		super()
		for who: String in _hands:
			(_hands[who] as Node3D).visible = who == state.get("only", "orange")

	func _process(delta: float) -> void:
		super(delta)
		if _rod:
			_rod.position.y = lerpf(_rod.position.y, 0.46 if held() else 0.86, 1.0 - exp(-16.0 * delta))

	func prompt(who: String) -> String:
		if boss == null or who != state.only or not state.by in ["", who]:
			return ""
		if boss.state.mode in Valvejaw.HAND:
			return "PULL" if boss.state.leg != "out" and (boss.state.mode == "swim" or boss.state.at != index) else ""
		if boss.state.mode == "shut":
			return "PUMP" if boss.state.next == who else "WAIT"
		return ""

	func host_use(who: String, down: bool) -> void:
		if not down:
			super(who, false)
		elif prompt(who) != "" and state.by == "":
			level.set_state(id, {"by": who, "side": 1.0})
			boss.tap(who)
			boss.pulled(index, who)


## A place for the hands at the golden wheel, while he lies on land.
class Turn extends Lever:
	var boss: Valvejaw
	var index := 0

	func _ready() -> void: pass

	func _process(_delta: float) -> void:
		if boss and boss.rig:
			global_position.x = boss.grip_x() + (index * 2 - 1) * Valvejaw.GRIP

	func prompt(who: String) -> String:
		if boss == null or who != state.only or not state.by in ["", who] or boss.state.mode != "ashore" or boss._t < 0.5:
			return ""
		return "TURN" if boss.state.next == who else "WAIT"

	func host_use(who: String, down: bool) -> void:
		if not down:
			if state.by == who:
				level.set_state(id, {"by": ""})
		elif prompt(who) != "" and state.by == "":
			level.set_state(id, {"by": who, "side": 1.0})
			boss.tap(who)
			boss.turned(who)

	func apply(_old: Dictionary, _instant: bool) -> void:
		for who: String in level.players:
			var p: Player = level.players[who]
			if state.by == who:
				p.holding = id
				if p.local:
					p.global_position = Vector3(global_position.x, p.global_position.y, global_position.z + 0.92)
					p.velocity = Vector3.ZERO
				p.facing = PI
			elif p.holding == id:
				p.holding = ""
