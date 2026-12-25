class_name Digmore
extends Boss
## The boss of the Crystal Mine: a mole, and nobody sees him while he digs. Each phone shows only one
## half of where he is. Orange sees which of Coral's lamps is right (the row), Coral which of
## Orange's (the column), so they have to tell each other. If the light of both lamps crosses on him
## when he comes up, he is blinded. Then one keeps the light on him, and the other runs to him and
## puts out the lamp on his helmet.
## He never comes up in a row or a column that is lit already, so nobody can just stand on a lamp.
## When both have gone to a lamp and stay there, right or wrong, the light lures him up at once.

const SIZE := 1.3
const HOME := Vector3(70.5, 1.0, -2.3) ## the middle of the field
const ENTER := 5.6
const POUND := 4.2 ## in his entrance: he strikes the floor, and the lamps jump out of it
const DIVE := 1.6
const DIG := [7.5, 8.5, 6.5] ## seconds until he comes up
const TURN := 0.5 ## round two: after this part of them he turns
const TELL := 0.5 ## seconds until the AI has told what it sees
const READY := 1.0 ## so long both have to stay on their lamps
const HASTE := 1.4 ## then he comes up so soon
const JUDGE := 0.30 ## so long after the ground has begun to rise the lamps still count
const OUT := 0.50 ## then he shoots out
const BURST := 1.05
const DAZZLED := 1.5
const POINT := 0.8 ## he turns to where he will stumble
const WALK := 1.0
const DOWN := [7.0, 7.0, 7.0] ## so long he lies there at most
const DARK := 1.0 ## so long he stays blind without light
const WARN := 1.2
const TAIL := 1.5 ## the crystals, and he laughs
const NONE := -1
const DEEP := 5.5 ## metres under the floor

var site: DigSite
var dice := RandomNumberGenerator.new()
var _dark := 0.0 ## host: seconds without light
var _stay := 0.0 ## host: seconds that both have stood on new lamps
var _old := Vector2i(NONE, NONE) ## host: the lamps that burned when he began to dig
var _stale := Vector2i(NONE, NONE) ## host: and when he turned
var _on := Vector2i(NONE, NONE)
var _judged := false
var _struck := false
var _lanes: Array[Warn] = [] ## his row and his column, two arms each
var _hole: Node3D ## the heap where he came out
var _hole_up := 0.0
var _hole_want := 0.0
var _nest: Node3D ## the heap under which he sleeps before the fight
var _bed_heap: Node3D ## the one round him afterwards
var _bed_up := 0.0
var _nest_body: StaticBody3D
var _bed: StaticBody3D ## solid for the way finder of the companion too
var _dig_sound := AudioStreamPlayer3D.new()
var _lamp_light: OmniLight3D
var _crumb := 0
var _trail := 0.0
var _board_body: StaticBody3D
var _tall: CollisionShape3D ## his trunk when he stands
var _flat: CollisionShape3D ## and when he lies


static func first() -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "hero": "", "at": HOME,
		"col": 2, "row": 1, "lit_c": NONE, "lit_r": NONE, "lit": false, "stars": 0, "turns": 0, "walks": 0, "to_c": 2, "to_r": 1, "n": 0, "due": 0.0, "full": 0.0, "told": 0.0, "moved": 0, "lit_at": 0.0, "why": ""}


func _init() -> void:
	super()
	title = "Digmore"


func _make() -> BossRig:
	var r := DigmoreRig.new()
	r.size = SIZE
	return r


func mole() -> DigmoreRig: return rig as DigmoreRig
func helpless() -> bool: return state.mode == "down" and _t > 0.7
func drowsy() -> bool: return state.mode == "home" and _t > 3.4
func wide() -> bool: return round_() > 0 or over() or state.mode == "home" ## round one uses only the nine tiles in the middle
## He is under the floor and can't be seen or touched.
func buried() -> bool:
	match state.mode:
		"still", "dig":
			return true
		"enter":
			return _t < 2.05
		"burst":
			return _t < OUT
		"dive":
			return _t > 1.36
	return false


# --- Where he is ---------------------------------------------------------------------------------

## Upright on a tile.
static func upright(c: int, r: int) -> Vector3: return DigSite.tile(c, r) + Vector3(0, 0, 0.15)
## For his blow he steps back from the lamps and from the wall.
static func swinging(c: int, r: int) -> Vector3: return Vector3(clampf(DigSite.COLS[c], 66.9, 74.6), 1.0, clampf(DigSite.ROWS[r] - 0.2, -5.2, -0.1))
## Where his feet are when he lies flat on his face; he reaches 4 m ahead.
static func fallen(c: int, r: int) -> Vector3: return Vector3(clampf(DigSite.COLS[c], 66.6, 74.9), 1.0, clampf(DigSite.ROWS[r] - 1.3, -5.8, -1.15))


## Where he comes up next. lit: the lamps that burn now, was: where he was. Never where light is. In
## round one only B to D and 1 to 3; later, with more room, also never where he was.
static func choose(d: RandomNumberGenerator, round_n: int, lit: Vector2i, was: Vector2i) -> Vector2i:
	var cols := range(1, 4) if round_n == 0 else range(5)
	var rows := range(3) if round_n == 0 else range(4)
	cols = cols.filter(func(c): return c != lit.x)
	rows = rows.filter(func(r): return r != lit.y)
	if round_n > 0:
		cols = cols.filter(func(c): return c != was.x)
		rows = rows.filter(func(r): return r != was.y)
	return Vector2i(cols[d.randi() % cols.size()], rows[d.randi() % rows.size()])


## Round two: he turns while he digs, and one of the two signs is wrong now.
static func change(d: RandomNumberGenerator, lit: Vector2i, now: Vector2i) -> Vector2i:
	if d.randi() % 2:
		var cols := range(5).filter(func(c): return c != now.x and c != lit.x)
		return Vector2i(cols[d.randi() % cols.size()], now.y)
	var rows := range(4).filter(func(r): return r != now.y and r != lit.y)
	return Vector2i(now.x, rows[d.randi() % rows.size()])


## Out of the light that is on him: sideways out of a column, along it out of a row. He keeps away
## from explorers.
static func stumble(d: RandomNumberGenerator, now: Vector2i, by_col: bool, by_row: bool, others: Array) -> Vector2i:
	var aside := by_col if by_col != by_row else d.randi() % 2 == 0
	var best := now
	var most := -1.0
	for s: int in [1, -1] if d.randi() % 2 else [-1, 1]:
		var t := now + (Vector2i(s, 0) if aside else Vector2i(0, s))
		if t.x < 0 or t.x > 4 or t.y < 0 or t.y > 3:
			continue
		var room := 9.0
		for p: Vector3 in others:
			room = minf(room, Vector2(p.x - DigSite.COLS[t.x], p.z - DigSite.ROWS[t.y]).length())
		if room > most + 0.6:
			most = room
			best = t
	return best


## In round three he needs the light twice in a row.
func need() -> int: return 2 if round_() == 2 and state.fails < 3 else 1
## How often he stumbles out of the light before he falls. After three failed tries once less.
func stumbles() -> int: return maxi(round_() - (1 if state.fails >= 3 else 0), 0)
## The lamp this explorer stands on, or -1.
func lamp_of(who: String) -> int:
	var q: Player = level.players[who]
	var p := q.global_position if q.local else q.global_position + q.velocity * Vector3(0.12, 0, 0.12) # a friend arrives a little late
	if absf(p.y - 1.0) > 1.8 or level.players[who].down:
		return NONE
	for i in 5 if who == "orange" else 4:
		if not wide() and (i in [0, 4] if who == "orange" else i == 3):
			continue
		var at := DigSite.lamp(who, i)
		if absf(p.x - at.x) < 0.88 and absf(p.z - at.z) < 0.88:
			return i
	return NONE
## Is the light of this explorer on the tile where he is?
func light_of(who: String) -> bool: return state.lit_c == state.col if who == "orange" else state.lit_r == state.row
func dazed() -> bool: return state.mode in ["dazzled", "point", "walk", "down"]
func warn_time() -> float: return WARN * ease_()
func dig_time() -> float: return DIG[round_()] * ease_()
## Seconds until he comes up.
func left() -> float: return float(state.due) - level.clock
func hurried() -> bool: return state.mode == "dig" and state.due < state.full


# --- Host: the rules -----------------------------------------------------------------------------

func _enter(mode: String, more := {}) -> void:
	more = more.duplicate()
	if not more.has("at"):
		more["at"] = spot
	super(mode, more)


func steps(delta: float) -> void:
	var c := lamp_of("orange")
	var r := lamp_of("coral")
	if (c != state.lit_c or r != state.lit_r) and state.mode != "home":
		level.set_state(id, {"lit_c": c, "lit_r": r})
	match state.mode:
		"enter":
			_to_yaw = 0.0
			if _time > ENTER:
				_enter("dive")
		"dive":
			if _time > DIVE:
				_dig()
		"dig":
			var lit := Vector2i(state.lit_c, state.lit_r)
			_stay = _stay + delta if lit == _on and lit.x > NONE and lit.y > NONE and lit.x != _old.x and lit.y != _old.y and lit != _stale else 0.0
			_on = lit
			if state.turns > 0 and (_stay > READY or left() < dig_time() * (1.0 - TURN)):
				var t := change(dice, lit, Vector2i(state.col, state.row))
				_stale = lit
				_old = Vector2i(NONE, NONE) # the new lamp may be one that burned before
				_stay = 0.0
				level.set_state(id, {"col": t.x, "row": t.y, "turns": 0, "told": level.clock, "moved": 1 if t.x != state.col else 2})
			elif hurried() and _stay == 0.0: # one of them has gone again
				level.set_state(id, {"due": state.full})
			elif not hurried() and _stay > READY and left() > HASTE:
				level.set_state(id, {"due": level.clock + HASTE})
			elif left() <= 0.0:
				_judged = false
				_jump(upright(state.col, state.row))
				_to_yaw = _facing(state.col)
				_enter("burst", {"lit": false})
		"burst":
			if not _judged and _time > JUDGE:
				_judged = true
				if light_of("orange") and light_of("coral"):
					level.set_state(id, {"lit": true})
			if _time > BURST:
				_dark = 0.0
				if not state.lit:
					_wake_up("missed")
				elif int(state.stars) + 1 < need():
					_enter("flinch", {"stars": int(state.stars) + 1})
				else:
					_enter("dazzled", {"stars": int(state.stars) + 1, "walks": stumbles(), "lit_at": level.clock})
		"flinch":
			if _time > 1.25:
				_enter("dive")
		"dazzled":
			if _still_blind(delta) and _time > DAZZLED and _dark == 0.0:
				_next()
		"point":
			if _still_blind(delta) and _time > POINT:
				_enter("walk")
		"walk":
			var to := upright(state.to_c, state.to_r)
			spot = spot.move_toward(to, upright(state.col, state.row).distance_to(to) / WALK * delta)
			if _still_blind(delta) and _time > WALK and _dark == 0.0: # he stands there until the light has him again
				level.set_state(id, {"col": state.to_c, "row": state.to_r})
				_next()
		"down":
			_to_yaw = 0.0
			spot = spot.move_toward(fallen(state.col, state.row), 3.4 * delta)
			if _still_blind(delta) and _time > DOWN[round_()] * ease_():
				_wake_up("late")
		"claws":
			_to_yaw = _facing(state.col) * 0.5
			spot = spot.move_toward(swinging(state.col, state.row), 2.6 * delta)
			if not _struck and _time > warn_time() + 0.10:
				_struck = true
				for who: String in level.players:
					if _lanes.any(func(w): return strikes(w, who)):
						level.hurt(who, spot)
			if _time > warn_time() + TAIL:
				_enter("dive")
		"hit":
			_to_yaw = sin(_time * 3.4) * 0.55 if _time > 0.45 and _time < 1.5 else 0.0
			if _time > 1.8:
				_enter("home" if state.hp <= 0 else "dive")
		"home":
			_to_yaw = 0.0
			if _time > 5.6:
				_enter("asleep")


## He is somewhere else at once; nobody has seen him move.
func _jump(to: Vector3) -> void:
	spot = to
	_was = to


func _facing(c: int) -> float: return (2 - c) * 0.10


func _dig() -> void:
	var t := choose(dice, round_(), Vector2i(state.lit_c, state.lit_r), Vector2i(state.col, state.row))
	_jump(HOME)
	_old = Vector2i(state.lit_c, state.lit_r)
	_stale = Vector2i(NONE, NONE)
	_stay = 0.0
	var due := level.clock + dig_time()
	_enter("dig", {"col": t.x, "row": t.y, "n": int(state.n) + 1, "turns": 1 if round_() == 1 and state.fails < 3 else 0, "told": level.clock, "moved": 0, "due": due, "full": due, "lit": false})


## A failed try: he strikes along his row and his column.
func _wake_up(why: String) -> void:
	_struck = false
	_enter("claws", {"fails": int(state.fails) + 1, "why": why, "stars": 0})


## Blind as long as one light is on him. While he stumbles, his old tile counts for the first half.
func _still_blind(delta: float) -> bool:
	var on: bool = light_of("orange") or light_of("coral")
	if state.mode == "walk":
		on = on and _time < WALK * 0.6 or state.lit_c == state.to_c or state.lit_r == state.to_r
	_dark = 0.0 if on else _dark + delta
	if _dark > DARK * ease_():
		if state.mode == "walk":
			level.set_state(id, {"col": state.to_c, "row": state.to_r})
		_wake_up("dark")
		return false
	return true


func _next() -> void:
	if state.walks <= 0:
		_enter("down")
		return
	var t := stumble(dice, Vector2i(state.col, state.row), light_of("orange"), light_of("coral"), level.players.values().map(func(p): return p.global_position))
	_to_yaw = clampf(float(t.x - int(state.col)), -1.0, 1.0) * 0.95
	_enter("point", {"to_c": t.x, "to_r": t.y, "walks": int(state.walks) - 1})


## The lamp can be put out only while the friend keeps the light on him.
func grip_word(who: String, _id: String) -> String: return "OFF" if state.mode == "down" and _t > 0.7 and light_of(level.other(who)) else ""


func gripped(who: String, _id: String) -> void:
	if state.mode == "down":
		score("hit", {"hero": who, "stars": 0})


func wake() -> void:
	_jump(HOME)
	super()
	level.set_state(id, {"stars": 0, "turns": 0, "walks": 0, "lit": false, "col": 2, "row": 1})
	for r: String in ["boss_rail_w", "boss_rail_e"]:
		level.set_state(r, {"up": true})


# --- For the explorers ---------------------------------------------------------------------------

const EYE := Vector3(70.2, 10.0, 12.75)
const LOOK := Vector3(70.2, 1.2, -1.0)
var _near_ := 0.0 ## how far the camera has moved in


## Far enough back to see all lamps while he digs. While he is up it comes closer, as close as he,
## you and the lamps you need still fit between the texts and the buttons.
func view(p: Player, x: Vector3) -> Array:
	var dx := clampf((x.x - 70.5) * 0.14, -0.8, 0.8)
	var eye := EYE + Vector3(dx, 0, 0)
	var look := LOOK + Vector3(dx, 0, 0)
	if _near_ <= 0.0:
		return [eye, look]
	var high := 3.0 if state.mode == "down" and _t > 0.4 or state.mode == "home" and _t > 3.4 else 4.6
	var all := [[spot + Vector3(0, high, 0), -0.6, 0.6, 0.28 if spot.x < 69.4 else 0.37, -0.4], [spot + Vector3(-2.3, 2.6, 0), -0.66, 0.6, 0.4, -0.4], [spot + Vector3(2.3, 2.6, 0), -0.66, 0.6, 0.4, -0.4], [spot + Vector3(0, 0, 1.0), -0.6, 0.6, 0.4, -0.26]]
	var me := [x] if not state.mode in ["enter", "home"] else [] # there he is all that counts
	var i := lamp_of(p.who)
	if i > NONE and dazed(): # the lamps beside mine: he may stumble there
		for k: int in [i - 1, i + 1]:
			if k >= 0 and k < (5 if p.who == "orange" else 4) and wide():
				me.append(DigSite.lamp(p.who, k))
	for q: Vector3 in me:
		var left := q.x < 65.0 and q.z < 1.6 # Coral's lamps lie above the stick
		all.append([q, -0.60 if left else -0.44, 0.345, 0.3, -0.13 if left else -0.235])
		all.append([q + Vector3(0, 1.9, 0), -0.62, 0.40, 0.25, -0.4])
	if state.mode == "home":
		all.append([DigSite.HOOK + Vector3(0, 0.5, 0), -0.6, 0.5, 0.25, -0.4])
	var dir := Vector3(0, -0.45, -0.89).normalized() # flatter than while he digs, so he looks taller
	var at := frame(dir, all, eye)
	var k := smoothstep(0.0, 1.0, _near_)
	return [eye.lerp(at, k), (look).lerp(at + dir * (eye.distance_to(look) - (at - eye).dot(dir)), k)]


## The closest camera with this direction from which every point lies in its part of the picture.
## all: [place, left, right, upper, lower edge], the edges as parts of the distance. It stays as
## close to `home` as it can, never much further back, and never closer than two thirds.
static func frame(dir: Vector3, all: Array, home: Vector3) -> Vector3:
	var right := dir.cross(Vector3.UP).normalized()
	var up := right.cross(dir)
	var q := all.map(func(p): return [(p[0] as Vector3).dot(right), (p[0] as Vector3).dot(up), (p[0] as Vector3).dot(dir)])
	var h := Vector3(home.dot(right), home.dot(up), home.dot(dir))
	var ahead := h.z + 5.6
	for i in q.size():
		for j in q.size():
			ahead = minf(ahead, (q[j][0] - q[i][0] + all[i][2] * q[i][2] - all[j][1] * q[j][2]) / (all[i][2] - all[j][1]))
			ahead = minf(ahead, (q[j][1] - q[i][1] + all[i][3] * q[i][2] - all[j][4] * q[j][2]) / (all[i][3] - all[j][4]))
	ahead = maxf(ahead, h.z - 1.6)
	var lo := Vector2(-1e6, -1e6)
	var hi := Vector2(1e6, 1e6)
	for i in q.size():
		var d: float = q[i][2] - ahead
		lo = Vector2(maxf(lo.x, q[i][0] - all[i][2] * d), maxf(lo.y, q[i][1] - all[i][3] * d))
		hi = Vector2(minf(hi.x, q[i][0] - all[i][1] * d), minf(hi.y, q[i][1] - all[i][4] * d))
	var x := clampf(h.x, lo.x, hi.x) if lo.x <= hi.x else (lo.x + hi.x) * 0.5
	var y := clampf(h.y, lo.y, hi.y) if lo.y <= hi.y else (lo.y + hi.y) * 0.5
	return right * x + up * y + dir * ahead


func task(who: String) -> String:
	var mate := level.other(who).capitalize()
	match state.mode:
		"enter":
			return "Something digs its way up!"
		"dive", "hit":
			if state.hits > 0 and state.hp > 0 and state.fails == 0 and state.stars == 0 and (state.mode == "dive" or _t > 0.8): # what is new in this round
				return "Next time he turns while he digs!" if round_() == 1 else "Next time he needs the light twice!"
			return "He dives. Get ready!" if state.mode == "dive" else "Got him!"
		"dig":
			if hurried() and (lamp_of(who) == (state.col if who == "orange" else state.row) if level.ai != "" and who != level.ai else lamp_of(level.other(who)) == (state.row if who == "orange" else state.col)): # as far as this phone may know
				return "Stay in the light!"
			if level.ai != "" and who != level.ai: # the AI has already told its half
				return "%s says: lamp %s!" % [mate, name_(who)] if level.clock - float(state.told) > TELL else "Listen to %s" % mate
			return "Tell %s: lamp %s!" % [mate, name_(level.other(who))]
		"burst":
			return "Stay in the light!" if light_of(who) else "There he comes!"
		"flinch":
			return "That hurt! Once more, quickly!"
		"dazzled", "point", "walk":
			if state.mode == "dazzled" and state.walks == 0 and light_of(who) and light_of(level.other(who)): # he falls next
				return "One light is enough. One runs!"
			if state.mode != "dazzled" and (state.lit_c == state.to_c if who == "orange" else state.lit_r == state.to_r):
				return "Keep your light on him!"
			if light_of(who):
				return "Follow him with your light!" if state.mode != "dazzled" else "Keep your light on him!"
			var held: bool = light_of(level.other(who)) or state.mode != "dazzled" and (state.lit_r == state.to_r if who == "orange" else state.lit_c == state.to_c)
			return "Get ready to run to him" if held else "Quick, light on him again!"
		"down":
			if light_of("orange") and light_of("coral"):
				return "One light is enough. One runs!"
			if light_of(who) and lamp_of(who) > NONE:
				return "Keep your light on him!"
			return "Run to him, put out his lamp!" if light_of(level.other(who)) else "Quick, light on him again!"
		"claws":
			return {"missed": "Missed! Out of the red strips!", "dark": "The light was gone! Out of the red!", "late": "Too slow! Out of the red strips!"}.get(state.why, "Out of the red strips!")
		"home":
			return "Got him!"
	return "Something digs down there"


## The name of the lamp on which this explorer has to stand now.
func name_(who: String) -> String: return DigSite.NAMES[0][state.col] if who == "orange" else DigSite.NAMES[1][state.row]


func hint(_who: String) -> String:
	return "You only see which lamp your friend needs. Say it out loud and ask for yours. Stay on it: when both of you stay in the light, it lures him up. He never comes up where a light burned before, so you have to move every time. When he is blind, one keeps the light on him and the other puts out his lamp."


## Where the bots wait: between the lamps, so that no light burns.
func _waiting(who: String) -> Vector3: return Vector3(70.5, 1, 5.1) if who == "orange" else Vector3(62.3, 1, -2.3)


func plan(who: String, lead_: bool) -> Array:
	var mate := level.other(who)
	match state.mode:
		"dig":
			if level.clock - float(state.told) < TELL: # it needs a moment to be told
				return ["go", _waiting(who), 0.6] if _t < TELL else ["wait"]
			return ["go", DigSite.lamp(who, state.col if who == "orange" else state.row), 0.25]
		"burst":
			return ["wait"]
		"dazzled", "point", "walk", "down":
			var i: int = state.col if who == "orange" else state.row
			if state.mode == "walk":
				i = state.to_c if who == "orange" else state.to_r
			if _goes(who, lead_):
				return ["press", "boss_gold"] if state.mode == "down" and _t > 0.7 else ["go", _beside_him(who), 0.6]
			return ["go", DigSite.lamp(who, i), 0.25]
		"claws":
			return ["wait"]
	if level.players[mate].down:
		return ["wait"]
	return ["go", _waiting(who), 0.6]


## Which of the two runs to him while the other keeps the light on him. The one who leads goes; the
## AI stays, so you can go. Only if you don't move for three seconds it goes itself.
func _goes(who: String, lead_: bool) -> bool:
	if state.mode in ["walk", "point"] and not lead_:
		return false
	return light_of(level.other(who)) and (lead_ or level.clock - float(state.lit_at) > 3.0 + stumbles() * 1.8)


## Close to him, but not where he falls or stumbles.
func _beside_him(who: String) -> Vector3:
	var s := 1.0 if level.players[who].global_position.x > spot.x else -1.0
	var at := Vector3(clampf(spot.x + s * 3.3, 65.2, 77.2), 1.0, clampf(spot.z + 2.6, -3.0, 1.9))
	return at if absf(at.x - spot.x) > 2.5 else Vector3(spot.x - s * 3.3, 1.0, at.z)


func danger(who: String) -> Array:
	if state.mode != "claws" or _t > warn_time() + 0.35:
		return []
	var at: Vector3 = level.players[who].global_position
	if not _in_red(at, 0.35):
		return []
	for r: float in [0.7, 1.1, 1.5, 1.9, 2.4, 3.0, 3.8, 5.0]:
		for i in 16:
			var to := at + Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * r
			if not _in_red(to, 0.60) and fits(to):
				return ["go", to]
	return []


func _in_red(at: Vector3, room: float) -> bool: return _lanes.any(func(w): return w.has(at, room))


func words(who: String) -> Array:
	if state.mode == "dig" and level.clock - float(state.told) > TELL:
		var you := level.other(who)
		if state.moved == 0:
			return ["You take lamp %s!" % name_(you), "dig%.1f" % float(state.told)]
		return ["He turned! Now lamp %s!" % name_(you), "dig%.1f" % float(state.told)] if state.moved == (1 if you == "orange" else 2) else []
	if state.mode == "dazzled" and light_of(who) and round_() == 0:
		return ["I keep the light on him. Run!", "digrun%d" % state.hits]
	if state.mode == "claws" and state.fails == 3 and round_() > 0:
		return ["He is tired now: " + ("he won't turn any more!" if round_() == 1 else "one time is enough!"), "digtired%d" % round_()]
	return []


## Nobody wins by standing on a lamp or in front of them. Two lamps of each stand for all: the rule is
## the same for every lamp (see `choose`).
func parking() -> Array:
	return [["go", DigSite.lamp("orange", 1)], ["go", DigSite.lamp("orange", 3)], ["go", DigSite.lamp("coral", 0)], ["go", DigSite.lamp("coral", 2)], ["go", Vector3(70.5, 1, 5.4)]]


func stands() -> Array:
	return range(5).map(func(i): return DigSite.lamp("orange", i)) + range(4).map(func(i): return DigSite.lamp("coral", i))


# --- What everybody sees ------------------------------------------------------------------------------

func pose() -> String:
	match state.mode:
		"enter":
			if _t < 2.42:
				return "rise"
			if _t < 2.95:
				return "crouch" if _t < 2.75 else "stand"
			if _t < 3.75:
				return "growl"
			return "windup" if _t < POUND - 0.06 else ("strike" if _t < POUND + 0.55 else "mock")
		"burst":
			return "rise" if _t < OUT + 0.38 else ("blinded" if state.lit else "stand")
		"dive":
			return "crouch" if _t < 0.24 else "dive"
		"claws":
			return "windup" if _t < warn_time() else ("strike" if _t < warn_time() + 0.62 else "mock")
		"flinch":
			return "flinch" if _t < 0.8 else "blinded"
		"dazzled", "point", "walk":
			return "blinded" if fmod(level.clock, 1.3) < 0.65 else "blinded_r"
		"down":
			return "dizzy"
		"hit":
			return "jolt" if _t < 0.45 else ("grope_l" if fmod(_t, 0.76) < 0.38 else "grope_r")
		"home":
			if _t < 1.7:
				return "stand"
			return "yawn" if _t < 3.1 else ("sit" if _t < 3.9 else "sleep")
		"asleep":
			return "sleep"
	return "rise"


## How high or deep he is at this moment, the same on every phone.
func _carry() -> void:
	var m := mole()
	m.lift = -DEEP if buried() else 0.0
	m.fore = 0.0
	m.kick = 0.0
	m.ground = 1.0 if state.mode in ["down", "claws", "hit", "home", "asleep"] else INF
	match state.mode:
		"enter":
			m.lift = _shot(_t - 2.05, 1.9)
		"burst":
			m.lift = _shot(_t - OUT, 0.95)
		"dive":
			var u := _t - 0.22
			if u > 0.0: # he turns over round his middle, which goes up and down in an arc
				var mid := 0.7 * sin(minf(u / 0.17, 1.0) * PI * 0.5) if u < 0.17 else lerpf(0.7, -4.0, pow(minf((u - 0.17) / 0.37, 1.0), 1.5))
				var over: float = clampf(m.a.lean, 0.0, 3.0)
				m.lift = mid + 1.8 * (1.0 - cos(over))
				m.fore = maxf(0.6 * minf(u / 0.5, 1.0) - 1.6 * sin(over), -6.2 - spot.z)
			if u >= 0.54: # stuck: his bottom and his feet are left, then they go too
				m.kick = 1.0
				m.lift = lerpf(-0.42, -0.80, minf((u - 0.54) / 0.40, 1.0)) if u < 0.94 else lerpf(-0.80, -DEEP, pow(minf((u - 0.94) / 0.20, 1.0), 1.4))
				m.fore = 0.6 + sin(_t * 34.0) * 0.05
		"dazzled", "point": # he staggers on the spot
			m.fore = sin(_t * 5.4) * 0.20
	m.loose = move_toward(m.loose, 1.0 if state.mode == "down" else 0.0, 0.06)


## Shoots out of the floor a bit too high and falls back.
func _shot(t: float, high: float) -> float:
	if t < 0.0:
		return -DEEP
	if t < 0.20:
		return lerpf(-DEEP, high, 1.0 - pow(1.0 - t / 0.20, 2.2))
	var fall := 0.24 + high * 0.11
	return high * maxf(1.0 - pow((t - 0.20) / fall, 2.0), 0.0) if t < 0.20 + fall else 0.0


func _process(delta: float) -> void:
	if visible:
		_body.visible = not buried()
		_carry()
	super(delta)


func _physics_process(delta: float) -> void:
	super(delta)
	if buried() or state.mode == "dive" and _t > 0.3:
		for n: CollisionShape3D in _bulk.get_children():
			n.disabled = true
	elif state.mode == "down" and _t < 0.6: # he is still falling, his claws swing far over the lamps
		_tall.disabled = _t > 0.42
		_flat.disabled = _t < 0.42
		for n: CollisionShape3D in _bulk.get_children():
			if n.has_meta("bone") and n.has_meta("only"):
				n.disabled = true
	_keep_off()


## Where he comes up, falls or stumbles, explorers are pushed aside first. Each phone does this with
## its own.
func _keep_off() -> void:
	var rings := [] # [middle, radius], or half the width and depth of a rectangle
	match state.mode:
		"enter":
			if _t > 1.5 and _t < 2.6:
				rings = [[HOME, 2.7]]
		"burst":
			rings = [[upright(state.col, state.row), 2.1]]
		"dive":
			if _t > 0.1 and _t < 1.36:
				rings = [[spot + Vector3(0, 0, 0.6), 2.1]]
		"walk", "point":
			rings = [[spot, 2.0]] if state.mode == "point" else [[spot, 2.0], [upright(state.to_c, state.to_r), 2.0]]
		"down":
			if _t < 0.6:
				rings = [[fallen(state.col, state.row) + Vector3(0, 0, 1.5), Vector2(2.6, 2.7)]]
		"claws":
			if _t < warn_time() + 0.6:
				var f := swinging(state.col, state.row)
				rings = [[f, 1.9], [f + Vector3(0, 0, 1.2), 2.1]]
		"hit":
			rings = [[spot, 1.9]]
		"home":
			rings = [[spot + Vector3(0, 0, 0.3), 2.9]]
	for z: Array in rings:
		for p: Player in level.players.values():
			var d := (p.global_position - (z[0] as Vector3)) * Vector3(1, 0, 1)
			if not p.local or p.global_position.y > 3.5:
				continue
			if z[1] is Vector2: # out over the closer edge
				var half: Vector2 = z[1]
				if absf(d.x) > half.x or absf(d.z) > half.y:
					continue
				d = Vector3(signf(d.x), 0, 0) if half.x - absf(d.x) < half.y - absf(d.z) else Vector3(0, 0, signf(d.z))
			elif d.length() > z[1]:
				continue
			var out := _out_of(z[0], d, _edge(z[1], d))
			if lamp_of(p.who) > NONE: # straight away from the field, so that nobody slides off their lamp
				out = Vector3(0, 0, 1) if p.who == "orange" else Vector3(-1, 0, 0)
			p.velocity.x = out.x * 6.4
			p.velocity.z = out.z * 6.4


func _edge(r: Variant, d: Vector3) -> float: return r if r is float else (r.x if absf(d.x) > 0.5 else r.y)


## The direction out of a ring that leads to free ground.
func _out_of(mid: Vector3, d: Vector3, r: float) -> Vector3:
	var v := d.normalized() if d.length() > 0.15 else Vector3(0, 0, 1)
	var a: Rect2 = (level.parts.pack_boss as Pack).area.grow(-0.3)
	for t: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var w := v.rotated(Vector3.UP, t)
		var to := mid + w * (r + 0.3)
		if a.has_point(Vector2(to.x, to.z)):
			return w
	return v


func changed(old: Dictionary, instant: bool) -> void:
	var mode: String = state.mode
	if instant or old.get("mode", "") != mode:
		var at: Vector3 = state.at if mode != "still" else HOME
		if instant or mode in ["still", "burst", "dig", "enter"] or spot.distance_to(at) > 1.5: # there he is at once
			spot = at
			_goal = spot
			_was = spot
		_carry()
		if mode in ["burst", "enter"] or instant:
			_to_yaw = _facing(state.col) if mode == "burst" else 0.0
			rig.place(spot + Vector3(0, mole().lift, 0), _to_yaw, pose())
		if mode == "claws":
			_place_lanes()
	if instant:
		_near_ = 0.0
		site.stand(mode != "still", _gear(), wide(), -1.0)
		site.spikes(-1.0)
		_hole_up = 1.0 if mode in ["burst", "claws"] else 0.0
		_bed_up = 1.0 if mode == "asleep" else 0.0
		_solid(_nest_body, mode == "still")
		_solid(_board_body, _gear())
		_solid_bed(mode == "asleep")
		if mode == "asleep":
			rig.gold_off = true
			give(DigSite.lantern(), DigSite.HOOK, Vector3.ZERO, true)
		site.shine(mode == "asleep", true)
		return
	if mode == "dig" and old.get("mode", "") == mode and state.due < old.get("due", 0.0): # the light lures him up
		Sfx.play("charge", 0.7, -1.5, HOME)
	if mode == "dig" and old.get("mode", "") == mode and state.told != old.get("told", 0.0): # he turns
		Sfx.play("slab", 0.62, 3.5, HOME)
		Sfx.play("stone_out", 0.7, 0.5, HOME)
		level.shake(0.22)
		for i in 5:
			Fx.dust(level, DigSite.somewhere(i * 7 + int(state.n), true), 10)
	if old.get("mode", "") == mode:
		return
	match mode:
		"enter":
			_solid(_nest_body, false)
			for p: Player in level.players.values(): # nobody is locked out behind the rails
				if p.local and (p.global_position.x < 61.2 or p.global_position.x > 79.0):
					p.teleport((level.parts.pack_boss as Pack).start_at[0 if p.who == "orange" else 1])
			level.shake(0.3)
			Sfx.play("golem", 0.55, 2.5, DigSite.NEST)
		"flinch":
			_yelp(1.0)
			StormFx.burst(level, rig.at_bone("Head") + Vector3(0, 0.8, 0.8), [StormFx.GOLD, Color(2.0, 1.9, 1.4)], 22, 2.6, 0.16)
			Sfx.play("star", 1.2, -3.5, spot)
		"dazzled":
			_yelp(1.15)
		"walk":
			Sfx.play("mole_grump", 1.12, -3.5, spot)
		"claws":
			Sfx.play("mole_grump", 0.86, 2.5, spot)
			if state.why == "dark":
				Sfx.play("light_off", 0.9, -1.5, spot)
		"hit":
			ring()
			Sfx.play("lamp_out", 1.0, 2.5, spot)
			mole().wobble(1.4)
		"home":
			give(DigSite.lantern(), DigSite.HOOK, Vector3.ZERO, false, func(now: bool): site.shine(true, now))
		"asleep":
			_solid_bed(true)


func _yelp(k: float) -> void:
	Sfx.play("mole_squeal", k, 4.0, spot)
	Sfx.play("beam", 1.0, -1.5, spot)
	StormFx.glare(level, spot + Vector3(0, 2.4, 1.4), Color(1.0, 0.94, 0.8), 5.0, 8.0, 0.5)
	rig.knock("nod", -6.0)
	rig.knock("helmet", 5.0)
	mole().wobble(0.9)
	level.shake(0.16)


## Four arms of red from him to the ends of his row and his column, over the lamps where they should
## have stood.
func _place_lanes() -> void:
	var c := DigSite.tile(state.col, state.row) + Vector3(0, DigSite.TOP - DigSite.FLOOR, 0)
	var ends := [Vector3(77.4, c.y, c.z), Vector3(62.3, c.y, c.z), Vector3(c.x, c.y, 4.7), Vector3(c.x, c.y, -7.3)]
	for i in 4:
		_lanes[i].from_to(c, ends[i])
	site.aim_spikes(c, ends)


func moments() -> void:
	var m := mole()
	match state.mode:
		"enter":
			if cue(0.55, "crack"):
				StormFx.debris(level, DigSite.NEST, 18, 5.0)
				Fx.dust(level, DigSite.NEST, 22)
				Sfx.play("stone_hit", 0.6, 2.5, DigSite.NEST)
			if cue(1.62, "bulge"):
				Sfx.play("stone_out", 0.55, 2.5, HOME)
				level.shake(0.22)
			if cue(2.05, "out"):
				_eruption(HOME, 1.35)
			if cue(2.66, "land"):
				_thump(1.1)
				slam(spot + Vector3(0, 0.08, 0), 0.8, DigSite.EARTH, Color(1.3, 0.6, 1.9)) # on top of the tiles
			if cue(3.05, "roar"):
				Sfx.play("mole_roar", 1.0, 2.5, spot)
				level.shake(0.34)
			for i in 3:
				if cue(3.05 + i * 0.24, "beat%d" % i):
					rig.knock("nod", 3.4)
					rig.knock("tilt", 1.6 if i % 2 else -1.6)
					m.wobble(0.8)
			if cue(POUND, "pound"):
				_thump(1.2)
				slam(spot + Vector3(0, 0.08, 1.8), 1.0, DigSite.EARTH, Color(1.3, 0.6, 2.0))
				Sfx.play("shatter", 0.6, 0.5, spot)
			for i in 3:
				if cue(POUND + 0.62 + i * 0.22, "laugh%d" % i):
					Sfx.play("mole_grump", 1.15 + i * 0.10, -2.0, spot)
					rig.knock("hop", 2.6)
					m.wobble(1.2)
		"dive":
			if cue(0.24, "leap"):
				Sfx.play("whoosh", 0.8, 0.5, spot)
				Fx.dust(level, spot, 12)
			if cue(0.60, "in"):
				var at := spot + Vector3(0, 0, 0.6)
				StormFx.wave(level, at, 2.4, 0.5, DigSite.EARTH)
				Fx.burst(level, at + Vector3(0, 0.2, 0), _soil(26, 7.0))
				Sfx.play("eagle_slam", 1.15, -3.5, at)
				Sfx.play("stone_in", 0.8, 1.5, at)
				level.shake(0.22)
				_hole_want = 1.0
			if cue(1.18, "gone"):
				Fx.burst(level, spot + Vector3(0, 0.3, 0.6), _soil(14, 5.0))
				Sfx.play("sink", 0.8, -1.5, spot)
			if cue(1.36, "close"):
				_hole_want = 0.0
		"burst":
			if cue(0.02, "bulge"):
				Sfx.play("stone_out", 0.6, 2.5, spot)
				level.shake(0.14)
			if cue(OUT, "out"):
				_eruption(spot, 1.0)
			if cue(OUT + 0.52, "land"):
				_thump(0.7)
		"claws":
			if cue(0.10, "up"):
				Sfx.play("charge", 0.75, -1.5, spot)
			if cue(warn_time() + 0.08, "blow"):
				_thump(1.0)
				slam(spot + Vector3(0, 0.08, 1.8), 0.8, [DigSite.VIOLET, DigSite.VIOLET.lightened(0.3), DigSite.EARTH[1]], Color(1.4, 0.6, 2.2))
				Sfx.play("shatter", 0.8, 1.5, spot)
				Sfx.play("crystal_run", 1.0, 1.5, spot)
			for i in 3:
				if cue(warn_time() + 0.72 + i * 0.22, "laugh%d" % i):
					Sfx.play("mole_grump", 1.15 + i * 0.12, -2.0, spot)
					rig.knock("hop", 2.6)
					m.wobble(1.2)
		"down":
			if cue(0.34, "fall"):
				_thump(1.25)
				Sfx.play("belly_flop", 1.0, 2.5, spot)
				slam(spot + Vector3(0, 0.08, 1.9), 0.72, DigSite.EARTH, Color(1.2, 1.0, 0.6))
		"hit":
			if cue(0.5, "where"):
				Sfx.play("mole_whimper", 1.0, 3.5, spot)
		"home":
			if cue(1.7, "yawn"):
				Sfx.play("mole_yawn", 1.0, 3.5, spot)
			if cue(3.14, "sit"):
				_thump(1.2)
				Sfx.play("eagle_slam", 1.2, -5.5, spot)
				Fx.dust(level, spot, 24)


## He comes out: earth and crystals fly.
func _eruption(at: Vector3, k: float) -> void:
	StormFx.wave(level, at, 3.4 * k, 1.0 * k, DigSite.EARTH)
	Fx.burst(level, at + Vector3(0, 0.3, 0), _soil(int(44 * k), 11.0 * k))
	Fx.burst(level, at + Vector3(0, 0.4, 0), {"size": 0.17, "glow": true, "amount": int(26 * k), "life": 1.1, "speed": 10.0 * k, "spread": 46.0, "gravity": -15.0, "box": Vector3(0.7, 0.1, 0.7), "colors": [DigSite.VIOLET, DigSite.VIOLET.lightened(0.35), Color(0.45, 0.85, 1.0)]})
	StormFx.cracks(level, at + Vector3(0, 0.08, 0), 2.6 * k, Color(1.3, 0.6, 2.0), Color(0.18, 0.14, 0.18))
	Sfx.play("earth_burst", 1.0, -0.5, at)
	Sfx.play("shatter", 0.7, -3.5, at)
	level.shake(0.42 * k)
	_hole_want = 1.0
	rig.knock("squash", 3.2)


func _soil(amount: int, fast: float) -> Dictionary:
	return {"size": 0.27, "amount": amount, "life": 1.0, "speed": fast, "spread": 40.0, "gravity": -20.0, "box": Vector3(0.8, 0.05, 0.8), "colors": DigSite.EARTH}


## His weight comes down.
func _thump(k: float) -> void:
	rig.thump(k)
	mole().wobble(k * 1.3)
	Sfx.play("bump", 0.6, 2.5, spot)
	Fx.dust(level, spot, int(12 * k))
	level.shake(0.16 * k)


func shows(delta: float) -> void:
	var mode: String = state.mode
	site.shiver = move_toward(site.shiver, (1.9 if hurried() else 1.0) if mode == "dig" else (0.6 if mode == "enter" and _t < 2.1 else 0.0), delta * 4.0)
	site.stand(mode != "still" and (mode != "enter" or _t > 2.1), _gear(), wide(), delta)
	_solid(_board_body, _gear())
	_show_light(delta)
	_show_clue()
	_show_earth(delta)
	for w in _lanes:
		w.fill(_t / warn_time() if mode == "claws" and _t < warn_time() + 0.12 else -1.0)
	site.spikes(_t - warn_time() - 0.05 if mode == "claws" else -1.0)
	# he looks at whoever is closer
	var near: Player = null
	for p: Player in level.players.values():
		if near == null or p.global_position.distance_to(spot) < near.global_position.distance_to(spot):
			near = p
	rig.gaze = near.global_position + Vector3(0, 1.2, 0) if mode in ["claws", "enter"] and near else Vector3.INF
	if mode == "home" and _t < 1.8 and is_instance_valid(_prize): # he looks after his lamp
		rig.gaze = _prize.global_position
	rig.charge = move_toward(rig.charge, 1.0 if mode == "claws" and _t < warn_time() else 0.0, delta * 2.0)
	_lamp_light.visible = not buried() and not rig.gold_off and mode != "hit"
	if _lamp_light.visible:
		_lamp_light.global_position = rig.gold_at() + Vector3(0, 0, 0.7)
	var close := 1.0 if mode in ["dazzled", "point", "walk", "down", "hit", "home"] else (0.85 if mode in ["claws", "flinch"] or mode == "burst" and _t > OUT or mode == "dive" and _t < 0.9 else 0.0)
	if mode == "enter":
		close = 1.0 if _t > 1.7 and _t < POUND + 0.1 else 0.0
	_near_ = move_toward(_near_, close, delta * (2.2 if close > _near_ else 1.6))


## Lamps and board: they jump out of the floor when he strikes it, and sink away when he falls asleep.
func _gear() -> bool: return not state.mode in ["still", "asleep"] and not (state.mode == "enter" and _t < POUND) and not (state.mode == "home" and _t > 1.5)


## Which lamps burn: on this phone the own explorer's lamp at once, without waiting for the host.
func _show_light(delta: float) -> void:
	var here: bool = _gear() and state.mode != "home" and not (state.mode == "enter" and _t < POUND + 0.7)
	var c: int = (lamp_of("orange") if level.players.orange.local else int(state.lit_c)) if here else NONE
	var r: int = (lamp_of("coral") if level.players.coral.local else int(state.lit_r)) if here else NONE
	if c != _seen_c or r != _seen_r:
		if c > NONE and c != _seen_c:
			Sfx.play("light_on", 1.05, -5.5, DigSite.lamp("orange", c))
		if r > NONE and r != _seen_r:
			Sfx.play("light_on", 1.2, -5.5, DigSite.lamp("coral", r))
		if (c if level.active == "orange" else r) > NONE and (c != _seen_c if level.active == "orange" else r != _seen_r):
			Settings.buzz(15)
		_seen_c = c
		_seen_r = r
	var ends := DigSite.FAR
	if not buried() and state.mode != "dive": # he stands in the light
		if c > NONE and absf(DigSite.COLS[c] - spot.x) < 1.35:
			ends.y = spot.z + (1.0 if state.mode != "down" else 2.0)
		if r > NONE and DigSite.ROWS[r] > spot.z - 1.5 and DigSite.ROWS[r] < spot.z + (1.5 if state.mode != "down" else 3.6):
			ends.x = spot.x - 1.1
	site.light(delta, c, r, ends)


var _seen_c := NONE
var _seen_r := NONE


## What this phone may show of the clue: [column, row], -1 for what it does not know. While he digs
## Orange's phone knows the row and Coral's the column; when he is up, everybody sees it.
func knows(phone: String) -> Array:
	match state.mode:
		"dig":
			return [int(state.col) if phone == "coral" else NONE, int(state.row) if phone == "orange" else NONE]
		"burst", "claws", "flinch", "dazzled", "point", "walk", "down":
			return [int(state.col), int(state.row)]
	return [NONE, NONE]


func _show_clue() -> void:
	var phone := level.active
	var k := knows(phone)
	site.board(DigSite.NAMES[0][k[0]] if k[0] >= 0 else "", DigSite.NAMES[1][k[1]] if k[1] >= 0 else "")
	var dig: bool = state.mode == "dig"
	_count = move_toward(_count, left() / dig_time(), get_process_delta_time() * 1.6) if dig and _t > 0.1 else 1.0
	site.countdown(_count if dig else -1.0)
	site.stars(need() if round_() == 2 and state.mode != "still" else 0, int(state.stars))
	var there: int = k[1 if phone == "orange" else 0] if dig else NONE
	site.point(level.other(phone), there if lamp_of(level.other(phone)) != there else NONE) # not any more when the friend is there
	# with the AI as friend its half comes from it: a mark on your lamp, as soon as it has told
	var told: bool = dig and level.ai != "" and phone != level.ai and level.clock - float(state.told) > TELL
	var here: int = (int(state.col) if phone == "orange" else int(state.row)) if told else NONE
	site.point(phone, here if lamp_of(phone) != here else NONE)
	if state.mode in ["home", "asleep"]:
		site.stars(0, 0)
	site.way(DigSite.tile(state.col, state.row), DigSite.tile(state.to_c, state.to_r) if state.mode == "point" or state.mode == "walk" and _t < 0.6 else Vector3.INF)


var _count := 1.0 ## what the crystals on the board show


## Heaps, dust and the sound of digging, always from the middle of the field.
func _show_earth(delta: float) -> void:
	var mode: String = state.mode
	if mode in ["burst", "enter"] and _t < 0.1:
		_hole_want = 0.0
	if mode == "burst" and _t < OUT:
		_hole_want = 0.8
		_hole.position = Vector3(spot.x, 1.0, spot.z)
	elif mode == "enter" and _t < 2.05: # the heap in which he slept runs to the middle
		var u := smoothstep(0.55, 1.65, _t)
		_hole_want = 0.75 if _t > 0.5 else 0.0
		_hole.position = DigSite.NEST.lerp(HOME, u) + Vector3(sin(_t * 41.0), 0, cos(_t * 37.0)) * 0.06
		_trail -= delta
		if _t > 0.6 and _t < 1.7 and _trail < 0.0:
			_trail = 0.05
			Fx.dust(level, _hole.position + Vector3(randf_range(-0.8, 0.8), 0.2, randf_range(-0.8, 0.8)), 9)
			level.shake(0.10)
	elif mode == "dive" and _t < 0.60:
		_hole.position = Vector3(spot.x, 1.0, spot.z + 0.6) if _hole_up < 0.05 or _t > 0.45 else _hole.position
	elif mode in ["dazzled", "point", "walk", "down", "flinch", "hit"] and (mode != "flinch" or _t > 0.9) or mode == "claws" and _t > warn_time():
		_hole_want = 0.0
	if mode in ["dig", "still", "home", "asleep"]:
		_hole_want = 0.0
	_bed_up = move_toward(_bed_up, 1.0 if mode == "asleep" or mode == "home" and _t > 3.1 else 0.0, delta * 1.6)
	_bed_heap.visible = _bed_up > 0.02
	_bed_heap.position = Vector3(spot.x, 1.0, spot.z + 0.35)
	_bed_heap.scale = Vector3(1, maxf(DigSite.pop(_bed_up), 0.02), 1)
	_hole_up = move_toward(_hole_up, _hole_want, delta * (5.0 if _hole_want > _hole_up else 1.8))
	_hole.visible = _hole_up > 0.02
	_hole.scale = Vector3(0.6 + 0.4 * _hole_up, maxf(DigSite.pop(_hole_up), 0.02), 0.6 + 0.4 * _hole_up)
	# before the fight he sleeps under a heap in the corner
	var there: bool = mode == "still" or mode == "enter" and _t < 0.55
	_nest.visible = there
	if there:
		var hard := 1.0 if mode == "enter" else maxf(sin(level.clock * 1.4) - 0.1, 0.0) * 0.35
		_nest.scale = Vector3(1, 1.0 + 0.07 * sin(level.clock * 1.4), 1)
		_nest.position = DigSite.NEST + Vector3(sin(level.clock * 53.0), 0, cos(level.clock * 47.0)) * 0.035 * hard
		_snore -= delta
		if mode == "still" and _snore < 0.0 and level.stage == 2:
			_snore = 2.3
			_zzz(DigSite.NEST - Vector3(0.7, 2.6, 0.4))
	site.crumble(mode == "dig", wide(), delta)
	if mode == "dig":
		var k := int(_t / (0.18 if hurried() else 0.36))
		if k != _crumb:
			_crumb = k
			site.spurt(k + int(state.n) * 101, wide())
			Sfx.play("stone_hit", 0.5 + 0.02 * (k % 7), 2.0 - 9.0 * _count, HOME)
			if k % 3 == 0:
				level.shake(0.11 - 0.06 * _count)
	var loud := 0.0 if mode != "dig" and not (mode == "enter" and _t < 2.0) else 1.0
	_rumble = move_toward(_rumble, loud, delta * 5.0)
	if _rumble > 0.02:
		if not _dig_sound.playing and Settings.sfx > 0.01 and _dig_sound.stream:
			_dig_sound.play(0.4)
		_dig_sound.volume_db = linear_to_db(_rumble) + 2.0 + 7.0 * (1.0 - _count)
		_dig_sound.pitch_scale = 0.96 + 0.05 * sin(_t * 5.3) + 0.03 * sin(_t * 13.0) + (0.16 if hurried() else 0.0)
	elif _dig_sound.playing:
		_dig_sound.stop()


var _rumble := 0.0


# --- Building --------------------------------------------------------------------------------------------

func _build() -> void:
	dice.seed = level.rng.randi()
	rig.on_step = func(_n: int, p: Vector3, k: float):
		Fx.dust(level, p, int(3 + k * 4))
		Sfx.play("step_stone", randf_range(0.55, 0.66), -5.5 + k * 3.0, p)
	site = DigSite.new()
	add_child(site)
	site.build(level)
	for i in 4:
		_lanes.append(red(Warn.lane(1.0)))
	_hole = DigSite.heap(3, 1.75, 34, 6)
	_hole.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_hole)
	_nest = DigSite.heap(8, 1.65, 40, 9, 1.35)
	_nest.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_nest.position = DigSite.NEST
	add_child(_nest)
	_bed_heap = DigSite.heap(5, 2.75, 60, 9, 0.75)
	_bed_heap.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_bed_heap)
	_nest_body = _drum(DigSite.NEST, 1.55, 3.4)
	_bed = _drum(HOME, 2.5, 3.0)
	_board_body = _drum(DigSite.BOARD, 1.0, 1.0)
	var plank := BoxShape3D.new()
	plank.size = Vector3(6.5, 2.7, 0.5)
	(_board_body.get_child(0) as CollisionShape3D).shape = plank
	(_board_body.get_child(0) as CollisionShape3D).position = Vector3(0, 1.35, 0)
	_lamp_light = Props.light(Vector3.ZERO, Color(1.0, 0.86, 0.5), 1.3, 5.5)
	_lamp_light.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_lamp_light)
	_dig_sound.stream = Sfx.loop_stream("loop_dig")
	_dig_sound.bus = "World"
	_dig_sound.unit_size = 14.0
	_dig_sound.max_distance = 60.0
	_dig_sound.position = HOME
	add_child(_dig_sound)


func _drum(at: Vector3, r: float, high: float) -> StaticBody3D:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = high
	var c := CollisionShape3D.new()
	c.shape = s
	c.position = Vector3(0, high * 0.5, 0)
	c.disabled = true
	var b := StaticBody3D.new()
	b.collision_layer = Level.THIN
	b.position = at
	b.add_child(c)
	add_child(b)
	return b


func _solid_bed(on: bool) -> void:
	_bed.position = Vector3(spot.x, 1.0, spot.z + 0.3)
	_solid(_bed, on)


func _solid(b: StaticBody3D, on: bool) -> void:
	var c: CollisionShape3D = b.get_child(0)
	if b.get_meta("solid", false) == on:
		return
	b.set_meta("solid", on)
	c.set_deferred("disabled", not on)
	if level.companion: # its map of the floor has changed
		level.companion.remap(Rect2(b.position.x, b.position.z, 0, 0).grow(3.0))


func _build_bulk() -> void:
	var up := ["enter", "burst", "claws", "flinch", "dazzled", "point", "walk", "hit", "dive"]
	_tall = _box(Vector3(2.7, 4.2, 2.6), Vector3(0, 2.1, -0.1), up)
	_flat = _box(Vector3(4.4, 4.0, 3.9), Vector3(0, 2.0, 0.95), ["down"])
	_box(Vector3(3.6, 4.0, 3.6), Vector3(0, 2.0, 0.4), ["home", "asleep"])
	for s: String in ["L", "R"]:
		_bump_bone("Hand" + s, 0.46, Vector3(0, -0.35, 0.45))
		_bump_bone("Arm" + s, 0.42)
		_bump_bone("Hand" + s, 0.36, Vector3(0.09 if s == "L" else -0.09, -0.64, 0.92)) # his claws, when he lies there
		_bulk.get_child(-1).set_meta("only", ["down"])
	_bump_bone("Nose", 0.30, Vector3(0, 0.09, 0.30))
	_bulk.get_child(-1).set_meta("only", ["down"])


func _box(size: Vector3, at: Vector3, modes: Array) -> CollisionShape3D:
	var b := BoxShape3D.new()
	b.size = size
	var c := _bump(b, at)
	c.set_meta("only", modes)
	return c
