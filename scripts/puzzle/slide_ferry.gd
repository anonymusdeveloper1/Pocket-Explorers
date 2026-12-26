class_name SlideFerry
extends Machine
## Both ride this raft. It slides until a rock stops it. Orange has the east and
## west buttons, Coral north and south.

const CELL := 2.57 ## seven cells fit exactly between the two banks
const NAMES := ["EAST", "WEST", "NORTH", "SOUTH"]
const WAYS := [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]

var land := Vector3.ZERO ## far bank, where a fall returns you once this is solved
var _raft: AnimatableBody3D
var _rails: Array[CollisionShape3D] = []


func _ready() -> void:
	_raft = AnimatableBody3D.new()
	_raft.sync_to_physics = false
	_raft.set_meta("platform", id)
	_raft.collision_layer = Level.THIN # it holds explorers, but its unseen railing is never in the way of the camera
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(CELL, 0.3, CELL)
	cs.shape = bx
	cs.position.y = -0.15
	_raft.add_child(cs)
	var b := []
	for i in 5:
		b.append([Vector3((i - 2) * 0.5, -0.12, 0), Vector3(0.48, 0.22, CELL - 0.15), Color(0.86, 0.47, 0.20).darkened((i % 2) * 0.1)])
	for s: float in [-1.0, 1.0]:
		b.append([Vector3(s * 1.24, -0.06, 0), Vector3(0.14, 0.32, CELL), Props.GOLD])
		b.append([Vector3(0, -0.06, s * 1.24), Vector3(CELL, 0.32, 0.14), Props.GOLD])
	_raft.add_child(Vox.node(b, 0.03))
	for k in 4: # railing that is only solid away from the docks
		var r := CollisionShape3D.new()
		var rb := BoxShape3D.new()
		rb.size = Vector3(0.1, 3.0, CELL) if k < 2 else Vector3(CELL, 3.0, 0.1)
		r.shape = rb
		r.position = [Vector3(1.35, 1.5, 0), Vector3(-1.35, 1.5, 0), Vector3(0, 1.5, -1.35), Vector3(0, 1.5, 1.35)][k]
		_raft.add_child(r)
		_rails.append(r)
	add_child(_raft)
	_raft.position = cell_pos(state.s)
	Hum.on(_raft, "loop_water", 3.0, 5.0, "place")
	for m in 4:
		var kn := Knob.new()
		kn.machine = self
		kn.index = m
		kn.small = true
		kn.label = NAMES[m]
		kn.way = WAYS[m]
		kn.only = "orange" if m < 2 else "coral"
		level.add_part(kn, "%s_%d" % [id, m], [Vector3(1.0, 0, 0), Vector3(-1.0, 0, 0), Vector3(0, 0, -1.0), Vector3(0, 0, 1.0)][m], {}, _raft)


func platform() -> Node3D: return _raft


func cell_pos(s: Array) -> Vector3:
	return Vector3((s[0] + 0.5) * CELL, 0, (s[1] + 0.5) * CELL)


## Properly on the raft, not with one foot on the bank.
func aboard(who: String) -> bool:
	var d: Vector3 = level.players[who].global_position - _raft.global_position
	return level.players[who].platform_id == id and maxf(absf(d.x), absf(d.z)) < 1.08


func press(who: String, m: int) -> void:
	if busy > 0.0:
		return
	if not (aboard("orange") and aboard("coral")):
		if level.players.values().all(func(p: Player): return aboard(p.who) or hops(p, _raft, 1.08)): # it sets off when both stand again
			_queued = [who, m]
			return
		if state.s != logic().start():
			busy = 2.0
			level.set_state(id, {"s": logic().start()}) # go back for the friend
		else:
			level.event.rpc("say", id, "The raft waits until both are aboard")
		return
	var n := logic().step(state.s, m)
	if n.is_empty():
		level.event.rpc("refuse", id, who)
		return
	_advance(n)


func refusal() -> String: return "Blocked on that side"
func move_time() -> float: return 0.35 + 0.9


func _show(old: Array, instant: bool) -> void:
	if state.get("won", 0) > 0:
		for p: Player in level.players.values():
			p.safe_point = land
	var to := cell_pos(state.s)
	if instant:
		_raft.position = to
		_raft.reset_physics_interpolation()
	elif to != cell_pos(old):
		glide(_raft, to, 0.35 + to.distance_to(cell_pos(old)) * 0.055)
		Sfx.play("splash_small", 0.9, 4.0, _raft.global_position)
		Fx.splash(level, _raft.global_position + Vector3(0, -1.2, 0))


func _physics_process(_delta: float) -> void:
	var home := cell_pos(rounds[0].start())
	var goal := cell_pos([rounds[0].cfg.to.x, rounds[0].cfg.to.y])
	var here := _raft.position
	_rails[0].disabled = here.distance_to(goal) < 0.2
	_rails[1].disabled = here.distance_to(home) < 0.2
