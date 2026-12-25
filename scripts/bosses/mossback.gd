class_name Mossback
extends Boss
## The boss of Creek Crossing, the mossy bridge over the last creek: it is a turtle. He charges at
## whoever steps onto the big wooden plate. That plate is one end of a see-saw, on the other end you
## load weights. If they weigh exactly as much as he does, and somebody holds the brake while he
## lands on it, he tips over onto his side, and both pull at the golden weight on his shell. Too
## light, too heavy or no brake, and the plate throws him back. After each round he drinks from his
## pond and gets heavier, and in the last round he keeps drinking.

const Y := 1.0
const SIZE := 1.2
const BED := Vector3(100.5, 0.30, -1.7) ## in the creek, like a bridge
const STAND := Vector3(95.3, Y, -2.4)
const PLATE := Vector3(87.2, Y, -2.4)
const HALF := 1.9 ## half of the plate
const LIE := 0.75 ## he falls over toward you, to this z
const WEST := -PI * 0.5
const PAN := Vector3(94.4, Y, 2.9)
const BRAKE := Vector3(91.2, Y, 3.1)
const POND := Vector3(92.3, Y, -5.3)
const PADS := [84.9, 86.7, 88.5, 90.3, 92.1] ## x of the weights, at z 5.1
const LANE := 2.3 ## half as wide as the red strip, as wide as his shell
const LANE_END := 83.4 ## as far as his head comes
const CYCLE := [10, 11, 12] ## in the last round he drinks on and on
const WARN := [1.5, 1.35, 1.25]
const AIM := [1.4, 1.3, 1.2]
const JETS := [8.0, 6.6, 6.0] ## seconds between two jets of water
const DOWN := [9.0, 8.0, 7.5]
const APART := [99.0, 3.0, 1.4] ## so many seconds may lie between the two pulls
const GULP := 10.0
const TOSS := {"light": 0.7, "heavy": 3.3, "brake": 1.7, "alone": 1.7, "hit": 1.3, "up": 2.2}
const WATER := [Color(0.62, 0.90, 1.0), Color(0.36, 0.72, 0.96), Color(0.92, 0.98, 1.0)]
const WOOD := Color(0.62, 0.42, 0.26)

var _plate: Node3D
var _tilt := 0.0
var _tilt_v := 0.0
var _lane: Warn
var _wet: Warn
var _stream_: Node3D
var _number: Label3D
var _drops: Array[MeshInstance3D] = []
var _marks: Array[MeshInstance3D] = [] ## who has pulled already
var _bolts: MeshInstance3D
var _stones: Array[Node3D] = []
var _stones_up := 0.0
var _shore: CollisionShape3D
var _pond: Node3D
var _cool := 0.0 ## host
var _next_at := "orange" ## host: whom the next jet is for
var _hit := false
var _brake_was := -9.0
var _brake_by := ""
var _done := false
var _best: Array = [] ## the weights that belong on the scale, for the companion
var _best_for: Array = []
var _best_since := 0.0
var _v_seen := 0.0
var _at_seen := Vector3.ZERO


## Puts him and everything he needs into the level.
static func settle(l: Level, r: RandomNumberGenerator) -> void:
	var m := Mossback.new()
	var loads := [1, 2, 3, 4, 5]
	for i in range(4, 0, -1):
		var j := r.randi_range(0, i)
		var q: int = loads[i]
		loads[i] = loads[j]
		loads[j] = q
	l.add_part(m, "boss", BED, first(r.randi_range(4, 6)))
	var s := Machines.Scale.new()
	s.target = m.state.need
	l.add_part(s, "boss_scale", PAN)
	var b := Lever.new()
	l.add_part(b, "brake", BRAKE, {"by": "", "only": ""})
	for i in 5:
		l.add_weight("mw%d" % i, "p%d" % loads[i], Vector3(PADS[i], Y, 5.1))
	var g := GoldGrip.new()
	g.boss = m
	l.add_part(g, "boss_gold", Vector3(PLATE.x, Y, 3.0))
	var k := Pack.new()
	k.area = Rect2(83.4, -5.7, 14.4, 11.5)
	k.waves = [["boss"]]
	k.may_start = func(): return l.puzzle_done(2)
	k.start_at = [Vector3(85.2, Y + 0.05, 1.6), Vector3(85.2, Y + 0.05, 3.2)]
	k.props = ["brake", "mw0", "mw1", "mw2", "mw3", "mw4"]
	k.call_ = "The mossy bridge stands up!"
	k.won_ = "He is a bridge again. Well done!"
	l.add_part(k, "pack_boss", Vector3(k.area.get_center().x, Y, 0), {"on": false, "wave": 0, "done": false})


static func first(need: int) -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "hero": "", "why": "", "need": need, "next": 0.0, "who": "", "to": Vector3.ZERO, "pulls": [], "pulled": 0.0}


func _init() -> void:
	super()
	title = "Mossback"


func _make() -> BossRig:
	var r := MossbackRig.new()
	r.size = SIZE
	return r


func _build_bulk() -> void:
	var b := BoxShape3D.new()
	b.size = Vector3(3.7, 3.2, 4.1) * SIZE
	_bump(b, Vector3(0, 1.75, -0.1) * SIZE)
	_bulk.get_child(-1).set_meta("only", ["still", "enter", "wait", "aim", "jet", "warn", "run", "drink", "asleep"])
	var s := BoxShape3D.new() # on his side
	s.size = Vector3(3.7, 3.4, 4.1) * SIZE
	_bump(s, Vector3(0.75, 1.6, -0.1) * SIZE)
	_bulk.get_child(-1).set_meta("only", ["down", "hit"])
	var w := BoxShape3D.new() # and the plate that stands on its edge behind him
	w.size = Vector3(1.7, 3.4, HALF * 2.0)
	_bump(w, Vector3(-2.1, 1.7, 0))
	_bulk.get_child(-1).set_meta("only", ["down", "hit"])
	_bump_bone("Head", 0.62, Vector3(0, 0, 0.35))


func helpless() -> bool: return state.mode == "down"
func drowsy() -> bool: return state.mode == "home" and _t > 4.6
func crossing() -> bool: return state.mode == "asleep"
func heart() -> Vector3: return spot + Vector3(0, 2.0, 0)
func at_(who: String) -> Vector3: return level.players[who].global_position
func grip_at() -> Vector3: return Vector3(rig.gold_at().x, Y, rig.gold_at().z)
func pan() -> Machines.Scale: return level.parts.boss_scale
func brake() -> Lever: return level.parts.brake


## In the second and third round the brake belongs to one of you, so you change places.
func brake_of() -> String: return ["", "coral", "orange"][round_()]


func on_plate(who: String) -> bool:
	var d := at_(who) - PLATE
	return absf(d.x) < HALF - 0.1 and absf(d.z) < HALF - 0.1 and level.players[who].holding == ""


# --- Host: the rules -----------------------------------------------------------------------------

func steps(delta: float) -> void:
	_to_yaw = WEST
	if brake().state.by != "":
		_brake_was = level.clock
		_brake_by = brake().state.by
	match state.mode:
		"enter":
			var u := clampf((_time - 1.0) / 2.5, 0.0, 1.0)
			spot = Vector3(lerpf(BED.x, STAND.x, u), lerpf(BED.y, Y, smoothstep(0.10, 0.50, u)), lerpf(BED.z, STAND.z, u))
			if _time > 4.0:
				_cool = 6.0
				_wait()
		"wait":
			_waits(delta)
		"aim":
			if _time > float(AIM[round_()]) * ease_():
				_enter("jet")
		"jet":
			if not _done and _time > 0.12:
				_done = true
				for who: String in ["orange", "coral"]:
					if strikes(_wet, who):
						level.hurt(who, at_(who) + (spot - at_(who)).normalized())
			if _time > 0.85:
				_cool = float(JETS[round_()])
				_enter("wait")
		"warn":
			if _time > float(WARN[round_()]) * ease_():
				_hit = false
				_enter("run")
		"run":
			_run(delta)
		"toss":
			_fly(Vector3(PLATE.x, Y, LIE) if state.why == "up" else PLATE, float(TOSS.get(state.why, 1.5)))
			if _time > 2.3:
				if state.why == "up" and int(state.fails) == 0: # only after a round that was won
					_enter("drink")
				else:
					_wait()
		"tip":
			var u := clampf((_time - 0.75) / 0.55, 0.0, 1.0)
			spot = Vector3(PLATE.x, Y + sin(u * PI) * 0.9, lerpf(PLATE.z, LIE, u))
			if _time > 1.55:
				_enter("down", {"pulls": [], "pulled": 0.0})
		"down":
			if state.pulls.size() == 1 and level.clock - float(state.pulled) > float(APART[round_()]) * ease_():
				level.set_state(id, {"pulls": []}) # it has slipped back
			if _time > float(DOWN[round_()]) * ease_():
				_enter("toss", {"why": "up", "fails": int(state.fails) + 1, "pulls": []})
		"hit":
			if _time > 1.7:
				_enter("home" if state.hp <= 0 else "toss", {"why": "up", "pulls": []})
		"drink":
			_to_yaw = _yaw_drink(_time)
			if not _done and _time > 1.5:
				_done = true
				_gulp()
			if _time > 3.4:
				_wait()
		"home":
			if _time < 2.0:
				_fly(Vector3(PLATE.x, Y, LIE), 2.2)
			else: # and backwards into his creek
				var u := clampf((_time - 2.2) / 2.8, 0.0, 1.0)
				spot = Vector3(lerpf(STAND.x, BED.x, u), lerpf(Y, BED.y, smoothstep(0.45, 0.85, u)), lerpf(STAND.z, BED.z, u))
			if _time > 6.4:
				_enter("asleep")


func _enter(mode: String, more := {}) -> void:
	_done = false # what happens once in each mode
	super(mode, more)


## Thrown back by the plate, in an arc.
func _fly(from: Vector3, high: float) -> void:
	var u := clampf((_time - 0.25) / 1.05, 0.0, 1.0)
	spot = from.lerp(STAND, u) + Vector3(0, high * 4.0 * u * (1.0 - u), 0)


func _yaw_drink(t: float) -> float: return WEST - 0.62 * smoothstep(0.1, 0.9, t) * (1.0 - smoothstep(2.4, 3.2, t))


func _wait() -> void:
	_cool = maxf(_cool, 3.0)
	_enter("wait", {"who": "", "next": level.clock + GULP * ease_()})


## He watches you. Somebody on the plate makes him angry at once.
func _waits(delta: float) -> void:
	spot = STAND
	_cool -= delta
	if round_() == 2 and level.clock > float(state.next):
		_enter("drink")
		return
	if _time > 0.5:
		for who: String in ["orange", "coral"]:
			if on_plate(who):
				_enter("warn", {"who": who})
				return
	if _cool <= 0.0:
		var who := _next_at
		_next_at = level.other(who)
		if level.players[who].down:
			who = _next_at
		_enter("aim", {"to": Vector3(at_(who).x, Y, at_(who).z)})


func _run(delta: float) -> void:
	spot.x -= minf(2.5 + _time * 15.0, 9.5) * delta
	for who: String in ["orange", "coral"]:
		var at := place_of(who)
		if absf(at.z - spot.z) < LANE - 0.4 and at.x < spot.x + 1.6 and at.x > spot.x - 3.5 and at.y < Y + 1.2:
			if level.players[who].hurt_left <= 0.0:
				_hit = true
			level.hurt(who, Vector3(at.x + 1.0, at.y, spot.z - 0.01))
	if spot.x > PLATE.x:
		return
	spot.x = PLATE.x
	var on: bool = level.clock - _brake_was < 0.25 # a phone that lets go a little early is forgiven
	var held: bool = on and _brake_by != state.who
	var off: int = pan().sum() - int(state.need)
	if held and not _hit and off == 0:
		_enter("tip")
	else:
		_enter("toss", {"why": "hit" if _hit else ("alone" if on and not held else "brake" if not held else ("light" if off < 0 else "heavy")), "fails": int(state.fails) + 1})


## After a round he drinks up to the next number; in the last one he keeps drinking, and at the top
## it all comes out again.
func _gulp() -> void:
	var n: int = 8 if round_() == 1 else CYCLE[(CYCLE.find(int(state.need)) + 1) % 3]
	level.set_state(id, {"need": n})
	if round_() > 0 and brake().state.get("only", "") != brake_of():
		level.set_state("brake", {"only": brake_of(), "by": ""})


func gripped(who: String, _id: String) -> void:
	if state.mode != "down" or who in state.pulls:
		return
	if state.pulls.is_empty():
		level.set_state(id, {"pulls": [who], "pulled": level.clock})
	else:
		score("hit", {"hero": who, "pulls": state.pulls + [who]})


func grip_word(who: String, _id: String) -> String: return "PULL" if state.mode == "down" and not who in state.pulls else ""


# --- For the explorers ---------------------------------------------------------------------------

func view(_p: Player, x: Vector3) -> Array:
	var dx := clampf((x.x - 90.0) * 0.14, -0.8, 0.8)
	if state.mode in ["asleep", "home"]:
		dx += 5.0 * (1.0 if state.mode == "asleep" else smoothstep(0.4, 2.6, _t))
	return [Vector3(90.3 + dx, 10.3, 15.6), Vector3(90.3 + dx, 1.8, -0.8)]


func task(who: String) -> String:
	var off: int = pan().sum() - int(state.need)
	var mine := brake_of() in ["", who]
	match state.mode:
		"still":
			return "Look at that mossy bridge"
		"enter":
			return "The bridge stands up!"
		"wait", "drink", "aim", "jet":
			if state.mode in ["aim", "jet"] and _wet.visible and _wet.has(at_(who), 0.3):
				return "Out of the red strip!"
			if state.mode == "drink":
				return "He drinks. Look at his number!"
			if off != 0 and round_() == 2 and pan().sum() in CYCLE:
				return "Wait until he weighs %d" % pan().sum()
			if off != 0:
				return "He weighs %d: load %d more" % [state.need, -off] if off < 0 else "He weighs %d: take %d off" % [state.need, off]
			if brake().state.by == who:
				return "Hold it! %s lures him" % level.other(who).capitalize()
			if brake().state.by != "":
				return "Step onto the plate to lure him!"
			return "The load is right. Hold the brake!" if mine else "Right! %s takes the brake" % level.other(who).capitalize()
		"warn", "run":
			if who == state.who:
				return ("%s has to lure him, not you" if brake_of() == who else "%s has to hold it, not you") % level.other(who).capitalize() if brake().state.by == who else "Off the plate, he comes!"
			if brake().state.by == who:
				return "Hold the brake!"
			if _lane.visible and _lane.has(at_(who), 0.3):
				return "Out of the red strip!"
			return "Quick, hold the brake!" if off == 0 and brake().state.by == "" and mine else "He charges at %s!" % (state.who as String).capitalize()
		"tip":
			return "He tips over!"
		"down":
			return "Now your friend has to pull!" if who in state.pulls else "Both pull the golden weight!"
		"toss":
			return {"light": "Too light: %d of %d" % [pan().sum(), state.need], "heavy": "Too heavy: %d, he weighs %d" % [pan().sum(), state.need], "brake": "Nobody held the brake", "alone": "One lures, the other holds the brake", "hit": "He ran into somebody", "up": "He is up again"}.get(state.why, "")
	return "Got him!"


func hint(who: String) -> String:
	if state.mode == "down":
		return "Both of you have to pull once, and in the later rounds quickly one after the other."
	if round_() == 2:
		return "He drinks every few seconds: 10, 11, 12, and then 10 again. Load the scale for one of these numbers and wait until he has it."
	return "The scale has to show his number. Then one of you holds the brake, and the other steps onto the plate and off again as soon as the red lane appears." if who == "orange" else "Every weight shows its number in dots. He charges at whoever stands on the plate, and it only holds him while the brake is held."


func words(who: String) -> Array:
	if state.mode != "wait" or _t < 0.8:
		return []
	if pan().sum() != int(state.need):
		return ["Let's load the scale up to %d" % int(state.need), "moss%d" % round_()]
	if brake().state.by == who:
		return ["I hold the brake. Step onto the plate and jump off again!", "mossb%d" % round_()]
	if brake().state.by == level.other(who):
		return ["I lure him, hold on!", "mossl%d" % round_()]
	return []


func fits(at: Vector3) -> bool:
	return Rect2(83.0, -5.4, 14.4, 11.0).has_point(Vector2(at.x, at.z)) and not is_nan(level.walk_height(at.x, at.z)) and Vector2(at.x - spot.x, at.z - spot.z).length() > 3.0


## Which weights belong on the scale: the set that needs the least carrying. In the last round for
## any of his three numbers.
func wanted() -> Array:
	var on: Array = pan().load_ids()
	var held: Array = ["orange", "coral"].map(func(w): return level.players[w].carrying)
	var key := [on, held, state.need, round_()]
	if key == _best_for:
		return _best
	if _best_for.is_empty() or _best_for[0] != on or _best_for[2] != state.need:
		_best_since = level.clock
	_best_for = key
	var least := 99.0
	for goal: int in (CYCLE if round_() == 2 else [int(state.need)]):
		for n in 32:
			var set_ := range(5).filter(func(i): return n & (1 << i)).map(func(i): return "mw%d" % i)
			var sum := 0
			for w: String in set_:
				sum += int((level.parts[w] as Weight).shape.substr(1))
			if sum != goal:
				continue
			var cost := 0.0 if goal == int(state.need) else 0.4
			for i in 5:
				var w := "mw%d" % i
				if (w in set_) != (w in on):
					cost += 0.6 if w in held and w in set_ else 1.0
			if cost < least:
				least = cost
				_best = set_
	return _best


## The next thing to carry for this explorer, or [].
func _load(who: String, lead: bool) -> Array:
	var p: Player = level.players[who]
	var goal := wanted()
	var on: Array = pan().load_ids()
	if p.carrying.begins_with("mw"):
		if p.carrying in goal:
			return ["put", PAN + Vector3(-0.4 if who == "orange" else 0.4, 0, 1.25)]
		return ["put", Vector3(level.parts[p.carrying].home.x, Y, 4.0)]
	var jobs := []
	for i in 5:
		var w := "mw%d" % i
		if (w in goal) != (w in on) and w != level.players[level.other(who)].carrying:
			jobs.append(w)
	if jobs.is_empty():
		return []
	var me := at_(who)
	jobs.sort_custom(func(a, b): return level.parts[a].global_position.distance_to(me) < level.parts[b].global_position.distance_to(me))
	var mate := at_(level.other(who))
	for w: String in jobs: # each takes what is closer to them; what is left over after a while anybody
		var a: Vector3 = level.parts[w].global_position
		if jobs.size() > 1 or a.distance_to(me) < a.distance_to(mate) or level.clock - _best_since > (2.5 if lead else 5.0):
			return ["grab", w]
	return []


func plan(who: String, lead: bool) -> Array:
	var p: Player = level.players[who]
	var mate: Player = level.players[level.other(who)]
	match state.mode:
		"down":
			if who in state.pulls:
				return ["wait"]
			var g := grip_at()
			if Vector2(at_(who).x - g.x, at_(who).z - g.z).length() > 1.7:
				return ["go", g + Vector3(-0.7 if who == "orange" else 0.7, 0, 1.0), 0.4]
			var near := Vector2(at_(mate.who).x - g.x, at_(mate.who).z - g.z).length() < 2.4
			return ["press", "boss_gold"] if near or not state.pulls.is_empty() else ["wait"]
		"hit", "home", "asleep", "still", "enter":
			return ["go", Vector3(88.6 if who == "orange" else 90.4, Y, 4.4), 0.8]
		"drink": # first see how much he weighs now
			if _t < 2.0 and p.carrying == "":
				return ["free"] if p.holding != "" else ["wait"]
	var right: bool = pan().sum() in (CYCLE if round_() == 2 else [int(state.need)]) and p.carrying == ""
	var holder := brake_of()
	if holder == "":
		holder = brake().state.by if brake().state.by != "" else (level.other(who) if lead else who)
	if state.mode in ["warn", "run", "tip", "toss"]:
		return ["hold", "brake"] if holder == who and p.holding == "brake" and state.mode != "toss" else ["go", Vector3(86.4, Y, 4.3), 0.6]
	if not right:
		var job := _load(who, lead)
		if not job.is_empty():
			return job
	if p.carrying != "": # a weight nobody needs
		return ["put", Vector3(at_(who).x, Y, 4.2)]
	if holder == who:
		return ["hold", "brake"]
	var side := Vector3(PLATE.x + 1.2, Y, 0.6)
	if pan().sum() != int(state.need) or brake().state.by != mate.who or state.mode != "wait":
		return ["go", side, 0.5]
	if round_() == 2 and float(state.next) - level.clock < float(WARN[2]) * ease_() + 2.4: # he would drink before he lands
		return ["go", side, 0.5]
	return ["go", PLATE + Vector3(0.6, 0, 0.9), 0.5]


func danger(who: String) -> Array:
	var d := leave(_wet, who, 0.3) if state.mode == "aim" or state.mode == "jet" and _t < 0.2 else []
	if not d.is_empty():
		return d
	if state.mode in ["warn", "run"] and level.players[who].holding == "":
		var at := at_(who)
		if absf(at.z - PLATE.z) < LANE + 0.35 and at.x < spot.x + 1.0 and _t > (0.25 if state.mode == "warn" else 0.0):
			return ["go", Vector3(clampf(at.x, 84.2, 94.0), Y, PLATE.z + LANE + 1.0)]
	if state.mode == "tip" and absf(at_(who).x - PLATE.x) < 3.2 and at_(who).z < 3.4:
		return ["go", Vector3(PLATE.x, Y, 4.3)]
	return []


## He would fall onto whoever stands there: they are gently pushed out.
func tug(who: String) -> Vector3:
	var at := at_(who)
	if state.mode == "tip" and _t > 0.4 and absf(at.x - PLATE.x) < 2.8 and at.z > -0.8 and at.z < 3.5:
		var p: Player = level.players[who]
		return Vector3(0, 0, 7.0) - Vector3(p.move.x, 0, p.move.y) * Player.SPEED
	if state.mode == "tip" and _t > 0.4 and absf(at.x - PLATE.x) < HALF + 0.3 and at.z > PLATE.z - HALF - 0.3 and at.z <= -0.8: # off the plate before it stands up
		return Vector3(0, 0, -7.0)
	if state.mode == "run" and absf(at.z - spot.z) >= LANE - 0.4 and absf(at.z - spot.z) < LANE + 0.45 and at.x > spot.x - 4.2 and at.x < spot.x + 2.6: # beside the red strip his shell must not carry anybody along
		return Vector3(0, 0, 7.0 * signf(at.z - spot.z))
	if state.mode == "home":
		var to := STAND if _t < 2.2 else spot
		return ((at - to) * Vector3(1, 0, 1)).normalized() * 7.0 if Vector2(at.x - to.x, at.z - to.z).length() < 3.2 and at.distance_to(to) > 0.2 else Vector3.ZERO
	if state.mode == "toss" and Vector2(at.x - STAND.x, at.z - STAND.z).length() < 3.4: # and where he lands
		return ((at - STAND) * Vector3(1, 0, 1)).normalized() * 7.0 if at.distance_to(STAND) > 0.2 else Vector3(0, 0, 7.0)
	return Vector3.ZERO


func parking() -> Array:
	return [["go", PLATE + Vector3(0, 0, 0.5)], ["go", PLATE + Vector3(0, 0, 1.7)], ["hold", "brake"], ["go", Vector3(PLATE.x, Y, 4.2)], ["go", PAN + Vector3(0, 0, 1.6)]]


func stands() -> Array: return [PLATE + Vector3(0, 0, 0.5), PAN + Vector3(0, 0, 1.4), Vector3(PADS[0], Y, 4.2), Vector3(PADS[4], Y, 4.2)]


# --- What everybody sees ------------------------------------------------------------------------------

func pose() -> String:
	match state.mode:
		"still", "asleep":
			return "sleep"
		"enter":
			return "sleep" if _t < 0.7 else ("wade" if _t < 1.4 else "walk" if _t < 3.5 else "stand")
		"aim":
			return "gargle"
		"jet":
			return "spit"
		"warn":
			return "windup"
		"run":
			return "run"
		"toss":
			return "lifted" if _t < 1.28 else ("brake" if _t < 1.75 else "stand")
		"tip":
			return "caught" if _t < 0.45 else ("lifted" if _t < 0.85 else "tipped")
		"down", "hit":
			return "tipped"
		"drink":
			return "drink" if _t > 0.7 and _t < 2.3 else "stand"
		"home":
			return "lifted" if _t < 1.25 else ("brake" if _t < 1.8 else ("walk" if _t < 4.6 else "sleep"))
	return "stand"


func changed(old: Dictionary, instant: bool) -> void:
	pan().target = int(state.need)
	if instant:
		_stones_up = 1.0 if crossing() else 0.0
		_open(crossing())
		if state.mode in ["home", "asleep"]:
			give(_golden(), _rest_of_gold(), Vector3.ZERO, true)
		return
	if int(state.need) != int(old.get("need", 0)):
		Sfx.play("gulp", 1.0, 1.0, spot + Vector3(-2, 1, -1))
		Sfx.play("chime", 0.7, -7.0, spot)
		_number.scale = Vector3.ONE * 1.9
		if int(state.need) < int(old.get("need", 0)): # it all comes out again
			Sfx.play("splash", 0.8, -1.0, spot)
			Fx.burst(level, rig.at_bone("Shell", Vector3(0, 1.4, 0)), {"size": 0.22, "amount": 60, "life": 1.3, "speed": 9.0, "spread": 24.0, "gravity": -14.0, "colors": WATER})
	if state.pulls.size() > old.get("pulls", []).size() and state.mode == "down":
		Sfx.play("chain", 1.1, -1.0, rig.gold_at())
		Sfx.play("crown_hit", 0.8, -9.0, rig.gold_at())
		rig.knock("ring", 7.0)
		rig.knock("tilt", 0.8)
	elif state.mode == "down" and state.pulls.is_empty() and not old.get("pulls", []).is_empty():
		Sfx.play("clang", 1.3, -7.0, rig.gold_at())
		rig.knock("ring", -5.0)
	if old.get("mode", "") == state.mode:
		return
	match state.mode:
		"aim":
			Sfx.play("inhale", 0.9, -3.0, spot)
			Sfx.play("moss_gargle", 1.0, -3.0, spot)
		"jet":
			Sfx.play("water_jet", 1.0, -1.0, spot)
			level.shake(0.16)
		"warn":
			Sfx.play("moss_grumble", 1.1, -1.0, spot)
		"run":
			Sfx.play("moss_grumble", 0.8, 1.0, spot)
			Fx.dust(level, spot + Vector3(2.4, 0, 0), 24)
		"tip":
			_land(0.8)
			Sfx.play("lever_on", 0.7, 0.0, PLATE)
			if round_() == 0 and state.fails == 0:
				level.toast.emit("He tips over! Pull the golden weight, both of you")
		"toss":
			_land(0.9 if state.why != "up" else 0.4)
			Sfx.play("plate_boing", {"heavy": 1.25, "light": 0.75}.get(state.why, 1.0), 4.0, PLATE)
			_tilt_v = {"heavy": 13.0, "light": 3.0, "brake": 7.0}.get(state.why, 6.0)
			if state.why != "up":
				Sfx.play("moss_ouch", 1.0, -2.0, spot)
		"hit":
			ring()
			rig._flash = 0.45 # all white he would blind you
			Sfx.play("moss_ouch", 0.9, 0.0, spot)
		"drink":
			if round_() == 1 and state.hits == 1:
				level.toast.emit("He drinks and gets heavier. And now the brake is Coral's")
			elif round_() == 2 and state.hits == 2 and old.get("mode", "") == "toss":
				level.toast.emit("Now he drinks again and again: 10, 11, 12")
		"home":
			Sfx.play("plate_boing", 1.0, -1.0, PLATE)
			_tilt_v = 6.0
			give(_golden(), _rest_of_gold(), Vector3.ZERO)
		"asleep":
			_open(true)


## The unseen wall along the last creek.
func _open(yes: bool) -> void:
	_shore.set_deferred("disabled", yes)
	if level.companion:
		level.companion.remap(Rect2(Creek.SHORE_X - 1.0, 0.0, 7.0, 6.0))


## All his weight comes down on the plate.
func _land(k: float) -> void:
	rig.thump(k)
	StormFx.wave(level, PLATE + Vector3(0, 0.1, 0), 3.4 * k, 0.6, EARTH)
	StormFx.debris(level, PLATE, int(18 * k), 6.0)
	Sfx.play("eagle_slam", 0.9, -2.0, PLATE)
	Sfx.play("timber", 0.8, -3.0, PLATE)
	level.shake(0.4 * k)


func moments() -> void:
	match state.mode:
		"enter":
			if cue(0.1, "stir"):
				Sfx.play("moss_grumble", 0.75, 0.0, spot)
				level.shake(0.12)
			for i in 7:
				if cue(0.6 + i * 0.22, "drip%d" % i): # water pours off his shell
					Fx.burst(level, rig.at_bone("Shell", Vector3(randf_range(-1.4, 1.4), 1.0, randf_range(-1.4, 1.4))), {"size": 0.16, "amount": 16, "life": 0.9, "speed": 3.0, "spread": 80.0, "gravity": -13.0, "colors": WATER})
			if cue(0.75, "up"):
				Sfx.play("splash", 0.7, 0.0, spot)
				Fx.splash(level, BED + Vector3(-1.5, 0.2, 1.0))
				Fx.splash(level, BED + Vector3(1.5, 0.2, 1.0))
				level.shake(0.25)
			if cue(3.6, "call"):
				Sfx.play("moss_roar", 1.0, 0.0, spot)
				rig.knock("nod", -5.0)
				level.shake(0.2)
		"warn":
			for i in 3:
				if cue(0.15 + i * 0.36, "stamp%d" % i):
					rig.knock("dip", 2.6)
					Fx.dust(level, spot + Vector3(-1.6, 0, 1.0 if i % 2 else -1.0), 12)
					Sfx.play("heavy_step", 0.9, -1.0, spot)
					level.shake(0.08)
		"tip":
			for i in 3:
				if cue(0.45 + i * 0.12, "wobble%d" % i):
					Sfx.play("rope_tight", 0.8 + i * 0.1, 0.0, PLATE)
					level.shake(0.08)
			if cue(1.3, "down"):
				rig.thump(0.9)
				Sfx.play("shell_thud", 0.9, 0.0, spot)
				StormFx.wave(level, Vector3(PLATE.x, Y, LIE + 1.0), 4.4, 0.8, EARTH)
				Fx.dust(level, Vector3(PLATE.x, Y, LIE + 2.4), 26)
				level.shake(0.5)
		"toss", "home":
			if cue(1.3, "land"):
				rig.thump(1.0)
				slam(STAND, 0.8)
		"drink":
			for i in 4:
				if cue(0.85 + i * 0.33, "slurp%d" % i):
					Sfx.play("splash_small", 0.8 + i * 0.05, -4.0, POND)
					Fx.ring(level, POND + Vector3(0, 0.12, 0), Color(0.8, 0.95, 1.0), 1.6, 0.4)
					rig.knock("nod", 2.0)
	if state.mode == "home":
		if cue(3.9, "wade"):
			Sfx.play("splash", 0.8, -1.0, BED)
			Fx.splash(level, BED + Vector3(-1.0, 0.2, 1.4))
			Fx.splash(level, BED + Vector3(1.4, 0.2, 1.0))
		if cue(4.8, "yawn"):
			Sfx.play("moss_yawn", 1.0, -1.0, spot)
		if cue(0.15, "stones"):
			Sfx.play("slab", 0.8, 0.0, Vector3(100.5, Y, 2.9))
			Sfx.play("splash_small", 0.8, -3.0, Vector3(100.5, Y, 2.9))


func shows(delta: float) -> void:
	_v_seen = lerpf(_v_seen, Vector2(spot.x - _at_seen.x, spot.z - _at_seen.z).length() / maxf(delta, 0.001), 1.0 - exp(-12.0 * delta))
	_at_seen = spot
	pan()._label.visible = state.mode != "asleep"
	var r := rig as MossbackRig
	var near := at_("orange") if spot.distance_to(at_("orange")) < spot.distance_to(at_("coral")) else at_("coral")
	r.gaze = near + Vector3(0, 1.0, 0) if state.mode in ["wait"] else ((state.to as Vector3) + Vector3(0, 0.8, 0) if state.mode in ["aim", "jet"] else Vector3.INF)
	r.charge = move_toward(r.charge, 1.0 if state.mode in ["warn", "aim"] else 0.0, delta * 2.0)
	# the plate: pressed down, thrown up, or standing on its edge behind him
	var goal := 0.0
	if state.mode == "tip" and _t > 0.7 or state.mode in ["down", "hit"]:
		goal = 1.12
	elif state.mode == "run" and spot.x < PLATE.x + 2.0 or state.mode == "tip":
		goal = -0.05
	_tilt_v += ((goal - _tilt) * 90.0 - _tilt_v * 9.0) * delta
	_tilt = clampf(_tilt + _tilt_v * delta, -0.06, 1.3)
	_plate.rotation.x = _tilt
	var held: bool = brake().state.by != ""
	_bolts.material_override = Vox.glow(Color(0.35, 0.75, 1.0) if held else Color(0.25, 0.30, 0.38), 2.0 if held else 0.2)
	# red: his lane, and the jet of water
	_lane.fill(clampf(_t / (float(WARN[round_()]) * ease_()), 0.0, 1.0) if state.mode == "warn" else (1.0 if state.mode == "run" else -1.0))
	_wet.fill(clampf(_t / (float(AIM[round_()]) * ease_()), 0.0, 1.0) if state.mode == "aim" else (1.0 if state.mode == "jet" and _t < 0.25 else -1.0))
	if _wet.visible:
		var a := Vector3(STAND.x - 2.6, Y, STAND.z)
		var to: Vector3 = state.to
		_wet.put(a, atan2(to.x - a.x, to.z - a.z))
	_stream_.visible = state.mode == "jet" and _t < 0.55
	if _stream_.visible:
		var a := rig.at_bone("Head", Vector3(0, 0.1, 0.9))
		var to: Vector3 = state.to
		var end := a + ((to - a) * Vector3(1, 0, 1)).normalized() * 9.0
		end.y = Y + 0.3
		var u := minf(_t / 0.12, 1.0)
		_stream_.global_position = a
		_stream_.look_at(end + Vector3(0, 0.001, 0))
		_stream_.scale = Vector3(1.0 - _t * 1.2, 1.0 - _t * 1.2, a.distance_to(end) * u)
		if int(_t * 30.0) % 2 == 0:
			Fx.burst(level, a.lerp(end, randf()), {"size": 0.16, "amount": 5, "life": 0.5, "speed": 3.0, "spread": 80.0, "gravity": -10.0, "colors": WATER})
	# his number, and the drops until he drinks again
	_number.visible = fighting() and not state.mode in ["home", "hit"] or state.mode == "still"
	_number.text = str(int(state.need))
	_number.global_position = Vector3(spot.x, maxf(spot.y, Y) + 5.0, spot.z)
	_number.scale = _number.scale.lerp(Vector3.ONE, 1.0 - exp(-4.0 * delta))
	var left: float = clampf((float(state.next) - level.clock) / (GULP * ease_()), 0.0, 1.0) if round_() == 2 and state.mode in ["wait", "aim", "jet", "warn", "run"] else -1.0
	for i in 5:
		_drops[i].visible = left >= 0.0
		_drops[i].global_position = _number.global_position + Vector3((i - 2) * 0.42, 0.85, 0)
		_drops[i].material_override = Vox.glow(Color(0.35, 0.80, 1.0) if 1.0 - left > (i + 0.5) / 5.0 else Color(0.16, 0.30, 0.40), 1.8 if 1.0 - left > (i + 0.5) / 5.0 else 0.2)
	for i in 2:
		var who: String = ["orange", "coral"][i]
		_marks[i].visible = state.mode == "down"
		_marks[i].global_position = rig.gold_at() + Vector3(-0.45 + 0.9 * i, 0.95, 0.2)
		_marks[i].rotation.y = _t * 2.0
		_marks[i].material_override = Vox.glow(Props.who_color(who), 2.2) if who in state.pulls else Vox.glow(Props.who_color(who).darkened(0.55), 0.25)
	# the way over the creek
	_stones_up = move_toward(_stones_up, 1.0 if state.mode == "asleep" or state.mode == "home" and _t > 0.1 else 0.0, delta * 0.8)
	for i in _stones.size():
		_stones[i].position.y = Y - 0.02 - 1.5 * (1.0 - smoothstep(0.0, 1.0, clampf(_stones_up * 1.8 - i * 0.2, 0.0, 1.0)))
		_stones[i].visible = _stones_up > 0.01


# --- Building ------------------------------------------------------------------------------------

func _build() -> void:
	_to_yaw = WEST
	rig.on_step = func(_n: int, p: Vector3, k: float):
		var wet := p.x > Creek.SHORE_X
		Sfx.play("splash_small" if wet else "heavy_step", randf_range(0.8, 0.95), -7.0 + k * 4.0, p)
		if wet:
			Fx.ring(level, p + Vector3(0, 0.1, 0), Color(0.8, 0.95, 1.0), 1.4, 0.4)
		else:
			Fx.dust(level, p, int(4 + k * 6))
		if k > 0.7:
			level.shake(0.06)
	var gold := Color(1.0, 0.78, 0.26)
	# the plate, with its hinge on the side toward you
	_plate = Node3D.new()
	_plate.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_plate.position = PLATE + Vector3(0, 0.02, HALF)
	var b := []
	for i in 6:
		b.append([Vector3((i - 2.5) * 0.63, 0.06, -HALF), Vector3(0.60, 0.14, HALF * 2.0), WOOD.lightened(0.08) if i % 2 else WOOD])
	for z: float in [-0.35, -HALF * 2.0 + 0.35]:
		b.append([Vector3(0, 0.12, z), Vector3(HALF * 2.0, 0.10, 0.26), gold.darkened(0.15)])
	for q: Array in [[-0.42, -1.55, 0.26, 0.46], [0.42, -1.95, 0.26, 0.46], [-0.42, -2.25, 0.34, 0.22], [0.42, -2.65, 0.34, 0.22]]: # two footprints: stand here
		b.append([Vector3(q[0], 0.15, q[1]), Vector3(q[2], 0.03, q[3]), Color(1.0, 0.95, 0.82)])
	_plate.add_child(Vox.node(b, 0.02))
	var under := []
	for i in 5:
		under.append([Vector3((i - 2) * 0.75, -0.10, -HALF), Vector3(0.24, 0.16, HALF * 1.9), WOOD.darkened(0.35)])
	_plate.add_child(Vox.node(under, 0.02))
	add_child(_plate)
	var c := [[Vector3(PLATE.x, 1.02, PLATE.z), Vector3(HALF * 2.0 - 0.1, 0.04, HALF * 2.0 - 0.1), Color(0.22, 0.17, 0.14)]] # the hole below it
	for x: float in [-1.0, 1.0]:
		c.append([Vector3(PLATE.x + x * (HALF + 0.18), 1.16, PLATE.z + HALF), Vector3(0.30, 0.34, 0.44), Props.GREY_D])
	var way := [Vector3(PLATE.x + 1.2, 1.03, PLATE.z + HALF + 0.3), Vector3(PLATE.x + 1.2, 1.03, 1.55), Vector3(PAN.x, 1.03, 1.55)] # a chain in the floor from the scale to the plate
	for i in 2:
		var long: float = way[i].distance_to(way[i + 1])
		var along: Vector3 = (way[i + 1] - way[i]) / long
		for k in int(long / 0.42):
			var at: Vector3 = way[i] + along * (k + 0.5) * 0.42
			c.append([at, Vector3(0.30, 0.05, 0.16) if (k % 2 == 0) == (absf(along.x) > 0.5) else Vector3(0.16, 0.05, 0.30), Props.GREY_D.lightened(0.12 * (k % 2))])
	add_child(Vox.node(c, 0.01))
	var bolts := []
	for x: float in [-1.0, 1.0]:
		bolts.append([Vector3(PLATE.x + x * (HALF + 0.18), 1.36, PLATE.z + HALF), Vector3(0.22, 0.10, 0.30), Color.WHITE])
	bolts.append([Vector3(BRAKE.x, 1.05, BRAKE.z - 0.95), Vector3(0.9, 0.06, 0.10), Color.WHITE])
	_bolts = Vox.node(bolts, 0.02)
	add_child(_bolts)
	# his pond
	var p := [[Vector3(0, 0.03, 0), Vector3(2.3, 0.05, 1.5), Color(0.30, 0.66, 0.90)], [Vector3(0.3, 0.06, -0.2), Vector3(0.7, 0.01, 0.10), Color(0.8, 0.95, 1.0)]]
	for k in 16:
		var a := TAU * k / 16.0
		p.append([Vector3(cos(a) * 1.25, 0.08, sin(a) * 0.85), Vector3(0.42, 0.22 + 0.08 * (k % 3), 0.34), Props.GREY.darkened(0.06 * (k % 4))])
	for q: Array in [[-0.6, 0.3, 0.42], [0.7, -0.35, 0.34]]:
		p.append([Vector3(q[0], 0.07, q[1]), Vector3(q[2], 0.04, q[2]), Color(0.36, 0.66, 0.30)])
	_pond = Vox.node(p, 0.03)
	_pond.position = POND
	add_child(_pond)
	_lane = red(Warn.lane(LANE, STAND.x - 2.2 - LANE_END))
	_lane.put(Vector3(STAND.x - 2.2, Y, PLATE.z), WEST)
	_wet = red(Warn.lane(0.75, 11.0))
	_stream_ = Node3D.new()
	var w := Vox.node([[Vector3(0, 0, -0.5), Vector3(0.62, 0.62, 1.0), Color(0.55, 0.86, 1.0)], [Vector3(0, 0, -0.5), Vector3(0.34, 0.80, 0.98), Color(0.88, 0.97, 1.0)], [Vector3(0, 0, -0.5), Vector3(0.80, 0.34, 0.98), Color(0.75, 0.93, 1.0)]], 0.0)
	_stream_.add_child(w)
	loose(_stream_)
	_number = Glyphs.label("5", 1.5, Color(1.0, 0.95, 0.78))
	_number.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_number)
	for i in 5:
		var n := Vox.node([[Vector3.ZERO, Vector3(0.26, 0.26, 0.12), Color.WHITE], [Vector3(0, 0.18, 0), Vector3(0.14, 0.14, 0.12), Color.WHITE]], 0.0)
		loose(n)
		_drops.append(n)
	for i in 2:
		var n := Vox.node([[Vector3.ZERO, Vector3(0.34, 0.34, 0.34), Color.WHITE]], 0.03)
		loose(n)
		_marks.append(n)
	# five stones in the last creek
	var s := StaticBody3D.new()
	s.collision_layer = Level.UNSEEN
	_shore = CollisionShape3D.new()
	var wall := BoxShape3D.new()
	wall.size = Vector3(0.3, 9.0, 14.0)
	_shore.shape = wall
	_shore.position = Vector3(Creek.SHORE_X - 0.05, 5.0, 0)
	s.add_child(_shore)
	add_child(s)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in 5:
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.collision_layer = Level.THIN
		body.collision_mask = 0
		body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var q := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.02, 1.2, Creek.STONES.size.y)
		q.shape = box
		q.position.y = -0.6
		body.add_child(q)
		var col := gold if i == 2 else Props.GREY.lightened(0.06 * (i % 2))
		body.add_child(Vox.node([[Vector3(0, -0.45, 0), Vector3(0.94, 0.90, Creek.STONES.size.y - 0.1), col.darkened(0.12)], [Vector3(0, -0.06, 0), Vector3(0.98, 0.14, Creek.STONES.size.y), col], [Vector3(r.randf_range(-0.2, 0.2), 0.02, r.randf_range(-0.7, 0.7)), Vector3(0.4, 0.05, 0.4), Props.LEAF if i != 2 else gold.lightened(0.3)]], 0.05))
		if i == 2: # behind it a foot for the golden weight, which nobody can walk through
			body.add_child(Vox.node([[Vector3(0, -0.45, -1.65), Vector3(0.94, 0.90, 0.88), col.darkened(0.12)], [Vector3(0, -0.06, -1.65), Vector3(0.98, 0.14, 0.92), col]], 0.05))
			var f := CollisionShape3D.new()
			var fb := BoxShape3D.new()
			fb.size = Vector3(1.0, 1.95, 0.92)
			f.shape = fb
			f.position = Vector3(0, -0.225, -1.66)
			body.add_child(f)
		body.position = Vector3(Creek.STONES.position.x + 0.5 + i, -0.6, Creek.STONES.get_center().y)
		add_child(body)
		_stones.append(body)


## The golden weight becomes the ornament behind the middle stone.
func _rest_of_gold() -> Vector3: return Vector3(100.5, 1.32, 1.25)


static func _golden() -> Array:
	var g := Color(1.0, 0.78, 0.24)
	return [[Vector3(0, -0.10, 0), Vector3(0.74, 0.40, 0.74), g], [Vector3(0, 0.14, 0), Vector3(0.52, 0.12, 0.52), g.lightened(0.15)], [Vector3(0, 0.40, 0), Vector3(0.44, 0.12, 0.14), g.darkened(0.08)], [Vector3(-0.20, 0.28, 0), Vector3(0.12, 0.26, 0.14), g.darkened(0.08)], [Vector3(0.20, 0.28, 0), Vector3(0.12, 0.26, 0.14), g.darkened(0.08)]]
