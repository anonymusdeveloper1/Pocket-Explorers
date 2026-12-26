class_name KingNutkin
extends Boss
## The boss of Elder Tree, a squirrel king who thinks he is very funny. He throws nuts: Coral steps
## into the blue square and catches the round ones with her shield, everybody steps out of the red
## ring of the prickly ones. When he shows off with his giant nut, Orange shoots it and it falls on
## his own helmet. As long as he is dizzy, Coral can bat her nut at his crown. From round two on he
## hides behind a leaf that folds when its flower is hit, and in round three he bats back.

const Y := 46.0
const SIZE := 1.42
const TOP := 0.8 ## height of the stumps
const SEATS := [57.4, 63.6, 69.4]
const BACK := -29.7 ## where the stumps are
const WALL := -27.7 ## explorers stay on this side
const FIELD := Rect2(57.8, -26.7, 11.4, 3.9) ## where round nuts land
const ALL := Rect2(53.0, -27.0, 20.6, 4.8) ## and prickly ones, so there is no corner to hide in
const LEAF := Vector3(63.6, Y, -28.0)
const FLOWER := Vector3(60.7, Y + 1.5, -27.9)
const ROUND := 0
const PRICK := 1
const SPIKES := 1.5 ## size of the red rings
const SQUARE := 1.2 ## half a blue square
const HOLD := [4.2, 6.2, 5.6] ## how long he shows off with the giant nut
const DIZZY := [8.0, 8.0, 11.0]
const OPEN := [0.0, 7.5, 6.0] ## how long the leaf stays folded

var _nuts: Array = [] ## [round one, prickly one, from where it flies, since when] for each place in the air
var _reds: Array[Warn] = []
var _blue: Warn
var _sign: Node3D
var _big: Node3D ## the giant nut
var _mine: Node3D ## the nut over Coral's shield, and its empty outline
var _leaf: Node3D
var _flower: Node3D
var _fold := 1.0 ## 1: folded or not there
var _arrow: Node3D ## stuck in the leaf
var _stuck := 0.0
var _landed := [] ## host: which nuts have come down
var _pick := RandomNumberGenerator.new()


static func first() -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "hero": "", "seat": 1, "from": 1, "air": [], "has": false, "open": -1.0, "rally": 0, "tock": 0, "why": ""}


func _init() -> void:
	super()
	title = "King Nutkin"


func _make() -> BossRig:
	var r := KingNutkinRig.new()
	r.size = SIZE
	return r


func _build_bulk() -> void:
	var b := CylinderShape3D.new()
	b.radius = 0.95 * SIZE
	b.height = 3.0 * SIZE
	_bump(b, Vector3(0, 1.5 * SIZE, 0))


func helpless() -> bool: return state.mode == "dizzy" and _t > 0.4
func drowsy() -> bool: return state.mode == "home" and _t > 3.4
func rally_on() -> bool: return round_() == 2 and int(state.fails) < 3
## The leaf stands up in front of him.
func hidden() -> bool: return round_() > 0 and state.mode in ["throw", "laugh", "wind", "burst", "dizzy"] and level.clock > float(state.open)
static func seat_at(i: int) -> Vector3: return Vector3(SEATS[i], Y + TOP, BACK)
func gold_spot() -> Vector3: return rig.gold_at()


# --- Host: the rules -----------------------------------------------------------------------------

func steps(_delta: float) -> void:
	spot = seat_at(state.seat)
	_to_yaw = 0.0
	_land()
	match state.mode:
		"enter":
			if _time > 3.2:
				_throw()
		"throw":
			if _time > 0.6 + _flight() + 0.35:
				if state.has:
					_next("wind")
				else:
					_enter("laugh")
		"laugh":
			if _time > 1.3:
				_next("throw")
		"hop":
			var u := clampf((_time - 0.28) / 0.55, 0.0, 1.0)
			spot = seat_at(state.from).lerp(seat_at(state.seat), u) + Vector3(0, 10.0 * u * (1.0 - u), 0)
			if _time > 1.1:
				if state.has:
					_enter("wind")
				else:
					_throw()
		"wind":
			if _time > HOLD[round_()] * ease_():
				_burst()
		"burst":
			if _time > 2.5:
				_next("throw" if not state.has else "wind")
		"dizzy":
			var long: float = DIZZY[round_()] * ease_()
			if not state.has and not _coming(): # she has no nut and none is on its way
				long = 3.0
			if _time > long:
				_enter("laugh", {"fails": int(state.fails) + 1, "rally": 0, "why": "late" if state.has else ""})
		"hit":
			if _time > 2.0:
				if state.hp <= 0:
					_enter("home")
				else:
					_next("throw")
		"home":
			if _time > 5.0:
				_enter("asleep")


## In round one he hops to another stump in between, later he sits behind his leaf.
func _next(mode: String) -> void:
	var to: int = state.seat
	if round_() == 0:
		to = (int(state.seat) + _pick.randi_range(1, 2)) % 3
	elif to != 1:
		to = 1
	if to != state.seat:
		_enter("hop", {"from": state.seat, "seat": to})
	elif mode == "throw":
		_throw()
	else:
		_enter(mode)


func _flight() -> float: return 1.5 * ease_()


## A round nut is still on its way to her.
func _coming() -> bool: return state.air.any(func(n): return n[0] == ROUND and level.clock < float(n[4]))


## A round nut for Coral, if she has none, and from round two on a prickly one at Orange.
func _throw() -> void:
	if _coming(): # the one he has thrown back lands first; he comes here again in the next step
		return
	var out := []
	var t0 := level.clock + 0.6
	var red := Vector2.INF
	if round_() > 0:
		red = _flat(level.players.orange).clamp(ALL.position, ALL.end)
		out.append([PRICK, red.x, red.y, t0, t0 + _flight()])
	if not state.has:
		var c := _flat(level.players.coral)
		var to := c
		for i in 40: # a few steps away from her, and never in the red ring
			to = c + Vector2.RIGHT.rotated(_pick.randf() * TAU) * _pick.randf_range(1.8, 3.6)
			if _in_field(to) == to and (red == Vector2.INF or to.distance_to(red) > SPIKES + 1.9):
				break
			to = _in_field(to)
		if red != Vector2.INF and to.distance_to(red) < SPIKES + SQUARE + 0.3: # no room near her: then beside the red one
			var s := 3.5 if c.x > red.x else -3.5
			if absf(red.x + s - FIELD.get_center().x) > FIELD.size.x * 0.5:
				s = -s
			to = _in_field(Vector2(red.x + s, c.y))
		out.append([ROUND, to.x, to.y, t0, t0 + _flight()])
	_landed = []
	_enter("throw", {"air": out, "rally": 0, "why": ""})


func _burst() -> void:
	if _coming():
		return
	var t0 := level.clock + 0.75
	var out := []
	for at: Vector2 in [_flat(level.players.orange), _flat(level.players.coral), FIELD.get_center() + Vector2(_pick.randf_range(-4, 4), _pick.randf_range(-1, 1))]:
		var to := at.clamp(ALL.position, ALL.end)
		out.append([PRICK, to.x, to.y, t0, t0 + 1.35 * ease_()])
	_landed = []
	_enter("burst", {"air": out, "fails": int(state.fails) + 1, "why": "nut"})


## Nuts that come down now.
func _land() -> void:
	for i: int in state.air.size():
		var n: Array = state.air[i]
		if level.clock < n[4] or i in _landed:
			continue
		_landed.append(i)
		if n[0] == PRICK:
			for who: String in ["orange", "coral"]:
				if _place(who).distance_to(Vector2(n[1], n[2])) < SPIKES - 0.15:
					level.hurt(who, Vector3(n[1], Y, n[2]))
		elif _under(n):
			level.set_state(id, {"has": true})


## Coral stands where this round nut comes down.
func _under(n: Array) -> bool:
	var d := _place("coral") - Vector2(n[1], n[2])
	return maxf(absf(d.x), absf(d.y)) < SQUARE + 0.3 and not level.players.coral.down


## Where somebody is now; the place of a friend's explorer arrives a little late.
func _place(who: String) -> Vector2:
	var at := place_of(who)
	return Vector2(at.x, at.z)


static func _flat(p: Player) -> Vector2: return Vector2(p.global_position.x, p.global_position.z)
static func _in_field(p: Vector2) -> Vector2: return p.clamp(FIELD.position, FIELD.end)


## m: 0 crown, 1 giant nut, 2 flower, 3 leaf, 4 his belly
func struck_by(who: String, _tool: String, m: int) -> void:
	if not fighting() or state.mode == "home":
		return
	if who == "orange":
		if m == 2 and round_() > 0:
			level.set_state(id, {"open": level.clock + OPEN[round_()] + (3.0 if state.fails >= 3 else 0.0)})
		elif m == 1 and state.mode == "wind" and not hidden():
			_enter("dizzy", {"rally": 0})
		elif m in [3, 4]:
			level.set_state(id, {"tock": int(state.tock) + 1})
		return
	if not state.has:
		return
	if m == 0 and state.mode == "dizzy" and not hidden():
		if rally_on() and state.rally == 0: # dizzy as he is, he bats it back with his tail
			_landed = []
			level.set_state(id, {"has": false, "rally": 1, "air": [_back(0.45)]})
		else:
			score("hit", {"hero": who, "has": false, "rally": 0, "air": [], "open": -1.0})
	elif m in [3, 4]: # awake he catches it, laughs and throws it back
		_landed = []
		level.set_state(id, {"has": false, "air": state.air.filter(func(n): return n[4] > level.clock) + [_back(0.5)], "tock": int(state.tock) + 1})


func _back(wait: float) -> Array:
	var c := _flat(level.players.coral)
	var to := _in_field(c + Vector2.RIGHT.rotated(_pick.randf() * TAU) * _pick.randf_range(2.0, 3.4))
	return [ROUND, to.x, to.y, level.clock + wait, level.clock + wait + _flight()]


# --- Tools ---------------------------------------------------------------------------------------

func tool_mode(who: String) -> String: return "aim" if who == "orange" or state.has else ""


func tool_word(who: String) -> String:
	if state.mode in ["enter", "hit", "home"]:
		return ""
	return "SHOOT" if who == "orange" else ("BAT" if state.has else "")


func aim_spots(who: String) -> Array:
	if not fighting() or state.mode in ["enter", "hit", "home"]:
		return []
	var out := []
	var shut := hidden()
	if who == "orange":
		if round_() > 0 and (shut or state.mode == "dizzy"):
			out.append(["boss@2", FLOWER, 0.75])
		if state.mode == "wind" and not shut and _t > 0.4:
			out.append(["boss@1", _big.global_position, 0.95])
	elif not state.has:
		return []
	elif state.mode == "dizzy" and not shut:
		return [["boss@0", gold_spot(), 1.0]]
	if shut:
		out.append(["boss@3", LEAF + Vector3(0, 3.4, 0), 1.5])
	elif out.is_empty():
		out.append(["boss@4", heart(), 1.0])
	return out


func heart() -> Vector3: return spot + Vector3(0, 1.5 * SIZE, 0)


func look_first(who: String) -> Vector3:
	if who == "orange" and hidden():
		return LEAF + Vector3(-1.0, 2.4, 0)
	if who == "orange" and state.mode == "wind":
		return _big.global_position - Vector3(0, 0.8, 0)
	return heart()


## Coral bats her nut.
func shoot(who: String, from: Vector3, to: Vector3, land: Callable) -> bool:
	if who != "coral":
		return false
	Sfx.play("bash", 1.2, -2.0, from)
	Gear.bolt(level, from, to, _nut_boxes(ROUND), clampf(from.distance_to(to) / 20.0, 0.12, 0.5), land)
	return true


# --- For the explorers ---------------------------------------------------------------------------

func view(_p: Player, x: Vector3) -> Array:
	var dx := clampf((x.x - 63.5) * 0.12, -0.7, 0.7)
	return [Vector3(64.6 + dx, 54.2, -9.6), Vector3(64.6 + dx, 48.4, -27.0)]


func task(who: String) -> String:
	var o := who == "orange"
	match state.mode:
		"still":
			return "Somebody sleeps on the throne"
		"enter":
			return "His Majesty is awake"
		"throw", "hop":
			if state.has:
				return "Coral has a nut" if o else "Good catch! Keep it"
			return "Get out of red rings" if o else "Catch it in the blue square"
		"laugh":
			return "Too slow: he woke up" if state.why == "late" else "Missed! He laughs at you"
		"wind":
			if o:
				return "Shoot the flower first" if hidden() else "Shoot his giant nut!"
			return "Wait, Orange shoots his nut" if state.has else "You still need a nut"
		"burst":
			return "It bursts! Out of the rings"
		"dizzy":
			if o:
				return "Shoot the flower again!" if hidden() else "Now Coral has to hit the crown"
			if state.has:
				return "The leaf is in the way" if hidden() else "Bat your nut at the crown!"
			return "He bats it back, catch it!" if state.rally else "Catch a nut first"
	return "Got him!"


func hint(who: String) -> String:
	if who == "coral":
		return "Stand in the blue square and you catch the round nut by yourself. Keep it until he is dizzy, then aim at the crown and let go."
	return "Shoot the giant nut while he holds it up, then it falls on his own head. If a leaf hides him, shoot its flower first. The leaf stays folded only for a while."


func words(who: String) -> Array:
	if state.mode == "wind" and _t > 0.5:
		if who == "coral":
			return ["The flower first, then the big nut!" if hidden() else "Shoot the big nut!", "nutw%d" % round_()]
	if state.mode == "dizzy" and _t > 0.5 and who == "orange" and state.has and not hidden():
		return ["The crown is free!", "nutc%d" % round_()]
	return []


func plan(who: String, _lead: bool) -> Array:
	var shut := hidden()
	if who == "orange":
		if state.mode == "wind" and _t > 0.4:
			return ["aim", "boss@2"] if shut else ["aim", "boss@1"]
		if state.mode == "dizzy" and round_() > 0 and (shut or float(state.open) - level.clock < 1.2):
			return ["aim", "boss@2"]
		return ["go", Vector3(60.6, Y, -23.6), 1.2]
	for i: int in state.air.size():
		var n: Array = state.air[i]
		if n[0] == ROUND and not state.has and level.clock < float(n[4]) + 0.2:
			return ["go", Vector3(n[1], Y, n[2]), 0.3]
	if state.mode == "dizzy" and state.has and _t > 0.6:
		return ["wait"] if shut else ["aim", "boss@0"]
	return ["go", Vector3(66.4, Y, -24.6), 1.2]


func danger(who: String) -> Array:
	for w in _reds:
		var d := leave(w, who, 0.3)
		if not d.is_empty():
			return d
	return []


func parking() -> Array: return [["go", Vector3(60.6, Y, -24.0)], ["go", Vector3(66.4, Y, -24.6)], ["go", Vector3(63.6, Y, -26.4)]]
func stands() -> Array: return [Vector3(FIELD.position.x, Y, FIELD.end.y), Vector3(FIELD.end.x, Y, FIELD.end.y), Vector3(FIELD.end.x, Y, FIELD.position.y)]


# --- What everybody sees ------------------------------------------------------------------------------

func pose() -> String:
	match state.mode:
		"still", "asleep":
			return "nap"
		"enter":
			return "nap" if _t < 0.7 else ("squat" if _t < 1.0 else ("leap" if _t < 1.5 else ("land" if _t < 1.75 else "proud")))
		"throw":
			return "aim" if _t < 0.58 else ("throw" if _t < 1.05 else "stand")
		"laugh":
			return "proud"
		"hop":
			return "squat" if _t < 0.28 else ("leap" if _t < 0.80 else "land")
		"wind":
			return "big_nut"
		"burst":
			return "big_nut" if _t < 0.5 else ("throw" if _t < 1.1 else "proud")
		"dizzy":
			return "swat" if state.rally == 1 and not state.has and level.clock < float(state.air[0][3]) + 0.25 else "dizzy"
		"hit":
			return "crown_hit" if _t < 1.0 else "stand"
		"home":
			return "stand" if _t < 0.5 else ("grope" if _t < 2.0 else ("bow" if _t < 3.3 else "nap"))
	return "stand"


func changed(old: Dictionary, instant: bool) -> void:
	if instant:
		_fold = 1.0 if not hidden() else 0.0
		if state.mode in ["home", "asleep"]:
			_crown(true)
		return
	if int(state.tock) > int(old.get("tock", 0)):
		if hidden():
			if state.has == old.get("has", false): # an arrow, not Coral's nut
				_stuck = 2.6
				Sfx.play("arrow_hit", 0.9, 0.0, LEAF + Vector3(0, 3, 0))
			Sfx.play("leaves", 1.2, -4.0, LEAF)
		else:
			Sfx.play("tock", 0.8, 0.0, heart())
			Sfx.play("king_ha", 1.0, 0.0, spot)
			rig.knock("helmet", 6.0)
			rig.knock("nod", -3.0)
	if state.has and not old.get("has", false):
		var c: Player = level.players.coral
		Sfx.play("catch", 1.0, 2.0, c.global_position)
		Fx.sparkle(level, c.global_position + Vector3(0, 1.8, 0), Color(0.45, 0.75, 1.0), 24)
		c.avatar.kick(-3.0)
	if float(state.open) > float(old.get("open", -1.0)):
		Sfx.play("leaves", 0.8, 3.0, LEAF)
		Sfx.play("mushroom", 1.3, -4.0, FLOWER)
		Fx.sparkle(level, FLOWER, Color(1.0, 0.6, 0.85), 26)
	if int(state.rally) == 1 and int(old.get("rally", 0)) == 0 and state.mode == "dizzy":
		rig.knock("tail", 14.0)
		Sfx.play("whoosh", 0.9, 2.0, spot)
		level.toast.emit("He bats it back! Catch it again")
	if old.get("mode", "") == state.mode:
		return
	match state.mode:
		"hop":
			Sfx.play("leap", 0.7, 0.0, spot)
		"wind":
			Sfx.play("king_chatter", 0.95, 2.0, spot)
			Sfx.play("crate", 0.7, -6.0, spot)
		"dizzy":
			Sfx.play("nut", 0.8, 0.0, spot + Vector3(0, 5, 0))
		"throw":
			if round_() == 1 and state.fails == 0 and old.get("mode", "") in ["hit", "hop"]:
				level.toast.emit("He hides! Shoot the flower to fold the leaf")
				Sfx.play("leaves", 0.7, 4.0, LEAF)
		"hit":
			ring()
			Sfx.play("king_yelp", 1.0, 3.0, spot)
		"home":
			_crown(false)


func moments() -> void:
	match state.mode:
		"enter":
			if cue(0.72, "up"):
				Sfx.play("king_chatter", 1.1, 1.0, spot)
			if cue(1.52, "land"):
				_thump(0.8)
			for i in 3:
				if cue(1.95 + i * 0.22, "ha%d" % i):
					_laugh(i)
		"laugh":
			for i in 4:
				if cue(0.15 + i * 0.22, "ha%d" % i):
					_laugh(i)
		"throw":
			for i: int in state.air.size():
				if cue(0.58 + i * 0.05, "go%d" % i):
					Sfx.play("whoosh", 1.2, -2.0, spot)
					rig.knock("hop", 2.0)
		"hop":
			if cue(0.84, "land"):
				_thump(0.7)
		"wind":
			for i in 3:
				if cue(0.9 + i * 1.2, "brag%d" % i):
					_laugh(i)
		"burst":
			if cue(0.5, "bang"):
				StormFx.debris(level, spot + Vector3(0, 4.0 * SIZE * 0.8, 0.5), 26, 7.0)
				Sfx.play("shatter", 0.7, 0.0, spot)
				level.shake(0.2)
		"dizzy":
			if cue(0.24, "bonk"):
				Sfx.play("bonk", 1.0, 3.0, spot)
				Sfx.play("king_yelp", 1.2, -4.0, spot)
				rig.knock("helmet", 12.0)
				rig.knock("squash", -4.5)
				rig.knock("nod", 7.0)
				level.shake(0.25)
				StormFx.burst(level, spot + Vector3(0, 2.7 * SIZE, 0.4), [Color(1.3, 0.95, 0.45), Color(1.0, 0.7, 0.35)], 24, 2.8, 0.16)
		"home":
			if cue(2.1, "bow"):
				Sfx.play("cloth", 0.7, 0.0, spot)
				Sfx.play("king_oh", 1.0, 2.0, spot)


func _laugh(i: int) -> void:
	Sfx.play("king_ha", 1.08 - 0.05 * i, 1.0, spot)
	rig.knock("hop", 2.6)
	rig.knock("nod", -2.0 if i % 2 else 2.0)


func _thump(k: float) -> void:
	var at := Vector3(SEATS[state.seat], Y + TOP, BACK + 0.6)
	rig.thump(k)
	StormFx.wave(level, at, 2.4, 0.5, [Color(0.55, 0.40, 0.26), Color(0.45, 0.70, 0.22)])
	Sfx.play("timber", 1.1, -2.0, at)
	level.shake(0.18)


func shows(delta: float) -> void:
	rig.gaze = level.players["coral" if state.mode in ["throw", "dizzy"] else "orange"].global_position + Vector3(0, 1.2, 0) if state.mode not in ["still", "asleep", "home", "dizzy"] else Vector3.INF
	# nuts in the air, and where they will land
	var b := 0
	var r := 0
	_blue.fill(-1.0)
	_sign.visible = false
	for w in _reds:
		w.fill(-1.0)
	for i in _nuts.size():
		var n: Array = state.air[i] if i < state.air.size() else []
		var on := not n.is_empty() and level.clock < float(n[4]) + 0.05
		var u := clampf((level.clock - float(n[3])) / (float(n[4]) - float(n[3])), 0.0, 1.0) if on else 0.0
		for k in 2:
			(_nuts[i][k] as Node3D).visible = on and int(n[0]) == k and level.clock > float(n[3]) - 0.55
		if not on:
			continue
		var to := Vector3(n[1], Y, n[2])
		var hand := rig.at_bone("HandR", Vector3(0, -0.25, 0.15))
		if level.clock < float(n[3]) or _nuts[i][3] != n[3]: # or this phone hears of it when it is already in the air
			_nuts[i][2] = hand
			_nuts[i][3] = n[3]
		var at := (_nuts[i][2] as Vector3).lerp(to + Vector3(0, 0.4, 0), u) + Vector3(0, 11.0 * u * (1.0 - u), 0)
		var node: Node3D = _nuts[i][int(n[0])]
		node.global_position = at if u > 0.0 else hand
		node.rotation = Vector3(u * 9.0, u * 3.0, 0)
		if int(n[0]) == PRICK:
			_reds[r].put(to + Vector3(0, 0.01 * r, 0))
			_reds[r].fill(clampf((level.clock - float(n[3]) + 0.45) / (float(n[4]) - float(n[3]) + 0.45), 0.0, 1.0))
			r += 1
			if u >= 1.0 and not _cues.has("prick%d" % i):
				_cues["prick%d" % i] = true
				StormFx.burst(level, to + Vector3(0, 0.3, 0), [Color(0.55, 0.85, 0.25), Color(0.35, 0.60, 0.18)], 22, 2.6, 0.16)
				StormFx.debris(level, to, 10, 5.0)
				Sfx.play("nut", 0.6, 3.0, to)
				level.shake(0.12)
		else:
			_blue.put(to - Vector3(0, 0, SQUARE))
			_blue.fill(0.0)
			_sign.visible = true
			_sign.global_position = to + Vector3(0, 1.9 + sin(_t * 5.0) * 0.12, 0)
			_sign.rotation.y += delta * 1.8
			b += 1
			if u >= 1.0 and not state.has and not _under(n) and not _cues.has("lost%d" % i):
				_cues["lost%d" % i] = true
				Sfx.play("nut", 1.2, 0.0, to)
				Fx.dust(level, to, 8)
	# the nut Coral has, or the outline of the one she needs
	var c: Player = level.players.coral
	_mine.visible = fighting() and state.mode not in ["enter", "home", "hit"]
	if _mine.visible:
		_mine.global_position = c.global_position + Vector3(0, 2.75 + sin(_t * 3.4) * 0.08, 0)
		_mine.rotation.y += delta * 1.5
		(_mine.get_child(0) as Node3D).visible = state.has
		(_mine.get_child(1) as Node3D).visible = not state.has
	# the giant nut in his paws, falling on his helmet, or thrown up and bursting
	var hands := (rig.at_bone("HandL", Vector3(0, -0.2, 0.1)) + rig.at_bone("HandR", Vector3(0, -0.2, 0.1))) * 0.5
	_big.visible = state.mode == "wind" or state.mode == "dizzy" and _t < 0.9 or state.mode == "burst" and _t < 0.5
	if _big.visible:
		var up := hands + Vector3(0, 0.80, 0.0)
		var head := rig.at_bone("Helmet") + Vector3(0, 0.9, 0.1)
		match state.mode:
			"wind":
				_big.global_position = up
				_big.scale = Vector3.ONE * minf(_t * 3.0, 1.0)
				_big.rotation = Vector3(0, sin(_t * 1.4) * 0.5, sin(_t * 2.2) * 0.10)
			"dizzy":
				var u := minf(_t / 0.24, 1.0)
				_big.global_position = up.lerp(head, u * u) if _t < 0.24 else head + Vector3((_t - 0.24) * 5.0, 1.6 * (_t - 0.24) - 9.0 * (_t - 0.24) * (_t - 0.24), 1.0 * (_t - 0.24))
				_big.rotation.z = -_t * 4.0
			"burst":
				_big.global_position = up + Vector3(0, _t * 3.4, 0)
	# the leaf
	var want := 0.0 if hidden() else 1.0
	_fold = move_toward(_fold, want, delta * (3.4 if want > _fold else 2.0))
	var there: bool = round_() > 0 and fighting() and state.mode != "enter"
	_leaf.visible = there or _fold < 1.0
	_leaf.scale = Vector3(1.0 + 0.25 * _fold, lerpf(1.0, 0.10, smoothstep(0.0, 1.0, _fold)), 1.0 + 1.2 * _fold)
	_leaf.rotation.x = 0.05 * sin(_t * 1.3) + 0.25 * sin(PI * _fold)
	_leaf.rotation.z = 0.03 * sin(_t * 1.7)
	_flower.visible = there
	var wink: bool = hidden() and state.mode in ["wind", "dizzy"]
	_flower.scale = Vector3.ONE * (1.0 + (0.16 * sin(_t * 9.0) if wink else 0.04 * sin(_t * 2.0)))
	_flower.rotation.z = sin(_t * 1.1) * 0.08
	_stuck -= delta
	_arrow.visible = _stuck > 0.0 and _fold < 0.1
	_arrow.rotation = Vector3(0, PI, sin(_stuck * 40.0) * 0.06 * clampf(_stuck - 1.6, 0.0, 1.0))


## The crown flies onto Coral's head and stays there.
func _crown(instant: bool) -> void:
	rig.gold_off = true
	if is_instance_valid(_prize):
		_prize.queue_free()
	var c: Player = level.players.coral
	var worn := c.avatar.wear(Vox.node(_crown_boxes(), 0.015), Transform3D(Basis().scaled(Vector3.ONE * 0.62), Vector3(0, 0.62, 0)))
	_prize = worn
	if instant:
		return
	worn.visible = false
	var fly := Vox.node(_crown_boxes(), 0.02)
	fly.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(fly)
	var a := rig.gold_at()
	fly.global_position = a
	Sfx.play("crown_fly", 1.0, 2.0, a)
	var way := func(u: float):
		var to := c.global_position + Vector3(0, 2.0, 0)
		fly.global_position = a.lerp(to, u) + Vector3(0, 10.0 * u * (1.0 - u), 0)
		fly.rotation = Vector3(TAU * 2.0, TAU, 0) * (1.0 - u)
		fly.scale = Vector3.ONE * lerpf(1.3, 0.62, u)
	var t := fly.create_tween()
	t.tween_method(way, 0.0, 1.0, 1.4)
	t.tween_callback(func():
		fly.queue_free()
		if is_instance_valid(worn):
			worn.visible = true
		Sfx.play("crown_land", 1.0, 2.0, c.global_position)
		Fx.sparkle(level, c.global_position + Vector3(0, 2.0, 0), Color(1.0, 0.86, 0.40), 34))


# --- Building ------------------------------------------------------------------------------------

func _build() -> void:
	_pick.seed = level.world_seed * 7 + 5
	rig.on_step = func(_n: int, p: Vector3, k: float): Sfx.play("step_wood", randf_range(0.7, 0.85), -8.0 + k * 3.0, p)
	for i in 3: # the stumps
		var b := []
		var wood := Color(0.50, 0.34, 0.21)
		for k in 14:
			var a := TAU * k / 14.0
			b.append([Vector3(cos(a) * 1.62, 0.36 + 0.05 * (k % 3), sin(a) * 1.62), Vector3(0.95, 0.72 + 0.10 * (k % 3), 0.95), wood.darkened(0.06 * (k % 3))])
		b.append([Vector3(0, 0.40, 0), Vector3(2.9, 0.80, 2.9), Color(0.80, 0.62, 0.40)])
		for q: float in [2.2, 1.5, 0.8]:
			b.append([Vector3(0, 0.805 + (2.4 - q) * 0.002, 0), Vector3(q, 0.012, q), Color(0.70, 0.50, 0.30) if q != 1.5 else Color(0.84, 0.67, 0.45)])
		var n := Vox.node(b, 0.05)
		n.position = Vector3(SEATS[i], Y, BACK)
		add_child(n)
		var s := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var q := CylinderShape3D.new()
		q.radius = 1.9
		q.height = TOP
		c.shape = q
		s.add_child(c)
		s.position = Vector3(SEATS[i], Y + TOP * 0.5, BACK)
		add_child(s)
	var g := Color(0.36, 0.66, 0.18)
	var l := []
	for y in 13: # the leaf: broad below the middle, pointed on top
		var u := y / 12.0
		var w: float = [0.45, 1.25, 2.0, 2.5, 2.8, 2.9, 2.85, 2.65, 2.35, 1.95, 1.45, 0.85, 0.3][y]
		for s: float in [-1.0, 1.0]:
			l.append([Vector3(s * w * 0.5, 0.35 + y * 0.46, 0.12 * absf(sin(u * 3.0))), Vector3(maxf(w, 0.2), 0.48, 0.22), g.lightened(0.05 * (y % 2) + 0.07 * u)])
			if y % 3 == 1 and w > 0.6:
				l.append([Vector3(s * w * 0.5, 0.42 + y * 0.46, 0.27), Vector3(w * 0.82, 0.10, 0.06), g.lightened(0.38)])
		l.append([Vector3(0, 0.35 + y * 0.46, 0.20), Vector3(0.20, 0.48, 0.26), g.lightened(0.45)])
	_leaf = Vox.node(l, 0.03)
	_leaf.position = LEAF
	add_child(_leaf)
	_flower = Node3D.new()
	var f := [[Vector3(0, -0.75, 0), Vector3(0.14, 1.5, 0.14), g.darkened(0.1)], [Vector3(0.22, -0.9, 0), Vector3(0.40, 0.10, 0.22), g], [Vector3(0, 0, 0.12), Vector3(0.34, 0.34, 0.20), Color(1.0, 0.84, 0.25), true]]
	for k in 6:
		var a := TAU * k / 6.0
		f.append([Vector3(cos(a) * 0.40, sin(a) * 0.40, 0), Vector3(0.38, 0.38, 0.16), Color(1.0, 0.45, 0.72) if k % 2 else Color(1.0, 0.62, 0.84)])
	_flower.add_child(Vox.node(f, 0.03))
	_flower.position = FLOWER
	add_child(_flower)
	_arrow = Vox.node(Gear.ARROW, 0.01)
	_arrow.position = LEAF + Vector3(0.6, 3.2, 0.5)
	_arrow.visible = false
	add_child(_arrow)
	for i in 3:
		_reds.append(red(Warn.ring(SPIKES)))
	_blue = red(Warn.lane(SQUARE, SQUARE * 2.0).cool())
	_sign = Vox.node(Gear.boxes("shield", "coral").map(func(q): return [q[0], q[1], Color(0.30, 0.62, 1.0) if q[2] == Props.who_color("coral") else q[2]]), 0.02)
	_sign.scale = Vector3.ONE * 1.15
	loose(_sign)
	for i in 4:
		var both := []
		for k in 2:
			both.append(loose(Vox.node(_nut_boxes(k), 0.03)))
		_nuts.append(both + [Vector3.ZERO, -1.0])
	_big = Vox.node(_nut_boxes(ROUND).map(func(q): return [(q[0] as Vector3) * 2.7, (q[1] as Vector3) * 2.7, q[2]]), 0.05)
	loose(_big)
	_mine = Node3D.new()
	_mine.add_child(Vox.node(_nut_boxes(ROUND), 0.03))
	var o := []
	for k in 10: # an empty outline
		var a := TAU * k / 10.0
		o.append([Vector3(cos(a) * 0.30, sin(a) * 0.36, 0), Vector3(0.12, 0.12, 0.06), Color(0.75, 0.88, 1.0), k % 2 == 0])
	_mine.add_child(Vox.node(o, 0.0))
	loose(_mine)


static func _nut_boxes(kind_: int) -> Array:
	if kind_ == ROUND:
		var n := Color(0.72, 0.44, 0.20)
		return [[Vector3(0, -0.05, 0), Vector3(0.46, 0.42, 0.46), n], [Vector3(0, -0.05, 0), Vector3(0.54, 0.28, 0.54), n], [Vector3(0, -0.28, 0), Vector3(0.24, 0.14, 0.24), n.lightened(0.15)], [Vector3(0, 0.18, 0), Vector3(0.58, 0.18, 0.58), Color(0.46, 0.28, 0.14)], [Vector3(0, 0.30, 0), Vector3(0.40, 0.12, 0.40), Color(0.52, 0.33, 0.17)], [Vector3(0, 0.42, 0), Vector3(0.10, 0.16, 0.10), Color(0.38, 0.24, 0.12)]]
	var c := Color(0.50, 0.78, 0.22)
	var b := [[Vector3.ZERO, Vector3(0.50, 0.50, 0.50), c]]
	for d: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		b.append([d * 0.36, Vector3(0.13, 0.13, 0.13) + d.abs() * 0.20, Color(0.92, 0.96, 0.62)])
		b.append([(d + Vector3(d.y, d.z, d.x) * 0.9) * 0.24, Vector3(0.14, 0.14, 0.14), Color(0.36, 0.60, 0.16)])
	return b


static func _crown_boxes() -> Array:
	var g := Color(1.0, 0.78, 0.22)
	var b := [[Vector3(0, 0, 0), Vector3(0.74, 0.16, 0.74), g]]
	for k in 8:
		var a := TAU * k / 8.0
		b.append([Vector3(cos(a) * 0.32, 0.18, sin(a) * 0.32), Vector3(0.16, 0.24 if k % 2 else 0.36, 0.16), g.lightened(0.12 * (k % 2))])
	b.append([Vector3(0, 0.02, 0.38), Vector3(0.14, 0.14, 0.05), Color(0.95, 0.25, 0.35), true])
	return b
