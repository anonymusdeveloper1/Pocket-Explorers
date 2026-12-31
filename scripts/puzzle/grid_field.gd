class_name GridField
extends Machine
## A floor of cells on which four explorers walk about (SpotField, TossField). It knows in which cell everybody is (`live`, worked
## out by every phone for itself), builds what stands on it anew in every round, and makes that solid as soon as nobody is in the way.

const CELL := 2.0

var spots: Array[Spot] = [] ## one for each cell
var asides: Array[Spot] = [] ## where each of the four steps aside
var live := [-1, -1, -1, -1]
var _base: Node3D ## what belongs to this round
var _body: StaticBody3D
var _low: StaticBody3D ## the same for what is flat, like a hole: nobody gets in, but one looks over it
var _wait: Array[CollisionShape3D] = [] ## solid as soon as nobody stands there any more


func gw() -> int: return 1 ## cells from left to right
func gh() -> int: return 1 ## and from behind to in front
func is_open(_c: int) -> bool: return true ## may one stand there?
func most_cells() -> int: return 1 ## in the largest round
func at(c: int) -> Vector3: return Vector3((c % gw() - (gw() - 1) * 0.5) * CELL, 0, (c / gw() - (gh() - 1) * 0.5) * CELL)
func active() -> bool: return not solved() and state.get("won", 0) <= state.round


## In which free cell somebody is, -1: in none. was: the one they were in, it lets them go a little later.
func cell_of(p: Vector3, was := -1) -> int:
	var d := p - global_position
	if absf(d.y) > 2.0:
		return -1
	if was >= 0 and is_open(was) and maxf(absf(d.x - at(was).x), absf(d.z - at(was).z)) < CELL * 0.58:
		return was
	var x := roundi(d.x / CELL + (gw() - 1) * 0.5)
	var y := roundi(d.z / CELL + (gh() - 1) * 0.5)
	return y * gw() + x if x >= 0 and x < gw() and y >= 0 and y < gh() and is_open(y * gw() + x) else -1


## Is this inside the field, but in no free cell? There somebody could be shut in between two bushes.
func shut_in(p: Vector3) -> bool:
	var d := p - global_position
	return absf(d.x) < gw() * CELL * 0.5 and absf(d.z) < gh() * CELL * 0.5 and cell_of(p) < 0


## The middle of the free cell that is closest to here, inside or just outside of the field.
func nearest_open(p: Vector3) -> Vector3:
	var best := p
	var least := 999.0
	for y in range(-1, gh() + 1):
		for x in range(-1, gw() + 1):
			var inside := x >= 0 and x < gw() and y >= 0 and y < gh()
			if inside and not is_open(y * gw() + x):
				continue
			var q := global_position + Vector3((x - (gw() - 1) * 0.5) * CELL, 0.05, (y - (gh() - 1) * 0.5) * CELL)
			var far := Vector2(q.x - p.x, q.z - p.z).length()
			if far < least:
				least = far
				best = q
	return best


## From here to there over free cells and round the outside, for the test bot: the next corners in the world. If possible not
## over a cell where somebody stands.
func way(from: Vector3, to: Vector3, over_them := false) -> Array:
	var w := gw() + 2 # with a ring of free room round the field
	var h := gh() + 2
	var cell := func(p: Vector3) -> Vector2i:
		var q := (p - global_position) / CELL
		return Vector2i(clampi(roundi(q.x + (w - 1) * 0.5), 0, w - 1), clampi(roundi(q.z + (h - 1) * 0.5), 0, h - 1))
	var a: Vector2i = cell.call(from)
	var b: Vector2i = cell.call(to)
	var out := []
	if shut_in(from) and a != b: # on the edge of a hole or of a bush: first back to where they came from
		out.append(nearest_open(from))
		a = cell.call(out[0])
	var seen := {b: b}
	var queue := [b]
	while not queue.is_empty() and not seen.has(a):
		var c: Vector2i = queue.pop_front()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if n.x < 0 or n.x >= w or n.y < 0 or n.y >= h or seen.has(n):
				continue
			var inside := n.x > 0 and n.x < w - 1 and n.y > 0 and n.y < h - 1
			var at_ := (n.y - 1) * gw() + n.x - 1
			if inside and n != a and (not is_open(at_) or not over_them and at_ in live):
				continue
			seen[n] = c
			queue.append(n)
	if not seen.has(a) and not over_them:
		return way(from, to, true)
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
	_low = StaticBody3D.new()
	_low.collision_layer = Level.UNSEEN
	add_child(_low)
	for i in most_cells() + 4:
		var s := Spot.new()
		s.machine = self
		s.set_meta("optional", true)
		level.add_part(s, "%s_c%d" % [id, i], Vector3(0, -60, 0), {}, self)
		(spots if i < most_cells() else asides).append(s)
	_scenery()


func _scenery() -> void: pass


func _load_round(instant: bool) -> void:
	clear(_base)
	for c in _body.get_children() + _low.get_children():
		c.queue_free()
	_wait.clear()
	for i in spots.size():
		spots[i].position = at(i) if i < gw() * gh() and is_open(i) else Vector3(0, -60, 0)
	for k in 4: # in front of the field
		asides[k].position = Vector3((k - 1.5) * 1.6, 0, gh() * CELL * 0.5 + 1.0)
	_dress(instant)
	if not instant:
		Sfx.play("slab", 1.1, -3.0, global_position)
	live = [-1, -1, -1, -1]


## The things of this round.
func _dress(_instant: bool) -> void: pass


## Something solid that stands in cell c, once nobody is in the way. flat: it is only high for the feet, see _low.
func block(c: int, wide: float, high: float, flat := false) -> void:
	var s := BoxShape3D.new()
	s.size = Vector3(wide, high, wide)
	var n := CollisionShape3D.new()
	n.shape = s
	n.position = at(c) + Vector3(0, high * 0.5, 0)
	n.disabled = true
	(_low if flat else _body).add_child(n)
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
		var all_out := true
		for p: Player in level.players.values(): # whoever stands where something grows is slid onto the nearest free place
			if p.seat != null or not shut_in(p.global_position):
				continue
			all_out = false
			if p.local:
				var to := (nearest_open(p.global_position) - p.global_position) * Vector3(1, 0, 1)
				p.global_position += to.limit_length(0.09)
		if all_out:
			for c in _wait:
				c.disabled = false
			_wait.clear()
		if _wait.is_empty() and level is Team and level.started:
			for m: TeamMate in (level as Team).mates:
				m.remap(Rect2(global_position.x - 9.0, global_position.z - 7.0, 18.0, 14.0))
	var here := [-1, -1, -1, -1]
	for k in 4:
		var p: Player = level.players.get(TeamLogic.FOUR[k])
		if p and p.seat == null and active():
			here[k] = cell_of(p.global_position, live[k])
	for k in 4: # one place for each
		if here[k] >= 0 and here.count(here[k]) > 1 and live[k] != here[k] and (here[k] in live or here.find(here[k]) < k):
			here[k] = -1
	live = here
