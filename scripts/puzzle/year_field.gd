class_name YearField
extends Machine
## The lake of Season Shore (YearLogic): six islands, bells, and paths over the water that are there in one season only. Its place in
## the world is the left edge of the water, at the height of the ground. Everybody walks by themselves; the host sees who gets to
## which island. A new season runs over the lake like a wave from the bell that was rung, and every path changes when the wave gets
## there. Whoever is still on it falls in and swims back to the shore.

const WIDE := 20.0 ## how far the lake goes to the right...
const FRONT := 5.0 ## ...to in front...
const BACK := -8.0 ## ...and to behind
const HALF := 2.0 ## half an island
const LONG := 2.0 ## a path
const WATER_Y := -0.5
const WAVE := 15.0 ## metres that a new season runs in a second
const STAY := 0.12
const HOLD := 0.7 ## so long all four have to be at their flags
const CORNERS := [Vector3(-1, 0, 1), Vector3(1, 0, 1), Vector3(-1, 0, -1), Vector3(1, 0, -1)] ## whose is which

var spots: Array = [] ## place -> for each of the four, where they stand there
var bells: Array[SeasonBell] = [] ## one for every place, some are not there in this round
var buoys: Array[Lifebuoy] = []
var _base: Node3D
var _gates: Array = [] ## for each of GATES: its body, its shapes, whose way it lets through although it is shut
var _paths: Array = [] ## for each path of this round: tile, cover, how much of it is there, cracks
var _path_at := {} ## gate -> path
var _over := [-1, -1, -1, -1] ## on which gate each of the four was last
var _stay := [0.0, 0.0, 0.0, 0.0]
var _right := 0.0
var _was := 0 ## the season before this one
var _rung_at := -99.0
var _from := Vector3.ZERO ## the bell that was rung last, seen from here
var _seen := [0, 0] ## the last bell and the last swim this phone knows of
var _marks: Array = []
var _flags: Array = []
var _bean: Node3D
var _bean_sign: Node3D
var _bean_step := -1


func y() -> YearLogic: return logic() as YearLogic
func active() -> bool: return not solved() and state.get("won", 0) <= state.round
func move_time() -> float: return 0.3
func refusal() -> String: return "That is not possible right now"
func say_cell(_m: int) -> String: return "another island"
func at_place(who: String) -> int: return state.s[TeamLogic.FOUR.find(who)]


# --- Where is what ------------------------------------------------------------------------------------

static func isle(i: int) -> Vector3: return Vector3(4 + 6 * ((i - 1) % 3), 0, -5 + 6 * ((i - 1) / 3))


## Both ends of a gate, seen from here.
static func ends(g: int) -> Array:
	var q: Array = YearLogic.GATES[g]
	var way: Vector3 = {"l": Vector3.LEFT, "r": Vector3.RIGHT, "f": Vector3.BACK}[q[2]]
	var a: Vector3 = isle(q[0] if q[0] > 0 else q[1]) + way * HALF
	return [a, a + way * LONG] if q[0] > 0 else [a + way * LONG, a]


## How far along a gate this is, in metres from its first end; -9: nowhere near it.
static func along(g: int, d: Vector3) -> float:
	var e := ends(g)
	var way: Vector3 = (e[1] - e[0]).normalized()
	var r: Vector3 = d - e[0]
	var t := r.dot(way)
	return t if absf(r.dot(way.cross(Vector3.UP))) < 1.15 and t > -1.0 and t < LONG + 1.0 and absf(d.y) < 2.5 else -9.0


## On which island is this? 0: on the shore, -1: on none, over the water.
func place_of(p: Vector3) -> int:
	var d := p - global_position
	if absf(d.y) > 2.5:
		return -1
	if d.x < 0.25 or d.x > WIDE - 0.25 or d.z > FRONT - 0.25:
		return 0
	for i in range(1, YearLogic.NODES):
		var q := isle(i)
		if maxf(absf(d.x - q.x), absf(d.z - q.z)) < HALF + 0.25:
			return i
	return -1


## Where one of the four stands on an island: each has a corner of their own.
static func corner(i: int, k: int) -> Vector3:
	return isle(i) + CORNERS[k] * 1.2 if i > 0 else [Vector3(-1.4, 0, 6.3), Vector3(-3.8, 0, 6.1), Vector3(-1.3, 0, 3.5), Vector3(-4.0, 0, 3.0)][k]


func home(who: String) -> Vector3: return global_position + corner(at_place(who), TeamLogic.FOUR.find(who)) + Vector3(0, 0.05, 0)


## May this one ring now, and would it change anything?
func can_ring(k: int) -> bool:
	return active() and busy <= 0.0 and (state.s[4] != k or state.s[6] != 0)


func part_for(m: int) -> Part:
	if m < 0 or m >= y().moves():
		return null
	if m < 4:
		return bells[state.s[m]]
	return buoys[state.s[m - 4] - 1] if m < 8 and state.s[m - 4] > 0 else spots[(m - 8) % YearLogic.NODES][(m - 8) / YearLogic.NODES] if m >= 8 else null


# --- Which path is there ------------------------------------------------------------------------------

func finished() -> bool: return not active()


## The season at this place, seen from here: the wave may still be on its way.
func season_at(d: Vector3) -> int:
	return state.s[4] if (level.clock - _rung_at) * WAVE > Vector2(d.x - _from.x, d.z - _from.z).length() else _was


## Can one walk over gate g now? When all is solved, over every path.
func there(g: int) -> bool:
	if not _path_at.has(g):
		return false
	var i: int = _path_at[g]
	if finished():
		return true
	var own: int = y().cfg.path[i][1]
	var e := ends(g)
	return (y().grown(state.s) if own == YearLogic.ALWAYS else season_at((e[0] + e[1]) * 0.5) == own) and not y().used(state.s, i)


func cracked(g: int) -> bool: return _path_at.get(g, -1) in y().cfg.thin


## Is anybody on their way over the water?
func on_the_way() -> bool:
	return level.players.values().any(func(p): return place_of(p.global_position) < 0)


## From here to a place, as corners in the world: round the lake, over the path that leads there, and through the middle of islands.
## end: where exactly, seen from here.
func way(from: Vector3, to: int, k: int, end := Vector3.INF) -> Array:
	var d := from - global_position
	var here := place_of(from)
	if end == Vector3.INF:
		end = corner(to, k)
	if here == to and to > 0 or here < 0:
		return [global_position + end]
	var out := []
	var i := y().path_between(here, to)
	if i >= 0:
		var g: int = y().cfg.path[i][0]
		var e := ends(g)
		if YearLogic.GATES[g][0] != here:
			e = [e[1], e[0]]
		var step: Vector3 = (e[1] - e[0]).normalized()
		if here == 0:
			out.append_array(round_lake(d, e[0] - step * 1.2))
		else:
			out.append(e[0] - step * 1.2)
		out.append(e[0] + step * 0.2)
		out.append(e[1] + step * 0.9)
		if to == 0:
			out.append_array(round_lake(e[1] + step * 0.9, end))
	elif to == 0:
		out.append_array(round_lake(d, end))
	if to > 0 or here == 0:
		out.append(end)
	return out.map(func(q: Vector3): return global_position + q)


## When all is solved, from here to the right shore, as corners in the world.
func way_out(from: Vector3, k: int) -> Array:
	var goal := Vector3(WIDE + 2.4, 0, 2.6 + 0.9 * k)
	var here := place_of(from)
	if here <= 0:
		return round_lake(from - global_position, goal).map(func(q): return global_position + q)
	var next := {0: 0} # the shortest way over the islands
	var queue := [0]
	while not queue.is_empty():
		var a: int = queue.pop_front()
		for q: Array in y().cfg.path:
			var g: Array = YearLogic.GATES[q[0]]
			if a in g.slice(0, 2):
				var b: int = g[1] if g[0] == a else g[0]
				if not next.has(b):
					next[b] = a
					queue.append(b)
	return way(from, next.get(here, 0), k, goal if next.get(here, 0) == 0 else isle(next[here]))


## Along the shore, which goes round three sides.
static func round_lake(a: Vector3, b: Vector3) -> Array:
	const L := -1.3
	const F := 6.5
	var u := func(q: Vector3) -> float:
		if q.z > FRONT and q.x > -0.3 and q.x < WIDE + 0.3:
			return clampf(q.x - L, 0.0, WIDE - 2.0 * L)
		return -maxf(F - q.z, 0.0) if q.x < WIDE * 0.5 else WIDE - 2.0 * L + maxf(F - q.z, 0.0)
	var from: float = u.call(a)
	var to: float = u.call(b)
	var out := []
	for c: float in ([0.0, WIDE - 2.0 * L] if from < to else [WIDE - 2.0 * L, 0.0]):
		if c > minf(from, to) + 0.3 and c < maxf(from, to) - 0.3:
			out.append(Vector3(L + c, 0, F))
	out.append(b)
	return out


# --- What the host decides ----------------------------------------------------------------------------

func press(who: String, m: int) -> void:
	if m >= 8 or busy > 0.0 or not active():
		return
	if m < 0:
		super(who, m)
		return
	var n := y().step(state.s, m)
	if n.is_empty():
		level.event.rpc("refuse", id, who)
		return
	level.moved(who)
	busy = move_time()
	var p := {"s": n}
	if m < 4:
		p.rung = [state.get("rung", [0])[0] + 1, m, state.s[m]]
	else:
		p.swam = [state.get("swam", [0])[0] + 1, m - 4]
		_stay[m - 4] = -0.8 # until their phone has put them there
	level.set_state(id, p)


func host_tick(delta: float) -> void:
	super(delta)
	if finished() or level.clock - get_meta("begun", -9.0) < 0.8: # the lake has just washed them ashore
		_right = 0.0
		return
	var s: Array = state.s.duplicate()
	for k in 4:
		var here := place_of(level.players[TeamLogic.FOUR[k]].global_position)
		if here < 0 or here == s[k]:
			_stay[k] = minf(_stay[k], 0.0) if here < 0 or _stay[k] < 0.0 and here != 0 else 0.0
			continue
		_stay[k] += delta
		if _stay[k] < STAY:
			continue
		_stay[k] = 0.0
		var i: int = _path_at.get(_over[k], -1)
		if i in y().cfg.thin and [mini(here, s[k]), maxi(here, s[k])] == YearLogic.GATES[_over[k]].slice(0, 2):
			s[6] |= y()._bit[i]
		s[k] = here
		_over[k] = -1
		level.moved(TeamLogic.FOUR[k])
	if s != state.s:
		level.set_state(id, {"s": s})
	_right = _right + delta if y().won(s) else 0.0
	if _right > HOLD:
		_right = 0.0
		busy = 2.8
		level.set_state(id, {"won": int(state.round) + 1})


# --- On every phone: what is solid --------------------------------------------------------------------

func _wall(from: Vector3, to: Vector3) -> void:
	level.barrier(global_position.x + from.x, global_position.z + from.z, global_position.x + to.x, global_position.z + to.z)


func _ready() -> void:
	_base = Node3D.new()
	add_child(_base)
	for i in YearLogic.NODES:
		var row := []
		for k in 4:
			var q := Spot.new()
			q.machine = self
			q.set_meta("optional", true)
			row.append(level.add_part(q, "%s_%d_%s" % [id, i, TeamLogic.FOUR[k]], corner(i, k), {}, self))
		spots.append(row)
		var b := SeasonBell.new()
		b.machine = self
		b.place = i
		bells.append(level.add_part(b, "%s_bell%d" % [id, i], isle(i) + Vector3(-2.5, 0, -2.5) if i > 0 else Vector3(-2.6, 0, 4.6), {}, self))
		if i > 0:
			var f := Lifebuoy.new()
			f.machine = self
			f.place = i
			buoys.append(level.add_part(f, "%s_buoy%d" % [id, i], isle(i) + Vector3(2.5, 0, 2.5), {}, self))
	_shores()
	for k in 4:
		var n := Node3D.new()
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		n.visible = false
		add_child(n)
		Glyphs.row(n, ["season_" + TeamLogic.FOUR[k]], 0.62)
		_marks.append(n)


## Nobody gets into the water by themselves: all shores are shut, but for the gates.
func _shores() -> void:
	var holes := {} # "x" or "z", where that edge is -> the middles of its gates
	for g in YearLogic.GATES.size():
		var e := ends(g)
		var across := absf(e[1].x - e[0].x) > 0.1
		for q: Vector3 in e:
			holes.get_or_add([across, q.x if across else q.z], []).append(q.z if across else q.x)
		var side := Vector3(0, 0, 1.0) if across else Vector3(1.0, 0, 0)
		var lo: Vector3 = e[0].min(e[1])
		var hi: Vector3 = e[0].max(e[1])
		_wall(lo + side, hi + side * 1.2)
		_wall(lo - side * 1.2, hi - side)
		var floor_ := StaticBody3D.new() # there is always something to stand on, but nobody gets there while it is shut
		var c := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(LONG, 0.3, 2.0) if across else Vector3(2.0, 0.3, LONG)
		c.shape = box
		c.position = (e[0] + e[1]) * 0.5 - Vector3(0, 0.15, 0)
		floor_.collision_layer = Level.THIN
		floor_.add_child(c)
		add_child(floor_)
		var body_ := StaticBody3D.new()
		body_.collision_layer = Level.UNSEEN
		var shapes := []
		for q: Vector3 in e:
			var s := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(0.2, 24.0, 2.0) if across else Vector3(2.0, 24.0, 0.2)
			s.shape = b
			s.position = q + (e[1] - e[0]).normalized() * (0.1 if q == e[0] else -0.1) + Vector3(0, 8.0, 0)
			body_.add_child(s)
			shapes.append(s)
		add_child(body_)
		_gates.append({"body": body_, "shapes": shapes, "shut": true, "on": {}})
	var edge := func(across: bool, at: float, from: float, to: float, out: float) -> void: # out: on which side the water is
		var stops := [from]
		var mids: Array = holes.get([across, at], []).filter(func(q): return q > from and q < to)
		mids.sort()
		for q: float in mids:
			stops.append_array([q - 1.0, q + 1.0])
		stops.append(to)
		for i in range(0, stops.size(), 2):
			var a := Vector3(minf(at, at + out), 0, stops[i]) if across else Vector3(stops[i], 0, minf(at, at + out))
			var b := Vector3(maxf(at, at + out), 0, stops[i + 1]) if across else Vector3(stops[i + 1], 0, maxf(at, at + out))
			_wall(a, b)
	edge.call(true, 0.0, BACK, FRONT, 0.3)
	edge.call(true, WIDE, BACK, FRONT, -0.3)
	edge.call(false, FRONT, 0.0, WIDE, -0.3)
	for i in range(1, YearLogic.NODES):
		var q := isle(i)
		edge.call(true, q.x - HALF, q.z - HALF, q.z + HALF, -0.3)
		edge.call(true, q.x + HALF, q.z - HALF, q.z + HALF, 0.3)
		edge.call(false, q.z - HALF, q.x - HALF, q.x + HALF, -0.3)
		edge.call(false, q.z + HALF, q.x - HALF, q.x + HALF, 0.3)


## The part of the floor that a gate covers, in the world.
func gate_rect(g: int) -> Rect2:
	var e := ends(g)
	var lo: Vector3 = global_position + e[0].min(e[1])
	var hi: Vector3 = global_position + e[0].max(e[1])
	return Rect2(lo.x, lo.z, hi.x - lo.x, hi.z - lo.z).grow(1.0)


func _physics_process(delta: float) -> void:
	if level.stage != get_meta("stage", -1) or not level.started:
		return
	for g in _gates.size():
		_gate(g, delta)


func _gate(g: int, _delta: float) -> void:
	var q: Dictionary = _gates[g]
	var open := there(g)
	var alone := open and cracked(g) and not finished()
	var shut := not open
	for k in 4:
		var p: Player = level.players.get(TeamLogic.FOUR[k])
		if p == null:
			continue
		var t := along(g, p.global_position - global_position)
		if t > 0.5 and t < LONG - 0.5:
			_over[k] = g
			if not open and p.local and not p.frozen:
				swim(p)
				continue
		if alone: # a cracked path: only the one who came first gets through
			if t > 0.25 and t < LONG - 0.25 and q.on.is_empty():
				q.on[p] = true
				q.body.add_collision_exception_with(p)
			elif q.on.has(p) and (t < -0.45 or t > LONG + 0.45):
				q.on.erase(p)
				q.body.remove_collision_exception_with(p)
	if alone and not q.on.is_empty():
		shut = true
	elif not alone and not q.on.is_empty():
		for p: Player in q.on:
			q.body.remove_collision_exception_with(p)
		q.on.clear()
	if shut and not q.shut: # whoever stands in the gate steps back first
		var free := true
		for p: Player in level.players.values():
			var t := along(g, p.global_position - global_position)
			if q.on.has(p) or not (t > -0.42 and t < 0.62 or t > LONG - 0.62 and t < LONG + 0.42):
				continue
			if p.local:
				free = false
				var e := ends(g)
				p.global_position += (e[1] - e[0]).normalized() * (-0.10 if t < LONG * 0.5 else 0.10)
		if not free:
			return
	if shut == q.shut:
		return
	q.shut = shut
	for s: CollisionShape3D in q.shapes:
		s.disabled = not shut
	if level is Team:
		for m: TeamMate in (level as Team).mates:
			m.remap(gate_rect(g))


## Into the water, and back to the shore. Every phone does it for whoever it moves.
func swim(p: Player) -> void:
	var at := p.global_position
	p.teleport(global_position + corner(0, TeamLogic.FOUR.find(p.who)) + Vector3(0, 0.05, 0))
	level._fell.rpc(p.who, at)


# --- How it looks -------------------------------------------------------------------------------------

func _load_round(instant: bool) -> void:
	clear(_base)
	_paths.clear()
	_path_at.clear()
	_flags.clear()
	_bean = null
	_bean_step = -1
	_over = [-1, -1, -1, -1]
	_stay = [0.0, 0.0, 0.0, 0.0]
	_was = state.s[4]
	_rung_at = -99.0
	set_meta("begun", level.clock)
	var c := y().cfg
	for i in c.path.size():
		var g: int = c.path[i][0]
		_path_at[g] = i
		var e := ends(g)
		var n := Node3D.new()
		n.position = (e[0] + e[1]) * 0.5
		if absf(e[1].x - e[0].x) > 0.1:
			n.rotation.y = PI * 0.5
		_base.add_child(n)
		var own: int = c.path[i][1]
		var tile := Vox.node(SeasonThings.tile(own, i in c.thin), 0.02)
		tile.rotation.y = -n.rotation.y # its symbol always looks to the front
		n.add_child(tile)
		var cover := Node3D.new()
		n.add_child(cover)
		cover.add_child(Vox.node(SeasonThings.path(own, g + 1), 0.03))
		if i in c.thin:
			cover.add_child(Vox.node(SeasonThings.cracks(g + 1), 0.0))
			var one := Node3D.new() # it carries one, and everybody sees that before
			one.position = n.position + Vector3(0, 0.55, 0)
			_base.add_child(one)
			Glyphs.row(one, [["1"], "friend"], 0.44)
		_paths.append([tile, cover, 1.0 if there(g) else 0.0, g])
	for i in YearLogic.NODES:
		bells[i].visible = i in c.bell
		if i > 0:
			buoys[i - 1].visible = range(c.path.size()).any(func(j): return i in YearLogic.GATES[c.path[j][0]].slice(0, 2))
	for k in 4:
		var f := Node3D.new()
		f.position = isle(c.goal[k]) + CORNERS[k] * 1.78
		_base.add_child(f)
		f.add_child(Vox.node(SeasonThings.flag(TeamLogic.FOUR[k], CORNERS[k].x), 0.02))
		var pole := StaticBody3D.new()
		pole.collision_layer = Level.THIN
		var s := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.24, 1.3, 0.24)
		s.shape = box
		s.position.y = 0.65
		pole.add_child(s)
		f.add_child(pole)
		var face := Node3D.new()
		face.position.y = 2.02
		f.add_child(face)
		_flags.append([f, face, -1])
	if c.vine >= 0:
		var e := ends(c.path[c.vine][0])
		var side: Vector3 = (e[1] - e[0]).normalized().cross(Vector3.UP).abs()
		_bean = Node3D.new()
		_bean.position = (e[0] + e[1]) * 0.5 + (Vector3(-0.5, 0, -1.62) if side.z > 0.5 else Vector3(1.56, 0, 0.26)) # beside the path, and clear of bells and lifebuoys
		_base.add_child(_bean)
		_bean_sign = Node3D.new()
		_base.add_child(_bean_sign)
	if not instant: # the lake washes everybody ashore, and then the new paths come
		Sfx.play("wave_roll", 1.0, 0.0, global_position + Vector3(WIDE * 0.5, 0, 0))
		for p: Player in level.players.values():
			if p.local and place_of(p.global_position) != 0:
				swim(p)
	_seen = [state.get("rung", [0])[0], state.get("swam", [0])[0]]


func _show(_old: Array, instant: bool) -> void:
	var rung: Array = state.get("rung", [0])
	var swam: Array = state.get("swam", [0])
	if instant:
		_seen = [rung[0], swam[0]]
	if rung[0] != _seen[0]:
		_seen[0] = rung[0]
		_was = _old[4]
		_rung_at = level.clock
		_from = bells[rung[2]].position
		bells[rung[2]].ring(rung[1])
	if swam[0] != _seen[1]:
		_seen[1] = swam[0]
		var p: Player = level.players[TeamLogic.FOUR[swam[1]]]
		if p.local:
			swim(p)
	for k in _flags.size():
		var on := int(state.s[k] == y().cfg.goal[k])
		if _flags[k][2] != on:
			Glyphs.row(_flags[k][1], [TeamLogic.FOUR[k] + "_face"] + (["yes"] if on else []), 0.86)
			if on and not instant:
				Sfx.play("chime", 1.0 + 0.12 * k, -4.0, _flags[k][0].global_position)
				Fx.sparkle(level, _flags[k][0].global_position + Vector3(0, 1.4, 0), Props.who_color(TeamLogic.FOUR[k]), 16)
			_flags[k][2] = on
	_grow(instant)


func _grow(instant: bool) -> void:
	if _bean == null or _bean_step == state.s[5]:
		return
	var up: bool = state.s[5] > _bean_step
	_bean_step = state.s[5]
	clear(_bean)
	var order: Array = y().cfg.order
	var n := Vox.node(SeasonThings.stalk(_bean_step, order.size()), 0.03)
	_bean.add_child(n)
	Glyphs.row(_bean_sign, [] if y().grown(state.s) else range(order.size()).map(func(i): return "yes" if i < _bean_step else "season_" + TeamLogic.FOUR[order[i]]), 0.62)
	_bean_sign.position = _bean.position + Vector3(0, 1.05 + 2.6 * _bean_step / order.size(), 0)
	if instant:
		return
	n.scale = Vector3(1, 0.55 if up else 1.5, 1)
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("light_gain" if up else "wrong", 1.0 if up else 1.3, -3.0 if up else -8.0, _bean.global_position)
	if up:
		Fx.sparkle(level, _bean.global_position + Vector3(0, 1.0, 0), Color(0.55, 0.95, 0.35), 20)
	else:
		Fx.dust(level, _bean.global_position + Vector3(0, 0.6, 0), 10)


func _process(delta: float) -> void:
	if level.stage != get_meta("stage", -1):
		return
	for i in _paths.size():
		var q: Array = _paths[i]
		var on := there(q[3])
		var u: float = q[2]
		var to := 1.0 if on else 0.0
		if u != to:
			if u == to - 1.0 and on or u == 1.0 and not on:
				Fx.splash(level, (q[0] as Node3D).get_parent().global_position + Vector3(0, WATER_Y, 0))
				Sfx.play("splash_small", randf_range(0.9, 1.15), -6.0, (q[0] as Node3D).get_parent().global_position)
			q[2] = move_toward(u, to, delta * (2.6 if on else 3.4))
		var k: float = q[2]
		var lift := 1.0 + 1.9 * pow(k - 1.0, 3.0) + 0.9 * pow(k - 1.0, 2.0) if on else k * k # a bit too high first
		(q[1] as Node3D).visible = k > 0.0
		(q[1] as Node3D).position.y = -1.0 + lift
		(q[0] as Node3D).position.y = lerpf(WATER_Y + 0.12 + 0.03 * sin(level.clock * 1.6 + i * 1.3), 0.0, clampf(lift, 0.0, 1.1))
	var on_ := active()
	for k in 4:
		var p: Player = level.players.get(TeamLogic.FOUR[k])
		_marks[k].visible = p != null and on_
		if p:
			p.crown = 0.66 if on_ else 0.0
			_marks[k].global_position = p.get_global_transform_interpolated().origin + Vector3(0, 2.05, 0)
