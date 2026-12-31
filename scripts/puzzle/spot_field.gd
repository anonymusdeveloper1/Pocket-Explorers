class_name SpotField
extends Machine
## A field on which four only have to stand in the right places (MeadowLogic.Places). Every phone sees at once where everybody
## is (`live`). For the rules only what the host says counts: a place is taken as soon as somebody stays there for a moment.

const CELL := 2.0
const CALM := 0.35 ## seconds until a place is taken
const HOLD := 0.8 ## and so long everything has to be right

var spots: Array[Spot] = [] ## one for each cell
var asides: Array[Spot] = [] ## where each of the four steps aside
var mounts := {} ## who carries -> Shoulders
var live := [-1, -1, -1, -1]
var _base: Node3D ## what belongs to this round
var _stay := [0.0, 0.0, 0.0, 0.0]
var _right := 0.0
var _body: StaticBody3D
var _wait: Array[CollisionShape3D] = [] ## solid as soon as nobody stands there any more


func l() -> MeadowLogic.Places: return logic() as MeadowLogic.Places
func at(c: int) -> Vector3: return Vector3((c % l().w - (l().w - 1) * 0.5) * CELL, 0, (c / l().w - (l().h - 1) * 0.5) * CELL)
func active() -> bool: return not solved() and state.get("won", 0) <= state.round
func refusal() -> String: return "That is not possible right now"
func say_cell(_m: int) -> String: return "another place"


func part_for(m: int) -> Part:
	if m < 0 or m >= l().moves():
		return null
	var to := m % l().span()
	if to < l().many():
		return spots[to]
	var who: String = TeamLogic.FOUR[to - l().many()] if to < l().many() + 4 else ""
	return mounts.get(who) if who != "" else asides[m / l().span()]


## In which free cell somebody is, -1: in none. was: the one they were in, it lets them go a little later.
func cell_of(p: Vector3, was := -1) -> int:
	var d := p - global_position
	if absf(d.y) > 2.0:
		return -1
	if was >= 0 and l().open_(was) and maxf(absf(d.x - at(was).x), absf(d.z - at(was).z)) < CELL * 0.58:
		return was
	var x := roundi(d.x / CELL + (l().w - 1) * 0.5)
	var y := roundi(d.z / CELL + (l().h - 1) * 0.5)
	return y * l().w + x if x >= 0 and x < l().w and y >= 0 and y < l().h and l().open_(y * l().w + x) else -1


## From here to there over free cells and round the outside, for the test bot: the next corners in the world. If possible not
## over a cell where somebody stands.
func way(from: Vector3, to: Vector3, over_them := false) -> Array:
	var w := l().w + 2 # with a ring of free room round the field
	var h := l().h + 2
	var cell := func(p: Vector3) -> Vector2i:
		var q := (p - global_position) / CELL
		return Vector2i(clampi(roundi(q.x + (w - 1) * 0.5), 0, w - 1), clampi(roundi(q.z + (h - 1) * 0.5), 0, h - 1))
	var a: Vector2i = cell.call(from)
	var b: Vector2i = cell.call(to)
	var seen := {b: b}
	var queue := [b]
	while not queue.is_empty() and not seen.has(a):
		var c: Vector2i = queue.pop_front()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if n.x < 0 or n.x >= w or n.y < 0 or n.y >= h or seen.has(n):
				continue
			var inside := n.x > 0 and n.x < w - 1 and n.y > 0 and n.y < h - 1
			var at_ := (n.y - 1) * l().w + n.x - 1
			if inside and n != a and (not l().open_(at_) or not over_them and at_ in live):
				continue
			seen[n] = c
			queue.append(n)
	if not seen.has(a) and not over_them:
		return way(from, to, true)
	var out := []
	while seen.has(a) and a != b:
		a = seen[a]
		out.append(global_position + Vector3((a.x - (w - 1) * 0.5) * CELL, 0, (a.y - (h - 1) * 0.5) * CELL))
	return out


func _ready() -> void:
	_base = Node3D.new()
	add_child(_base)
	_body = StaticBody3D.new()
	_body.set_meta("slip", true)
	add_child(_body)
	var most := 0
	for r: MeadowLogic.Places in rounds:
		r.answers() # now, and not in the middle of the game
		most = maxi(most, r.many())
	for i in most + 4:
		var s := Spot.new()
		s.machine = self
		s.set_meta("optional", true)
		level.add_part(s, "%s_c%d" % [id, i], Vector3(0, -60, 0), {}, self)
		(spots if i < most else asides).append(s)
	_scenery()


func _scenery() -> void: pass


func _load_round(instant: bool) -> void:
	clear(_base)
	for c in _body.get_children():
		c.queue_free()
	_wait.clear()
	for i in spots.size():
		spots[i].position = at(i) if i < l().many() and l().open_(i) else Vector3(0, -60, 0)
	for k in 4: # in front of the field
		asides[k].position = Vector3((k - 1.5) * 1.6, 0, l().h * CELL * 0.5 + 1.0)
	_dress(instant)
	if not instant:
		Sfx.play("slab", 1.1, -3.0, global_position)
	live = [-1, -1, -1, -1]


## The things of this round.
func _dress(_instant: bool) -> void: pass


## Something solid that stands in cell c, once nobody is in the way.
func block(c: int, wide: float, high: float) -> void:
	var s := BoxShape3D.new()
	s.size = Vector3(wide, high, wide)
	var n := CollisionShape3D.new()
	n.shape = s
	n.position = at(c) + Vector3(0, high * 0.5, 0)
	n.disabled = true
	_body.add_child(n)
	_wait.append(n)


## It grows out of the ground.
func rise(n: Node3D, instant: bool, late := 0.0) -> void:
	_base.add_child(n)
	if instant:
		return
	n.scale = Vector3.ONE * 0.02
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.5).set_delay(late).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(_delta: float) -> void:
	if not _wait.is_empty():
		for c: CollisionShape3D in _wait.duplicate():
			var near: bool = level.players.values().any(func(p): return p.seat == null and Vector2(p.global_position.x - c.global_position.x, p.global_position.z - c.global_position.z).length() < c.shape.size.x * 0.5 + 0.55)
			if near: # it pushes them aside
				for p: Player in level.players.values():
					var d: Vector3 = (p.global_position - c.global_position) * Vector3(1, 0, 1)
					if p.local and p.seat == null and d.length() < c.shape.size.x * 0.5 + 0.55:
						p.global_position += (d.normalized() if d.length() > 0.05 else Vector3(0, 0, 1)) * 0.07
				continue
			c.disabled = false
			_wait.erase(c)
		if _wait.is_empty() and level is Team and level.started:
			for m: TeamMate in (level as Team).mates:
				m.remap(Rect2(global_position.x - 9.0, global_position.z - 7.0, 18.0, 14.0))
	var here := [-1, -1, -1, -1]
	for k in 4:
		var p: Player = level.players.get(TeamLogic.FOUR[k])
		if p and p.seat == null and active():
			here[k] = cell_of(p.global_position, live[k])
	for k in 4: # one place for each
		if here[k] >= 0 and here.count(here[k]) > 1 and state.s[k] != here[k] and (here[k] in state.s or here.find(here[k]) < k):
			here[k] = -1
	live = here


func host_tick(delta: float) -> void:
	super(delta)
	if solved():
		if state.s != logic().start(): # everybody gets down
			level.set_state(id, {"s": logic().start()})
		return
	if busy > 0.0 or not active():
		_right = 0.0
		return
	var s: Array = state.s.duplicate()
	for k in 4:
		if l().rides(s, k) >= 0 or live[k] == s[k] or live[k] >= 0 and live[k] in s:
			_stay[k] = 0.0
			continue
		_stay[k] += delta
		if _stay[k] > CALM:
			_stay[k] = 0.0
			s[k] = live[k]
			level.moved(TeamLogic.FOUR[k])
	if s != state.s:
		level.set_state(id, {"s": s})
	_right = _right + delta if logic().won(s) and range(4).all(func(k): return l().rides(s, k) >= 0 or live[k] == s[k]) else 0.0
	if _right > HOLD:
		_right = 0.0
		busy = 2.4
		level.set_state(id, {"won": int(state.round) + 1})


## Host: up onto somebody's shoulders, or down again. Where one stands nobody has to say.
func press(who: String, m: int) -> void:
	if m < 0 or not active() or m % l().span() < l().many():
		return
	var n := l().step(state.s, m)
	if n.is_empty():
		level.event.rpc("refuse", id, who)
		return
	level.moved(who)
	level.set_state(id, {"s": n})


func _show(_old: Array, instant: bool) -> void:
	for k in 4:
		var on := l().rides(state.s, k)
		for j in 4:
			var m: Shoulders = mounts.get(TeamLogic.FOUR[j])
			if m:
				m.seat_for(TeamLogic.FOUR[k], on == j, instant)
