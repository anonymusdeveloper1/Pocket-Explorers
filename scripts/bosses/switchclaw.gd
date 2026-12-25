class_name Switchclaw
extends Boss
## The boss of Switchworks, a copper crab in the hall behind the dials. You beat it by passing the
## current on: it sits in a lever as long as somebody holds it, and jumps to the next one when the
## other explorer holds that. The board on the wall shows the whole chain; its last link is the
## golden switch on the crab's back. Whoever lets go too early kills the current, and whoever holds
## on too long gets the spark that the crab sends back through the cable.

const X := [94.9, 99.5, 104.1] ## the three levers
const Z := 3.4
const HOME := Vector3(99.5, 1.0, -5.78)
const FENCE := -1.2
const SIZE := 1.3
const AT := [97.35, 101.95, 101.9] ## where it stands to pinch each cable, the last one with its small claw
const CABLE := [-3.2, 2.6] ## from where to where the spark runs
const LIMIT := [5.0, 4.2, 3.6] ## seconds until the spark arrives
const LAST := [5.6, 5.1, 4.6] ## the same while the golden switch can be thrown
const PINCH := 1.3 ## so long the spark runs, and so long you see it coming
const GOLD := 3 ## the last link of every chain
const NAMES := ["red", "yellow", "blue", "golden"]
const GLYPH := [3, 0, 4, 5]
const COLS := [Color(0.95, 0.24, 0.18), Color(1.0, 0.78, 0.14), Color(0.20, 0.48, 0.98), Color(1.0, 0.70, 0.16)]
const BURN := [Color(0.95, 0.16, 0.10), Color(0.92, 0.66, 0.06), Color(0.10, 0.36, 0.95), Color(1.0, 0.56, 0.05)] ## the same as light
const BOARD := 6.5 ## how high the lamps hang
const BOX := Vector3(108.4, 3.5, -7.66) ## the switch box on the wall

var chains: Array = [] ## one for every round
var _lamps: Array = []
var _shown: Array = [] ## the chain the lamps show
var _spark: Node3D
var _glow: Node3D ## the current in a lever
var _hint: Node3D ## round one: an arrow over the next lever
var _hall: Array[Node3D] = [] ## lamps of the hall, bright in the end
var _arc := 0.0
var _crackle := 0.0


static func first() -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "chain": [0, 1, 2, GOLD], "k": 0, "spark": -1.0, "jump": 0.0, "why": "", "hero": ""}


## Which colours come is drawn when the level is built. Round one: all three. Round two: back to the
## first, with one long run. Round three: it comes straight back, so somebody has to stay.
static func draw_chains(r: RandomNumberGenerator) -> Array:
	var all := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
	var a: Array = all[r.randi_range(0, 5)]
	var b: Array = [all[0], all[1], all[4], all[5]][r.randi_range(0, 3)]
	var c: Array = all[r.randi_range(0, 5)]
	return [a + [GOLD], b + [b[0], GOLD], [c[0], c[1], c[0], c[2], c[1], c[0], GOLD]]


func _init() -> void:
	super()
	title = "Switchclaw"


func _make() -> BossRig:
	var r := SwitchclawRig.new()
	r.size = SIZE
	return r


func _build_bulk() -> void:
	var b := BoxShape3D.new()
	b.size = Vector3(4.0, 3.2, 2.7) * SIZE
	_bump(b, Vector3(0, 1.6 * SIZE, 0))
	_bump_bone("BigArm", 0.50)
	_bump_bone("BigHand", 0.72)
	_bump_bone("BigFinger", 0.55)
	_bump_bone("BigFinger", 0.42, Vector3(0, 0, 0.50))
	_bump_bone("SmallArm", 0.42)
	_bump_bone("SmallHand", 0.55)
	_bump_bone("SmallFinger", 0.42)
	_bump_bone("SmallFinger", 0.34, Vector3(0, 0, 0.45))
	for s: String in ["1L", "2L", "3L", "1R", "2R", "3R"]:
		_bump_bone("Foot" + s, 0.40, Vector3(0.22 if s.ends_with("L") else -0.22, 0.20, 0))


func lever(i: int) -> Part: return level.parts["sc%d" % i]
func by(i: int) -> String: return lever(i).state.by
func helpless() -> bool: return state.mode == "out"
func drowsy() -> bool: return state.mode == "home" and _t > 1.9
## The lever the current is in, or -1.
func current() -> int: return state.chain[state.k - 1] if state.k > 0 and state.mode in ["live", "out"] else -1
## Seconds until the spark arrives.
func left() -> float: return float(state.spark) - level.clock if state.spark > 0.0 else 99.0


# --- Host: the rules -----------------------------------------------------------------------------

func steps(delta: float) -> void:
	match state.mode:
		"enter":
			if _time > 2.6:
				_show()
		"show":
			if _time > 0.45 * state.chain.size() + 0.35:
				_enter("live", {"k": 0, "spark": -1.0})
		"live":
			_relay()
		"out": # the one at the last lever hangs on until the other has thrown the switch
			var c := current()
			if by(c) == "":
				_fail("early" if left() > 0.4 else "late")
			elif left() < -0.2:
				level.hurt(by(c), Vector3(X[c], 1.0, Z - 1.0))
				_fail("spark")
		"laugh":
			if _time > 2.1:
				_show()
		"hit":
			if _time > 1.7:
				if state.hp <= 0:
					_enter("home")
				else:
					_show()
		"home":
			if _time > 3.4:
				_enter("asleep")
	var want := HOME
	if state.mode in ["live", "out"] and state.k > 0:
		want.x = AT[current()]
	if state.mode == "out" and _time > 0.45:
		want.z += 1.68 # he stumbles toward you, so the switch can be reached
	spot.x = move_toward(spot.x, want.x, 5.0 * delta * (0.0 if state.mode == "out" else 1.0))
	spot.z = move_toward(spot.z, want.z, 3.4 * delta)


## The chain of this round. After every third failed try it loses its first lamp, down to three
## levers and the gold.
static func shorter(chain: Array, fails: int) -> Array:
	return chain.slice(clampi(fails / 3, 0, chain.size() - 4))


func _show() -> void:
	_enter("show", {"chain": shorter(chains[round_()], state.fails), "k": 0, "spark": -1.0, "why": ""})


func _relay() -> void:
	var k: int = state.k
	var ch: Array = state.chain
	if k == 0:
		if by(ch[0]) != "":
			_light(1)
		return
	var h := by(ch[k - 1])
	if by(ch[k]) not in ["", h] and (h == "" or level.clock - float(state.jump) > 0.5): # the friend has the next one
		_light(k + 1)
	elif h == "":
		_fail("early" if left() > 0.4 else "late")
	elif left() < -0.2: # a phone that lets go a little late is forgiven
		level.hurt(h, Vector3(X[ch[k - 1]], 1.0, Z - 1.0))
		_fail("spark")


## The current has reached link n.
func _light(n: int) -> void:
	var more := {"k": n, "jump": level.clock, "spark": level.clock + LIMIT[round_()] * ease_()}
	if state.chain[n] == GOLD:
		more.spark = level.clock + LAST[round_()] * ease_()
		_enter("out", more)
	else:
		level.set_state(id, more)


func _fail(why: String) -> void:
	_enter("laugh", {"fails": int(state.fails) + 1, "why": why, "spark": -1.0})
	_open_hands()


func _open_hands() -> void:
	for i in 3:
		if by(i) != "":
			level.set_state("sc%d" % i, {"by": ""})


func grip_word(who: String, _id: String) -> String: return "FLIP" if state.mode == "out" and _t > 0.5 and by(current()) != who else ""


func gripped(who: String, _id: String) -> void:
	if state.mode == "out" and by(current()) not in ["", who]:
		score("hit", {"spark": -1.0, "hero": who})
		_open_hands()


func grip_at() -> Vector3: return Vector3(rig.gold_at().x, HOME.y, FENCE + 0.62)


# --- For the explorers ---------------------------------------------------------------------------

func view(_p: Player, x: Vector3) -> Array:
	var dx := 0.55 + clampf((x.x - HOME.x) * 0.14, -0.8, 0.8) # the levers stay between the stick and the buttons
	return [Vector3(HOME.x + dx, 9.7, 15.4), Vector3(HOME.x + dx, 3.45, -1.6)]


func task(who: String) -> String:
	var ch: Array = state.chain
	match state.mode:
		"live":
			if state.k == 0:
				return "Hold the %s lever to begin" % NAMES[ch[0]]
			return "Hold on! Then comes %s" % NAMES[ch[state.k]] if by(current()) == who else "Now the %s lever!" % NAMES[ch[state.k]]
		"out":
			return "Hold on, your friend has the gold!" if by(current()) == who else "Flip the golden switch!"
		"laugh":
			return {"spark": "Too long: the spark came through", "late": "Too slow: the spark was there first"}.get(state.why, "Let go too early")
		"show":
			return "Look: the lamps on the wall"
		"hit", "home":
			return "Got him!"
	return "Something wakes up"


func hint(_who: String) -> String:
	return "The lamps on the wall show the way of the current. Hold a lever until your friend holds the next one, then run to the one after that. Say out loud when you let go."


func plan(who: String, lead_: bool) -> Array:
	var ch: Array = state.chain
	var mate := level.other(who)
	if state.mode == "show" or state.mode == "live" and state.k == 0:
		if lead_:
			return ["hold" if state.mode == "live" else "near", "sc%d" % ch[0]]
		if by(ch[0]) == mate:
			return ["hold", "sc%d" % ch[1]]
		var m: Vector3 = level.players[mate].global_position
		if state.mode == "live" and _t > 2.5 and absf(m.x - X[ch[1]]) < 1.6 and m.z > 2.0: # you have taken the second one, so it begins
			return ["hold", "sc%d" % ch[0]]
		return ["near", "sc%d" % ch[1]]
	if state.mode == "live":
		if by(current()) == who and left() < 0.15 and by(ch[state.k]) == "": # too late, so at least it keeps its heart
			return ["free"]
		return ["hold", "sc%d" % (current() if by(current()) == who else ch[state.k])]
	if state.mode == "out":
		return ["hold", "sc%d" % current()] if by(current()) == who else ["press", "boss_gold"]
	return ["wait"]


func words(who: String) -> Array:
	if state.mode == "live" and state.k == 0 and _t > 0.6:
		return ["You begin! I take the %s one after you" % NAMES[state.chain[1]], "crab%d" % round_()]
	if state.mode == "live" and state.k > 0 and by(current()) == who and by(state.chain[state.k]) == "" and state.k > 1 and state.chain[state.k - 2] == state.chain[state.k]:
		return ["Stay there, it comes back to you!", "crabstay"]
	if state.mode == "laugh" and shorter(chains[round_()], state.fails).size() < state.chain.size():
		return ["Next time the way is one lever shorter", "crabshort%d" % round_()]
	return []


## Where somebody could stand or hold on without thinking: none of it may ever be enough.
func parking() -> Array: return [["hold", "sc0"], ["hold", "sc1"], ["hold", "sc2"], ["go", Vector3(99.5, 1, -0.6)]]


# --- What everybody sees ------------------------------------------------------------------------------

func pose() -> String:
	match state.mode:
		"still", "asleep", "home":
			return "sleep"
		"enter":
			return "sleep" if _t < 0.6 else ("rise" if _t < 1.9 else "stand")
		"live":
			var s := "_s" if current() == 2 else ""
			if state.k > 0 and left() < PINCH + 0.62 and left() > PINCH:
				return "pinch_up" + s
			if state.k > 0 and left() <= PINCH and left() > 0.25:
				return "pinch" + s
		"laugh":
			return "rise"
		"out":
			return "shock" if _t < 0.5 else "fold"
		"hit":
			return "fold_hit" if _t < 0.9 or state.hp <= 0 else "stand"
	return "walk" if absf(_v_seen) > 0.6 else "stand"


var _x_seen := 0.0
var _v_seen := 0.0


func changed(old: Dictionary, instant: bool) -> void:
	if state.chain != _shown:
		_lamp_row()
	if instant:
		var beaten: bool = state.mode in ["home", "asleep"]
		if beaten and level.parts.has("boss_fence"):
			give(_switch(), BOX, Vector3(PI * 0.5, 0, 0), true, _lights)
		elif not beaten:
			_lights(false, false)
		return
	if int(state.k) > int(old.get("k", 0)) and state.mode in ["live", "out"]: # the current jumps
		var to := _handle(current())
		if state.k > 1:
			StormFx.bolt(level, _handle(state.chain[state.k - 2]), to, 0.11, 2, 4, _hot(current()))
		StormFx.glare(level, to, COLS[current()], 3.0, 6.0, 0.3)
		Sfx.play("zap", 0.9 + 0.06 * state.k, 3.0, to)
		Sfx.play("light_on", 0.85 + 0.08 * state.k, 0.0, to)
		if state.mode == "live":
			level.shake(0.05)
	if old.get("mode", "") == state.mode:
		return
	match state.mode:
		"enter":
			level.shake(0.2)
			Sfx.play("lever_off", 0.6, 3.0, spot)
		"laugh":
			for i in 6:
				StormFx.bolt(level, spot + Vector3(0, 2.4, 1), spot + Vector3(randf_range(-3, 3), randf_range(0.2, 3.5), 2), 0.06, 1, 2)
			Sfx.play("light_off", 0.8, 2.0, spot)
			if state.why == "spark":
				level.shake(0.3)
		"out":
			Sfx.play("thunder", 1.5, -2.0, spot)
			level.shake(0.25)
			if round_() == 0:
				level.toast.emit("Short circuit! Hold on, and flip the golden switch")
		"hit":
			ring()
			Sfx.play("lever_on", 0.7, 4.0, spot)
			Sfx.play("light_off", 0.6, 3.0, spot)
		"home":
			give(_switch(), BOX, Vector3(PI * 0.5, 0, 0), false, _lights)


func _hot(i: int) -> Color: return Color(COLS[i].r * 1.8, COLS[i].g * 1.8, COLS[i].b * 1.8)
func _handle(i: int) -> Vector3: return Vector3(X[i], 1.95, Z)


func moments() -> void:
	match state.mode:
		"enter":
			for i in 3:
				if cue(0.3 + i * 0.28, "flicker%d" % i):
					Sfx.play("zap", 0.7 + i * 0.1, -2.0, spot)
					rig.knock("bulb", 5.0 if i % 2 else -5.0)
			for i in 3:
				if cue(1.0 + i * 0.26, "snap%d" % i):
					_snap()
			if cue(0.95, "roar"):
				Sfx.play("growl", 0.55, 5.0, spot)
				level.shake(0.3)
		"show":
			for i: int in state.chain.size():
				if cue(0.2 + i * 0.45, "lamp%d" % i):
					Sfx.play("light_on", 0.8 + i * 0.09, -3.0, Vector3(HOME.x, BOARD, -7))
		"live":
			if state.k > 0 and left() < PINCH and not _cues.has("pinch%d" % state.k):
				_cues["pinch%d" % state.k] = true
				var c := Vector3(X[current()], 1.1, CABLE[0])
				Sfx.play("clang", 0.8, 4.0, c)
				StormFx.burst(level, c, [Color(2.0, 0.5, 0.3), Color(1.8, 1.2, 0.4)], 18, 2.2, 0.12)
				rig.thump(0.5)
		"laugh":
			for i in 5:
				if cue(0.25 + i * 0.24, "snap%d" % i):
					_snap()
		"out":
			if cue(0.95, "fall"):
				rig.thump(0.9)
				Sfx.play("eagle_slam", 1.25, -2.0, spot)
				Fx.dust(level, spot + Vector3(0, 0, 1.2), 16)
		"hit":
			if state.hp > 0 and cue(1.0, "up"):
				Sfx.play("charge", 0.7, -4.0, spot)


func _snap() -> void:
	rig.knock("open", 9.0)
	rig.knock("snap", 9.0)
	Sfx.play("clang", randf_range(1.5, 1.8), -4.0, spot + Vector3(0, 2, 2))


func shows(delta: float) -> void:
	_v_seen = lerpf(_v_seen, (spot.x - _x_seen) / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	_x_seen = spot.x
	rig.gaze = Vector3.INF
	var cur := current()
	if cur >= 0 and state.mode == "live":
		rig.gaze = _handle(cur)
	rig.charge = clampf(1.0 - (left() - PINCH) / 2.0, 0.0, 1.0) if cur >= 0 and state.mode == "live" else move_toward(rig.charge, 0.0, delta * 3.0)
	# the board on the wall
	var n: int = state.k if state.mode in ["live", "out", "hit"] else 0
	for i in _lamps.size():
		var on: bool = i < n or state.mode == "hit" or state.mode == "show" and _t > 0.2 + i * 0.45 and _t < 0.65 + i * 0.45 or state.mode == "out" and i == _lamps.size() - 1 and fmod(_t, 0.4) < 0.24
		if state.mode == "home":
			on = fmod(_t * 6.0 + i, 3.0) < 1.5
		(_lamps[i][0] as Node3D).visible = not on
		(_lamps[i][1] as Node3D).visible = on
	# the current in its lever
	_glow.visible = cur >= 0
	if cur >= 0:
		_glow.global_position = _handle(cur) - Vector3(0, 0.95, 0)
		for i in 3:
			(_glow.get_child(i) as Node3D).visible = i == cur
		_arc -= delta
		if _arc < 0.0:
			_arc = randf_range(0.07, 0.16)
			var h := _handle(cur)
			StormFx.bolt(level, h + Vector3(randf_range(-0.6, 0.6), randf_range(-0.7, 0.8), randf_range(-0.4, 0.4)), h, 0.045, 1, 2, _hot(cur))
	# where it goes next, while you are learning it
	var next: int = state.chain[state.k] if state.mode == "live" and state.k < state.chain.size() else -1
	_hint.visible = round_() == 0 and next >= 0 and next != GOLD
	if _hint.visible:
		_hint.global_position = _handle(next) + Vector3(0, 1.55 + absf(sin(_t * 4.0)) * 0.28, 0)
		_hint.rotation.y = _t * 1.6
	# the red spark: danger, and nothing else on this floor is red
	var u := -1.0
	if cur >= 0 and state.mode == "live":
		u = 1.0 - left() / PINCH
	elif cur >= 0: # the short circuit eats its way along the cable all the time
		u = 1.0 - left() / (LAST[round_()] * ease_())
	_spark.visible = u >= 0.0 and u < 1.06
	if _spark.visible:
		_spark.global_position = Vector3(X[cur], 1.16, lerpf(CABLE[0], CABLE[1], clampf(u, 0.0, 1.0)))
		_spark.scale = Vector3.ONE * (1.0 + 0.25 * sin(_t * 40.0))
		_crackle -= delta
		if _crackle < 0.0:
			_crackle = 0.06
			var p := _spark.global_position
			StormFx.bolt(level, p + Vector3(randf_range(-0.6, 0.6), randf_range(0.0, 0.6), randf_range(-0.9, 0.2)), p, 0.05, 1, 2, Color(2.4, 0.45, 0.25))
			if randf() < 0.35:
				Sfx.play("zap", 1.5, -10.0, p)


# --- Building --------------------------------------------------------------------------------------------

func _build() -> void:
	rig.on_step = func(_n: int, p: Vector3, k: float): Sfx.play("step_metal", randf_range(0.65, 0.8), -9.0 + k * 3.0, p)
	var b := []
	var grey := Color(0.36, 0.37, 0.42)
	for i in 3: # grey cables from the levers into its lane
		var z := CABLE[0]
		while z < Z - 0.5:
			b.append([Vector3(X[i], 1.05, z + 0.25), Vector3(0.36, 0.10, 0.46), grey.lightened(0.05 * (int(z * 2.0) % 2))])
			z += 0.5
		for q: float in [-1.0, 0.8, 2.6]:
			b.append([Vector3(X[i], 1.06, q), Vector3(0.60, 0.13, 0.16), Props.GOLD.darkened(0.2)])
		b.append([Vector3(X[i], 1.08, CABLE[0] - 0.1), Vector3(1.0, 0.16, 0.44), grey.darkened(0.25)])
	# the board for the chain
	b.append([Vector3(HOME.x, BOARD, -7.86), Vector3(13.2, 2.3, 0.22), Color(0.16, 0.14, 0.19)])
	for y: float in [BOARD - 1.09, BOARD + 1.09]:
		b.append([Vector3(HOME.x, y, -7.78), Vector3(13.4, 0.16, 0.36), Props.GOLD])
	for x: float in [-6.68, 6.68]:
		b.append([Vector3(HOME.x + x, BOARD, -7.78), Vector3(0.18, 2.3, 0.36), Props.GOLD])
	# the switch box on the wall, still empty
	b.append([BOX - Vector3(0, 0, 0.12), Vector3(1.5, 1.7, 0.20), Color(0.16, 0.14, 0.19)])
	for q: float in [-0.88, 0.88]:
		b.append([BOX + Vector3(0, q, -0.04), Vector3(1.86, 0.14, 0.36), Props.GOLD])
		b.append([BOX + Vector3(q * 0.96, 0, -0.04), Vector3(0.14, 1.7, 0.36), Props.GOLD])
	add_child(Vox.node(b, 0.02))
	_spark = Node3D.new()
	_spark.add_child(Vox.node([[Vector3.ZERO, Vector3(0.62, 0.50, 0.56), Color(1.0, 0.10, 0.05), true], [Vector3(0, 0.06, -0.48), Vector3(0.42, 0.30, 0.50), Color(1.0, 0.24, 0.06), true], [Vector3(0, 0.02, -0.96), Vector3(0.24, 0.18, 0.54), Color(1.0, 0.45, 0.12), true]], 0.0))
	for k in 2:
		var r := Props.sun_ray(Vector2(1.5, 2.4), 0.6, Color(1.0, 0.20, 0.10))
		r.position.y = 1.0
		r.rotation = Vector3(0, PI * 0.5 * k, PI)
		_spark.add_child(r)
	loose(_spark)
	_glow = Node3D.new()
	for i in 3:
		var n := Node3D.new()
		for k in 2:
			var r := Props.sun_ray(Vector2(1.1, 4.6), 0.55, COLS[i])
			r.position.y = 2.6
			r.rotation = Vector3(0, PI * 0.5 * k, PI)
			n.add_child(r)
		_glow.add_child(n)
	loose(_glow)
	_hint = Vox.node([[Vector3(0, 0.42, 0), Vector3(0.22, 0.44, 0.22), Color(1, 1, 1), true], [Vector3(0, 0.14, 0), Vector3(0.62, 0.16, 0.22), Color(1, 1, 1), true], [Vector3(0, 0.0, 0), Vector3(0.40, 0.16, 0.22), Color(1, 1, 1), true], [Vector3(0, -0.14, 0), Vector3(0.18, 0.16, 0.22), Color(1, 1, 1), true]], 0.0)
	loose(_hint)
	for i in 6: # lamps along the hall that only burn when all is well again
		var x := 92.6 + i * 2.75
		var frame := [[Vector3(0, 0.44, 0), Vector3(0.74, 0.16, 0.60), Props.GOLD], [Vector3(0, -0.42, 0), Vector3(0.62, 0.12, 0.50), Props.GOLD]]
		var n := Node3D.new()
		n.position = Vector3(x, 3.4, -7.72)
		n.add_child(Vox.node(frame + [[Vector3.ZERO, Vector3(0.56, 0.72, 0.44), Color(0.30, 0.27, 0.33)]], 0.02))
		n.add_child(Vox.node(frame + [[Vector3.ZERO, Vector3(0.56, 0.72, 0.44), Color(1.0, 0.86, 0.52), true]], 0.02))
		add_child(n)
		_hall.append(n)
	_lamp_row()


## The chain as a row of lamps: a dark one and a burning one for every link.
func _lamp_row() -> void:
	for l: Array in _lamps:
		for n: Node3D in l:
			n.queue_free()
	_lamps.clear()
	_shown = state.chain.duplicate()
	var n := _shown.size()
	for i in n:
		var c: int = _shown[i]
		var at := Vector3(HOME.x + (i - (n - 1) * 0.5) * 1.78, BOARD, -7.66)
		var pair := []
		for on: bool in [false, true]:
			var col: Color = Color(0.13, 0.10, 0.17) if on else COLS[c].darkened(0.50) # burning: the plate shines and the symbol is dark
			var b := [[Vector3.ZERO, Vector3(1.42, 1.42, 0.12), BURN[c] if on else Color(0.27, 0.25, 0.31), on]]
			for q: Array in _icon(c):
				b.append([q[0], q[1], col])
			if i < n - 1:
				b.append([Vector3(0.89, 0, 0.02), Vector3(0.22, 0.12, 0.08), Color(0.8, 0.78, 0.72)])
			var m := Vox.node(b, 0.0)
			m.position = at
			m.visible = not on
			add_child(m)
			pair.append(m)
		_lamps.append(pair)


## The symbol of a lever, or a little switch for the last link.
static func _icon(c: int) -> Array:
	if c != GOLD:
		return Glyphs.boxes(GLYPH[c], Vector3(0, 0, 0.10), 0.66 if GLYPH[c] == 0 else 1.06, 0.10, false) # a full square would hide the light
	return [[Vector3(0, -0.36, 0.10), Vector3(0.94, 0.20, 0.10)], [Vector3(0, -0.20, 0.10), Vector3(0.50, 0.16, 0.10)], [Vector3(0.06, 0.02, 0.10), Vector3(0.18, 0.40, 0.10)], [Vector3(0.14, 0.30, 0.10), Vector3(0.44, 0.24, 0.10)]]


## All lamps of the hall burn when the golden switch is in its box.
func _lights(instant := false, on := true) -> void:
	for i in _hall.size():
		var g: Node3D = _hall[i]
		(g.get_child(0) as Node3D).visible = not on
		(g.get_child(1) as Node3D).visible = on
		if on and not instant:
			StormFx.glare(level, g.global_position + Vector3(0, 0, 0.6), Color(1.0, 0.86, 0.5), 2.0, 5.0, 0.6)
	if on and not instant:
		Sfx.play("button", 0.8, 4.0, BOX)
		Sfx.play("light_on", 0.7, 4.0, BOX)


static func _switch() -> Array:
	var g := Color(1.0, 0.76, 0.22)
	return [[Vector3(0, 0, 0), Vector3(0.62, 0.14, 0.74), g], [Vector3(0, 0.16, 0.06), Vector3(0.46, 0.20, 0.42), g.lightened(0.10)], [Vector3(0, 0.34, 0.16), Vector3(0.40, 0.24, 0.30), g.lightened(0.18)], [Vector3(0, 0.50, 0.26), Vector3(0.36, 0.20, 0.24), g.lightened(0.25)]]


## One of the three levers: its colour and its symbol, and a hand can take it only in the fight.
class Breaker extends Lever:
	var boss: Switchclaw
	var index := 0

	func _ready() -> void:
		super()
		var c: Color = Switchclaw.COLS[index]
		_arm.add_child(Vox.node([[Vector3(0, 0.78, 0), Vector3(0.72, 0.30, 0.32), c]], 0.04))
		var b := [[Vector3(0.92, 0.95, -0.25), Vector3(0.16, 1.9, 0.16), Props.GREY_D], [Vector3(0.92, 2.15, -0.25), Vector3(0.88, 0.88, 0.14), Color(0.95, 0.93, 0.86)]]
		for q: Array in Glyphs.boxes(Switchclaw.GLYPH[index], Vector3(0.92, 2.15, -0.14), 0.70, 0.08, false):
			b.append([q[0], q[1], c.darkened(0.08)])
		add_child(Vox.node(b, 0.02))
		body(Vector3(0.24, 2.6, 0.24), Vector3(0.92, 1.3, -0.25)).collision_layer = Level.THIN # the camera looks past it

	func prompt(who: String) -> String:
		return super(who) if boss and boss.state.mode in ["show", "live", "out"] else ""
