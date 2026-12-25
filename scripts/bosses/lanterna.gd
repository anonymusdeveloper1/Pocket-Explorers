class_name Lanterna
extends Boss
## The boss of Lighthouse Cove: an octopus who has put on the lamp room of the lighthouse. Her light
## falls on two mirrors. Each explorer turns his own until its light reaches the mirror of the
## FRIEND. When both do, the light runs round in a ring and back into her lamp, more and more of it,
## and that is too bright for her. The rays round her lamp show how much there is. After every third
## of it she leaps to another seat, so nobody can leave a mirror as it stands.
## She throws ink: at the floor under an explorer, and at a mirror. A black mirror is blind and
## knocked aside, and only the friend can wipe it.

const SIZE := 1.6
const HOME := Vector3(69.0, 1.0, -3.9)
const SEAT := 2.6 ## so far to the left and right of it she sits too
const DEEP := Vector3(71.5, 1.0, -20.0) ## behind the hills, in the sea
const POST := {"orange": Vector3(64.6, 1.0, 2.5), "coral": Vector3(73.4, 1.0, 2.5)} ## the cranks
const RAG := {"orange": Vector3(66.15, 1.0, 2.5), "coral": Vector3(71.85, 1.0, 2.5)} ## the bucket beside this mirror
const START := {"orange": 40.0, "coral": -40.0} ## of the cranks
const ENDS := [34.0, 82.0] ## of the cranks, Coral's the other way round
const LAMP := 4.35 ## how high her light is above the floor, for the way it takes
const CATCH := [1.35, 1.25, 1.15] ## so far beside the friend's mirror the light still finds it, metres
const HANG := 1.35 ## it lets go so much later than it catches
const NEED := [1.1, 1.4, 1.5] ## seconds of closed ring for a third of the light
const SINK := 5.0 ## seconds in which a third is lost again when the ring is open
const PERIOD := [7.0, 5.6, 5.2] ## from one ball of ink to the next
const FIRST := 5.0 ## seconds until the first one of the fight
const OPEN := [["", "man", "man"], ["glass", "man", "glass"], ["glass", "man", "both"]] ## what she throws first after every leap: at an explorer, at a mirror, or at both mirrors at once
const AIM := [1.4, 1.2, 1.1] ## so long you see it coming
const FLY := 0.60
const RING := 1.75
const CREEP := 0.8 ## metres a second, in round three
const RAYS := 9 ## round her lamp, three for every third of the light
const WET := 4.5 ## so long ink stays on the screen
const HOP := 1.5
const LOUD := 7.0 ## decibels
const BOIL := 0.75 ## her lamp is full: so long she swells before it bursts
const FLASH := 3.2
const NAP := 6.6
# her entrance, seconds
const SPIT := 0.35 ## ink flies at the lighthouse
const DARK := 0.95 ## its light goes out
const OFF := 1.20 ## its lamp room falls
const PLOP := 2.15 ## into the sea, onto her head
const LEAP := 2.60 ## she comes over the hills
const DOWN := 3.95
const POSTS := 5.35
const LIGHT := 6.0
const ENTER := 6.7

const PALE := Color(0.62, 0.84, 1.0)
const LIGHTS := {"orange": Color(1.0, 0.52, 0.10), "coral": Color(1.0, 0.46, 0.56)}
const CORES := {"orange": Color(1.0, 0.76, 0.36), "coral": Color(1.0, 0.88, 0.90)}
const GOLD := Color(1.0, 0.72, 0.20)
const BRIGHT := Color(1.0, 0.86, 0.42) ## the middle of golden light
const INK := [Color(0.09, 0.05, 0.19), Color(0.17, 0.09, 0.32), Color(0.30, 0.17, 0.55)]
const NEWS := ["", "Now she throws ink at mirrors too", "Now she never sits still"]

var pool: TidePool
var dusk: Dusk
var tower: Node3D ## the lamp room of the lighthouse, set by the world
var rays: Node3D ## and its light
var dice := RandomNumberGenerator.new()
var _seats: Array = [] ## host: where she sits for each third of this round
var _on := {"orange": false, "coral": false} ## host: whose light is at the friend's mirror
var _thrown := false
var _way := 1.0 ## host: where she creeps
var _slow := 0.0 ## host: seconds without a third
var _full := false ## host: a third is full, but she is just throwing
var _next := {"man": 0, "glass": 0} ## host: whose turn it is to be thrown at
var _opens := "" ## host: what comes first now
var _second: Node3D ## the other ball, when she throws two
var _wipes := {"orange": 0.0, "coral": 0.0}
var _red: Warn
var _beams := {} ## her light and the light of each mirror
var _ends := {} ## where each light ends now
var _hold := {"orange": false, "coral": false} ## the same as `_on`, as this phone sees it
var _patch := {} ## the light on the floor
var _glows := {}
var _fizz := {}
var _gold := 0.0 ## 1: the ring is closed
var _shines := 0.0 ## how bright her light is
var _sun: MultiMesh ## the rays round her lamp
var _sun_node: MultiMeshInstance3D
var _lit := 0.0 ## how many of them burn, 0 to 1
var _ball: Node3D
var _from := Vector3.ZERO ## where the ball was thrown
var _from_2 := Vector3.ZERO
var _puddle: Node3D
var _wet_for := 99.0 ## seconds since ink fell there
var _ink: InkScreen
var _guide: MultiMesh
var _guide_mat: StandardMaterial3D
var _guide_node: MultiMeshInstance3D
var _lamp_light: OmniLight3D
var _fill_lights: Array[OmniLight3D] = []
var _shade := "" ## whose light she keeps off with an arm
var _shaded := 0.0
var _close := 0.0 ## how far it has moved up to her
var _tour := 0.0 ## how far the camera has left the fight, for the lighthouse
var _news := -99.0
var _said := -1
var _sparks: CPUParticles3D ## from her lamp while it fills
var _paddle := 0.5
var _arrows := {}
var _goals := {"orange": 0.0, "coral": 0.0} ## the angles to which bots turn
var _rings := false ## the ring was closed a picture ago
var _rang := -99.0 ## when its sound came last
var _shimmer := AudioStreamPlayer3D.new()
var _gain := AudioStreamPlayer3D.new() ## for each third a higher one
var _shut_for := 0.0 ## seconds that the ring is closed on this phone


static func first() -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "hero": "", "x": HOME.x, "from": HOME.x,
		"part": 0, "light": 0.0, "lit": 0.0, "flow": 0, "aim": "", "arm": 8, "at": HOME, "n": 0, "due": 0.0, "shy": -99.0, "wet_orange": -99.0, "wet_coral": -99.0}


func _init() -> void:
	super()
	title = "Lanterna"


func _make() -> BossRig:
	var r := LanternaRig.new()
	r.size = SIZE
	return r


func octo() -> LanternaRig: return rig as LanternaRig
func post(who: String) -> LightPost: return level.parts["light_" + who]
func rag(who: String) -> LightPost.Rag: return level.parts["rag_" + who]
func helpless() -> bool: return state.mode == "flash" and _t > 0.75 and _t < FLASH - 0.3
func drowsy() -> bool: return state.mode == "home" and _t > 4.2
func heart() -> Vector3: return spot + Vector3(0, 3.0, 0)
## Her light falls on the mirrors, and it counts.
func shining() -> bool: return state.mode in ["sit", "aim", "spit"]
## Cranks and cloths can be used.
func turning() -> bool: return shining() or state.mode in ["hop", "boil", "flash"]


# --- The way of the light ------------------------------------------------------------------------

## Direction from one place to another as you would read it from a map: 0 to the back, 90 to the right.
static func bearing(a: Vector3, b: Vector3) -> float: return rad_to_deg(atan2(b.x - a.x, a.z - b.z))
## Her lamp swings about; for the light it is right above her place.
static func lamp_over(x: float) -> Vector3: return Vector3(x, HOME.y + LAMP, HOME.z)
static func mirror(who: String) -> Vector3: return (POST[who] as Vector3) + LightPost.GLASS_AT
static func mate_of(who: String) -> String: return "coral" if who == "orange" else "orange"


## Where the light goes from this mirror when her lamp is at x: mirrors turn it by twice their own angle.
static func leaves(who: String, angle: float, x: float) -> float:
	return wrapf(2.0 * angle - bearing(mirror(who), lamp_over(x)), -180.0, 180.0)


## The angle at which it reaches the middle of the friend's mirror.
static func right(who: String, x: float) -> float:
	return (bearing(mirror(who), lamp_over(x)) + bearing(mirror(who), mirror(mate_of(who)))) * 0.5


## Metres that the light passes beside the middle of the friend's mirror, more than 0 on your side of it.
static func beside(who: String, angle: float, x: float) -> float:
	var to := mirror(mate_of(who))
	var off := wrapf(leaves(who, angle, x) - bearing(mirror(who), to), -180.0, 180.0)
	return sin(deg_to_rad(off)) * mirror(who).distance_to(to) * (1.0 if who == "orange" else -1.0) if absf(off) < 80.0 else INF


## Does this explorer's light reach the friend's mirror? had: it did a moment ago. What a guest sees as
## right has to be right for the host too, so the guest is a little stricter.
func reaches(who: String, had: bool) -> bool:
	return not post(who).state.black and absf(beside(who, post(who).angle, spot.x)) < CATCH[round_()] * (HANG if had else 1.0) - (0.0 if level.is_host() else 0.08)


# --- How much light there is ---------------------------------------------------------------------

func need() -> float: return NEED[round_()] * (0.6 if state.fails >= 3 else 1.0)
## Of the whole lamp, 0 to 1. What is finished stays, the rest sinks again when the ring opens.
func light() -> float:
	var t := maxf(level.clock - float(state.lit), 0.0)
	var a: float = state.light
	if state.flow > 0:
		return minf(a + t / need() / 3.0, (int(state.part) + 1) / 3.0)
	return maxf(a - t / SINK / 3.0, int(state.part) / 3.0) if state.flow < 0 else a


# --- Host: the rules -----------------------------------------------------------------------------

func wake() -> void:
	super()
	_seats = [0.0, SEAT, -SEAT]
	_slow = 0.0
	_full = false
	_on = {"orange": false, "coral": false}
	_next = {"man": dice.randi() % 2, "glass": dice.randi() % 2}
	_opens = ""
	level.set_state(id, {"part": 0, "light": 0.0, "flow": 0, "lit": level.clock, "n": 0, "x": HOME.x, "from": HOME.x, "wet_orange": -99.0, "wet_coral": -99.0, "aim": ""})
	for r: String in ["boss_rail_w", "boss_rail_e"]:
		level.set_state(r, {"up": true})


func steps(delta: float) -> void:
	var r := round_()
	_to_yaw = 0.0
	_wipe(delta)
	match state.mode:
		"enter":
			spot = _where(_time)
			if _time > ENTER:
				_enter("sit", {"due": level.clock + FIRST * ease_(), "lit": level.clock})
		"sit":
			_creep(delta)
			if not _fill(delta, true) and level.clock > float(state.due):
				_aim()
		"aim":
			_creep(delta)
			_fill(delta, false)
			if _time > AIM[r] * ease_():
				_thrown = false
				_enter("spit")
		"spit":
			_creep(delta)
			_fill(delta, false)
			if not _thrown and _time > FLY:
				_thrown = true
				_splat()
			elif _time > FLY + 0.55:
				_enter("sit")
		"hop":
			spot = _where(_time)
			if _time > HOP:
				_enter("sit", {"lit": level.clock, "due": level.clock + (0.35 if _opens != "" else PERIOD[r] * ease_())})
		"boil":
			if _time > BOIL:
				score("flash", {"lit": level.clock})
		"flash":
			if _time > FLASH:
				if state.hp <= 0:
					_open_hands()
					_enter("home")
				else:
					_next_round()
		"home":
			if _time > NAP:
				_enter("asleep")


## Where she is, `t` seconds into this mode.
func _where(t: float) -> Vector3:
	match state.mode:
		"still":
			return DEEP
		"enter":
			return DEEP.lerp(HOME, clampf((t - LEAP) / (DOWN - LEAP), 0.0, 1.0))
		"hop":
			return Vector3(lerpf(state.from, state.x, smoothstep(0.38, 0.94, t)), HOME.y, HOME.z)
		"boil", "flash", "home", "asleep":
			return Vector3(state.x, HOME.y, HOME.z)
	return spot


## The next round begins on the seat that is furthest away.
func _next_round() -> void:
	var r := round_()
	var last := signf(spot.x - HOME.x)
	_seats = [-SEAT * (last if last != 0.0 else 1.0), 0.0, SEAT * (last if last != 0.0 else 1.0)] if r == 1 else [SEAT, -SEAT, SEAT]
	if r == 2 and last > 0.0:
		_seats = [-SEAT, SEAT, -SEAT]
	_way = -signf(_seats[0])
	_slow = 0.0
	_full = false
	_opens = OPEN[r][0]
	_enter("hop", {"from": spot.x, "x": HOME.x + _seats[0], "part": 0, "light": 0.0, "flow": 0, "lit": level.clock, "aim": ""})


## Round three: is there light at this place, from both sides, and only she is missing?
func _waits(x: float) -> bool:
	if _on.orange and _on.coral:
		return false
	for who: String in POST:
		if post(who).state.black or absf(beside(who, post(who).angle, x)) >= CATCH[2]:
			return false
	return true


## Round three: she creeps to and fro without a rest, and turns back before light that only waits for
## her. So nobody can set the mirrors once and leave them.
func _creep(delta: float) -> void:
	if round_() < 2:
		spot.x = state.x
		return
	if absf(spot.x - _way * 0.3 - HOME.x) < SEAT and _waits(spot.x + _way * 0.35):
		_way = -_way
		if level.clock - float(state.shy) > 3.0:
			level.set_state(id, {"shy": level.clock})
	spot.x += _way * CREEP * delta
	if absf(spot.x - HOME.x) >= SEAT and signf(spot.x - HOME.x) == _way:
		_way = -_way


## Counts the light. True when a third is full and she has leapt up. While she aims and throws she
## holds out: then `leap` is false, and a full third has to wait.
func _fill(delta: float, leap: bool) -> bool:
	for who: String in _on:
		_on[who] = reaches(who, _on[who])
	var ring_: bool = _on.orange and _on.coral
	if ring_ != (state.flow > 0) or state.flow == 0:
		level.set_state(id, {"flow": 1 if ring_ else -1, "light": light(), "lit": level.clock})
	_slow += delta
	if _slow > 24.0: # it gets a bit easier when nothing goes on
		_slow = 0.0
		level.set_state(id, {"fails": int(state.fails) + 1, "light": light(), "lit": level.clock})
	if ring_ and light() >= (int(state.part) + 1) / 3.0 - 0.0005:
		_full = true # it stays full until she can leap
	if not leap or not _full or int(state.part) == 2 and not ring_: # the last one has to find both lights on her
		return false
	_full = false
	_slow = 0.0
	var part: int = int(state.part) + 1
	if part >= 3:
		_enter("boil", {"part": 3, "light": 1.0, "flow": 0, "lit": level.clock, "x": spot.x, "from": spot.x, "aim": ""})
		return true
	var to: float = _seats[part]
	if round_() == 2:
		to = -SEAT if spot.x > HOME.x else SEAT
		_way = -signf(to)
	_opens = OPEN[round_()][part]
	_enter("hop", {"part": part, "light": part / 3.0, "flow": 0, "lit": level.clock, "from": spot.x, "x": HOME.x + to, "aim": ""})
	return true


## At whom or what she throws now: after a leap as OPEN says, later by turns at an explorer and, from
## round two on, at a mirror.
func _aim() -> void:
	var n: int = state.n
	var what := _opens if _opens != "" else ("glass" if round_() > 0 and n % 2 == 0 else "man")
	_opens = ""
	if what == "glass" and post(_whose("glass")).state.black: # then the other one, if that is clean
		_next.glass += 1
		what = "man" if post(_whose("glass")).state.black else what
	var goal := "light_both"
	var at := spot + Vector3(0, 3.0, 5.0)
	if what == "glass":
		goal = "light_" + _whose("glass")
		at = mirror(_whose("glass"))
		_next.glass += 1
	elif what == "man":
		goal = _whose("man")
		if level.players[goal].down:
			goal = level.other(goal)
		_next.man += 1
		at = place_of(goal)
		at = Vector3(clampf(at.x, TidePool.LEFT + 0.6, TidePool.RIGHT - 0.6), HOME.y, clampf(at.z, TidePool.KERB + 0.6, TidePool.QUAY - 0.5))
	_enter("aim", {"aim": goal, "at": at, "n": n + 1, "arm": 2 if goal == "light_both" or at.x < spot.x else 8})


func _whose(what: String) -> String: return ["orange", "coral"][int(_next[what]) % 2]


func _splat() -> void:
	var goal: String = state.aim
	var more := {"due": level.clock + (PERIOD[round_()] - AIM[round_()] - FLY) * ease_()}
	if goal.begins_with("light_"):
		for who: String in POST:
			if goal in ["light_" + who, "light_both"]:
				post(who).splat(-24.0 if who == "orange" else 24.0)
	else:
		_red.put((state.at as Vector3) + Vector3(0, 0.06, 0))
		for who: String in level.players:
			var had: int = level.hearts[who]
			if strikes(_red, who):
				level.hurt(who, (state.at as Vector3) + Vector3(0, 0, -0.3))
				if level.hearts[who] < had:
					more["wet_" + who] = level.clock
					more["fails"] = int(state.fails) + 1
	more["light"] = light()
	more["lit"] = level.clock
	level.set_state(id, more)


## The friend rubs a black mirror clean.
func _wipe(delta: float) -> void:
	for who: String in _wipes:
		var on: bool = turning() and post(who).state.black and rag(who).state.by != ""
		_wipes[who] = _wipes[who] + delta if on else (maxf(_wipes[who] - delta * 0.2, 0.0) if post(who).state.black else 0.0) # several short presses add up
		if _wipes[who] > LightPost.Rag.TIME:
			_wipes[who] = 0.0
			level.set_state("light_" + who, {"black": false})
			level.set_state("rag_" + who, {"by": ""})


func _open_hands() -> void:
	for who: String in POST:
		level.set_state("light_" + who, {"by": "", "black": false})
		level.set_state("rag_" + who, {"by": ""})


# --- For the explorers ---------------------------------------------------------------------------

const EYE := Vector3(69.4, 9.3, 15.4)
const LOOK := Vector3(69.4, 3.05, -1.6)


func view(_p: Player, x: Vector3) -> Array:
	var side := x.x - HOME.x # beside and in front of the posts it goes along, so nobody walks out of the picture or under a thumb
	var dx := clampf(side * 0.14, -0.7, 0.7) + signf(side) * maxf(absf(side) - 5.0, 0.0) * 0.85
	var dz := maxf(x.z - 4.3, 0.0) * 0.8
	var eye := EYE + Vector3(dx, 0, dz)
	var at := LOOK + Vector3(dx, 0, dz)
	if _close > 0.0: # nearer to her when there is something to see and nothing to do
		var c := smoothstep(0.0, 1.0, _close)
		var mid := lerpf(HOME.x, spot.x, 0.6) + 0.3
		eye = eye.lerp(Vector3(mid, 7.6, 11.2), c)
		at = at.lerp(Vector3(mid, 3.5, -3.2), c)
	if _tour <= 0.0:
		return [eye, at]
	var k := smoothstep(0.0, 1.0, _tour)
	var far := [Vector3(71.0, 8.0, 17.5), Vector3(75.6, 11.6, -10.0)] # the lighthouse and the hills
	if state.mode == "enter" and _t > OFF + 0.35:
		far = [Vector3(70.0, 8.6, 17.0), Vector3(70.4, 9.4 if _t < LEAP + 0.75 else 5.0, -9.0)]
	elif state.mode == "home":
		far = [Vector3(71.4, 8.4, 17.4), Vector3(75.0, 9.6, -9.0)]
	return [eye.lerp(far[0], k), at.lerp(far[1], k)]


func task(who: String) -> String:
	var mate := level.other(who)
	var you := mate.capitalize()
	match state.mode:
		"enter":
			return "She takes the light away!" if _t > DARK else "Something is coming..."
		"boil", "flash":
			return "Too bright for her!"
		"home":
			return "The lighthouse gets its lamp back"
	if _red.visible and _red.has((level.players[who] as Player).global_position, 0.1):
		return "Ink! Out of the red ring!"
	if post(mate).state.black:
		return "Wipe %s's mirror, quick!" % you
	if post(who).state.black:
		var now: float = post(who).angle if post(who).state.by == who else post(who).state.angle # just knocked aside it is still swinging
		return ("Good! Now %s has to wipe it" if absf(beside(who, now, spot.x)) < CATCH[round_()] else "Ink! Turn it back, %s wipes it") % you
	if round_() > 0 and level.clock - _news < 3.2: # what is new
		return NEWS[round_()]
	if state.mode == "hop" and not (_t > 1.0 and _hold[who]):
		return "She moves! Turn your light again"
	if _gold > 0.5:
		return "The ring is closed. Follow her!" if round_() == 2 else "The ring is closed. Keep it!"
	if _hold[who]:
		return "Good! Follow her with it" if round_() == 2 else "Good! Keep it there for %s" % you
	if round_() == 2 and level.clock - float(state.shy) < 2.6:
		return "She turned back! Follow her with it"
	return "Turn your light to %s's mirror" % you


func hint(_who: String) -> String:
	return "Hold your crank and push the stick the way the gold arrows point, until your light lies on your friend's mirror, not on the octopus. When both lights are there, her lamp fills up. When she moves, turn again. If your friend's mirror is black, run over and wipe it." + (" She turns back before light that only waits for her, so follow her with it." if round_() == 2 else "")


func words(who: String) -> Array:
	if turning() and post(who).state.black and post(level.other(who)).state.black:
		return ["Both are black! We swap places", "octoswap"]
	return []


## Where a bot waits: behind its own mirror.
static func _wait_at(who: String) -> Vector3: return (POST[who] as Vector3) + Vector3(0, 0, 1.5)


func plan(who: String, lead_: bool) -> Array:
	var mate := level.other(who)
	if not turning():
		return ["go", _wait_at(who), 0.5]
	if post(mate).state.black:
		return ["hold", "rag_" + mate]
	if not lead_ and round_() == 0 and state.part == 0 and post(mate).state.by == "" and level.clock - float(state.lit) < 4.0 and not _hold[mate]: # you begin
		return ["near", "light_" + who]
	var x := spot.x
	if state.mode == "hop":
		x = state.x
	elif round_() == 2: # where she will be when the hand has followed
		x = clampf(spot.x + _drift * 0.55, HOME.x - SEAT, HOME.x + SEAT)
	var to := right(who, x)
	if absf(to - float(_goals[who])) > 2.0: # not in every step a new one, or a slow hand would never begin
		_goals[who] = to
	return ["turn", "light_" + who, _goals[who]]


func danger(who: String) -> Array: return leave(_red, who)


func fits(at: Vector3) -> bool:
	if at.z < TidePool.KERB + 0.5 or not (level.parts.pack_boss as Pack).area.grow(-0.4).has_point(Vector2(at.x, at.z)):
		return false
	for q: Dictionary in [POST, RAG]:
		for who: String in q:
			if Vector2(at.x - q[who].x, at.z - q[who].z).length() < 0.85:
				return false
	return true


## Standing at a crank, standing about, and holding a crank at every kind of angle, also at those
## that are right for one of her seats: none of it may ever be enough.
func parking() -> Array:
	var out := [["go", Vector3(69.0, 1.05, 4.6)]]
	for who: String in POST:
		var s := 1.0 if who == "orange" else -1.0
		out.append(["hold", "light_" + who])
		for x: float in [-SEAT, -SEAT * 0.5, 0.0, SEAT * 0.5, SEAT]:
			out.append(["hold", "light_" + who, right(who, HOME.x + x)])
		out.append(["hold", "light_" + who, 60.0 * s])
	return out


func stands() -> Array:
	return [_wait_at("orange"), _wait_at("coral"), RAG.orange + Vector3(0, 0, 1.0), RAG.coral + Vector3(0, 0, 1.0)]


# --- What everybody sees ----------------------------------------------------------------------------

## Which arm throws: the one on the side of the target, and both at two mirrors.
func arm() -> int: return state.arm


func pose() -> String:
	var usual := "strain" if state.flow > 0 else ("laugh" if mocks() else ("creep" if round_() == 2 else "sit"))
	match state.mode:
		"enter":
			if _t < LEAP + 0.05:
				return "push"
			if _t < DOWN:
				return "leap"
			if _t < DOWN + 0.40:
				return "land"
			return "rise" if _t < DOWN + 1.45 else "sit"
		"sit":
			return usual if _shade == "" or state.flow > 0 else ("shade_2" if _shade == "orange" else "shade_8")
		"aim":
			return "wind_both" if state.aim == "light_both" else "wind_%d" % arm()
		"spit":
			return usual if _t > 0.62 else ("throw_both" if state.aim == "light_both" else "throw_%d" % arm())
		"hop":
			if _t < 0.24:
				return "flinch"
			if _t < 0.40:
				return "push"
			return "leap" if _t < 0.90 else ("land" if _t < 1.12 else "sit")
		"boil":
			return "swell"
		"flash":
			if _t < 0.95:
				return "hit"
			return "giddy" if _t < FLASH - 0.35 or state.hp <= 0 else "sit"
		"home":
			if _t < 0.9:
				return "giddy"
			if _t < 2.6:
				return "bare" if _t > 1.35 else "sit"
			return "yawn" if _t < 4.0 else "sleep"
		"asleep":
			return "sleep"
	return "sit"


## She laughs at whoever has just been hit.
func mocks() -> bool:
	var ago := level.clock - maxf(state.wet_orange, state.wet_coral)
	return ago > 0.1 and ago < 1.7


## How high she is in the air, the same on every phone.
func _carry() -> void:
	var o := octo()
	o.lift = 0.0
	match state.mode:
		"still":
			o.lift = -9.0
		"enter":
			var u := clampf((_t - LEAP) / (DOWN - LEAP), 0.0, 1.0)
			o.lift = lerpf(-6.0, 0.0, u) + 13.0 * 4.0 * u * (1.0 - u) if _t < DOWN else 0.0
		"hop":
			var u := clampf((_t - 0.38) / 0.56, 0.0, 1.0)
			o.lift = (0.9 + 0.16 * absf(float(state.x) - float(state.from))) * 4.0 * u * (1.0 - u)
		"flash":
			var u := clampf((_t - 0.05) / 0.62, 0.0, 1.0)
			o.lift = 1.3 * 4.0 * u * (1.0 - u)


var _drift := 0.0 ## metres a second that she creeps, as this phone sees it
var _x_was := 0.0


func _process(delta: float) -> void:
	if visible:
		_carry()
		_body.visible = state.mode != "still" and not (state.mode == "enter" and _t < PLOP)
	super(delta)
	_drift = lerpf(_drift, clampf((spot.x - _x_was) / maxf(delta, 0.001), -1.0, 1.0), 1.0 - exp(-6.0 * delta))
	_x_was = spot.x


func _physics_process(delta: float) -> void:
	super(delta)
	if state.mode == "still" or state.mode == "enter" and _t < DOWN - 0.1:
		for n: CollisionShape3D in _bulk.get_children():
			n.disabled = true
	_wash()
	pool.walls(state.mode != "still", state.mode != "still" and not (state.mode == "enter" and _t < DOWN - 0.9), fighting())


## Her wave carries explorers out of the pool, and nobody stands where something comes out of the
## floor. Each phone does this with its own.
func _wash() -> void:
	if state.mode == "still":
		return
	var early: bool = state.mode == "enter" and _t < DOWN - 1.0
	var rises: bool = state.mode == "enter" and _t > POSTS - 0.6 and _t < POSTS + 0.9
	for p: Player in level.players.values():
		if not p.local:
			continue
		var at := p.global_position
		if not over() and (at.x < TidePool.WEST + 0.1 or at.x > TidePool.EAST - 0.1): # slipped out before the rail was up
			p.teleport(Vector3(clampf(at.x, TidePool.WEST + 0.9, TidePool.EAST - 0.9), 1.05, clampf(at.z, TidePool.KERB + 0.8, TidePool.QUAY - 0.6)))
		elif fighting() and pool.beyond(at):
			p.velocity.z = -5.0
		elif TidePool.inside(at) and not early:
			p.velocity.z = 7.0
			p.velocity.x *= 0.5
		elif rises and at.z < 3.36: # and out of the way of posts and buckets
			for who: String in POST:
				if absf(at.x - POST[who].x) < 0.86 or absf(at.x - RAG[who].x) < 0.72:
					p.velocity.z = 5.0
					p.velocity.x = 0.0


func changed(old: Dictionary, instant: bool) -> void:
	var mode: String = state.mode
	if instant or old.get("mode", "") != mode and mode in ["still", "enter"]:
		if mode in ["still", "enter", "hop", "boil", "flash", "home", "asleep"]:
			spot = _where(_t if mode != "still" else 0.0)
			_goal = spot
			_was = spot
		_x_was = spot.x
		_to_yaw = 0.0
		_carry()
		rig.place(spot + Vector3(0, octo().lift, 0), 0.0, pose())
	if instant:
		_said = round_() if fighting() else -1
		_lit = light()
		_tour = 0.0
		_close = 0.0
		_wet_for = 99.0
		_gold = 0.0
		_shines = 1.0 if turning() and mode != "flash" else 0.0
		_hold = {"orange": false, "coral": false}
		_set_up(-1.0)
		_shut_for = 0.0
		_from = octo().tip(arm())
		_from_2 = octo().tip(8)
		if mode == "asleep" or mode == "home" and _t > FREE:
			give(Lighthouse.lamp_room(), Lighthouse.TOP, Vector3.ZERO, true)
			rig.gold_off = true
		_lighthouse()
		dusk.want = 1.0 if _dark() else 0.0
		dusk.jump()
		return
	if old.get("shy", -99.0) < state.shy:
		sound("octo_gurgle", 1.34, 0.0, spot)
		rig.knock("nod", 3.0)
	if old.get("part", 0) < state.part: # a third is full
		_gain.stream = load("res://assets/audio/light_gain_%d.wav" % int(state.part))
		_gain.global_position = octo().lamp_at()
		_gain.volume_db = 6.0
		if Settings.sfx > 0.01:
			_gain.play()
		StormFx.burst(level, octo().lamp_at(), [StormFx.GOLD, Color(2.0, 1.9, 1.4)], 24, 2.8, 0.16)
	if old.get("mode", "") == mode:
		return
	match mode:
		"sit":
			if round_() != _said:
				_said = round_()
				_news = level.clock
				if _said > 0:
					sound("octo_roar", 1.06, -3.0, spot)
					rig.knock("nod", -4.0)
					level.shake(0.16)
		"hop":
			if int(state.part) == 0:
				_said = -1
				sound("octo_gurgle", 0.9, 2.0, spot)
			else:
				_squeal(1.0)
		"aim":
			sound("octo_gurgle", 1.0, 1.0, spot)
		"spit":
			_from = octo().tip(arm())
			_from_2 = octo().tip(8)
			sound("ink_spit", 1.0, 0.0, _from)
			sound("whoosh", 0.8, -5.0, _from)
		"boil":
			sound("too_bright", 1.0, 3.0, octo().lamp_at())
		"flash":
			_burst_of_light()


## The camera stands far away from her, so everything is a bit louder than usual.
static func sound(n: String, pitch: float, db: float, at: Vector3) -> void: Sfx.play(n, pitch, db + LOUD, at)


func _squeal(k: float) -> void:
	sound("octo_squeal", k, 3.0, spot)
	rig.knock("nod", -5.0)
	rig.knock("hop", 4.0)


## The lamp is full: light shoots out of it to all sides.
func _burst_of_light() -> void:
	var at := octo().lamp_at()
	StormFx.burst(level, at, [StormFx.GOLD, Color(2.2, 2.1, 1.6), Color(1.8, 1.0, 0.3)], 46, 6.5, 0.26)
	StormFx.glare(level, at, Color(1.0, 0.92, 0.70), 9.0, 20.0, 0.9)
	Fx.sparkle(level, at, Color(1.0, 0.86, 0.40), 40)
	sound("crown_hit", 1.0 - round_() * 0.05, 1.0, at)
	_squeal(0.86)
	level.shake(0.45)
	Settings.buzz(70)
	TidePool.splash(level, spot, 0.7)
	pool.rock(0.9)
	for i in 10: # rays that turn away in the evening air
		var a := TAU * i / 10.0
		var ray := Props.sun_ray(Vector2(1.5, 13.0), 0.9, Color(1.0, 0.86, 0.45))
		var hub := Node3D.new()
		hub.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		hub.add_child(ray)
		ray.position.y = 6.5
		ray.rotation.z = PI
		level.add_child(hub)
		hub.global_position = at
		hub.basis = Basis(Vector3.BACK, a)
		hub.scale = Vector3(0.4, 0.05, 1)
		var t := hub.create_tween()
		t.tween_property(hub, "scale", Vector3(1, 1, 1), 0.16).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(hub, "rotation:z", a + 0.9, 0.9)
		t.tween_property(hub, "scale", Vector3(0.02, 1.1, 1), 0.55).set_ease(Tween.EASE_IN)
		t.tween_callback(hub.queue_free)


func moments() -> void:
	match state.mode:
		"enter":
			if cue(SPIT, "spit"):
				sound("ink_spit", 0.7, 6.0, DEEP)
				Fx.burst(level, Vector3(DEEP.x, 6.0, -15.5), {"size": 0.3, "amount": 30, "life": 1.2, "speed": 11.0, "spread": 16.0, "gravity": -15.0, "box": Vector3(0.6, 0.1, 0.4), "colors": TidePool.FOAM})
			if cue(DARK, "dark"):
				var at := Lighthouse.TOP
				sound("light_off", 0.6, 6.0, at)
				_blot(at + Vector3(0, 0, 1.2), 1.3)
				level.shake(0.2)
			if cue(OFF, "off"):
				sound("lamp_tear", 1.0, 1.0, Lighthouse.TOP)
				sound("whoosh", 0.6, 4.0, Lighthouse.TOP)
			if cue(PLOP, "plop"):
				sound("splash", 0.7, 6.0, DEEP)
				sound("bonk", 0.9, 4.0, DEEP)
				level.shake(0.18)
				_fountain(1.0)
			if cue(LEAP, "leap"):
				sound("splash", 0.6, 6.0, DEEP)
				sound("whoosh", 0.55, 5.0, DEEP)
				_fountain(1.5)
			if cue(DOWN - 0.95, "stones"):
				sound("stone_out", 0.7, 3.0, HOME)
				level.shake(0.15)
			if cue(DOWN, "down"):
				_land(1.5)
				sound("eagle_slam", 0.8, 5.0, spot)
			if cue(DOWN + 0.55, "roar"):
				sound("octo_roar", 0.94, 4.0, spot)
				level.shake(0.30)
			for i in 2:
				if cue(POSTS + 0.18 * i, "post%d" % i):
					var who: String = ["orange", "coral"][i]
					sound("clang", 0.8 + 0.1 * i, 0.0, POST[who])
					Fx.dust(level, POST[who], 14)
			if cue(LIGHT, "light"):
				sound("light_on", 0.7, 3.0, spot)
				sound("beam", 0.8, 2.0, spot)
		"hop":
			if cue(0.38, "up"):
				sound("splash", 1.1, 0.0, spot)
				TidePool.splash(level, spot, 0.25)
				sound("leap", 0.6, 3.0, spot)
			if cue(0.93, "down"):
				_land(0.7)
		"spit":
			if cue(FLY, "hit"):
				if (state.aim as String).begins_with("light_"):
					level.shake(0.12)
				else:
					_blot(state.at, 1.0)
					_wet_for = 0.0
					_puddle.position = (state.at as Vector3) + Vector3(0, 0.02, 0)
					_puddle.rotation.y = float(state.n) * 1.7
			if cue(FLY + 0.30, "mock") and mocks():
				sound("octo_gurgle", 1.22, 2.0, spot)
		"flash":
			if cue(0.68, "down"):
				_land(1.1)
			if cue(1.05, "daze"):
				sound("octo_gurgle", 0.74, 1.0, spot)
			if cue(1.95, "daze2") and state.hp > 0:
				sound("octo_gurgle", 0.82, 1.0, spot)
		"home":
			if cue(0.12, "daze"):
				sound("octo_gurgle", 0.68, 1.0, spot)
			if cue(FREE, "free"):
				_give_back()
			if cue(2.6, "yawn"):
				sound("octo_sigh", 1.0, 5.0, spot)
			if cue(4.1, "sink"):
				TidePool.splash(level, spot, 0.2)
				sound("sink", 0.8, 0.0, spot)


## She comes down in the water.
func _land(k: float) -> void:
	rig.thump(k)
	TidePool.splash(level, spot, k)
	pool.rock(0.7 * k)
	sound("splash", 0.95 - 0.12 * k, 1.0 + 3.0 * k, spot)
	sound("tentacle", 0.9 - 0.1 * k, -3.0 + 3.0 * k, spot)
	sound("land", 0.6, 1.0, spot)
	level.shake(0.16 + 0.18 * k)


## Water shoots up behind the hills.
func _fountain(k: float) -> void:
	for i in 3:
		Fx.burst(level, Vector3(DEEP.x + (i - 1) * 1.2, 5.6, -15.0), {"size": 0.42, "amount": int(26 * k), "life": 1.5, "speed": 13.0 * k, "spread": 20.0, "gravity": -15.0, "box": Vector3(1.0, 0.1, 0.6), "colors": TidePool.FOAM})


## Ink bursts here.
func _blot(at: Vector3, k: float) -> void:
	sound("ink_splat", 1.0, 1.0, at)
	Fx.burst(level, at + Vector3(0, 0.3, 0), {"size": 0.24, "amount": int(44 * k), "life": 0.9, "speed": 7.0, "spread": 70.0, "gravity": -16.0, "box": Vector3(0.4, 0.1, 0.4), "colors": INK})
	StormFx.wave(level, at, 1.9 * k, 0.4 * k, INK)
	level.shake(0.10)


# --- Every picture ---------------------------------------------------------------------------------

func _dark() -> bool: return fighting() and not (state.mode == "enter" and _t < DARK) and not (state.mode == "home" and _t > DOCK)


func shows(delta: float) -> void:
	_set_up(delta)
	dusk.want = 1.0 if _dark() else 0.0
	dusk.quick = 1.4 if state.mode == "enter" else 0.55
	_lighthouse()
	_look(delta)
	_show_beams(delta)
	_show_sun(delta)
	_show_ink(delta)
	var tour: bool = state.mode == "enter" and _t > 0.12 and _t < DOWN - 0.15 or state.mode == "home" and _t > 1.35 and _t < NAP - 0.5
	_tour = move_toward(_tour, 1.0 if tour else 0.0, delta * (2.6 if tour else 1.9))
	if state.mode == "asleep":
		_tour = 0.0
	var near: bool = state.mode == "enter" and _t > DOWN - 0.1 and _t < POSTS - 0.15 or state.mode == "boil" or state.mode == "flash" and _t > 0.05 and (_t < FLASH - 0.7 or state.hp <= 0) or state.mode == "home" and _t < 1.4
	_close = move_toward(_close, 1.0 if near else 0.0, delta * (2.8 if near else 1.7))


## Pool, stones, posts and buckets come out of the floor and go again.
func _set_up(delta: float) -> void:
	var on: bool = state.mode != "still" and not (state.mode == "enter" and _t < POSTS)
	var end: bool = over() or state.mode == "home" and _t > 1.4
	for i in 2:
		var who: String = ["orange", "coral"][i]
		var there: bool = on and not end and not (state.mode == "enter" and _t < POSTS + 0.18 * i)
		var p := post(who)
		p.up = (1.0 if there else 0.0) if delta < 0.0 else move_toward(p.up, 1.0 if there else 0.0, delta / 0.45)
		var g := rag(who)
		var later: bool = there and not (state.mode == "enter" and _t < POSTS + 0.35 + 0.18 * i)
		g.up = (1.0 if later else 0.0) if delta < 0.0 else move_toward(g.up, 1.0 if later else 0.0, delta / 0.35)
	var wet: bool = state.mode != "still" and not (state.mode == "enter" and _t < DOWN)
	var dry: bool = state.mode != "still" and not (state.mode == "enter" and _t < DOWN - 0.95)
	pool.full = (1.0 if wet else 0.0) if delta < 0.0 else move_toward(pool.full, 1.0 if wet else 0.0, delta / 0.5)
	pool.stones = (1.0 if dry else 0.0) if delta < 0.0 else move_toward(pool.stones, 1.0 if dry else 0.0, delta / 0.55)
	pool.show_(maxf(delta, 0.0), spot, clampf(1.0 - octo().lift * 1.4, 0.0, 1.0) if wet else 0.0)


## The lamp room of the lighthouse: it stands there, falls into the sea, or is on her head.
func _lighthouse() -> void:
	if tower == null:
		return
	var dark: bool = _dark() or over() and not state.mode == "asleep"
	rays.visible = not dark
	var gold: bool = state.mode == "asleep" or state.mode == "home" and _t > DOCK
	if gold != rays.get_meta("gold", false): # it shines twice as bright as before, and golden
		rays.set_meta("gold", gold)
		for n: MeshInstance3D in rays.get_children():
			var m := n.material_override as ShaderMaterial
			m.set_shader_parameter("tint", Color(1.0, 0.76, 0.28) if gold else Color(1.0, 0.92, 0.65))
			m.set_shader_parameter("strength", 0.95 if gold else 0.42)
	dusk.warm = 1.0 if gold else 0.0
	var falls: bool = state.mode == "enter" and _t > OFF
	tower.visible = state.mode == "still" or state.mode == "enter" and _t < PLOP
	if not falls:
		tower.global_transform = Transform3D(Basis.IDENTITY, Lighthouse.TOP)
		if state.mode == "enter" and _t > DARK: # it rocks before it falls
			tower.rotation.z = sin(_t * 34.0) * 0.10
		return
	var u := clampf((_t - OFF) / (PLOP - OFF), 0.0, 1.0)
	var at := Lighthouse.TOP.lerp(Vector3(DEEP.x, 2.0, -17.0), u) + Vector3(0, 4.2 * 4.0 * u * (1.0 - u), 0)
	tower.global_transform = Transform3D((Basis(Vector3(0.3, 0, 1).normalized(), u * TAU * 1.15)).scaled(Vector3.ONE * lerpf(1.0, 0.5, u)), at)


const FREE := 0.95 ## seconds into the end until her lamp comes off
const DOCK := 3.5 ## and until it is back in its place


## Her lamp rises like a balloon and sits down on the tower again.
func _give_back() -> void:
	var from := octo().lamp_at()
	give(Lighthouse.lamp_room(), Lighthouse.TOP, Vector3.ZERO, true)
	var c := _prize
	sound("crown_fly", 0.8, 3.0, from)
	Fx.sparkle(level, from, Color(1.0, 0.86, 0.40), 30)
	rig.knock("squash", 3.0)
	rig.knock("nod", -4.0)
	var way := func(u: float):
		var k := smoothstep(0.0, 1.0, u)
		c.global_position = from.lerp(Lighthouse.TOP, k) + Vector3(0, 2.4 * sin(PI * k), 0)
		c.rotation = Vector3(0, TAU * 1.5 * k, 0.16 * sin(u * 11.0) * (1.0 - u))
		c.scale = Vector3.ONE * lerpf(0.40, 1.0, smoothstep(0.15, 0.95, u))
	way.call(0.0)
	var t := c.create_tween()
	t.tween_method(way, 0.0, 1.0, DOCK - FREE)
	t.tween_callback(func():
		c.rotation = Vector3.ZERO
		sound("crown_land", 0.8, 4.0, Lighthouse.TOP)
		sound("light_on", 0.7, 5.0, Lighthouse.TOP)
		sound("fog_horn", 1.0, 3.0, Lighthouse.TOP)
		StormFx.burst(level, Lighthouse.TOP, [StormFx.GOLD, Color(2.0, 1.9, 1.4)], 40, 7.0, 0.3)
		StormFx.glare(level, Lighthouse.TOP, Color(1.0, 0.85, 0.5), 9.0, 26.0, 1.0)
		level.shake(0.14)
		for p: Player in level.players.values():
			p.do_emote("cheer", 2.6))
	t.tween_property(c, "scale", Vector3(1.2, 0.75, 1.2), 0.09)
	t.tween_property(c, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Whom she looks at, and whether she shivers, laughs or keeps a light off.
func _look(delta: float) -> void:
	var o := octo()
	var mode: String = state.mode
	o.gaze = Vector3.INF
	if mode in ["aim", "spit"]:
		o.gaze = state.at
	elif mode == "home" and is_instance_valid(_prize) and _t < 2.7:
		o.gaze = _prize.global_position
	elif mode in ["sit", "enter", "hop"]:
		var who: String = ["orange", "coral"][int(level.clock * 0.35) % 2]
		o.gaze = (level.players[who] as Player).get_global_transform_interpolated().origin + Vector3(0, 1.2, 0)
	var pains: bool = state.flow > 0 and shining() or mode == "boil"
	o.strain = move_toward(o.strain, (1.8 if mode == "boil" else 1.0) if pains else 0.0, delta * 4.0)
	o.wiggle = move_toward(o.wiggle, 1.0 if _shade != "" and mode == "sit" else 0.0, delta * 3.0)
	o.laugh = move_toward(o.laugh, 1.0 if mocks() else 0.0, delta * 5.0)
	o.charge = move_toward(o.charge, 1.0 if pains else 0.0, delta * 3.0)
	o.crown = maxf(o.crown, 0.25 + 0.55 * _lit if turning() else 0.0)
	_sparks.emitting = pains
	_sparks.global_position = o.lamp_at() + Vector3(0, 0.6, 0)
	_paddle -= delta * absf(_drift)
	if _paddle < 0.0 and shining(): # her arms splash a little while she creeps
		_paddle = 0.42
		var side := signf(_drift)
		var w := spot + Vector3(side * randf_range(2.6, 4.0), 0, randf_range(-0.6, 3.4))
		Fx.burst(level, Vector3(clampf(w.x, TidePool.LEFT + 0.5, TidePool.RIGHT - 0.5), TidePool.LEVEL_, w.z), {"size": 0.17, "amount": 8, "life": 0.6, "speed": 3.4, "spread": 40.0, "gravity": -12.0, "box": Vector3(0.3, 0.02, 0.3), "colors": TidePool.FOAM})
		sound("tentacle", randf_range(0.85, 1.05), -15.0, w)
	_lamp_light.visible = not rig.gold_off and _body.visible
	_lamp_light.light_energy = (1.7 + 2.6 * _lit + (6.0 * _t / BOIL if mode == "boil" else 0.0)) * (1.0 - 0.8 * rig.asleep)
	_lamp_light.global_position = o.lamp_at() + Vector3(0, 0.1, 1.0)
	for i in 2:
		_fill_lights[i].global_position = spot + Vector3([-3.0, 3.0][i], 3.4 + o.lift, 5.2)
		_fill_lights[i].light_energy = [1.7, 1.5][i] * dusk.power


## Her light on both mirrors, and what each mirror makes of it.
func _show_beams(delta: float) -> void:
	var o := octo()
	var src := o.lamp_at()
	var on: bool = turning() and not (state.mode == "flash" and _t > 0.12) or state.mode == "enter" and _t > LIGHT
	_shines = move_toward(_shines, 1.0 if on else 0.0, delta * (4.0 if on else 7.0))
	for who: String in POST:
		var had: bool = _hold[who]
		var fades: bool = state.mode == "flash" and _shines > 0.01 # the ring goes out as it is
		_hold[who] = had if fades else on and state.mode != "enter" and (state.mode == "boil" or reaches(who, had))
		if _hold[who] and not had: # this phone hears and feels it at once
			sound("mirror", 1.0 if who == "orange" else 1.12, 1.0, mirror(who))
			if who == level.active:
				Settings.buzz(25)
	_shut_for = _shut_for + delta if _hold.orange and _hold.coral else 0.0
	var shut: bool = _shut_for > 0.0 and (state.flow > 0 or _shut_for < 0.5 or not shining()) # the host has to see it too
	if shut and not _rings and state.mode != "hop" and level.clock - _rang > 1.2:
		_rang = level.clock
		sound("light_ring", 1.0, 2.0, octo().lamp_at())
	_rings = shut
	_gold = move_toward(_gold, 1.0 if shut else 0.0, delta * 5.0)
	if _gold > 0.02 and Settings.sfx > 0.01: # a shimmer as long as the light runs round
		if not _shimmer.playing:
			_shimmer.play()
		_shimmer.global_position = octo().lamp_at()
		_shimmer.volume_db = linear_to_db(_gold) + 6.0 + 4.0 * _lit
		_shimmer.pitch_scale = 1.0 + 0.22 * _lit
	elif state.mode == "home" and _t > FREE and _t < DOCK and is_instance_valid(_prize) and Settings.sfx > 0.01: # it flies home with her lamp
		if not _shimmer.playing:
			_shimmer.play()
		_shimmer.global_position = _prize.global_position
		_shimmer.volume_db = 10.0
		_shimmer.pitch_scale = 0.8 + 0.4 * (_t - FREE) / (DOCK - FREE)
	elif _shimmer.playing:
		_shimmer.stop()
	var space := level.get_world_3d().direct_space_state
	var laid := ""
	for who: String in POST:
		var p := post(who)
		var mate := level.other(who)
		var m := p._plate.global_position
		var black: bool = p.state.black
		p.out = leaves(who, p.angle, spot.x)
		var az := deg_to_rad(p.out)
		var flat := Vector3(sin(az), 0, -cos(az))
		var to := Vector3.ZERO
		var normal := Vector3.UP
		var hit := false
		if _hold[who]: # on the glass, as far from its middle as the light really is
			var q := post(mate)
			var side := q._plate.global_basis.x
			side = side if side.z > 0.0 else -side
			to = q._plate.global_position + side * clampf(beside(who, p.angle, spot.x) / (CATCH[round_()] * HANG), -1.0, 1.0) * 0.82
		else:
			var dir := (flat * mirror(who).distance_to(mirror(mate)) - Vector3(0, LightPost.GLASS_AT.y, 0)).normalized()
			var end := m + dir * 30.0
			var ray := PhysicsRayQueryParameters3D.create(m + dir * 0.4, end, Level.SOLID | Level.BEAST)
			var got := space.intersect_ray(ray)
			if not got.is_empty():
				end = got.position
				normal = got.normal
				hit = got.collider == _bulk
			var y := pool._water.position.y if TidePool.inside(end) and end.z < TidePool.FRONT else -99.0
			if end.y < y: # it lies on the water
				end = m.lerp(end, clampf((m.y - y) / maxf(m.y - end.y, 0.01), 0.0, 1.0))
				normal = Vector3.UP
			to = end
			if hit:
				laid = who
		var was: Vector3 = _ends.get(who, to)
		_ends[who] = to if delta <= 0.0 or was.distance_to(to) > 14.0 else was.lerp(to, 1.0 - exp(-22.0 * delta))
		p.face(src - m, (_ends[who] as Vector3) - m)
		p.star = move_toward(p.star, (1.0 if _gold > 0.5 else (0.75 if _hold[mate] else 0.35)) * _shines, delta * 5.0)
		p.star_at = _ends[mate] if _hold[mate] else m
		p.star_color(Color(CORES[mate]).lerp(Color(1.0, 0.93, 0.70), _gold) * 1.8 if _hold[mate] or _gold > 0.0 else Color(1.1, 1.4, 1.7))
		p.wish = LIGHTS[mate]
		p.wanted = move_toward(p.wanted, 1.0 if mate == level.active and on and not _hold[mate] and not black and state.mode != "enter" and (round_() == 0 or level.clock - _news < 9.0) else 0.0, delta * 4.0)
		var power := _shines * (0.0 if black else 1.0)
		var beam: LightBeam = _beams[who]
		var core: Color = (CORES[who] as Color).lerp(BRIGHT, _gold)
		beam.span(m, _ends[who], (LIGHTS[who] as Color).lerp(GOLD, _gold), core, lerpf(0.13, 0.15, _gold), power * (1.0 - 0.35 * _gold), delta, level.cam, lerpf(6.0, 13.0, _gold))
		var in_: LightBeam = _beams["to_" + who]
		if _gold > 0.5: # the light comes back
			in_.span(m, src, GOLD, BRIGHT, lerpf(0.07, 0.17, _gold), _shines, delta, level.cam, 13.0)
		else:
			in_.span(src, m, PALE, Color(0.86, 0.95, 1.0), 0.07, _shines, delta, level.cam, 7.0)
		var spot_: Node3D = _patch[who]
		spot_.visible = power > 0.05 and not _hold[who]
		var bright: OmniLight3D = _glows[who]
		bright.visible = power > 0.05
		bright.light_energy = power * (1.5 + _gold)
		bright.light_color = (LIGHTS[who] as Color).lerp(GOLD, _gold)
		bright.global_position = (_ends[who] as Vector3) + normal * 0.7
		var sparks: CPUParticles3D = _fizz[who]
		sparks.emitting = spot_.visible
		sparks.global_position = _ends[who]
		if spot_.visible:
			var n := normal.normalized()
			var x := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.UP).normalized()
			spot_.global_transform = Transform3D(Basis(x, n, x.cross(n)).scaled(Vector3.ONE * power * (1.0 + 0.06 * sin(_t * 9.0))), (_ends[who] as Vector3) + n * 0.05)
	_shaded = move_toward(_shaded, 1.0 if laid != "" else 0.0, delta * 2.6)
	if laid != "" and _shaded > 0.8 and _shade == "":
		_shade = laid
		if state.mode == "sit":
			sound("octo_gurgle", 1.18, -5.0, spot)
	elif _shaded <= 0.0:
		_shade = ""
	_show_guide()


## A row of dots that runs from your light to the mirror where it belongs, while you learn it.
func _show_guide() -> void:
	var who := level.active
	var p := post(who)
	var on: bool = shining() and not _hold[who] and (round_() == 0 or level.clock - _news < 9.0)
	_guide_node.visible = on
	var mate := level.other(who)
	var dirty: bool = turning() and post(mate).state.black and rag(mate).state.by == ""
	var arrow: Node3D = _arrows[who] # to your crank as long as you learn it, and to the cloth when your friend needs you
	arrow.visible = dirty or on and p.state.by == "" and round_() == 0
	(_arrows[mate] as Node3D).visible = false
	if arrow.visible:
		var hop := absf(sin(level.clock * 3.6)) * 0.35
		arrow.global_position = (RAG[mate] as Vector3) + Vector3(0, 1.75 + hop, 0) if dirty else (POST[who] as Vector3) + Vector3(0, 2.6 + hop, 1.0)
	if not on:
		return
	_guide_mat.albedo_color = Color(CORES[who]).lerp(LIGHTS[who], 0.6) * 1.35
	var from := deg_to_rad(p.out)
	var to := deg_to_rad(bearing(mirror(who), mirror(mate)))
	var r := mirror(who).distance_to(mirror(mate))
	var run := fmod(level.clock * 1.1, 1.0)
	var low: float = (_ends[who] as Vector3).y
	for i in _guide.instance_count:
		var u := (i + run) / _guide.instance_count
		var a := lerpf(from, to, u)
		var at := Vector3(POST[who].x + sin(a) * r, lerpf(low + 0.25, mirror(who).y, u), mirror(who).z - cos(a) * r)
		var k := minf(sin(u * PI) * 1.8, 1.0) * clampf(absf(to - from) * 5.0, 0.0, 1.0)
		_guide.set_instance_transform(i, Transform3D(Basis(Vector3(1, 1, 0).normalized(), level.clock * 3.0 + i).scaled(Vector3.ONE * maxf(k * (0.20 + 0.14 * u), 0.001)), at))


## The rays round her lamp: one after the other begins to burn, in three groups.
func _show_sun(delta: float) -> void:
	var want := light() if turning() else (0.0 if state.mode != "home" else 1.0)
	if state.mode == "flash":
		want = 1.0 if _t < 0.5 else 0.0
	_lit = move_toward(_lit, want, delta * (1.6 if want > _lit else 1.2))
	_sun_node.visible = turning() and not rig.gold_off and not (state.mode == "flash" and _t > 1.1)
	if not _sun_node.visible:
		return
	var c := octo().lamp_at()
	var z := (level.cam.global_position - c).normalized()
	var x := Vector3.UP.cross(z).normalized()
	var y := z.cross(x)
	var pulse := 0.5 + 0.5 * sin(_t * 12.0)
	for i in RAYS * 2: # each ray has a dark edge behind it
		var k := i % RAYS
		var a := deg_to_rad((k - (RAYS - 1) * 0.5) * 25.0 + (k / 3 - 1) * 10.0)
		var dir := x * sin(a) + y * cos(a)
		var burn := clampf(_lit * RAYS - k, 0.0, 1.0)
		var next: bool = k == int(_lit * RAYS + 0.001) and state.flow > 0
		var long := 0.46 + 0.42 * burn + (0.16 * pulse if next else 0.0)
		var w := 0.27 + 0.06 * burn
		var edge := 0.0 if i < RAYS else 0.13
		var at := c + dir * (1.42 + long * 0.5) + z * (0.35 if i < RAYS else 0.2)
		_sun.set_instance_transform(i, Transform3D(Basis((dir.cross(z)).normalized() * (w + edge), dir * (long + edge), z * 0.10), at))
		_sun.set_instance_color(i, Color(0.05, 0.05, 0.14) if i >= RAYS else (Color(0.24, 0.29, 0.52).lerp(Color(1.5, 0.98, 0.16), burn) if not next else Color(0.7, 0.62, 0.45).lerp(Color(1.5, 0.98, 0.16), pulse)))


## Balls, rings, puddles, and the ink on your own screen.
func _show_ink(delta: float) -> void:
	var mode: String = state.mode
	var goal: String = state.aim
	var glass := goal.begins_with("light_")
	var all: float = AIM[round_()] * ease_() + FLY
	var u := -1.0
	if mode == "aim":
		u = _t / all
	elif mode == "spit" and _t < FLY + 0.05:
		u = (all - FLY + _t) / all
	if u >= 0.0 and not glass:
		_red.put((state.at as Vector3) + Vector3(0, 0.06, 0)) # over puddles
	_red.fill(u if not glass else -1.0)
	for who: String in POST:
		var p := post(who)
		p.warned = move_toward(p.warned, 1.0 if u >= 0.0 and goal in ["light_" + who, "light_both"] else 0.0, delta * 5.0)
	# the ball grows at the tip of her arm and flies
	_ball.visible = mode == "aim" and _t > 0.25 or mode == "spit" and _t < FLY or mode == "enter" and _t > SPIT and _t < DARK
	_second.visible = _ball.visible and goal == "light_both" and mode != "enter"
	if _ball.visible:
		_ball.rotation = Vector3(_t * 9.0, _t * 7.0, 0)
		if mode == "aim":
			_ball.global_position = octo().tip(arm())
			_second.global_position = octo().tip(8)
			_ball.scale = Vector3.ONE * clampf((_t - 0.25) / (all - FLY - 0.45), 0.05, 1.0) * 1.35
		elif mode == "spit":
			_ball.global_position = _flight(_from, mirror("orange") if goal == "light_both" else (state.at as Vector3) + Vector3(0, 0.0 if glass else 0.3, 0), _t / FLY)
			_second.global_position = _flight(_from_2, mirror("coral"), _t / FLY)
			_ball.scale = Vector3.ONE * (1.35 + 0.2 * sin(_t * 30.0))
		else:
			_ball.global_position = _flight(Vector3(DEEP.x, 2.0, -17.0), Lighthouse.TOP, (_t - SPIT) / (DARK - SPIT))
			_ball.scale = Vector3.ONE * 1.7
		_second.scale = _ball.scale
		_second.rotation = -_ball.rotation
	(_ball.get_child(0) as CPUParticles3D).emitting = _ball.visible
	(_second.get_child(0) as CPUParticles3D).emitting = _second.visible
	_wet_for += delta
	_puddle.visible = _wet_for < 3.0
	if _puddle.visible:
		_puddle.scale = Vector3.ONE * maxf(minf(_wet_for * 9.0, 1.0) * clampf((3.0 - _wet_for) * 1.2, 0.0, 1.0), 0.01)
	var hit: float = state["wet_" + level.active]
	_ink.show_ink(level.clock - hit if fighting() and mode != "home" and not level.done else -1.0, WET)


static func _flight(from: Vector3, to: Vector3, k: float) -> Vector3: return from.lerp(to, k) + Vector3(0, 2.4 * 4.0 * k * (1.0 - k), 0)


# --- Building --------------------------------------------------------------------------------------

func _build() -> void:
	dice.seed = level.rng.randi()
	pool = TidePool.new()
	add_child(pool)
	pool.build(level)
	dusk = Dusk.new(level)
	dusk.position = Vector3(HOME.x, -2.0, 4.0)
	add_child(dusk)
	_ink = InkScreen.new()
	add_child(_ink)
	_red = red(Warn.ring(RING))
	rig.skin.set_shader_parameter("edge", 0.55)
	rig.skin.set_shader_parameter("rim", Color(1.0, 0.72, 0.62))
	for q: Array in [[Vector3(-3.0, 3.4, 5.2), 1.7], [Vector3(3.0, 3.4, 5.2), 1.5]]: # she stands out from the evening
		var l := Props.light(q[0], Color(1.0, 0.90, 0.84), q[1], 7.5)
		l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_body.add_child(l)
		_fill_lights.append(l)
	_lamp_light = Props.light(Vector3.ZERO, Color(1.0, 0.86, 0.58), 1.7, 8.0)
	_lamp_light.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_lamp_light)
	for who: String in POST:
		for k: String in [who, "to_" + who]:
			var b := LightBeam.new()
			add_child(b)
			b.visible = false
			_beams[k] = b
		var m := StandardMaterial3D.new() # a patch of light, in blocks
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.disable_fog = true
		m.vertex_color_use_as_albedo = true
		var c: Color = LIGHTS[who]
		var disc := []
		for row: Array in [[0.0, 1.8], [0.3, 1.5], [-0.3, 1.5], [0.6, 0.9], [-0.6, 0.9]]:
			disc.append([Vector3(0, 0, row[0]), Vector3(row[1], 0.02, 0.29), c])
		for row: Array in [[0.0, 0.9], [0.3, 0.6], [-0.3, 0.6]]:
			disc.append([Vector3(0, 0.02, row[0]), Vector3(row[1], 0.02, 0.29), CORES[who]])
		var n := Vox.node(disc, 0.0, m)
		m.albedo_color = Color(1.25, 1.25, 1.25, 0.85)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.set_meta("soft", true)
		loose(n)
		_patch[who] = n
		var l := Props.light(Vector3.ZERO, c, 1.5, 4.5)
		l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		l.visible = false
		add_child(l)
		_glows[who] = l
		var f := Fx.emitter({"size": 0.10, "glow": true, "once": false, "amount": 14, "life": 0.6, "speed": 2.4, "spread": 50.0, "gravity": -3.0, "box": Vector3(0.4, 0.05, 0.4), "colors": [c, CORES[who], Color.WHITE]})
		f.emitting = false
		f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(f)
		_fizz[who] = f
		_arrows[who] = _arrow(Props.who_color(who))
	_sparks = Fx.emitter({"size": 0.15, "glow": true, "once": false, "amount": 26, "life": 0.9, "speed": 4.6, "spread": 70.0, "gravity": -5.0, "damp": 1.0, "box": Vector3(0.6, 0.2, 0.6), "colors": [GOLD, BRIGHT, Color.WHITE]})
	_sparks.emitting = false
	_sparks.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_sparks)
	for n: Node3D in _stars.get_children(): # her lamp is wide
		n.position *= 1.75
		n.scale = Vector3.ONE * 1.5
	_shimmer.stream = Sfx.loop_stream("loop_ring")
	for a: AudioStreamPlayer3D in [_shimmer, _gain]:
		a.bus = "World"
		a.unit_size = 14.0
		a.max_distance = 60.0
		add_child(a)
	_build_sun()
	_build_ink()


func _arrow(col: Color) -> Node3D:
	var b := []
	for q: Array in [[0.80, 0.40, 0.70], [0.34, 1.30, 0.24], [0.11, 0.92, 0.24], [-0.12, 0.54, 0.24], [-0.34, 0.18, 0.22]]:
		b.append([Vector3(0, q[0], -0.05), Vector3(q[1] + 0.20, q[2] + 0.18, 0.18), Color(1.0, 0.99, 0.95)])
		b.append([Vector3(0, q[0], 0.02), Vector3(q[1], q[2], 0.22), col.lightened(0.08)])
	var m := StandardMaterial3D.new() # it shall not get dark in the evening
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.disable_fog = true
	return loose(Vox.node(b, 0.0, m))


func _build_sun() -> void:
	_sun = MultiMesh.new()
	_sun.transform_format = MultiMesh.TRANSFORM_3D
	_sun.use_colors = true
	var box := BoxMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	box.material = m
	_sun.mesh = box
	_sun.instance_count = RAYS * 2
	_sun_node = MultiMeshInstance3D.new()
	_sun_node.multimesh = _sun
	_sun_node.custom_aabb = AABB(Vector3(55, -5, -25), Vector3(30, 25, 40))
	_guide = MultiMesh.new()
	_guide.transform_format = MultiMesh.TRANSFORM_3D
	var w := BoxMesh.new()
	_guide_mat = StormFx._light(Color.WHITE)
	w.material = _guide_mat
	_guide.mesh = w
	_guide.instance_count = 9
	_guide_node = MultiMeshInstance3D.new()
	_guide_node.multimesh = _guide
	_guide_node.custom_aabb = AABB(Vector3(50, 0, -15), Vector3(40, 5, 30))
	for n: MultiMeshInstance3D in [_sun_node, _guide_node]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		n.set_meta("soft", true)
		n.visible = false
		add_child(n)


func _build_ink() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var b := [[Vector3.ZERO, Vector3(0.62, 0.62, 0.62), INK[0]]]
	for i in 9:
		b.append([Vector3(r.randf_range(-0.3, 0.3), r.randf_range(-0.3, 0.3), r.randf_range(-0.3, 0.3)), Vector3.ONE * r.randf_range(0.24, 0.42), INK[i % 3]])
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]: # it shimmers, so one sees it against the dark hills
		b.append([d * 0.34 + Vector3(0.05, 0.08, -0.06), Vector3(0.20, 0.20, 0.20), Color(0.52, 0.28, 1.0), true])
	for i in 2:
		var n := loose(Vox.node(b, 0.03))
		var drops := Fx.emitter({"size": 0.16, "once": false, "amount": 18, "life": 0.55, "speed": 1.2, "spread": 180.0, "gravity": -9.0, "box": Vector3(0.2, 0.2, 0.2), "colors": INK})
		drops.emitting = false
		n.add_child(drops)
		if i == 0:
			_ball = n
		else:
			_second = n
	var p := []
	for i in 26:
		var a := r.randf() * TAU
		var d := 1.25 * sqrt(r.randf())
		var s := r.randf_range(0.35, 0.75) * (1.2 - d * 0.45)
		p.append([Vector3(cos(a) * d, 0.02 + i * 0.0015, sin(a) * d), Vector3(s, 0.05, s), INK[i % 3]])
	_puddle = loose(Vox.node(p, 0.0))
	_puddle.set_meta("soft", true)


func _build_bulk() -> void:
	var trunk := BoxShape3D.new()
	trunk.size = Vector3(1.8, 2.8, 1.7) * SIZE
	_bump(trunk, Vector3(0, 1.4 * SIZE, 0))
	_bump_bone("Mantle", 0.92, Vector3(0, 0.75, 0))
	for i in 8:
		_bump_bone("Arm%da" % (i + 1), 0.30)
		_bump_bone("Arm%dc" % (i + 1), 0.26)
