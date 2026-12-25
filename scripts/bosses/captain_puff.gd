class_name CaptainPuff
extends Boss
## The boss of Skyrail, a puffer fish who flies like an airship. He has stolen the parcels, and the
## bell of the station hangs under his chin. You ring it with his own parcels: he spits one at you,
## somebody puts it into the cart, Coral sets the rails with her wheel, Orange sends it, and it
## flies up a ramp to the place where the dots end.
## Round one: his bell hangs low all the time. Round two: he breathes. Big and round he has the bell
## under his chin and parcels bounce off, small he lets it hang; and each time he swells he moves on
## to the side where his lamp blinks. Round three: he watches the rails. As soon as the cart rolls
## and they point at him he takes fright and slips aside, so Coral has to follow him before the cart
## is at the points.
## He never goes where the rails point, so a friend who never turns the wheel can't win. And points
## that are still turning when the cart comes throw it back, so turning them to and fro does not help.

const SIZE := 1.65
const HOME := Vector3(MailRail.MID, 1.0, 1.5 - OUT)
const OUT := MailRail.REACH + 1.10 * SIZE ## metres from the points to the place under him
const FLOAT := MailRail.BELL + 0.30 * SIZE ## height of that place, so the bell hangs in the way of the parcels
const BIG := 2.9 ## seconds he stays big; a parcel needs a little longer from the station to the bell
const SMALL := [0.0, 3.2, 3.6]
const UP := [1.5, 1.5, 1.9] ## seconds the cart needs to the points
const LAMP := [1.7, 1.5, 0.45] ## seconds his lamp blinks before he goes
const GLIDE := 0.55 ## seconds from one place to the next
const RING := 1.75
const FILL := [1.9, 1.75, 1.6] ## seconds the red ring fills
const SPIT := 0.42 ## the last of them something is in the air
const REST := 3.4 ## round one: seconds between two rings
const FIELD := Rect2(103.2, 0.2, 16.9, 4.4) ## where things land
const BELFRY := Vector3(119.9, 3.02, -1.9) ## the empty bell frame beside the last gate
const BED := Vector3(117.0, -1.0, -5.4) ## the cloud he sleeps on
const TURN := -0.30 ## and how he lies there
const GOLD := Color(1.0, 0.78, 0.16)

var _pick := RandomNumberGenerator.new()
var _cool := 0.0 ## host: seconds until the next ring of round one
var _flew := "" ## host: the trip on which he has taken fright
var _blew := -9.0 ## when he has spat; that throws him back a little
var _past := false ## host: the parcel has flown past everything
var _lay := false ## host: the parcel lies where it may lie
var _claim := [-1.0, ""] ## since when the parcel lies, and who fetches it
var _circle: Warn
var _puff: Node3D ## the ball of air he spits
var _pointer: Node3D
var _rope: MeshInstance3D
var _glow: Array = [] ## a burning lamp for each side
var _signs: Array = [] ## arrows beside him for each side
var _clouds: Array[Node3D] = []
var _hat: Node3D ## his cap when it has come off
var _gifts: Array = [] ## the parcels he drops in the end: [node, parachute, from, to, when]
var _wind: Array[StormTrail] = [] ## behind his propellers when he glides
var _snooze := 1.0
var _lamp: OmniLight3D ## from below in front of him, or his belly would be dark
var _bells := 0
var _tick := 0
var _spat := 0.0 ## the last ring for which he has spat
var _glid := 0.0 ## the last time he set off
var _threw := 0.0 ## the last parcel a cloud has thrown back


static func first() -> Dictionary:
	return {"mode": "still", "hp": 3, "hits": 0, "fails": 0, "since": 0.0, "hero": "", "why": "", "at": 1, "to": 1, "go": [0.0, 1.0], "lamp": 0, "lit": 0.0, "breath": [0.0, 0.0, 0.0], "ring": [], "throws": 0}


func _init() -> void:
	super()
	title = "Captain Puff"


func _make() -> BossRig:
	var r := CaptainPuffRig.new()
	r.size = SIZE
	return r


## He floats over the edge where nobody can stand; so this is only for whatever comes flying.
func _build_bulk() -> void:
	var b := SphereShape3D.new()
	b.radius = 1.5 * SIZE
	_bump(b, Vector3(0, 2.1 * SIZE, 0))


func helpless() -> bool: return state.mode == "hit" and _t < 2.0
func drowsy() -> bool: return state.mode == "home" and _t > 4.7
func puff_rig() -> CaptainPuffRig: return rig as CaptainPuffRig
## His voice. He hangs far from the camera, so it comes from in front of him.
func voice(n: String, pitch := 1.0, db := 0.0) -> void: Sfx.play(n, pitch * randf_range(0.97, 1.03), db + 3.8, spot + Vector3(0, 3.0, 5.0))
func rail() -> MailRail: return level.parts.pf_rail
func parcel() -> Parcel: return level.parts.pf_parcel


# --- Where he is ---------------------------------------------------------------------------------

## The place he hangs over, `deg` degrees to the right of the middle track.
static func hover(deg: float, out := OUT) -> Vector3:
	var a := deg_to_rad(deg)
	return MailRail.KNOT + Vector3(sin(a), 0, -cos(a)) * out + Vector3(0, FLOAT - MailRail.KNOT.y, 0)


## Where he may go from `at` when the rails point at `rails`: one place to the side, never there.
## Nor to where a cart is going that has passed the points already.
static func ways_out(at: int, rails: int, cart := -1) -> Array:
	return [at - 1, at + 1].filter(func(i): return i >= 0 and i <= 2 and i != rails and i != cart)


func _glide() -> float:
	return clampf((level.clock - float(state.go[0])) / maxf(float(state.go[1]) - float(state.go[0]), 0.01), 0.0, 1.0) if state.to != state.at else 1.0


func degrees() -> float:
	var u := _glide()
	u = u * u * (3.0 - 2.0 * u) + sin(u * PI) * u * 0.10 # swings a little too far
	return lerpf(MailRail.ANGLE[state.at], MailRail.ANGLE[state.to], u)


func moving() -> bool: return state.to != state.at and level.clock > float(state.go[0]) and _glide() < 0.92
## The place he hangs over now, or -1 while he glides.
func settled() -> int:
	if state.to == state.at or level.clock < float(state.go[0]):
		return state.at
	return state.to if _glide() >= 0.92 else -1


## He has breathed in: the bell is under his chin and his belly is in the way.
func big() -> bool: return state.mode == "play" and state.breath[1] > 0.0 and level.clock > float(state.breath[0]) + 0.12 and level.clock < float(state.breath[1]) + 0.10


# --- Host: the rules -----------------------------------------------------------------------------

func wake() -> void:
	super()
	_cool = 0.0
	_flew = ""
	_blew = -9.0
	_past = false
	var w: int = [0, 2][_pick.randi() % 2]
	if w == rail().set_():
		w = 2 - w
	level.set_state(id, {"to": w, "lamp": w - 1, "lit": level.clock + 3.9, "go": [level.clock + 4.9, level.clock + 5.5]})


func steps(delta: float) -> void:
	if state.to != state.at and _glide() >= 1.0:
		level.set_state(id, {"at": state.to, "lamp": 0})
	var here := _place(_time)
	spot = here[0]
	_to_yaw = here[1]
	_falls()
	_tidy()
	match state.mode:
		"enter":
			if _time > 5.8:
				_begin()
		"play":
			if not _flight():
				if round_() == 0:
					_calm(delta)
				else:
					_breathe()
				if round_() == 2:
					_watch()
		"laugh":
			_flight()
			if _time > 2.0:
				_begin(state.why)
				if round_() == 0:
					_drift(LAMP[0])
		"hit":
			if state.hp > 0 and _time > 1.6 and state.to == state.at and state.lamp == 0 and _time < 2.5:
				_drift(0.8, true)
			if _time > (2.2 if state.hp <= 0 else 3.9):
				if state.hp <= 0:
					_enter("home")
				else:
					_begin()
		"home":
			if _time > 5.8:
				_enter("asleep")


## Where he is so many seconds into this mode, and how he is turned. Both phones work it out by
## themselves, so he glides as smoothly on the guest's.
func _place(time: float) -> Array:
	var a := degrees()
	var at := hover(a)
	match state.mode:
		"laugh":
			at.y += absf(sin(time * 9.0)) * 0.22
		"hit":
			var u := clampf(time / 1.5, 0.0, 1.0) # thrown back, and swings in again
			at = hover(a, OUT + 2.0 * sin(PI * pow(u, 0.6))) + Vector3(0, 0.9 * sin(TAU * u) * (1.0 - u), 0)
		"home":
			return _whizz(time)
		"asleep":
			return [BED, TURN]
	if state.mode in ["play", "laugh", "enter"]: # like a balloon in the wind
		at += Vector3(sin(level.clock * 0.83) * 0.20, sin(level.clock * 1.37 + 1.0) * 0.10, sin(level.clock * 0.61 + 2.0) * 0.20)
		var back := clampf((level.clock - _blew) / 1.1, 0.0, 1.0)
		at += (hover(a) - MailRail.KNOT).normalized() * Vector3(1, 0, 1) * 0.65 * sin(PI * pow(back, 0.45))
	return [at, -deg_to_rad(a)]


## A round begins, or the next try.
func _begin(why := "") -> void:
	_cool = 0.7
	_enter("play", {"breath": [0.0, 0.0, 0.0], "ring": [], "why": why})


## He goes one place on if there is one; his lamp blinks first. far: also two places on.
func _drift(wait: float, far := false) -> void:
	var w := ways_out(state.at, rail().set_(), int(rail().state.track) if rail().rolling() else -1)
	if w.is_empty() and far:
		w = [0, 1, 2].filter(func(i): return i != state.at and i != rail().set_())
	if w.is_empty():
		return
	var to: int = w[_pick.randi() % w.size()]
	var t := level.clock + wait
	level.set_state(id, {"to": to, "lamp": signi(to - int(state.at)), "lit": level.clock, "go": [t, t + GLIDE * absi(to - int(state.at))]})


## Round one: every few seconds a parcel, or only air if there is one already.
func _calm(delta: float) -> void:
	if not state.ring.is_empty() or rail().rolling():
		return
	_cool -= delta
	if _cool <= 0.0:
		_cool = REST * ease_() + (1.5 if state.fails >= 3 else 0.0)
		_ring(level.clock + FILL[0] * ease_())


## From round two on he breathes in, and blows when he breathes out.
func _breathe() -> void:
	var b: Array = state.breath
	var n := round_()
	if level.clock >= float(b[2]):
		if _cool > 0.0: # a moment to look before the first breath
			_cool -= get_physics_process_delta_time()
			return
		var e := ease_()
		var out := level.clock + BIG
		level.set_state(id, {"breath": [level.clock, out, out + float(SMALL[n]) * e + (1.4 if state.fails >= 3 else 0.0)]})
		if n == 1:
			_drift(float(LAMP[1]) * minf(e, 1.2))
	elif state.ring.is_empty() and level.clock < float(b[1]) - 0.8 and level.clock > float(b[1]) + SPIT - FILL[n] * ease_():
		_ring(float(b[1]) + SPIT)


## Round three: the cart rolls and the rails point at him, so he takes fright: once for every trip,
## and again when somebody has stopped the cart to win time.
func _watch() -> void:
	var r := rail()
	if not r.rolling() or r.state.stop >= 0.0 or _flew == _trip() or r.state.track >= 0 or state.to != state.at or r.set_() != state.at:
		return
	_flew = _trip()
	_drift(LAMP[2])


func _trip() -> String: return "%d %.2f" % [rail().state.n, rail().state.held]


## The red ring: somebody has to go.
func _ring(until_: float) -> void:
	var who := "orange" if int(state.throws) % 2 == 0 else "coral"
	if rail().rolling(): # Coral has her hands full now
		who = "orange"
	if level.players[who].down:
		who = level.other(who)
	var gift: bool = parcel().state.at == "none"
	var at := place_of(who)
	at = Vector3(clampf(at.x, FIELD.position.x, FIELD.end.x), MailRail.KNOT.y, clampf(at.z, FIELD.position.y, FIELD.end.y))
	if gift:
		at = clear(at)
	level.set_state(id, {"ring": [at.x, at.z, level.clock, until_, gift, who], "throws": int(state.throws) + 1})


## The closest place where a parcel is in nobody's way: not on the rails, not at the controls.
func clear(p: Vector3) -> Vector3:
	var best := p
	var least := 1e9
	for r: float in [0.0, 0.5, 1.0, 1.5, 2.0, 2.6, 3.2, 4.0]:
		for i in 16:
			var q := p + Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * r
			if not FIELD.grow(0.3).has_point(Vector2(q.x, q.z)) or MailRail.beside(q, 1.25) or r >= least:
				continue
			if ["pf_send", "pf_wheel"].any(func(s): return _flat(level.parts[s].global_position, q) < 1.15 or _flat(level.parts[s].global_position + Vector3(0, 0, 1.0), q) < 0.6):
				continue
			best = q
			least = r
	return Vector3(best.x, MailRail.KNOT.y, best.z)


static func _flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()


## What he has spit out comes down.
func _falls() -> void:
	var r: Array = state.ring
	if r.is_empty():
		return
	var to := Vector3(r[0], MailRail.KNOT.y, r[1])
	if r[4] and parcel().state.at == "none" and level.clock >= float(r[3]) - SPIT:
		level.set_state("pf_parcel", {"at": "fall", "from": puff_rig().mouth(), "pos": to, "t0": level.clock, "t1": r[3], "high": 1.1})
	if level.clock < float(r[3]):
		return
	_circle.put(to)
	level.set_state(id, {"ring": []})
	if parcel().state.at == "fall":
		level.set_state("pf_parcel", {"at": "ground", "since": level.clock})
	for who: String in ["orange", "coral"]:
		var p := place_of(who)
		if _circle.has(Vector3(p.x, to.y, p.z), -0.2): # it comes from above, so hopping does not help
			level.hurt(who, to)


## A parcel that somebody has just dropped does not stay on the rails or behind the fence.
func _tidy() -> void:
	var p := parcel()
	if p.lies() and not _lay:
		level.set_state("pf_parcel", {"since": level.clock, "pos": clear(p.state.pos)})
	_lay = p.lies()


## A parcel in the air: does it ring the bell, bounce off his belly, or fly past? True once it did.
func _flight() -> bool:
	var s: Dictionary = parcel().state
	if s.at == "back":
		if level.clock >= float(s.t1):
			level.set_state("pf_parcel", {"at": "ground", "since": level.clock})
		return false
	if s.at != "shot":
		_past = false
		return false
	var t := level.clock - float(s.t0)
	if not _past:
		var there := settled() == int(s.track)
		if there and big() and touches(MailRail.flight(s.track, t), 0.30):
			_back(MailRail.flight(s.track, t), 1.05, 3.2)
			_miss("belly")
			return true
		if t >= MailRail.FLY:
			_past = true
			if there:
				_rung()
			else:
				_miss("slip" if round_() == 2 and _flew.get_slice(" ", 0) == str(int(rail().state.n)) else "rails")
			return true
	elif MailRail.flight(s.track, t).y <= MailRail.CLOUD:
		_back(MailRail.flight(s.track, t), 1.45, 6.0)
	return false


## The points were still turning when the cart came.
func bumped() -> void:
	if state.mode == "play":
		_miss("points")


func _rung() -> void:
	level.set_state("pf_parcel", {"at": "none"})
	score("hit", {"why": "", "ring": [], "breath": [0.0, 0.0, 0.0], "lamp": 0})


func _miss(why: String) -> void:
	_enter("laugh", {"fails": int(state.fails) + 1, "why": why, "ring": [], "breath": [0.0, 0.0, 0.0], "lamp": state.lamp if state.to != state.at else 0})


## The parcel bounces back and comes down beside the cart, where nobody stands.
func _back(from: Vector3, time: float, high: float) -> void:
	var best := MailRail.STOP + Vector3(1.75, 0, 0.35)
	var room := -1.0
	for x: float in [1.75, -1.75, 2.3, -2.3]:
		var q := MailRail.STOP + Vector3(x, 0, 0.35)
		var d := minf(_flat(place_of("orange"), q), _flat(place_of("coral"), q))
		if minf(d, 1.2) > room + 0.05:
			room = minf(d, 1.2)
			best = q
	level.set_state("pf_parcel", {"at": "back", "from": from, "pos": best, "t0": level.clock, "t1": level.clock + time, "high": high})


## Does something at this place touch his round belly? The bell when it hangs low counts too.
func touches(p: Vector3, room: float) -> bool:
	var k: float = 1.0 + rig.a.puff
	return p.distance_to(puff_rig().middle()) < 1.45 * k * SIZE + room or not big() and p.distance_to(puff_rig().gold_at()) < 0.80


## Where a parcel that was shot is now. It never goes into him, even if the news from the host is late.
func in_flight(track: int, t: float) -> Vector3:
	if settled() == track and t < MailRail.FLY + 0.3 and state.mode == "play":
		var last := t
		while big() and last > 0.0 and touches(MailRail.flight(track, last), 0.28):
			last -= 0.02
		t = minf(last, MailRail.FLY)
		if not big(): # the bell sways a little, and the parcel meets it wherever it is
			return MailRail.flight(track, t) + (rig.gold_at() + Vector3(0, 0, 0.4) - MailRail.aim(track)) * smoothstep(0.25, 1.0, t / MailRail.FLY)
	return MailRail.flight(track, t)


func why_not() -> String:
	if not rail().rails_free():
		return "Somebody stands on the rails"
	return ""


## Orange has pressed SEND.
func send() -> void:
	var no := why_not()
	if no != "":
		level.event.rpc("wrong_text", "pf_send", no)
		return
	rail().send(_up())


## Seconds the cart needs to the points: in the last round longer after every failed try.
func _up() -> float:
	return float(UP[round_()]) * (ease_() if round_() == 2 else 1.0) + (0.4 if round_() == 2 and state.fails >= 3 else 0.0)


# --- For the explorers ---------------------------------------------------------------------------

func view(_p: Player, x: Vector3) -> Array:
	var dx := clampf((x.x - MailRail.MID) * 0.12, -0.8, 0.8)
	return [Vector3(MailRail.MID + dx, 9.5, 17.4), Vector3(MailRail.MID + dx, 4.62, -2.0)]


func task(who: String) -> String:
	var o := who == "orange"
	match state.mode:
		"still":
			return "Something is snoring up there"
		"enter":
			return "The captain is awake"
		"laugh":
			return {"belly": "He was big, so it bounced off", "slip": "He slipped away from your rails", "points": "The rails were still turning"}.get(state.why, "Nobody there: wrong rails")
		"hit":
			return "The bell rang!"
		"play":
			return _what_now(who, o)
	return "There he goes!"


## In the middle of a round: what this explorer has to do next.
func _what_now(who: String, o: bool) -> String:
	var p := parcel()
	var r := rail()
	var me: Vector3 = level.players[who].global_position
	if _circle.visible and _circle.has(Vector3(me.x, _circle.position.y, me.z), -0.1):
		return "Get out of the red ring!"
	if level.players[who].carrying != "":
		if r.state.run != 0 and r.state.stop >= 0.0 and MailRail.blocks(me):
			return "Step out of the cart's way!"
		return "Put it into the cart" if r.state.run == 0 else "Wait, the cart comes back"
	if p.lies():
		return "Fetch the parcel"
	match p.state.at:
		"none", "fall":
			return "Wait until he throws a parcel"
		"shot":
			return "It flies!"
		"back":
			return "It bounces back to you"
	var right := r.set_() == int(state.to)
	if r.state.run != 0 and r.state.stop >= 0.0:
		return "Step out of the cart's way!" if MailRail.blocks(me) else "Somebody stands in the cart's way"
	if r.rolling():
		if r.state.track >= 0:
			return "On its way to the bell" if int(r.state.track) == int(state.to) else "It goes the wrong way"
		if round_() == 2 and (state.lamp != 0 or state.to != state.at or _slipped()):
			if o:
				return "Coral has him!" if right else "Call out where his lamp blinks!"
			return "Good, hold it there" if right else "Follow his lamp, quick!"
		if right:
			return "On its way to the bell"
		return "The rails miss him!" if o else "Turn the rails to him, quick!"
	if p.state.at == "held": # by the friend
		if o:
			return "Go to SEND, Coral brings the parcel"
		return "Orange brings the parcel" if right else "Point the rails at his bell"
	if r.state.run != 0:
		return "The cart comes back"
	if MailRail.blocks(me):
		return "Step off the rails"
	if o:
		if not r.rails_free():
			return "Somebody stands on the rails"
		if not right:
			return ["Coral has to set the rails", "Coral has to follow his lamp" if state.lamp != 0 else "Coral has to set the rails", "Coral points the rails at him"][round_()]
		if round_() > 0 and state.why == "belly":
			return "Send it while he is still big!"
		return ["Send it!", "His bell hangs low when he is small", "Send it, then watch his lamp"][round_()]
	if not right:
		return "Follow his lamp with the rails" if round_() == 1 and state.lamp != 0 else ("Point the rails at him first" if round_() == 2 else "Point the rails at his bell")
	if round_() == 2 and level.players.coral.holding != "pf_wheel":
		return "Hold your wheel, then it rolls"
	return "When it rolls, follow his lamp" if round_() == 2 else "The rails are right. Orange sends"


## He has slipped aside since the cart is on its way.
func _slipped() -> bool: return rail().rolling() and float(state.lit) > float(rail().state.from)


func hint(who: String) -> String:
	if round_() == 0:
		return "The dots show where the parcel will fly. Coral turns the rails until they end at his bell, then Orange presses SEND."
	if round_() == 1:
		return "The parcel is on its way as long as one breath of his. Send it while he is big, then he is small when it arrives. The lamp on his side blinks before he moves there."
	return "He is afraid of rails that point at him. Send it while he is big. As soon as the cart rolls he slips to the side where his lamp blinks: call it out, Coral has to turn the rails before the cart is there." if who == "orange" else "First point the rails at him and keep the wheel in your hand. When the cart rolls his lamp blinks: push the stick once to the same side, before the cart is at the points."


func words(who: String) -> Array:
	var c := who == "coral"
	var r := rail()
	if state.mode == "enter" and _t > 4.4:
		return ["I set the rails, you send the cart!" if c else "Set the rails, then I send the cart!", "puff1"]
	if state.mode != "play" or _t < 0.6:
		return []
	if r.state.run != 0 and r.state.stop >= 0.0 and level.clock > float(r.state.stop) + 2.0 and not MailRail.blocks(level.players[who].global_position):
		return ["Step out of the cart's way, please!", "puffe%d" % int(level.clock / 20.0)]
	if r.loaded() and r.state.run == 0 and level.clock - float(parcel().state.since) > 8.0: # it waits for its friend, and says for what
		var n := int(level.clock / 20.0)
		if not r.rails_free():
			return ["Step off the rails, please!", "puffa%d" % n]
		if not c and r.set_() != int(state.to):
			return ["Point the rails at him, then I send!", "puffb%d" % n]
		if not c and round_() == 2 and level.players.coral.holding != "pf_wheel":
			return ["Hold your wheel, then I send!", "puffd%d" % n]
		if c and r.set_() == int(state.to):
			return ["Now send it, while he is big!" if round_() > 0 else "The rails are right, send it!", "puffc%d" % n]
	if round_() == 1:
		if state.fails >= 2 and state.why == "belly":
			return ["Send it while he is big, it takes a while!" if c else "I send it while he is big, it takes a while", "puff2b"]
		return ["I follow his lamp with the rails!" if c else "His lamp blinks where he goes next!", "puff2"]
	if round_() == 2:
		return ["Send it, I follow his lamp!" if c else "When it rolls, follow his lamp!", "puff3"]
	return []


## A parcel that is sent now: will he be small when it arrives?
func _good_time() -> bool:
	if round_() == 0:
		return true
	var at := level.clock + rail().trip(_up())
	return state.breath[1] > 0.0 and at > float(state.breath[1]) + 0.45 and at < float(state.breath[2]) - 0.05


## Where Coral wants the rails: at him, or where his lamp says he goes. Needs a moment to see it.
func _want() -> int:
	return state.to if state.to == state.at or level.clock > float(state.lit) + 0.45 else state.at


func plan(who: String, lead_: bool) -> Array:
	var me: Player = level.players[who]
	var mate: Player = level.players[level.other(who)]
	var r := rail()
	var p := parcel()
	if not state.mode in ["play", "laugh", "hit", "enter"]:
		return ["wait"]
	if me.carrying == "pf_parcel":
		var by := MailRail.STOP + Vector3(1.28 if me.global_position.x > MailRail.MID else -1.28, 0, 0.25)
		return ["put", by] if r.state.run == 0 else ["go", by, 0.4]
	if p.lies() and mate.carrying == "" and (_fetches(who) or mate.down or level.clock > float(p.state.since) + 4.0):
		return ["grab", "pf_parcel"]
	if who == "orange":
		var calm: bool = round_() == 1 or state.to == state.at # in round two he may still be on his way
		if round_() == 2 and mate.holding != "pf_wheel": # Coral has to be ready
			calm = false
		var tired: bool = lead_ and level.clock - float(p.state.since) > 6.0 # somebody who begins does not wait for ever
		if state.mode == "play" and r.loaded() and r.state.run == 0 and (calm and r.set_() == int(state.to) or tired) and _good_time() and r.rails_free():
			return ["press", "pf_send"]
		return ["near", "pf_send"]
	var want := _want()
	if state.mode == "enter":
		return ["near", "pf_wheel"]
	if r.set_() != want:
		return ["turn", "pf_wheel", MailRail.ANGLE[1 if absi(want - r.set_()) == 2 else want]]
	return ["hold", "pf_wheel"] if round_() > 0 and state.mode == "play" and p.state.at == "scale" else ["near", "pf_wheel"]


## Who was closer to the parcel when it came to lie there fetches it, wherever the two go then.
func _fetches(who: String) -> bool:
	var p := parcel()
	if _claim[0] != float(p.state.since):
		var o := _flat(level.players.orange.global_position, p.global_position)
		_claim = [float(p.state.since), "orange" if o < _flat(level.players.coral.global_position, p.global_position) + 0.3 else "coral"]
	return _claim[1] == who


func fits(at: Vector3) -> bool: return super(at) and (not rail().rolling() or not MailRail.beside(at, 0.9))


func danger(who: String) -> Array: return [] if state.ring.is_empty() else leave(_circle, who)


func parking() -> Array:
	return [["hold", "pf_wheel"], ["go", Vector3(114.3, 1, 4.2)], ["go", Vector3(108.7, 1, 4.2)], ["go", MailRail.STOP + Vector3(1.4, 0, 0.3)]]


func stands() -> Array: return [Vector3(106.6, 1, 4.2), Vector3(116.4, 1, 4.2), Vector3(MailRail.MID, 1, 5.1), Vector3(105.0, 1, 1.0), Vector3(118.0, 1, 1.0)]


# --- What everybody sees ------------------------------------------------------------------------------

func pose() -> String:
	var side := "" if not moving() else ("l" if state.to > state.at else "r") # his left is where you see the right
	match state.mode:
		"still", "asleep":
			return "nap"
		"enter":
			if side != "":
				return "slip_" + side
			return "nap" if _t < 1.9 else ("fright" if _t < 2.5 else ("blow" if _t < 3.5 else "float"))
		"laugh":
			return "puffed" if state.why == "belly" and _t < 0.35 else "laugh"
		"hit":
			if side != "":
				return "slip_" + side
			return "hit" if _t < 1.1 else ("dizzy" if _t < 1.9 else "float")
		"home":
			return "hit" if _t < 0.7 else ("leak" if _t < 4.6 else "nap")
	var r: Array = state.ring
	var spit: float = float(r[3]) - SPIT - level.clock if not r.is_empty() else 99.0
	if big():
		if side != "":
			return "big_" + side
		if state.lamp != 0 and round_() == 2:
			return "fright"
		return "blow" if spit < 0.9 else "puffed"
	if state.lamp != 0 and round_() == 2 and side == "":
		return "startle"
	if spit < 1.2 and spit > 0.0 and round_() == 0:
		return "breath"
	if spit <= 0.0:
		return "spit"
	return "slip_" + side if side != "" else "float"


func changed(old: Dictionary, instant: bool) -> void:
	if instant:
		var here := _place(_t)
		spot = here[0]
		_to_yaw = here[1]
		if state.mode in ["home", "asleep"]: # also for whoever joins while the air goes out of him
			_bells = 4 if state.mode == "asleep" else clampi(int((_t - 1.6) / 0.95) + 1, 1, 4)
			give(_bell(), BELFRY, Vector3.ZERO, true)
			_drop_gifts(state.mode == "asleep")
		else:
			_drop_gifts(false, true)
			_bells = 0
		puff_rig().whirl = 0.0
		if _hat:
			_hat.visible = false
		rig.size = 0.92 if state.mode == "asleep" else SIZE
		_goal = spot
		_was = spot
		rig.place(spot, _to_yaw, pose())
		rig.gold_off = state.mode in ["home", "asleep"]
		return
	if not state.ring.is_empty() and old.get("ring", []).is_empty():
		_circle.put(Vector3(state.ring[0], MailRail.KNOT.y, state.ring[1]))
		if state.breath[1] <= 0.0: # else he has breathed in already
			voice("puff_swell", 1.12, -4.0)
	elif state.ring.is_empty() and not old.get("ring", []).is_empty() and state.mode == "play":
		_lands(old.ring)
	if state.breath[1] > float(old.breath[1]) and state.breath[1] > 0.0:
		voice("puff_swell", 0.96, 0.0)
		StormFx.gather(level, puff_rig().mouth() + Vector3(0, 0, 0.6), 3.4, 0.7)
	if state.lamp != 0 and state.lit != old.lit:
		_tick = 0
		if round_() == 2 and state.mode == "play":
			voice("puff_oh", 1.05, 4.0)
			rig.knock("hop", 7.0)
			rig.knock("cap", 6.0)
			rig.knock("squash", 2.0)
	if old.get("mode", "") == state.mode:
		return
	match state.mode:
		"laugh":
			_missed()
		"hit":
			_hit()
		"home":
			for p: Player in level.players.values():
				if p.holding == "":
					p.do_emote("cheer", 3.2)
			give(_bell(), BELFRY, Vector3.ZERO, false, func(_i): _bells = 1)
			voice("puff_oh", 0.9, 3.0)
			Fx.confetti(level, spot + Vector3(0, 4, 2))


## The ball of air bursts on the floor.
func _lands(r: Array) -> void:
	var at := Vector3(r[0], MailRail.KNOT.y + 0.05, r[1])
	if r[4]:
		return
	StormFx.gust(level, at, 2.4, 1.3)
	StormFx.wave(level, at, 1.9, 0.45, StormFx.SNOW)
	Sfx.play("whoosh", 0.75, 5.8, at)
	Sfx.play("land", 0.7, 0.8, at)
	level.shake(0.16)


func _missed() -> void:
	if state.why == "belly":
		var at: Vector3 = parcel().state.from
		Sfx.play("puff_bounce", 1.0, 3.8, at)
		StormFx.burst(level, at, [Color(1.8, 1.7, 1.4), Color(1.6, 1.2, 0.6)], 16, 2.4, 0.16)
		rig.knock("squash", -5.0)
		rig.knock("dip", 6.0)
		rig.knock("cap", 9.0)
		level.shake(0.18)
	elif state.why != "points":
		Sfx.play("whoosh", 0.8, 4.8, spot)


func _hit() -> void:
	ring()
	var g := MailRail.aim(state.at)
	Sfx.play("station_bell", 1.0, 5.8, g)
	Fx.confetti(level, g + Vector3(0, 0.5, 0.5))
	StormFx.wave(level, g - Vector3(0, 0.6, 0), 3.0, 0.8, [Color.WHITE, Color(1.0, 0.92, 0.6)])
	rig.knock("bell", -16.0)
	rig.knock("bell_r", 9.0)
	rig.knock("cap", -14.0)
	voice("puff_oh", 1.1, 4.0)
	for p: Player in level.players.values():
		if p.local and p.holding == "" and p.carrying == "" and p.is_on_floor():
			p.press_jump()


func moments() -> void:
	match state.mode:
		"enter":
			if cue(0.4, "snore"):
				Sfx.play("snore", 1.2, 2.8, spot)
			if cue(1.85, "wake"):
				voice("puff_oh", 1.0, 3.0)
				rig.knock("hop", 6.0)
				rig.knock("cap", 8.0)
			if cue(2.45, "in"):
				voice("puff_swell", 0.92, 2.0)
				StormFx.gather(level, puff_rig().mouth() + Vector3(0, 0, 0.6), 4.0, 0.8)
			if cue(3.45, "toot"):
				_toot(3.0)
				voice("puff_shrink", 1.0, 2.0)
				StormFx.gust(level, puff_rig().mouth() + Vector3(0, -0.4, 0.8), 3.4, 1.6)
				level.shake(0.32)
		"laugh":
			for i in 3:
				if cue(0.45 + i * 0.45, "toot%d" % i):
					voice("puff_bwoop", 1.0 + i * 0.12, 5.0)
					rig.knock("nod", -5.0)
					rig.knock("hop", 3.0)
		"hit":
			if cue(0.55, "air"):
				voice("puff_shrink", 1.15, -2.0)
			if state.hp > 0 and cue(1.5, "say"):
				level.toast.emit(["", "Now he breathes. Only when he is small the bell hangs low", "Now he watches the rails! When it rolls, follow his lamp"][round_()])
		"home":
			if cue(0.7, "off"):
				voice("puff_shrink", 0.82, 6.0)
				Sfx.play("whoosh", 1.3, 5.8, spot)
				_drop_gifts(false)
			for i in 7:
				if cue(0.9 + i * 0.5, "puff%d" % i):
					Fx.burst(level, spot + Vector3(0, 2.0, 0), {"size": 0.34, "amount": 9, "life": 0.9, "speed": 3.0, "spread": 180.0, "gravity": 0.6, "damp": 3.0, "colors": [Color.WHITE, Color(0.90, 0.95, 1.0)]})
					if i in [2, 5]:
						voice("puff_shrink", 1.05 - i * 0.05, 3.0)
			if cue(4.55, "bed"):
				Sfx.play("boing", 0.8, 2.8, BED)
				voice("puff_oh", 0.8, 2.0)
				Fx.burst(level, BED + Vector3(0, 0.6, 1.0), {"size": 0.5, "amount": 26, "life": 1.0, "speed": 4.0, "spread": 85.0, "gravity": -2.0, "damp": 2.0, "box": Vector3(1.6, 0.1, 1.0), "colors": [Color.WHITE, Color(0.90, 0.95, 1.0)]})
				rig.thump(1.2)
				rig.knock("cap", 9.0)


func _toot(db: float) -> void:
	Sfx.play("trumpet", 1.28, db + 2.0, spot)
	voice("puff_bwoop", 0.85, db + 3.0)


var _purr := AudioStreamPlayer3D.new() ## his propellers


func shows(delta: float) -> void:
	var r := puff_rig()
	var spin: float = (absf(r.a.prop_l) + absf(r.a.prop_r)) * 0.5
	if fighting() and Settings.sfx > 0.01:
		if not _purr.playing:
			_purr.play()
		_purr.global_position = spot + Vector3(0, 2.0, 3.0)
		_purr.volume_db = 4.0 + 1.4 * minf(spin, 6.0)
		_purr.pitch_scale = 0.75 + 0.09 * minf(spin, 7.0)
	elif _purr.playing:
		_purr.stop()
	if state.mode in ["home", "asleep"]:
		rig.size = lerpf(SIZE, 0.92, smoothstep(0.7, 4.0, _t)) if state.mode == "home" else 0.92
	else:
		rig.size = SIZE
	r.parcels_off = state.mode == "asleep" or state.mode == "home" and _t > 0.7
	r.cap_off = state.mode == "home" and _t > 0.7 and _t < 4.55
	# he looks at whoever he aims at, or at the cart that comes
	rig.gaze = Vector3.INF
	if state.mode == "play":
		if rail().rolling():
			rig.gaze = rail().seat("")
		elif not state.ring.is_empty():
			rig.gaze = Vector3(state.ring[0], 1.5, state.ring[1])
		else:
			rig.gaze = (level.players.orange.global_position + level.players.coral.global_position) * 0.5
	r.whirl = TAU * 2.0 * pow(1.0 - clampf(_t / 1.5, 0.0, 1.0), 2.0) if state.mode == "hit" else 0.0
	# the bell shines when it can be rung
	if state.mode == "play" and not big() and settled() >= 0:
		rig.crown = 0.35 + 0.35 * sin(_t * 7.0)
	_show_rope(r)
	_show_lamps(delta, r)
	if moving() and _glid != float(state.go[0]): # off he goes
		_glid = state.go[0]
		voice("puff_bwoop", 1.15, 3.0)
	# the red ring and what comes down in it
	var ring_: Array = state.ring
	if not ring_.is_empty(): # also for whoever has just joined
		_circle.put(Vector3(ring_[0], MailRail.KNOT.y + 0.01, ring_[1]))
	_circle.fill(-1.0 if ring_.is_empty() or state.mode != "play" else (level.clock - float(ring_[2])) / (float(ring_[3]) - float(ring_[2])))
	var u: float = 1.0 - (float(ring_[3]) - level.clock) / SPIT if not ring_.is_empty() else -1.0
	_pointer.visible = parcel().lies() and state.mode == "play"
	if _pointer.visible: # a white arrow over the parcel
		_pointer.global_position = parcel().global_position + Vector3(0, 1.45 + absf(sin(_t * 4.0)) * 0.30, 0)
		_pointer.rotation.y = sin(_t * 1.8) * 0.5
	_puff.visible = u >= 0.0 and u <= 1.0 and not ring_[4]
	if _puff.visible:
		_puff.global_position = r.mouth().lerp(Vector3(ring_[0], 1.4, ring_[1]), u) + Vector3(0, 1.1 * 4.0 * u * (1.0 - u), 0)
		_puff.rotation = Vector3(u * 5.0, u * 3.0, 0)
		_puff.scale = Vector3.ONE * (0.45 + u * 0.75)
	if u >= 0.0 and _spat != float(ring_[3]):
		_spat = ring_[3]
		_blew = float(ring_[3]) - SPIT
		voice("puff_spit", 1.0, 1.0)
		if state.breath[1] > 0.0:
			voice("puff_shrink", 1.1, 0.0)
		rig.knock("squash", 3.0)
		StormFx.gust(level, r.mouth() - Vector3(0, 0.3, 0), 1.6, 0.8)
	for i in _clouds.size():
		_clouds[i].position.y = MailRail.CLOUD - 1.0 + sin(level.clock * 0.7 + i * 2.0) * 0.12
	if parcel().state.at == "back" and _threw != float(parcel().state.t0):
		_threw = parcel().state.t0
		if (parcel().state.from as Vector3).y < 0.0 and level.clock < _threw + 0.5: # not for whoever joins later
			_bounce(parcel().state.from)
	for i in 2:
		var fast := Vector2(rig.speed.x, rig.speed.z).length()
		_wind[i].power = clampf(fast * 0.16 - 0.25, 0.0, 1.0)
		_wind[i].add(r.at_bone("PropL" if i == 0 else "PropR", Vector3(0, 0.1, -0.3)), delta)
	if state.mode == "still" and level.stage == 2 and level.players.values().any(func(p): return p.global_position.x > 92.0):
		_snooze -= delta
		if _snooze < 0.0: # you hear him behind the wall before you see him
			_snooze = 2.1
			_zzz(spot)
	_lamp.global_position = r.middle() + Vector3(sin(_turn) * 5.4, -2.6, cos(_turn) * 5.4)
	_lamp.visible = state.mode != "asleep"
	_show_end(delta)


## The rope of his bell, as long as he lets it hang.
func _show_rope(r: CaptainPuffRig) -> void:
	var e := r.rope_at()
	var d: Vector3 = e[0] - e[1]
	_rope.visible = d.length() > 0.25 and not rig.gold_off and state.mode != "asleep"
	if _rope.visible:
		var side := d.cross(Vector3.FORWARD).normalized() if absf(d.normalized().z) < 0.95 else Vector3.RIGHT
		_rope.global_transform = Transform3D(Basis(side * 0.13, d, side.cross(d.normalized()) * 0.13), (e[0] + e[1]) * 0.5)


## His lamp on the side to which he goes, and arrows beside him.
func _show_lamps(_delta: float, r: CaptainPuffRig) -> void:
	var on: bool = state.lamp != 0 and level.clock >= float(state.lit) and (level.clock < float(state.go[0]) + 0.25) and fighting()
	var t: float = level.clock - float(state.lit)
	var beat := 0.30 if float(state.go[0]) - float(state.lit) > 0.8 else 0.22
	var lit := on and fmod(t, beat) < beat * 0.62
	if on and int(t / beat) >= _tick:
		_tick = int(t / beat) + 1
		Sfx.play("lamp_tick", 1.0, 7.8, spot)
	var k: float = 1.0 + rig.a.puff
	for i in 2:
		var dir := -1 if i == 0 else 1
		var mine: bool = state.lamp == dir
		_glow[i].visible = lit and mine
		_signs[i].visible = on and mine
		if on and mine:
			_glow[i].global_position = r.at_bone("LampR" if dir < 0 else "LampL", Vector3(0, 0.08, 0.1))
			_glow[i].rotation.y = rig.rotation.y
			var sway := 0.18 * absf(sin(t * 9.0))
			_signs[i].global_position = r.middle() + Vector3(dir * (1.9 * k + 1.15) * SIZE + dir * sway, 0.5, 1.2)
			_signs[i].scale = Vector3.ONE * (1.0 if lit else 0.82)


## A parcel lands on a cloud, which throws it back.
func _bounce(at: Vector3) -> void:
	Sfx.play("boing", 1.1, 6.8, at)
	Fx.burst(level, at, {"size": 0.42, "amount": 24, "life": 0.9, "speed": 5.0, "spread": 70.0, "gravity": -6.0, "box": Vector3(0.7, 0.1, 0.7), "colors": [Color.WHITE, Color(0.88, 0.94, 1.0)]})
	var best := _clouds[0]
	for c in _clouds:
		if _flat(c.global_position, at) < _flat(best.global_position, at):
			best = c
	var s: Vector3 = best.get_meta("size")
	best.scale = s * Vector3(1.25, 0.45, 1.25)
	best.create_tween().tween_property(best, "scale", s, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# --- The end -------------------------------------------------------------------------------------

## Without his bell the air goes out of him: he whizzes about like a balloon and drops onto a cloud.
func _whizz(t: float) -> Array:
	var from := hover(MailRail.ANGLE[state.at])
	if t < 0.7:
		return [from + Vector3(sin(t * 50.0) * 0.06, t * 0.5, -t), -deg_to_rad(MailRail.ANGLE[state.at])]
	var way := [from + Vector3(0, 0.35, -0.7), Vector3(105.5, 6.6, -10.5), Vector3(108.5, 1.6, -7.0), Vector3(118.6, 5.8, -9.5), Vector3(112.6, 6.8, -13.0), Vector3(106.0, 2.6, -11.5), Vector3(111.0, 3.0, -8.6), BED + Vector3(-1.0, 4.2, -0.6), BED]
	var u := clampf((t - 0.7) / 3.85, 0.0, 1.0)
	var q := u * (way.size() - 1)
	var i := mini(int(q), way.size() - 2)
	var at: Vector3 = (way[i] as Vector3).cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, way.size() - 1)], q - i)
	var spin := lerpf(0.0, TAU * 3.0, smoothstep(0.0, 1.0, u))
	return [at, TURN + spin - TAU * 3.0]


## The bell rings three times in its frame, parcels sail down, and the cap falls after him.
func _show_end(delta: float) -> void:
	if state.mode in ["home", "asleep"] and is_instance_valid(_prize) and _bells > 0:
		_prize.rotation.x = sin(_t * 6.0) * 0.55 * maxf(1.0 - (_t - 2.0) / 5.0, 0.0) if state.mode == "home" else _prize.rotation.x * exp(-2.0 * delta)
		if state.mode == "home" and _bells < 4 and _t > 1.6 + _bells * 0.95:
			_bells += 1
			Sfx.play("station_bell", 1.0, 5.8, BELFRY)
			Fx.ring(level, BELFRY, GOLD, 4.0, 0.6)
			StormFx.glare(level, BELFRY + Vector3(0, 0, 1), Color(1.0, 0.86, 0.5), 3.0, 8.0, 0.4)
	_hat.visible = puff_rig().cap_off and state.mode == "home"
	if _hat.visible:
		var u := clampf((_t - 0.7) / 3.8, 0.0, 1.0)
		var a := hover(MailRail.ANGLE[state.at]) + Vector3(0, 5.6, 0)
		_hat.global_position = a.lerp(BED + Vector3(0, 3.2, 0.4), u) + Vector3(sin(u * 9.0) * 1.5 * (1.0 - u), 7.0 * u * (1.0 - u), 1.5 * sin(u * PI))
		_hat.rotation = Vector3(sin(u * 14.0) * 0.9, u * 12.0, cos(u * 11.0) * 0.8) * (1.0 - u)
	for g: Array in _gifts:
		var n: Node3D = g[0]
		var u := clampf((_t - float(g[3])) / 2.6, 0.0, 1.0) if state.mode == "home" else 1.0
		var chute: Node3D = g[1]
		n.position = (g[2] as Vector3).lerp(g[4], u) + Vector3(sin(u * 11.0 + float(g[3]) * 9.0) * 0.5 * (1.0 - u), (1.0 - u) * 3.0 * minf(u * 4.0, 1.0), 0)
		n.rotation.z = sin(u * 11.0 + float(g[3]) * 9.0 + 0.6) * 0.25 * (1.0 - u)
		chute.scale = chute.scale.lerp(Vector3(1.0, 1.0, 1.0) * (clampf(u * 7.0, 0.01, 1.0) if u < 1.0 else 0.01), 1.0 - exp(-9.0 * delta))


## The stolen parcels come down on white parachutes, behind the fence.
func _drop_gifts(instant: bool, gone := false) -> void:
	for g: Array in _gifts:
		g[0].queue_free()
	_gifts.clear()
	if gone:
		return
	var i := 0
	for to: Vector3 in [Vector3(109.9, 1, -2.55), Vector3(113.1, 1, -2.55), Vector3(105.55, 1, -1.65), Vector3(118.35, 1, -1.9), Vector3(104.1, 3.02, -1.9)]: # the last one on the roof of the post office
		var n := Node3D.new()
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		n.add_child(Vox.node(Parcel.boxes([0.80, 0.80, 0.95, 0.90, 0.75][i]), 0.03))
		var c := Vox.node([[Vector3(0, 2.1, 0), Vector3(1.5, 0.22, 1.5), Color.WHITE], [Vector3(0, 2.26, 0), Vector3(1.0, 0.16, 1.0), Color(0.50, 0.78, 1.0)], [Vector3(0.68, 1.96, 0), Vector3(0.14, 0.2, 1.4), Color(0.50, 0.78, 1.0)], [Vector3(-0.68, 1.96, 0), Vector3(0.14, 0.2, 1.4), Color(0.50, 0.78, 1.0)], [Vector3(0.36, 1.42, 0), Vector3(0.03, 1.1, 0.03), Color(0.9, 0.9, 0.9)], [Vector3(-0.36, 1.42, 0), Vector3(0.03, 1.1, 0.03), Color(0.9, 0.9, 0.9)]], 0.02)
		c.scale = Vector3.ONE * 0.01
		n.add_child(c)
		level.add_child(n)
		_gifts.append([n, c, hover(MailRail.ANGLE[state.at]) + Vector3(1.8 if i % 2 else -1.8, 2.6, 0), 0.7 + i * 0.28, to])
		n.position = to if instant else _gifts[-1][2]
		i += 1


func _process(delta: float) -> void:
	if not level.is_host() and level.started: # no need to wait for news of where he is
		var here := _place(_t)
		_goal = here[0]
		_goal_v = Vector3.ZERO
		_to_yaw = here[1]
	super(delta)
	_beam.visible = false
	if _stars.visible: # round his head, not round the bell
		_stars.global_position = puff_rig().at_bone("Cap", Vector3(0, 0.75, -0.3))
		_stars.scale = Vector3.ONE * maxf(_dizzy, 0.01) * 1.9


# --- Building --------------------------------------------------------------------------------------------

static var _flat_: StandardMaterial3D


## For signs: the colours as they are, without light and shadow.
static func flat() -> StandardMaterial3D:
	if _flat_ == null:
		_flat_ = StandardMaterial3D.new()
		_flat_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flat_.vertex_color_use_as_albedo = true
		_flat_.vertex_color_is_srgb = true
		_flat_.disable_fog = true
	return _flat_


func _build() -> void:
	set_meta("home", HOME)
	_pick.seed = level.rng.randi()
	spot = hover(0.0)
	_was = spot
	_to_yaw = 0.0
	_circle = red(Warn.ring(RING))
	_purr.stream = Sfx.loop_stream("loop_prop")
	_purr.bus = "World"
	_purr.unit_size = 14.0
	_purr.max_distance = 60.0
	add_child(_purr)
	var white := Color(0.96, 0.98, 1.0)
	_puff = Vox.node([[Vector3.ZERO, Vector3(0.80, 0.80, 0.80), white], [Vector3(0.36, 0.2, 0), Vector3(0.5, 0.5, 0.6), Color(0.84, 0.92, 1.0)], [Vector3(-0.32, -0.2, 0.1), Vector3(0.5, 0.5, 0.5), Color(0.84, 0.92, 1.0)], [Vector3(0, 0.3, 0.36), Vector3(0.45, 0.45, 0.45), white], [Vector3(0.1, -0.3, -0.36), Vector3(0.5, 0.45, 0.45), white]], 0.05)
	loose(_puff)
	var arrow := []
	for q: Array in [[0.60, 0.28, 0.52], [0.24, 0.96, 0.20], [0.06, 0.68, 0.18], [-0.11, 0.40, 0.18], [-0.27, 0.14, 0.16]]:
		arrow.append([Vector3(0, q[0], 0), Vector3(q[1], q[2], 0.26), Color(0.10, 0.40, 1.0)])
		arrow.append([Vector3(0, q[0], 0), Vector3(q[1] + 0.15, q[2] + 0.15, 0.18), Color.WHITE]) # so it shows before the clouds and the grass
	_pointer = Vox.node(arrow, 0.0, flat())
	loose(_pointer)
	_rope = Vox.node([[Vector3.ZERO, Vector3.ONE, Color(0.36, 0.20, 0.12)]], 0.0)
	loose(_rope)
	for i in 2:
		var g := Vox.node([[Vector3.ZERO, Vector3(0.80, 1.28, 0.80), Color(1.0, 0.72, 0.10), true]], 0.0)
		for q in 2:
			var ray := Props.sun_ray(Vector2(2.4, 3.4), 0.7, Color(1.0, 0.76, 0.25))
			ray.rotation = Vector3(0, PI * 0.5 * q, PI)
			ray.position.y = 0.6
			g.add_child(ray)
		loose(g)
		_glow.append(g)
		var b := []
		var d := -1.0 if i == 0 else 1.0
		for n in 2:
			for y in 5:
				var x := (n * 0.95 + (2 - absi(y - 2)) * 0.30) * d
				b.append([Vector3(x, (y - 2) * 0.36, 0), Vector3(0.46, 0.38, 0.22), Color(1.0, 0.80, 0.14), true])
				b.append([Vector3(x, (y - 2) * 0.36, -0.10), Vector3(0.62, 0.54, 0.12), Color(0.12, 0.16, 0.34)])
		var s := Vox.node(b, 0.0)
		loose(s)
		_signs.append(s)
	for i in 3: # a cloud under each of his places
		var c := MeshInstance3D.new()
		c.mesh = Props.cloud_mesh(i)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var at := hover(MailRail.ANGLE[i], OUT + 0.4)
		c.position = Vector3(at.x, MailRail.CLOUD - 1.0, at.z)
		c.scale = Vector3(0.40, 0.42, 0.85)
		c.set_meta("size", c.scale)
		add_child(c)
		_clouds.append(c)
	for i in 2:
		var t := StormTrail.new(0.55, Color(0.94, 0.98, 1.0))
		add_child(t)
		_wind.append(t)
	_lamp = Props.light(Vector3.ZERO, Color(1.0, 0.95, 0.86), 2.2, 9.5)
	_lamp.omni_attenuation = 0.8
	_lamp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_lamp)
	_hat = Vox.node([[Vector3(0, 0.10, 0), Vector3(1.18, 0.34, 1.18), Color(0.13, 0.24, 0.62)], [Vector3(0, 0.36, 0), Vector3(1.32, 0.26, 1.32), Color(0.15, 0.28, 0.70)], [Vector3(0, -0.04, 0.72), Vector3(1.0, 0.10, 0.46), Color(0.07, 0.11, 0.30)], [Vector3(0, 0.12, 0.62), Vector3(0.34, 0.30, 0.10), Color(1.0, 0.78, 0.20)]], 0.04)
	loose(_hat)
	_build_belfry()


## A frame for a bell beside the last gate. The bell is missing.
func _build_belfry() -> void:
	var w := Props.WOOD_D.lightened(0.08)
	var y0 := MailRail.KNOT.y - BELFRY.y
	var b := []
	for x: float in [-0.95, 0.95]:
		b.append([Vector3(x, (y0 + 1.35) * 0.5, 0), Vector3(0.26, 1.35 - y0, 0.26), w])
		b.append([Vector3(x, y0 + 0.14, 0), Vector3(0.50, 0.28, 0.50), Props.GREY_D])
	b.append([Vector3(0, 1.28, 0), Vector3(2.4, 0.22, 0.30), w.lightened(0.05)])
	for i in 3:
		b.append([Vector3(0, 1.46 + i * 0.20, 0), Vector3(2.7 - i * 0.75, 0.20, 1.35 - i * 0.32), Color(0.20, 0.46, 0.80).lightened(0.08 * i)])
	b.append([Vector3(0, 2.02, 0), Vector3(0.24, 0.24, 0.24), Props.GOLD])
	b.append([Vector3(0, 1.08, 0), Vector3(0.16, 0.22, 0.16), Props.GREY_D])
	var n := Vox.node(b, 0.03)
	n.position = BELFRY
	add_child(n)


static func _bell() -> Array:
	var g := Color(1.0, 0.76, 0.20)
	return [[Vector3(0, 0.62, 0), Vector3(0.34, 0.26, 0.34), g.lightened(0.10)], [Vector3(0, 0.34, 0), Vector3(0.72, 0.44, 0.72), g.lightened(0.06)], [Vector3(0, -0.04, 0), Vector3(0.90, 0.44, 0.90), g], [Vector3(0, -0.34, 0), Vector3(1.18, 0.24, 1.18), g.darkened(0.08)], [Vector3(0, -0.54, 0), Vector3(0.26, 0.24, 0.26), g.darkened(0.25)]]


# --- The controls ----------------------------------------------------------------------------------------

## The camera looks past posts.
static func slim(p: Part) -> void:
	for n in p.get_children():
		if n is StaticBody3D:
			n.collision_layer = Level.THIN


## Coral's wheel sets the points. You hold it, and one push of the stick is one track to that side;
## that is faster and surer than turning slowly when he slips away.
class Wheel extends TurnPost:
	var boss: CaptainPuff
	var goal := 0.0
	var _free := true
	var _again := 0.0

	func _ready() -> void:
		kind = "post"
		label = "STEER"
		stops = MailRail.ANGLE.duplicate()
		super()
		goal = state.get("angle", 0.0)
		add_child(Vox.node([[Vector3(0, 0.55, 0), Vector3(0.44, 0.90, 0.44), Props.GREY], [Vector3(0, 1.02, 0), Vector3(0.60, 0.12, 0.60), Props.GREY_D]], 0.04))
		var c := Props.CORAL
		var w := Color(0.98, 0.97, 0.93)
		var b := [[Vector3(0, 1.45, 0), Vector3(0.20, 0.90, 0.20), Props.GREY_D], [Vector3(0, 1.16, 0), Vector3(0.86, 0.16, 0.16), Props.GOLD], [Vector3(0, 1.16, 0), Vector3(0.16, 0.16, 0.86), Props.GOLD]]
		for q: Array in [[0.12, 0.30, 1.08], [-0.52, 1.10, 0.22], [-0.72, 0.74, 0.20], [-0.91, 0.34, 0.20]]: # z, width, length
			b.append([Vector3(0, 1.98, q[0]), Vector3(q[1], 0.20, q[2]), w])
			b.append([Vector3(0, 2.09, q[0]), Vector3(q[1] - 0.18, 0.06, q[2] - (0.18 if q[2] > 0.5 else 0.0)), c])
		_arm.position.y = 0.0
		_arm.add_child(Vox.node(b, 0.03))
		body(Vector3(0.40, 1.0, 0.40), Vector3(0, 1.4, 0))
		body(Vector3(1.40, 0.36, 1.80), Vector3(0, 1.98, -0.16)) # as far as the arrow turns, above everybody's head
		CaptainPuff.slim(self)

	## 0, 1 or 2: the track that is set.
	func track() -> int: return MailRail.ANGLE.find(_near(goal if _mine() else float(state.angle)))

	func _mine() -> bool:
		var by: String = state.get("by", "")
		return by != "" and level.players[by].local

	func _near(a: float) -> float:
		var best: float = stops[0]
		for s: float in stops:
			best = s if absf(s - a) < absf(best - a) else best
		return best

	func turn(push: float, delta: float) -> void:
		_again -= delta
		if absf(push) < 0.35:
			_free = true
			return
		if absf(push) < 0.5 or not _free and _again > 0.0:
			return
		_free = false
		_again = 0.5
		var n := clampi(stops.find(_near(goal)) + (1 if push > 0.0 else -1), 0, stops.size() - 1)
		if stops[n] != goal:
			goal = stops[n]
			Sfx.play("dial", 1.1, 2.8, global_position)
			if level.active == state.by:
				Settings.buzz(20)
			level.turned(id, goal)

	func prompt(who: String) -> String:
		return super(who) if boss and boss.state.mode in ["play", "laugh", "hit"] else ""

	func left_at() -> float: return goal

	func apply(old: Dictionary, instant: bool) -> void:
		super(old, instant)
		if _mine() and old.get("by", "") != state.by: # whoever comes running does not turn it at once
			_free = not pushed
			_again = 0.5
		if instant or not _mine():
			goal = state.angle
		if instant:
			angle = goal
		elif state.angle != old.get("angle", 0.0):
			Sfx.play("points", 1.0, 3.8, MailRail.KNOT)
			Fx.sparkle(level, MailRail.KNOT + Vector3(0, 0.3, 0), Color(1.0, 0.9, 0.6), 8)

	func _process(delta: float) -> void:
		angle = move_toward(angle, goal if _mine() else float(state.angle), delta * MailRail.ANGLE[2] / MailRail.TURNING)
		_arm.rotation.y = -deg_to_rad(angle)


## Orange's button sends the cart.
class Sender extends Knob:
	var boss: CaptainPuff
	var _ready_ := 0.0

	func _ready() -> void:
		super()
		CaptainPuff.slim(self)

	func _process(delta: float) -> void: # its cap shines and pumps when it can be pressed
		super(delta)
		_ready_ = move_toward(_ready_, 1.0 if prompt(only) != "" else 0.0, delta * 5.0)
		_cap.material_override = Vox.glow(Props.GOLD if _ready_ > 0.5 else Color(0.42, 0.32, 0.26), 2.2 if _ready_ > 0.5 else 0.25)
		_cap.scale = Vector3(1.0 + 0.16 * _ready_, _cap.scale.y * (1.0 + 0.6 * _ready_ * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009))), 1.0 + 0.16 * _ready_)

	func prompt(who: String) -> String:
		if who != only or boss == null or boss.state.mode != "play" or boss.parcel().state.at != "scale" or boss.rail().state.run != 0:
			return ""
		return label

	func host_use(who: String, down: bool) -> void:
		if down and prompt(who) != "":
			if boss.why_not() == "":
				level.set_state(id, {"n": int(state.get("n", 0)) + 1})
			boss.send()
