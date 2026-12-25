class_name Ursa
extends Boss
## The boss of the Star Observatory, a constellation in the shape of a bear. She sleeps in a den in
## the hill until the star grid is solved; then she leaps to its place, and eight stars light up in
## the floor round her. You catch her by drawing the picture between those stars, but it takes two
## lines (see TwoLines): each explorer draws a line of its own by walking from star to star.
## She does not like that: again and again one of the lines turns red, and she gallops along it.
## When every link is drawn the stars hold her fast, and each explorer touches the moon on her
## forehead: it is the last star of both lines. In the end the moon goes back into the sky.

const MID := Vector3(72, 1, -0.8) ## her place in the middle of the stars
const DEN := Vector3(72, 3.1, -11.2)
const SIZE := 1.25
const STEP_ON := 0.95 ## the whole plate of a star counts
const DRAW := ["live", "hunt", "back"] ## modes in which the lines can be drawn
const FIRST := [4.5, 3.5, 3.0] ## seconds from the first link until she comes
const EVERY := [5.5, 4.5, 3.5] ## seconds of rest between her runs
const RISE := 0.75 ## so long she stands on her hind legs before the line turns red
const WARNING := [1.6, 1.4, 1.25] ## so long the line is red before she runs
const SPEED := [8.0, 8.6, 9.2]
const TOUCH := [8.0, 7.0, 7.0] ## seconds in which both have to touch the moon
const HALF := 1.45 ## half the width of the red line, as broad as she is
const STOP := 2.2 ## so far before the last star her middle stops; her nose is over the star then
const AHEAD := 3.2 ## so many metres ahead she looks and turns to
const EDGE := [Vector2(0, 2.95), Vector2(0.8, 2.4), Vector2(-0.8, 2.4), Vector2(1.24, 1.6), Vector2(-1.24, 1.6), Vector2(0.9, -1.95), Vector2(-0.9, -1.95)] ## nose, cheeks, shoulders and rump: to the side, ahead
const BRAKE := 0.65 ## seconds she stands there, snow flying
const HOP := 0.95 ## seconds of the leap back to her place
const WAKE := 0.6 ## the entrance: eyes open, up, roar, leap, landing, and shaking off the snow
const ROAR := 1.15
const JUMP := 2.15
const LAND := 3.0
const READY := 4.1
const COLS := StarPicture.BAND ## the lines of Orange and Coral

var pics: Array = [] ## the picture of every round as [left wing, right wing]
var easier: Array = [] ## the same with a shorter wing, after three failed tries
var rules := TwoLines.new()
var now := [-1, -1, 0, 0] ## the drawing as TwoLines sees it
var _open := [0, 0, 0, 0, 0, 0, 0, 0] ## how many links are open at each star, and how many it has at all
var _links := [0, 0, 0, 0, 0, 0, 0, 0]

var _way: PackedVector2Array ## points of the curve she runs along, seen from her place,
var _far: PackedFloat32Array ## how many metres it is up to each of them
var _when: PackedFloat32Array ## and after how many seconds she gets there
var _pass: Array = [] ## how many metres it is up to each star of that line
var _from := Vector3.ZERO ## host: where a leap begins
var _from_yaw := 0.0
var _on := {"orange": -1, "coral": -1} ## host: the star under their feet
var _stay := {"orange": 0.0, "coral": 0.0}
var _took := {"orange": true, "coral": true} ## host: this step onto a star has already counted


static func first(pic: Array) -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "hero": "", "pic": pic, "lines": [[], []], "prey": "", "last": "", "way": [], "due": -1.0, "got": "", "why": "", "no": ["", -1, 0]}


## Drawn when the level is built: wings of one link, of two and of three.
static func draw_pictures(r: RandomNumberGenerator) -> Array:
	var out := []
	for k in 3:
		var w: Array = TwoLines.WINGS[k]
		out.append([w[r.randi_range(0, w.size() - 1)], w[r.randi_range(0, w.size() - 1)]])
	return out


func _init() -> void:
	super()
	title = "Ursa"


func _make() -> BossRig:
	var r := UrsaRig.new()
	r.size = SIZE
	return r


func bear() -> UrsaRig: return rig as UrsaRig


func _build_bulk() -> void:
	var b := BoxShape3D.new()
	b.size = Vector3(2.45, 3.0, 3.6) * SIZE
	_bump(b, Vector3(0, 1.5, -0.2) * SIZE)
	_bump_bone("Neck", 0.80)
	_bump_bone("Head", 0.80, Vector3(0, 0.05, 0.50))
	_bump_bone("Head", 0.42, Vector3(0, -0.36, 1.02))
	for f: String in ["FootFL", "FootFR", "FootBL", "FootBR"]:
		_bump_bone(f, 0.42, Vector3(0, -0.28, 0.12))


func star(v: int) -> Vector3: return MID + Vector3(TwoLines.AT[v].x, 0, TwoLines.AT[v].y)
func line(who: String) -> Array: return state.lines[TwoLines.side(who)]
func heart() -> Vector3: return spot + Vector3(0, 2.2, 0)
func helpless() -> bool: return state.mode == "sit"
func drowsy() -> bool: return state.mode == "home" and _t > 3.3
## Stars of this picture.
func used(v: int) -> bool: return _links[v] > 0
func away() -> bool: return Vector2(spot.x - MID.x, spot.z - MID.z).length() > 0.6 or spot.y > MID.y + 0.3


func _physics_process(delta: float) -> void:
	super(delta)
	_wind(delta)


## Before she comes down in the middle, a wind from there carries everybody out of her way.
func _wind(delta: float) -> void:
	var blows: bool = state.mode == "enter" and _t > 0.2 and _t < LAND or state.mode in ["back", "laugh", "caught"] and away()
	if not blows:
		return
	for p: Player in level.players.values():
		var d := Vector2(p.global_position.x - MID.x, p.global_position.z - MID.z)
		if p.local and d.length() < 4.0:
			var out := d.normalized() if d.length() > 0.1 else Vector2(-0.6, 0.8)
			p.move_and_collide(Vector3(out.x, 0, out.y) * 6.5 * delta)


# --- Host: the rules -----------------------------------------------------------------------------

func steps(delta: float) -> void:
	_rules_now(delta)
	_v = (spot - _was) / delta if delta > 0.0 and spot.distance_to(_was) < 1.0 else Vector3.ZERO


func _rules_now(delta: float) -> void:
	_feel(delta)
	match state.mode:
		"enter":
			_arrive()
		"show":
			_watch(delta)
			if _time > show_time():
				_enter("live", {"due": -1.0})
		"live":
			_watch(delta)
			if state.due > 0.0 and level.clock > float(state.due):
				_hunt()
		"hunt":
			_run(delta)
		"back":
			_leap_home(0.0, HOP)
			if _time > HOP + 0.15:
				_enter("live", {"prey": "", "way": [], "due": level.clock + EVERY[round_()] * ease_()})
		"laugh":
			_leap_home(0.1, 0.9)
			if _time > 3.2:
				_show()
		"caught": # the stars drag her back to her place
			_leap_home(0.25, 0.85, 0.7)
			if _time > 2.3:
				_enter("sit", {"got": ""})
		"sit":
			spot = MID
			_to_yaw = lerp_angle(_to_yaw, 0.0, 1.0 - exp(-6.0 * delta))
			if _time > TOUCH[round_()] * ease_():
				_enter("free", {"fails": int(state.fails) + 1, "why": "late"})
		"free":
			if _time > 1.9:
				_show()
		"hit":
			if _time > (1.5 if state.hp <= 0 else 2.0):
				if state.hp <= 0:
					_enter("home")
				else:
					_show()
		"home":
			_to_yaw = -1.25 - TAU * (1.0 - smoothstep(1.7, 3.3, _time)) if _time > 1.7 else _to_yaw
			if _time > 6.0:
				_enter("asleep")


func show_time() -> float: return 0.9 + 0.12 * rules.cfg.links.size()


## The picture of this round, or an easier one after every third failed try.
func _show() -> void:
	var k := round_()
	var pic: Array = pics[k]
	if int(state.fails) >= 3 and k > 0:
		pic = easier[k]
	_enter("show", {"pic": pic, "lines": [[], []], "prey": "", "way": [], "due": -1.0, "got": "", "why": ""})


func _arrive() -> void:
	spot = DEN
	_to_yaw = lerpf(-1.25, 0.0, smoothstep(WAKE, ROAR, _time))
	if _time > JUMP:
		var u := clampf((_time - JUMP) / (LAND - JUMP), 0.0, 1.0)
		spot = DEN.lerp(MID, u) + Vector3(0, 4.0 * 2.6 * u * (1.0 - u), 0)
	if _time > READY:
		_show()


## In the middle of the stars she turns to the one she will chase next.
func _watch(delta: float) -> void:
	spot = MID
	var p: Player = level.players[level.other(state.last) if state.last != "" else "orange"]
	var to := clampf(atan2(p.global_position.x - MID.x, p.global_position.z - MID.z + 4.0), -0.55, 0.55)
	if absf(angle_difference(_to_yaw, to)) > (0.03 if absf(_to_yaw) > 0.6 else 0.25) or _turning:
		_turning = absf(angle_difference(_to_yaw, to)) > 0.04
		_to_yaw += clampf(angle_difference(_to_yaw, to), -2.2 * delta, 2.2 * delta)


var _turning := false


## Which star is under whose feet? Only stepping onto it counts, not just standing there when a new
## picture comes up. The first star has to be meant: there you stay for a moment.
func _feel(delta: float) -> void:
	for w: String in _on:
		var p: Player = level.players[w]
		var v := -1
		if not p.down and p.hurt_left < 0.9 and p.grounded():
			v = star_at(p.global_position)
		if v != _on[w]:
			_on[w] = v
			_stay[w] = 0.0
			_took[w] = v < 0
		if v < 0:
			continue
		if not state.mode in DRAW or _took[w]: # whoever waits on a star already begins there as soon as it goes on
			continue
		_stay[w] += delta
		var mine: Array = line(w)
		var next: bool = not mine.is_empty() and rules.link(now[2], mine[-1], v) >= 0
		if _stay[w] > (0.08 if next else 0.6): # merely running across a star begins nothing
			_took[w] = true
			_step(w, v)


func star_at(at: Vector3) -> int:
	for v in TwoLines.N:
		if used(v) and maxf(absf(at.x - star(v).x), absf(at.z - star(v).z)) < STEP_ON and absf(at.y - MID.y) < 0.6:
			return v
	return -1


## An explorer has come to a star: its line begins there, or goes on to it.
func _step(w: String, v: int) -> void:
	var k := TwoLines.side(w)
	var mine: Array = state.lines[k]
	if not mine.is_empty() and mine[-1] == v:
		return
	var n := rules.step(now, k * TwoLines.N + v)
	if n.is_empty():
		level.set_state(id, {"no": [w, v, state.no[2] + 1]})
		return
	var all: Array = state.lines.duplicate(true)
	if n[2] != now[2]:
		all[k].append(v)
	else:
		all[k] = [v]
	var more := {"lines": all}
	if rules.won(n):
		more.merge({"prey": "", "way": [], "due": -1.0, "hero": w})
		_begin_leap()
		_enter("caught", more)
	elif rules.stuck(n):
		more.merge({"prey": "", "way": [], "due": -1.0, "fails": int(state.fails) + 1, "why": "left"})
		_begin_leap()
		_enter("laugh", more)
	else:
		if float(state.due) < 0.0 and n[2] != 0 and state.mode == "live":
			more.due = level.clock + FIRST[round_()] * ease_()
		level.set_state(id, more)


## One of the lines turns red, by turns that of Orange and that of Coral.
func _hunt() -> void:
	var can := ["orange", "coral"].filter(func(w): return line(w).size() > 1)
	if can.is_empty():
		return
	var w: String = can[0] if can.size() == 1 or can[0] != state.last else can[1]
	_enter("hunt", {"prey": w, "last": w, "way": line(w).duplicate()})


## The curve from her place through the stars of a line. It cuts the corners a little, like everything
## that runs, and she slows down for sharp ones. Both phones work out the same times.
func _lay_way(stars: Array) -> void:
	var fast: float = SPEED[round_()]
	var p := [Vector2.ZERO]
	for v: int in stars:
		p.append(TwoLines.AT[v])
	p[-1] = p[-1] + (p[-2] - p[-1]).normalized() * STOP
	_way = PackedVector2Array([Vector2.ZERO])
	_far = PackedFloat32Array([0.0])
	_pass = []
	var most := [1.5] # how fast she may be at each point
	for i in range(1, p.size()):
		var a: Vector2 = p[i - 1] - p[i]
		if i == p.size() - 1:
			_reach(p[i], fast, most)
			most[-1] = 0.0
			_pass.append(_far[-1] + STOP)
			break
		var b: Vector2 = p[i + 1] - p[i]
		var d := minf(2.6, minf(a.length(), b.length()) * 0.44)
		var bend := smoothstep(0.5, 2.2, PI - absf(a.angle_to(b)))
		var slow := fast * (1.0 - 0.55 * bend)
		var u: Vector2 = p[i] + a.normalized() * d
		var w: Vector2 = p[i] + b.normalized() * d
		_reach(u, fast, most)
		for k in range(1, 7):
			var t := k / 6.0
			_reach(u.lerp(p[i], t).lerp((p[i] as Vector2).lerp(w, t), t), slow, most)
			if k == 3:
				_pass.append(_far[-1])
	for i in range(1, most.size()):
		most[i] = minf(most[i], sqrt(most[i - 1] * most[i - 1] + 48.0 * (_far[i] - _far[i - 1])))
	for i in range(most.size() - 2, -1, -1):
		most[i] = minf(most[i], sqrt(most[i + 1] * most[i + 1] + 56.0 * (_far[i + 1] - _far[i])))
	_when = PackedFloat32Array([0.0])
	for i in range(1, most.size()):
		_when.append(_when[-1] + (_far[i] - _far[i - 1]) / maxf((most[i] + most[i - 1]) * 0.5, 0.4))


func _reach(to: Vector2, fast: float, most: Array) -> void:
	var from := _way[-1]
	var n := maxi(ceili(from.distance_to(to) / 0.25), 1)
	for k in range(1, n + 1):
		_way.append(from.lerp(to, float(k) / n))
		_far.append(_far[-1] + from.distance_to(to) / n)
		most.append(fast)


## When she starts to run and how long that takes; where she is by then; and what is so many metres on.
func start() -> float: return RISE + WARNING[round_()] * ease_()
func run_time() -> float: return _when[-1] if not _when.is_empty() else 1.0
func _metres(t: float) -> float: return _between(_when, _far, t)


static func _between(x: PackedFloat32Array, y: PackedFloat32Array, at: float) -> float:
	var i := clampi(x.bsearch(at), 1, x.size() - 1)
	return lerpf(y[i - 1], y[i], clampf((at - x[i - 1]) / maxf(x[i] - x[i - 1], 0.0001), 0.0, 1.0))


func _way_at(d: float) -> Vector2:
	var i := clampi(_far.bsearch(d), 1, _far.size() - 1)
	return _way[i - 1].lerp(_way[i], clampf((d - _far[i - 1]) / maxf(_far[i] - _far[i - 1], 0.0001), 0.0, 1.0))


func _run(delta: float) -> void:
	if _time < start():
		var dir := _way_at(1.0)
		var u := smoothstep(RISE - 0.30, RISE + 0.05, _time)
		spot = MID + Vector3(0, sin(PI * u) * 0.75 if u < 1.0 else 0.0, 0) # she turns in a hop
		_to_yaw = _from_yaw + angle_difference(_from_yaw, atan2(dir.x, dir.y)) * u
		return
	var t := _time - start()
	_gallop(t, delta)
	if t < run_time() + 0.1:
		for w: String in level.players:
			if touches(level.players[w]) and in_red(place_of(w)):
				level.hurt(w, spot)
	if t > run_time() + BRAKE:
		_begin_leap()
		_enter("back")


## One step on the way. She turns to what is a few metres ahead of her, and no part of her leaves the room.
func _gallop(t: float, delta: float) -> void:
	var d := _metres(t)
	var at := _way_at(d)
	var to := _way_at(d + AHEAD) - at
	if to.length() < 1.0:
		to = _way[-1] - _way_at(_far[-1] - 1.5)
	var turn := angle_difference(_to_yaw, atan2(to.x, to.y))
	_to_yaw = wrapf(_to_yaw + clampf(turn * 12.0, -7.0, 7.0) * delta, -PI, PI)
	spot = MID + Vector3(at.x, 0, at.y)
	var a: Rect2 = (level.parts.pack_boss as Pack).area
	var over := Vector2.ZERO # so far she would be in a wall; on the right the handles of the gate begin earlier
	for q: Vector2 in EDGE:
		var e := Vector2(spot.x, spot.z) + (q * SIZE).rotated(-_to_yaw)
		over.x = maxf(over.x, a.position.x + 0.3 - e.x) if e.x < a.get_center().x else minf(over.x, a.end.x - 3.6 - e.x)
		over.y = maxf(over.y, a.position.y + 0.2 - e.y) if e.y < a.get_center().y else minf(over.y, a.end.y - 0.2 - e.y)
	spot += Vector3(over.x, 0, over.y)


## Does her body touch this explorer? A friend's explorer arrives a little late.
func touches(p: Player) -> bool:
	var at := p.global_position if p.local else p.global_position + p.velocity * 0.12
	var a := bear().nose(spot, _to_yaw)
	var b := bear().rump(spot, _to_yaw)
	return Vector2(at.x, at.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), Vector2(a.x, a.z), Vector2(b.x, b.z))) < 1.24 * SIZE + 0.15 and at.y < spot.y + 2.5


## On the red line, whether she has been there already or not.
func in_red(at: Vector3) -> bool:
	var q := Vector2(at.x - MID.x, at.z - MID.z)
	var best := 1e6
	var from := Vector2.ZERO
	for v: int in state.way:
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, from, TwoLines.AT[v])))
		from = TwoLines.AT[v]
	return best < HALF - 0.2 # whoever stands beside the red is safe


func _begin_leap() -> void:
	_from = spot
	_from_yaw = _to_yaw


## Through the air back to her place, turning on the way. Nothing happens if she is there.
func _leap_home(t0: float, t1: float, high := 2.4) -> void:
	var u := clampf((_time - t0) / (t1 - t0), 0.0, 1.0)
	var far := minf(_from.distance_to(MID) / 6.0, 1.0)
	spot = _from.lerp(MID, u) + Vector3(0, 4.0 * high * far * u * (1.0 - u), 0)
	_to_yaw = _from_yaw + angle_difference(_from_yaw, 0.0) * smoothstep(0.0, 1.0, u)


func grip_word(who: String, _id: String) -> String: return "TOUCH" if state.mode == "sit" and _t > 0.3 and state.got != who else ""


func gripped(who: String, _id: String) -> void:
	if state.mode != "sit" or state.got == who:
		return
	if state.got == "":
		level.set_state(id, {"got": who})
	else:
		score("hit", {"hero": who})


func grip_at() -> Vector3: return Vector3(rig.gold_at().x, MID.y, rig.gold_at().z + 0.75)


# --- For the explorers ---------------------------------------------------------------------------

## Everything from above. When she wakes it looks up to her den, and in the end up into the sky.
func view(_p: Player, x: Vector3) -> Array:
	var dx := 0.35 + clampf((x.x - MID.x) * 0.14, -0.8, 0.8) # the stars stay between the stick and the buttons
	var a := [Vector3(MID.x + dx, 13.6, 13.0), Vector3(MID.x + dx, 1.2, 0.25)]
	if state.mode == "enter":
		var k := smoothstep(0.15, 0.75, _t) * (1.0 - smoothstep(JUMP - 0.1, LAND + 0.2, _t))
		return _mix(a, [Vector3(72.6, 8.4, 6.4), Vector3(72, 6.6, -9.0)], k)
	if state.mode in ["home", "asleep"]:
		return _mix(a, night_view(x), smoothstep(1.2, 3.4, _t) if state.mode == "home" else 1.0)
	return a


## The camera of the end: the bear asleep, and the moon over her den.
static func night_view(x: Vector3) -> Array:
	var dx := clampf((x.x - MID.x) * 0.55, -3.0, 5.5)
	return [Vector3(70.8 + dx, 6.4, 17.4), Vector3(70.4 + dx, 7.5, -4.0)]


static func _mix(a: Array, b: Array, k: float) -> Array:
	return [(a[0] as Vector3).lerp(b[0], k), (a[1] as Vector3).lerp(b[1], k)]


func task(who: String) -> String:
	var mine := line(who)
	var left: int = rules.cfg.links.size() - _ones(now[2])
	match state.mode:
		"show":
			return "Look: which stars have odd points?"
		"live", "back":
			if mine.is_empty() or mine.size() == 1 and marked() and not _good.is_empty() and not mine[0] in _good and who == level.active:
				return "Stand on a golden star to begin" if marked() and not _good.is_empty() else "Stand on a star to begin your line"
			if mine.size() == 1 and rules.open(now[2], mine[0]) == 0:
				return "Begin on another star"
			if rules.ended(now, who):
				return "Your line ends here. %s left" % _count(left)
			return "Draw on: walk to the next star"
		"hunt":
			return "Off the red line!" if state.prey == who else "She hunts %s. Off the red line!" % state.prey.capitalize()
		"laugh":
			return "Stuck: %s left. Once more!" % _count(left)
		"caught":
			return "Caught between the stars!"
		"sit":
			return "Now your friend. Quick!" if state.got == who else "Touch the golden moon!"
		"free":
			return "Too slow, she shook it off"
		"hit", "home":
			return "The moon rings!" if state.mode == "hit" else "The moon goes home"
	return "The star bear wakes up"


static func _count(n: int) -> String: return "1 link" if n == 1 else "%d links" % n


static func _ones(n: int) -> int:
	var k := 0
	for i in 16:
		k += n >> i & 1
	return k


func hint(_who: String) -> String:
	return "Count the points at the stars. Four stars have an odd number. Every line begins at one of them and ends at another one. Agree on two different ones, and tell each other which links you take."


## In the first round, and later after two failed tries, good beginnings shine golden.
func marked() -> bool: return state.hp == 3 or int(state.fails) >= 2


func stands() -> Array: return range(TwoLines.N).map(func(v): return star(v)) + [Vector3(70.6, 1, 4.0), Vector3(73.4, 1, 4.0)]
## Where somebody could stand without thinking: on a star further out or close to her, or in front of
## her. That it is the same for every star of every picture is proven in tools/boss_rules.
func parking() -> Array: return [0, 1, 4, 5].map(func(v): return ["go", star(v)]) + [["go", Vector3(72, 1, 4.6)]]


var _near := {} ## who -> when it came close to the star it wants to begin at
## How the picture can be finished from here: "pic" and "lines" it belongs to, "go": the stars Orange
## and Coral go to from now on. As long as both keep to it, it stays as it is.
var _mind := {}
var _other_way := {} ## the same for the case that the friend walks somewhere else


func plan(who: String, lead_: bool) -> Array:
	var side := -1.0 if who == "orange" else 1.0
	match state.mode:
		"caught":
			return _walk_to(who, Vector3(MID.x + side * 1.3, 1, 4.4), 0.5)
		"sit":
			if state.got == who:
				return ["wait"]
			var at: Vector3 = level.players[who].global_position
			return ["press", "boss_gold"] if at.distance_to(grip_at()) < 2.4 else _walk_to(who, Vector3(MID.x + side * 1.3, 1, 4.2), 0.5)
		"show", "live", "hunt", "back":
			return _draw_on(who, lead_)
	return ["wait"]


func _draw_on(who: String, lead_: bool) -> Array:
	var k := TwoLines.side(who)
	var mate := level.other(who)
	var mine := line(who)
	var his := line(mate)
	var go: Array = _think(who if lead_ else mate)
	if go.is_empty(): # it can't work out any more, so it plays on until that shows: first every link it can draw
		for v in TwoLines.N:
			var n := rules.step(now, k * TwoLines.N + v)
			if not n.is_empty() and n[2] != now[2]:
				return _go_to(who, v)
		if mine.size() < 2: # then a beginning where something is left
			for v in TwoLines.N:
				if rules.open(now[2], v) % 2 and (mine.is_empty() or mine[0] != v):
					return _go_to(who, v)
		return ["wait"]
	if go[k].is_empty():
		return ["wait"]
	if mine.is_empty() and (state.mode == "show" or his.is_empty() and not lead_): # it waits beside its star until you begin
		var at := star(go[k][0])
		return _walk_to(who, at + (MID - at).normalized() * 1.9, 0.5)
	if not lead_ and not mine.is_empty():
		if mine.size() > his.size() and not rules.ended(now, mate): # never far ahead of you
			return ["wait"]
		var v := _heading(mate)
		if v >= 0 and go[1 - k].slice(0, 1) != [v]: # you walk another way than it thought, so it gives way
			if _other_way.get("lines") != state.lines or _other_way.get("to") != v:
				var l: Array = state.lines.duplicate(true)
				l[1 - k].append(v)
				_other_way = {"lines": state.lines.duplicate(true), "to": v, "go": _work_out(l, mate)}
			if not _other_way.go.is_empty():
				go = _other_way.go
				if go[k].is_empty():
					return ["wait"]
	return _go_to(who, go[k][0])


func _think(leader: String) -> Array:
	if _mind.get("pic") == state.pic:
		if _mind.lines == state.lines:
			return _mind.go
		var q := as_seen(_mind.lines)
		for k in 2: # as long as it could work out from there, the old plan goes on
			if not _mind.go.is_empty() and not _mind.go[k].is_empty() and rules.doable(q[2], q[0], q[1]):
				var l: Array = _mind.lines.duplicate(true)
				l[k].append(_mind.go[k][0])
				if l == state.lines:
					_mind.lines = l
					_mind.go[k] = _mind.go[k].slice(1)
					return _mind.go
	_mind = {"pic": state.pic, "lines": state.lines.duplicate(true), "go": _work_out(state.lines, leader)}
	return _mind.go


## Who draws what, shared as evenly as possible. Whoever has not begun gets a star to begin at: the
## leader the closest good one, the other one that makes it even.
func _work_out(lines: Array, leader: String) -> Array:
	var s := as_seen(lines)
	var new := [lines[0].is_empty(), lines[1].is_empty()]
	if not new[0] and not new[1] and not rules.doable(s[2], s[0], s[1]): # whoever has drawn nothing yet begins anew
		for k in 2:
			if lines[k].size() == 1:
				new[k] = true
	for k in 2:
		if new[k]:
			s[k] = -1
	if new[0] and new[1]:
		var k := TwoLines.side(leader)
		s[k] = _closest_star(rules.beginnings(s, leader), leader)
	var ahead := maxi(lines[0].size() - 1, 0) - maxi(lines[1].size() - 1, 0)
	var out := []
	if s[0] >= 0 and s[1] >= 0:
		out = rules.share(s, ahead)
	else:
		var k := 0 if s[0] < 0 else 1
		var w: String = ["orange", "coral"][k]
		var best := 99.0
		for v: int in rules.beginnings(s, w):
			var t := s.duplicate()
			t[k] = v
			var way := rules.share(t, ahead)
			if way.is_empty():
				continue
			var worse: float = absf(way[0].size() + ahead - way[1].size()) * 10.0 + level.players[w].global_position.distance_to(star(v))
			if worse < best:
				best = worse
				out = way
				s[k] = v
	if out.is_empty():
		return []
	for k in 2:
		if new[k]:
			out[k] = [s[k]] + out[k]
	return out


func _closest_star(all: Array, who: String) -> int:
	var at: Vector3 = level.players[who].global_position
	var best := -1
	for v: int in all:
		if best < 0 or at.distance_to(star(v)) < at.distance_to(star(best)):
			best = v
	return best


## The star this explorer is walking to along an open link, or -1.
func _heading(who: String) -> int:
	var at: int = now[TwoLines.side(who)]
	if at < 0:
		return -1
	var p: Vector3 = level.players[who].global_position
	var q := Vector2(p.x - MID.x, p.z - MID.z) - (TwoLines.AT[at] as Vector2)
	for v in TwoLines.N:
		if rules.link(now[2], at, v) >= 0:
			var dir: Vector2 = (TwoLines.AT[v] - TwoLines.AT[at]).normalized()
			if q.dot(dir) > 1.0 and absf(q.cross(dir)) < 0.9:
				return v
	return -1


## The way to a star. It waits for the bear to pass if that way crosses the red line.
func _go_to(who: String, v: int) -> Array:
	var from: Vector3 = level.players[who].global_position
	var to := star(v)
	if from.distance_to(to) > STEP_ON:
		_near.erase(who)
	elif not _near.has(who):
		_near[who] = level.clock
	elif level.clock - float(_near[who]) > 1.1: # it stood there already, so it has to come down on it anew
		_near[who] = level.clock
		return ["hop"]
	return _walk_to(who, to, 0.3)


func _walk_to(who: String, to: Vector3, near: float) -> Array:
	var from: Vector3 = level.players[who].global_position
	var next := _round_her(from, to)
	if _red.visible:
		var n := ceili(from.distance_to(next) / 0.6)
		for i in range(1, n + 1):
			if _red.has(from.lerp(next, float(i) / n), 0.45):
				return ["wait"]
	return ["go", next, near if next == to else 0.8]


## Straight on, or first to a point beside her if she is in the way: she is broad.
func _round_her(from: Vector3, to: Vector3) -> Vector3:
	var mid := Vector2(MID.x, MID.z)
	var a := Vector2(from.x, from.z) - mid
	var b := Vector2(to.x, to.z) - mid
	if away() or Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length() > 3.3 or a.distance_to(b) < 1.5:
		return to
	var turn := angle_difference(a.angle(), b.angle())
	var c := Vector2.from_angle(a.angle() + clampf(turn, -0.75, 0.75)) * 4.3
	return Vector3(mid.x + c.x, MID.y, mid.y + c.y)


func danger(who: String) -> Array: return leave(_red, who)


func fits(at: Vector3) -> bool:
	var a: Rect2 = (level.parts.pack_boss as Pack).area.grow(-0.6)
	return a.has_point(Vector2(at.x, at.z)) and not is_nan(level.walk_height(at.x, at.z)) and Vector2(at.x - spot.x, at.z - spot.z).length() > 3.0 and Vector2(at.x - MID.x, at.z - MID.z).length() > 4.1 and star_at(at) < 0


func words(who: String) -> Array:
	if state.mode == "live" and now[0] < 0 and now[1] < 0 and _t > 1.5:
		return ["You begin! Then I draw the second line", "ursa%d" % round_()]
	if state.mode == "laugh" and state.why == "left" and state.fails == 1:
		return ["Let's begin at two stars with odd points", "ursaodd"]
	return []


# --- What everybody sees ---------------------------------------------------------------------------

func pose() -> String:
	match state.mode:
		"still", "asleep":
			return "sleep"
		"enter":
			if _t < WAKE:
				return "sleep"
			if _t < ROAR:
				return "stand"
			if _t < JUMP - 0.22:
				return "rear"
			if _t < JUMP:
				return "crouch"
			if _t < LAND:
				return "leap" if _t < lerpf(JUMP, LAND, 0.62) else "drop"
			return "stamp" if _t < LAND + 0.35 else ("shake" if _t < READY - 0.15 else "stand")
		"hunt":
			if _t < RISE - 0.16:
				return "rear"
			if _t < RISE + 0.16:
				return "stamp"
			if _t < start():
				return "scrape"
			return "run" if _t < start() + run_time() - 0.28 else "brake"
		"back":
			return ("leap" if _t < HOP * 0.55 else "drop") if _t < HOP - 0.04 else "stamp"
		"laugh":
			return "drop" if spot.y > MID.y + 0.2 else ("stand" if _t < 1.0 else "teddy")
		"caught":
			if _t < 0.85:
				return "tug_l" if _t < 0.45 else "tug_r"
			return "tug_l" if _t < 1.25 else ("tug_r" if _t < 1.7 else "caught")
		"sit":
			return "caught"
		"free":
			return "stamp" if _t < 0.25 else ("shake" if _t < 1.4 else "stand")
		"hit":
			return "caught" if _t < 0.7 or state.hp <= 0 else ("shake" if _t < 1.6 else "stand")
		"home":
			return "stand" if _t < 0.5 else ("yawn" if _t < 1.6 else ("sniff" if _t < 3.2 else "sleep"))
	return _habit if _habit != "" and state.mode in ["live", "show"] else "stand"


## While she watches you she sniffs, digs, shakes her fur: [pose, seconds, sound, pitch].
const HABITS := [["sniff", 1.3, "step_snow", 0.7], ["scrape", 1.1, "step_snow", 0.55], ["shake", 0.7, "leaves", 0.7], ["yawn", 1.2, "bear_hum", 1.1], ["stand", 0.8, "bear_growl", 1.1]]
var _habit := ""
var _habit_left := 2.0


func _habits(delta: float) -> void:
	if not state.mode in ["live", "show"]:
		_habit = ""
		_habit_left = 1.6
		return
	_habit_left -= delta
	if _habit_left > 0.0:
		return
	if _habit != "":
		_habit = ""
		_habit_left = randf_range(1.2, 2.4)
		return
	var h: Array = HABITS[randi() % HABITS.size()]
	_habit = h[0]
	_habit_left = h[1]
	Sfx.play(h[2], h[3], -5.0, spot)
	if h[0] == "stand":
		rig.knock("nod", -4.0)
		rig.knock("ears", 9.0)


func changed(old: Dictionary, instant: bool) -> void:
	var before: Array = old.get("lines", [[], []])
	if old.get("pic", []) != state.pic:
		rules = TwoLines.of(state.pic[0], state.pic[1])
	now = as_seen(state.lines)
	if old.get("lines", []) != state.lines or old.get("pic", []) != state.pic or instant:
		for v in TwoLines.N:
			_links[v] = rules.open(0, v)
			_open[v] = rules.open(now[2], v)
		_drawn.clear()
		for k in 2:
			for i in range(1, state.lines[k].size()):
				var e := rules.link(0, state.lines[k][i - 1], state.lines[k][i])
				if e >= 0:
					_drawn[e] = [k, rules.cfg.links[e][0] != state.lines[k][i - 1]]
		_good = rules.beginnings(now, level.active)
		var mate := 1 - TwoLines.side(level.active)
		if _good.is_empty() and not int(now[3]) >> mate & 1: # the friend only stands on a wrong star and has drawn nothing yet
			var q := now.duplicate()
			q[mate] = -1
			_good = rules.beginnings(q, level.active)
	if state.way.size() > 1 and (instant or old.get("way", []) != state.way):
		_lay_way(state.way)
	var anew: bool = old.get("mode", "") != state.mode
	picture.yours(TwoLines.side(level.active))
	if level.companion and (anew or instant) and state.mode in ["still", "asleep"]:
		_tell_companion()
	if instant or anew and state.mode == "still":
		_stand_by_mode()
	_redraw(old, before, instant)
	if instant or not anew:
		return
	if state.mode == "hunt":
		_from_yaw = _to_yaw
	match state.mode:
		"enter":
			Sfx.play("bear_growl", 0.8, 5.0, DEN)
		"hunt":
			Sfx.play("bear_roar", 1.05, 1.0, spot)
			level.shake(0.18)
		"laugh":
			Sfx.play("wrong", 0.7, 2.0, MID)
		"caught":
			_catch()
		"free":
			Sfx.play("bear_growl", 1.1, 5.0, spot)
		"hit":
			ring()
			Sfx.play("bell", 0.8, 2.0, rig.gold_at())
		"home":
			Sfx.play("chime", 0.6, 2.0, spot)


## Asleep in the middle of the room she is in the way, and the companion finds its way with a map.
func _tell_companion() -> void:
	if state.mode == "asleep":
		_bulk.collision_layer = Level.BEAST | Level.UNSEEN
	await level.companion.remap(Rect2(MID.x - 5.0, MID.z - 5.0, 10.0, 10.0))
	_bulk.collision_layer = Level.BEAST


## The drawing out of the two lines.
func as_seen(lines: Array) -> Array:
	var bits := 0
	for l: Array in lines:
		for i in range(1, l.size()):
			bits |= 1 << maxi(rules.link(0, l[i - 1], l[i]), 0)
	return [lines[0][-1] if lines[0] else -1, lines[1][-1] if lines[1] else -1, bits, int(lines[0].size() > 1) + 2 * int(lines[1].size() > 1)]


## For whoever joins or starts again: she is where she has to be in this mode.
func _stand_by_mode() -> void:
	var den: bool = state.mode == "still" or state.mode == "enter" and _t < JUMP
	spot = DEN if den else MID # if she is running just now, the host says in a moment where
	_to_yaw = -1.25 if state.mode in ["still", "asleep"] or den else 0.0
	_from = spot
	_from_yaw = _to_yaw
	_goal = spot
	_goal_v = Vector3.ZERO
	_was = spot
	_turn = _to_yaw
	rig.place(spot, _to_yaw, pose())
	rig.asleep = 0.0 if fighting() else 1.0
	if state.mode == "asleep" or state.mode == "home" and _t > 1.2:
		_moonrise(true)
	else:
		_sky(0.0)


var picture: StarPicture
var _drawn := {} ## link -> [0 Orange or 1 Coral, drawn from its second star to its first]
var _good: Array = [] ## where the explorer of this phone can begin
var _fresh := true ## what there is now does not have to grow first
var _breath := 0.0
var _snooze := 0.0
var _stardust: CPUParticles3D ## falls out of her fur when she runs and leaps
var _yaw_seen := 0.0
var _flurry := 0.0

const FALL := 1.7 ## seconds until a picture that can't be finished falls apart
const TIED := ["LegBR", "Root", "Root", "LegBL", "LegFL", "Neck", "Neck", "LegFR"] ## where the thread of each star holds her
const SNOW := [Color(0.97, 0.98, 1.0), Color(0.80, 0.87, 1.0), Color(0.62, 0.72, 0.98)]


## Nobody is near her den before the third room, so she does not have to breathe there.
func _process(delta: float) -> void:
	picture.set_process(state.mode != "still" or _t < 10.0) # one more second to put the plates away
	if state.mode == "still" and spot != DEN: # her place in the fight is another one than her den
		_stand_by_mode()
	if state.mode == "still" and level.stage < 2 and _t > 10.0:
		return
	super(delta)


func moments() -> void:
	match state.mode:
		"still":
			_snooze -= get_process_delta_time()
			if _snooze < 0.0 and not level.puzzle_done(2): # she will wake up in a moment
				_snooze = 1.6
				_zzz(spot + Vector3(-1.6, -1.0, 1.6))
		"enter":
			if cue(0.05, "stir"):
				_snow(DEN + Vector3(0, 2.2, 1.0), 16, 2.0)
			for i in 5:
				if cue(0.2 + i * 0.5, "wind%d" % i):
					StormFx.gust(level, MID, 4.4, 1.3)
					Sfx.play("whoosh", 0.55, -9.0, MID)
			if cue(WAKE, "up"):
				Sfx.play("bear_growl", 0.9, 5.0, DEN)
				_snow(DEN + Vector3(0, 2.6, 0), 26, 3.5)
			if cue(ROAR + 0.12, "roar"):
				Sfx.play("bear_roar", 0.88, 5.0, DEN)
				Sfx.play("thunder", 0.7, -8.0, DEN)
				level.shake(0.42)
				StormFx.gust(level, DEN + Vector3(0, 0.2, 2), 4.5, 1.6)
			if cue(JUMP, "jump"):
				Sfx.play("whoosh", 0.6, 4.0, DEN)
				_snow(DEN, 30, 5.0)
			if cue(LAND, "land"):
				_come_down(1.35)
				Sfx.play("bear_growl", 0.95, 5.0, MID)
			for i in 5:
				if cue(LAND + 0.45 + i * 0.14, "wet%d" % i):
					_snow(spot + Vector3(0, 3.0, 0), 14, 5.0)
			for v in TwoLines.N:
				if cue(LAND + 0.2 + v * 0.07, "star%d" % v):
					Sfx.play("star", 0.7 + v * 0.06, 1.0, star(v))
		"show":
			for i: int in rules.cfg.links.size():
				if cue(0.45 + i * 0.12, "link%d" % i):
					Sfx.play("star", 0.62 + i * 0.05, 1.0, MID)
		"hunt":
			if cue(RISE, "stamp"):
				_come_down(0.75)
				Sfx.play("bear_growl", 1.0, 4.0, spot)
			for i in 6:
				var at := RISE + 0.30 + i * 0.26
				if at < start() - 0.05 and cue(at, "dig%d" % i):
					var b := Vector3(sin(_to_yaw), 0, cos(_to_yaw))
					_snow(spot + b * 1.6, 10, 5.5, (Vector3.UP - b * 1.5).normalized(), 24.0)
					Sfx.play("step_snow", 0.55, 0.0, spot)
			if cue(start(), "go"):
				Sfx.play("bear_huff", 0.9, 6.0, spot)
				Sfx.play("whoosh", 0.7, 2.0, spot)
				_snow(spot, 26, 6.0)
			if cue(start() + run_time() - 0.30, "brake"):
				Sfx.play("snow_skid", 1.0, 3.0, spot)
				level.shake(0.16)
		"back":
			if cue(0.02, "off"):
				StormFx.gust(level, MID, 4.4, 1.3)
				Sfx.play("whoosh", 0.75, 2.0, spot)
				_snow(spot, 18, 4.0)
			if cue(HOP - 0.02, "land"):
				_come_down(0.8)
		"laugh":
			if cue(FALL, "fall"):
				_fall_apart()
			for i in 5:
				if cue(1.55 + i * 0.27, "ha%d" % i):
					Sfx.play("bear_ha", 1.0 + 0.08 * (i % 2), 5.0, spot)
					rig.knock("hop", 3.4)
					rig.knock("squash", 2.2)
					rig.knock("nod", 4.5 if i % 2 else -3.5)
					_ha(i)
			if cue(1.42, "sit"):
				rig.thump(0.6)
				_snow(spot, 14, 3.0)
		"caught":
			for q: Array in [[0.12, 1.0], [0.48, 0.9], [0.90, 1.05], [1.28, 0.95]]:
				if cue(q[0], "tug%.2f" % q[0]):
					Sfx.play("rope_tight", q[1], 1.0, spot)
					Sfx.play("bear_growl", 1.15 + 0.1 * q[0], 1.0, spot)
					rig.knock("tilt", 3.0 if q[1] >= 1.0 else -3.0)
					level.shake(0.10)
			if cue(1.86, "down"):
				_come_down(0.9)
				Sfx.play("bear_growl", 1.3, 2.0, spot)
		"sit":
			for i in 5:
				if cue(TOUCH[round_()] * ease_() - STRUGGLE + i * 0.55, "fight%d" % i):
					Sfx.play("rope_tight", 1.0 + i * 0.08, 2.0, spot)
					rig.knock("tilt", 2.6 if i % 2 else -2.6)
					rig.knock("nod", -3.0)
					_snow(spot, 8, 3.0)
					level.shake(0.05 + i * 0.02)
		"free":
			if cue(0.25, "snap"):
				Sfx.play("rope_snap", 0.9, 3.0, spot)
				Sfx.play("bear_roar", 1.12, 1.0, spot)
				for v in TwoLines.N:
					if used(v):
						Fx.sparkle(level, star(v).lerp(spot, 0.5) + Vector3(0, 1.2, 0), Color(1.0, 0.9, 0.6), 8)
				level.shake(0.22)
				_fall_apart()
			for i in 5:
				if cue(0.35 + i * 0.17, "wet%d" % i):
					_snow(spot + Vector3(0, 3.0, 0), 10, 5.0)
		"hit":
			if state.hp > 0 and cue(0.72, "up"):
				Sfx.play("bear_growl", 0.95, 4.0, spot)
				_snow(spot + Vector3(0, 2.6, 0), 20, 5.0)
		"home":
			if cue(0.55, "yawn"):
				Sfx.play("bear_hum", 1.0, 6.0, spot)
			if cue(1.15, "moon"):
				_moonrise(false)
			for i in 4:
				if cue(1.9 + i * 0.36, "paw%d" % i):
					Sfx.play("step_snow", 0.6, -4.0, spot)
			if cue(3.5, "lie"):
				rig.thump(0.6)
				_snow(spot, 16, 2.4)
				Sfx.play("step_snow", 0.45, 2.0, spot)


func shows(delta: float) -> void:
	bear().ground = DEN.y - 0.1 if spot.z < -8.0 else MID.y
	bear().quick_turn(state.mode == "hunt" and _t > RISE - 0.3 or state.mode in ["back", "caught"])
	_habits(delta)
	_show_red()
	_show_picture()
	_show_ties()
	var all := maxi(rules.cfg.links.size(), 1)
	var want := 0.12 + 0.75 * _ones(now[2]) / all if state.mode in DRAW else (1.0 if state.mode == "caught" else 0.0)
	rig.charge = move_toward(rig.charge, want, delta * 1.6)
	rig.crown = maxf(rig.crown, 0.50 if fighting() else 0.12)
	rig.gaze = _look_at()
	# breath in the cold air, and snow behind sliding paws
	_breath -= delta
	if _breath < 0.0 and not state.mode in ["enter", "back"]:
		_breath = randf_range(1.8, 2.8) if state.mode in DRAW else 3.4
		var nose := rig.at_bone("Head", Vector3(0, -0.45, 1.25))
		Fx.burst(level, nose, {"size": 0.15, "amount": 7, "life": 1.1, "speed": 0.9, "spread": 28.0, "dir": Vector3(sin(_to_yaw), 0.25, cos(_to_yaw)), "gravity": 0.5, "damp": 0.8, "box": Vector3(0.12, 0.05, 0.05), "colors": [Color(0.92, 0.96, 1.0), Color(0.78, 0.86, 1.0)], "shape": [Vector2(0, 0.5), Vector2(0.4, 1.2), Vector2(1, 0)]})
	var bend := angle_difference(_yaw_seen, _to_yaw) / maxf(delta, 0.001)
	_yaw_seen = _to_yaw
	var runs: bool = bear().bound >= 0.0
	_stardust.emitting = runs or spot.y > MID.y + 0.4 and spot.z > -9.0 and state.mode in ["enter", "back"]
	_stardust.global_transform = Transform3D(Basis(Vector3.UP, _to_yaw), spot + Vector3(0, 2.3, 0))
	_flurry -= delta
	if _flurry < 0.0 and (bear().a.slide > 0.6 or runs and absf(bend) > 2.4):
		_flurry = 0.045
		var ahead := Vector3(sin(_to_yaw), 0, cos(_to_yaw))
		var out := ahead if not runs else Vector3(ahead.z, 0, -ahead.x) * -signf(bend) # in a bend it flies to the outside
		_snow(spot + ahead * 1.6 + out * 1.0 + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.0, 1.0)), 6, 6.0, (out + Vector3(0, 0.8, 0)).normalized(), 30.0)


func _look_at() -> Vector3:
	if state.mode in ["show", "live"]:
		return (level.players[level.other(state.last) if state.last != "" else "orange"] as Player).global_position + Vector3(0, 1.0, 0)
	if state.mode == "hunt" and _t > start() and not _far.is_empty(): # it looks where it runs
		var p := _way_at(_metres(_t - start()) + 6.0)
		return MID + Vector3(p.x, 1.6, p.y)
	return Vector3.INF


## What there is of the picture in this moment, worked out from the state alone.
func _show_picture() -> void:
	var m: String = state.mode
	var there: bool = m in ["show", "live", "hunt", "back", "caught", "sit", "home", "asleep"] or m == "laugh" and _t < FALL or m == "free" and _t < 0.25 or m == "hit" and (_t < 0.8 or state.hp <= 0)
	var last: bool = m in ["home", "asleep"]
	var many := int((_t - 0.45) / 0.12) + 1 if m == "show" else 99
	var me := TwoLines.side(level.active)
	for i: int in rules.cfg.links.size():
		var e: Array = rules.cfg.links[i]
		var d: Array = _drawn.get(i, [-1, false])
		var how := "left" if m == "laugh" else ("next" if m in DRAW and d[0] < 0 and now[me] in e else "dash")
		picture.link(i, there and i < many, 2 if last and d[0] >= 0 else d[0], d[1], how, _fresh)
	var begun: bool = int(now[3]) >> me & 1 == 1 or now[me] in _good
	for v in TwoLines.N:
		var open: int = _open[v]
		var look := "open"
		if m == "enter":
			picture.star(v, _t > LAND + 0.2 + v * 0.07, "done", 0)
			continue
		if last:
			look = "gold"
			open = 0
		elif m == "laugh" and open > 0:
			look = "left"
		elif now[0] == v and (now[1] != v or fmod(_t, 1.0) < 0.5):
			look = "orange_x" if rules.ended(now, "orange") else "orange"
		elif now[1] == v:
			look = "coral_x" if rules.ended(now, "coral") else "coral"
		elif open == 0:
			look = "done"
		elif marked() and not begun and v in _good and (m in DRAW or m == "show" and _t > show_time() - 0.5):
			look = "gold"
		picture.star(v, there and used(v), look, open if many > 0 else 0)
	for k in 2:
		var w: String = ["orange", "coral"][k]
		var on: bool = m in DRAW and now[k] >= 0 and not rules.ended(now, w)
		picture.pen(k, on, star(now[k]) - MID if on else Vector3.ZERO, (level.players[w] as Player).get_global_transform_interpolated().origin - MID)
	_fresh = false


## Threads of light from the stars that hold her fast.
func _show_ties() -> void:
	var k := 0.0
	match state.mode:
		"caught":
			k = smoothstep(0.02, 0.22, _t)
		"sit":
			k = 1.0
		"free":
			k = 1.0 if _t < 0.25 else 0.0
		"hit":
			k = 1.0 - smoothstep(0.55, 0.75, _t)
	var strong := 1.0
	if state.mode == "sit": # they wear out: thinner and thinner, and in the end they flicker
		strong = clampf(0.35 + _left() / 8.0, 0.35, 1.0)
	elif state.mode == "free":
		strong = 0.35
	for v in TwoLines.N:
		var there: bool = used(v) and not (state.mode == "sit" and _left() < STRUGGLE and fmod(_t * 7.0 + v * 0.37, 1.0) < 0.35)
		picture.tie(v, rig.at_bone(TIED[v]) + Vector3(0, 0.2, 0), k if there else 0.0, strong)


## Seconds until she shakes off the threads.
func _left() -> float: return TOUCH[round_()] * ease_() - _t


const STRUGGLE := 2.8 ## so many seconds before she comes free you see her fight for it


## A new star in one of the lines.
func _redraw(old: Dictionary, before: Array, instant: bool) -> void:
	if old.get("pic", []) != state.pic or picture.links.is_empty():
		picture.lay(rules.cfg.links)
	_fresh = _fresh or instant
	if instant:
		return
	for k in 2:
		var l: Array = state.lines[k]
		if l.is_empty() or l == before[k]:
			continue
		var v: int = l[-1]
		var n := _ones(now[2])
		picture.pop(v)
		Fx.ring(level, star(v) + Vector3(0, 0.2, 0), COLS[k].lightened(0.3), 3.0, 0.5)
		Sfx.play("star", 0.72 + n * 0.06, 8.0, star(v))
		if l.size() > 1:
			Fx.sparkle(level, star(v) + Vector3(0, 0.4, 0), COLS[k].lightened(0.35), 14)
			rig.knock("nod", -1.6)
			rig.knock("ears", 5.0)
		else:
			Sfx.play("light_on", 1.1, 3.0, star(v))
	if old.get("no", state.no) != state.no:
		var v: int = state.no[1]
		picture.pop(v, 0.5)
		Sfx.play("wrong", 1.4, -2.0, star(v))
	if state.got != "" and old.get("got", "") == "":
		var g := rig.gold_at()
		Sfx.play("chime", 1.15, 3.0, g)
		StormFx.burst(level, g, [COLS[TwoLines.side(state.got)].lightened(0.2), Color.WHITE], 20, 2.4, 0.15)
		rig.knock("nod", 3.0)


## The last link is drawn: light runs round, and every star throws a thread.
func _catch() -> void:
	for i in picture.links.size():
		picture.flash_link(i, 1.0)
	for v in TwoLines.N:
		if used(v):
			picture.pop(v)
			StormFx.glare(level, star(v) + Vector3(0, 0.8, 0), Color(1.0, 0.86, 0.55), 2.2, 5.0, 0.6)
	Sfx.play("solved", 1.15, 0.0)
	Sfx.play("charge", 1.2, 0.0, MID)
	level.shake(0.25)
	Settings.buzz(40)


## Every drawn band breaks into blocks that jump up and fall through the floor.
func _fall_apart() -> void:
	Sfx.play("shatter", 0.85, 2.0, MID)
	for k in 2:
		var from := picture.blocks(k)
		if from.is_empty():
			continue
		var by := range(from.size()).map(func(_i): return Vector3(randf_range(-1.6, 1.6), randf_range(2.4, 4.6), randf_range(-1.6, 1.6)))
		StormFx.swarm(level, MID, from.size(), 0.34, [COLS[k], COLS[k].darkened(0.2), COLS[k].lightened(0.25)], 1.0, func(i: int, t: float) -> Transform3D:
			var v: Vector3 = by[i]
			return Transform3D(Basis.from_euler(v * t * 2.0).scaled(Vector3.ONE * (1.0 - t * 0.7)), from[i] + Vector3(v.x * t, 0.15 + v.y * t - 7.5 * t * t, v.z * t)), true)


func _snow(at: Vector3, amount: int, speed := 4.0, dir := Vector3.UP, spread := 62.0) -> void:
	Fx.burst(level, at, {"size": 0.24, "amount": amount, "life": 0.9, "speed": speed, "spread": spread, "dir": dir, "gravity": -11.0, "damp": 1.0, "box": Vector3(1.1, 0.1, 1.1), "colors": SNOW})


## "HA" in blocks jumps up beside her head, left and right by turns.
func _ha(i: int) -> void:
	var c := Color(0.96, 0.98, 1.0)
	var b := []
	for q: Array in [[-0.62, 0.0, 0.14, 0.72], [-0.22, 0.0, 0.14, 0.72], [-0.42, 0.0, 0.30, 0.14], [0.22, -0.06, 0.14, 0.60], [0.62, -0.06, 0.14, 0.60], [0.42, 0.29, 0.30, 0.14], [0.42, -0.02, 0.30, 0.14]]:
		b.append([Vector3(q[0], q[1], 0.0), Vector3(q[2], q[3], 0.16), c, true])
	var n := Vox.node(b, 0.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(n)
	var side := -1.0 if i % 2 else 1.0
	n.global_position = rig.at_bone("Head") + Vector3(side * 1.6, 0.6, 0.8)
	n.rotation = Vector3(-0.5, 0, -side * 0.22) # leaning back, to face the camera above
	n.scale = Vector3.ONE * 0.2
	var t := n.create_tween().set_parallel()
	t.tween_property(n, "position", n.position + Vector3(side * (0.7 + 0.25 * i), 1.1, 0.3), 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(n, "scale", Vector3.ONE * 1.25, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.chain().tween_property(n, "scale", Vector3.ONE * 0.01, 0.12)
	t.chain().tween_callback(n.queue_free)


## All her weight lands.
func _come_down(k: float) -> void:
	rig.thump(0.9 * k)
	slam(Vector3(spot.x, MID.y, spot.z), k, SNOW, Color(0.55, 1.1, 2.2))
	Sfx.play("golem", 0.6, 2.0, spot)


## A paw comes down: heavy bounds in the gallop, soft steps otherwise. Prints stay in the snow for a while.
func _paw(i: int, at: Vector3, k: float) -> void:
	if k < 1.9:
		Sfx.play("step_snow", randf_range(0.55, 0.68), -9.0 + k * 3.0, at)
		return
	Fx.burst(level, at, {"size": 0.34, "amount": 12, "life": 0.75, "speed": 6.4, "spread": 50.0, "gravity": -15.0, "box": Vector3(0.35, 0.05, 0.35), "colors": SNOW + [Color(0.40, 0.50, 0.95)]})
	_print(at)
	if i in [2, 3]:
		if i == 2:
			Sfx.play("gallop", randf_range(0.94, 1.06), 3.0, at)
		else:
			Sfx.play("bear_huff", randf_range(0.92, 1.05), 2.0, spot)
		level.shake(0.11)


var _prints: Array[MeshInstance3D] = []
var _next_print := 0


func _print(at: Vector3) -> void:
	var n := _prints[_next_print]
	_next_print = (_next_print + 1) % _prints.size()
	n.global_position = at + Vector3(0, 0.03, 0)
	n.rotation.y = _to_yaw
	n.visible = true
	n.scale = Vector3.ONE
	if n.has_meta("tw"):
		(n.get_meta("tw") as Tween).kill()
	var t := n.create_tween()
	t.tween_interval(1.6)
	t.tween_property(n, "scale", Vector3(0.01, 1, 0.01), 0.7)
	t.tween_callback(func(): n.visible = false)
	n.set_meta("tw", t)


# --- The moon ----------------------------------------------------------------------------------------

const SKY_MOON := Vector3(96, 27.5, -46)


## A crescent out of blocks, as wide as thirteen of them and nine metres high with u = 0.7.
static func crescent(u: float, deep: float, c: Color) -> Array:
	var b := []
	for y in range(-6, 7):
		for x in range(-6, 7):
			var q := Vector2(x, y).rotated(-0.35)
			if q.length() < 6.6 and Vector2(q.x - 3.0, q.y).length() > 5.0:
				var rim := q.length() > 5.6 or Vector2(q.x - 3.0, q.y).length() < 5.9
				b.append([Vector3(x, y, 0) * u, Vector3(u, u, deep * (0.7 if rim else 1.0)), c.darkened(0.16 if rim else 0.05 * ((x * 3 + y * 5 + 60) % 3))])
	return b


## It leaves her forehead, floats up and grows, and hangs in the sky of the observatory from then on.
func _moonrise(instant: bool) -> void:
	var from := rig.gold_at()
	rig.gold_off = true
	if is_instance_valid(_prize):
		_prize.queue_free()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Color(1.12, 1.08, 0.95)
	m.disable_fog = true
	var n := Vox.node(crescent(0.75, 1.2, Color(1.0, 0.80, 0.34)), 0.0, m)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(n)
	_prize = n
	n.add_child(_halo())
	if instant:
		n.global_position = SKY_MOON
		_sky(1.0)
		return
	n.global_position = from
	n.scale = Vector3.ONE * 0.09
	Sfx.play("crown_fly", 0.7, 6.0, from)
	Fx.sparkle(level, from, Color(1.0, 0.86, 0.40), 30)
	var up := from + Vector3(0, 5.5, 1.0)
	var t := n.create_tween()
	t.tween_property(n, "global_position", up, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(n, "rotation:y", TAU * 2.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(n, "scale", Vector3.ONE * 0.16, 1.5)
	t.tween_callback(func():
		Sfx.play("beam", 0.8, 4.0, up)
		Sfx.play("moon_rise", 1.0, 5.0, SKY_MOON.lerp(up, 0.8)))
	t.tween_method(func(u: float):
		n.global_position = up.lerp(SKY_MOON, u * u) + Vector3(0, 7.0 * sin(u * PI), 0)
		n.scale = Vector3.ONE * lerpf(0.16, 1.0, u * u)
		_sky(u), 0.0, 1.0, 2.0)
	t.tween_callback(func():
		Sfx.jingle("chime", 1.0)
		Sfx.play("solved", 0.75, 0.0))


static func _halo() -> MeshInstance3D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.86, 0.5, 0.55), Color(0.95, 0.72, 0.45, 0.20), Color(0.5, 0.5, 1.0, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = tex
	m.disable_fog = true
	var q := QuadMesh.new()
	q.size = Vector2(30, 30)
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = m
	n.position.z = -0.8
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Moonlight: the snow and the northern lights are brighter when the moon is back.
func _sky(u: float) -> void:
	var s: Dictionary = (level as Observatory).sky if level is Observatory else {}
	if s.is_empty():
		return
	(s.sun as DirectionalLight3D).light_energy = lerpf(0.58, 0.86, u)
	(s.sun as DirectionalLight3D).light_color = Color(0.72, 0.82, 1.0).lerp(Color(1.0, 0.94, 0.80), u * 0.7)
	for q: MeshInstance3D in s.lights:
		(q.material_override as ShaderMaterial).set_shader_parameter("strength", lerpf(0.30, 0.62, u))


# --- The red line ------------------------------------------------------------------------------------

var _red: Warn


func _show_red() -> void:
	if state.mode != "hunt" or _t < RISE or _t > start() + run_time():
		_red.fill(-1.0)
		return
	var t := _t - start()
	if t < 0.0:
		if not _red.visible:
			_red.along([MID] + state.way.map(func(v): return star(v)))
		_red.fill(1.0 + t / (start() - RISE))
		return
	# what is behind her is safe again
	var d := _metres(t) + 1.0
	var at := _way_at(d)
	var rest: Array = [MID + Vector3(at.x, 0, at.y)]
	for i in state.way.size():
		if _pass[i] > d + 0.3:
			rest.append(star(state.way[i]))
	if rest.size() < 2:
		rest.append(star(state.way[-1]))
	_red.along(rest)
	_red.fill(1.0)


# --- Building ---------------------------------------------------------------------------------------

func _build() -> void:
	for k in 3:
		easier.append(TwoLines.WINGS[k - 1].slice(0, 2) if k > 0 else pics[0])
	_red = red(Warn.path(HALF))
	picture = StarPicture.new()
	picture.position = MID
	add_child(picture)
	picture.build(TwoLines.AT.map(func(q): return Vector3(q.x, 0, q.y)))
	rig.on_step = _paw
	_stardust = Fx.emitter({"size": 0.15, "glow": true, "once": false, "amount": 60, "life": 1.1, "speed": 0.9, "spread": 180.0, "gravity": -1.4, "damp": 0.8, "box": Vector3(1.3, 0.9, 2.2), "colors": [Color(1.0, 0.92, 0.55), Color(0.65, 0.88, 1.0), Color.WHITE]})
	_stardust.emitting = false
	loose(_stardust).visible = true
	var pad := [[Vector3.ZERO, Vector3(0.50, 0.03, 0.42), Color(0.30, 0.38, 0.72)]]
	for x: float in [-0.24, 0.0, 0.24]:
		pad.append([Vector3(x, 0, 0.36), Vector3(0.15, 0.03, 0.17), Color(0.30, 0.38, 0.72)])
	for i in 18:
		var n := Vox.node(pad, 0.0)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_prints.append(loose(n))
