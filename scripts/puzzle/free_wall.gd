class_name FreeWall
extends Machine
## A section of cliff that is climbed freely, one explorer at a time. The rules are
## in Cling: rough rock holds, smooth rock doesn't. The other explorer helps from
## the lookout and hits rings or bolts here with a tool that is aimed by eye.

const W := Cling.W
const HANDS := 0.95 ## the hands hold this far above the feet
const OUT := 0.34 ## distance of the body from the rock
const ROCK := Color(0.52, 0.47, 0.56)
const SLICK := Color(0.33, 0.35, 0.47)
const GRIP := Color(0.86, 0.70, 0.47)
const DOOR := {"x": Color(0.24, 0.74, 0.98), "y": Color(0.98, 0.55, 0.92)}

var part_no := 1 ## which section of the challenge this is
var _ropes: Array[Node3D] = []
var _planks := {} ## cell -> node
var _doors := {} ## mark number -> [node, colour]
var _handles: Array[Node3D] = []
var _glow: Array[Node3D] = [] ## rings round what the helper can hit


func cl() -> Cling: return rounds[0]
func climber() -> String: return cl().climber
func height() -> float: return cl().h
func left() -> float: return global_position.x - W * 0.5
func ledge() -> float: return global_position.y + cl().h


# --- Places on the wall. uv: metres from the left and from the bottom, at the hands ----

func point(uv: Vector2) -> Vector3:
	return Vector3(left() + uv.x, global_position.y + uv.y - HANDS, global_position.z + OUT)


func uv_of(p: Vector3) -> Vector2:
	return Vector2(p.x - left(), p.y + HANDS - global_position.y)


func cell_at(uv: Vector2) -> int:
	return cl().cell(Vector2i(floori(uv.x), floori(uv.y)))


func middle(i: int) -> Vector2:
	return Vector2(Cling.at(i)) + Vector2(0.5, 0.5)


func ok(uv: Vector2) -> bool:
	var i := cell_at(uv)
	return i >= 0 and uv.x > 0.2 and uv.x < W - 0.2 and cl().holds(i, state.s)


## Moves along the rock and slides along its edges instead of sticking to them.
func slide(uv: Vector2, d: Vector2) -> Vector2:
	for t: Vector2 in [d, Vector2(d.x, 0), Vector2(0, d.y)]:
		if t != Vector2.ZERO and ok(uv + t) and not _corner(uv, uv + t):
			return uv + t
	return uv


## Two patches that only touch at a corner are not connected: no slipping through.
func _corner(a: Vector2, b: Vector2) -> bool:
	if floori(a.x) == floori(b.x) or floori(a.y) == floori(b.y):
		return false
	return not ok(Vector2(b.x, a.y)) and not ok(Vector2(a.x, b.y))


## Where a leap in this direction ends, or INF when there is nothing to grab.
func leap_to(uv: Vector2, dir: Vector2) -> Vector2:
	var here := cell_at(uv)
	if here < 0:
		return Vector2.INF
	var d := Vector2i(signi(roundi(dir.x * 1.4)), 0) if absf(dir.x) > absf(dir.y) else Vector2i(0, signi(roundi(dir.y * 1.4)))
	for far in [2, 1]:
		var n := cl().cell(Cling.at(here) + d * far)
		if d != Vector2i.ZERO and n >= 0 and cl().holds(n, state.s) and (far == 1 or d.y >= 0):
			var m := middle(n)
			return Vector2(m.x if d.x else clampf(uv.x, m.x - 0.4, m.x + 0.4), m.y if d.y else clampf(uv.y, m.y - 0.4, m.y + 0.4))
	return Vector2.INF


## Can this explorer start to climb from where it stands or jumps? Only the two
## lowest rows are in reach, exactly as the rules say: neither a high jump nor a fall
## past a hold may save a rope.
func grab(who: String, feet: Vector3) -> Vector2:
	if solved() or who != climber() or absf(feet.z - global_position.z - 0.35) > 0.75:
		return Vector2.INF
	var uv := uv_of(feet)
	uv.y = maxf(uv.y, 0.6)
	for t: Vector2 in [uv, uv + Vector2(0.35, 0), uv - Vector2(0.35, 0), uv + Vector2(0, 0.6)]:
		if t.y < 1.98 and ok(t):
			return t
	return Vector2.INF


# --- Rules ------------------------------------------------------------------------------

## The state with the climber where it really is.
func now() -> Array:
	var s: Array = state.s.duplicate()
	var p: Player = level.players[climber()]
	if solved() or p.global_position.y > ledge() - 1.3 and (p.cling == null or p._over >= 0.0):
		s[0] = -2 # over the edge already
		return s
	var i := cell_at(p.grip) if p.cling == self else -1
	s[0] = cl().patch.get(i, i)
	return s


func aim_spots(who: String) -> Array:
	var out := []
	if solved() or who != cl().helper() or not level.section_open(self):
		return out
	for m in cl().marks.length():
		out.append(["%s@%d" % [id, m], mark_point(m), 0.62])
	return out


func mark_point(m: int) -> Vector3:
	var c := middle(cl().spot_of(cl().marks[m]))
	return Vector3(left() + c.x, global_position.y + c.y, global_position.z + 0.3)


## Host: the helper hit mark m.
func struck_by(who: String, _tool: String, m: int) -> void:
	if solved() or who != cl().helper():
		return
	var p: Player = level.players[climber()]
	var s: Array = state.s.duplicate()
	var here := cell_at(p.grip) if p.cling == self else -1
	s[0] = here
	var n := cl().step(s, m)
	if n.is_empty() or here >= 0 and not cl().holds(here, n):
		level.event.rpc("wrong_text", id, cl().why(state.s, m) if n.is_empty() else "Your friend hangs on it")
		return
	n[0] = -1
	level.set_state(id, {"s": n})


func _lever_near() -> int:
	var p: Player = level.players[climber()]
	if p.cling != self:
		return -1
	for k in cl().levers.length():
		if not state.s[4] >> k & 1 and middle(cl().spot_of(cl().levers[k])).distance_to(p.grip) < 1.15:
			return k
	return -1


func prompt(who: String) -> String:
	return "PULL" if who == climber() and not solved() and _lever_near() >= 0 else ""


func host_use(who: String, down: bool) -> void:
	var k := _lever_near()
	if down and who == climber() and k >= 0:
		var s: Array = state.s.duplicate()
		s[4] |= 1 << k
		level.set_state(id, {"s": s})


## Host: done as soon as the climber stands on the ledge.
func host_tick(delta: float) -> void:
	super(delta)
	if solved() or state.get("won", 0) > 0 or not level.section_open(self):
		return
	var p: Player = level.players[climber()]
	if p.cling == null and p.global_position.y > ledge() - 0.2 and p.global_position.z < global_position.z + 0.1 and absf(p.global_position.x - global_position.x) < W:
		level.set_state(id, {"won": 1})


# --- Looks --------------------------------------------------------------------------------

func _ready() -> void:
	reach = 40.0
	view_at = global_position + Vector3(0, cl().h * 0.5, 0)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash(cl().g)
	var b := []
	for i in cl().g.length():
		var c := _face(i)
		if cl().g[i] in "#xy":
			_rough(b, c, rnd)
		else:
			_smooth(b, c, rnd)
	for s: float in [-1.0, 1.0]: # the frame left and right
		var y := 0.0
		while y < cl().h:
			var t := rnd.randf_range(0.7, 1.2)
			b.append([Vector3(s * (W * 0.5 + 0.45) + rnd.randf_range(-0.1, 0.1), y + t * 0.5, 0.16), Vector3(0.95 + rnd.randf() * 0.3, t, 0.8 + rnd.randf() * 0.4), ROCK.darkened(0.18 + rnd.randf() * 0.12)])
			y += t
	for x in W + 1: # grass over the edge of the ledge
		b.append([Vector3(x - W * 0.5, cl().h - 0.10, 0.05), Vector3(0.98, 0.26, 0.34), Color(0.42, 0.72, 0.24).darkened(rnd.randf() * 0.15)])
		if rnd.randf() < 0.55:
			var d := rnd.randf_range(0.16, 0.42)
			b.append([Vector3(x - W * 0.5 + rnd.randf_range(-0.3, 0.3), cl().h - 0.22 - d * 0.5, 0.17), Vector3(0.2, d, 0.12), Color(0.36, 0.66, 0.22)])
	add_child(Vox.node(b, 0.035))
	for m in cl().marks.length():
		_mark(m)
	for i in cl().g.length():
		if cl().g[i] in "01234567":
			_planks[i] = _plank(i)
	for k in cl().levers.length():
		_handles.append(_lever(k))
	for k in 2:
		_ropes.append(_rope())


## Middle of a cell in this part's own space.
func _face(i: int, out := 0.0) -> Vector3:
	var c := middle(i)
	return Vector3(c.x - W * 0.5, c.y, out)


## Rough rock: broken blocks that stick out, with light edges to hold on to.
func _rough(b: Array, c: Vector3, r: RandomNumberGenerator) -> void:
	for q in 4:
		var s := Vector3(0.52, 0.52, 0.30 + r.randf() * 0.16)
		b.append([c + Vector3(-0.25 + (q % 2) * 0.5, -0.25 + (q / 2) * 0.5, s.z * 0.5 - 0.06), s, ROCK.lightened(r.randf() * 0.10).lerp(GRIP, 0.16)])
	for q in 2:
		var w := r.randf_range(0.34, 0.60)
		b.append([c + Vector3(r.randf_range(-0.18, 0.18), -0.22 + q * 0.46 + r.randf_range(-0.05, 0.05), 0.42), Vector3(w, 0.13, 0.20), GRIP.lightened(r.randf() * 0.12)])


## Smooth rock: one flat, dark, wet-looking slab.
func _smooth(b: Array, c: Vector3, r: RandomNumberGenerator) -> void:
	b.append([c + Vector3(0, 0, 0.02), Vector3(0.99, 0.99, 0.14), SLICK.darkened(r.randf() * 0.10)])
	if r.randf() < 0.16:
		b.append([c + Vector3(r.randf_range(-0.3, 0.3), r.randf_range(-0.2, 0.2), 0.095), Vector3(0.05, r.randf_range(0.25, 0.6), 0.03), SLICK.lightened(0.18)])


func _mark(m: int) -> void:
	var ch := cl().marks[m]
	var at := _face(cl().spot_of(ch), 0.14)
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var b := []
	if cl().kind == "bow": # a red and white ring to shoot at
		for k in 12:
			var a := TAU * k / 12.0
			b.append([Vector3(cos(a), sin(a), 0.4) * 0.44, Vector3(0.22, 0.22, 0.16), Props.CORAL if k % 2 else Color(1, 0.97, 0.9)])
		b.append([Vector3(0, 0, 0.12), Vector3(0.40, 0.40, 0.12), Color(1, 0.97, 0.9)])
		b.append([Vector3(0, 0, 0.18), Vector3(0.18, 0.18, 0.14), Props.GOLD])
	else: # a brass bolt with its sign
		b.append([Vector3(0, 0, 0.10), Vector3(0.90, 0.90, 0.16), Props.GREY_D])
		b.append([Vector3(0, 0, 0.18), Vector3(0.74, 0.74, 0.12), Props.GOLD.darkened(0.12)])
		var g := Glyphs.node("abcd".find(ch), 0.52, 0.07)
		g.position = Vector3(0, 0, 0.28)
		n.add_child(g)
	n.add_child(Vox.node(b, 0.025))
	var halo := Vox.node(_halo_boxes(), 0.0)
	halo.position.z = 0.24
	halo.visible = false
	n.add_child(halo)
	_glow.append(halo)
	if cl().shut.has(ch):
		var c: Color = DOOR[cl().shut[ch]]
		var d := Node3D.new()
		d.position = at + Vector3(0, 0, 0.32)
		for s: float in [-1.0, 1.0]:
			var w := Vox.node([[Vector3(0, 0, 0), Vector3(0.56, 1.10, 0.12), Props.WOOD.darkened(0.1)], [Vector3(0, 0.32, 0.07), Vector3(0.50, 0.12, 0.05), c, true], [Vector3(0, -0.32, 0.07), Vector3(0.50, 0.12, 0.05), c, true]], 0.02)
			w.position.x = s * 0.28
			w.set_meta("side", s)
			d.add_child(w)
		add_child(d)
		_doors[m] = d


static func _halo_boxes() -> Array:
	var b := []
	for k in 16:
		var a := TAU * k / 16.0
		b.append([Vector3(cos(a), sin(a), 0) * 0.74, Vector3(0.12, 0.12, 0.05), Color(1.0, 0.92, 0.45), true])
	return b


## A plank with the sign of its bolt. It swings out of a slot in the rock.
func _plank(i: int) -> Node3D:
	var k := "01234567".find(cl().g[i]) % 4
	var n := Node3D.new()
	n.position = _face(i, 0.0)
	var c: Color = Glyphs.COLORS[k]
	n.add_child(Vox.node([[Vector3(0, -0.22, 0.30), Vector3(0.94, 0.16, 0.52), Props.WOOD], [Vector3(0, 0.26, 0.24), Vector3(0.94, 0.14, 0.40), Props.WOOD.lightened(0.08)], [Vector3(-0.40, 0.02, 0.16), Vector3(0.12, 0.62, 0.20), Props.WOOD_D], [Vector3(0.40, 0.02, 0.16), Vector3(0.12, 0.62, 0.20), Props.WOOD_D], [Vector3(0, -0.22, 0.57), Vector3(0.94, 0.12, 0.05), c, true]], 0.02))
	var g := Glyphs.node(k, 0.34, 0.05)
	g.position = Vector3(0, 0.02, 0.14)
	n.add_child(g)
	add_child(n)
	return n


func _lever(k: int) -> Node3D:
	var c: Color = DOOR[cl().levers[k]]
	var n := Node3D.new()
	n.position = _face(cl().spot_of(cl().levers[k]), 0.46)
	n.add_child(Vox.node([[Vector3(0, 0, -0.02), Vector3(0.52, 0.52, 0.12), Props.GREY_D], [Vector3(0, 0, 0.05), Vector3(0.36, 0.36, 0.08), c, true]], 0.03))
	var arm := Node3D.new()
	arm.name = "Arm"
	arm.add_child(Vox.node([[Vector3(0, 0.26, 0.14), Vector3(0.10, 0.52, 0.10), Props.WOOD_D], [Vector3(0, 0.54, 0.14), Vector3(0.24, 0.18, 0.20), Props.GOLD]], 0.02))
	n.add_child(arm)
	add_child(n)
	return n


func _rope() -> Node3D:
	var n := Node3D.new()
	var b := []
	for k in cl().hang * 5 + 2:
		b.append([Vector3(sin(k * 0.8) * 0.02, -0.10 - k * 0.2, 0.36), Vector3(0.13, 0.19, 0.13), Color(0.95, 0.80, 0.52) if k % 2 else Color(0.80, 0.62, 0.36)])
	for k in cl().hang * 2 + 1:
		b.append([Vector3(0, -0.2 - k * 0.5, 0.36), Vector3(0.30, 0.17, 0.28), Color(0.98, 0.86, 0.60)])
	b.append([Vector3(0, 0, 0.44), Vector3(0.08, 0.08, 0.7), Props.WOOD])
	b.append([Vector3(0, 0, 0.80), Vector3(0.20, 0.05, 0.14), Props.CORAL])
	n.add_child(Vox.node(b, 0.02))
	n.visible = false
	add_child(n)
	return n


func _show(old: Array, instant: bool) -> void:
	var s: Array = state.s
	for k in 2:
		var on: bool = s[1 + k] >= 0
		var r := _ropes[k]
		if on:
			var to := _face(cl().spot_of(cl().marks[s[1 + k]]), 0.10)
			var fresh := not r.visible or r.position != to
			r.position = to
			r.visible = true
			if fresh and not instant and not old.slice(1, 3).has(s[1 + k]): # it unrolls
				r.scale = Vector3(1, 0.05, 1)
				r.create_tween().tween_property(r, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				Sfx.play("rope", 1.0, 0.0, r.global_position)
		else:
			r.visible = false
	for i: int in _planks:
		var out_ := cl().out(i, s)
		var n: Node3D = _planks[i]
		var goal := 0.0 if out_ else -0.52
		if instant:
			n.position.z = goal
		elif absf(n.position.z - goal) > 0.01:
			n.create_tween().tween_property(n, "position:z", goal, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Fx.dust(level, n.global_position + Vector3(0, 0, 0.5), 4)
	if not instant and old[3] != s[3]:
		Sfx.play("thunk", 1.0, 0.0, global_position + Vector3(0, cl().h * 0.5, 0))
	for m: int in _doors:
		var open: bool = s[4] >> cl().levers.find(cl().shut[cl().marks[m]]) & 1
		for w: Node3D in (_doors[m] as Node3D).get_children():
			var x: float = float(w.get_meta("side")) * (0.98 if open else 0.28)
			if instant:
				w.position.x = x
			else:
				w.create_tween().tween_property(w, "position:x", x, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for k in _handles.size():
		var down: bool = s[4] >> k & 1
		var arm: Node3D = _handles[k].get_node("Arm")
		if instant:
			arm.rotation.z = -2.2 if down else 0.0
		elif down and arm.rotation.z > -0.1:
			arm.create_tween().tween_property(arm, "rotation:z", -2.2, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Sfx.play("lever_on", 1.0, 0.0, arm.global_position)


## The helper sees a glow round everything that can be hit now.
func _process(_delta: float) -> void:
	var mine: bool = level.started and not solved() and level.active == cl().helper() and level.section_open(self)
	for m in _glow.size():
		var ch := cl().marks[m]
		var free: bool = not cl().shut.has(ch) or state.s[4] >> cl().levers.find(cl().shut[ch]) & 1
		_glow[m].visible = mine and free and state.s[1] != m and state.s[2] != m
		_glow[m].rotation.z += _delta * 0.7
