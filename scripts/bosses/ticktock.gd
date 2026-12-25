class_name Ticktock
extends Boss
## The boss of the Clockwork Tower, a wind-up beetle as big as a truck. The lanes it is going to
## take are lit and numbered; a brass weight has to stand in each of them. Orange's hook pulls his
## weight towards him, Coral's hammer knocks hers away, and it slides until something stops it. The
## beetle rams the weight in the first lane, bounces off, comes back along the second, and there its
## horn sticks. Then Orange holds the spinning key with the hook and Coral hammers on it. In between
## loose cogs roll along the lanes, and the big clock on the wall shows how long there is.

const Y := 46.0
const SIZE := 1.25
const COLS := [59.9, 62.5, 65.1, 67.7]
const ROWS := [-30.45, -27.55, -24.65]
const EDGE := Rect2(58.6, -31.9, 10.4, 8.7) ## the field
const HOME := Vector3(55.9, Y, -27.55)
const BACK := -34.0 ## the summit goes back further here
const EAST := PI * 0.5
const HORN := 2.95 ## how far ahead of its middle the horn is
const BOX := 0.85 ## half a weight
const TIME := [26.0, 34.0, 42.0]
const COG := [8.5, 7.0, 6.0] ## seconds between cogs
const COG_WAIT := 1.0
const COG_FAST := 4.6
const STUCK := [10.0, 11.0, 13.0]
const FAR := 8.5 ## how far the hook reaches the key
const NEAR := 2.7 ## closer than this it slips off
const CLOCK := Vector3(67.0, 49.7, -33.7)
const BLUE := Color(0.25, 0.60, 1.0)

var starts: Array = [] ## per round: [start, lanes, start after three failures]
var _box: Array[AnimatableBody3D] = [] ## the two weights
var _shape: Array[CollisionShape3D] = []
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _slide: Array[float] = [1.0, 1.0] ## how far a slide is
var _rise := 0.0 ## 1: the weights are up
var _arrow: Array[Node3D] = []
var _lanes: Array = [] ## [frame, numbers, tick] for each lane
var _red: Warn
var _strip: Warn
var _cog: Node3D
var _hands: Array[Node3D] = []
var _spin := 0.0
var _chain: Links
var _way: Array = [] ## the companion's plan, and for what it was made
var _way_for: Array = []
var _next_cog := 0.0
var _hit_by := {}
var _done := false


static func first() -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "hero": "", "w": [0, 1, 1, 1], "lanes": [0, 2], "leg": 0, "end": 0.0, "cog": [], "hook": -1.0, "blows": 0, "clang": 0, "no": 0, "why": ""}


static func draw_starts(r: RandomNumberGenerator) -> Array:
	var turn := r.randf() < 0.5
	var outer := 0 if r.randf() < 0.5 else 2
	var kind := "%d+1" % outer
	return [
		[Lanes.pick("0+2", r), [0, 2] if turn else [2, 0], Lanes.pick("0+2", r)],
		[Lanes.pick("1", r), [1], Lanes.pick("1", r)],
		[Lanes.pick(kind, r), [outer, 1] if r.randf() < 0.5 else [1, outer], Lanes.pick(kind + " easy", r)]]


func _init() -> void:
	super()
	title = "Ticktock"


func _make() -> BossRig:
	var r := TicktockRig.new()
	r.size = SIZE
	return r


func _build_bulk() -> void:
	var b := BoxShape3D.new()
	b.size = Vector3(1.9, 2.4, 2.5) * SIZE
	_bump(b, Vector3(0, 1.5, 0.1) * SIZE)
	_bump_bone("Horn", 0.45, Vector3(0, 0, 0.4))
	for s: String in ["1L", "2L", "3L", "1R", "2R", "3R"]:
		_bump_bone("Foot" + s, 0.32, Vector3(0, -0.2, 0))


func helpless() -> bool: return state.mode == "stuck"
func drowsy() -> bool: return state.mode == "home" and _t > 3.0
func heart() -> Vector3: return spot + Vector3(0, 1.9, 0)
func blows() -> int: return clampi(round_() + 1 - int(state.fails) / 3, 1, 3)
static func cell(c: int, r: int) -> Vector3: return Vector3(COLS[c], Y, ROWS[r])
func at_(who: String) -> Vector3: return level.players[who].global_position


func logic() -> Lanes:
	var l := Lanes.new()
	l.cfg = {"lanes": state.lanes, "start": state.w}
	return l


func blocked(lane: int) -> bool: return state.w[1] == lane or state.w[3] == lane


# --- Host: the rules -----------------------------------------------------------------------------

func steps(delta: float) -> void:
	_to_yaw = EAST
	match state.mode:
		"enter":
			if _time > 3.4:
				_begin()
		"tick":
			_ticks(delta)
		"windup":
			spot.z = move_toward(spot.z, ROWS[_lane()], 7.0 * delta)
			spot.x = move_toward(spot.x, HOME.x - 0.5, 1.2 * delta)
			if _time > (1.7 if state.leg == 0 else 1.1) * ease_():
				_done = false
				_hit_by = {}
				_enter("run")
		"run":
			_run(delta)
		"bounce":
			spot.x = maxf(spot.x - maxf(9.0 - _time * 7.0, 2.6) * delta, HOME.x) # all the way back, or it would stand beside the next weight already
			if _time > 1.0 and spot.x <= HOME.x + 0.05:
				_enter("windup", {"leg": int(state.leg) + 1})
		"through":
			spot.x = move_toward(spot.x, 70.7, maxf(7.0 - _time * 5.0, 0.0) * delta)
			if _time > 3.0:
				_enter("back")
		"stuck":
			_hold_key(delta)
		"hit":
			if _time > 1.9:
				_enter("home" if state.hp <= 0 else "back")
		"back": # over the empty field to its place
			spot.x = move_toward(spot.x, HOME.x, 3.6 * delta)
			if _time > 0.7:
				spot.z = move_toward(spot.z, HOME.z, 2.0 * delta)
			if spot.distance_to(HOME) < 0.05 and _time > 1.2:
				_begin()
		"home":
			if _time > 0.8:
				spot.x = move_toward(spot.x, HOME.x, maxf(2.6 - _time * 0.32, 0.5) * delta)
				spot.z = move_toward(spot.z, HOME.z, 0.8 * delta)
			if _time > 6.0:
				_enter("asleep")


func _lane() -> int: return state.lanes[mini(state.leg, state.lanes.size() - 1)]


## The weights of this round come up and the clock starts. After three failures an easier start.
func _begin() -> void:
	var s: Array = starts[round_()]
	_next_cog = 3.0
	_enter("tick", {"w": s[2 if state.fails >= 3 else 0], "lanes": s[1], "leg": 0, "end": level.clock + TIME[round_()] * ease_(), "cog": [], "hook": -1.0, "blows": 0})


## From lane to lane, one step with every tick. Now and then a cog comes loose.
func _ticks(delta: float) -> void:
	var beat := 1.15
	var n := int(_time / beat)
	var row: int = [1, 0, 1, 2][n % 4]
	spot.x = move_toward(spot.x, HOME.x, 2.0 * delta)
	if fmod(_time, beat) > 0.55:
		spot.z = move_toward(spot.z, ROWS[row], 6.5 * delta)
	_next_cog -= delta
	var here: int = [1, 0, 1, 2][maxi(n - 1, 0) % 4] # at the beginning of a beat it still stands in the lane before
	if _next_cog < 0.0 and absf(spot.z - ROWS[here]) < 0.05 and fmod(_time, beat) < 0.4 and n > 0 and float(state.end) - level.clock > 4.0:
		_next_cog = COG[round_()]
		_hit_by = {}
		level.set_state(id, {"cog": [here, level.clock]})
	_cog_hits()
	var ready_ := _all_blocked()
	if ready_ and float(state.end) - level.clock > 2.2: # it sees the block and gets angry
		level.set_state(id, {"end": level.clock + 2.0})
	if level.clock >= float(state.end):
		_enter("windup", {"leg": 0, "cog": []})


func _all_blocked() -> bool: return state.lanes.all(blocked)


## Where the cog is now, NAN when there is none.
func cog_x() -> float:
	if state.cog.is_empty():
		return NAN
	var t := level.clock - float(state.cog[1]) - COG_WAIT
	if t < 0.0:
		return NAN
	var x := 58.8 + COG_FAST * t
	for i in 2: # a weight sends it back
		if state.w[i * 2 + 1] == state.cog[0]:
			var stop: float = COLS[state.w[i * 2]] - BOX - 0.45
			if x > stop:
				x = stop - (x - stop) * 1.4
	return x if x > 57.6 and x < 70.6 else NAN


func _cog_hits() -> void:
	var x := cog_x()
	if is_nan(x):
		return
	for who: String in ["orange", "coral"]:
		var at := place_of(who)
		if absf(at.z - ROWS[state.cog[0]]) < 0.62 and absf(at.x - x) < 0.7 and at.y < Y + 0.55 and not _hit_by.has(who):
			_hit_by[who] = true
			level.hurt(who, Vector3(x - 1.0, Y, at.z))


func _run(delta: float) -> void:
	var lane := _lane()
	spot.z = ROWS[lane]
	spot.x += minf(3.0 + _time * 16.0, 10.0) * delta
	for who: String in ["orange", "coral"]:
		var at := place_of(who)
		if absf(at.z - spot.z) < 1.2 and at.x > spot.x - 1.8 and at.x < spot.x + HORN + 0.5 and not _hit_by.has(who):
			_hit_by[who] = true
			level.hurt(who, Vector3(at.x - 1.0, at.y, spot.z + 0.01))
	var stop := INF
	for i in 2:
		if state.w[i * 2 + 1] == lane:
			stop = minf(stop, COLS[state.w[i * 2]] - BOX - HORN)
	if spot.x >= stop:
		spot.x = stop
		if int(state.leg) + 1 < state.lanes.size():
			_enter("bounce")
		else:
			_enter("stuck", {"hook": -1.0, "blows": 0})
	elif spot.x > 69.6:
		_enter("through", {"fails": int(state.fails) + 1, "why": "empty"})


## Stuck: the key still spins. The hook holds it, but it winds in the chain.
func _hold_key(_delta: float) -> void:
	var o: Player = level.players.orange
	if state.hook > 0.0:
		var far := _to_key(o.global_position)
		if far < NEAR or far > FAR + 2.5 or o.down:
			level.set_state(id, {"hook": -1.0, "no": int(state.no) + 1})
	if _time > STUCK[round_()] * ease_():
		_enter("back", {"hook": -1.0, "fails": int(state.fails) + 1, "why": "free"})


func _to_key(at: Vector3) -> float: return Vector2(at.x - rig.gold_at().x, at.z - rig.gold_at().z).length()


# --- Tools ---------------------------------------------------------------------------------------

func tool_mode(_who: String) -> String: return "tap" if state.mode in ["tick", "stuck"] else ""


func tool_word(who: String) -> String:
	if state.mode == "tick":
		return ("HOOK" if who == "orange" else "HAMMER") if _slide_from(who, at_(who)) >= 0 else ""
	if state.mode == "stuck":
		if who == "orange":
			return "HOOK" if state.hook < 0.0 and _to_key(at_(who)) < FAR and _to_key(at_(who)) > NEAR + 0.4 else ""
		return "HAMMER" if _to_key(at_(who)) < 3.6 else ""
	return ""


func tool_face(_who: String) -> Vector3: return heart()


## The slide somebody would make from this place (a move of Lanes), or -1.
func _slide_from(who: String, at: Vector3) -> int:
	var i := 0 if who == "orange" else 1
	var w := cell(state.w[i * 2], state.w[i * 2 + 1])
	var d := at - w
	if who == "orange": # outside of the field, in line with his weight
		if absf(d.x) < 1.15 and at.z < EDGE.position.y + 0.25:
			return 0
		if absf(d.x) < 1.15 and at.z > EDGE.end.y - 0.25:
			return 1
		return 2 if absf(d.z) < 1.25 and at.x > EDGE.end.x - 0.25 else -1
	if maxf(absf(d.x), absf(d.z)) < BOX + 0.1 or maxf(absf(d.x), absf(d.z)) > 2.9 or minf(absf(d.x), absf(d.z)) > 1.1: # right behind hers
		return -1
	if absf(d.x) > absf(d.z):
		return 5 if d.x < 0.0 else 6
	return 3 if d.z > 0.0 else 4


func tapped(who: String, at: Vector3) -> void:
	if state.mode == "tick":
		var m := _slide_from(who, at)
		if m < 0:
			return
		var n := logic().step(state.w, m)
		var bad := n.is_empty()
		if bad:
			level.event.rpc("say", id, "It can't slide that way")
		else: # nobody is run over
			var i := 0 if m < 3 else 1
			var a := cell(state.w[i * 2], state.w[i * 2 + 1])
			var b := cell(n[i * 2], n[i * 2 + 1])
			for w: String in ["orange", "coral"]:
				if w == who: # behind the weight, or outside of the field
					continue
				var p := at_(w)
				var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, Y, p.z), a, b)
				if absf(q.x - p.x) < BOX + 0.35 and absf(q.z - p.z) < BOX + 0.35 and Vector2(p.x - a.x, p.z - a.z).length() > BOX + 0.2 and (b - a).dot(p - a) > 0.0:
					level.event.rpc("say", id, "Careful, somebody is in the way!")
					bad = true
					break
		var more := {"no": int(state.no) + 1} if bad else {"w": n}
		if not bad and not state.cog.is_empty() and (n[1] != state.w[1] or n[3] != state.w[3]) and (state.cog[0] in [n[1], n[3], state.w[1], state.w[3]]): # a weight in its way that comes or goes takes the cog with it
			more["cog"] = []
		level.set_state(id, more)
	elif state.mode == "stuck":
		if who == "orange":
			if state.hook < 0.0 and _to_key(at) < FAR + 0.6 and _to_key(at) > NEAR:
				level.set_state(id, {"hook": level.clock})
		elif _to_key(at) < 4.0:
			if state.hook < 0.0:
				level.set_state(id, {"clang": int(state.clang) + 1})
			elif int(state.blows) + 1 >= blows():
				score("hit", {"hero": who, "blows": int(state.blows) + 1, "hook": -1.0})
			else:
				level.set_state(id, {"blows": int(state.blows) + 1})


## While he holds the key, it winds in his chain; at its end he can't get any further. And whoever
## stands where a weight is coming up is gently pushed aside.
func tug(who: String) -> Vector3:
	if state.mode == "tick" and _rise < 0.9:
		var p: Player = level.players[who]
		for i in 2:
			var d := p.global_position - cell(state.w[i * 2], state.w[i * 2 + 1])
			if maxf(absf(d.x), absf(d.z)) < BOX + 0.4:
				var out := Vector3(signf(d.x), 0, 0) if absf(d.x) > absf(d.z) else Vector3(0, 0, signf(d.z) if d.z != 0.0 else 1.0)
				return out * 6.0 - Vector3(p.move.x, 0, p.move.y) * Player.SPEED
	if who != "orange" or state.mode != "stuck" or state.hook < 0.0:
		return Vector3.ZERO
	return ((rig.gold_at() - at_(who)) * Vector3(1, 0, 1)).normalized() * (1.9 + 3.4 * clampf(_to_key(at_(who)) - FAR, 0.0, 1.0))


# --- For the explorers ---------------------------------------------------------------------------

func view(_p: Player, x: Vector3) -> Array:
	var dx := clampf((x.x - 63.0) * 0.10, -0.6, 0.6)
	return [Vector3(64.0 + dx, 58.6, -10.6), Vector3(64.0 + dx, 46.6, -27.4)]


func task(who: String) -> String:
	var o := who == "orange"
	match state.mode:
		"still":
			return "What stands there, all wound down?"
		"enter":
			return "Something winds it up"
		"tick":
			if _all_blocked():
				return "All lanes are blocked. Look out!"
			var n: int = state.lanes.filter(func(l): return not blocked(l)).size()
			return "A weight into %s" % ("the lit lane" if state.lanes.size() == 1 else ("every lit lane" if n > 1 else "the last lit lane"))
		"windup", "run", "bounce":
			return "Out of the red lane!"
		"through":
			return "That lane was empty"
		"stuck":
			if state.hook < 0.0:
				return "Hook the spinning key!" if o else "Orange has to hold the key"
			return "Hold on, walk away from it!" if o else "Hammer on the key!"
		"back":
			return "It broke free" if state.why == "free" and state.fails > 0 else "It walks back"
	return "Got him!"


func hint(who: String) -> String:
	if state.mode == "stuck":
		return "A spinning key throws the hammer back. Orange has to hook it from a few steps away and keep walking backwards, then Coral can hit it."
	return ("Stand outside of the field, in line with your weight: the hook pulls it all the way to your side." if who == "orange" else "Stand right behind your weight and knock it away from you.") + " A weight slides until something stops it, so one weight can be the stop for the other."


func words(who: String) -> Array:
	if state.mode == "tick" and _t > 1.5:
		if round_() == 1:
			return ["Use one weight as a stop for the other!", "tick1"]
		return ["I slide mine, you slide yours", "tick0"]
	if state.mode == "stuck" and _t > 0.8:
		return ["I hold the key, hit it!" if who == "orange" else "Hook the key, then I hit it!", "tickk"]
	return []


## Where an explorer has to stand for a slide.
func stand_for(m: int) -> Vector3:
	var i := 0 if m < 3 else 1
	var w := cell(state.w[i * 2], state.w[i * 2 + 1])
	match m:
		0: return Vector3(w.x, Y, -32.8)
		1: return Vector3(w.x, Y, -22.5)
		2: return Vector3(70.0, Y, w.z)
	var d := Lanes.way(m)
	return w - Vector3(d.x, 0, d.y) * 1.75


func _plan_way() -> Array:
	var key := [state.w, state.lanes]
	if _way_for != key:
		_way_for = key.duplicate(true)
		_way = logic().solve(state.w)
	return _way


func plan(who: String, _lead: bool) -> Array:
	var o := who == "orange"
	if state.mode == "tick":
		var way := _plan_way()
		if way.size() > 0 and way[0] >= 0:
			var i := 0 if (way[0] < 3) == o else logic().early(state.w, way, who)
			if i >= 0:
				var m: int = way[i]
				var to := stand_for(m)
				if Vector2(at_(who).x - to.x, at_(who).z - to.z).length() < 0.45 and _slide_from(who, at_(who)) == m:
					return ["tap"]
				return ["go", to, 0.3]
		return ["go", Vector3(66.6 if o else 63.4, Y, -22.4), 0.8]
	if state.mode == "stuck":
		var g := rig.gold_at()
		if o:
			if state.hook < 0.0:
				return ["tap"] if tool_word(who) != "" and _to_key(at_(who)) > 4.8 else ["go", _hook_from(5.8), 0.5]
			return ["go", _hook_from(7.4), 0.3]
		if state.hook > 0.0 and tool_word(who) != "":
			return ["tap"]
		return ["go", Vector3(g.x - 0.2, Y, g.z + (3.1 if g.z < -26.0 else -3.1)), 0.35]
	return ["go", Vector3(66.6 if o else 63.4, Y, -22.4), 0.8]


## At an angle to the beetle: its weight does not stand in between, and there is room to step back.
func _hook_from(far: float) -> Vector3:
	var g := rig.gold_at()
	var o := at_("orange")
	var up := signf(o.z - g.z) if absf(o.z - g.z) > 1.0 else (-1.0 if g.z > ROWS[1] - 0.5 else 1.0) # on the side where he is
	var z := clampf(g.z + up * far * 0.72, -33.2, -22.2)
	return Vector3(minf(g.x + sqrt(maxf(far * far - (z - g.z) * (z - g.z), 1.0)), 72.6), Y, z)


func danger(who: String) -> Array:
	var d := leave(_red, who, 0.35)
	if not d.is_empty():
		return d
	if state.mode == "run" and absf(at_(who).z - spot.z) < 1.8 and at_(who).x > spot.x - 1.0:
		return ["go", _red.way_out(at_(who), 0.6, fits)]
	if not state.cog.is_empty() and absf(at_(who).z - ROWS[state.cog[0]]) < 0.8:
		var x := cog_x()
		if not is_nan(x) and absf(at_(who).x - x) < 2.0:
			return ["hop"]
	return []


func fits(at: Vector3) -> bool:
	if not super(at):
		return false
	for i in 2:
		var w := cell(state.w[i * 2], state.w[i * 2 + 1])
		if absf(at.x - w.x) < BOX + 0.45 and absf(at.z - w.z) < BOX + 0.45:
			return false
	return true


func parking() -> Array:
	return [["go", Vector3(70.0, Y, ROWS[1])], ["go", Vector3(COLS[1], Y, -22.5)], ["go", Vector3(COLS[2], Y, -32.8)], ["go", Vector3(64.7, Y, ROWS[1])]]


func stands() -> Array: return [Vector3(COLS[0], Y, -22.6), Vector3(COLS[3], Y, -22.6), Vector3(69.9, Y, ROWS[1]), Vector3(69.9, Y, ROWS[0]), Vector3(COLS[3], Y, -32.8)]


# --- What everybody sees ------------------------------------------------------------------------------

func pose() -> String:
	match state.mode:
		"still", "asleep":
			return "sleep"
		"enter":
			return "sleep" if _t < 1.6 else ("jolt" if _t < 2.2 else "stand")
		"tick", "back":
			return "walk" if absf(_v_seen) > 0.6 else "stand"
		"windup":
			return "windup"
		"run":
			return "run"
		"bounce":
			return "rammed" if _t < 0.45 else "jolt"
		"through":
			return "run" if _t < 0.35 else ("flip" if _t < 2.4 else "stand")
		"stuck":
			return "rammed" if _t < 0.3 else ("held" if state.hook > 0.0 else "stuck")
		"hit":
			return "jolt" if _t < 0.8 else "stand"
		"home":
			return "slow" if _t < 4.6 else "sleep"
	return "stand"


var _at_seen := Vector3.ZERO
var _v_seen := 0.0


func changed(old: Dictionary, instant: bool) -> void:
	if instant:
		_rise = 1.0 if _weights_up() else 0.0
		for i in 2:
			_slide[i] = 1.0
		if state.mode in ["home", "asleep"]:
			give(_key(), CLOCK + Vector3(0, 0, 0.55), Vector3(PI * 0.5, 0, 0), true)
		return
	for i in 2: # a weight slides
		var a := cell(old.w[i * 2], old.w[i * 2 + 1]) if old.has("w") else _box[i].position
		if old.get("w", state.w).slice(i * 2, i * 2 + 2) != state.w.slice(i * 2, i * 2 + 2) and old.get("mode", "") == state.mode:
			_from[i] = a
			_slide[i] = 0.0
			Sfx.play("slab", 1.5, -6.0, a)
			Sfx.play("clang", 0.8 if i == 0 else 1.0, 0.0, a)
			if i == 0:
				Sfx.play("chain", 1.0, 0.0, a)
	if int(state.no) > int(old.get("no", 0)):
		Sfx.play("clang", 1.6, -8.0, heart())
	if int(state.clang) > int(old.get("clang", 0)):
		Sfx.play("clang", 1.3, 3.0, rig.gold_at())
		StormFx.burst(level, rig.gold_at(), [Color(1.6, 1.2, 0.5), Color(1.4, 0.8, 0.3)], 14, 2.2, 0.12)
	if state.hook > 0.0 and old.get("hook", -1.0) < 0.0:
		Sfx.play("gear_hook", 0.9, 2.0, rig.gold_at())
		Sfx.play("rope_tight", 0.9, 2.0, rig.gold_at())
	if int(state.blows) > int(old.get("blows", 0)) and state.mode == "stuck":
		_blow()
	if state.cog != old.get("cog", []) and not state.cog.is_empty():
		_cues.erase("cog")
		_cues.erase("bonk")
	if old.get("mode", "") == state.mode:
		return
	match state.mode:
		"tick":
			Sfx.play("slab", 1.0, 0.0, Vector3(64, Y, ROWS[1]))
			if round_() > 0 and state.fails == 0:
				level.toast.emit(["", "Only the middle lane now", "Two lanes again, and one is the middle"][round_()])
		"windup":
			Sfx.play("wind_up", 1.15 if state.leg == 0 else 1.5, 2.0, spot)
			if state.leg == 0:
				Sfx.play("buzz", 1.0, 2.0, spot)
		"bounce", "stuck":
			Sfx.play("ram", 1.0, 2.0, spot + Vector3(HORN, 1, 0))
			rig.knock("nod", 9.0)
			rig.knock("squash", -4.0)
			level.shake(0.42)
			StormFx.burst(level, spot + Vector3(HORN, 1.2, 0), [Color(1.8, 1.2, 0.4), Color(1.5, 0.7, 0.25)], 34, 3.6, 0.17)
			StormFx.debris(level, spot + Vector3(HORN, 0, 0), 14, 6.0)
			if state.mode == "stuck" and round_() == 0 and state.fails == 0:
				level.toast.emit("Its horn is stuck! Hook the key, then hammer")
		"through":
			Sfx.play("whoosh", 0.7, 2.0, spot)
		"hit":
			_blow()
			ring()
		"home":
			give(_key(), CLOCK + Vector3(0, 0, 0.55), Vector3(PI * 0.5, 0, 0))


func _blow() -> void:
	var g := rig.gold_at()
	Sfx.play("gear_hammer", 0.9, 3.0, g)
	Sfx.play("clang", 0.9, 3.0, g)
	StormFx.burst(level, g, [StormFx.GOLD, Color(1.8, 1.4, 0.6)], 18, 2.6, 0.15)
	rig.knock("dip", 5.0)
	rig.knock("rattle", 6.0)
	level.shake(0.2)
	var o: Player = level.players.orange
	if o.local and state.mode == "stuck":
		o.velocity += ((g - o.global_position) * Vector3(1, 0, 1)).normalized() * 5.5
	var c: Player = level.players.coral
	if c.local:
		c.press_jump()


func _weights_up() -> bool: return state.mode in ["tick", "windup", "run", "bounce", "stuck", "hit"]


func moments() -> void:
	match state.mode:
		"enter":
			if cue(0.1, "wind"):
				Sfx.play("wind_up", 0.85, 1.0, spot)
			if cue(1.6, "jolt"):
				Sfx.play("buzz", 0.9, 1.0, spot)
				rig.knock("hop", 6.0)
				rig.knock("squash", 3.0)
				level.shake(0.2)
			if cue(2.6, "bell"):
				Sfx.play("bell", 0.9, 0.0, CLOCK)
		"tick":
			for i in range(int(_t / 1.15), int(_t / 1.15) + 1):
				if i > 0 and cue(i * 1.15, "tock%d" % i):
					Sfx.play("tock", 0.8 if i % 2 else 0.95, 1.0, CLOCK)
			var left := float(state.end) - level.clock
			for i in 5:
				if left < 5.0 - i and left > 4.0 - i and cue(0.0, "last%d" % i):
					Sfx.play("tock", 1.3, 3.0, CLOCK)
			if not state.cog.is_empty():
				var t := level.clock - float(state.cog[1])
				if t < 0.5 and cue(0.0, "cog"):
					Sfx.play("clang", 1.4, -4.0, spot)
					rig.knock("hop", 4.0)
		"windup":
			if cue(0.5, "stamp"):
				rig.knock("dip", 3.0)
		"through":
			if cue(0.36, "flip"):
				Sfx.play("ram", 0.85, 1.0, spot)
				level.shake(0.35)
				StormFx.wave(level, spot, 3.0, 0.5, [Color(0.85, 0.65, 0.30), Color(0.60, 0.45, 0.25)])
			if cue(2.4, "up"):
				Sfx.play("clang", 0.9, 0.0, spot)
		"stuck":
			if cue(0.8, "whirr"):
				Sfx.play("wind_up", 1.6, 0.0, spot)
				Sfx.play("buzz", 1.15, -2.0, spot)
		"home":
			if cue(0.4, "down"):
				Sfx.play("run_down", 1.0, 2.0, spot)
			if cue(1.9, "clock"):
				Sfx.play("wind_up", 0.8, 1.0, CLOCK)
			for i in 3:
				if cue(3.0 + i * 0.95, "strike%d" % i):
					Sfx.play("bell", 0.75, 3.0, CLOCK)


func shows(delta: float) -> void:
	_v_seen = lerpf(_v_seen, Vector2(spot.x - _at_seen.x, spot.z - _at_seen.z).length() / maxf(delta, 0.001), 1.0 - exp(-12.0 * delta))
	_at_seen = spot
	rig.gaze = Vector3.INF
	(rig as TicktockRig).wound = {"still": 0.0, "asleep": 0.0, "enter": minf(_t, 1.6) * 1.6, "tick": 0.35, "windup": 0.5 + _t * 2.6, "run": 3.0, "stuck": 0.06 if state.hook > 0.0 else 1.9, "through": 2.4, "home": maxf(1.0 - _t * 0.25, 0.0)}.get(state.mode, 0.6)
	rig.charge = move_toward(rig.charge, 1.0 if state.mode in ["windup", "run"] else 0.0, delta * 2.0)
	# the weights
	_rise = move_toward(_rise, 1.0 if _weights_up() else 0.0, delta * 1.9)
	for i in 2:
		var was := _slide[i]
		_slide[i] = minf(_slide[i] + delta * 2.4, 1.0)
		var to := cell(state.w[i * 2], state.w[i * 2 + 1])
		var u := _slide[i]
		var at := _from[i].lerp(to, minf(u * u * 0.5 + u * 0.62, 1.0)) if u < 1.0 else to
		if was < 1.0 and u >= 1.0 and state.mode == "tick":
			Sfx.play("stone_hit", 1.2, -4.0, to)
			Fx.dust(level, to, 8)
		_box[i].position = at - Vector3(0, 2.0 * (1.0 - smoothstep(0.0, 1.0, _rise)), 0)
		_box[i].visible = _rise > 0.01
		_shape[i].disabled = _rise < 0.9 or u < 1.0
	# the lanes it is going to take
	for r in 3:
		var n: int = state.lanes.find(r)
		var on: bool = n >= 0 and state.mode in ["tick", "windup", "run", "bounce"]
		(_lanes[r][0] as Node3D).visible = on
		for q in 2:
			var l: Label3D = _lanes[r][1 + q]
			l.visible = on and state.mode == "tick"
			if on:
				l.text = "OK" if blocked(r) else str(n + 1)
				l.modulate = Color(0.55, 1.0, 0.65) if blocked(r) else Color(1.0, 0.95, 0.70)
	_red.fill(clampf(_t / ((1.7 if state.leg == 0 else 1.1) * ease_()), 0.0, 1.0) if state.mode == "windup" else (1.0 if state.mode == "run" else -1.0))
	if _red.visible:
		_red.put(Vector3(spot.x + 1.4, Y, ROWS[_lane()]), EAST)
	# arrows: where your weight would go from here
	var tick: bool = state.mode == "tick"
	for i in 2:
		var who: String = ["orange", "coral"][i]
		var m := _slide_from(who, at_(who)) if tick and _slide[i] >= 1.0 else -1
		var n: Array = logic().step(state.w, m) if m >= 0 else []
		_arrow[i].visible = not n.is_empty()
		if n.is_empty():
			continue
		var a := cell(state.w[i * 2], state.w[i * 2 + 1])
		var b := cell(n[i * 2], n[i * 2 + 1])
		_arrow[i].global_position = a + (b - a).normalized() * BOX
		_arrow[i].rotation.y = atan2(b.x - a.x, b.z - a.z)
		for k in 4:
			var c: Node3D = _arrow[i].get_child(k)
			var z := 0.5 + k * 0.85 + fmod(_t * 1.2, 0.85)
			c.position.z = z
			c.visible = z < a.distance_to(b) - 0.2
		(_arrow[i].get_child(4) as Node3D).position.z = a.distance_to(b) - BOX
	# the loose cog
	var x := cog_x() if tick else NAN
	var wait: bool = tick and not state.cog.is_empty() and level.clock - float(state.cog[1]) < COG_WAIT
	_strip.fill((level.clock - float(state.cog[1])) / COG_WAIT if wait else (1.0 if not is_nan(x) else -1.0))
	if _strip.visible:
		_strip.put(Vector3(58.7, Y, ROWS[state.cog[0]]), EAST)
	_cog.visible = not is_nan(x) or wait
	if _cog.visible:
		var cx := 58.8 if is_nan(x) else x
		var back := not is_nan(x) and x < _cog.global_position.x - 0.001
		_cog.global_position = Vector3(cx, Y + 0.52 + absf(sin(_t * 9.0)) * 0.05, ROWS[state.cog[0]])
		_cog.rotation.z = -(cx - 58.8) / 0.5
		if back and x < 59.0 and absf(spot.z - ROWS[state.cog[0]]) < 1.2 and not _cues.has("bonk"):
			_cues["bonk"] = true
			Sfx.play("clang", 1.1, 2.0, spot)
			rig.knock("nod", 9.0)
			rig.knock("hop", 4.0)
	# the clock on the wall
	var left := 1.0
	if tick:
		left = clampf((float(state.end) - level.clock) / (TIME[round_()] * ease_()), 0.0, 1.0)
	var goal := -TAU * (1.0 - left) if tick else 0.0
	if state.mode in ["home", "asleep"] and _t > 2.0:
		_spin += delta * (3.0 if _t < 5.0 and state.mode == "home" else 0.5)
		goal = -_spin
	_hands[0].rotation.z = lerp_angle(_hands[0].rotation.z, goal, 1.0 - exp(-10.0 * delta))
	_hands[1].rotation.z = goal / 12.0 - 0.9
	# the chain from the hook to the key
	var held: bool = state.mode == "stuck" and state.hook > 0.0
	if held:
		(level.players.orange as Player).gear_out = 0.3 # the hook stays in his hand
		_chain.span((level.players.orange as Player).avatar.gear_point(), rig.gold_at())
	else:
		_chain.visible = false


# --- Building ------------------------------------------------------------------------------------

func _build() -> void:
	_to_yaw = EAST
	rig.on_step = func(_n: int, p: Vector3, k: float): Sfx.play("step_metal", randf_range(1.05, 1.25), -12.0 + k * 3.0, p)
	var brass := Color(0.86, 0.66, 0.30)
	var b := []
	for r in 3: # the field: thin brass lines in the floor
		for c in 4:
			var at := cell(c, r)
			for s: Array in [[Vector3(0, 0, -1.40), Vector3(2.6, 0.03, 0.08)], [Vector3(-1.26, 0, 0), Vector3(0.08, 0.03, 2.9)]]:
				b.append([at + s[0] + Vector3(0, 0.02, 0), s[1], brass.darkened(0.35)])
	b.append([Vector3(63.8, Y + 0.02, EDGE.end.y), Vector3(10.4, 0.04, 0.14), brass])
	b.append([Vector3(63.8, Y + 0.02, EDGE.position.y), Vector3(10.4, 0.04, 0.14), brass])
	for x: float in [EDGE.position.x, EDGE.end.x]:
		b.append([Vector3(x, Y + 0.02, EDGE.get_center().y), Vector3(0.14, 0.04, 8.7), brass])
	add_child(Vox.node(b, 0.0))
	for i in 2:
		var w := AnimatableBody3D.new()
		w.sync_to_physics = false
		w.collision_layer = Level.THIN
		w.collision_mask = 0
		w.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var col: Color = Props.who_color(["orange", "coral"][i])
		var q := [[Vector3(0, 0.72, 0), Vector3(1.58, 1.10, 1.58), col], [Vector3(0, 0.12, 0), Vector3(1.70, 0.24, 1.70), brass.darkened(0.25)], [Vector3(0, 1.34, 0), Vector3(1.66, 0.18, 1.66), brass.lightened(0.15)]]
		for e: Array in [[-0.72, -0.72], [0.72, -0.72], [-0.72, 0.72], [0.72, 0.72]]:
			q.append([Vector3(e[0], 0.72, e[1]), Vector3(0.24, 1.2, 0.24), brass])
		if i == 0: # a ring for the hook
			for k in 10:
				var a := TAU * k / 10.0
				q.append([Vector3(cos(a) * 0.40, 1.80 + sin(a) * 0.40, 0), Vector3(0.18, 0.18, 0.16), Gear.STEEL])
		else: # an anvil plate for the hammer
			q.append([Vector3(0, 1.52, 0), Vector3(1.0, 0.20, 1.0), Gear.STEEL])
			q.append([Vector3(0, 0.72, 0), Vector3(1.64, 0.26, 1.64), Color(1, 0.96, 0.90)])
		w.add_child(Vox.node(q, 0.04))
		var s := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.7, 4.0, 1.7)
		s.shape = box
		s.position.y = 2.0
		s.disabled = true
		w.add_child(s)
		w.position = cell(0, 1)
		add_child(w)
		_box.append(w)
		_shape.append(s)
		var ar := Node3D.new()
		for k in 4:
			ar.add_child(Vox.node([[Vector3(0, 0.05, 0.16), Vector3(0.22, 0.05, 0.22), BLUE, true], [Vector3(0.18, 0.05, 0), Vector3(0.22, 0.05, 0.22), BLUE, true], [Vector3(-0.18, 0.05, 0), Vector3(0.22, 0.05, 0.22), BLUE, true], [Vector3(0.36, 0.05, -0.16), Vector3(0.22, 0.05, 0.22), BLUE, true], [Vector3(-0.36, 0.05, -0.16), Vector3(0.22, 0.05, 0.22), BLUE, true]], 0.0))
		var g := []
		for e: Array in [[-0.85, 0, 0.10, 1.8], [0.85, 0, 0.10, 1.8], [0, -0.85, 1.8, 0.10], [0, 0.85, 1.8, 0.10]]:
			g.append([Vector3(e[0], 0.05, e[1]), Vector3(e[2], 0.05, e[3]), Color(0.75, 0.90, 1.0), true])
		ar.add_child(Vox.node(g, 0.0))
		_arrow.append(loose(ar))
	for r in 3: # a frame round a lane, and its number at both ends
		var f := []
		for z: float in [-1.30, 1.30]:
			f.append([Vector3(63.8, Y + 0.05, ROWS[r] + z), Vector3(10.2, 0.05, 0.16), Color(1.0, 0.92, 0.62), true])
		for x: float in [58.75, 68.85]:
			f.append([Vector3(x, Y + 0.05, ROWS[r]), Vector3(0.16, 0.05, 2.6), Color(1.0, 0.92, 0.62), true])
		var n := Vox.node(f, 0.0)
		add_child(n)
		var row := [n]
		for x: float in [59.0, 69.9]:
			var l := Glyphs.label("1", 1.5)
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.position = Vector3(x, Y + 1.1, ROWS[r] - 0.9)
			add_child(l)
			row.append(l)
		_lanes.append(row)
	_red = red(Warn.lane(1.30, 13.6))
	_strip = red(Warn.lane(0.50, 11.4))
	var t := [[Vector3.ZERO, Vector3(0.62, 0.62, 0.26), brass], [Vector3.ZERO, Vector3(0.30, 0.30, 0.34), brass.darkened(0.4)]]
	for k in 8:
		var a := TAU * k / 8.0
		t.append([Vector3(cos(a), sin(a), 0) * 0.42, Vector3(0.24, 0.24, 0.24), brass.darkened(0.12)])
	_cog = Vox.node(t, 0.03)
	loose(_cog)
	# the clock: its hand shows how long there is
	var c := []
	for k in 24:
		var a := TAU * k / 24.0
		c.append([Vector3(cos(a), sin(a), 0) * 2.05, Vector3(0.56, 0.56, 0.44), brass.darkened(0.10 * (k % 2))])
	for y in range(-7, 8):
		var half := sqrt(maxf(1.95 * 1.95 - y * 0.27 * y * 0.27, 0.0))
		c.append([Vector3(0, y * 0.27, -0.04), Vector3(half * 2.0, 0.28, 0.2), Color(0.95, 0.91, 0.80)])
	for k in 12:
		var a := TAU * k / 12.0
		c.append([Vector3(sin(a), cos(a), 0) * 1.62 + Vector3(0, 0, 0.09), Vector3(0.16, 0.34 if k % 3 == 0 else 0.18, 0.08), Color(0.25, 0.17, 0.14)])
	var dial := Vox.node(c, 0.03)
	dial.position = CLOCK
	add_child(dial)
	for k in 2:
		var h := Node3D.new()
		h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		h.position = CLOCK + Vector3(0, 0, 0.20 + 0.06 * k)
		h.add_child(Vox.node([[Vector3(0, 0.68 if k == 0 else 0.42, 0), Vector3(0.14, 1.36 if k == 0 else 0.84, 0.07), Color(0.80, 0.16, 0.14) if k == 0 else Color(0.22, 0.15, 0.13)], [Vector3.ZERO, Vector3(0.32, 0.32, 0.10), brass.darkened(0.2)]], 0.02))
		add_child(h)
		_hands.append(h)
	_chain = Links.new()
	add_child(_chain)


static func _key() -> Array:
	var g := Color(1.0, 0.77, 0.24)
	return [[Vector3(0, 0, 0), Vector3(0.24, 0.8, 0.24), g.darkened(0.1)], [Vector3(0.42, 0.55, 0), Vector3(0.66, 0.60, 0.20), g], [Vector3(-0.42, 0.55, 0), Vector3(0.66, 0.60, 0.20), g], [Vector3(0.42, 0.55, 0), Vector3(0.26, 0.22, 0.24), g.darkened(0.45)], [Vector3(-0.42, 0.55, 0), Vector3(0.26, 0.22, 0.24), g.darkened(0.45)]]
