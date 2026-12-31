class_name Machine
extends Part
## A puzzle with rules in a Logic object. The host applies moves; both phones
## redraw from the same state. With several rounds, solving one loads the next.

var rounds: Array = []
var view_area := Rect2() ## standing here widens the camera
var view_at := Vector3.ZERO
var view_scale := 1.55
var view_pull := 0.55 ## 0 follows the player, 1 stays on the machine
var busy := 0.0
var _queued := [] ## one tap made while the last move was still running
var _line := {} ## the same for everybody: explorer -> move, first come first served


func logic() -> Logic:
	return rounds[mini(state.get("round", 0), rounds.size() - 1)]


func begin(r: Array) -> Machine:
	rounds = r
	state = {"round": 0, "s": r[0].start()}
	set_meta("first", state.duplicate(true))
	return self


func solved() -> bool:
	return state.get("round", 0) >= rounds.size()


func can(who: String, m: int) -> bool:
	if solved():
		return false
	if m < 0: # start this round over
		return state.s != logic().start()
	return (m < logic().moves() or m == 99) and logic().who(m) in ["", who]


## A button was pushed. Quick taps are remembered instead of lost.
func tap(who: String, m: int) -> void:
	if busy > 0.0:
		_line.erase(who)
		_line[who] = m
	else:
		press(who, m)


func _next_tap() -> void:
	if busy <= 0.0 and _queued.is_empty() and not _line.is_empty():
		var who: String = _line.keys()[0]
		_queued = [who, _line[who]]
		_line.erase(who)
	if busy <= 0.0 and not _queued.is_empty() and state.get("won", 0) <= state.get("round", 0):
		var q := _queued
		_queued = []
		if can(q[0], q[1]):
			press(q[0], q[1])


## Is somebody in the air above this raft or cart, in the middle of a hop?
static func hops(p: Player, ride: Node3D, room: float) -> bool:
	var d := p.global_position - ride.global_position
	return p.platform_id == "" and d.y > 0.05 and d.y < 2.5 and maxf(absf(d.x), absf(d.z)) < room


func press(who: String, m: int) -> void:
	if busy > 0.0:
		return
	if m < 0:
		level.moved(who)
		level.set_state(id, {"s": logic().start(), "m": -1})
		return
	var n := logic().step(state.s, m)
	if n.is_empty():
		level.event.rpc("refuse", id, who)
		return
	level.moved(who)
	_advance(n)


func _advance(n: Array) -> void:
	busy = move_time()
	if logic().won(n):
		var r: int = state.round + 1
		level.set_state(id, {"s": n, "won": r})
	else:
		level.set_state(id, {"s": n})


func move_time() -> float: return 0.12
## The part one uses for this move, where it isn't simply the button with its number.
func part_for(_m: int) -> Part: return null
## Where an explorer looks while using a tool from plate m.
func aim_point(_m: int) -> Vector3: return global_position
## How the companion names a tile when it gives you a tip.
func say_cell(m: int) -> String: return "tile %d" % (m + 1)
func refusal() -> String: return "That is not possible right now"
func _show(_old: Array, _instant: bool) -> void: pass
func _load_round(_instant: bool) -> void: pass
func tick(_delta: float) -> void: pass


## Host: called every physics step of its stage.
func host_tick(delta: float) -> void:
	busy = maxf(busy - delta, 0.0)
	if busy <= 0.0 and state.get("won", 0) > state.round:
		var r: int = state.won
		if r < rounds.size():
			busy = 1.2
			_queued = []
			_line.clear()
			level.set_state(id, {"round": r, "s": rounds[r].start()})
		else:
			level.set_state(id, {"round": r})
	_next_tap()


func apply(old: Dictionary, instant: bool) -> void:
	var fresh: bool = instant or old.get("round", 0) != state.round
	if fresh:
		_load_round(instant)
	_show(state.s if fresh else old.get("s", state.s), fresh)
	if not instant and state.get("won", 0) > old.get("won", 0):
		Sfx.jingle("solved", 1.6)
		Settings.buzz(50)
		for i in 4:
			Fx.sparkle(level, view_at + Vector3(randf_range(-4, 4), 1.5, randf_range(-2, 2)), Glyphs.COLORS[i], 26)
		if state.won < rounds.size():
			level.toast.emit("Solved! Part %d of %d" % [state.won + 1, rounds.size()])


func clear(n: Node) -> void:
	for c in n.get_children():
		c.queue_free()


func glide(n: Node3D, to: Vector3, time: float) -> void:
	if n.has_meta("tw") and is_instance_valid(n.get_meta("tw")):
		(n.get_meta("tw") as Tween).kill()
	var t := n.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(n, "position", to, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	n.set_meta("tw", t)
