class_name TossField
extends GridField
## The ice on which a baby penguin is thrown from friend to friend (TossLogic). Whoever holds it can't walk. A ring on the ice shows
## where a throw would land: somebody has to stand there. Which way it faces is in the state beside the rules (`dir`); the last
## throw as well (`fly`), so every phone lets it fly by itself.

const THROW := 99 ## throws the way one looks
const TURN := 200 ## + direction
const GRAB_TIME := 0.45
const HOME_TIME := 1.1

var grips: Array[Grip] = []
var mound: Mound
var _chick: Chick
var _mum: Chick
var _fish: Array = [] ## [node, its hole, eaten]
var _flights := {} ## what the baby is doing: from, to, high, time, since, path
var _ring := Node3D.new()
var _dots: Array[MeshInstance3D] = []
var _halo: MeshInstance3D
var _no: MeshInstance3D
var _marks: Array = [] ## over each head: [node, the pips, how many are shown]
var _flags: Node3D
var _here: CollisionShape3D ## the baby on its heap: nobody walks through it
var _aimed := 0.0 ## host: so long the one who holds it has looked this way
var _last := [] ## what the test above has seen


func t() -> TossLogic: return logic() as TossLogic
func gw() -> int: return t().w
func gh() -> int: return t().h
func is_open(c: int) -> bool: return t().open_(c)
func most_cells() -> int: return rounds.reduce(func(m, r): return maxi(m, r.many()), 0)
func say_cell(_m: int) -> String: return "another place"
func holds() -> String: return TeamLogic.FOUR[state.s[1]] if state.s[1] >= 0 else ""
func stand_at(c: int) -> Vector3: return global_position + at(c) + Vector3(0, 0.02, 0)
static func yaw_of(d: int) -> float: return atan2(TossLogic.WAYS[d].x, TossLogic.WAYS[d].y)


## The cell on which a throw would land now, -1: it can't.
func ring() -> int: return t().aim(state.s[0], state.s[1], state.get("dir", 0)) if state.s[1] >= 0 else -1


## Who stands there and may still throw, -1: nobody.
func catcher(c: int) -> int:
	for k in 4:
		if live[k] == c and k != state.s[1] and state.s[2 + k] > 0:
			return k
	return -1


## The move that a throw would be now, -1: it isn't possible.
func ready_throw() -> int:
	var c := ring()
	if c < 0:
		return -1
	var j: int = state.s[1] if c == t().cfg.nest else catcher(c)
	if j < 0:
		return -1
	var m := t().throw_(state.s[1], state.get("dir", 0), j)
	return m if not t().step(state.s, m).is_empty() else -1


## Why it isn't, in words.
func refusal() -> String:
	if state.s[1] < 0:
		return "That is not possible right now"
	var c := ring()
	if c < 0:
		return "It can't fly that way"
	if c == t().cfg.nest:
		return "First it wants all the fish" if range(4).all(func(k): return state.s[2 + k] == int(k == state.s[1])) else "First everybody has to throw it"
	if not is_open(c):
		return "It would fall into the water"
	return "Whoever stands there has thrown already" if live.has(c) else "Somebody has to stand in the ring to catch it"


func can(who: String, m: int) -> bool:
	if not active():
		return false
	if m == THROW or m >= TURN:
		return holds() == who
	return m >= 0 and m < t().moves() and t().who(m) == who


func part_for(m: int) -> Part:
	return null if m < 0 or m >= t().moves() else mound if m < 4 else grips[(m - 4) if m < 8 else (m - 8) / 16]


func press(who: String, m: int) -> void:
	if m >= TURN:
		if holds() == who and busy <= 0.0:
			level.set_state(id, {"dir": m - TURN})
		return
	if busy > 0.0 or not active():
		return
	if m == THROW:
		m = ready_throw()
	var n := t().step(state.s, m) if m >= 0 else []
	if n.is_empty():
		level.event.rpc("refuse", id, who)
		return
	level.moved(who)
	var path := t().flight(state.s[0], state.s[1], (m - 8) / 4 % 4) if m >= 8 else []
	busy = GRAB_TIME if m < 4 else HOME_TIME if m < 8 else fly_time(path.size()) + 0.35
	var p := {"s": n, "fly": [state.get("fly", [0])[0] + 1, m, state.s[0]] + path}
	if m < 4: # it looks at the ice, not away from it
		p.dir = _good_look(n)
	if t().won(n):
		busy += 2.2
		p.won = int(state.round) + 1
	level.set_state(id, p)


## Some way in which it could land somewhere.
func _good_look(s: Array) -> int:
	for d in 4:
		if is_open(t().aim(s[0], s[1], d)):
			return d
	return 0


static func fly_time(n: int) -> float: return 0.42 + 0.13 * n


func host_tick(delta: float) -> void:
	super(delta)
	var now := [state.s, state.get("dir", 0)]
	_aimed = _aimed + delta if now == _last else 0.0
	_last = now


# --- What everybody has to do, for the AIs and the test bots -------------------------------------------

## The next thing for `who` on this way home: ["grab"], ["down"], ["turn", direction], ["throw"], ["stand", cell], ["aside"] or
## ["wait"].
func job(who: String, plan: Array) -> Array:
	var k := TeamLogic.FOUR.find(who)
	if plan.is_empty() or plan[0] < 0:
		return ["wait"]
	var by := TeamLogic.FOUR.find(t().who(plan[0]))
	if plan[0] < 8:
		return (["grab"] if plan[0] < 4 else ["down"]) if by == k else ["wait"]
	var d: int = (plan[0] - 8) / 4 % 4
	var c := t().aim(state.s[0], by, d)
	var j: int = (plan[0] - 8) % 4
	if by == k:
		if state.get("dir", 0) != d:
			return ["turn", d]
		return ["throw"] if ready_throw() == plan[0] else ["wait"]
	if j == k and j != by:
		return ["stand", c]
	return ["aside"] if live[k] == c else ["wait"]


## Somebody holds it and has looked another way for a while: which AI stands in their ring? One with whom it could still come home,
## if there is one. "" when nobody has to.
func stand_in(bots: Array, plan: Array) -> String:
	var c := ring()
	if _aimed < 1.3 or c < 0 or not is_open(c) or catcher(c) >= 0 or plan.is_empty() or plan[0] < 8 or (plan[0] - 8) / 4 % 4 == state.get("dir", 0):
		return ""
	var best := ""
	for w: String in bots:
		var j := TeamLogic.FOUR.find(w)
		if state.s[2 + j] <= 0 or j == state.s[1]:
			continue
		var n := t().step(state.s, t().throw_(state.s[1], state.get("dir", 0), j))
		if n.is_empty():
			continue
		best = w
		if t()._home(n, {}, []) != [-1]:
			break
	return best


# --- How it looks -------------------------------------------------------------------------------------

func _scenery() -> void:
	mound = Mound.new()
	mound.machine = self
	mound.set_meta("optional", true)
	level.add_part(mound, id + "_baby", Vector3(0, -60, 0), {}, self)
	for who: String in TeamLogic.FOUR:
		var g := Grip.new()
		g.machine = self
		g.holder = who
		g.set_meta("optional", true)
		level.add_part(g, "%s_%s" % [id, who], Vector3(0, -60, 0), {}, self)
		grips.append(g)
		var n := Node3D.new()
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(n)
		var word := Node3D.new()
		n.add_child(word)
		Glyphs.row(word, [[str(TossLogic.FAR[TeamLogic.FOUR.find(who)])]], 0.60, Props.who_color(who).lightened(0.3))
		var pips := []
		for i in 2: # so often they may still throw
			var p := Vox.node([[Vector3.ZERO, Vector3(0.15, 0.15, 0.15), Color(1.0, 0.97, 0.88), true]], 0.0)
			p.position = Vector3(0, 0.44, 0)
			n.add_child(p)
			pips.append(p)
		n.visible = false
		_marks.append([n, pips])
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ring.set_meta("optional", true)
	add_child(_ring)
	var b := []
	for i in 16:
		var a := TAU * i / 16.0
		b.append([Vector3(cos(a), 0, sin(a)) * 0.78, Vector3(0.24, 0.07, 0.24), Color.WHITE])
	_halo = Vox.node(b, 0.0)
	_ring.add_child(_halo)
	_no = Vox.node([[Vector3.ZERO, Vector3(1.5, 0.08, 0.26), Color.WHITE], [Vector3.ZERO, Vector3(0.26, 0.08, 1.5), Color.WHITE]], 0.0)
	_no.rotation.y = PI * 0.25
	_ring.add_child(_no)
	for i in 9:
		var q := Vox.node([[Vector3.ZERO, Vector3(0.13, 0.13, 0.13), Color.WHITE]], 0.0)
		q.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		q.set_meta("optional", true)
		add_child(q)
		_dots.append(q)


static func pillar_boxes(seed_: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var b := []
	var c := Color(0.52, 0.80, 0.98)
	b.append([Vector3(0, 0.92, 0), Vector3(0.92, 1.84, 0.92), c, false, "ice"])
	b.append([Vector3(0.04, 2.02, -0.03), Vector3(0.62, 0.50, 0.62), c.lightened(0.18), false, "ice"])
	b.append([Vector3(0.02, 2.40, 0.0), Vector3(0.34, 0.36, 0.34), c.lightened(0.35), false, "ice"])
	for i in 5:
		var a := TAU * i / 5.0 + r.randf() * 0.6
		var h := r.randf_range(0.5, 1.35)
		b.append([Vector3(cos(a) * 0.50, h * 0.5, sin(a) * 0.50), Vector3(0.44, h, 0.44), c.lightened(r.randf() * 0.25), false, "ice"])
	b.append([Vector3(0, 0.08, 0), Vector3(1.56, 0.18, 1.56), Color(0.94, 0.97, 1.0), false, "snow"])
	return b


static func fish_boxes() -> Array:
	var c := Color(1.0, 0.56, 0.20)
	return [[Vector3(0, 0, 0), Vector3(0.20, 0.30, 0.46), c], [Vector3(0, 0, 0.27), Vector3(0.16, 0.22, 0.14), c.lightened(0.18)], [Vector3(0, 0, -0.32), Vector3(0.08, 0.34, 0.20), c.darkened(0.12)], [Vector3(0, 0.19, -0.02), Vector3(0.06, 0.12, 0.22), c.darkened(0.12)], [Vector3(0.105, 0.05, 0.24), Vector3(0.02, 0.08, 0.08), Pal.INK], [Vector3(-0.105, 0.05, 0.24), Vector3(0.02, 0.08, 0.08), Pal.INK]]


static func hole_boxes(p: Vector3, seed_: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var b := [[p + Vector3(0, 0.00, 0), Vector3(CELL - 0.02, 0.06, CELL - 0.02), Color(0.72, 0.88, 0.98), false, "frost"], [p + Vector3(0, 0.015, 0), Vector3(CELL - 0.36, 0.06, CELL - 0.36), Color(0.05, 0.22, 0.44), false, "plain"], [p + Vector3(0.10, 0.02, -0.06), Vector3(CELL - 0.80, 0.06, CELL - 0.90), Color(0.03, 0.15, 0.34), false, "plain"]]
	for i in 8: # its edge is broken
		var a := TAU * i / 8.0 + r.randf() * 0.4
		b.append([p + Vector3(cos(a), 0, sin(a)) * 0.80 + Vector3(0, 0.05, 0), Vector3(r.randf_range(0.26, 0.46), 0.12, r.randf_range(0.26, 0.46)), Color(0.90, 0.96, 1.0), false, "snow"])
	return b


static func nest_boxes() -> Array:
	var b := [[Vector3(0, 0.04, 0), Vector3(1.6, 0.12, 1.6), Color(0.94, 0.97, 1.0), false, "snow"]]
	for i in 12:
		var a := TAU * i / 12.0
		b.append([Vector3(cos(a), 0, sin(a)) * 0.74 + Vector3(0, 0.14, 0), Vector3(0.34, 0.24, 0.34), [Color(0.52, 0.54, 0.66), Color(0.62, 0.62, 0.74), Color(0.46, 0.46, 0.60)][i % 3], false, "stone"])
	return b


func _dress(instant: bool) -> void:
	_fish.clear()
	_flights = {}
	var g: Dictionary = t().cfg
	var b := [[Vector3(0, -0.01, 0), Vector3(gw() * CELL + 0.36, 0.06, gh() * CELL + 0.36), Color(0.80, 0.90, 0.98), false, "snow"]]
	for c in t().many():
		if c in g.hole:
			b.append_array(hole_boxes(at(c), c * 7 + 3))
		else:
			b.append([at(c) + Vector3(0, 0.02, 0), Vector3(CELL - 0.06, 0.07, CELL - 0.06), Color(0.66, 0.86, 0.98).lightened(0.10 * ((c % gw() + c / gw()) % 2)), false, "ice"])
	_base.add_child(Vox.node(b, 0.03))
	for i in g.hole.size():
		block(g.hole[i], 1.62, 2.2, true)
	for i in g.pillar.size():
		var n := Vox.node(pillar_boxes(g.pillar[i] + 9), 0.06)
		n.position = at(g.pillar[i])
		n.rotation.y = g.pillar[i] * 1.7
		rise(n, instant, 0.05 * i)
		block(g.pillar[i], 1.40, 1.25)
		block(g.pillar[i], 0.94, 2.25)
	var nest := Vox.node(nest_boxes(), 0.04)
	nest.position = at(g.nest)
	rise(nest, instant, 0.2)
	block(g.nest, 1.55, 1.6)
	_mum = Chick.mother()
	_mum.level = level
	_mum.turn = 0.0
	var on := Node3D.new()
	on.position = at(g.nest) + Vector3(0, 0.10, 0)
	on.add_child(_mum)
	rise(on, instant, 0.3)
	var heart := Node3D.new()
	heart.position = Vector3(0, 2.0, 0)
	on.add_child(heart)
	Glyphs.row(heart, ["heart"], 0.55)
	var heap := Vox.node([[Vector3(0, 0.05, 0), Vector3(1.30, 0.12, 1.30), Color(0.95, 0.98, 1.0), false, "snow"], [Vector3(0.02, 0.13, -0.02), Vector3(0.90, 0.12, 0.90), Color(0.98, 0.99, 1.0), false, "snow"]], 0.04)
	heap.position = at(g.first)
	rise(heap, instant)
	mound.position = at(g.first)
	for c: int in g.fish:
		var n := Vox.node(fish_boxes(), 0.02)
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_base.add_child(n)
		_fish.append([n, c, false])
	_here = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.62, 1.0, 0.62)
	_here.shape = box
	_here.position = at(g.first) + Vector3(0, 0.5, 0)
	_here.disabled = true
	_body.add_child(_here)
	_chick = Chick.baby()
	_chick.level = level
	_base.add_child(_chick)
	_chick.position = _rest()
	if _flags:
		_flags.queue_free()
		_flags = null
	if g.wind != Vector2i.ZERO:
		_flags = _make_flags(Vector3(g.wind.x, 0, g.wind.y))


func _rest() -> Vector3: return at(t().cfg.first) + Vector3(0, 0.18, 0)


## Two flags behind the ice and snow that is blown over it: everybody has to see where the wind goes.
func _make_flags(way: Vector3) -> Node3D:
	var n := Node3D.new()
	n.set_meta("optional", true)
	add_child(n)
	for side: float in [-1.0, 1.0]:
		var p := Vector3(side * (gw() * CELL * 0.5 + 0.9), 0, -gh() * CELL * 0.5 - 0.6)
		var red := Color(0.95, 0.28, 0.26)
		var b := [[p + Vector3(0, 1.3, 0), Vector3(0.14, 2.6, 0.14), Props.WOOD_D], [p + Vector3(0, 2.66, 0), Vector3(0.24, 0.16, 0.24), Props.GOLD]]
		for i in 4:
			b.append([p + way * (0.24 + i * 0.32) + Vector3(0, 2.24 - 0.03 * i, 0), Vector3(0.34 if way.x else 0.08, 0.62 - i * 0.12, 0.34 if way.z else 0.08), red.lightened(0.10 * (i % 2))])
		n.add_child(Vox.node(b, 0.02))
		var pole := StaticBody3D.new()
		pole.collision_layer = Level.THIN
		var c := CollisionShape3D.new()
		var s_ := BoxShape3D.new()
		s_.size = Vector3(0.22, 2.7, 0.22)
		c.shape = s_
		c.position = p + Vector3(0, 1.35, 0)
		pole.add_child(c)
		n.add_child(pole)
	for i in 3: # large arrows on the snow in front of the ice
		var a := Glyphs.arrow(way, Color(0.55, 0.80, 1.0), 0.9)
		a.position = Vector3((i - 1) * 2.2, 0.10, gh() * CELL * 0.5 + 0.95)
		n.add_child(a)
	var s := Fx.emitter({"amount": 50, "life": 1.5, "size": 0.10, "box": Vector3(gw() * CELL * 0.6, 1.4, gh() * CELL * 0.6), "dir": way, "spread": 6.0, "speed": 8.0, "gravity": -0.6, "once": false, "colors": [Color(0.95, 0.98, 1.0), Color(0.80, 0.90, 1.0)]})
	s.position = Vector3(0, 1.7, 0) - way * 3.0
	n.add_child(s)
	return n


func _show(old: Array, instant: bool) -> void:
	for k in 4:
		grips[k].cell = state.s[0] if state.s[1] == k else grips[k].cell
		if state.s[1] == k and grips[k].level.players.has(TeamLogic.FOUR[k]) and level.players[TeamLogic.FOUR[k]].seat != grips[k]:
			grips[k]._yaw = yaw_of(state.get("dir", 0)) if instant else level.players[TeamLogic.FOUR[k]].facing
		grips[k].seat_for(TeamLogic.FOUR[k], state.s[1] == k, instant)
	if instant:
		_flights = {}
		for i in _fish.size():
			_fish[i][2] = bool(int(state.s[6]) >> i & 1)
		return
	if old == state.s:
		return
	var f: Array = state.get("fly", [])
	if f.size() < 3:
		return
	var m: int = f[1]
	var from := _chick.position
	if m < 4:
		_flights = {"kind": "grab", "from": from, "since": 0.0, "time": 0.35, "high": 0.6}
		_chick.peep(1.1)
		Sfx.play("grab", 1.1, 0.0, _chick.global_position)
	elif m < 8:
		_flights = {"kind": "back", "from": from, "since": 0.0, "time": HOME_TIME, "high": 0.4}
		for q: Array in _fish:
			q[2] = false
		_chick.peep(0.8)
		Sfx.play("wrong", 1.2, -8.0, _chick.global_position)
	else:
		var path := f.slice(3)
		_flights = {"kind": "fly", "from": from, "since": 0.0, "time": fly_time(path.size()), "high": 1.1 + 0.34 * path.size(), "path": path, "start": f[2], "who": (m - 8) / 16}
		_chick.peep()
		var p: Player = level.players[TeamLogic.FOUR[(m - 8) / 16]]
		p.avatar.kick(4.2)
		Sfx.play("whoosh", 1.15, 0.0, _chick.global_position)
		Sfx.speak("jump_", p.who, 1.0, 0.0, p.global_position)
	if state.get("won", 0) > state.round:
		get_tree().create_timer(fly_time(maxi(f.size() - 3, 1)), false).timeout.connect(_welcome)


## Home!
func _welcome() -> void:
	if not is_inside_tree() or _mum == null or not is_instance_valid(_mum):
		return
	_mum.cheer()
	_mum.peep()
	_chick.cheer()
	Sfx.play("pal_happy", 1.25, 0.0, _mum.global_position)
	Fx.hearts(level, _mum.global_position + Vector3(0, 1.6, 0), Props.CORAL, 4)
	for p: Player in level.players.values():
		if p.local and not p.seated():
			p.do_emote("cheer", 1.8)


## In the hands of whoever holds it.
func _hands() -> Vector3:
	var p: Player = level.players.get(holds())
	if p == null:
		return _chick.position
	return p.avatar.hand_point() + Vector3(0, 0.05, 0) - global_position


func _physics_process(delta: float) -> void:
	super(delta)
	if _here and is_instance_valid(_here):
		var there: bool = active() and state.s[1] < 0 and not t().won(state.s) and _flights.is_empty()
		if there and _here.disabled: # as soon as nobody stands there
			there = level.players.values().all(func(p): return Vector2(p.global_position.x - _here.global_position.x, p.global_position.z - _here.global_position.z).length() > 0.75)
		if _here.disabled == there:
			_here.disabled = not there


func _process(delta: float) -> void:
	if _chick == null or level.stage != get_meta("stage", -1):
		return
	var on := active() and not solved()
	# the baby
	var rest := at(t().cfg.nest) + Vector3(0, 0.16, 0.62) if t().won(state.s) else (_rest() if state.s[1] < 0 else _hands())
	_chick.mood = "held" if state.s[1] >= 0 else "wait"
	_chick.turn = yaw_of(state.get("dir", 0)) if state.s[1] >= 0 else 0.0
	if _flights.is_empty():
		_chick.position = rest
	else:
		_flights.since += delta
		var u := clampf(_flights.since / _flights.time, 0.0, 1.0)
		var to := rest
		_chick.position = (_flights.from as Vector3).lerp(to, u) + Vector3(0, 4.0 * float(_flights.high) * u * (1.0 - u), 0)
		if _flights.kind == "fly":
			_chick.mood = "fly"
			var way: Array = _flights.path
			_chick.position = _on_path(u, to)
			for q: Array in _fish: # snap!
				if not q[2] and q[1] in way and u >= (way.find(q[1]) + 0.7) / way.size():
					q[2] = true
					Sfx.play("gulp", 1.5, 0.0, _chick.global_position)
					Fx.sparkle(level, _chick.global_position, Color(1.0, 0.70, 0.30), 14)
					Fx.splash(level, global_position + at(q[1]) + Vector3(0, 0.1, 0))
		elif _flights.kind == "back":
			_chick.mood = "walk"
			_chick.position.y = maxf(0.18, float(_flights.from.y) - 4.0 * u) # down first, and then it waddles
		if u >= 1.0:
			if _flights.kind == "fly":
				Sfx.play("catch", 1.1, 0.0, _chick.global_position)
				_chick.peep(1.15)
				if holds() != "":
					level.players[holds()].avatar.kick(-3.0)
			_flights = {}
	_chick.rotation.y = 0.0
	# the fish leap out of their holes
	for i in _fish.size():
		var q: Array = _fish[i]
		var n: Node3D = q[0]
		var k := fmod(level.clock * 0.62 + i * 0.37, 1.0)
		var up := sin(minf(k / 0.62, 1.0) * PI)
		n.visible = not q[2] and k < 0.62
		n.position = at(q[1]) + Vector3(0, -0.15 + 1.35 * up, 0)
		n.rotation = Vector3(-1.3 + 2.6 * k / 0.62, 0.7, 0)
		if n.visible and k < delta * 0.62 + 0.001:
			Sfx.play("splash_small", 1.2, -16.0, global_position + at(q[1]))
	_show_aim(on)
	for k in 4:
		var p: Player = level.players.get(TeamLogic.FOUR[k])
		var left: int = state.s[2 + k]
		_marks[k][0].visible = p != null and on and left > 0
		if p == null:
			continue
		p.crown = 0.72 if _marks[k][0].visible else 0.0
		_marks[k][0].global_position = p.get_global_transform_interpolated().origin + Vector3(0, 2.05, 0)
		for i in 2:
			_marks[k][1][i].visible = t().times > 1 and i < left
			_marks[k][1][i].position.x = (i - (left - 1) * 0.5) * 0.24


## On its way through the air: straight ahead, and then the wind takes it.
func _on_path(u: float, to: Vector3) -> Vector3:
	var d: Vector2i = TossLogic.WAYS[(int(state.fly[1]) - 8) / 4 % 4]
	var end := at(_flights.start) + Vector3(d.x, 0, d.y) * CELL * int(TossLogic.FAR[_flights.who])
	var flat := (_flights.from as Vector3).lerp(Vector3(end.x, to.y, end.z), u).lerp(to, smoothstep(0.35, 1.0, u))
	return flat + Vector3(0, 4.0 * float(_flights.high) * u * (1.0 - u), 0)


func _show_aim(on: bool) -> void:
	var c := ring()
	var aiming: bool = on and state.s[1] >= 0 and _flights.is_empty()
	_ring.visible = aiming and c >= 0
	for q in _dots:
		q.visible = aiming
	if not aiming:
		return
	var k: int = state.s[1]
	var d: Vector2i = TossLogic.WAYS[state.get("dir", 0)]
	var from := at(state.s[0])
	var end := at(c) if c >= 0 else from + Vector3(d.x, 0, d.y) * CELL * int(TossLogic.FAR[k])
	var good := ready_throw() >= 0
	var wet: bool = c < 0 or not is_open(c) and c != t().cfg.nest
	var waits := not wet and not good and refusal().begins_with("Somebody")
	var col := Color(1.0, 0.24, 0.20) if not good and not waits else (Color(0.42, 1.0, 0.46) if good else Props.GOLD)
	_ring.position = end + Vector3(0, 0.12, 0)
	_ring.rotation.y = level.clock * 0.7
	_ring.scale = Vector3.ONE * (1.0 + 0.07 * sin(level.clock * 6.0))
	_halo.material_override = Vox.glow(col, 1.7)
	_no.visible = not good and not waits
	_no.material_override = Vox.glow(col, 1.7)
	var high := 1.1 + 0.34 * int(TossLogic.FAR[k])
	for i in _dots.size():
		var u := fmod((i + 1.0) / (_dots.size() + 1.0) + level.clock * 0.10, 1.0)
		var bent := (from + Vector3(d.x, 0, d.y) * CELL * int(TossLogic.FAR[k])).lerp(end, smoothstep(0.35, 1.0, u))
		_dots[i].position = from.lerp(bent, u) + Vector3(0, 0.95 * (1.0 - u) + 4.0 * high * u * (1.0 - u) + 0.1, 0)
		_dots[i].material_override = Vox.glow(col, 1.5)
		_dots[i].scale = Vector3.ONE * (0.6 + 0.5 * sin(u * PI))
