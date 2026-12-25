class_name Balloon
extends Part
## The lookout: a hot-air balloon that carries the helper. It waits at a dock until
## the helper of the next section is aboard, floats out to where the whole wall can
## be seen, and comes to the next ledge when the climber has got there.

const SIZE := Vector3(2.7, 0.3, 2.5)
const SPEED := 3.4

var sections: Array[FreeWall] = []
var stops: Array[Vector3] = [] ## dock, view, dock, view, ... dock, and where it goes when nobody needs it
var _body: AnimatableBody3D
var _rails: Array[CollisionShape3D] = [] ## the side to the wall opens at a dock
var _doors: Array[Node3D] = []
var _flame: Node3D
var _top: MeshInstance3D ## the hot-air part
var _veil: StandardMaterial3D
var _clear := 1.0 ## 1 is solid, 0 is gone
var _goal := Vector3.ZERO
var _t := 0.0
var _v := 0.0 ## speed now; it starts and ends softly
var _wait := 0.0


func _ready() -> void:
	reach = 0.0
	position = Vector3.ZERO
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	_body.collision_layer = Level.THIN # solid, but never in the way of the camera
	_body.set_meta("platform", id)
	_shape(SIZE, Vector3(0, -0.15, 0))
	for k in 4: # west, east, south, and the open north side
		var side: Vector3 = [Vector3(-1.3, 1.4, 0), Vector3(1.3, 1.4, 0), Vector3(0, 1.4, 1.2), Vector3(0, 1.4, -1.2)][k]
		_rails.append(_shape(Vector3(0.12, 2.8, SIZE.z) if k < 2 else Vector3(SIZE.x, 2.8, 0.12), side))
	add_child(_body)
	_look()
	Hum.on(_body, "loop_water", 0.0, 3.0, "")
	_goal = stops[0]
	_body.position = _goal


func _shape(s: Vector3, at: Vector3) -> CollisionShape3D:
	var b := BoxShape3D.new()
	b.size = s
	var c := CollisionShape3D.new()
	c.shape = b
	c.position = at
	_body.add_child(c)
	return c


func platform() -> Node3D: return _body
func aboard(who: String) -> bool: return holds_in(level.players[who].global_position)


## In the basket, or so close to it that it would take you along.
func near(who: String) -> bool:
	var q: Vector3 = level.players[who].global_position - _body.global_position
	return absf(q.x) < 1.85 and absf(q.z) < 1.80 and q.y > -0.6 and q.y < 2.4


## Is this place inside the basket? Feet may lose the floor for a moment on the way.
func holds_in(p: Vector3) -> bool:
	var q := p - _body.global_position
	return absf(q.x) < 1.25 and absf(q.z) < 1.15 and q.y > -0.5 and q.y < 2.2


## The section above is climbed already, and this one is still at its foot.
func left_behind(who: String) -> bool:
	var k: int = state.stop
	return k % 2 == 0 and k / 2 < sections.size() and sections[k / 2].solved() and level.players[who].global_position.y < stops[k + 2].y - 1.5


func docked() -> bool: return state.stop % 2 == 0 and _body.position.distance_to(stops[state.stop]) < 0.06


## The section that is climbed from the stop where the balloon is or was last.
func section() -> FreeWall:
	return sections[mini(state.stop / 2, sections.size() - 1)]


func apply(_old: Dictionary, instant: bool) -> void:
	_goal = stops[state.stop]
	if instant:
		_body.position = _goal
		_body.reset_physics_interpolation()
	elif _old.get("stop", state.stop) != state.stop:
		if OS.is_debug_build():
			var h: Player = level.players[section().cl().helper()]
			print("BALLOON %s %.1fs stop %d to %d, helper %s at %s on '%s'" % [id, level.clock, _old.stop, state.stop, h.who, h.global_position.snappedf(0.1), h.platform_id])
		Sfx.play("whoosh", 0.7, 0.0, _body.global_position)


func _physics_process(delta: float) -> void:
	_t += delta
	if level.is_host() and level.started and not level.done:
		_drive()
	var d := _goal - _body.position
	_v = minf(minf(SPEED, _v + 1.5 * delta), d.length() * 1.9 + 0.12) if d.length() > 0.001 else 0.0
	_body.position = _body.position.move_toward(_goal, _v * delta)
	for p: Player in level.players.values(): # nobody slips through the floor
		var q := p.global_position - _body.global_position
		if p.local and absf(q.x) < 1.2 and absf(q.z) < 1.1 and q.y > -0.7 and q.y < -0.02 and _v > 0.0:
			p.global_position.y = _body.global_position.y + 0.02
			p.velocity.y = maxf(p.velocity.y, 0.0)
	var open := docked()
	_rails[3].disabled = open
	for w in _doors:
		w.rotation.y = lerpf(w.rotation.y, (1.9 if open else 0.0) * w.get_meta("side"), 1.0 - exp(-7.0 * delta))


## Host: when to leave and when to come.
func _drive() -> void:
	if get_meta("stage", 0) != level.stage:
		return
	var k: int = state.stop
	if k / 2 >= sections.size(): # the last ledge: once it is empty it sinks away and leaves the view free
		var out := k % 2 == 1 # whoever jumps after it is brought back, down there no side opens
		var go := aboard("orange") or aboard("coral") if out else docked() and not near("orange") and not near("coral") and stops.size() > k + 1
		_wait = _wait + get_physics_process_delta_time() if go else 0.0
		if _wait > (0.6 if out else 1.2):
			_wait = 0.0
			level.set_state(id, {"stop": k - 1 if out else k + 1})
		return
	if k % 2 == 0:
		if docked() and k / 2 < sections.size():
			var w := sections[k / 2]
			if w.solved(): # it was climbed while nobody was in the basket. Who stands in the door has to come in or out; who is left below is lifted by the level
				var door := ["orange", "coral"].filter(func(q: String): return near(q) and not (aboard(q) and level.players[q].global_position.z > _body.global_position.z - 0.75))
				_wait = _wait + get_physics_process_delta_time() if door.is_empty() else 0.0
				if _wait > 0.7:
					_wait = 0.0
					level.set_state(id, {"stop": k + 1})
			elif aboard(w.cl().helper()) and not near(w.climber()):
				var p: Player = level.players[w.cl().helper()]
				_wait = _wait + get_physics_process_delta_time() if p.global_position.z > _body.global_position.z - 0.75 else 0.0
				if _wait > 0.7: # all the way in, and standing
					_wait = 0.0
					level.set_state(id, {"stop": k + 1})
			else:
				_wait = 0.0
	elif sections[k / 2].solved():
		_wait = 0.0
		level.set_state(id, {"stop": k + 1})
	else: # a helper who was left behind is picked up again, and a climber on board is brought back
		var w := sections[k / 2]
		_wait = _wait + get_physics_process_delta_time() if not aboard(w.cl().helper()) or aboard(w.climber()) else 0.0
		if _wait > (1.0 if aboard(w.climber()) else 2.5):
			_wait = 0.0
			level.set_state(id, {"stop": k - 1})


func _look() -> void:
	var b := []
	var wick := Color(0.80, 0.55, 0.30)
	for i in 5: # basket floor
		b.append([Vector3((i - 2) * 0.54, -0.10, 0), Vector3(0.52, 0.18, SIZE.z), wick.darkened(0.25 + (i % 2) * 0.08)])
	for row in 3: # woven sides
		var y := 0.14 + row * 0.24
		for i in 6:
			var c := wick.darkened(((i + row) % 2) * 0.14)
			b.append([Vector3(-1.125 + i * 0.45, y, 1.2), Vector3(0.44, 0.23, 0.14), c])
			if i < 5:
				for s: float in [-1.0, 1.0]:
					b.append([Vector3(s * 1.32, y, -0.96 + i * 0.48), Vector3(0.14, 0.23, 0.47), c])
	b.append([Vector3(0, 0.80, 1.2), Vector3(2.80, 0.12, 0.22), Props.WOOD_D])
	for s: float in [-1.0, 1.0]:
		b.append([Vector3(s * 1.32, 0.80, 0), Vector3(0.22, 0.12, 2.5), Props.WOOD_D])
		for z: float in [-1.12, 1.12]:
			b.append([Vector3(s * 1.25, 1.75, z), Vector3(0.07, 1.9, 0.07), Props.WOOD_D])
			b.append([Vector3(s * 1.42, 0.35, z), Vector3(0.24, 0.42, 0.30), Props.GOLD.darkened(0.15)])
	_body.add_child(Vox.node(b, 0.025))
	for s: float in [-1.0, 1.0]: # the little doors to the wall
		var w := Node3D.new()
		w.position = Vector3(s * 1.28, 0, -1.2)
		w.set_meta("side", -s)
		w.add_child(Vox.node([[Vector3(-s * 0.62, 0.36, 0), Vector3(1.20, 0.60, 0.10), wick.lightened(0.05)], [Vector3(-s * 0.62, 0.70, 0), Vector3(1.24, 0.10, 0.16), Props.WOOD_D]], 0.02))
		_body.add_child(w)
		_doors.append(w)
	var e := [] # the envelope, striped in the colours of both explorers
	for row in 8:
		var y := 3.5 + row * 0.62
		var r: float = [1.05, 1.75, 2.30, 2.60, 2.66, 2.40, 1.80, 0.95][row]
		var n := 12
		for i in n:
			var a := TAU * (i + 0.5) / n
			var c: Color = [Props.ORANGE, Color(1, 0.96, 0.86), Props.CORAL, Color(1, 0.96, 0.86)][i % 4]
			if row in [3, 4]:
				c = Props.TEAL if i % 2 else Color(1, 0.96, 0.86)
			e.append([Vector3(cos(a) * r, y, sin(a) * r), Vector3(0.62 + r * 0.16, 0.66, 0.62 + r * 0.16), c])
	e.append([Vector3(0, 8.42, 0), Vector3(1.5, 0.4, 1.5), Props.GOLD])
	e.append([Vector3(0, 2.66, 0), Vector3(2.5, 0.12, 0.12), Props.GREY_D])
	e.append([Vector3(0, 2.66, 0), Vector3(0.12, 0.12, 2.3), Props.GREY_D])
	e.append([Vector3(0, 2.86, 0), Vector3(0.44, 0.34, 0.44), Props.GREY])
	_veil = Vox.solid().duplicate()
	_top = Vox.node(e, 0.06, _veil)
	_body.add_child(_top)
	_flame = Node3D.new()
	_flame.position = Vector3(0, 3.1, 0)
	_flame.add_child(Vox.node([[Vector3(0, 0.2, 0), Vector3(0.30, 0.5, 0.30), Color(1.0, 0.62, 0.15), true], [Vector3(0, 0.45, 0), Vector3(0.16, 0.5, 0.16), Color(1.0, 0.90, 0.45), true]], 0.0))
	_body.add_child(_flame)


## Does the hot-air part hang between the camera and this phone's explorer? Not when
## that explorer is in the basket: then it is meant to be overhead.
func _in_the_way() -> bool:
	var p := level.me()
	if level.cam == null or aboard(p.who):
		return false
	var eye := level.cam.global_transform.affine_inverse()
	var here := eye * (_body.global_position + Vector3(0, 6.0, 0))
	var mine := eye * (p.global_position + Vector3(0, 1.0, 0))
	return here.z < 3.0 and here.z > mine.z - 1.5 and absf(here.x) < -mine.z * 0.75 + 4.0


func _process(delta: float) -> void:
	_clear = move_toward(_clear, 0.0 if _in_the_way() else 1.0, delta * 3.5)
	_top.visible = _clear > 0.02
	_veil.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if _clear > 0.99 else BaseMaterial3D.TRANSPARENCY_ALPHA
	_veil.albedo_color.a = _clear
	_flame.visible = _top.visible
	var up := _goal.y > _body.position.y + 0.1
	_flame.scale = Vector3.ONE * ((1.5 if up else 0.7) + sin(_t * 21.0) * 0.12)
