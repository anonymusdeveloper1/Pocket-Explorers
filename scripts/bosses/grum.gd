class_name Grum
extends Boss
## The last boss, the stone giant on top of the Sleeping Giant. The sun disc on his chest is far too
## high to reach, so you climb up to him, on stones that light lifts out of the floor. Orange holds
## his blade into a strip of evening sun and sends the light to one of two crystals: all stones with
## the sign of that crystal rise. When the light leaves them they tremble for a while and sink.
## Coral hops from one to the next, and beside his chest her hook pulls at the disc, as long as
## Orange keeps the light on it. After every round the rock under him rises and the way gets longer.
## He jumps so that a crack runs to whoever stands on the floor, and his fist smashes the stone
## beside him. In the last round he covers the disc, and only takes his arms away to strike.

const Y := 46.0
const SIZE := 1.38
const HOME := Vector3(64.0, Y, -31.5)
const BACK := -34.0 ## the summit goes back further here
const COL := Stairs.COL ## the stones, left and right of him
const ROW := [-27.7, -25.3]
const HALF := 0.95
const DEEP := 5.2 ## how long a stone is
const SUN := Rect2(60.4, -23.9, 7.2, 1.6) ## the strip of evening sun
const CRYSTAL := [Vector3(55.6, 49.3, -23.4), Vector3(72.4, 49.3, -23.4)]
const SIGN := [0, 1] ## the two light signs of this world, see Crag.SIGNS
const LIFT := [1.7, 1.6, 1.9]
const REST := [5.6, 5.0, 4.6]
const GRACE := [2.6, 2.3, 2.0] ## seconds a stone stays without light
const PULL := [0.7, 1.1, 0.9]
const BROKEN := 3.0 ## seconds a smashed stone stays down
const FIGHT := ["stand", "lift", "blow"]
const ROCK := Color(0.70, 0.68, 0.58)
const MOSS := Color(0.40, 0.60, 0.28)

var sets: Array = [] ## the stones of each round, see Stairs.draw
var _body_: Array[AnimatableBody3D] = [] ## a place for a stone each: left and right, 3 columns, 2 rows
var _shape: Array[CollisionShape3D] = []
var _look: Array = [] ## [all of it, sign 0, sign 1]
var _ghost: Array[MeshInstance3D] = [] ## how high it will be
var _high: Array[float] = []
var _ped := 0.0 ## how high the rock under him is
var _rock: AnimatableBody3D
var _lanes: Array[Warn] = []
var _spot_: Warn
var _gems: Array[MeshInstance3D] = []
var _rays: Array[MeshInstance3D] = [] ## blade to crystal, then crystal to the stones
var _sunny: Node3D
var _chain: Links
var _heap: Node3D
var _runes: Array[Node3D] = []
var _last := -1 ## host: the sign Orange chose last
var _cool := 0.0
var _pull_t := 0.0
var _struck := false
var _step: Array = ["wait"] ## the companion's last one, while Coral is in the air
var _shine: Array = ["wait"] ## the same for Orange
var _from := -1 ## host: the last raised stone Coral stood on, or -1 for the floor
var _dark: Array = [] ## host: how long each stone has been without light
var _ways := {}
var _lit_was := -1
var _hum := 0.0


static func first() -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "hero": "", "why": "", "stones": [], "up": [], "fade": [], "broken": [], "lit": -1, "hand": "", "at": -1, "marks": [], "pull": -1.0}


static func draw_sets(r: RandomNumberGenerator) -> Array: return range(3).map(func(i): return Stairs.draw(i, r))


## What belongs to a round at its beginning.
static func fresh(stones: Array) -> Dictionary:
	return {"stones": stones, "up": stones.map(func(_s): return 0), "fade": stones.map(func(_s): return -1.0), "broken": stones.map(func(_s): return 0.0), "lit": -1, "hand": "", "at": -1, "marks": [], "pull": -1.0}


func _init() -> void:
	super()
	title = "Grum"


func _make() -> BossRig:
	var r := GrumRig.new()
	r.size = SIZE
	return r


func _build_bulk() -> void:
	var b := BoxShape3D.new() # nobody gets onto his rock
	b.size = Vector3(4.9, 11.0, 4.1)
	_bump(b, Vector3(0, 4.0, -0.05))
	_bulk.get_child(-1).set_meta("only", ["enter", "stand", "lift", "blow", "hit", "grow", "home"])
	var s := BoxShape3D.new()
	s.size = Vector3(3.6, 4.6, 3.2)
	_bump(s, Vector3(0, 2.3, 0.5))
	_bulk.get_child(-1).set_meta("only", ["still", "asleep"])
	for h: String in ["HandL", "HandR"]:
		_bump_bone(h, 0.46, Vector3(0, -0.3, 0))


func helpless() -> bool: return state.pull > 0.0 and state.mode in FIGHT or state.mode == "hit" and _t < 1.4
func drowsy() -> bool: return state.mode == "home" and _t > 3.4
func heart() -> Vector3: return spot + Vector3(0, 3.4, 0)
func at_(who: String) -> Vector3: return level.players[who].global_position


# --- The stones ----------------------------------------------------------------------------------

func logic() -> Stairs:
	var l := Stairs.new()
	l.cfg = {"stones": state.stones, "top": round_() + 2}
	return l


static func slot(s: Array) -> int: return (0 if s[0] < 0 else 6) + int(s[1]) + int(s[2]) * 3
static func place_(k: int) -> Vector3: return Vector3(HOME.x + (-1.0 if k < 6 else 1.0) * float(COL[k % 3]), Y, ROW[(k % 6) / 3])
func platform_n(k: int) -> Node3D: return _body_[k]


## Middle of the top of a stone.
func top_of(i: int) -> Vector3:
	var k := slot(state.stones[i])
	return place_(k) + Vector3(0, _high[k], 0)


func is_up(i: int) -> bool: return _high[slot(state.stones[i])] > float(state.stones[i][3]) - 0.12


## The stone an explorer stands on, once it stands out of the floor, or -1.
func on_stone(who: String) -> int:
	var p: Player = level.players[who]
	if not p.grounded():
		return -1
	for i in state.stones.size():
		var t := top_of(i)
		var d := p.global_position - t
		if t.y > Y + 0.25 and absf(d.x) < HALF + 0.3 and absf(d.z) < HALF + 0.3 and absf(d.y) < 0.45:
			return i
	return -1


## A stone does not lift anybody.
func _taken(i: int) -> bool:
	var a := place_(slot(state.stones[i]))
	return ["orange", "coral"].any(func(w): return absf(place_of(w).x - a.x) < HALF + 0.3 and absf(place_of(w).z - a.z) < HALF + 0.3)


func sunny(at: Vector3) -> bool: return SUN.grow(0.15).has_point(Vector2(at.x, at.z)) and at.y < Y + 1.6


## Can the hook get hold of the disc now? In the last round he covers it.
func open_() -> bool: return state.mode == "lift" or round_() < 2


func _at_chest() -> int:
	var i := on_stone("coral")
	return i if i >= 0 and logic().chest(i) and is_up(i) else -1


# --- Host: the rules -----------------------------------------------------------------------------

func steps(delta: float) -> void:
	_to_yaw = 0.0
	if state.mode in FIGHT:
		_light()
		if _pulls(delta):
			return
	match state.mode:
		"enter":
			if _time > 3.7:
				_cool = 3.0
				_enter("stand", {} if state.stones == sets[round_()] else fresh(sets[round_()]))
		"stand":
			spot.y = Y + _ped
			_cool -= delta
			if _at_chest() >= 0: # that is too close for him
				_cool = minf(_cool, 1.3)
			if _cool <= 0.0 and state.pull < 0.0:
				_lift()
		"lift":
			var time: float = LIFT[round_()] * ease_()
			if state.hand == "": # he jumps
				spot.y = Y + _ped + sin(clampf((_time - time + 0.5) / 0.5, 0.0, 1.0) * PI) * 0.95
			if _time > time:
				_struck = false
				_enter("blow")
		"blow":
			spot.y = Y + _ped
			if not _struck and _time > 0.13:
				_struck = true
				_strike()
			if _time > 1.2 and state.mode == "blow":
				_cool = REST[round_()]
				_enter("stand", {"hand": "", "at": -1, "marks": []})
		"hit":
			spot.y = Y + _ped
			if _time > 2.1:
				var n := fresh(sets[round_()])
				_enter("home" if state.hp <= 0 else "grow", {} if state.hp <= 0 else n)
		"grow":
			spot.y = Y + _ped
			if _time > 2.6:
				_cool = 3.4
				_enter("stand")
		"home":
			spot.y = Y + _ped
			if _time > 5.0 and _ped < 0.01:
				_enter("asleep")


## The light lifts stones, and lets them sink again a while after it has left them.
func _light() -> void:
	var o: Player = level.players.orange
	var l := -1
	if o.tool_on and sunny(o.global_position):
		if o.tool_dir != 0:
			_last = 0 if o.tool_dir < 0 else 1
		l = _last
	var up: Array = state.up.duplicate()
	var fade: Array = state.fade.duplicate()
	var more := {}
	var dt := get_physics_process_delta_time()
	if _dark.size() != up.size():
		_dark = up.map(func(_u): return 0.0)
	if level.players.coral.grounded():
		var on := on_stone("coral")
		if on < 0 or is_up(on):
			_from = on
	var air: bool = not level.players.coral.grounded()
	for i in up.size():
		if level.clock < float(state.broken[i]):
			fade[i] = -1.0
		elif int(state.stones[i][4]) == l:
			fade[i] = -1.0
			_dark[i] = maxf(float(_dark[i]) - dt * 0.5, 0.0) # it recovers slowly
			if up[i] == 0 and _high[slot(state.stones[i])] < 0.05 and not _taken(i):
				up[i] = 1
				_dark[i] = 0.0
			elif up[i] == 1 and not is_up(i) and _taken(i) and not logic().near(_from, i): # nobody rides up on it
				up[i] = 0
		elif up[i] == 1 and l >= 0 and i != _from and not (air and logic().near(_from, i)): # the light has gone to the other sign: only the stone she stands on, or is jumping to, waits; so flicking to and fro does not keep all of them up
			up[i] = 0
			fade[i] = -1.0
		elif up[i] == 1:
			_dark[i] = float(_dark[i]) + dt
			if float(fade[i]) < 0.0:
				fade[i] = level.clock - float(_dark[i])
			elif float(_dark[i]) > float(GRACE[round_()]) * ease_():
				up[i] = 0
				fade[i] = -1.0
				if on_stone("coral") == i:
					more = {"fails": int(state.fails) + 1, "why": "dark"}
	if l != int(state.lit) or up != state.up or fade != state.fade:
		more.merge({"lit": l, "up": up, "fade": fade})
		level.set_state(id, more)


## Coral pulls at the disc. It only gives way while there is light on her stone. True when it did.
func _pulls(delta: float) -> bool:
	var c: Player = level.players.coral
	var i := _at_chest()
	var on := c.tool_on and i >= 0 and open_()
	if on != (float(state.pull) > 0.0):
		_pull_t = 0.0
		level.set_state(id, {"pull": level.clock if on else -1.0})
	if not on:
		return false
	if int(state.stones[i][4]) == int(state.lit):
		_pull_t += delta
	if _pull_t < float(PULL[round_()]):
		return false
	_pull_t = 0.0
	_last = -1
	var none := fresh(state.stones)
	none["hero"] = "coral"
	score("hit", none)
	return true


func _lift() -> void:
	var i := _at_chest()
	if i < 0: # also when she is just hopping on that stone
		for q in state.stones.size():
			var d := place_of("coral") - top_of(q)
			if logic().chest(q) and is_up(q) and absf(d.x) < HALF + 0.3 and absf(d.z) < HALF + 0.3 and d.y > -0.3 and d.y < 1.8:
				i = q
	var marks := [at_("orange")]
	if round_() > 0 and at_("coral").y < Y + 0.6:
		marks.append(at_("coral"))
	_enter("lift", {"hand": "" if i < 0 else ("r" if state.stones[i][0] < 0 else "l"), "at": i, "marks": marks.map(func(m): return Vector3(m.x, Y, maxf(m.z, -26.0)))})


## The blow has landed: on the stone beside him, and along the cracks in the floor.
func _strike() -> void:
	var more := {}
	if int(state.at) >= 0:
		var i: int = state.at
		if _over("coral", i):
			level.hurt("coral", spot)
			more = {"fails": int(state.fails) + 1, "why": "fist"}
		var up: Array = state.up.duplicate()
		var broken: Array = state.broken.duplicate()
		up[i] = 0
		broken[i] = level.clock + BROKEN
		more.merge({"up": up, "broken": broken})
	if not more.is_empty():
		level.set_state(id, more)
	for who: String in ["orange", "coral"]:
		if place_of(who).y < Y + 0.5 and _lanes.slice(0, state.marks.size()).any(func(w): return strikes(w, who)):
			level.hurt(who, at_(who) - Vector3(0, 0, 1))


func _over(who: String, i: int) -> bool:
	var d := place_of(who) - top_of(i)
	return absf(d.x) < HALF + 0.1 and absf(d.z) < HALF + 0.1 and d.y > -0.3 and d.y < 1.0


# --- Tools ---------------------------------------------------------------------------------------

func tool_mode(who: String) -> String:
	if not state.mode in FIGHT:
		return ""
	if who == "orange":
		return "hold" if sunny(at_(who)) else ""
	return "hold" if _at_chest() >= 0 and open_() else ""


func tool_word(who: String) -> String:
	if tool_mode(who) == "":
		return ""
	return "LIGHT" if who == "orange" else "HOOK"


func tool_sides(who: String) -> bool: return who == "orange" and state.mode in FIGHT


func tool_face(who: String) -> Vector3:
	if who == "coral":
		return rig.gold_at()
	return CRYSTAL[state.lit] if state.lit >= 0 else HOME


# --- For the explorers ---------------------------------------------------------------------------

func view(_p: Player, x: Vector3) -> Array:
	var dx := clampf((x.x - 64.0) * 0.10, -0.6, 0.6)
	if state.mode in ["home", "asleep"]: # and there lies the big one, with the sun on his forehead
		return [Vector3(69.0 + dx, 56.0, -7.0), Vector3(72.5 + dx, 50.8, -30.0)]
	return [Vector3(64.0 + dx, 53.7 + _ped * 0.55, -10.4 + _ped * 0.75), Vector3(64.0 + dx, 48.7 + _ped * 0.62, -27.5)]


func task(who: String) -> String:
	var o := who == "orange"
	match state.mode:
		"still":
			return "A heap of old stones, full of moss"
		"enter":
			return "The heap stands up!"
		"stand", "lift", "blow":
			if not o:
				if state.pull > 0.0:
					return "Pull! Hold on!"
				if _at_chest() >= 0:
					return "Hook the sun disc!" if open_() else "He covers the disc. Wait for his fist!"
				if on_stone(who) >= 0:
					return "Up to the next stone!"
				for i in state.stones.size():
					if int(state.stones[i][4]) == int(state.lit) and int(state.up[i]) == 0 and level.clock > float(state.broken[i]) and _taken(i):
						return "Step off, then it can rise"
				return "Hop onto a stone that rises"
			if not sunny(at_(who)):
				return "Stand in the strip of sunlight"
			if _at_chest() >= 0:
				return "Keep her stone lit!"
			return "Light the sign of her next stone"
		"hit":
			return "He staggers!"
		"grow":
			return "The rock lifts him higher"
	return "Good night, Grum"


func hint(who: String) -> String:
	if round_() == 2:
		return "Only one side leads all the way up, the other one has a gap. He covers the disc and only opens his arms when he lifts his fist: stand beside him, wait for that, and pull before the fist comes down."
	return "Hold LIGHT and push the stick to the crystal with the sign of her next stone. Change only when she stands on one stone and the next has the other sign." if who == "orange" else "You can jump up one step at a time. Look which sign the next stone has and tell your friend. Without light a stone trembles for a moment and then sinks."


func words(who: String) -> Array:
	if state.mode == "stand" and _t > 1.0:
		if who == "coral":
			return ["Light the sign of my next stone!", "grum1"] if round_() < 2 else ["I wait beside him until he lifts his fist", "grum3"]
		return ["I light the way, you hop up to him!", "grum2"]
	if state.mode == "lift" and state.pull > 0.0 and round_() == 2:
		return ["Keep the light on, I have it!" if who == "coral" else "I hold the light, pull!", "grum4"]
	return []


## All ways up from here, remembered until the stones change.
func _ways_from(at: int) -> Array:
	var key := [state.stones, at]
	if not _ways.has(key):
		if _ways.size() > 40:
			_ways.clear()
		_ways[key] = logic().ways(at)
	return _ways[key]


## The next stone on her way up, or -1. If there are several ways: the one that is lit, then the nearest.
func next_stone(at: int) -> int:
	var best := -1
	var cost := 1e9
	for w: Array in _ways_from(at):
		if w.is_empty():
			return -1
		var a := place_(slot(state.stones[w[0]]))
		var d := Vector2(a.x - at_("coral").x, a.z - at_("coral").z).length() - (6.0 if int(state.stones[w[0]][4]) == int(state.lit) else 0.0)
		if d < cost:
			cost = d
			best = w[0]
	return best


func plan(who: String, _lead: bool) -> Array:
	if not state.mode in FIGHT:
		return ["go", Vector3(63.0, Y, -23.1), 0.4] if who == "orange" else ["go", Vector3(65.4, Y, -22.4), 0.5]
	var c: Player = level.players.coral
	var at := on_stone("coral")
	if who == "orange":
		if not c.grounded(): # she is just jumping
			return _shine
		_shine = _light_for(at, who)
		return _shine
	if not c.grounded():
		return _step
	_step = _climb(at)
	return _step


func _light_for(at: int, who: String) -> Array:
	if not sunny(at_(who)) or absf(at_(who).x - 64.0) > 2.9:
		return ["go", Vector3(clampf(at_(who).x, 61.8, 66.2), Y, -23.1), 0.3]
	var want: int = state.lit
	if at >= 0 and logic().chest(at):
		want = state.stones[at][4]
	else:
		var n := next_stone(at)
		if n < 0: # there it does not go on
			n = next_stone(-1)
		want = state.stones[n][4] if n >= 0 else -1
	return ["keep", -1 if want == 0 else 1] if want >= 0 else ["wait"]


func _climb(at: int) -> Array:
	if at >= 0 and logic().chest(at):
		return ["keep", 0] if tool_mode("coral") == "hold" else ["wait"]
	var n := next_stone(at)
	if n < 0:
		n = next_stone(-1)
		return ["go", _foot(n), 0.4] if n >= 0 else ["wait"]
	if is_up(n) and int(state.at) != n:
		return ["leap", top_of(n)]
	return ["go", top_of(at), 0.35] if at >= 0 else ["go", _foot(n), 0.35]


## Where she waits for the first stone: in front of it, but not on it.
func _foot(i: int) -> Vector3: return place_(slot(state.stones[i])) + Vector3(0, 0, HALF + 0.8)


func danger(who: String) -> Array:
	var at := at_(who)
	if state.mode != "lift":
		return []
	var left: float = LIFT[round_()] * ease_() - _t
	if at.y < Y + 0.6:
		for k in state.marks.size():
			var w := _lanes[k]
			if w.visible and w.has(at, 0.3):
				if who == "orange": # inside of the sun
					if _at_chest() >= 0 and state.pull > 0.0 and level.clock - float(state.pull) + left > float(PULL[round_()]) + 0.1:
						return [] # she has it in a moment
					var to := at
					for x: float in [1.35, -1.35, 1.8, -1.8, 2.3, -2.3]:
						if absf(state.marks[k].x + x - 64.0) < 2.9:
							to = Vector3(state.marks[k].x + x, Y, -23.1)
							break
					return ["go", to]
				return ["go", w.way_out(at, 0.6, fits)]
	elif who == "coral" and int(state.at) >= 0 and on_stone(who) == int(state.at):
		var need: float = float(PULL[round_()]) + 0.05
		if state.pull > 0.0:
			need = float(PULL[round_()]) - (_pull_t if level.is_host() else level.clock - float(state.pull))
		if int(state.stones[state.at][4]) != int(state.lit): # without light it does not give way
			need += 0.1
		if need + 0.12 < left:
			return []
		for i in state.stones.size(): # back to the stone before it, or down
			if logic().near(i, state.at) and is_up(i) and int(state.stones[i][3]) == int(state.stones[state.at][3]) - 1:
				return ["leap", top_of(i)]
		return ["go", Vector3(64.0 + (at.x - 64.0) * 0.25, Y, -25.6)]
	return []


func parking() -> Array:
	var c := place_(slot(state.stones[1])) if state.stones.size() > 1 else HOME
	return [["go", Vector3(64.0, Y, -23.1)], ["keep", Vector3(63.0, Y, -23.1), -1], ["keep", Vector3(65.0, Y, -23.1), 1], ["go", Vector3(64.0, Y, -25.6)], ["keep", c]]


func stands() -> Array: return [Vector3(61.0, Y, -23.1), Vector3(67.0, Y, -23.1), Vector3(57.0, Y, -23.7), Vector3(71.0, Y, -23.7)]


# --- What everybody sees ------------------------------------------------------------------------------

func pose() -> String:
	match state.mode:
		"still":
			return "heap"
		"asleep":
			return "nap"
		"enter":
			return "heap" if _t < 1.1 else ("wake" if _t < 2.7 else "stand")
		"stand":
			if state.pull > 0.0:
				return "pulled"
			if round_() == 2:
				return "shield"
			var x: float = at_("coral").x - spot.x # he bends down to where she is climbing about
			return "stand" if fmod(_t, 4.6) < 1.6 or absf(x) < 1.6 else ("peer_l" if x > 0.0 else "peer_r")
		"lift":
			if state.hand != "":
				return "fist_up_" + str(state.hand)
			return "leap" if _t > float(LIFT[round_()]) * ease_() - 0.5 else "crouch"
		"blow":
			if state.hand != "":
				return "blow_" + str(state.hand) if _t < 0.85 else "stand"
			return "crouch" if _t < 0.45 else "stand"
		"hit":
			return "pulled" if _t < 1.2 else "stand"
		"grow":
			return "wake" if _t > 0.4 and _t < 1.7 else "stand"
		"home":
			return "look_down" if _t < 1.5 else ("yawn" if _t < 3.4 else ("sit" if _t < 4.1 else "nap"))
	return "stand"


## How high the rock under him has to be.
func _ped_goal() -> float:
	if state.mode in ["still", "enter", "home", "asleep"]:
		return 0.0
	return float(clampi(2 - int(state.hp), 0, 2)) if state.mode == "hit" else float(round_())


func _physics_process(delta: float) -> void:
	super(delta)
	var was := _ped
	_ped = move_toward(_ped, _ped_goal(), delta * (0.62 if state.mode == "home" else 0.75))
	if was != _ped:
		_rock.position.y = Y + _ped - 0.03 # not exactly in the plane of the ground
	var in_use := {}
	for i in state.stones.size():
		in_use[slot(state.stones[i])] = i
	for k in _body_.size():
		var i: int = in_use.get(k, -1)
		var goal := float(state.stones[i][3]) if i >= 0 and int(state.up[i]) == 1 else 0.0
		if _high[k] < goal:
			_high[k] = move_toward(_high[k], goal, delta * goal / 0.45)
		elif _high[k] > goal:
			_high[k] = move_toward(_high[k], goal, delta * (13.0 if i >= 0 and level.clock < float(state.broken[i]) else 1.9))
		_body_[k].position.y = Y + _high[k] + (0.03 if i >= 0 else -0.10)
		_body_[k].visible = i >= 0 or _high[k] > 0.01
		_shape[k].disabled = not _body_[k].visible
		var shake := 0.0 # without light it trembles, more and more
		if i >= 0 and float(state.fade[i]) > 0.0:
			shake = 0.012 + 0.030 * clampf((level.clock - float(state.fade[i])) / float(GRACE[round_()]), 0.0, 1.0)
		elif i >= 0 and int(state.stones[i][4]) == int(state.lit) and int(state.up[i]) == 0:
			shake = 0.02
		(_look[k][0] as Node3D).position = Vector3(sin(level.clock * 71.0 + k), 0, cos(level.clock * 63.0 + k)) * shake


func changed(old: Dictionary, instant: bool) -> void:
	if instant:
		_ped = _ped_goal()
		_rock.position.y = Y + _ped - 0.03
		if level.is_host() and not state.has("_at"):
			spot.y = Y + _ped
		for k in _high.size():
			_high[k] = 0.0
		for i in state.stones.size():
			_high[slot(state.stones[i])] = float(state.stones[i][3]) if int(state.up[i]) == 1 else 0.0
		_last = -1
		_cool = 3.0
		_pull_t = 0.0
		_step = ["wait"]
		_shine = ["wait"]
		_from = -1
		_dark = []
		_dress()
		if state.mode in ["home", "asleep"]:
			give(_disc(), (level as Giant).brow(), Vector3.ZERO, true, _pin_disc)
		return
	if int(state.fails) > int(old.get("fails", 0)) and int(state.fails) < 3:
		level.toast.emit({"dark": "Her stone was too long without light", "fist": "Pull before the fist falls, or hop back"}.get(state.why, ""))
	if state.stones != old.get("stones", []):
		_dress()
	var rose := false
	for i in mini(state.up.size(), old.get("up", []).size()):
		var at := top_of(i)
		if int(state.up[i]) > int(old.up[i]):
			if not rose:
				Sfx.play("stone_out", randf_range(0.92, 1.02), 0.0, at)
				Sfx.play("stone_on", 1.0, -5.0, at)
			rose = true
			Fx.dust(level, place_(slot(state.stones[i])) + Vector3(0, 0, HALF), 8)
		elif int(state.up[i]) < int(old.up[i]) and state.mode in FIGHT:
			if level.clock < float(state.broken[i]):
				_smash(i)
			else:
				Sfx.play("stone_in", 0.85, 0.0, at)
	if int(state.lit) != int(old.get("lit", -1)):
		if state.lit >= 0:
			Sfx.play("beam", 1.0 if state.lit == 0 else 1.12, -4.0, CRYSTAL[state.lit])
			Sfx.play("light_on", 0.9 if state.lit == 0 else 1.0, 0.0, CRYSTAL[state.lit])
			StormFx.glare(level, CRYSTAL[state.lit] + Vector3(0, 0, 0.6), Glyphs.COLORS[SIGN[state.lit]], 3.0, 6.0, 0.3)
		else:
			Sfx.play("light_off", 0.9, -4.0, CRYSTAL[maxi(int(old.get("lit", 0)), 0)])
	if state.pull > 0.0 and old.get("pull", -1.0) < 0.0:
		Sfx.play("gear_hook", 1.0, 2.0, rig.gold_at())
		Sfx.play("rope_tight", 0.95, 2.0, rig.gold_at())
		Sfx.play("grum_strain", 1.0, 0.0, heart())
		rig.knock("nod", 5.0)
	if old.get("mode", "") == state.mode:
		return
	match state.mode:
		"lift":
			Sfx.play("grum_grumble", 1.0, 0.0, heart())
			if round_() == 2 and state.fails == 0 and int(state.at) >= 0:
				level.toast.emit("Now! The disc is free")
		"hit":
			ring()
			Sfx.play("grum_oh", 1.0, 2.0, heart())
			Sfx.play("chain", 1.0, 0.0, rig.gold_at())
		"grow":
			Sfx.play("grum_grumble", 0.86, 3.0, heart())
			level.toast.emit(["", "He stands higher now. One more stone!", "Only one side leads up. And he covers the disc"][round_()])
		"home":
			give(_disc(), (level as Giant).brow(), Vector3.ZERO, false, _pin_disc)


## On the forehead of the big giant it moves along when he breathes.
func _pin_disc(_now: bool) -> void:
	if is_instance_valid(_prize):
		_prize.reparent((level as Giant)._head)
		_prize.position = (level as Giant).brow() - Giant.FACE


func _smash(i: int) -> void:
	var at := place_(slot(state.stones[i]))
	var top := at + Vector3(0, float(state.stones[i][3]), 0)
	StormFx.debris(level, top, 30, 8.5)
	StormFx.burst(level, top, [Color(1.5, 1.2, 0.8), Color(1.2, 0.8, 0.5)], 18, 3.0, 0.18)
	StormFx.wave(level, at + Vector3(0, 0.05, 0), 3.0, 0.7, EARTH)
	Sfx.play("eagle_slam", 0.85, 2.0, top)
	Sfx.play("stone_hit", 0.7, 3.0, top)
	level.shake(0.5)


func moments() -> void:
	match state.mode:
		"enter":
			for i in 5:
				if cue(0.05 + i * 0.2, "tremble%d" % i):
					Sfx.play("stone_hit", 0.55 + i * 0.05, -6.0 + i, spot)
					Fx.dust(level, spot + Vector3(randf_range(-2, 2), 2.0, randf_range(0, 2)), 9)
					level.shake(0.06 + 0.03 * i)
					rig.knock("tilt", 0.8 if i % 2 else -0.8)
			if cue(1.1, "up"):
				Sfx.play("grum_grumble", 0.80, 5.0, heart())
				StormFx.debris(level, spot + Vector3(0, 2.6, 0), 40, 8.0)
				StormFx.wave(level, spot, 5.0, 1.1, [MOSS, MOSS.darkened(0.2)])
				level.shake(0.45)
			if cue(2.7, "stomp"):
				slam(spot + Vector3(0, 0, 1.4), 0.9)
				rig.thump(0.8)
			for i in 4:
				if cue(2.2 + i * 0.22, "rune%d" % i):
					Sfx.play("light_on", 0.8 + i * 0.1, -5.0, Vector3(64 + (i - 1.5) * 4.0, Y, -26))
		"lift":
			var time: float = LIFT[round_()] * ease_()
			if state.hand == "":
				if cue(time - 0.5, "jump"):
					Sfx.play("whoosh", 0.55, 2.0, spot)
					Fx.dust(level, spot + Vector3(0, 0, 1.2), 14)
			elif cue(time - 0.22, "swing"):
				Sfx.play("whoosh", 0.7, 4.0, heart())
		"blow":
			if cue(0.10 if state.hand != "" else 0.0, "crack"):
				_quake()
		"hit":
			if cue(1.2, "back"):
				Sfx.play("grum_grumble", 1.1, -2.0, heart())
			if cue(1.35, "step"):
				rig.thump(0.6)
				Sfx.play("heavy_step", 0.8, 0.0, spot)
				level.shake(0.15)
		"grow":
			for i in 6:
				if cue(0.15 + i * 0.22, "grind%d" % i):
					Sfx.play("loop_slab", 0.62, 0.0, spot) if i % 2 == 0 else null
					Fx.dust(level, spot + Vector3(-2.4 + i * 0.95, -1.0, 2.1), 10)
					level.shake(0.16)
			if cue(1.6, "top"):
				Sfx.play("slab", 0.7, 2.0, spot)
				rig.thump(0.6)
		"home":
			if cue(1.5, "yawn"):
				Sfx.play("grum_yawn", 1.0, 0.0, heart())
			if cue(3.5, "sit"):
				Sfx.play("golem", 0.75, 0.0, spot)
				Sfx.play("loop_slab", 0.6, -4.0, spot)
			if cue(4.1, "down"):
				rig.thump(0.7)
				Fx.dust(level, spot + Vector3(0, 0, 1.0), 16)
				level.shake(0.2)


## The floor breaks open along the red lines.
func _quake() -> void:
	rig.thump(1.0 if state.hand == "" else 0.5)
	slam(Vector3(spot.x, Y + _ped, HOME.z + 1.6) if state.hand == "" else place_(slot(state.stones[state.at])), 0.9)
	Sfx.play("grum_strain", 0.8, 1.0, heart())
	for m: Vector3 in state.marks:
		var a := Vector3(HOME.x, Y, HOME.z + 2.6)
		var d := (m - a).normalized()
		var long := a.distance_to(m) + 1.0
		for i in 6:
			var at := a + d * long * (i + 0.6) / 6.0
			StormFx.cracks(level, at, 0.95, Color(1.7, 0.8, 0.25), Color(0.20, 0.18, 0.18))
			StormFx.burst(level, at + Vector3(0, 0.2, 0), EARTH, 7, 1.7, 0.2)
			Fx.dust(level, at, 6)
		Sfx.play("ram", 0.6, -4.0, m)


func shows(delta: float) -> void:
	var c: Vector3 = at_("coral")
	rig.gaze = c + Vector3(0, 1.0, 0) if state.mode in ["stand", "lift", "blow", "grow"] else Vector3.INF
	rig.charge = move_toward(rig.charge, 1.0 if state.mode == "lift" else 0.0, delta * 2.0)
	var pull: float = clampf((level.clock - float(state.pull)) / float(PULL[round_()]), 0.0, 1.0) if state.pull > 0.0 and state.mode in FIGHT else 0.0
	(rig as GrumRig).loose = move_toward((rig as GrumRig).loose, clampf((3 - int(state.hp)) * 0.30 + pull * 0.7, 0.0, 1.0) if fighting() else 0.0, delta * 3.0)
	_heap.visible = state.mode == "still" or state.mode == "enter" and _t < 1.1
	_heap.rotation.z = sin(_t * 40.0) * 0.012 * float(state.mode == "enter")
	# red: where the cracks will run, and the stone he is going to smash
	var fill := clampf(_t / (float(LIFT[round_()]) * ease_()), 0.0, 1.0) if state.mode == "lift" else (1.0 if state.mode == "blow" and _t < 0.16 else -1.0)
	for k in 2:
		var on: bool = k < state.marks.size()
		_lanes[k].fill(fill if on else -1.0)
		if on and fill >= 0.0:
			var a := Vector3(HOME.x, Y, HOME.z + 2.3)
			var m: Vector3 = state.marks[k]
			var end := a + (m - a) * minf((-21.6 - a.z) / maxf(m.z - a.z, 0.5), 1.6)
			_lanes[k].from_to(a, end)
	_spot_.fill(fill if int(state.at) >= 0 else -1.0)
	if _spot_.visible:
		_spot_.put(top_of(state.at) + Vector3(0, 0.04, HALF), PI)
	# stones and how high they will be
	var fight: bool = state.mode in FIGHT or state.mode == "grow" and _t > 1.0 or state.mode == "enter" and _t > 2.2
	var glow := 0.5 + 0.5 * sin(_t * 5.0)
	for i in state.stones.size():
		var s: Array = state.stones[i]
		var k := slot(s)
		var lit: bool = int(s[4]) == int(state.lit)
		var n: MeshInstance3D = _look[k][1 + int(s[4])]
		n.material_override = Vox.glow(Glyphs.COLORS[SIGN[s[4]]] if lit else Glyphs.COLORS[SIGN[s[4]]].darkened(0.35), 2.2 if lit else 0.5)
		_ghost[k].visible = fight and _high[k] < float(s[3]) - 0.08 and level.clock >= float(state.broken[i])
		_ghost[k].transparency = 0.0 if lit else 0.35 + 0.15 * glow
	# the light
	var beam: bool = state.lit >= 0 and state.mode in FIGHT
	var from: Vector3 = (level.players.orange as Player).avatar.gear_point() + Vector3(0, 0.35, 0)
	_rays[0].visible = beam
	if beam:
		_ray(_rays[0], from, CRYSTAL[state.lit], 0.16 + 0.03 * sin(_t * 23.0))
	var q := 1
	for i in state.stones.size():
		if beam and int(state.stones[i][4]) == int(state.lit) and q < _rays.size():
			_rays[q].visible = true
			_ray(_rays[q], CRYSTAL[state.lit], top_of(i) + Vector3(0, 0.05, 0), 0.05)
			(_rays[q].material_override as StandardMaterial3D).albedo_color = Color(Glyphs.COLORS[SIGN[state.lit]], 0.35 + 0.2 * sin(_t * 17.0 + i))
			q += 1
	while q < _rays.size():
		_rays[q].visible = false
		q += 1
	for g in 2:
		var on: bool = state.lit == g
		_gems[g].material_override = Vox.glow(Glyphs.COLORS[SIGN[g]] if on else Glyphs.COLORS[SIGN[g]].darkened(0.45), 2.4 if on else 0.4)
		_gems[g].rotation.y = _t * (2.2 if on else 0.4)
		_gems[g].scale = Vector3.ONE * (1.0 + (0.08 * sin(_t * 9.0) if on else 0.0))
	_sunny.visible = fighting()
	if beam:
		_hum -= delta
		if _hum < 0.0:
			_hum = 0.5
			Fx.sparkle(level, CRYSTAL[state.lit], Glyphs.COLORS[SIGN[state.lit]], 6)
	if state.pull > 0.0 and state.mode in FIGHT:
		_chain.span((level.players.coral as Player).avatar.gear_point(), rig.gold_at(), 0.02)
	else:
		_chain.visible = false


## A shaft of light between two places.
func _ray(n: MeshInstance3D, a: Vector3, b: Vector3, wide: float) -> void:
	var d := b - a
	if d.length() < 0.1:
		return
	n.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP).scaled_local(Vector3(wide, wide, d.length())), (a + b) * 0.5)


# --- Building ------------------------------------------------------------------------------------

func _build() -> void:
	rig.on_step = func(_n: int, p: Vector3, k: float):
		Sfx.play("heavy_step", randf_range(0.72, 0.84), -8.0 + k * 4.0, p)
		Fx.dust(level, p, int(4 + k * 5))
	for k in 12:
		_add_stone(k)
	_build_rock()
	for i in 2:
		_lanes.append(red(Warn.lane(0.62, 8.0)))
	_spot_ = red(Warn.lane(HALF, HALF * 2.0))
	for g in 2:
		var gem := Vox.node([[Vector3(0, 0, 0), Vector3(0.50, 1.10, 0.50), Color.WHITE], [Vector3(0, 0, 0), Vector3(0.80, 0.56, 0.80), Color.WHITE]], 0.05)
		gem.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		gem.position = CRYSTAL[g]
		add_child(gem)
		_gems.append(gem)
		var sg := Glyphs.node(SIGN[g], 0.95, 0.12)
		sg.position = CRYSTAL[g] + Vector3(0, 1.30, 0.1)
		add_child(sg)
	for i in 9: # one to the crystal and one for each stone
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(1.0, 0.86, 0.50, 0.75)
		var n := MeshInstance3D.new()
		n.mesh = BoxMesh.new()
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		loose(n)
		_rays.append(n)
	_chain = Links.new(12)
	add_child(_chain)
	_build_sun()
	var r := RandomNumberGenerator.new() # he sleeps under moss and bushes
	r.seed = 9
	_heap = Node3D.new()
	_heap.position = HOME
	var b := []
	for i in 30:
		var a := r.randf() * TAU
		var q := sqrt(r.randf())
		var high := 3.7 - q * q * 2.0
		b.append([Vector3(cos(a) * q * 2.1, high, 0.7 + sin(a) * q * 1.7), Vector3(r.randf_range(0.5, 1.2), r.randf_range(0.25, 0.5), r.randf_range(0.5, 1.2)), MOSS.darkened(r.randf() * 0.25)])
	_heap.add_child(Vox.node(b, 0.04))
	for i in 7:
		var n := MeshInstance3D.new()
		n.mesh = Props.bush_mesh()
		var a := TAU * i / 7.0
		n.position = Vector3(cos(a) * 2.2, 0, 1.0 + sin(a) * 2.1) if i < 5 else Vector3((i - 5.5) * 1.6, 3.6, 0.6)
		n.scale = Vector3.ONE * r.randf_range(0.8, 1.2)
		_heap.add_child(n)
	add_child(_heap)


func _add_stone(k: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 100 + k
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = Level.THIN
	body.collision_mask = 0
	body.set_meta("platform", "%s#%d" % [id, k])
	body.set_meta("kind", "stone")
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(HALF * 2.0, DEEP, HALF * 2.0)
	s.shape = box
	s.position.y = -DEEP * 0.5
	body.add_child(s)
	var all := Node3D.new()
	var b := [[Vector3(0, -DEEP * 0.5 - 0.1, 0), Vector3(HALF * 2.0 - 0.10, DEEP - 0.2, HALF * 2.0 - 0.10), ROCK.darkened(0.12)], [Vector3(0, -0.14, 0), Vector3(HALF * 2.0, 0.28, HALF * 2.0), ROCK.lightened(0.10)]]
	for y in 5: # carved in blocks of one metre
		for i in 3:
			b.append([Vector3((i - 1) * 0.60, -0.78 - y * 1.0, HALF - 0.06), Vector3(0.54, 0.76, 0.14), ROCK.darkened(r.randf() * 0.22)])
	for i in 3: # moss on the edge
		b.append([Vector3(r.randf_range(-0.8, 0.8), -0.06, (HALF - 0.04) * (1.0 if i else -1.0)), Vector3(r.randf_range(0.3, 0.7), 0.20, 0.14), MOSS.darkened(r.randf() * 0.2)])
	all.add_child(Vox.node(b, 0.03))
	var row := [all]
	for g in 2: # its sign on top and in front, and a line of light round the edge
		var q := []
		for c: Array in Glyphs.boxes(SIGN[g], Vector3.ZERO, 1.15, 0.05, false):
			q.append([Vector3(c[0].x, 0.02, -c[0].y), Vector3(c[1].x, 0.05, c[1].y), Color.WHITE])
		for c: Array in Glyphs.boxes(SIGN[g], Vector3(0, -0.78, HALF + 0.02), 0.72, 0.06, false):
			q.append([c[0], c[1], Color.WHITE])
		for e: Array in [[0, 0.87, 1.80, 0.07], [0, -0.87, 1.80, 0.07], [0.87, 0, 0.07, 1.80], [-0.87, 0, 0.07, 1.80]]:
			q.append([Vector3(e[0], 0.01, e[1]), Vector3(e[2], 0.04, e[3]), Color.WHITE])
		for y in 4:
			q.append([Vector3(0, -1.28 - y, HALF), Vector3(1.7, 0.06, 0.06), Color.WHITE])
		var n := Vox.node(q, 0.0)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		all.add_child(n)
		row.append(n)
	body.add_child(all)
	body.position = place_(k) - Vector3(0, 0.1, 0)
	add_child(body)
	var gh := MeshInstance3D.new()
	gh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gh.position = place_(k)
	gh.visible = false
	add_child(gh)
	_body_.append(body)
	_shape.append(s)
	_look.append(row)
	_ghost.append(gh)
	_high.append(0.0)


## Each stone of this round gets its sign, and a thin frame that shows how high it will rise.
func _dress() -> void:
	for k in 12:
		(_look[k][1] as Node3D).visible = false
		(_look[k][2] as Node3D).visible = false
		_ghost[k].visible = false
	for s: Array in state.stones:
		var k := slot(s)
		(_look[k][1 + int(s[4])] as Node3D).visible = true
		_ghost[k].mesh = _frame(int(s[4]), int(s[3]))


static var _frames := {}


static func _frame(g: int, high: int) -> ArrayMesh:
	var key := g * 10 + high
	if not _frames.has(key):
		var c := Color(Glyphs.COLORS[SIGN[g]], 0.55)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = c
		var b := []
		var h := HALF - 0.04
		for x: float in [-h, h]:
			for z: float in [-h, h]:
				b.append([Vector3(x, high * 0.5, z), Vector3(0.05, high, 0.05), Color.WHITE])
			b.append([Vector3(x, high, 0), Vector3(0.07, 0.07, h * 2.0), Color.WHITE])
			b.append([Vector3(0, high, x), Vector3(h * 2.0, 0.07, 0.07), Color.WHITE])
		b.append_array(Glyphs.boxes(SIGN[g], Vector3(0, high - 0.50, h), 0.66, 0.05, false))
		_frames[key] = Vox.mesh(b, 0.0, m)
	return _frames[key]


## The rock that lifts him up.
func _build_rock() -> void:
	_rock = AnimatableBody3D.new()
	_rock.sync_to_physics = false
	_rock.collision_layer = Level.THIN
	_rock.collision_mask = 0
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.8, 2.4, 4.0)
	s.shape = box
	s.position = Vector3(0, -1.34, 0)
	_rock.add_child(s)
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var b := []
	for x in 5:
		for z in 4:
			b.append([Vector3(-1.92 + x * 0.96, -0.2, -1.5 + z), Vector3(0.94, 0.4, 0.98), (ROCK if (x + z) % 2 else ROCK.lightened(0.06)).darkened(r.randf() * 0.12)])
	for y in 3:
		for x in 5:
			b.append([Vector3(-1.92 + x * 0.96, -0.78 - y * 0.76, 1.6), Vector3(0.92, 0.72, 0.74), ROCK.darkened(0.10 + r.randf() * 0.20)])
		for q: float in [-2.05, 2.05]:
			for z in 3:
				b.append([Vector3(q, -0.78 - y * 0.76, -1.4 + z * 1.0), Vector3(0.7, 0.72, 0.96), ROCK.darkened(0.12 + r.randf() * 0.20)])
	for i in 9:
		b.append([Vector3(r.randf_range(-2.3, 2.3), -0.02, 1.95), Vector3(r.randf_range(0.3, 0.8), r.randf_range(0.10, 0.3), 0.16), MOSS.darkened(r.randf() * 0.2)])
	for q: Array in Glyphs.boxes(0, Vector3(0, -0.98, 2.0), 0.9, 0.08): # an old sun
		b.append([q[0], q[1], Color(1.0, 0.78, 0.30), true])
	_rock.add_child(Vox.node(b, 0.04))
	_rock.position = HOME - Vector3(0, 0.03, 0)
	add_child(_rock)


func _build_sun() -> void:
	_sunny = Node3D.new()
	_sunny.position = Vector3(SUN.get_center().x, Y, SUN.get_center().y)
	var p := PlaneMesh.new()
	p.size = SUN.size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.72, 0.30, 0.42)
	var n := MeshInstance3D.new()
	n.mesh = p
	n.material_override = m
	n.position.y = 0.04
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sunny.add_child(n)
	var b := []
	for x: float in [-0.5, 0.5]:
		b.append([Vector3(SUN.size.x * x, 0.05, 0), Vector3(0.08, 0.04, SUN.size.y), Color(1.0, 0.86, 0.46), true])
		b.append([Vector3(0, 0.05, SUN.size.y * x), Vector3(SUN.size.x, 0.04, 0.08), Color(1.0, 0.86, 0.46), true])
	_sunny.add_child(Vox.node(b, 0.0))
	for i in 3:
		var ray := Props.sun_ray(Vector2(1.5, 3.4), 0.16, Color(1.0, 0.82, 0.48)) # low, so it does not veil him
		ray.position = Vector3((i - 1) * 2.4, 1.7, -0.7)
		_sunny.add_child(ray)
	var dust := Fx.motes(Vector3(SUN.size.x, 3.0, SUN.size.y), 26)
	dust.position.y = 1.8
	_sunny.add_child(dust)
	add_child(_sunny)
	_sunny.visible = false


## The sun disc as a thing of its own.
static func _disc() -> Array:
	var g := Color(1.0, 0.78, 0.24)
	var b := [[Vector3.ZERO, Vector3(0.90, 0.90, 0.22), g], [Vector3(0, 0, 0.06), Vector3(0.52, 0.52, 0.22), g.lightened(0.35), true]]
	for i in 8:
		var a := TAU * i / 8.0
		b.append([Vector3(cos(a), sin(a), 0) * 0.66, Vector3(0.24, 0.24, 0.18), g.darkened(0.08 * (i % 2))])
	return b
