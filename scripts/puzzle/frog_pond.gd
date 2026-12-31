class_name FrogPond
extends Machine
## A pond that four cross on the back of a giant frog (LagoonLogic.Frog). Lily pads, logs, reeds and fireflies stand on the cells
## of a grid. The way of the frog is worked out on every phone from the last move, so nothing is sent for it.

const CELL := 2.6
const RED := Color(1.0, 0.24, 0.18)
const PAD := 0.13 ## so high over the water it stands
const TIME := [0.62, 0.80, 0.42, 0.72] ## seconds for each of its moves
const NO := ["There is nothing to land on right ahead", "There is nothing to land on two ahead", "", "Nothing in front of its tongue"]

var rig: FrogRig
var pike: PikeRig
var saddles: Array[Saddle] = []
var _seats: Node3D ## the cushions on its back
var _base: Node3D
var _pads := {} ## cell -> lily pad
var _logs: Array[Node3D] = []
var _flies: Array[Node3D] = []
var _next: Node3D ## the red ring on the cell where the pike comes up next
var _tongue: MeshInstance3D
var _tip := Vector3.INF ## where the tongue is going
var _lick := 1.0 ## 0 to 1: out and back in
var _caught: Node3D ## what hangs on it
var _acts := [] ## what the frog still has to do: [kind, from, to, yaw before, yaw after, seconds]
var _t := 0.0 ## how far it is with the first of them, 0 to 1
var _at := Vector3.ZERO
var _yaw := 0.0
var _pose := "sit"
var _fish := [Vector3.INF, 0.0] ## where the pike is, and where it looks
var _fish_path := [] ## [from, to, seconds so far, seconds it waits first]
var _snap := -1.0 ## the pike leaps out of the water, 0 to 1
var _idle := 3.0
var _done := 0.0 ## host: for so long it has sat at the far shore
var _solid: CollisionShape3D ## at the far shore nobody walks through it


func l() -> LagoonLogic.Frog: return logic() as LagoonLogic.Frog


func begin(r: Array) -> Machine:
	super(r)
	state.merge({"m": -1, "cell": state.s[0], "bit": false, "n": 0})
	set_meta("first", state.duplicate(true))
	return self


## The middle of a cell, as high as the frog stands there. Every round lies in the middle of the pond.
func at(c: int) -> Vector3:
	return Vector3((c % l().w - (l().w - 1) * 0.5) * CELL, level.terrain.water_y - global_position.y + PAD, (c / l().w - (l().h - 1) * 0.5) * CELL)


func cell_world(c: int) -> Vector3: return to_global(at(c))
static func yaw_of(dir: int) -> float: return PI * 0.5 - dir * PI * 0.5
## At the first pad, right at the shore: there one gets on and off.
func home() -> bool: return state.s[0] == logic().cfg.first and _acts.is_empty() and state.get("won", 0) <= state.round
func aboard() -> bool: return saddles.all(func(s): return s.by() != "")
## Where the frog sits when all is done, and where its riders get off.
func dock() -> Vector3: return global_position + Vector3(9.9, 1.0 - global_position.y, 0)
func ashore(i: int) -> Vector3: return dock() + Vector3(2.2, 0.0, [-0.75, 0.75, -2.0, 2.0][i])


func _ready() -> void:
	_base = Node3D.new()
	add_child(_base)
	rig = FrogRig.new()
	add_child(rig)
	_seats = Node3D.new()
	_seats.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_seats)
	var b := []
	for i in 4:
		var c := Props.who_color(TeamLogic.FOUR[i])
		var p: Vector3 = FrogRig.BACK[i]
		b.append_array([[p + Vector3(0, -0.02, 0), Vector3(0.60, 0.12, 0.62), c], [p + Vector3(0, 0.05, 0), Vector3(0.44, 0.06, 0.46), c.lightened(0.25)], [p + Vector3(0, 0.06, -0.30), Vector3(0.60, 0.22, 0.10), c.darkened(0.15)]])
	b.append_array([[Vector3(0, 0.54, -0.15), Vector3(1.40, 0.05, 1.62), Props.WOOD], [Vector3(0, 0.30, 0.26), Vector3(1.46, 0.50, 0.12), Props.WOOD_D], [Vector3(0, 0.30, -0.60), Vector3(1.46, 0.50, 0.12), Props.WOOD_D]])
	_seats.add_child(Vox.node(b, 0.03))
	var b_ := body(Vector3(1.9, 1.7, 2.4), Vector3.ZERO)
	b_.global_position = dock() + Vector3(0, 0.85, 0)
	b_.rotation.y = PI * 0.5
	_solid = b_.get_child(0)
	_solid.disabled = true
	_tongue = Vox.node([[Vector3(0, 0, 0.5), Vector3(0.20, 0.12, 1.0), Color(0.98, 0.45, 0.55)]], 0.02)
	_tongue.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_tongue.visible = false
	add_child(_tongue)
	_next = Vox.node([[Vector3(-0.95, 0, 0), Vector3(0.16, 0.08, 1.7), RED], [Vector3(0.95, 0, 0), Vector3(0.16, 0.08, 1.7), RED], [Vector3(0, 0, -0.95), Vector3(1.7, 0.08, 0.16), RED], [Vector3(0, 0, 0.95), Vector3(1.7, 0.08, 0.16), RED]], 0.02, Vox.glow(RED, 1.8))
	_next.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_next)
	if rounds.any(func(r): return r.pike):
		pike = PikeRig.new()
		pike.size = 1.15
		add_child(pike)





# --- What stands in the pond -------------------------------------------------------------------------

static func pad_boxes(col: Color, size := 2.15) -> Array:
	var s := size
	return [[Vector3(0, -0.06, 0), Vector3(s, 0.12, s * 0.62), col], [Vector3(0, -0.06, 0), Vector3(s * 0.62, 0.12, s), col], [Vector3(0, -0.055, 0), Vector3(s * 0.84, 0.12, s * 0.84), col.lightened(0.05)],
		[Vector3(0, 0.0, 0), Vector3(s * 0.90, 0.02, 0.07), col.lightened(0.22)], [Vector3(0, 0.0, 0), Vector3(0.07, 0.02, s * 0.90), col.lightened(0.22)], [Vector3(0, 0.0, 0), Vector3(0.34, 0.03, 0.34), col.lightened(0.30)]]


static func flower_boxes() -> Array:
	var b := pad_boxes(Color(0.93, 0.55, 0.72), 2.0)
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(cos(a), 0, sin(a))
		b.append([p * 1.02 + Vector3(0, 0.10, 0), Vector3(0.46, 0.34, 0.46), Color(1.0, 0.72, 0.84) if i % 2 else Color(1.0, 0.86, 0.92)])
		b.append([p * 1.16 + Vector3(0, 0.30, 0), Vector3(0.28, 0.20, 0.28), Color(1.0, 0.90, 0.95)])
	b.append([Vector3(0, 0.03, 0), Vector3(0.80, 0.04, 0.80), Props.GOLD, true])
	return b


static func log_boxes() -> Array:
	var b := []
	for i in 3:
		var z := (i - 1) * 0.62
		b.append([Vector3(0, -0.14, z), Vector3(2.05 - 0.16 * (i % 2), 0.34, 0.56), Props.WOOD.darkened(0.06 * (i % 2)), false, "wood"])
		for s: float in [-1.0, 1.0]:
			b.append([Vector3(s * (1.02 - 0.08 * (i % 2)), -0.14, z), Vector3(0.06, 0.26, 0.44), Color(0.93, 0.76, 0.50)])
	for x: float in [-0.62, 0.62]:
		b.append([Vector3(x, 0.03, 0), Vector3(0.14, 0.06, 1.86), Color(0.90, 0.80, 0.58)])
	return b


static func reed_boxes(seed_: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var b := []
	for i in 9:
		var p := Vector3(r.randf_range(-0.72, 0.72), 0, r.randf_range(-0.72, 0.72))
		var h := r.randf_range(1.5, 2.5)
		b.append([p + Vector3(0, h * 0.5 - 0.4, 0), Vector3(0.11, h, 0.11), Color(0.36, 0.58, 0.22).lightened(r.randf() * 0.14)])
		if i % 2 == 0:
			b.append([p + Vector3(0, h - 0.30, 0), Vector3(0.22, 0.52, 0.22), Color(0.45, 0.25, 0.14)])
	b.append([Vector3(0, -0.10, 0), Vector3(1.7, 0.20, 1.6), Color(0.40, 0.34, 0.26)])
	return b


static func fly_node() -> Node3D:
	var n := Node3D.new()
	n.add_child(Vox.node([[Vector3.ZERO, Vector3(0.30, 0.26, 0.38), Color(1.0, 0.92, 0.45)]], 0.02, Vox.glow(Color(1.0, 0.88, 0.35), 3.0)))
	n.add_child(Vox.node([[Vector3(0, 0.02, 0.24), Vector3(0.22, 0.20, 0.14), Color(0.25, 0.20, 0.30)], [Vector3(0.24, 0.16, 0), Vector3(0.30, 0.03, 0.20), Color(0.92, 0.97, 1.0)], [Vector3(-0.24, 0.16, 0), Vector3(0.30, 0.03, 0.20), Color(0.92, 0.97, 1.0)]], 0.01))
	n.add_child(Props.light(Vector3.ZERO, Color(1.0, 0.86, 0.40), 1.6, 3.6))
	return n


func _load_round(instant: bool) -> void:
	for n: Node3D in _pads.values() + _logs: # the old ones go under
		if instant:
			n.queue_free()
		else:
			var t := n.create_tween()
			t.tween_property(n, "position:y", n.position.y - 1.2, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			t.tween_callback(n.queue_free)
	clear(_base)
	_pads = {}
	_logs.clear()
	_flies.clear()
	var g: Dictionary = l().cfg
	for c: int in g.pad:
		_pads[c] = _rise(Vox.node(flower_boxes() if c == g.goal else pad_boxes(Color(0.33, 0.68, 0.30) if c % 3 else Color(0.42, 0.74, 0.32)), 0.03), at(c), instant)
	for i in l().logs:
		_logs.append(_rise(Vox.node(log_boxes(), 0.03), at(state.s[3 + i]), instant))
	for c: int in g.reed:
		_rise(Vox.node(reed_boxes(c * 7 + 3), 0.02), at(c), instant, _base)
	for c: int in g.fly:
		var n := fly_node()
		n.position = at(c) + Vector3(0, 1.25, 0)
		_base.add_child(n)
		_flies.append(n)
	if not g.pike.is_empty(): # its way: small bubbles between the cells
		var b := []
		for i in g.pike.size():
			var p := at(g.pike[i])
			var q := at(g.pike[(i + 1) % g.pike.size()])
			for k: float in [0.42, 0.5, 0.58]:
				b.append([p.lerp(q, k) + Vector3(0, -PAD + 0.03, 0), Vector3(0.13, 0.05, 0.13), Color(0.80, 0.97, 1.0)])
		_base.add_child(Vox.node(b, 0.0))


func _rise(n: Node3D, to: Vector3, instant: bool, over: Node3D = self) -> Node3D:
	n.position = to
	over.add_child(n)
	if not instant:
		n.position.y -= 1.2
		n.create_tween().tween_property(n, "position:y", to.y, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return n


# --- Moves ----------------------------------------------------------------------------------------------

func press(who: String, m: int) -> void:
	if busy > 0.0 or m < 0 or solved():
		return
	if not aboard():
		level.event.rpc("wrong_text", id, "All four have to sit on the frog")
		return
	var t := l().tried(state.s, m)
	if t.is_empty():
		level.event.rpc("wrong_text", id, NO[m])
		return
	level.moved(who)
	var bit := l().bitten(t)
	var n := l().step(state.s, m)
	busy = TIME[m] + (0.35 if pike else 0.0) + (2.1 if bit else 0.0)
	var patch := {"s": n, "m": m, "cell": t[0], "bit": bit, "n": state.n + 1}
	if l().won(n):
		patch.won = state.round + 1
		busy += 0.7
	level.set_state(id, patch)


func host_tick(delta: float) -> void:
	super(delta)
	_done = _done + delta if solved() else 0.0
	if _done > 1.5:
		for s in saddles:
			if s.by() != "":
				level.set_state(s.id, {"by": ""})


func _show(old: Array, instant: bool) -> void:
	var s: Array = state.s
	var g: Dictionary = l().cfg
	if instant: # a new round, or somebody has just come in
		_acts.clear()
		_t = 0.0
		for i in _flies.size():
			_flies[i].visible = not (int(s[2]) >> i & 1)
		var to := dock() if solved() else cell_world(s[0])
		var yaw := PI * 0.5 if solved() else yaw_of(s[1])
		if _at == Vector3.ZERO or state.get("n", 0) == 0:
			_at = to
			_yaw = yaw
			rig.place(to, yaw, "sit")
		elif _at.distance_to(to) > 0.1: # over to the first pad of the next round, or to the shore
			_acts.append(["leap", _at, to, _yaw, yaw, 1.1])
		var f := l().snout(s)
		_fish = [cell_world(f) if f >= 0 else Vector3.INF, 0.0]
		_fish_path = []
		if f >= 0 and pike:
			_fish[1] = _toward(f, l().snout(s, 1))
			pike.place(_deep(_fish[0]), _fish[1], "swim")
		_mark()
		return
	var a := cell_world(old[0])
	var b := cell_world(state.cell)
	var y0 := yaw_of(old[1])
	match int(state.m):
		0, 1:
			_acts.append(["hop" if state.m == 0 else "leap", a, b, y0, y0, TIME[state.m]])
		2:
			_acts.append(["turn", a, a, y0, y0 - PI * 0.5, TIME[2]])
			y0 -= PI * 0.5
		3:
			_acts.append(["lick", a, a, y0, y0, TIME[3]])
			var got := l().lick(old)
			_caught = null
			if got and got[0] == "fly":
				_caught = _flies[got[1]]
				_tip = _caught.global_position
			elif got:
				_caught = _logs[got[1]]
				_tip = cell_world(old[3 + got[1]]) + Vector3(0, 0.1, 0)
			_lick = 0.0
	if state.bit:
		_acts.append(["fright", b, b, y0, y0, 0.5])
		_acts.append(["leap", b, cell_world(s[0]), y0, yaw_of(s[1]), 1.1])
	if pike and not g.pike.is_empty():
		var f0 := l().snout(old)
		var f1 := l().snout(s)
		_fish_path = [cell_world(f0), cell_world(f1), 0.0, TIME[state.m] * 0.75, _toward(f0, f1), bool(state.bit)]


func _toward(from: int, to: int) -> float:
	var d := at(to) - at(from)
	return atan2(d.x, d.z)


## Its back shows above the water, but under a pad or a log it dives.
func _deep(p: Vector3) -> Vector3:
	var under := 0.0
	for n: Node3D in _pads.values() + _logs:
		under = maxf(under, 1.0 - smoothstep(1.5, 2.5, Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length()))
	return Vector3(p.x, level.terrain.water_y - 0.46 - under * 0.80, p.z)


## The red ring lies where the pike comes up after the next move.
func _mark() -> void:
	var f := l().snout(state.s, 1)
	_next.visible = f >= 0 and not solved()
	if _next.visible:
		_next.position = at(f) + Vector3(0, 0.04, 0)


# --- Every picture ----------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_frog(delta)
	_tongue_out(delta)
	_swim(delta)
	var now := Time.get_ticks_msec() * 0.001
	for i in _flies.size():
		if _flies[i] != _caught or _lick >= 1.0:
			_flies[i].position = at(l().cfg.fly[i]) + Vector3(sin(now * 1.3 + i * 2.0) * 0.16, 1.25 + sin(now * 2.1 + i) * 0.12, cos(now * 1.1 + i) * 0.16)
	_next.scale = Vector3.ONE * (1.0 + 0.06 * sin(now * 5.0))


func _frog(delta: float) -> void:
	var up := 0.0
	if _acts.is_empty():
		_idle -= delta
		if _idle < 0.0:
			_idle = randf_range(3.0, 7.0)
			rig.knock("squash", -0.8)
			rig.knock("head", -1.6)
			Sfx.play("frog_croak", randf_range(0.94, 1.06), -5.0, _at)
		_pose = "sit"
	else:
		var a: Array = _acts[0]
		if _t == 0.0 and a[0] in ["hop", "leap"]:
			rig.knock("squash", -3.0)
			Sfx.play("leap", 0.62 if a[0] == "leap" else 0.74, 0.0, _at)
			Sfx.play("frog_hup", 0.94 if a[0] == "leap" else 1.08, 2.0, _at)
		_t = minf(_t + delta / a[5], 1.0)
		var flies: bool = a[0] in ["hop", "leap"]
		var k := smoothstep(0.0, 1.0, clampf((_t - 0.14) / 0.78, 0.0, 1.0)) if flies else smoothstep(0.0, 1.0, _t)
		_at = (a[1] as Vector3).lerp(a[2], k)
		_yaw = lerp_angle(a[3], a[4], k)
		if flies:
			var high: float = 1.25 if a[0] == "hop" else 1.7 + a[1].distance_to(a[2]) * 0.06
			up = sin(k * PI) * high
			_pose = "crouch" if _t < 0.14 else ("up" if k < 0.55 else "down")
		elif a[0] == "turn":
			up = sin(_t * PI) * 0.28
			_pose = "sit"
		else:
			_pose = a[0]
		if _t >= 1.0:
			_acts.pop_front()
			_t = 0.0
			if flies or a[0] == "turn":
				_lands(a[2], 1.0 if flies else 0.4)
			if _acts.is_empty():
				_mark()
	_solid.set_deferred("disabled", not (solved() and _acts.is_empty()))
	rig.step(delta, _at + Vector3(0, up, 0), _yaw, _pose, 2.4 if _pose in ["up", "down", "crouch"] else 1.4)
	_seats.global_transform = Transform3D(rig.lies("Root"), rig.at_bone("Root"))


## The pad goes down under it and comes up again, and the water splashes.
func _lands(p: Vector3, hard: float) -> void:
	rig.thump(0.55 * hard)
	if p.y > level.terrain.water_y + 0.3: # on the shore
		Fx.dust(level, p, 14)
		Sfx.play("land", 0.7, 2.0, p)
		return
	Fx.ring(level, Vector3(p.x, level.terrain.water_y + 0.05, p.z), Color(0.85, 0.97, 1.0, 0.8), 2.6 * hard + 0.6, 0.7)
	if hard > 0.5:
		Fx.splash(level, Vector3(p.x, level.terrain.water_y, p.z))
		Sfx.play("splash", 1.25, -5.0, p)
	for n: Node3D in _pads.values() + _logs:
		if Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length() < 0.8:
			var y := level.terrain.water_y - global_position.y + PAD
			var t := n.create_tween()
			t.tween_property(n, "position:y", y - 0.12 * hard, 0.10)
			t.tween_property(n, "position:y", y, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _tongue_out(delta: float) -> void:
	_tongue.visible = _lick < 1.0
	if _lick >= 1.0:
		return
	if _lick == 0.0:
		Sfx.play("frog_tongue", 1.0, 2.0, _at)
	var before := _lick
	_lick = minf(_lick + delta / TIME[3], 1.0)
	var from := rig.mouth()
	var out := smoothstep(0.10, 0.32, _lick) * (1.0 - smoothstep(0.45, 0.92, _lick))
	var is_log := _caught in _logs
	var to := _tip
	if is_log and _lick > 0.4: # it comes along until it lies where it has to
		var there := to_global(at(state.s[3 + _logs.find(_caught)]))
		to = _tip.lerp(there + Vector3(0, 0.1, 0), smoothstep(0.4, 0.92, _lick))
		_caught.global_position = to - Vector3(0, 0.1, 0)
		out = 1.0 if _lick < 0.9 else 0.0
	var tip := from.lerp(to, out)
	var d := tip - from
	if d.length() > 0.05:
		_tongue.global_transform = Transform3D(Basis.looking_at(-d.normalized(), Vector3.UP), from).scaled_local(Vector3(1, 1, d.length()))
	if before < 0.34 and _lick >= 0.34:
		Sfx.play("chime" if not is_log else "crate", 1.2, -4.0, _tip)
		if not is_log and _caught:
			Fx.sparkle(level, _tip, Color(1.0, 0.88, 0.4))
	if not is_log and _caught and _lick > 0.34:
		_caught.global_position = tip
		_caught.scale = Vector3.ONE * lerpf(1.0, 0.4, smoothstep(0.4, 0.9, _lick))
	if _lick >= 1.0:
		if is_log:
			_caught.global_position = to_global(at(state.s[3 + _logs.find(_caught)]))
		elif _caught:
			_caught.visible = false
			_caught.scale = Vector3.ONE
			rig.thump(0.4)
			Sfx.play("frog_gulp", 1.0, 2.0, _at)
		_caught = null


func _swim(delta: float) -> void:
	if pike == null:
		return
	pike.visible = _fish[0] != Vector3.INF
	if not pike.visible:
		return
	var pose := "swim"
	var p := _deep(_fish[0])
	if not _fish_path.is_empty():
		_fish_path[2] += delta
		var k := smoothstep(0.0, 1.0, clampf((_fish_path[2] - _fish_path[3]) / 0.5, 0.0, 1.0))
		_fish[0] = (_fish_path[0] as Vector3).lerp(_fish_path[1], k)
		_fish[1] = _fish_path[4]
		p = _deep(_fish[0])
		if k > 0.0:
			_next.visible = _next.visible and k < 0.6
		if k >= 1.0:
			if _fish_path[5]:
				_snap = 0.0
				Sfx.play("splash", 0.9, 3.0, p)
				Sfx.play("croc_snap", 1.1, 3.0, p)
				Fx.splash(level, Vector3(p.x, level.terrain.water_y, p.z))
			_fish_path = []
			if _acts.is_empty():
				_mark()
	if _snap >= 0.0: # up beside the frog with its mouth open, and back down
		_snap += delta / 1.0
		p += Vector3(sin(_fish[1] + PI * 0.5), 0, cos(_fish[1] + PI * 0.5)) * 1.25 + Vector3(0, sin(clampf(_snap, 0.0, 1.0) * PI) * 2.0, 0)
		pose = "jump" if _snap < 0.5 else "dive"
		if _snap >= 1.0:
			_snap = -1.0
			Fx.splash(level, Vector3(p.x, level.terrain.water_y, p.z))
			Sfx.play("splash", 1.0, 0.0, p)
	pike.step(delta, p, _fish[1], pose, 2.0)
