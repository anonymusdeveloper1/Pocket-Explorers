class_name Shroomshell
extends Boss
## The boss of Glow Grove, a giant snail with a garden on her shell. The flower rings have woken
## her, and she lies down right behind them. Two blossoms are full of sleep: with one under her head
## and one under her tail she tips over, and both explorers bop the golden mushroom on her back.
## If only she did not stare so much: she always looks at whoever hopped last, and as long as she
## does, the buttons of that explorer are stuck in slime. So when you want to turn, your friend has
## to hop. Now and then she slams down, and a wave runs through the floor that you jump over.

const BED := Vector3(80.5, 1.0, -6.0) ## where she lies in the fight, her head to the left
const DEN := Vector3(89.6, 1.0, -6.0) ## where she sleeps while you solve the rings
const HOME := Vector3(85.0, 1.0, -6.0) ## between the two; the frame takes this for her place
const SIDE_ON := -PI * 0.5
const RINGS := Vector3(80.5, 1.0, -0.6)
const SIZE := 1.7
const SLIDE := 2.8 ## so far she slides toward you when she tips over
const KERB := 3.45 ## the row of little mushrooms in front of the rings
const SPEED := 6.0 ## of the wave, metres a second
const GRACE := 0.13 ## whoever was in the air at any moment this close to the crest is safe
const ENTER := 4.7
const SWELL := 1.25
const FALL := 0.30 ## from the start of the slam until she hits the floor
const FIRST := [3.6, 3.4, 3.0] ## seconds until she gathers for the first wave of a round
const PERIOD := [9.0, 8.0, 7.0] ## from one wave to the next
const THINK := 1.2 ## the companion leaves you this time after every turn
const HELP := 45.0 ## after so long in one round an arrow shows a button that helps
const LOOK := 5.0 ## round three: without a hop she looks at the other one after this time
const DOWN := 7.0
const SPRING := [7.0, 4.5, 2.6] ## so long the golden mushroom needs to come up again after one bop
const TURNS := [3, 4, 5]
const TASKS := ["A blossom under her head and tail", "Pink to her head, blue to her tail", "Pink to her head, blue to her tail"]
const NEWS := ["She stares at whoever hopped last!", "Now she looks away after 5 seconds"]
const VIOLET := Color(0.60, 0.22, 1.0)
const MOSS := [Color(0.24, 0.52, 0.38), Color(0.16, 0.36, 0.30), Color(0.40, 0.30, 0.50)]

var _did := {} ## host: what has already been done in this mode
var _w := 99.0 ## seconds since she hit the floor, on every phone; below 0 she is still falling
var _safe := {} ## who was in the air when this wave came
var _judged := {}
var _rising := {} ## who is just jumping up
var _shoved := {} ## when the springing mushroom has thrown whom
var _ends := [0, 0] ## what lies under head and tail: 0 a grey bud, 1 right, 2 the wrong one
var _tugs := {} ## when somebody last pulled at a stuck button
var _plans := {}
var _need := ["", []] ## whose turn it is, and in which state that was worked out
var _wave: FloorWave
var _stare: Stare
var _slime: MultiMesh
var _spots: Array = [] ## of slime: [where, when, turned]
var _arrows: Array[Node3D] = []
var _sign: Node3D ## an arrow that hops over whoever has to hop
var _aid: Node3D ## an arrow over a button that helps
var _rest: Array[MultiMeshInstance3D] = [] ## blocks round the golden mushroom: one half for each of them, and how much time is left
var _glow: OmniLight3D ## in her face while she stares
var _fill: Array[OmniLight3D] = [] ## light from the front, so she stands out from the hill
var _said := -1
var _news := -99.0 ## when this round began, on every phone
var _hearts := 6 ## of both, a picture ago


static func first() -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "hero": "", "eye": "", "at": 0.0, "wave": -99.0, "next": 0.0, "bop": [], "pressed": 0.0}


func _init() -> void:
	super()
	title = "Shroomshell"


func _make() -> BossRig:
	var r := ShroomshellRig.new()
	r.size = SIZE
	return r


## Boxes for foot, neck and head and a thick wheel for the shell. They lie as the bones lie, so they
## fit in every pose. Sizes and places in metres of the model.
func _build_bulk() -> void:
	for q: Array in [["Root", Vector3(1.74, 0.56, 2.10), Vector3(0.0, 0.0, 0.05)], ["Foot1", Vector3(1.58, 0.52, 0.92), Vector3(-0.01, 0.02, 0.33)], ["Foot3", Vector3(1.10, 0.50, 0.70), Vector3(-0.04, 0.02, -0.02)], ["Foot3", Vector3(0.62, 0.40, 0.60), Vector3(-0.04, -0.03, -0.48)], ["Neck", Vector3(1.20, 1.0, 0.96), Vector3(-0.03, 0.28, 0.17)], ["Head", Vector3(1.62, 0.92, 1.0), Vector3(-0.05, 0.22, 0.02)], ["EyeL", Vector3(0.40, 0.92, 0.38), Vector3(-0.03, 0.46, 0.06)], ["EyeR", Vector3(0.40, 0.92, 0.38), Vector3(0.0, 0.46, 0.06)]]:
		var box := BoxShape3D.new()
		box.size = q[1] * SIZE
		_solid(q[0], box, q[2])
	var wheel := CylinderShape3D.new()
	wheel.radius = 1.27 * SIZE
	wheel.height = 1.45 * SIZE
	_solid("Shell", wheel, Vector3(0.08, 1.20, 0.03), Basis(Vector3.BACK, PI * 0.5))
	for q: Array in [["Gold", 0.56, Vector3(0, 0.55, 0)], ["Shroom1", 0.36, Vector3(0, 0.40, 0)], ["Shroom2", 0.34, Vector3(0, 0.34, 0)], ["Shroom3", 0.34, Vector3(0, 0.22, -0.04)]]:
		_bump_bone(q[0], q[1], q[2])


func _solid(bone: String, s: Shape3D, off: Vector3, turned := Basis.IDENTITY) -> void:
	var c := _bump(s, Vector3.ZERO)
	c.set_meta("bone", bone)
	c.set_meta("off", off)
	c.set_meta("lies", turned)


func rings() -> PuffRings: return level.parts.get("puffs") as PuffRings
## Can the rings be turned now?
func turning() -> bool: return state.mode in ["awake", "swell", "slam"]
## Are the buttons of this explorer stuck?
func stuck(who: String) -> bool: return turning() and round_() > 0 and state.eye == who
func helpless() -> bool: return state.mode == "down"
func drowsy() -> bool: return state.mode == "home" and _t > 2.0
func heart() -> Vector3: return spot + Vector3(0, 3.0, 0)
## What lies under her head (0) and under her tail (1), once the rings have come to rest.
func end(k: int) -> int: return _ends[k]


## Have the flowers come out of the ground?
func blooming() -> bool:
	match state.mode:
		"still":
			return false
		"enter":
			return _t > ENTER - 1.0
		"hit":
			return _t > 1.75 and state.hp > 0
		"up":
			return _t > 1.15
		"home":
			return _t > 2.1
	return true


## Do they lie flat, because she falls on them?
func crushing() -> bool: return state.mode in ["tip", "down"] or state.mode == "yawn" and _t > 1.35


## How far the crest of the wave is away from her, below 0 when there is none.
func wave_reach() -> float:
	var w := _w + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
	return w * SPEED if w >= 0.0 and w < 3.8 else -1.0


## Seconds until the crest is under this explorer; below 0 it has passed, INF when there is no wave.
func _left(p: Player) -> float:
	return Vector2(p.global_position.x - BED.x, p.global_position.z - BED.z).length() / SPEED - _w if _w < 3.8 else INF


## The look wears off (round three): 0 to 1.
func _weary() -> float:
	return clampf((level.clock - float(state.at) - LOOK * ease_() + 1.5) / 1.5, 0.0, 1.0) if round_() == 2 and turning() else 0.0


# --- Host: the rules -----------------------------------------------------------------------------

func wake() -> void:
	super()
	rings().deal(0, 0)
	level.set_state("hedge", {"up": true, "open": false})


func _enter(mode: String, more := {}) -> void:
	_did.clear()
	super(mode, more)


func _once(at: float, what: String) -> bool:
	if _time < at or _did.has(what):
		return false
	_did[what] = true
	return true


func steps(_delta: float) -> void:
	var r := round_()
	match state.mode:
		"enter":
			if _time > ENTER:
				_begin()
		"awake":
			if _asleep_now():
				pass
			elif level.clock > float(state.next):
				_enter("swell")
			else:
				_wander()
		"swell": # a blossom in time even spares you the wave
			if _asleep_now():
				pass
			elif _time > SWELL * ease_():
				_enter("slam", {"wave": level.clock + FALL})
			else:
				_wander()
		"slam":
			if _time > 0.75:
				_enter("awake", {"next": level.clock + (PERIOD[r] - 0.45) * ease_() - SWELL})
		"yawn":
			if _time > 2.0:
				_enter("tip")
		"tip":
			if _once(0.75, "open"): # not before she has come down
				level.set_state("hedge", {"open": true})
			if _time > 1.0:
				_enter("down", {"bop": [], "pressed": 0.0})
		"down":
			var by: Array = state.bop
			if by.size() == 1 and level.clock - float(state.pressed) > SPRING[r] * ease_(): # it has come up again
				level.set_state(id, {"bop": []})
			elif by.is_empty() and _time > DOWN * ease_():
				_enter("up", {"fails": int(state.fails) + 1})
		"up":
			if _once(0.95, "deal"):
				rings().deal(r, state.fails)
			if _once(1.25, "shut"):
				level.set_state("hedge", {"open": false})
			if _time > 2.0:
				_begin()
		"hit":
			if state.hp > 0 and _once(1.35, "deal"):
				rings().deal(r, 0)
			if _once(1.5, "shut"):
				level.set_state("hedge", {"open": false})
			if _time > 2.6:
				if state.hp <= 0:
					_enter("home")
				else:
					_begin()
		"home":
			if _time > 4.6:
				_enter("asleep")
	spot = _where(_time)
	_to_yaw = SIDE_ON


## Where she is, `t` seconds into this mode.
func _where(t: float) -> Vector3:
	var u := 0.0 # how far she has slid toward you
	match state.mode:
		"still":
			return DEN
		"enter": # she pushes off four times
			var q := clampf((t - 1.0) / 3.0, 0.0, 1.0)
			return DEN.lerp(BED, q - 0.034 * sin(q * TAU * 4.0))
		"tip":
			u = smoothstep(0.08, 0.80, t)
		"down":
			u = 1.0
		"hit":
			u = 1.0 - smoothstep(0.55, 1.45, t)
		"up":
			u = 1.0 - smoothstep(0.25, 1.15, t)
	return BED + Vector3(0, 0, SLIDE * u)


## A round begins. She looks at whoever hopped last, and that was the second bop.
func _begin() -> void:
	var r := round_()
	if int(rings().state.round) != r:
		rings().deal(r, state.fails)
	var eye: String = "" if r == 0 else (state.hero if state.hero != "" else "orange")
	_enter("awake", {"eye": eye, "at": level.clock, "next": level.clock + FIRST[r] * ease_(), "bop": []})


func _asleep_now() -> bool:
	if not rings().right() or rings().busy > 0.0:
		return false
	_enter("yawn")
	return true


func _wander() -> void:
	if round_() == 2 and level.clock - float(state.at) > LOOK * ease_():
		level.set_state(id, {"eye": level.other(state.eye), "at": level.clock})


## Host: this explorer has hopped. A jump over the wave does not count.
func _heard(who: String, dodge: bool) -> void:
	if who != "" and not dodge and round_() > 0 and turning():
		level.set_state(id, {"eye": who, "at": level.clock})


## Somebody pulls at a button that is stuck: for a while the friend is told to hop, and she is amused.
func tugged(who: String) -> void:
	_tugs[who] = level.clock
	rig.knock("hop", 1.6)
	rig.knock("pop", 4.0)


func grip_word(who: String, _id: String) -> String:
	return "BOP" if state.mode == "down" and not who in state.bop else ""


func gripped(who: String, _id: String) -> void:
	if state.mode != "down" or who in state.bop:
		return
	var by: Array = state.bop + [who]
	if by.size() > 1:
		score("hit", {"hero": who, "bop": by})
	else:
		level.set_state(id, {"bop": by, "pressed": level.clock})


func grip_at() -> Vector3: return Vector3(rig.gold_at().x, HOME.y, rig.gold_at().z + 0.3)


# --- Every phone judges its own explorers ----------------------------------------------------------
# What you see and what you do belong together only on your own phone. So the phone of the explorer
# decides whether a hop was a hop and whether the wave has caught somebody, and tells the host.

func _physics_process(delta: float) -> void:
	super(delta)
	for c: CollisionShape3D in _bulk.get_children():
		if c.has_meta("lies") and visible:
			c.global_basis = rig.lies(c.get_meta("bone")) * (c.get_meta("lies") as Basis)
	if _w < 90.0 and (level.started or level.offline):
		_w += delta
	for p: Player in level.players.values():
		if p.local:
			_feel_hop(p)
			_feel_wave(p)
			_make_way(p)


func _feel_hop(p: Player) -> void:
	var up := p.velocity.y > 4.0 and not p.is_on_floor() and p.hurt_left < 1.2 and not p.down and level.clock > float(_shoved.get(p.who, -9.0)) + 0.4
	if up and not _rising.get(p.who, false) and turning():
		var left := _left(p)
		var dodge := left < 1.1 and left > -0.2
		if level.is_host():
			_heard(p.who, dodge)
		else:
			_tell_hop.rpc_id(1, dodge)
		if round_() > 0 and not dodge: # "look at me!"
			Fx.ring(level, p.global_position + Vector3(0, 0.1, 0), VIOLET.lightened(0.3), 2.2, 0.4)
	_rising[p.who] = up


@rpc("any_peer", "call_remote", "reliable")
func _tell_hop(dodge: bool) -> void:
	if level.is_host():
		_heard(Net.character_of(multiplayer.get_remote_sender_id()), dodge)


func _feel_wave(p: Player) -> void:
	if _w < 0.0 or _w > 3.8 or _judged.has(p.who):
		return
	var left := _left(p)
	if left > GRACE:
		return
	if left < -GRACE - 0.1: # it was already past when this explorer came
		_judged[p.who] = true
		return
	if not p.is_on_floor(): # nothing else helps: the wave shakes the buttons too, so standing on one is no way out
		_safe[p.who] = true
	if left > -GRACE:
		return
	_judged[p.who] = true
	if _safe.has(p.who) or p.down:
		return
	if level.is_host():
		_struck(p.who)
	else:
		_tell_struck.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _tell_struck() -> void:
	if level.is_host():
		_struck(Net.character_of(multiplayer.get_remote_sender_id()))


func _struck(who: String) -> void:
	if who != "" and fighting():
		level.hurt(who, (level.players[who] as Player).global_position + Vector3(0, 0, -1))


## Whoever is still at the golden mushroom when it springs back is thrown out of the rings by it.
func _make_way(p: Player) -> void:
	if turning() and p.global_position.z < KERB - 0.1: # nobody stays locked in behind it
		p.teleport(Vector3(p.global_position.x, 1.05, KERB + 2.2))
		return
	var on: bool = state.mode == "hit" and _t > 0.42 or state.mode == "up" and _t > 0.12 or state.mode in ["awake", "home"] and _t < 0.5
	if not on or p.global_position.z > KERB + 0.30: # whoever stands in front of the kerb is not touched
		return
	_shoved[p.who] = level.clock # she did that, it is no hop
	if p.is_on_floor() and p.velocity.z < 3.0:
		p.velocity.y = 5.4
	p.velocity.z = 6.5


# --- For the explorers ------------------------------------------------------------------------------

func view(_p: Player, x: Vector3) -> Array:
	var far := x.x - RINGS.x
	var dx := 0.45 + clampf(far * 0.14, -0.8, 0.8) + signf(far) * maxf(absf(far) - 8.0, 0.0) * 0.75
	if state.mode == "enter":
		dx += clampf((spot.x - BED.x) * 0.40, 0.0, 3.2)
	if state.mode in ["tip", "down"] or state.mode == "hit" and _t < 0.7: # closer, she lies right in front of you
		return [Vector3(RINGS.x + dx, 9.0, 13.6), Vector3(RINGS.x + dx, 2.1, -0.4)]
	return [Vector3(RINGS.x + dx, 9.9, 14.6), Vector3(RINGS.x + dx, 2.2, -1.8)]


## Who has to turn next, "" when either of them could.
func needed() -> String:
	var r := rings()
	if _need[1] != [r.state.round, r.state.s]:
		var all := {}
		for m: int in r.puffs().best(r.state.s):
			all[r.logic().who(m)] = true
		_need = [all.keys()[0] if all.size() == 1 else "", [r.state.round, r.state.s]]
	return _need[0]


## Does this explorer want to turn and can't? Then the friend has to hop.
func _waits(who: String) -> bool:
	return stuck(who) and (needed() == who or level.clock - float(_tugs.get(who, -99.0)) < 4.0)


func task(who: String) -> String:
	var mate := level.other(who)
	match state.mode:
		"awake", "swell", "slam":
			if round_() > 0 and level.clock - _news < 3.4: # what is new
				return NEWS[round_() - 1]
			if level.players[mate].down:
				return "Help %s up!" % mate.capitalize()
			if (_waits(mate) or _waits(who)) and _left(level.players[who]) < 1.1 and _left(level.players[who]) > -0.2:
				return "Jump over the wave first!"
			if _waits(mate):
				return "Hop! She must look at you"
			if _waits(who):
				return "She stares: %s has to hop" % mate.capitalize()
			return TASKS[round_()]
		"yawn", "tip":
			return "She is falling asleep!"
		"down":
			if who in state.bop:
				return "Now %s has to bop it!" % mate.capitalize()
			return "Bop the golden mushroom, both!" if state.bop.is_empty() else "Now you, before it springs back!"
		"up":
			return "She woke up again. Once more!"
		"hit", "home":
			return "Got her!"
	return "The snail wakes up"


func hint(_who: String) -> String:
	if round_() == 0:
		return "Two blossoms are full of sleep. Turn the rings until one lies under her head and one under her tail. Only the left ring reaches her head, only the right one her tail."
	return "She stares at whoever hopped last, and then those buttons are stuck. If your friend wants to turn, you hop. The two blossoms change rings where the rings cross."


func plan(who: String, _lead: bool) -> Array:
	var mate := level.other(who)
	match state.mode:
		"down":
			return ["wait"] if who in state.bop else ["press", "boss_gold"]
		"yawn", "tip":
			return ["go", Vector3(RINGS.x + (-0.5 if who == "orange" else 0.8), 1.0, KERB + 1.0), 0.4]
		"awake", "swell", "slam":
			pass
		_:
			return ["near", "rings_%d" % (0 if who == "orange" else 3)]
	var r := rings()
	var key := [r.state.round, r.state.s, state.eye]
	if _plans.get(who, [[]])[0] != key: # my next turn, and whether it can be made right away
		var way := r.logic().solve(r.state.s)
		var mine := way.filter(func(m): return r.logic().who(m) == who)
		var now := r.puffs().best(r.state.s).filter(func(m): return r.logic().who(m) == who)
		_plans[who] = [key, now[0] if now else -1, mine[0] if mine else (0 if who == "orange" else 3)]
	var now_: int = _plans[who][1]
	var knob := "rings_%d" % (now_ if now_ >= 0 else _plans[who][2])
	if not r.rested() or r._still < THINK or r.right():
		return ["near", knob]
	if now_ >= 0 and not stuck(who):
		return ["press", knob]
	var me: Player = level.players[who]
	if round_() > 0 and needed() == mate and not (_left(me) < 1.2 and _left(me) > -0.25):
		if state.eye == mate or round_() == 2 and _weary() > 0.0: # so the friend can turn
			return ["hop"]
	return ["near", knob]


func danger(who: String) -> Array:
	var left := _left(level.players[who])
	return ["hop"] if left < 0.40 and left > -0.05 else []


func words(who: String) -> Array:
	if not turning() or not rings().rested():
		return []
	if _waits(who):
		return ["Hop! She must look at you", "snailhop%d" % round_()]
	if round_() == 0 and _t > 0.8:
		return ["You turn the %s ring, I turn the %s one" % (["left", "right"] if who == "coral" else ["right", "left"]), "snailrings"]
	if rings()._still > 11.0 and needed() == level.other(who) and not stuck(level.other(who)):
		return ["Your ring is next, I wait for you", "snailturn%d" % round_()]
	return []


## Where somebody could stand without thinking: none of it may ever be enough.
func parking() -> Array: return [["go", Vector3(76.6, 1.05, 5.5)], ["go", Vector3(80.5, 1.05, 5.8)], ["go", Vector3(84.4, 1.05, 5.5)], ["go", Vector3(92.5, 1.05, 5.0)]]
func stands() -> Array: return [Vector3(76.6, 1, 5.55), Vector3(79.0, 1, 5.55), Vector3(82.0, 1, 5.55), Vector3(84.4, 1, 5.55), Vector3(80.0, 1, 4.0), Vector3(81.3, 1, 4.0)]


# --- What everybody sees ------------------------------------------------------------------------------

func pose() -> String:
	match state.mode:
		"still":
			return "den"
		"enter":
			if _t < 0.45:
				return "den"
			return "wake" if _t < 1.0 else ("crawl" if _t < 4.0 else "rest")
		"awake":
			return "nod" if _ends[0] == 1 else ("limp" if _ends[1] == 1 else "rest")
		"swell":
			return "tuck"
		"slam":
			return "jump" if _t < FALL - 0.10 else ("slam" if _t < 0.62 else "rest")
		"yawn":
			return "yawn" if _t < 0.95 else ("sway_r" if _t < 1.45 else "sway_l")
		"tip", "down":
			return "tipped"
		"up":
			return "tipped" if _t < 0.12 else ("roll_up" if _t < 1.1 else "rest")
		"hit":
			return "tipped" if _t < 0.42 else ("roll_up" if _t < 1.6 else "rest")
		"home":
			return "rest" if _t < 1.9 else "pillow"
		"asleep":
			return "pillow"
	return "rest"


func changed(old: Dictionary, instant: bool) -> void:
	if instant:
		spot = _where(_t)
		_goal = spot
		_was = spot
		_to_yaw = SIDE_ON
		_w = level.clock - float(state.wave) if fighting() else 99.0
		_safe.clear()
		_judged.clear()
		_ends = [0, 0]
		_said = round_() if fighting() else -1
		_news = level.clock
		rig.place(spot, SIDE_ON, pose())
		if state.mode == "asleep" and rings():
			_flowering(true)
		return
	if old.get("wave", 0.0) != state.wave and state.mode == "slam":
		_w = -FALL
		_safe.clear()
		_judged.clear()
	if old.get("eye", "") != state.eye and state.eye != "" and turning(): # her eyes swing over
		rig.knock("pop", 7.0)
		rig.knock("nod", 1.5)
		Sfx.play("boing", 1.0, 0.0, rig.eye("L"))
		Sfx.play("slime_grab", 1.0, 2.0, level.players[state.eye].global_position)
		if old.get("eye", "") != "":
			Sfx.play("slime_tear", 1.0, 0.0, level.players[old.eye].global_position)
	var had: Array = old.get("bop", [])
	if state.mode == "down" and had.size() != state.bop.size():
		_bopped(had.is_empty())
	if old.get("mode", "") == state.mode:
		return
	match state.mode:
		"still": # the fight starts again: she is back in her den
			spot = DEN
			_goal = spot
			_was = spot
			_w = 99.0
			_spots.clear()
			rig.place(spot, SIDE_ON, pose())
		"enter":
			_ends = [0, 0]
			_w = 99.0
			_said = -1
		"awake":
			if round_() != _said: # later rounds say it in the task line: a message would hide her eyes
				_said = round_()
				_news = level.clock
				rings()._still = -0.8 # time to look around first
				if _said == 0:
					level.toast.emit("Turn the sleepy blossoms under her head and tail")
		"swell":
			Sfx.play("charge", 0.78, 1.0, spot)
		"yawn":
			Sfx.play("snail_yawn", 1.0, 5.0, rig.eye("L"))
		"tip":
			Sfx.play("timber", 0.62, 4.0, spot)
			Sfx.play("rope_tight", 0.55, 2.0, spot)
		"up":
			Sfx.play("snail_oof", 0.9, 3.0, spot)
			Sfx.play("whoosh", 0.7, 2.0, spot)
		"hit":
			ring()
			rig._flash = 0.45 # all white would blind you in this dark wood
			Sfx.play("mushroom", 0.80, 5.0, rig.gold_at())
			Sfx.play("snail_oof", 1.08, 4.0, spot)


## One of them has bopped the golden mushroom, or it has come up again.
func _bopped(back: bool) -> void:
	var g := rig.gold_at()
	if not back: # it boings back up
		rig.pressed = 0.0
		Sfx.play("mushroom", 1.1, 2.0, g)
		return
	rig.knock("flat", 9.0)
	Sfx.play("mushroom", 0.72, 4.0, g)
	Sfx.play("crown_hit", 1.25, -5.0, g)
	Fx.sparkle(level, g, Color(1.0, 0.86, 0.40), 18)
	level.shake(0.10)
	var h: Player = level.players.get(state.bop[0])
	if h and h.local:
		h.facing = atan2(g.x - h.global_position.x, g.z - h.global_position.z)
		h.press_jump()


func moments() -> void:
	match state.mode:
		"enter":
			if cue(0.45, "eyes"):
				rig.knock("pop", 9.0)
				Sfx.play("boing", 0.85, 3.0, rig.eye("L"))
				Fx.dust(level, spot + Vector3(-1, 3, 1), 16)
			if cue(0.62, "voice"):
				Sfx.play("snail_moan", 1.0, 5.0, spot)
				level.shake(0.22)
			for i in 4:
				if cue(1.0 + i * 0.75, "push%d" % i):
					Sfx.play("whoosh", 0.55, 2.0, spot)
					Sfx.play("squelch", 1.0, 5.0, spot)
					Fx.dust(level, spot + Vector3(2.6, 0.1, 0.6), 7)
			if cue(4.05, "there"):
				rig.thump(0.55)
				Sfx.play("land", 0.6, 6.0, spot)
				level.shake(0.14)
				Fx.dust(level, spot + Vector3(-2, 0.1, 1.2), 12)
			for i in 3:
				if cue(ENTER - 0.95 + i * 0.16, "grow%d" % i):
					Sfx.play("mushroom", 0.95 + i * 0.12, -4.0, RINGS)
		"swell":
			if cue(0.30, "gather"):
				for i in 9:
					Fx.burst(level, spot + Vector3(randf_range(-2.6, 2.6), 0.1, 1.6), {"size": 0.12, "glow": true, "amount": 3, "life": 0.7, "speed": 2.6, "spread": 14.0, "gravity": 1.0, "colors": [Color(1.0, 0.36, 0.18), VIOLET.lightened(0.2)]})
		"slam":
			if cue(0.02, "up"):
				Sfx.play("whoosh", 0.6, 4.0, spot)
			if cue(FALL, "crash"):
				rig.thump(1.0)
				Sfx.play("eagle_slam", 0.80, 2.0, spot)
				Sfx.play("wave_roll", 1.0, 3.0, spot)
				level.shake(0.42)
				_dirt(spot + Vector3(0, 0, 1.6), 34, 8.0)
				Fx.dust(level, spot + Vector3(-2.4, 0.1, 1.4), 16)
				Fx.dust(level, spot + Vector3(2.4, 0.1, 1.4), 16)
				if level.me().is_on_floor():
					Settings.buzz(40)
		"yawn":
			for i in 5:
				if cue(0.15 + i * 0.16, "breath%d" % i): # she draws the sleep in
					for k in 2:
						var at := RINGS + rings().spot([Puffs.HEAD, Puffs.TAIL][k]) + Vector3(0, 0.7, 0)
						var c := rings().colour(k)
						Fx.burst(level, at, {"size": 0.13, "glow": true, "amount": 6, "life": 0.9, "speed": 2.8, "spread": 24.0, "gravity": 0.6, "dir": Vector3(0, 1.0, -0.8), "colors": [c, c.lightened(0.4)]})
			if cue(0.98, "sway"):
				Sfx.play("rope_tight", 0.6, 0.0, spot)
			if cue(1.46, "sway2"):
				Sfx.play("rope_tight", 0.5, 2.0, spot)
		"tip":
			if (rig as ShroomshellRig).a.roll_over >= 0.97 and cue(0.0, "crash"):
				rig.thump(0.8)
				Sfx.play("shell_thud", 1.0, 3.0, spot)
				Sfx.play("snail_oof", 0.8, 0.0, spot)
				level.shake(0.46)
				var at := spot + Vector3(0, 0.1, 3.0)
				StormFx.wave(level, at, 3.4, 0.55, MOSS)
				_dirt(at, 26, 6.5)
				Fx.burst(level, at + Vector3(0, 0.6, 0), {"size": 0.17, "glow": true, "amount": 46, "life": 1.5, "speed": 7.5, "spread": 62.0, "gravity": -7.0, "damp": 1.4, "box": Vector3(2.4, 0.1, 0.8), "colors": [PuffRings.PINK, PuffRings.BLUE, PuffRings.MOON, Color(0.62, 0.36, 0.95)]})
				Settings.buzz(60)
		"up":
			if cue(0.14, "boing"):
				Sfx.play("boing", 1.15, 3.0, rig.gold_at())
			if cue(1.15, "back"):
				rig.thump(0.5)
				Sfx.play("land", 0.62, 5.0, spot)
				level.shake(0.16)
		"hit":
			if cue(0.42, "boing"): # the mushroom springs back and throws both out of the rings
				rig.knock("flat", -13.0)
				Sfx.play("boing", 1.0, 5.0, rig.gold_at())
				StormFx.burst(level, rig.gold_at(), [StormFx.GOLD, Color(1.8, 1.4, 0.6)], 18, 2.6, 0.14)
			if cue(1.42, "back"):
				rig.thump(0.6)
				Sfx.play("land", 0.60, 6.0, spot)
				level.shake(0.18)
			if cue(1.62, "dizzy"): # she shakes it off
				rig.knock("turn_L", 34.0)
				rig.knock("turn_R", -30.0)
				rig.knock("shell_r", 2.6)
				rig.knock("shake", 4.0)
				rig.knock("sway", 3.0)
				Sfx.play("snail_moan", 1.25, 2.0, rig.eye("L"))
			for i in 3:
				if state.hp > 0 and cue(1.78 + i * 0.16, "grow%d" % i):
					Sfx.play("mushroom", 0.95 + i * 0.12, -4.0, RINGS)
		"home":
			if cue(0.40, "give"):
				_give_away()
			if cue(2.0, "sleep"):
				Sfx.play("snail_yawn", 0.86, 2.0, spot)


func shows(delta: float) -> void:
	var r := rings()
	var s := rig as ShroomshellRig
	if r == null:
		return
	_look_under(r)
	var hearts: int = level.hearts.orange + level.hearts.coral
	if hearts < _hearts and turning(): # the wave has caught somebody: she giggles, and one eye goes round and round
		s.knock("turn_L", 46.0)
		s.knock("hop", 2.6)
		s.knock("shell_r", 1.8)
		Sfx.play("snail_oof", 1.45, 1.0, s.eye("L"))
	_hearts = hearts
	# where she looks
	var staring: bool = turning() and round_() > 0 and state.eye != ""
	var eye: Player = level.players.get(state.eye) if staring else null
	var weary := _weary()
	s.gaze = Vector3.INF
	if eye:
		var to := eye
		if weary > 0.25 and fmod(level.clock, 0.62) < 0.20: # her look begins to wander
			to = level.players[level.other(state.eye)]
		s.gaze = to.get_global_transform_interpolated().origin + Vector3(0, 1.1, 0)
	elif state.mode in ["awake", "swell"] or state.mode == "enter" and _t > 4.0: # round one: she watches the blossoms
		s.gaze = RINGS + r.spot(r.state.s[int(level.clock * 0.4) % 2]) + Vector3(0, 0.6, 0)
	elif state.mode == "enter" and _t > 0.45 or state.mode == "hit" and _t > 2.0:
		s.gaze = (level.me().global_position + level.friend().global_position) * 0.5 + Vector3(0, 1.2, 0)
	elif state.mode == "home" and _t < 1.9 and is_instance_valid(_prize): # there it goes
		s.gaze = _prize.global_position + Vector3(0, 0.8, 0)
	s.stare = move_toward(s.stare, 1.0 - weary * 0.5 if eye else 0.0, delta * 5.0)
	var left := 1.0 - (level.clock - float(state.at)) / (LOOK * ease_()) if round_() == 2 else 1.0
	_stare.look(delta, eye != null, [s.eye("L"), s.eye("R")], eye.get_global_transform_interpolated().origin if eye else BED, level.cam, weary, left)
	_glow.visible = s.stare > 0.02
	_glow.light_energy = s.stare * 1.6
	if _glow.visible:
		_glow.global_position = (s.eye("L") + s.eye("R")) * 0.5 + Vector3(0, -0.5, 0.9)
	for i in 2:
		_fill[i].position = spot + [Vector3(-3.6, 4.2, 4.6), Vector3(1.2, 4.6, 5.4)][i]
		_fill[i].light_energy = [2.6, 2.0][i] * (1.0 - 0.6 * s.asleep)
	# the light runs along her spiral while she gathers strength
	s.charge = clampf(_t / (SWELL * ease_()), 0.0, 1.0) if state.mode == "swell" else move_toward(s.charge, 0.0, delta * 3.0)
	# the golden mushroom under a hand
	if state.mode == "down" and state.bop.size() > 0:
		s.pressed = 1.0 - 0.85 * clampf((level.clock - float(state.pressed)) / (SPRING[round_()] * ease_()), 0.0, 1.0)
	elif state.mode == "hit" and _t < 0.42:
		s.pressed = 1.15
	else:
		s.pressed = 0.0
	_time_left()
	_wave.show_at(wave_reach(), level.me().global_position)
	var hopper := "" # hop!
	for who: String in level.players:
		if _waits(level.other(who)) and level.clock - _news > 1.2 and not level.players[who].down and not (_left(level.players[who]) < 1.1 and _left(level.players[who]) > -0.2):
			hopper = who
	_sign.visible = hopper != ""
	if hopper != "":
		var beat := fmod(level.clock * 1.5, 1.0) # it hops itself: quickly up, a short rest at the bottom
		_sign.global_position = level.players[hopper].get_global_transform_interpolated().origin + Vector3(0, 2.75 + sin(minf(beat * 1.6, 1.0) * PI) * 0.55, 0)
	var aid: Array = r.puffs().best(r.state.s) if turning() and hopper == "" and r.rested() and r._still > 4.0 and level.clock - _news > HELP else []
	aid = aid.filter(func(m): return not stuck(r.logic().who(m)))
	_aid.visible = not aid.is_empty()
	if _aid.visible:
		_aid.global_position = (level.parts["rings_%d" % aid[0]] as Node3D).global_position + Vector3(0, 2.5 + absf(sin(level.clock * 3.6)) * 0.30, 0)
		_aid.rotation.y = level.clock * 1.4
	for k in 2: # round one: here!
		var n := _arrows[k]
		n.visible = round_() == 0 and state.mode in ["awake", "swell", "slam"] and _ends[k] != 1
		if n.visible:
			n.global_position = RINGS + r.spot([Puffs.HEAD, Puffs.TAIL][k]) + Vector3(0, 1.55 + absf(sin(level.clock * 3.6)) * 0.30, 0)
			n.rotation.y = level.clock * 1.4
	_trail(delta)


## The ring round the golden mushroom. The left half waits for Orange and the right one for Coral;
## whoever has bopped, that half goes out. The blocks melt away with the time that is left.
func _time_left() -> void:
	var on: bool = state.mode == "down" and _t > 0.15
	var by: Array = state.bop
	var left: float = 1.0 - _t / (DOWN * ease_()) if by.is_empty() else 1.0 - (level.clock - float(state.pressed)) / (SPRING[round_()] * ease_())
	var g := rig.gold_at()
	var face := Basis.looking_at(g - level.cam.global_position) if on else Basis.IDENTITY
	for half in 2: # 0 Orange, on the left
		var n := _rest[half]
		n.visible = on and not ("orange" if half == 0 else "coral") in by and left > 0.0
		if not n.visible:
			continue
		n.global_transform = Transform3D(face, g + face.z * 0.2)
		n.multimesh.visible_instance_count = clampi(ceili(left * 8.0), 0, 8)
		for k in 8: # from below upward, so the last blocks are at the bottom
			var a := -PI * 0.5 + (k + 0.5) * PI / 8.0 * (-1.0 if half == 0 else 1.0)
			n.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * (1.42 + 0.05 * sin(level.clock * 6.0))))


## Compares what lies under her head and tail with a moment ago.
func _look_under(r: PuffRings) -> void:
	if state.mode in ["yawn", "tip", "down", "hit"]:
		_ends = [1, 1] if state.mode in ["yawn", "tip"] else [0, 0]
		return
	if not turning():
		_ends = [0, 0]
		return
	if not r.rested():
		return
	for k in 2:
		var now := r.puffs().under(r.state.s, [Puffs.HEAD, Puffs.TAIL][k])
		var was: int = _ends[k]
		if now == was:
			continue
		_ends[k] = now
		var at := RINGS + r.spot([Puffs.HEAD, Puffs.TAIL][k]) + Vector3(0, 0.8, 0)
		if now == 1:
			Sfx.play("light_on", 0.72 if k == 0 else 0.86, 0.0, at)
			Fx.sparkle(level, at, r.colour(k), 18)
		elif now == 2: # the wrong colour tickles
			_sneeze(k, at, r.colour(1 - k))
		elif was == 1:
			Sfx.play("light_off", 1.1, -4.0, at)


## Bits of moss and earth fly up.
func _dirt(at: Vector3, amount: int, speed: float) -> void:
	Fx.burst(level, at + Vector3(0, 0.2, 0), {"size": 0.24, "amount": amount, "life": 1.0, "speed": speed, "spread": 56.0, "gravity": -19.0, "box": Vector3(2.2, 0.05, 0.6), "colors": MOSS + [Color(0.34, 0.24, 0.30)]})
	Fx.burst(level, at + Vector3(0, 0.1, 0), {"size": 0.32, "amount": amount, "life": 0.8, "speed": speed * 0.55, "spread": 88.0, "gravity": 1.2, "damp": 4.5, "box": Vector3(2.6, 0.05, 0.8), "colors": [Color(0.42, 0.60, 0.52), Color(0.50, 0.46, 0.62)]})


func _sneeze(k: int, at: Vector3, c: Color) -> void:
	rig.knock("nod", -7.0)
	rig.knock("pop", 6.0)
	rig.knock("hop", 2.4)
	rig.knock("shell", 1.4 if k else -1.4)
	Sfx.play("snail_oof", 1.25, 3.0, at)
	Sfx.play("slime_tear", 0.9, 2.0, at)
	Fx.burst(level, at + Vector3(0, 0.5, 0), {"size": 0.16, "glow": true, "amount": 26, "life": 0.9, "speed": 5.0, "spread": 40.0, "gravity": -3.0, "damp": 2.0, "dir": Vector3(-0.4 if k == 0 else 0.4, 0.9, 0.9), "colors": [c, c.lightened(0.4), Color(0.75, 0.72, 0.80)]})


# --- Building --------------------------------------------------------------------------------------------

func _build() -> void:
	rig.skin.set_shader_parameter("lift", 0.85) # a dark snail before a dark hill: a lighter skin and a bright edge
	rig.skin.set_shader_parameter("edge", 0.75)
	rig.skin.set_shader_parameter("rim", Color(0.72, 0.66, 1.0))
	Hum.on(rig, "loop_slab", -5.0, 5.0)
	if _small.is_empty(): # while the level is still loading, so nothing stutters later
		for i in 3:
			_small.append(Vox.mesh(_mushroom(0.44 + 0.16 * i, 0.17), 0.0))
	_wave = FloorWave.new(BED, Rect2(68.5, -7.5, 26.5, 14.5))
	add_child(_wave)
	_stare = Stare.new()
	add_child(_stare)
	_glow = Props.light(Vector3.ZERO, VIOLET.lightened(0.15), 0.0, 6.0)
	add_child(_glow)
	# a dark snail in a dark wood: light from the front
	for q: Array in [[Vector3(-3.6, 4.2, 4.6), Color(0.86, 0.84, 1.0), 2.6, 7.5], [Vector3(1.2, 4.6, 5.4), Color(0.90, 0.80, 1.0), 2.0, 8.0]]:
		var l := Props.light(q[0], q[1], q[2], q[3])
		add_child(l)
		_fill.append(l)
	for k in 3:
		var c := Color(1.0, 1.0, 1.0)
		var n := Vox.node([[Vector3(0, 0.42, 0), Vector3(0.20, 0.40, 0.20), c, true], [Vector3(0, 0.16, 0), Vector3(0.56, 0.15, 0.20), c, true], [Vector3(0, 0.02, 0), Vector3(0.36, 0.15, 0.20), c, true], [Vector3(0, -0.12, 0), Vector3(0.16, 0.15, 0.20), c, true]], 0.0)
		loose(n)
		if k < 2:
			_arrows.append(n)
		else:
			_aid = n
	var w := Color(1.0, 1.0, 1.0)
	var plain := ShaderMaterial.new()
	plain.shader = preload("res://shaders/puff.gdshader")
	plain.set_shader_parameter("glow", 0.35)
	_sign = Vox.node([[Vector3(0, -0.40, 0), Vector3(0.24, 0.50, 0.16), w], [Vector3(0, -0.07, 0), Vector3(0.90, 0.16, 0.16), w], [Vector3(0, 0.09, 0), Vector3(0.66, 0.16, 0.16), w], [Vector3(0, 0.25, 0), Vector3(0.42, 0.16, 0.16), w], [Vector3(0, 0.41, 0), Vector3(0.18, 0.16, 0.16), w]], 0.02, plain)
	(_sign as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	loose(_sign)
	for half in 2:
		var c := ShaderMaterial.new()
		c.shader = preload("res://shaders/puff.gdshader")
		c.set_shader_parameter("glow", 0.9)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Vox.mesh([[Vector3.ZERO, Vector3(0.20, 0.36, 0.20), Props.who_color("orange" if half == 0 else "coral").lightened(0.08)]], 0.03, c)
		mm.instance_count = 8
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.custom_aabb = AABB(Vector3(-2, -2, -1), Vector3(4, 4, 2))
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		loose(n)
		_rest.append(n)
	var plate := BoxMesh.new()
	plate.size = Vector3(1.0, 0.04, 1.0)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/puff.gdshader")
	m.set_shader_parameter("glow", 0.7)
	plate.material = m
	_slime = MultiMesh.new()
	_slime.transform_format = MultiMesh.TRANSFORM_3D
	_slime.use_colors = true
	_slime.mesh = plate
	_slime.instance_count = 60
	_slime.visible_instance_count = 0
	var t := MultiMeshInstance3D.new()
	t.multimesh = _slime
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	t.custom_aabb = AABB(Vector3(68, 0, -9), Vector3(28, 3, 10))
	t.set_meta("soft", true)
	add_child(t)


## Slime that she leaves behind. It glows for a while and dries up.
func _trail(_delta: float) -> void:
	if state.mode == "enter" and _t > 1.0 and _t < 4.0:
		var at := spot + Vector3(2.9, 0, 0)
		if _spots.is_empty() or (_spots[-1][0] as Vector3).distance_to(at) > 0.42:
			_spots.append([at + Vector3(0, 0, randf_range(-0.25, 0.25)), level.clock, randf_range(-0.2, 0.2)])
			if _spots.size() > 60:
				_spots.pop_front()
	while not _spots.is_empty() and level.clock - float(_spots[0][1]) > 7.0:
		_spots.pop_front()
	_slime.visible_instance_count = _spots.size()
	for i in _spots.size():
		var q: Array = _spots[i]
		var age: float = level.clock - float(q[1])
		var k := clampf(age * 6.0, 0.0, 1.0) * clampf((7.0 - age) / 2.5, 0.0, 1.0)
		_slime.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[2]).scaled(Vector3(maxf(0.55 * k, 0.01), 1.0, maxf(1.5 * k, 0.01))), (q[0] as Vector3) + Vector3(0, 0.02, 0)))
		_slime.set_instance_color(i, Color(0.26, 0.16, 0.62).lerp(Color(0.16, 0.62, 0.66), fposmod(q[0].x * 0.37, 1.0)))


## The golden mushroom as an object of its own, a dome of little blocks like the one on her back.
## k: how wide it is in metres, u: how big its blocks are at a width of one metre
static func _mushroom(k: float, u := 0.10, g := Color(1.0, 0.67, 0.16)) -> Array:
	var b := [[Vector3(0, 0.21, 0), Vector3(0.20, 0.42, 0.20), Color(0.97, 0.86, 0.66)], [Vector3(0, 0.04, 0), Vector3(0.30, 0.08, 0.30), Color(0.88, 0.74, 0.52)]]
	var y := 0.0
	while y < 0.55:
		var r := 0.52 * sqrt(1.0 - pow(y / 0.60, 2.0)) # how wide the dome is at this height
		var z := -0.5 + u * 0.5
		while z < 0.5:
			var wide := snappedf(2.0 * sqrt(maxf(r * r - z * z, 0.0)), u)
			if wide > 0.0:
				b.append([Vector3(0, 0.38 + y + u * 0.5, z), Vector3(wide, u, u), g.darkened(0.16).lerp(g.lightened(0.22), y / 0.55)])
			z += u
		y += u
	return b.map(func(q): return [q[0] * k, q[1] * k, q[2]])


## Her golden mushroom comes loose, turns over once and lands in the middle of the rings.
func _give_away() -> void:
	var from := rig.gold_at() - Vector3(0, 0.45, 0) * SIZE
	give(_mushroom(SIZE), RINGS, Vector3.ZERO, true)
	var c := _prize
	c.global_position = from
	rig.knock("shell", 2.0)
	Sfx.play("mushroom", 0.9, 4.0, from)
	Sfx.play("crown_fly", 1.0, 2.0, from)
	var way := func(u: float):
		c.global_position = from.lerp(RINGS, u) + Vector3(0, 1.3 * 4.0 * u * (1.0 - u), 0)
		c.rotation = Vector3(TAU * u, 0, 0)
	var t := c.create_tween()
	t.tween_method(way, 0.0, 1.0, 1.15)
	t.tween_callback(func():
		c.rotation = Vector3.ZERO
		Sfx.play("crown_land", 1.0, 3.0, RINGS)
		StormFx.wave(level, RINGS, 2.6, 0.4, MOSS)
		Fx.sparkle(level, RINGS + Vector3(0, 0.8, 0), Color(1.0, 0.86, 0.40), 30)
		level.shake(0.16)
		_flowering())
	t.tween_property(c, "scale", Vector3(1.25, 0.6, 1.25), 0.08)
	t.tween_property(c, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static var _small: Array[Mesh] = [] ## three small golden mushrooms


## It has taken root there: it grows, small ones pop up round it, and all the buds open.
func _flowering(instant := false) -> void:
	if instant:
		give(_mushroom(SIZE), RINGS, Vector3.ZERO, true)
	rings().garden()
	var c := _prize
	var ray := Node3D.new() # its light falls into the dark wood
	for i in 2:
		var q := Props.sun_ray(Vector2(2.6, 7.0), 0.50, Color(1.0, 0.76, 0.30))
		q.position.y = 4.4
		q.rotation = Vector3(0, PI * 0.5 * i, PI)
		ray.add_child(q)
	c.add_child(ray)
	var spores := Fx.emitter({"size": 0.10, "glow": true, "once": false, "amount": 26, "life": 3.2, "speed": 0.9, "spread": 60.0, "gravity": 0.22, "box": Vector3(1.2, 0.3, 1.2), "colors": [Color(1.0, 0.84, 0.36), Color(1.0, 0.95, 0.70)], "shape": [Vector2(0, 0), Vector2(0.3, 1), Vector2(1, 0)]})
	spores.position.y = 1.3
	c.add_child(spores)
	var lamp := Props.light(RINGS + Vector3(0, 3.2, 1.6), Color(1.0, 0.78, 0.38), 0.0, 13.0)
	lamp.top_level = true
	c.add_child(lamp)
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var n := MeshInstance3D.new()
		n.mesh = _small[i % 3]
		n.top_level = true
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		c.add_child(n)
		n.global_transform = Transform3D(Basis(Vector3.UP, a * 3.0).scaled(Vector3.ONE * (1.0 if instant else 0.01)), RINGS + Vector3(cos(a) * 1.62, 0, sin(a) * 1.62))
		if not instant:
			var t := n.create_tween()
			t.tween_interval(0.95 + i * 0.09)
			t.tween_callback(func(): Sfx.play("mushroom", 1.15 + i * 0.05, -9.0, RINGS))
			t.tween_property(n, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if instant:
		c.scale = Vector3.ONE * 1.55
		lamp.light_energy = 3.4
		return
	ray.scale = Vector3(1, 0.01, 1)
	for p: Player in level.players.values():
		p.do_emote("cheer", 2.6)
	var u := c.create_tween()
	u.tween_interval(0.40)
	u.tween_callback(func():
		Sfx.play("mushroom", 0.55, 6.0, RINGS)
		Sfx.play("chime", 0.8, 2.0, RINGS))
	u.tween_property(c, "scale", Vector3.ONE * 1.55, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	u.parallel().tween_property(lamp, "light_energy", 3.4, 0.9)
	u.parallel().tween_property(ray, "scale", Vector3.ONE, 0.8)


# --- The kerb ----------------------------------------------------------------------------------------------

## A row of little mushrooms that grows between you and the rings when she comes, with an unseen
## wall over it. It opens when she lies in front of you, and only as far as you need. When she has
## been beaten the rings are a flower bed again, and nobody walks through flowers.
class Hedge extends Fence:
	const LEFT := 68.6
	const RIGHT := 95.2
	var _bits: Array[Node3D] = []
	var _shapes := {}
	var _out := 0.0

	func _ready() -> void:
		reach = 0.0
		from = Vector3(LEFT, 1, KERB)
		to = Vector3(RIGHT, 1, KERB)
		var r := RandomNumberGenerator.new()
		r.seed = 12
		var b := [[], [], []]
		var x := LEFT + 0.4 - global_position.x
		while x < RIGHT - 0.3 - global_position.x:
			var c: Color = [Color(0.30, 0.80, 0.84), Color(0.66, 0.42, 0.98), Color(0.42, 0.62, 0.98)][r.randi() % 3]
			var s := r.randf_range(0.75, 1.2)
			var z := r.randf_range(-0.08, 0.08)
			b[r.randi() % 3].append_array([[Vector3(x, 0.10 * s, z), Vector3(0.12, 0.20, 0.12) * s, Color(0.80, 0.76, 0.88)], [Vector3(x, 0.22 * s, z), Vector3(0.40, 0.11, 0.40) * s, c.darkened(0.22)], [Vector3(x, 0.30 * s, z), Vector3(0.26, 0.08, 0.26) * s, c]])
			x += r.randf_range(0.52, 0.74)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/puff.gdshader")
		m.set_shader_parameter("glow", 0.55)
		for q: Array in b:
			var n := Vox.node(q, 0.02, m)
			n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.visible = false
			add_child(n)
			_bits.append(n)
		_shapes.kerb = _wall_at(Level.UNSEEN, Vector3((LEFT + RIGHT) * 0.5, 5.5, KERB - 0.05), Vector3(RIGHT - LEFT, 9.0, 0.1)) # thin, so nobody is wedged in behind a button
		_shapes.water = _wall_at(Level.UNSEEN, Vector3((LEFT + RIGHT) * 0.5, 5.5, 7.05), Vector3(RIGHT - LEFT, 9.0, 0.3))
		_shapes.inner = _wall_at(Level.BEAST, Vector3((LEFT + RIGHT) * 0.5, 5.5, 1.95), Vector3(RIGHT - LEFT, 9.0, 0.3)) # only for explorers, she lies across it
		_shapes.bed = _wall_at(Level.UNSEEN, RINGS + Vector3(0, 2.2, 0), Vector3(PuffRings.R * 3.0 + 0.8, 4.4, PuffRings.R * 2.0 + 0.8))

	func _wall_at(layer: int, at: Vector3, size: Vector3) -> CollisionShape3D:
		var s := StaticBody3D.new()
		s.collision_layer = layer
		s.collision_mask = 0
		var box := BoxShape3D.new()
		box.size = size
		var c := CollisionShape3D.new()
		c.shape = box
		c.position = at - global_position
		c.disabled = true
		s.add_child(c)
		add_child(s)
		return c

	func apply(old: Dictionary, instant: bool) -> void:
		var b := level.parts.get("boss") as Boss
		_shapes.kerb.set_deferred("disabled", not state.up or state.open)
		_shapes.water.set_deferred("disabled", not state.up)
		_shapes.inner.set_deferred("disabled", not state.up)
		_shapes.bed.set_deferred("disabled", state.up or b == null or not b.over())
		if instant:
			_out = 1.0 if state.up and not state.open else 0.0
		elif (old.get("up", false) and not old.get("open", false)) != (state.up and not state.open):
			Sfx.play("mushroom", 1.3 if state.up and not state.open else 0.9, -6.0, Vector3(RINGS.x, 1, KERB))
		if level.companion:
			level.companion.remap(Rect2(LEFT, -4.5, RIGHT - LEFT, 11.4))

	func _process(delta: float) -> void:
		_out = move_toward(_out, 1.0 if state.up and not state.open else 0.0, delta * 1.8)
		for i in 3:
			var u := clampf(_out * 1.6 - i * 0.3, 0.0, 1.0)
			_bits[i].visible = u > 0.01
			_bits[i].scale.y = maxf(u * (1.0 + 0.5 * sin(u * PI)), 0.01)
