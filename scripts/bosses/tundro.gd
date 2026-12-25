class_name Tundro
extends Boss
## The boss of Frozen Falls, a proud mammoth on the summit who has no idea about ice. Coral freezes
## puddles, but only two patches stay frozen. Orange stands on a mark at the end of a row and raises
## the shield: that calls him, and he charges along that row. Often enough on ice, and he slides on
## his belly right up to the shield, with the bell on his forehead in reach. In between he blows a
## snow storm, and only the strip behind the raised shield is safe.

const Y := 46.0
const SIZE := 1.15
const HOME := Vector3(56.1, Y, -26.0)
const ROWS := [-28.1, -23.9]
const PUDDLES := [59.7, 63.1, 66.5]
const MARK := 71.2 ## where Orange calls him from
const EDGE := 72.8 ## there is the fence
const STOP := 66.8 ## there the shield stops him
const FEET := 1.5 ## how far ahead of his middle he steps on the ice
const LANE := 1.45
const EAST := PI * 0.5
const STORM := [0.42, 16.0] ## half angle and length
const SHADE := 1.15 ## half width of the strip behind the shield

var _lane: Warn
var _storm: Warn
var _calm: Warn ## the safe strip
var _pools: Array = [] ## [water, ice, number]
var _marks: Array[Node3D] = []
var _hoofs: Node3D
var _heap: Node3D
var _snow: CPUParticles3D
var _block: Node3D ## ice round his feet
var _fans: Array = [] ## penguins who watch
var _next := 0 ## host: the puddle he comes to next
var _there := false
var _sent := false
var _slid := 0.0
var _gust := 0.0


static func first() -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "hero": "", "row": 0, "slips": 0, "ice": [], "glue": -1.0, "slide": false, "why": ""}


func _init() -> void:
	super()
	title = "Tundro"


func _make() -> BossRig:
	var r := TundroRig.new()
	r.size = SIZE
	return r


func _build_bulk() -> void:
	var b := BoxShape3D.new()
	b.size = Vector3(1.9, 3.6, 3.4) * SIZE
	_bump(b, Vector3(0, 1.8, 0.1) * SIZE)
	_bump_bone("Head", 0.85, Vector3(0, 0, 0.35))
	_bump_bone("Trunk2", 0.32)
	_bump_bone("Trunk4", 0.28)


## How often he has to slip. After three failed tries once less.
func need() -> int: return clampi(round_() + 1 - (int(state.fails) - int(state.mode == "bonk")) / 3, 1, 3) # while he shakes his head the old number still counts
func helpless() -> bool: return state.mode == "down" and (round_() == 0 or state.glue > 0.0)
func drowsy() -> bool: return state.mode == "home" and _there
func grip_at() -> Vector3:
	var g := rig.gold_at()
	return Vector3(g.x, Y, g.z)


func _on_mark(at: Vector3) -> int:
	for i in 2:
		if Vector2(at.x - MARK, at.z - ROWS[i]).length() < 1.15:
			return i
	return -1


# --- Host: the rules -----------------------------------------------------------------------------

func steps(delta: float) -> void:
	var o: Player = level.players.orange
	match state.mode:
		"enter":
			if _time > 3.0:
				_enter("wait")
		"wait":
			_face(EAST, 1.8, delta)
			var row := _on_mark(o.global_position) if o.tool_on else -1
			if row < 0 and _time > 13.0 * ease_(): # nobody calls, so he comes by himself
				row = 0 if absf(o.global_position.z - ROWS[0]) < absf(o.global_position.z - ROWS[1]) else 1
			if row >= 0 and _time > 0.4:
				_enter("warn", {"row": row, "slips": 0, "slide": false, "why": ""})
		"warn":
			spot.z = move_toward(spot.z, ROWS[state.row], 2.8 * delta)
			_face(EAST, 2.0, delta)
			if _time > [1.7, 1.6, 1.5][round_()] * ease_():
				_next = 0
				_slid = 0.0
				_enter("run")
		"run":
			_run(delta)
		"bonk":
			if _time > 1.5:
				_enter("trot")
		"skid":
			spot.x = move_toward(spot.x, STOP + 1.6, maxf(6.0 - _time * 7.0, 0.0) * delta)
			if _time > 1.2:
				_enter("trot")
		"down":
			_face(EAST, 2.0, delta)
			var glued: bool = state.glue > 0.0
			if _time > (7.0 if round_() == 0 else 3.4) * ease_() and not glued or glued and level.clock - float(state.glue) > 5.5 * ease_():
				_enter("up", {"fails": int(state.fails) + 1, "why": "late", "glue": -1.0})
		"hit":
			if _time > 1.8:
				_enter("home" if state.hp <= 0 else "up", {"glue": -1.0})
		"up":
			spot.x = move_toward(spot.x, STOP - 1.6, 1.6 * delta)
			if _time > 1.3:
				_enter("trot")
		"trot":
			if _go_home(delta):
				_enter("suck" if round_() > 0 else "wait")
		"suck":
			_face(EAST, 2.0, delta)
			if _time > [1.9, 1.8, 1.6][round_()] * ease_():
				_enter("blow")
		"blow":
			if _time > 0.25 and not _sent:
				_sent = true
				for who: String in ["orange", "coral"]:
					if _storm.off(place_of(who)) < -0.2 and not covered(who): # nobody jumps over a storm
						level.hurt(who, spot + Vector3(2, 0, 0))
			if _time > 1.3:
				_enter("wait")
		"home":
			if _time > 1.2 and _go_home(delta):
				_enter("asleep")


func _enter(mode: String, more := {}) -> void:
	_there = false
	_sent = false
	super(mode, more)


## Charges along the row. Ice under his front feet makes him slip, and the ice breaks.
func _run(delta: float) -> void:
	var enough: bool = state.slips >= need()
	var speed := 8.2
	if state.slide:
		_slid += delta
		speed = minf(3.4, 0.7 + 1.5 * maxf(STOP - spot.x, 0.0)) if enough else 3.4
		_to_yaw = EAST + sin(_slid * 4.2) * 0.16
	else:
		speed = minf(8.2, 2.5 + _time * 14.0)
		_face(EAST, 3.0, delta)
	spot.x += speed * delta
	while _next < 3 and spot.x + FEET > PUDDLES[_next] - 0.7:
		var id_ := int(state.row) * 3 + _next
		_next += 1
		if id_ in state.ice:
			level.set_state(id, {"ice": state.ice.filter(func(q): return q != id_), "slips": int(state.slips) + 1, "slide": true})
		elif not enough:
			level.set_state(id, {"slide": false}) # open water: his feet hold again
	var o: Player = level.players.orange
	var held := o.tool_on and _on_mark(o.global_position) == int(state.row)
	for who: String in ["orange", "coral"]:
		var at := place_of(who)
		if held and (who == "orange" or at.x > MARK - 0.6):
			continue
		if absf(at.z - spot.z) < LANE - 0.1 and at.x > spot.x - 1.5 and at.x < spot.x + 4.2:
			level.hurt(who, Vector3(at.x - 1.0, at.y, spot.z))
	if spot.x >= STOP - 0.05 and enough:
		_enter("down", {"glue": -1.0})
	elif not enough and spot.x >= STOP - 0.2 and held:
		_enter("bonk", {"fails": int(state.fails) + 1, "why": "few", "slide": false})
	elif spot.x >= STOP + 0.4:
		_enter("skid", {"slide": false, "fails": int(state.fails) + 1, "why": "alone"})


func _face(to: float, rate: float, delta: float) -> void:
	_to_yaw = wrapf(_to_yaw, -PI, PI)
	_to_yaw += clampf(angle_difference(_to_yaw, to), -rate * delta, rate * delta)


## Turns round, always over the middle of the summit, walks to his place in the west and turns to
## you again. True when he stands there.
func _go_home(delta: float) -> bool:
	var d := HOME - spot
	if not _there:
		var off := angle_difference(_to_yaw, atan2(d.x, d.z))
		if absf(off) > 2.2: # the long way round: over the middle, not over the edge
			off = 3.0 if spot.z > HOME.z else -3.0
		_to_yaw += clampf(off, -1.9 * delta, 1.9 * delta)
		var v := lerpf(3.8, 1.5, clampf(absf(off) / 1.2, 0.0, 1.0))
		spot += Vector3(sin(_to_yaw), 0, cos(_to_yaw)) * v * delta
		spot.x = move_toward(spot.x, clampf(spot.x, 55.6, 67.6), 4.5 * delta)
		spot.z = clampf(spot.z, -28.5, -23.5)
		_there = Vector2(d.x, d.z).length() < 0.7 or spot.x < HOME.x + 0.2
		return false
	spot = spot.move_toward(HOME, 1.4 * delta)
	_to_yaw = wrapf(_to_yaw, -PI, PI)
	_to_yaw = move_toward(_to_yaw, EAST, 1.9 * delta) # past the camera, so you see his face
	return absf(_to_yaw - EAST) < 0.03


## Coral's staff. m: a puddle 0 to 5, or 9 for his feet.
func struck_by(who: String, _tool: String, m: int) -> void:
	if who != "coral" or not fighting():
		return
	if m == 9:
		if state.mode == "down" and round_() > 0 and state.glue < 0.0:
			level.set_state(id, {"glue": level.clock})
	elif m < 6 and not m in state.ice:
		var ice: Array = state.ice + [m]
		level.set_state(id, {"ice": ice.slice(maxi(ice.size() - 2, 0))}) # the oldest melts


func tapped(who: String, at: Vector3) -> void:
	if who == "orange" and helpless() and Vector2(at.x - grip_at().x, at.z - grip_at().z).length() < 3.7:
		score("hit", {"hero": who, "slips": 0, "slide": false})


# --- Tools ---------------------------------------------------------------------------------------

func _near_bell(who: String) -> bool:
	var at: Vector3 = level.players[who].global_position
	return Vector2(at.x - grip_at().x, at.z - grip_at().z).length() < 3.3


func tool_mode(who: String) -> String:
	if who == "coral":
		return "aim"
	return "tap" if helpless() and _near_bell(who) else "hold"


func tool_word(who: String) -> String:
	if who == "coral":
		return "FREEZE" if state.mode not in ["enter", "hit", "home"] else ""
	if helpless():
		return "BASH" if _near_bell(who) else ""
	if state.mode == "wait":
		return "CALL" if _on_mark(level.players[who].global_position) >= 0 else ""
	if state.mode in ["warn", "run"]: # anywhere else it would not help
		return "SHIELD" if _on_mark(level.players[who].global_position) == int(state.row) else ""
	return "SHIELD" if state.mode in ["suck", "blow"] else ""


func aim_spots(who: String) -> Array:
	if who != "coral" or not fighting():
		return []
	if state.mode == "down" and round_() > 0 and state.glue < 0.0:
		return [["boss@9", spot + Vector3(1.0, 0.7, 0), 1.3]]
	var out := []
	for i in 6:
		if not i in state.ice:
			out.append(["boss@%d" % i, _pool(i) + Vector3(0, 0.1, 0), 1.0])
	return out


func look_first(who: String) -> Vector3:
	if who == "orange":
		return Vector3.INF
	if state.mode == "down":
		return spot + Vector3(1.0, 0.7, 0)
	var o: Player = level.players.orange # between the puddles of the row where your friend is
	return Vector3(64.0, Y, ROWS[_row_of(o)])


func _row_of(p: Player) -> int: return 0 if absf(p.global_position.z - ROWS[0]) < absf(p.global_position.z - ROWS[1]) else 1
static func _pool(i: int) -> Vector3: return Vector3(PUDDLES[i % 3], Y, ROWS[i / 3])


## The storm does not reach whoever holds the shield up, nor whoever stands right behind it.
func covered(who: String) -> bool:
	var o: Player = level.players.orange
	if not o.tool_on:
		return false
	if who == "orange":
		return true
	var a := _mouth()
	var way := (o.global_position - a) * Vector3(1, 0, 1)
	var p: Vector3 = (place_of(who) - a) * Vector3(1, 0, 1)
	var dir := way.normalized()
	return p.dot(dir) > way.length() - 0.5 and absf(p.cross(dir).y) < SHADE


func _mouth() -> Vector3: return Vector3(HOME.x + 2.7, Y, HOME.z)


# --- For the explorers ---------------------------------------------------------------------------

func view(_p: Player, x: Vector3) -> Array:
	var dx := clampf((x.x - 63.5) * 0.10, -0.6, 0.6)
	return [Vector3(64.9 + dx, 55.6, -9.0), Vector3(64.9 + dx, 47.2, -26.2)]


func task(who: String) -> String:
	var o := who == "orange"
	match state.mode:
		"enter":
			return "The snow heap is moving!"
		"wait", "trot", "up":
			var n := need()
			if o:
				return "Go on a mark, raise the shield"
			return ["Freeze a puddle in your friend's row", "Freeze two puddles in this row", "Freeze the first two in this row"][n - 1]
		"warn", "run":
			if o:
				return "Hold the shield!" if _on_mark(me_(who)) == int(state.row) else "On the mark in his lane, or out!"
			return "Now the third puddle!" if need() == 3 else "Stay out of his lane"
		"bonk":
			return "Not enough ice: %d of %d" % [state.slips, need()]
		"skid":
			return "No shield on the mark"
		"down":
			if round_() > 0 and state.glue < 0.0:
				return "Freeze his feet, quick!" if not o else "Wait until his feet are frozen"
			return "Bash the bell!" if o else "Your friend has the bell!"
		"suck", "blow":
			return "Raise your shield!" if o else "Get behind the shield!"
	return "Something sleeps under the snow" if state.mode == "still" else "Ding!"


func hint(who: String) -> String:
	if round_() == 2 and need() == 3:
		return "Only two patches stay frozen, but he has to slip three times. Ice he has slipped on is gone. So freeze the first two, call him, and freeze the third while he is already sliding."
	return "The hoof marks over his back show how often he has to slip. He runs along the row in which Orange stands on a mark with the shield up." if who == "orange" else "Freeze puddles in the row in which Orange wants to call him. Only two patches stay frozen, and the one with the 1 melts first."


func words(who: String) -> Array:
	if state.mode == "wait" and _t > 1.0:
		if who == "coral" and round_() == 2 and _ready_ice(_row_of(level.players.orange)):
			return ["Call him! I freeze the third one while he slides", "tundro3"]
		if who == "coral" and _ready_ice(_row_of(level.players.orange)):
			return ["The ice is ready, call him!", "tundro%d" % round_()]
		if who == "orange" and round_() == 0:
			return ["Freeze a puddle in my row!", "tundroo"]
	if state.mode == "suck" and round_() == 1:
		return ["Quick, behind me!" if who == "orange" else "Hold your shield up, I hide behind you!", "tundrostorm"]
	return []


## Is there ice enough in a row to call him?
func _ready_ice(row: int) -> bool:
	return state.ice.filter(func(q): return q / 3 == row).size() >= mini(need(), 2) and (need() < 3 or not (row * 3 + 2) in state.ice)


func plan(who: String, _lead: bool) -> Array:
	var o: Player = level.players.orange
	if who == "orange":
		match state.mode:
			"suck", "blow":
				return ["keep", 0]
			"warn", "run":
				return ["keep", 0] if _on_mark(me_(who)) == int(state.row) else ["go", Vector3(MARK, Y, ROWS[1 - int(state.row)]), 0.4]
			"down":
				if helpless():
					return ["tap"] if _near_bell(who) else ["go", grip_at() + Vector3(2.3, 0, 0), 0.4]
				return ["wait"]
		var row := 0 # the row with the most ice
		if state.ice.filter(func(q): return q / 3 == 1).size() > state.ice.filter(func(q): return q / 3 == 0).size():
			row = 1
		if _on_mark(me_(who)) != row:
			return ["go", Vector3(MARK, Y, ROWS[row]), 0.35]
		return ["keep", 0] if state.mode == "wait" and _ready_ice(row) else ["wait"]
	match state.mode:
		"down":
			return ["aim", "boss@9"] if round_() > 0 and state.glue < 0.0 else ["wait"]
		"warn", "run":
			var last := int(state.row) * 3 + 2
			if need() == 3 and not last in state.ice and state.slips < 3:
				return ["aim", "boss@%d" % last, state.slips > 0]
			return ["wait"]
		"hit", "home", "suck", "blow":
			return ["wait"]
	var r := _row_of(o)
	for i in ([1] if need() == 1 else [0, 1]):
		if not (r * 3 + i) in state.ice and not (need() == 1 and state.ice.any(func(q): return q / 3 == r)):
			return ["aim", "boss@%d" % (r * 3 + i)]
	return ["go", Vector3(69.9, Y, ROWS[1 - r]), 0.6] # out of the way


func me_(who: String) -> Vector3: return level.players[who].global_position


func danger(who: String) -> Array:
	var at := me_(who)
	var o: Player = level.players.orange
	if state.mode in ["suck", "blow"] and who == "coral" and _storm.has(at, 0.4) and not covered(who):
		var a := _mouth() # behind the shield, or where it will be
		var dir := ((o.global_position - a) * Vector3(1, 0, 1)).normalized()
		if (o.global_position + dir * 1.25 - at).length() > 0.35:
			return ["go", o.global_position + dir * 1.25]
		return []
	if state.mode in ["warn", "run"]:
		if who == "orange" and _on_mark(at) == int(state.row):
			return []
		if absf(at.z - ROWS[state.row]) < LANE + 0.3 and at.x < MARK - 0.4:
			return ["go", Vector3(clampf(at.x, 57.5, 70.6), Y, ROWS[state.row] + (LANE + 0.9) * (1.0 if state.row == 0 else -1.0))]
	return []


func parking() -> Array:
	return [["go", Vector3(MARK, Y, ROWS[0])], ["go", Vector3(MARK, Y, ROWS[1])], ["go", Vector3(64, Y, -26.0)], ["keep", Vector3(MARK, Y, ROWS[0])], ["keep", Vector3(MARK, Y, ROWS[1])]]


func stands() -> Array: return [Vector3(MARK, Y, ROWS[0]), Vector3(MARK, Y, ROWS[1]), Vector3(69.9, Y, ROWS[1]), Vector3(59.7, Y, ROWS[1])]


# --- What everybody sees ------------------------------------------------------------------------------

func pose() -> String:
	match state.mode:
		"still", "asleep":
			return "sleep"
		"enter":
			return "sleep" if _t < 0.9 else ("stamp_up" if _t < 1.7 else ("happy" if _t < 2.6 else "stand"))
		"warn":
			return "scrape"
		"run":
			return "slip" if state.slide else "run"
		"bonk":
			return "brake" if _t < 0.5 else "stand"
		"skid":
			return "brake"
		"down":
			return "scrabble" if round_() > 0 and state.glue < 0.0 and _t > 0.7 else "dizzy"
		"hit":
			return "dizzy" if _t < 1.2 else "stand"
		"suck":
			return "breathe_in"
		"blow":
			return "blow"
		"home":
			return "happy" if _t < 1.2 else ("walk" if absf(_v_seen) > 0.5 else "stand")
	return "walk" if absf(_v_seen) > 0.5 else "stand"


var _at_seen := Vector3.ZERO
var _v_seen := 0.0


func changed(old: Dictionary, instant: bool) -> void:
	if instant:
		if state.mode in ["home", "asleep"]:
			give(_bell(), _fans[1][0].global_position + Vector3(0, 0.62, 0.30), Vector3.ZERO, true)
		elif state.mode == "still":
			_to_yaw = EAST
		return
	for q: int in state.ice:
		if not q in old.get("ice", []):
			Sfx.play("freeze", 1.0, -4.0, _pool(q))
			Fx.sparkle(level, _pool(q) + Vector3(0, 0.3, 0), Color(0.7, 0.95, 1.0), 26)
	for q: int in old.get("ice", []):
		if not q in state.ice:
			if int(state.slips) > int(old.get("slips", 0)): # he slipped on it
				StormFx.debris(level, _pool(q), 26, 6.5)
				StormFx.burst(level, _pool(q) + Vector3(0, 0.4, 0), [Color(0.8, 1.0, 1.3), Color(0.55, 0.85, 1.2)], 26, 3.0, 0.16)
				Sfx.play("shatter", 0.9, -2.0, _pool(q))
				if int(state.slips) == 1: # off he goes on his belly
					Sfx.play("ice_slide", 1.0, -4.0, _pool(q))
					Sfx.play("trumpet", 1.35, -10.0, _pool(q))
				rig.knock("hop", 5.0)
				rig.knock("nod", -7.0)
				rig.knock("squash", 2.2)
				level.shake(0.22)
				_cheer(0.8)
			else:
				Sfx.play("melt", 1.0, -6.0, _pool(q))
				Fx.splash(level, _pool(q))
	if state.glue < 0.0 and old.get("glue", -1.0) > 0.0: # the ice round his feet breaks
		StormFx.debris(level, spot + Vector3(1, 0, 0), 14, 4.0)
		Sfx.play("shatter", 1.1, -4.0, spot)
	if state.glue > 0.0 and old.get("glue", -1.0) < 0.0:
		Sfx.play("freeze", 0.7, -1.0, spot)
		StormFx.burst(level, spot + Vector3(1.0, 0.6, 0), [Color(0.8, 1.0, 1.3), Color(0.55, 0.85, 1.2)], 34, 3.4, 0.18)
	if old.get("mode", "") == state.mode:
		return
	match state.mode:
		"warn":
			Sfx.play("trumpet", 0.92, -5.0, spot)
			if round_() == 0 and state.fails == 0:
				level.toast.emit("He charges at the shield!")
		"bonk":
			Sfx.play("bash", 0.7, 0.0, spot)
			Sfx.play("bell", 0.8, -4.0, spot)
			rig.knock("nod", 9.0)
			rig.knock("squash", -4.0)
			level.shake(0.4)
			StormFx.wave(level, Vector3(MARK - 0.8, Y, spot.z), 2.6, 0.5, StormFx.SNOW)
			var o: Player = level.players.orange
			if o.local:
				o.velocity = Vector3(5.0, 2.5, 0)
		"skid":
			Sfx.play("ice_slide", 1.3, -6.0, spot)
		"down":
			Sfx.play("eagle_slam", 0.9, -4.0, spot)
			rig.thump(1.1)
			level.shake(0.4)
			StormFx.wave(level, spot + Vector3(1.5, 0, 0), 3.8, 0.7, StormFx.SNOW)
			_cheer(1.5)
			if round_() == 1 and state.fails == 0:
				level.toast.emit("He gets up again! Freeze his feet")
		"hit":
			ring()
			Sfx.play("bell", 0.75, 2.0, spot)
			_cheer(2.0)
		"up":
			Sfx.play("snort", 0.9, -3.0, spot)
		"suck":
			Sfx.play("inhale", 1.0, -2.0, spot)
			if round_() == 1 and state.fails == 0:
				level.toast.emit("Snow storm! Hide behind the shield")
		"blow":
			Sfx.play("blizzard", 1.0, -5.0, spot)
			level.shake(0.35)
		"home":
			give(_bell(), _fans[1][0].global_position + Vector3(0, 0.62, 0.30), Vector3.ZERO, false, func(_i: bool): _cheer(4.0))


func moments() -> void:
	match state.mode:
		"enter":
			for i in 4:
				if cue(0.1 + i * 0.2, "tremble%d" % i):
					Sfx.play("step_snow", 0.5, -3.0, spot)
					Fx.dust(level, spot + Vector3(randf_range(-2, 3), 2.0, randf_range(-1, 1)), 8)
					level.shake(0.08 + 0.04 * i)
			if cue(0.9, "burst"):
				StormFx.wave(level, spot, 5.0, 1.2, StormFx.SNOW)
				StormFx.debris(level, spot + Vector3(0, 1.0, 0), 44, 9.0)
				StormFx.burst(level, spot + Vector3(0, 2.0, 0), [Color(1.1, 1.2, 1.3), Color(0.8, 0.95, 1.2)], 60, 6.0, 0.3)
				Sfx.play("eagle_slam", 0.8, -3.0, spot)
				Sfx.play("snort", 0.7, -1.0, spot)
				level.shake(0.5)
			if cue(1.75, "land"):
				slam(spot + Vector3(1.8, 0, 0), 1.0, StormFx.SNOW, Color(0.5, 1.3, 1.8))
				rig.thump(1.0)
			if cue(1.9, "trumpet"):
				Sfx.play("trumpet", 1.0, -2.0, spot)
				_cheer(1.0)
		"warn":
			for i in 3:
				if cue(0.35 + i * 0.36, "hoof%d" % i):
					rig.knock("dip", 2.0)
					Fx.dust(level, spot + Vector3(1.4, 0, 0.6), 9)
					Sfx.play("heavy_step", 1.15, -8.0, spot)
					Sfx.play("step_snow", 0.55, -6.0, spot)
		"hit":
			if cue(1.2, "up"):
				Sfx.play("snort", 0.8, -4.0, spot)
		"suck":
			if cue(0.05, "in"):
				StormFx.gather(level, spot + Vector3(3.4, 3.2, 0), 4.0, 1.4)
		"home":
			if cue(0.2, "happy"):
				Sfx.play("trumpet", 1.12, -5.0, spot)


func shows(delta: float) -> void:
	_v_seen = lerpf(_v_seen, Vector2(spot.x - _at_seen.x, spot.z - _at_seen.z).length() / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	_at_seen = spot
	var o: Player = level.players.orange
	rig.gaze = o.global_position + Vector3(0, 1.0, 0) if state.mode in ["wait", "trot", "stand", "bonk"] else Vector3.INF
	rig.visible = state.mode != "still" and not (state.mode == "enter" and _t < 0.9)
	_heap.visible = not rig.visible
	_heap.rotation.z = sin(_t * 40.0) * 0.02 * float(state.mode == "enter")
	rig.charge = move_toward(rig.charge, 1.0 if state.mode in ["warn", "suck"] else 0.0, delta * 2.0)
	# red: the lane he will take, and the storm
	_lane.fill(clampf(_t / ([1.7, 1.6, 1.5][round_()] * ease_()), 0.0, 1.0) if state.mode == "warn" else (1.0 if state.mode == "run" else -1.0))
	if _lane.visible:
		_lane.put(Vector3(HOME.x + 2.0, Y, ROWS[state.row]), EAST)
	_storm.fill(clampf(_t / ([1.9, 1.8, 1.6][round_()] * ease_()), 0.0, 1.0) if state.mode == "suck" else (1.0 if state.mode == "blow" and _t < 0.5 else -1.0))
	_calm.fill(0.0 if state.mode in ["suck", "blow"] and o.tool_on else -1.0)
	if _calm.visible:
		var a := _mouth()
		_calm.put(o.global_position * Vector3(1, 0, 1) + Vector3(0, Y + 0.02, 0), atan2(o.global_position.x - a.x, o.global_position.z - a.z))
	_snow.emitting = state.mode == "blow" and _t < 0.95
	if _snow.emitting:
		_gust -= delta
		if _gust < 0.0: # it whips along the floor and breaks at the shield
			_gust = 0.07
			var a := _mouth()
			var dir := Vector3(1, 0, randf_range(-0.40, 0.40)).normalized()
			Fx.dust(level, a + dir * randf_range(2.0, 13.0), 7)
			if o.tool_on:
				StormFx.burst(level, o.global_position + (a - o.global_position).normalized() * 0.7 + Vector3(0, 1.0, 0), [Color(1.1, 1.2, 1.3), Color(0.7, 0.95, 1.3)], 7, 2.2, 0.16)
			level.shake(0.12)
	_snow.global_position = rig.at_bone("Trunk4")
	# ice and water
	for i in 6:
		var at: int = state.ice.find(i)
		(_pools[i][1] as Node3D).visible = at >= 0
		(_pools[i][1] as Node3D).scale.y = move_toward((_pools[i][1] as Node3D).scale.y, 1.0 if at >= 0 else 0.1, delta * 5.0)
		(_pools[i][2] as Label3D).visible = at >= 0
		(_pools[i][2] as Label3D).text = str(at + 1)
	_block.visible = state.glue > 0.0 and state.mode in ["down", "hit"]
	_block.global_position = Vector3(spot.x, Y, spot.z)
	# where to call him from
	for i in 2:
		var on: bool = state.mode in ["wait", "trot", "up", "warn", "run"]
		_marks[i].visible = on
		_marks[i].get_child(1).position.y = 1.75 + sin(_t * 3.0 + i) * 0.10
		_marks[i].get_child(1).rotation.y = sin(_t * 1.4 + i) * 0.5
	# how often he has to slip
	_hoofs.visible = state.mode in ["wait", "warn", "run", "bonk", "trot", "suck"]
	if _hoofs.visible:
		_hoofs.global_position = spot + Vector3(-0.4, 4.35 * SIZE, 0)
		for i in 3:
			var on := i < need()
			for k in 2:
				var n: Node3D = _hoofs.get_child(i * 2 + k)
				n.visible = on and (k == 1) == (i < int(state.slips) and state.mode in ["run", "bonk"])
				n.position.x = (i - (need() - 1) * 0.5) * 0.95
	for q: Array in _fans: # penguins hop when there is something to cheer
		q[2] = maxf(q[2] - delta, 0.0)
		q[1] += delta
		(q[0] as Node3D).position.y = q[3] + (absf(sin(q[1] * 7.0)) * 0.5 if q[2] > 0.0 else 0.0)
		(q[0] as Node3D).rotation.z = sin(q[1] * 2.6) * 0.09
	if is_instance_valid(_prize) and state.mode == "asleep": # the bell hops along
		_prize.global_position = _fans[1][0].global_position + Vector3(0, 0.62, 0.30)


func _cheer(time: float) -> void:
	for q: Array in _fans:
		q[2] = time


# --- Building ------------------------------------------------------------------------------------

func _build() -> void:
	_to_yaw = EAST
	rig.on_step = func(_n: int, p: Vector3, k: float):
		Sfx.play("step_snow", randf_range(0.50, 0.62), -11.0 + k * 4.0, p)
		Sfx.play("heavy_step", randf_range(0.9, 1.1), -14.0 + k * 5.0, p)
		Fx.dust(level, p, int(4 + k * 5))
		if k > 0.8:
			level.shake(0.05)
	_lane = red(Warn.lane(LANE, MARK - HOME.x + 0.4))
	_storm = red(Warn.fan(STORM[0], STORM[1]))
	_storm.put(_mouth(), EAST)
	_calm = red(Warn.lane(SHADE, 3.4).cool())
	var white := Color(0.94, 0.97, 1.0)
	for i in 6:
		var at := _pool(i)
		var b := [[Vector3(0, 0.025, 0), Vector3(2.05, 0.05, 2.05), Color(0.16, 0.47, 0.72)], [Vector3(0.35, 0.052, -0.4), Vector3(0.7, 0.01, 0.16), Color(0.55, 0.82, 0.95)], [Vector3(-0.45, 0.052, 0.35), Vector3(0.5, 0.01, 0.14), Color(0.55, 0.82, 0.95)]]
		for k in 12: # a soft edge of snow
			var a := TAU * k / 12.0
			b.append([Vector3(clampf(cos(a) * 1.5, -1.05, 1.05), 0.04, clampf(sin(a) * 1.5, -1.05, 1.05)), Vector3(0.5, 0.08, 0.5), white.darkened(0.04 * (k % 3))])
		var water := Vox.node(b, 0.0)
		water.position = at
		add_child(water)
		var c := [[Vector3(0, 0.07, 0), Vector3(1.96, 0.10, 1.96), Color(0.62, 0.90, 1.0)]]
		for q: Array in [[-0.5, -0.3, 0.9, 0.05], [0.3, 0.5, 0.05, 0.8], [0.5, -0.5, 0.6, 0.05], [-0.4, 0.55, 0.05, 0.5]]:
			c.append([Vector3(q[0], 0.125, q[1]), Vector3(q[2], 0.012, q[3]), Color(1, 1, 1)])
		for q: Array in [[-0.98, -0.98], [0.98, -0.98], [-0.98, 0.98], [0.98, 0.98]]:
			c.append([Vector3(q[0], 0.18, q[1]), Vector3(0.24, 0.32, 0.24), Color(0.75, 0.95, 1.0)])
		var ice := Vox.node(c, 0.01)
		ice.position = at
		ice.visible = false
		add_child(ice)
		var l := Glyphs.label("1", 0.95)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = at + Vector3(0, 0.85, 0)
		l.visible = false
		add_child(l)
		_pools.append([water, ice, l])
	for i in 2: # the marks: a blue ring and a small shield over it
		var m := Node3D.new()
		m.position = Vector3(MARK, Y, ROWS[i])
		var b := []
		for k in 14:
			var a := TAU * k / 14.0
			b.append([Vector3(cos(a), 0.05, sin(a)) * Vector3(1.0, 1, 1.0), Vector3(0.24, 0.06, 0.24), Color(0.20, 0.55, 1.0), k % 2 == 0])
		m.add_child(Vox.node(b, 0.0))
		m.add_child(Vox.node(Gear.boxes("shield", "orange"), 0.02))
		m.get_child(1).scale = Vector3.ONE * 0.9
		add_child(m)
		_marks.append(m)
	_hoofs = Node3D.new()
	for i in 3:
		for on: bool in [false, true]:
			var col := Color(0.45, 0.95, 1.0) if on else Color(0.24, 0.30, 0.42)
			var b := []
			for q: Array in [[0, 0, 0.42, 0.34], [-0.13, 0.26, 0.15, 0.22], [0.13, 0.26, 0.15, 0.22], [-0.27, 0.13, 0.13, 0.2], [0.27, 0.13, 0.13, 0.2]]:
				b.append([Vector3(q[0], q[1], 0), Vector3(q[2], q[3], 0.14), col, on])
			b.append([Vector3(0, 0.08, -0.10), Vector3(0.80, 0.80, 0.08), Color(0.95, 0.97, 1.0) if not on else Color(0.10, 0.22, 0.36)])
			_hoofs.add_child(Vox.node(b, 0.0))
	loose(_hoofs)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var h := []
	for i in 46: # he sleeps under a heap of snow
		var a := r.randf() * TAU
		var q := sqrt(r.randf())
		var top := (1.0 - q * q) * 3.0
		h.append([Vector3(0.6 + cos(a) * q * 3.0, top * 0.5, sin(a) * q * 1.9), Vector3(1.2, top + 0.5, 1.2), white.darkened(r.randf() * 0.09)])
	_heap = Vox.node(h, 0.04)
	_heap.position = HOME
	add_child(_heap)
	_snow = Fx.emitter({"size": 0.46, "once": false, "amount": 300, "life": 0.95, "speed": 21.0, "spread": 22.0, "gravity": -1.5, "dir": Vector3(1, -0.08, 0), "colors": [Color(1.0, 1.0, 1.0), Color(0.66, 0.88, 1.0)], "shape": [Vector2(0, 0.35), Vector2(0.25, 1.0), Vector2(1, 0.6)]})
	_snow.initial_velocity_min = 11.0
	_snow.emitting = false
	_snow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_snow)
	_block = Vox.node([[Vector3(1.35, 0.35, 0), Vector3(1.2, 0.7, 2.7), Color(0.60, 0.90, 1.0)], [Vector3(1.9, 0.6, 0.7), Vector3(0.5, 0.5, 0.6), Color(0.80, 0.97, 1.0)], [Vector3(1.8, 0.55, -0.8), Vector3(0.5, 0.6, 0.5), Color(0.75, 0.95, 1.0)], [Vector3(-1.3, 0.3, 0), Vector3(1.1, 0.6, 2.5), Color(0.60, 0.90, 1.0)]], 0.05)
	loose(_block)
	for i in 3:
		var at := Vector3(61.6 + i * 3.2, 0, -32.0)
		at.y = level.terrain.height(at.x, at.z)
		var n: Node3D = (level as Falls)._penguin()
		n.position = at
		add_child(n)
		_fans.append([n, i * 1.7, 0.0, at.y])


static func _bell() -> Array:
	var g := Color(1.0, 0.76, 0.22)
	return [[Vector3(0, 0.16, 0), Vector3(0.22, 0.12, 0.22), g.lightened(0.2)], [Vector3(0, 0.02, 0), Vector3(0.36, 0.20, 0.36), g], [Vector3(0, -0.12, 0), Vector3(0.46, 0.12, 0.46), g.darkened(0.08)], [Vector3(0, -0.22, 0), Vector3(0.14, 0.12, 0.14), Color(0.45, 0.30, 0.12)]]
