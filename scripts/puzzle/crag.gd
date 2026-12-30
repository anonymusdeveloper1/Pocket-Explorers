class_name Crag
extends Machine
## A climbing wall for two, in one or more pitches with a ledge between them.
## Explorers on it move from block to block; the host checks every move against
## the rules in Climb, and both phones play the same movement from the state.
## Origin: middle of the wall, floor height, plane of the first pitch.

const S := 1.5 ## block size
const W := Climb.W
const BACK := 2.0 ## each pitch stands this much further back
const LOOK := { # wall, second shade, hold, trim
	"cliff": [Color(0.50, 0.43, 0.47), Color(0.40, 0.34, 0.40), Color(0.97, 0.80, 0.55), Color(0.50, 0.74, 0.20)],
	"falls": [Color(0.46, 0.66, 0.88), Color(0.36, 0.55, 0.80), Color(0.95, 0.98, 1.0), Color(0.95, 0.98, 1.0)],
	"clock": [Color(0.36, 0.23, 0.17), Color(0.28, 0.18, 0.14), Color(1.0, 0.80, 0.34), Color(0.86, 0.60, 0.22)],
	"tree": [Color(0.46, 0.30, 0.20), Color(0.36, 0.23, 0.17), Color(1.0, 0.72, 0.40), Color(0.46, 0.74, 0.22)],
	"giant": [Color(0.44, 0.47, 0.44), Color(0.36, 0.39, 0.38), Color(0.93, 0.88, 0.74), Color(0.36, 0.60, 0.26)],
}
const SIGNS := {"tree": [3, 4, 0], "giant": [0, 1]} ## symbols of the leaf and light colours
const ICE := Color(0.62, 0.92, 1.0)

var kind := "cliff"
var need := "" ## text while the gear is still on its stand
var _bottom: Array[float] = []
var _nodes: Array = [] ## per pitch: what can change, by name
var _ride := {}
var _lock := {"orange": 0.0, "coral": 0.0}
var _wait := {}
var _hand := false
var _marks: Array[Node3D] = []
var _t := 0.0
var _hail: Array = []
var _beam: Node3D
var _beam2: Node3D
var _state_key := ""


static func make(rule: String, rows: Array) -> Crag:
	var c := Crag.new()
	c.kind = rule
	c.begin(rows.map(func(r): return Climb.from(rule, r)))
	c.state.on = [false, false]
	c.state.m = -1
	c.state.c = 0
	c.set_meta("first", c.state.duplicate(true))
	return c


func pitch(r := -1) -> Climb: return rounds[clampi(state.round if r < 0 else r, 0, rounds.size() - 1)]
func height() -> float: return _bottom[-1]
func idx(who: String) -> int: return 0 if who == "orange" else 1
func on(who: String) -> bool: return state.on[idx(who)]
func cell(who: String) -> int: return state.s[idx(who)]
func hanging(who: String) -> bool: return on(who) and not pitch().ledge(cell(who))


# --- Places --------------------------------------------------------------------------

## Where an explorer in cell i of pitch r stands or hangs: always in front of what carries them there.
func spot(r: int, i: int) -> Vector3:
	var l := pitch(r)
	var c := Climb.at(i)
	var x := (c.x - 3) * S
	var z := -BACK * r
	if c.y == 0:
		return Vector3(x, _bottom[r], z + 0.9)
	if c.y == l.h - 1:
		return Vector3(x, _bottom[r + 1], z - 1.1)
	return Vector3(x, _bottom[r] + c.y * S + 0.04, z + 0.46 + _juts(l, i))


## How much further than an ordinary hold the thing on this block comes out of the wall.
func _juts(l: Climb, i: int) -> float:
	match l.g[i]:
		"r": return 0.16
		"w": return 0.16
		"s", "t": return 0.34
	if kind == "clock" and l.wheel_of[i] >= 0:
		return 0.40
	return 0.31 if kind == "tree" and l.num[i] in range(0, 6) else 0.0


## Middle of the block on the wall face.
func face_of(r: int, i: int, out := 0.2) -> Vector3:
	var c := Climb.at(i)
	return Vector3((c.x - 3) * S, _bottom[r] + (c.y + 0.5) * S, -BACK * r + out)


func near(p: Vector3) -> float: ## for the use button
	var q := to_local(p)
	return 0.6 if absf(q.x) < 5.2 and q.z > 0.1 and q.z < 2.2 and absf(q.y) < 1.0 else INF


func where(who: String) -> Vector3:
	var r: Dictionary = _ride.get(who, {})
	if r.is_empty():
		return to_global(spot(mini(state.round, rounds.size() - 1), cell(who)))
	return to_global(_along(r))


func moving(who: String) -> bool:
	return _ride.has(who) and (_ride[who].t < 1.0 or _ride[who].delay > 0.0)


func face(who: String) -> float:
	if moving(who) and _ride[who].kind == "walk":
		var d: Vector3 = _ride[who].to - _ride[who].from
		return atan2(d.x, d.z - 0.001)
	return PI


func _along(r: Dictionary) -> Vector3:
	var t: float = clampf(r.t, 0.0, 1.0)
	var a: Vector3 = r.from
	var b: Vector3 = r.to
	match r.kind:
		"step":
			var k := t * t * (3.0 - 2.0 * t)
			return a.lerp(b, k) + Vector3(0, 0, sin(t * PI) * 0.10)
		"mantle":
			var up := clampf(t * 1.6, 0.0, 1.0)
			var over := clampf(t * 2.2 - 1.2, 0.0, 1.0)
			return Vector3(lerpf(a.x, b.x, t), lerpf(a.y, b.y, 1.0 - (1.0 - up) * (1.0 - up)), lerpf(a.z, b.z, over * over * (3.0 - 2.0 * over)))
		"over": # back over the edge
			var out := clampf(t * 2.0, 0.0, 1.0)
			var dn := clampf(t * 2.0 - 1.0, 0.0, 1.0)
			return Vector3(lerpf(a.x, b.x, t), lerpf(a.y, b.y, dn), lerpf(a.z, b.z, out))
		"fall":
			return Vector3(b.x, lerpf(a.y, b.y, t * t), lerpf(a.z, b.z, minf(t * 2.0, 1.0)))
		"fly":
			var k := t * t * (3.0 - 2.0 * t)
			return a.lerp(b, k) + Vector3(0, 0, sin(t * PI) * 0.75)
		"toss":
			return a.lerp(b, t) + Vector3(0, sin(t * PI) * 0.9, sin(t * PI) * 0.7)
		"wheel":
			var c: Vector3 = r.mid
			var q := a - c
			return c + q.rotated(Vector3.BACK, -PI / 2 * (t * t * (3.0 - 2.0 * t))) if q.length() > 0.1 else b
	return a.lerp(b, t)


func _go(who: String, to: Vector3, how: String, time: float, delay := 0.0, mid := Vector3.ZERO) -> void:
	_ride[who] = {"from": to_local(where(who)) if _ride.has(who) or on(who) else to_local(level.players[who].global_position), "to": to, "kind": how, "t": 0.0, "time": maxf(time, 0.05), "delay": delay, "mid": mid, "begun": false}


# --- What the wall shows on the explorers ---------------------------------------------------

## [clip, speed, does the tool stay in the hand]
func pose(who: String) -> Array:
	var up := who == "orange" and pitch()._shield_up(state.s[2])
	if moving(who) and _ride[who].delay <= 0.0:
		return [{"walk": "walk", "fly": "pulled", "toss": "jump" if _ride[who].t < 0.5 else "fall", "fall": "fall", "wheel": "hang"}.get(_ride[who].kind, "climb"), 1.5, up]
	var hang := hanging(who)
	if up:
		return [("wall_" if hang else "") + ("guard" if kind == "falls" else "raise"), 1.0, true]
	return ["hang" if hang else "idle", 1.0, false]


func step_kind() -> String:
	return {"cliff": "stone", "falls": "ice", "clock": "metal", "tree": "wood", "giant": "stone"}[kind]


func _begin_ride(who: String, r: Dictionary) -> void:
	var p: Player = level.players[who]
	var at := to_global(r.from)
	match r.kind:
		"step", "over":
			_hand = not _hand
			p.avatar.again("climb_l" if _hand else "climb_r", 0.05, 0.30 / r.time)
			Sfx.play("grip_" + step_kind(), randf_range(0.93, 1.08), 0.0, at)
			Sfx.play("cloth", randf_range(0.9, 1.1), -4.0, at)
		"mantle":
			p.avatar.again("mantle", 0.05, 0.54 / r.time)
			Sfx.play("grip_" + step_kind(), 0.9, 0.0, at)
			Sfx.speak("heave_", who, 1.0, 0.0, at)
		"toss":
			p.avatar.kick(3.0)
			Sfx.speak("jump_", who, 1.1, 0.0, at)
			Sfx.play("leap", 0.9, 2.0, at)
		"fall":
			Sfx.play("leap", 0.8, 0.0, at)
		"fly":
			Sfx.play("whoosh", 1.0, 2.0, at)


func _end_ride(who: String, r: Dictionary) -> void:
	var p: Player = level.players[who]
	var at := to_global(r.to)
	if r.kind in ["fall", "mantle"] or r.kind in ["toss", "fly"] and pitch().ledge(cell(who)):
		Sfx.play("step_" + step_kind(), 0.85, 2.0, at)
		Sfx.play("land", 1.1, -4.0 if r.kind != "fall" else 2.0, at)
		Fx.dust(level, at, 9)
		p.avatar.kick(-3.0 if r.kind != "fall" else -5.0)
	elif r.kind in ["toss", "fly"]:
		Sfx.play("grip_" + step_kind(), 0.95, 3.0, at)
		p.avatar.kick(-2.4)
		Fx.dust(level, at + Vector3(0, 1.0, 0), 6)
	if on(who):
		p.safe_point = at


func _physics_process(delta: float) -> void:
	for who: String in _ride:
		var r: Dictionary = _ride[who]
		if r.delay > 0.0:
			r.delay -= delta
			continue
		if r.t >= 1.0:
			continue
		if not r.begun:
			r.begun = true
			_begin_ride(who, r)
		r.t += delta / r.time
		if r.t >= 1.0:
			r.t = 1.0
			_end_ride(who, r)


# --- Moves --------------------------------------------------------------------------------------

func prompt(who: String) -> String:
	if solved():
		return ""
	if not on(who):
		return "CLIMB"
	if cell(who) < W:
		return "START OVER" if state.s != logic().start() else ""
	return "LET GO" if pitch().can_fall(state.s, who == "coral") else ""


func host_use(who: String, down: bool) -> void:
	if not down or prompt(who) == "" or state.get("won", 0) > state.round:
		return
	if not on(who):
		if level.players[who].gear == "":
			level.event.rpc("say", id, "%s needs a tool first. Take it from the stand" % who.capitalize())
			return
		var o: Array = state.on.duplicate()
		o[idx(who)] = true
		level.set_state(id, {"on": o, "m": -1})
	elif cell(who) < W:
		again()
	else:
		tap(who, 16 + idx(who))


## Host: this part of the wall from its beginning.
func again() -> void:
	if not solved() and state.get("won", 0) <= state.round:
		_wait.clear()
		level.set_state(id, {"s": logic().start(), "m": -2, "c": state.c + 1})


## The stick asks for a step in direction d.
func can_step(who: String, d: int) -> bool:
	if solved() or state.get("won", 0) > state.round:
		return false
	if d == 3 and cell(who) < W and state.round == 0:
		return true # back to the ground
	return can(who, d + idx(who) * 4)


func can(who: String, m: int) -> bool:
	return not solved() and on(who) and (m < 0 or logic().who(m) == who and not logic().step(state.s, m).is_empty() and (on(level.other(who)) or _alone(m)))


## Moves that touch the friend need the friend to be on the wall.
func _alone(m: int) -> bool:
	var i := 1 - idx(logic().who(m))
	return m < 8 or m >= 16 or logic().step(state.s, m)[i] == state.s[i]


func ask(m: int) -> void:
	level.ask_move(id, m, cell(logic().who(m)))


## Host: a move that a phone asked for from cell `from`.
func host_move(who: String, m: int, from: int) -> void:
	if cell(who) == from or from < 0:
		tap(who, m)


func tap(who: String, m: int) -> void:
	if _lock[who] > 0.0:
		_wait[who] = m
	else:
		press(who, m)


func press(who: String, m: int) -> void:
	if solved() or state.get("won", 0) > state.round or not on(who) or logic().who(m) != who:
		return
	if m & 3 == 3 and m < 8 and cell(who) < W and state.round == 0:
		var o: Array = state.on.duplicate()
		o[idx(who)] = false
		level.set_state(id, {"on": o, "m": -1})
		return
	if not can(who, m):
		return
	var s: Array = state.s
	var n := logic().step(s, m)
	var time := _time_of(m, s, n)
	_lock[who] = time
	if n[1 - idx(who)] != s[1 - idx(who)] or m >= 8 and m < 16:
		_lock[level.other(who)] = maxf(_lock[level.other(who)], time if n[1 - idx(who)] != s[1 - idx(who)] else 0.0)
	var patch := {"s": n, "m": m, "c": state.c + 1}
	if logic().won(n):
		patch.won = state.round + 1
		busy = time + 0.5
	level.set_state(id, patch)


func _time_of(m: int, s: Array, n: Array) -> float:
	if m >= 16:
		return 0.45
	if m < 8:
		var i := m >> 2
		var a := pitch().ledge(s[i])
		var b := pitch().ledge(n[i])
		return 0.28 if a == b else (0.50 if b and n[i] >= W else 0.36)
	return {"cliff": [0.62, 0.85], "falls": [0.35, 0.85], "clock": [0.95, 0.95], "tree": [0.80, 0.75], "giant": [0.35, 0.95]}[kind][(m >> 2) & 1]


func host_tick(delta: float) -> void:
	busy = maxf(busy - delta, 0.0)
	for who: String in _lock:
		_lock[who] = maxf(_lock[who] - delta, 0.0)
		if _lock[who] <= 0.0 and _wait.has(who):
			var m: int = _wait[who]
			_wait.erase(who)
			press(who, m)
	if busy <= 0.0 and state.get("won", 0) > state.round:
		var r: int = state.won
		_wait.clear()
		if r < rounds.size():
			busy = 0.6
			level.set_state(id, {"round": r, "s": rounds[r].start(), "m": -3})
		else:
			level.set_state(id, {"round": r, "on": [false, false], "m": -3})


# --- The gear button -------------------------------------------------------------------------------

## What this explorer's tool can do now: [move, block that shows the mark].
func options(who: String) -> Array:
	var out := []
	if solved() or not on(who):
		return out
	for d in 4:
		var m := 8 + idx(who) * 4 + d
		if can(who, m):
			out.append([m, _mark(m)])
	return out


## The block a gear move works on.
func _mark(m: int) -> int:
	var l := pitch()
	var s: Array = state.s
	var n := l.step(s, m)
	var me: int = s[(m >> 2) & 1]
	var mate: int = s[1 - ((m >> 2) & 1)]
	var d := m & 3
	match kind + str((m >> 2) & 1):
		"cliff0", "clock1": return l.nb[me][d]
		"cliff1": return l._line(me, d, 9, "r")
		"falls1": return l._water_line(s[0], s[2], me, d)
		"tree0": return l._line(me, d, 9, "123")
		"clock0", "giant1": return n[(m >> 2) & 1] if n[(m >> 2) & 1] != me else mate
		"tree1": return mate
		"giant0": # the crystal the light will reach, or the block next to him
			if s[2] == 0:
				var c := l._line(me, d, 9, "ST")
				return c if c >= 0 else l.nb[me][d]
	return me


## The move the gear button would make: the way you last pushed, else the first.
func aimed(who: String) -> int:
	var o := options(who)
	for q: Array in o:
		if q[0] & 3 == level.players[who].aim_dir:
			return q[0]
	return o[0][0] if o.size() > 0 else -1


## Which option works on this block, or -1.
func option_at(who: String, i: int) -> int:
	for q: Array in options(who):
		if q[1] == i:
			return q[0]
	return -1


func no_gear(who: String) -> void:
	var d: int = maxi(level.players[who].aim_dir, 2 if kind != "cliff" else 0)
	var t: String = pitch().why(state.s, 8 + idx(who) * 4 + d)
	level.toast.emit(t if t != "" else "Nothing to aim at from here")
	Sfx.play("wrong", 1.4, -8.0)


func refuse_step(who: String, m: int) -> void:
	var p: Player = level.players[who]
	p.avatar.kick(-1.2)
	Sfx.play("bump", randf_range(0.95, 1.05), 0.0, p.global_position)
	var t: String = pitch().why(state.s, m)
	if t != "" and t != "Nothing to hold on to there":
		level.toast.emit(t)


## Block under a finger, or -1.
func cell_at(screen: Vector2) -> int:
	var best := -1
	var best_d := 1e9
	for i in pitch().n:
		var at := to_global(face_of(state.round, i))
		if level.cam.is_position_behind(at):
			continue
		var d := level.cam.unproject_position(at).distance_to(screen)
		if d < best_d:
			best = i
			best_d = d
	var size := level.cam.unproject_position(to_global(face_of(state.round, 0))).distance_to(level.cam.unproject_position(to_global(face_of(state.round, 1))))
	return best if best_d < size * 0.75 else -1


# --- Both phones: play the change ----------------------------------------------------------------------

func apply(old: Dictionary, instant: bool) -> void:
	for who: String in level.players:
		var p: Player = level.players[who]
		var is_on: bool = state.on[idx(who)] and not solved()
		if is_on and p.mount != self:
			p.mount = self
			p.aiming = false
			p.holding = ""
			_ride.erase(who)
			if not instant:
				state.on[idx(who)] = false # start the walk from where the explorer stands
				_go(who, spot(state.round, cell(who)), "walk", 0.3)
				if who == level.active and not level.has_meta("climb_tip"):
					level.set_meta("climb_tip", true)
					level.toast.emit("Push the stick to climb. Hold the tool button to aim")
				state.on[idx(who)] = true
		elif not is_on and p.mount == self:
			p.mount = null
			p.aiming = false
			_ride.erase(who)
			var top := solved()
			p.teleport(to_global(spot(rounds.size() - 1 if top else 0, (pitch().n - W + (2 if who == "orange" else 4)) if top else cell(who))) + Vector3(0, 0.02, 0.35 if not top else 0.0))
			p._net_seen = false
	if instant:
		_ride.clear()
		if state.get("gone", false):
			pass
		for r in rounds.size():
			_look(r, true)
		return
	if state.get("won", 0) > old.get("won", 0):
		var at := to_global(face_of(state.round, pitch().n - 4))
		get_tree().create_timer(0.45).timeout.connect(func():
			if is_inside_tree():
				Sfx.jingle("solved", 1.6)
				Settings.buzz(50)
				for i in 4:
					Fx.sparkle(level, at + Vector3(randf_range(-4, 4), 1.0, 1.0), Glyphs.COLORS[i], 26)
				if state.won < rounds.size():
					level.toast.emit("Up you go! Next wall: %d of %d" % [state.won + 1, rounds.size()]))
	if old.get("round", 0) != state.round:
		if not solved():
			for who: String in level.players: # walk along the ledge to the new start
				if on(who):
					_go(who, spot(state.round, cell(who)), "walk", 0.55)
			_look(state.round, true)
		return
	if state.get("m", -1) == -2:
		Sfx.play("whoosh", 0.8, 0.0, global_position)
		for who: String in level.players:
			if on(who):
				_go(who, spot(state.round, cell(who)), "fall" if not pitch().ledge(old.s[idx(who)]) else "walk", 0.5)
		_look(state.round, false)
		return
	if state.get("c", 0) != old.get("c", 0):
		_play(old.s, state.s, state.m)


func _play(was: Array, now: Array, m: int) -> void:
	var l := pitch()
	var r: int = state.round
	var i := idx(l.who(m))
	var who := l.who(m)
	var p: Player = level.players[who]
	if m >= 16:
		_go(who, spot(r, now[i]), "fall", 0.45)
	elif m < 8:
		var a := l.ledge(was[i])
		var b := l.ledge(now[i])
		var how := "step"
		if a and b: how = "walk"
		elif b and now[i] >= W: how = "mantle"
		elif a and was[i] >= W: how = "over"
		_go(who, spot(r, now[i]), how, _time_of(m, was, now))
	else:
		_play_gear(was, now, m, who, p)
		return
	_look(r, false)


func _after(t: float, what: Callable) -> void:
	get_tree().create_timer(t).timeout.connect(func():
		if is_inside_tree():
			what.call())


func _play_gear(was: Array, now: Array, m: int, who: String, p: Player) -> void:
	var l := pitch()
	var r: int = state.round
	var f := level.other(who)
	var hit: float = Gear.KINDS[p.gear if p.gear != "" else "hammer"].hit
	var now_state: Array = state.s
	var mark := -1
	state.s = was # the mark belongs to the moment before the move
	mark = _mark(m)
	state.s = now_state
	var at := to_global(face_of(r, maxi(mark, 0), 0.3))
	if not (kind in ["falls", "giant"] and who == "orange"):
		p.use_gear(1.25)
		hit /= 1.25
	match kind + str(idx(who)):
		"cliff0":
			_after(hit, func():
				_look(r, false)
				Sfx.play("peg", 1.0 if now[2] > was[2] else 1.25, 0.0, at)
				Fx.dust(level, at, 10)
				Fx.sparkle(level, at, Props.GOLD, 8)
				level.shake(0.07))
		"cliff1":
			_after(hit, func():
				Gear.arrow(level, p.avatar.gear_point(), at, func():
					Sfx.play("arrow_hit", 1.0, 0.0, at)
					Sfx.play("rope", 1.0, 0.0, at)
					Fx.sparkle(level, at, Props.GOLD, 12)
					_look(r, false)))
		"falls0", "giant0":
			var up: bool = now[2] & 1 == 1 if kind == "falls" else now[2] != 0
			p.avatar.kick(1.6 if up else -1.4)
			Sfx.play(("shield_up" if up else "shield_down") if kind == "falls" else ("light_on" if up else "light_off"), 1.0, 0.0, p.global_position)
			_look(r, false)
		"falls1":
			_after(hit, func():
				Gear.frost(level, p.avatar.gear_point(), at, func():
					Sfx.play("freeze", 1.0, 0.0, at)
					_look(r, false)))
		"clock0", "giant1":
			var mine: bool = now[idx(who)] != was[idx(who)]
			var target := f if not mine else ""
			_after(hit, func():
				var from := func(): return p.avatar.gear_point() if is_instance_valid(p) else at
				var to := func(): return level.players[target].global_position + Vector3(0, 1.0, 0) if target != "" else at
				Gear.chain(level, from, to, 0.42)
				Sfx.play("chain", 1.0, 0.0, at))
			var mover := who if mine else f
			_go(mover, spot(r, now[idx(mover)]), "fly", 0.42, hit + 0.12)
			if kind == "giant" and was[2] != 0:
				Sfx.play("light_off", 1.0, 0.0, level.players.orange.global_position)
				_after(hit + 0.1, func(): _look(r, false))
		"clock1":
			var j: int = l.wheel_of[mark]
			_after(hit, func():
				Sfx.play("clang", 1.0, 0.0, at)
				Fx.sparkle(level, at, Props.GOLD, 16)
				level.shake(0.08)
				_look(r, false))
			if now[0] != was[0]:
				var c := face_of(r, l.wh[j][1] * W + l.wh[j][0], 0.0)
				var a := spot(r, was[0])
				_go("orange", spot(r, now[0]), "wheel", 0.5, hit, Vector3(c.x, c.y - S * 0.5 + 0.04, a.z))
		"tree0":
			_after(hit, func():
				Gear.arrow(level, p.avatar.gear_point(), at, func():
					Sfx.play("arrow_hit", 1.2, 0.0, at)
					Sfx.play("leaves", 1.0, 0.0, at)
					Fx.sparkle(level, at, Glyphs.COLORS[SIGNS.tree["123".find(l.g[mark])]], 20)
					_look(r, false)))
		"tree1":
			_go(f, spot(r, now[0]), "toss", 0.45, 0.18)
			_after(0.18, func():
				Sfx.play("bash", 1.0, 0.0, at)
				Fx.ring(level, at, Color(0.7, 0.9, 1.0), 1.8, 0.3)
				p.avatar.kick(2.6))


# --- Building the wall --------------------------------------------------------------------------------

func _ready() -> void:
	reach = 40.0
	var y := 0.0
	_bottom = [0.0]
	for l: Climb in rounds:
		y += (l.h - 1) * S
		_bottom.append(y)
	view_at = global_position + Vector3(0, 4.0, 0)
	view_scale = 1.5
	view_pull = 0.55
	for r in rounds.size():
		_nodes.append({})
		_build_pitch(r)
	for i in 5: # marks for the blocks the tool can reach
		var m := Node3D.new()
		var b := []
		for k in 4:
			var a := TAU * k / 4.0 + PI / 4
			var c := Vector3(cos(a), sin(a), 0) * 0.62
			b.append([c, Vector3(0.30, 0.09, 0.09), Color(1.0, 0.95, 0.55), true])
			b.append([c + Vector3(0.105 * signf(c.x), -0.105 * signf(c.y), 0), Vector3(0.09, 0.30, 0.09), Color(1.0, 0.95, 0.55), true])
		m.add_child(Vox.node(b, 0.0))
		m.visible = false
		add_child(m)
		_marks.append(m)
	if kind == "giant":
		_beam = Node3D.new()
		add_child(_beam)


func _block(b: Array, at: Vector3, size: Vector3, c: Color, r: RandomNumberGenerator, vary := 0.12) -> void:
	b.append([at, size, c.darkened(r.randf() * vary) if r.randf() > 0.4 else c.lightened(r.randf() * vary * 0.6)])


func _build_pitch(r: int) -> void:
	var l := pitch(r)
	var look: Array = LOOK[kind]
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash(l.g) + r
	var z := -BACK * r
	var b := [] # with bevels
	var y0 := _bottom[r]
	var top := _bottom[r + 1]
	for i in l.n - W:
		var c := face_of(r, i, 0.0)
		var ch := l.g[i]
		var base: Color = look[0] if (Climb.at(i).x + Climb.at(i).y) % 2 else look[0].lerp(look[1], 0.45)
		match kind:
			"clock":
				for q in 2:
					_block(b, c + Vector3(0, -0.375 + q * 0.75, 0.02), Vector3(S - 0.03, 0.72, 0.16), base, rnd, 0.16)
			"tree":
				for q in 3:
					_block(b, c + Vector3(-0.5 + q * 0.5, rnd.randf_range(-0.06, 0.06), 0.03 + rnd.randf() * 0.10), Vector3(0.47, S - 0.02, 0.22), base, rnd, 0.2)
			_:
				for q in 4:
					_block(b, c + Vector3(-0.375 + (q % 2) * 0.75, -0.375 + (q / 2) * 0.75, 0.01 + rnd.randf() * 0.09), Vector3(0.74, 0.74, 0.24), base, rnd, 0.14)
		if i < W:
			continue
		if ch == "o":
			_hold(b, c, rnd)
	# trim along the edge of the ledge above
	for x in 14:
		var cx := (x - 6.5) * 0.75
		_block(b, Vector3(cx, top - 0.12, z + 0.05), Vector3(0.74, 0.30, 0.34), look[3], rnd, 0.14)
		if kind in ["cliff", "tree", "giant", "falls"] and rnd.randf() < 0.6: # grass or icicles hang over
			var d := rnd.randf_range(0.18, 0.5)
			_block(b, Vector3(cx + rnd.randf_range(-0.2, 0.2), top - 0.27 - d * 0.5, z + 0.16), Vector3(0.22, d, 0.14), look[3].darkened(0.06), rnd, 0.1)
	for s: float in [-1.0, 1.0]: # pillars left and right
		_pillar(b, s, y0, top, z, rnd)
	add_child(Vox.node(b, 0.035))
	call("_dress_" + kind, r, l)


func _hold(b: Array, c: Vector3, rnd: RandomNumberGenerator) -> void:
	var h: Color = LOOK[kind][2]
	var side := rnd.randf_range(-0.05, 0.05)
	match kind:
		"clock": # a brass rung
			b.append([c + Vector3(0, 0.38, 0.34), Vector3(0.92, 0.13, 0.13), h])
			for s: float in [-1.0, 1.0]:
				b.append([c + Vector3(s * 0.40, 0.38, 0.20), Vector3(0.14, 0.18, 0.28), h.darkened(0.15)])
			b.append([c + Vector3(0, -0.52, 0.26), Vector3(0.70, 0.12, 0.26), h.darkened(0.1)])
		"tree": # shelf mushrooms
			b.append([c + Vector3(side, 0.36, 0.30), Vector3(0.86, 0.16, 0.36), h])
			b.append([c + Vector3(side, 0.45, 0.28), Vector3(0.56, 0.10, 0.30), h.lightened(0.25)])
			b.append([c + Vector3(-side, -0.52, 0.28), Vector3(0.60, 0.14, 0.34), h.darkened(0.12)])
		_:
			b.append([c + Vector3(side, 0.36, 0.28), Vector3(0.80, 0.24, 0.36), h])
			b.append([c + Vector3(side - 0.12, 0.47, 0.24), Vector3(0.42, 0.12, 0.26), h.lightened(0.18)])
			b.append([c + Vector3(-side, -0.50, 0.24), Vector3(0.62, 0.18, 0.30), h.darkened(0.12)])


func _pillar(b: Array, s: float, y0: float, top: float, z: float, rnd: RandomNumberGenerator) -> void:
	var x := s * 5.72
	var look: Array = LOOK[kind]
	var y := y0
	var k := 0
	while y < top - 0.05:
		var h := minf(rnd.randf_range(0.7, 1.2) if kind != "clock" else 1.5, top - y)
		match kind:
			"clock":
				b.append([Vector3(x, y + h * 0.5, z + 0.25), Vector3(0.62, h - 0.04, 0.62), look[2].darkened(0.25 if k % 2 else 0.12)])
				b.append([Vector3(x, y + h - 0.08, z + 0.25), Vector3(0.80, 0.16, 0.80), look[2]])
			"tree":
				b.append([Vector3(x + rnd.randf_range(-0.1, 0.1), y + h * 0.5, z + 0.25), Vector3(1.0, h + 0.05, 0.9 + rnd.randf() * 0.4), look[1].lightened(rnd.randf() * 0.1)])
			_:
				b.append([Vector3(x + rnd.randf_range(-0.12, 0.12), y + h * 0.5, z + 0.2), Vector3(0.95 + rnd.randf() * 0.35, h, 0.8 + rnd.randf() * 0.5), look[1].lerp(look[0], rnd.randf())])
		y += h
		k += 1
	b.append([Vector3(x, top + 0.18, z + 0.1), Vector3(1.2, 0.36, 1.1), look[3]])


func _child(n: Node3D, at: Vector3) -> Node3D:
	n.position = at
	add_child(n)
	return n


func _sign(k: int, size: float, at: Vector3, parent: Node3D) -> void:
	var g := Glyphs.node(k, size, 0.07)
	g.position = at
	parent.add_child(g)


func _dress_cliff(r: int, l: Climb) -> void:
	var d := {"pegs": {}, "rings": {}}
	for i in l.n:
		var at := face_of(r, i, 0.0)
		if l.g[i] == "p":
			_child(Vox.node([[Vector3(0, 0.36, 0.13), Vector3(0.52, 0.52, 0.10), Props.WOOD], [Vector3(0, 0.36, 0.16), Vector3(0.32, 0.32, 0.10), Color(0.09, 0.07, 0.10)]], 0.02), at)
			var p := Vox.node([[Vector3(0, 0.36, 0.42), Vector3(0.24, 0.24, 0.70), Props.WOOD.lightened(0.15)], [Vector3(0, 0.36, 0.78), Vector3(0.34, 0.34, 0.14), Gear.STEEL], [Vector3(0, 0.36, 0.24), Vector3(0.36, 0.36, 0.10), Props.ORANGE], [Vector3(0, -0.5, 0.26), Vector3(0.62, 0.16, 0.30), Props.WOOD]], 0.03)
			d.pegs[i] = _child(p, at)
		elif l.g[i] == "r":
			d.rings[l.num[i]] = i
			_ring_target(at, Props.CORAL)
	d.rope = _rope()
	_nodes[r] = d


func _ring_target(at: Vector3, c: Color) -> void:
	var b := []
	for k in 8:
		var a := TAU * k / 8.0
		b.append([Vector3(cos(a), sin(a), 0) * 0.42 + Vector3(0, 0, 0.22), Vector3(0.24, 0.24, 0.16), Color(1, 0.96, 0.88) if k % 2 else c])
	b.append([Vector3(0, 0, 0.18), Vector3(0.62, 0.62, 0.10), Color(1, 0.96, 0.88)])
	b.append([Vector3(0, 0, 0.24), Vector3(0.24, 0.24, 0.12), Props.GOLD])
	_child(Vox.node(b, 0.02), at)


func _rope() -> Node3D:
	var n := Node3D.new()
	var b := []
	for k in 25: # hangs three and a half blocks down
		b.append([Vector3(0, -0.12 - k * 0.2, 0.36 + sin(k * 0.7) * 0.02), Vector3(0.13, 0.19, 0.13), Color(0.93, 0.78, 0.50) if k % 2 else Color(0.80, 0.62, 0.36)])
	for k in 4: # knots to hold on to
		b.append([Vector3(0, 0.36 - k * S, 0.36), Vector3(0.36, 0.24, 0.32), Color(0.97, 0.84, 0.58)])
		b.append([Vector3(0, -0.5 - k * S, 0.36), Vector3(0.32, 0.18, 0.28), Color(0.90, 0.74, 0.48)])
	b.append([Vector3(0, 0.02, 0.4), Vector3(0.10, 0.10, 0.7), Props.WOOD])
	n.add_child(Vox.node(b, 0.02))
	n.visible = false
	add_child(n)
	return n


func _dress_falls(r: int, l: Climb) -> void:
	var d := {"ice": {}, "water": {}, "tag": {}}
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/waterfall.gdshader")
	mat.set_shader_parameter("height", S)
	for i in l.n:
		if l.g[i] != "w":
			continue
		var at := face_of(r, i, 0.0)
		_child(Vox.node([[Vector3(-0.68, 0, 0.16), Vector3(0.14, S, 0.24), Color(0.86, 0.95, 1.0)], [Vector3(0.68, 0, 0.16), Vector3(0.14, S, 0.24), Color(0.86, 0.95, 1.0)]], 0.02), at)
		var q := QuadMesh.new()
		q.size = Vector2(1.24, S)
		var w := MeshInstance3D.new()
		w.mesh = q
		w.material_override = mat
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.water[l.num[i]] = _child(w, at + Vector3(0, 0, 0.235)) # the blocks behind it come out up to 0.22
		var ice := Vox.node([[Vector3(0, 0, 0.24), Vector3(1.22, 1.42, 0.24), ICE.darkened(0.12), true], [Vector3(0, 0.36, 0.42), Vector3(0.96, 0.24, 0.36), Color(0.95, 0.99, 1.0)], [Vector3(0, -0.50, 0.40), Vector3(0.80, 0.20, 0.30), Color(0.95, 0.99, 1.0)], [Vector3(0.3, 0.02, 0.36), Vector3(0.26, 0.5, 0.12), Color(0.86, 0.97, 1.0)]], 0.04)
		d.ice[l.num[i]] = _child(ice, at)
		var t := Glyphs.label("", 0.5, Color(0.10, 0.30, 0.55))
		t.outline_modulate = Color.WHITE
		d.tag[l.num[i]] = _child(t, at + Vector3(0.38, -0.05, 0.75))
	_nodes[r] = d
	for x: int in l.hail: # red and white edge above a column with falling ice
		var b := []
		for k in 5:
			b.append([Vector3((k - 2) * 0.28, 0, 0), Vector3(0.27, 0.22, 0.20), Color(0.95, 0.30, 0.28) if k % 2 == 0 else Color.WHITE])
		_child(Vox.node(b, 0.02), Vector3((x - 3) * S, _bottom[r + 1] - 0.12, -BACK * r + 0.34))
		for k in 5:
			var s: float = rounds[r].h * 0.013 + 0.24 + (k % 3) * 0.07
			var c := Vox.node([[Vector3.ZERO, Vector3(s, s * 1.3, s), Color(0.80, 0.94, 1.0)], [Vector3(0.05, 0.05, 0.02), Vector3(s, s, s) * 0.8, Color(0.93, 0.98, 1.0)]], 0.03)
			c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			add_child(c)
			_hail.append([c, r, x, k / 5.0, false])


func _dress_clock(r: int, l: Climb) -> void:
	var d := {"wheels": []}
	for i in l.n:
		if l.g[i] == "r":
			_hook_ring(face_of(r, i, 0.0))
	for w: Array in l.wh:
		var n := Node3D.new()
		var b := []
		var c := Color(0.93, 0.66, 0.24)
		for k in 16: # teeth
			var a := TAU * k / 16.0
			b.append([Vector3(cos(a), sin(a), 0) * 2.08 + Vector3(0, 0, 0.18), Vector3(0.44, 0.44, 0.22), c.darkened(0.10 if k % 2 else 0.24)])
		for k in 24:
			var a := TAU * k / 24.0
			b.append([Vector3(cos(a), sin(a), 0) * 1.66 + Vector3(0, 0, 0.18), Vector3(0.50, 0.50, 0.18), c.darkened(0.05 + (k % 3) * 0.05)])
		for k in 4:
			var v := Vector2.RIGHT.rotated(k * PI / 2)
			b.append([Vector3(v.x, v.y, 0) * 0.8 + Vector3(0, 0, 0.16), Vector3(1.5, 0.30, 0.14) if absf(v.x) > 0.5 else Vector3(0.30, 1.5, 0.14), c.darkened(0.3)])
		b.append([Vector3(0, 0, 0.24), Vector3(0.7, 0.7, 0.26), Color(0.98, 0.80, 0.40)])
		b.append([Vector3(0, 0, 0.36), Vector3(0.34, 0.34, 0.16), Props.CORAL, true])
		n.add_child(Vox.node(b, 0.03))
		for k in 8:
			if w[2] >> k & 1:
				var o: Vector2i = Climb.RING[k]
				n.add_child(_moved(Vox.node([[Vector3(0, 0.0, 0.34), Vector3(0.74, 0.74, 0.20), Props.TEAL.darkened(0.1)], [Vector3(0, 0, 0.46), Vector3(0.50, 0.50, 0.24), Props.TEAL.lightened(0.25)], [Vector3(0, 0, 0.60), Vector3(0.22, 0.22, 0.10), Color(0.85, 1.0, 0.95), true]], 0.03), Vector3(o.x, o.y, 0) * S))
		_child(n, face_of(r, w[1] * W + w[0], 0.02))
		Hum.on(n, "loop_wheel", 0.0, 0.9)
		d.wheels.append(n)
	_nodes[r] = d


func _moved(n: Node3D, at: Vector3) -> Node3D:
	n.position = at
	return n


func _hook_ring(at: Vector3) -> void:
	var b := [[Vector3(0, 0.42, 0.20), Vector3(0.34, 0.24, 0.36), Props.GREY_D]]
	for k in 10:
		var a := TAU * k / 10.0
		b.append([Vector3(cos(a) * 0.36, sin(a) * 0.36 + 0.06, 0.34), Vector3(0.24, 0.24, 0.17), Props.GOLD if k % 2 else Props.GOLD.lightened(0.2)])
	b.append([Vector3(0, -0.50, 0.24), Vector3(0.62, 0.18, 0.30), LOOK[kind][2].darkened(0.12)])
	_child(Vox.node(b, 0.02), at)


func _dress_tree(r: int, l: Climb) -> void:
	var d := {"leaves": []}
	for i in l.n:
		var at := face_of(r, i, 0.0)
		var q := l.num[i] if l.g[i] in "abcABC123" and l.g[i] != "." else -1
		if q >= 6:
			var c: Color = Glyphs.COLORS[SIGNS.tree[q - 6]]
			var b := [[Vector3(0, 0, 0.18), Vector3(0.5, 0.5, 0.20), Color(1.0, 0.94, 0.80)]]
			for k in 6:
				var a := TAU * k / 6.0
				b.append([Vector3(cos(a), sin(a), 0) * 0.44 + Vector3(0, 0, 0.16), Vector3(0.34, 0.34, 0.18), c.lightened(0.05 + (k % 2) * 0.12)])
			var n := Vox.node(b, 0.03)
			_child(n, at)
			_sign(SIGNS.tree[q - 6], 0.40, Vector3(0, 0, 0.31), n)
		elif q >= 0:
			var c: Color = Glyphs.COLORS[SIGNS.tree[q % 3]]
			var leaf := Node3D.new()
			var g := Color(0.42, 0.72, 0.20)
			leaf.add_child(Vox.node([[Vector3(0, 0, 0.36), Vector3(1.10, 0.12, 0.62), g], [Vector3(0, 0.03, 0.62), Vector3(0.70, 0.11, 0.30), g.lightened(0.12)], [Vector3(0, 0.07, 0.34), Vector3(0.12, 0.08, 0.74), c, true], [Vector3(0.0, 0.0, 0.70), Vector3(0.9, 0.10, 0.10), c, true]], 0.02))
			_sign(SIGNS.tree[q % 3], 0.40, Vector3(0, -0.34, 0.28), leaf)
			leaf.add_child(Vox.node([[Vector3(0, -0.34, 0.18), Vector3(0.60, 0.60, 0.16), Color(0.16, 0.13, 0.14)]], 0.02))
			_child(leaf, at + Vector3(0, 0.36, 0))
			d.leaves.append([leaf, i])
	_nodes[r] = d


func _dress_giant(r: int, l: Climb) -> void:
	var d := {"stones": [], "gems": []}
	for i in l.n:
		var at := face_of(r, i, 0.0)
		match l.g[i]:
			"r":
				_hook_ring(at)
			"S", "T":
				var k := 0 if l.g[i] == "S" else 1
				var g := Vox.node([[Vector3(0, 0, 0.30), Vector3(0.46, 0.90, 0.30), Color.WHITE], [Vector3(0, 0, 0.32), Vector3(0.76, 0.46, 0.26), Color.WHITE]], 0.03)
				_child(Vox.node([[Vector3(0, 0, 0.12), Vector3(1.24, 1.24, 0.24), Color(0.25, 0.26, 0.28)]], 0.04), at)
				_child(g, at)
				var holder := _child(Node3D.new(), at)
				_sign(SIGNS.giant[k], 0.34, Vector3(0.46, 0.46, 0.24), holder)
				d.gems.append([g, k, i])
			"s", "t":
				var k := 0 if l.g[i] == "s" else 1
				var c: Color = Glyphs.COLORS[SIGNS.giant[k]]
				_child(Vox.node([[Vector3(0, 0, 0.12), Vector3(1.28, 1.28, 0.24), Color(0.22, 0.23, 0.26)], [Vector3(0, 0, 0.22), Vector3(1.04, 1.04, 0.10), Color(0.30, 0.31, 0.34)]], 0.03), at)
				var n := Node3D.new()
				n.add_child(Vox.node([[Vector3(0, 0, 0), Vector3(1.02, 1.30, 0.50), Color(0.78, 0.76, 0.66)], [Vector3(0, 0.36, 0.22), Vector3(1.10, 0.24, 0.26), Color(0.93, 0.90, 0.78)], [Vector3(0, -0.5, 0.2), Vector3(1.10, 0.2, 0.24), Color(0.93, 0.90, 0.78)], [Vector3(0.5, 0, 0.1), Vector3(0.08, 0.9, 0.4), c, true], [Vector3(-0.5, 0, 0.1), Vector3(0.08, 0.9, 0.4), c, true]], 0.04))
				_sign(SIGNS.giant[k], 0.42, Vector3(0, -0.08, 0.27), n)
				_child(n, at)
				d.stones.append([n, k])
	_nodes[r] = d
	for row: int in l.ray: # the window the sun shines through
		var y := _bottom[r] + (row + 0.5) * S
		var z := -BACK * r
		_child(Vox.node([[Vector3(-5.9, y, z + 0.55), Vector3(0.9, 1.0, 0.9), Color(0.93, 0.88, 0.74)], [Vector3(-5.5, y, z + 0.55), Vector3(0.24, 0.6, 0.6), Color(1.0, 0.92, 0.55), true]], 0.05), Vector3.ZERO)


# --- Showing the state -------------------------------------------------------------------------------------

func _swell(n: Node3D, shown: bool, instant: bool) -> void:
	if n.visible == shown and not instant:
		return
	if instant:
		n.visible = shown
		n.scale = Vector3.ONE
	elif shown:
		n.visible = true
		n.scale = Vector3(1, 1, 0.1)
		n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		var t := n.create_tween()
		t.tween_property(n, "scale", Vector3(1, 1, 0.05), 0.16)
		t.tween_callback(func(): n.visible = false)


## Brings everything that can change on pitch r in line with the state.
func _look(r: int, instant: bool) -> void:
	var l := pitch(r)
	var s: Array = state.s if r == mini(state.round, rounds.size() - 1) else Climb.START
	if r < state.round and not instant:
		return
	var x: int = s[2]
	var d: Dictionary = _nodes[r]
	match kind:
		"cliff":
			for i: int in d.pegs:
				_swell(d.pegs[i], x >> l.num[i] & 1 == 1, instant)
			var q := (x >> 12) - 1
			var rope: Node3D = d.rope
			if q < 0:
				rope.visible = false
			else:
				var at := face_of(r, d.rings[q], 0.0)
				var row := Climb.at(d.rings[q]).y
				if not rope.visible or rope.position != at:
					rope.position = at
					rope.visible = true
					rope.scale = Vector3(1, minf(row, 3) / 3.0 if row < 3 else 1.0, 1)
					if not instant:
						var full := rope.scale
						rope.scale = Vector3(1, 0.05, 1)
						rope.create_tween().tween_property(rope, "scale", full, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		"falls":
			var order := [x >> 1 & 15, x >> 5 & 15, x >> 9 & 15].slice(0, l.k)
			for q: int in d.ice:
				var at: int = order.find(q + 1)
				if (d.ice[q] as Node3D).visible and at < 0 and not instant:
					Fx.splash(level, (d.ice[q] as Node3D).global_position + Vector3(0, -0.4, 0.4))
					Sfx.play("melt", 1.0, 0.0, (d.ice[q] as Node3D).global_position)
				_swell(d.ice[q], at >= 0, instant)
				(d.water[q] as Node3D).visible = at < 0
				var frozen := order.filter(func(v): return v > 0).size()
				(d.tag[q] as Label3D).text = "" if at < 0 else str(at + 1 - (l.k - frozen))
		"clock":
			for j in d.wheels.size():
				var w: Node3D = d.wheels[j]
				var to: float = -PI / 2 * (x >> 2 * j & 3)
				if instant:
					w.rotation.z = to
				elif absf(angle_difference(w.rotation.z, to)) > 0.05:
					w.create_tween().tween_property(w, "rotation:z", w.rotation.z - absf(angle_difference(w.rotation.z, to)), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		"tree":
			for q: Array in d.leaves:
				var open_: bool = l.hold(-1, x, q[1])
				var n: Node3D = q[0]
				var leaf: Node3D = n.get_child(0)
				var to := Vector3(0, 0, 0) if open_ else Vector3(1.35, 0, 0)
				if instant:
					leaf.rotation = to
					leaf.scale = Vector3.ONE * (1.0 if open_ else 0.55)
				elif leaf.rotation.distance_to(to) > 0.05:
					var t := leaf.create_tween().set_parallel()
					t.tween_property(leaf, "rotation", to, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					t.tween_property(leaf, "scale", Vector3.ONE * (1.0 if open_ else 0.55), 0.3)
		"giant":
			var on_ := l.lit(s[0], x)
			for q: Array in d.stones:
				var out: bool = q[1] == on_
				var n: Node3D = q[0]
				var z := -BACK * r + (0.28 if out else -0.16)
				if instant:
					n.position.z = z
				elif absf(n.position.z - z) > 0.02:
					n.create_tween().tween_property(n, "position:z", z, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					if n == d.stones[0][0] or out:
						Sfx.play("stone_out" if out else "stone_in", randf_range(0.95, 1.05), -2.0, n.global_position)
			for q: Array in d.gems:
				var hit: bool = q[1] == on_
				(q[0] as MeshInstance3D).material_override = Vox.glow(Glyphs.COLORS[SIGNS.giant[q[1]]] if hit else Glyphs.COLORS[SIGNS.giant[q[1]]].darkened(0.45), 2.2 if hit else 0.25)
			if r == mini(state.round, rounds.size() - 1):
				_rays(r, l, s)


func _shaft(a: Vector3, b: Vector3, wide: float, c: Color) -> void:
	var d := (b - a).abs()
	var n := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(maxf(d.x, wide), maxf(d.y, wide), wide)
	n.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = c
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = (a + b) * 0.5
	_beam.add_child(n)


## Sunlight along its rows; a raised blade sends it up or down.
func _rays(r: int, l: Climb, s: Array) -> void:
	clear(_beam)
	if solved():
		return
	var z := -BACK * r + 0.62
	var sun := Color(1.0, 0.88, 0.45, 0.30)
	for row: int in l.ray:
		var y := _bottom[r] + (row + 0.5) * S
		var end := 5.6
		if s[2] != 0 and Climb.at(s[0]).y == row:
			var at := face_of(r, s[0], 0.62)
			end = at.x
			var i: int = l.nb[s[0]][1 + s[2]]
			var to := at.y
			while i >= 0:
				to = face_of(r, i).y
				if l.g[i] in "ST":
					break
				i = l.nb[i][1 + s[2]]
			for w: float in [0.42, 0.18]:
				_shaft(Vector3(at.x, at.y + 0.35, z), Vector3(at.x, to, z), w, Color(1.0, 0.90, 0.50, 0.42))
		for w: float in [0.42, 0.18]:
			_shaft(Vector3(-5.6, y + 0.35, z), Vector3(end, y + 0.35, z), w, sun)


func _process(delta: float) -> void:
	_t += delta
	_show_marks()
	if kind == "falls":
		_drop_ice(delta)


func _show_marks() -> void:
	var who := level.active
	var o := []
	if level.players.has(who) and level.players[who].mount == self and not moving(who) and not solved() and not level.done:
		o = options(who)
	var aim := aimed(who) if o.size() > 0 else -1
	for i in _marks.size():
		var m := _marks[i]
		m.visible = i < o.size()
		if m.visible:
			var main: bool = o[i][0] == aim
			m.position = face_of(state.round, o[i][1], 0.85)
			m.scale = Vector3.ONE * ((1.0 + sin(_t * 6.0) * 0.08) if main else 0.55)
			m.rotation.z = _t * 0.8 if main else 0.0


## Chunks of ice tumble down their columns and burst on a raised shield.
func _drop_ice(delta: float) -> void:
	var s: Array = state.s
	for q: Array in _hail:
		var n: Node3D = q[0]
		var r: int = q[1]
		var live: bool = r == state.round and not solved()
		n.visible = live
		if not live:
			continue
		q[3] += delta * 0.62
		var top := _bottom[r + 1] - 0.3
		var low := _bottom[r] + S
		if s[2] & 1 == 1 and s[0] % W == q[2] and s[0] >= W:
			low = maxf(low, spot(r, s[0]).y + 1.75)
		var y: float = top - fmod(q[3], 1.0) * (rounds[r].h - 1) * S * 1.15
		if y < low:
			if not q[4]:
				q[4] = true
				n.visible = false
				Fx.burst(level, to_global(Vector3((q[2] - 3) * S, low, -BACK * r + 0.6)), {"size": 0.13, "amount": 7, "life": 0.5, "speed": 3.4, "spread": 70.0, "gravity": -12.0, "colors": [Color.WHITE, ICE]})
				if randf() < 0.4:
					Sfx.play("ice_hit", randf_range(0.85, 1.2), -7.0 if low < _bottom[r] + S + 0.1 else 0.0, to_global(Vector3((q[2] - 3) * S, low, -BACK * r)))
			n.visible = false
		else:
			q[4] = false
			n.position = Vector3((q[2] - 3) * S + sin(q[3] * 9.0) * 0.15, y, -BACK * r + 0.62)
			n.rotation = Vector3(_t * 3.0 + q[3], q[3] * 5.0, 0)
