class_name LeafFloor
extends Machine
## A big leaf that lies on a ball in the water (LagoonLogic.Leaf). It leans to the side that is too heavy, at every moment, so
## one sees at once what is wrong. Nobody walks on it: one sits down on its cushions.

const STEP := 1.5 ## metres between two cushions
const WIDE := 5.2 ## from the middle to the edge
const HIGH := 0.55 ## over the water
const LEAN := 0.017 ## radians for each weight times its distance...
const MOST := 0.105 ## ...and never more than this

var stools: Array[Stool] = []
var _leaf: Node3D
var _base: Node3D
var _bloom: Node3D
var _marks := [] ## for each explorer the number that hovers over them
var _x := BossRig.Spring.new(0.62, 0.22)
var _z := BossRig.Spring.new(0.62, 0.22)
var _open := 0.0


func l() -> LagoonLogic.Leaf: return logic() as LagoonLogic.Leaf
## Its move with which somebody sits down there, -1: stands up.
func move_of(who: String, slot: int) -> int:
	var k := TeamLogic.FOUR.find(who)
	return k * l().many() + slot if slot >= 0 else l().many() * 4 + k


func part_for(m: int) -> Part: return stools[m % l().many()] if m >= 0 and m < l().many() * 4 else null
func is_free(slot: int) -> bool: return slot < l().many() and not l().cfg.stone.has(slot) and not slot in state.s
func spot(slot: int) -> Vector3: return Vector3(l().cfg.seats[slot].x, 0, l().cfg.seats[slot].y) * STEP


func cushion(slot: int) -> Transform3D:
	var p := spot(slot)
	var t := _leaf.global_transform
	return Transform3D(t.basis * Basis(Vector3.UP, atan2(-p.x, -p.z)), t * (p + Vector3(0, 0.30, 0)))


## The place on firm ground nearest to a cushion.
func rim(slot: int) -> Vector3:
	var d := spot(slot).normalized()
	if absf(d.z) > 0.9: # in front and behind there is less room
		d = Vector3(0.5 if slot % 2 else -0.5, 0, signf(d.z)).normalized()
	return Vector3(global_position.x, 1.0, global_position.z) + d * (WIDE + 1.35)


## The next free cushion in this direction, -1 if there is none.
func next_to(slot: int, dir: Vector3) -> int:
	var best := -1
	var least := 99.0
	for i in l().many():
		var d := spot(i) - spot(slot)
		if i == slot or not is_free(i) or d.normalized().dot(dir) < 0.62:
			continue
		var far := d.length() * (2.0 - d.normalized().dot(dir))
		if far < least:
			least = far
			best = i
	return best


func move_time() -> float: return 0.3
func refusal() -> String: return "Somebody sits there already"
func say_cell(_m: int) -> String: return "another cushion"


func _advance(n: Array) -> void:
	super(n)
	if logic().won(n): # time to enjoy it
		busy = 2.4


func host_tick(delta: float) -> void:
	super(delta)
	if solved() and state.s != [-1, -1, -1, -1]: # all is done: everybody gets off
		level.set_state(id, {"s": [-1, -1, -1, -1]})


func _ready() -> void:
	_leaf = Node3D.new()
	_leaf.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_leaf.position.y = level.terrain.water_y - global_position.y + HIGH
	add_child(_leaf)
	var col := Color(0.30, 0.62, 0.30)
	var b := []
	for x in range(-7, 8): # small tiles, so that it is round, with a notch like a water lily has
		for z in range(-7, 8):
			var p := Vector3(x * 0.72, 0, z * 0.72)
			var far := p.length()
			if far > WIDE - 0.1 or z > 3 and absi(x) < z - 3:
				continue
			var edge := far > WIDE - 0.85
			b.append([p + Vector3(0, 0.05 if edge else 0.0, 0), Vector3(0.73, 0.24 if edge else 0.16, 0.73), (col.lightened(0.16) if edge else col).lightened(0.05 * ((x + z) & 1)), false, "leaf"])
	for i in 8: # the veins
		var a := TAU * i / 8.0 + PI / 8.0
		for k in 6:
			b.append([Vector3(cos(a), 0, sin(a)) * (0.7 + k * 0.72) + Vector3(0, 0.09, 0), Vector3(0.20, 0.04, 0.20), col.lightened(0.34)])
	_leaf.add_child(Vox.node(b, 0.02))
	add_child(Vox.node([[Vector3(0, -0.72, 0), Vector3(1.5, 1.1, 1.5), Color(0.95, 0.86, 0.90)], [Vector3(0, -0.72, 0), Vector3(1.9, 0.7, 0.9), Color(0.98, 0.90, 0.94)], [Vector3(0, -0.72, 0), Vector3(0.9, 0.7, 1.9), Color(0.98, 0.90, 0.94)]], 0.05).duplicate())
	(get_child(-1) as Node3D).position.y = _leaf.position.y
	_base = Node3D.new()
	_leaf.add_child(_base)
	_bloom = Node3D.new()
	_leaf.add_child(_bloom)
	for i in 8:
		var n := Vox.node([[Vector3(0, 0.36, 0), Vector3(0.40, 0.72, 0.14), Color(1.0, 0.70, 0.84) if i % 2 else Color(1.0, 0.86, 0.93)], [Vector3(0, 0.78, 0), Vector3(0.24, 0.20, 0.12), Color(1.0, 0.92, 0.96)]], 0.03)
		n.rotation.y = TAU * i / 8.0
		_bloom.add_child(n)
	_bloom.add_child(Vox.node([[Vector3(0, 0.16, 0), Vector3(0.42, 0.26, 0.42), Props.GOLD, true]], 0.03))
	for who: String in TeamLogic.FOUR:
		var n := Node3D.new()
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(n)
		Glyphs.row(n, [[str(LagoonLogic.Leaf.WEIGHT[who])]], 0.62, Props.who_color(who).lightened(0.3))
		n.visible = false
		_marks.append(n)


func _load_round(_instant: bool) -> void:
	clear(_base)
	var b := []
	for i in stools.size():
		stools[i].slot = i
		stools[i].set_meta("optional", true)
		if i >= l().many():
			stools[i].position = Vector3(0, -60, 0)
			continue
		var p := spot(i)
		stools[i].position = global_position + p + Vector3(0, _leaf.position.y + 0.1, 0)
		if l().cfg.stone.has(i):
			var n: int = l().cfg.stone[i]
			for k in n:
				b.append([p + Vector3(0.03 * (k % 2), 0.20 + k * 0.27, 0.03 * ((k + 1) % 2)), Vector3(0.86 - k * 0.07, 0.26, 0.86 - k * 0.07), Color(0.60, 0.56, 0.68).lightened(0.05 * (k % 2)), false, "stone"])
			var sign_ := Node3D.new()
			sign_.position = p + Vector3(0, 0.62 + n * 0.27, 0)
			_base.add_child(sign_)
			Glyphs.row(sign_, [[str(n)]], 0.56, Color(0.92, 0.90, 1.0))
		else:
			b.append_array([[p + Vector3(0, 0.15, 0), Vector3(0.78, 0.16, 0.78), Color(0.96, 0.88, 0.66)], [p + Vector3(0, 0.23, 0), Vector3(0.58, 0.08, 0.58), Color(1.0, 0.95, 0.80)]])
	_base.add_child(Vox.node(b, 0.04))


func _show(old: Array, instant: bool) -> void:
	for k in 4:
		var p: Player = level.players.get(TeamLogic.FOUR[k])
		if p == null:
			continue
		if state.s[k] >= 0:
			if p.seat != stools[state.s[k]]:
				p.sit_on(stools[state.s[k]], instant)
		elif p.seat is Stool:
			p.get_off(instant)
	if not instant and old != state.s:
		Sfx.play("cloth", 0.8, 0.0, global_position)
	if instant:
		var to := _goal()
		_x.x = to.x
		_z.x = to.y


func _goal() -> Vector2:
	var t := Vector2(l().tilt(state.s)) * LEAN
	return t.limit_length(MOST)


func _process(delta: float) -> void:
	var to := _goal() if not solved() else Vector2.ZERO
	var dt := clampf(delta, 0.0001, 0.05)
	var x := _x.go(to.x, dt)
	var z := _z.go(to.y, dt)
	_leaf.basis = Basis(Vector3.BACK, -x) * Basis(Vector3.RIGHT, z)
	_open = move_toward(_open, 1.0 if solved() or state.get("won", 0) > state.round else 0.0, delta * 1.6)
	var wide := ease(_open, 0.4)
	for i in 8:
		var n := _bloom.get_child(i) as Node3D
		n.basis = Basis(Vector3.UP, TAU * i / 8.0) * Basis(Vector3.RIGHT, 0.10 + wide * 0.95) * Basis.from_scale(Vector3.ONE * (0.55 + wide * 0.45))
	for k in 4:
		var p: Player = level.players.get(TeamLogic.FOUR[k])
		_marks[k].visible = p != null and state.s[k] >= 0 and p.seat is Stool
		if p:
			p.crown = 0.72 if _marks[k].visible else 0.0
		if _marks[k].visible:
			_marks[k].global_position = p.global_position + Vector3(0, 2.05, 0)
