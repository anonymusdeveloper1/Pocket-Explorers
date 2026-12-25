class_name Pack
extends Part
## A fight: animals that come in waves as soon as both explorers are in the area.
## It ends when all of them have run away. If both explorers are down, it starts
## again from the first wave.

var area := Rect2()
var waves: Array = [] ## of lists of creature ids
var call_ := "Drive the animals away together!"
var won_ := "They run away. Well done!"
var calls: Array = [] ## what is said when wave n comes, "" for call_
var may_start := Callable() ## says when the fight may begin; without it, when both have a tool
var props: Array = [] ## parts that go back to their first state when the fight starts again
var start_at: Array = [] ## where Orange and Coral stand then
var _wait := 0.0


func active() -> bool: return state.on and not state.done
func foes() -> Array:
	return waves[mini(state.wave, waves.size() - 1)].map(func(id): return level.parts[id]) if state.on else []


func _inside(p: Player) -> bool:
	return area.has_point(Vector2(p.global_position.x, p.global_position.z)) and absf(p.global_position.y - global_position.y) < 3.0


## Host, every physics step of its stage.
func host_step(delta: float) -> void:
	if state.done:
		return
	if not state.on:
		if level.players.values().all(_inside) and (may_start.call() if may_start.is_valid() else level.players.values().all(func(p): return p.gear != "")):
			level.set_state(id, {"on": true, "wave": 0})
			_wave()
		return
	for c: Creature in foes():
		c.host_step(delta)
	if foes().all(func(c): return c.over()):
		_wait += delta
		if _wait > 1.2:
			_wait = 0.0
			if state.wave + 1 < waves.size():
				level.set_state(id, {"wave": state.wave + 1})
				_wave()
			else:
				level.set_state(id, {"done": true})
				for i: String in props: # nothing to be kept away from any more
					if level.parts[i] is Fence:
						level.set_state(i, {"up": false})
				level.heal_all()


func _wave() -> void:
	_wait = 0.0
	for c: Creature in foes():
		c.wake()


func again() -> void:
	for w: Array in waves:
		for i: String in w:
			var c: Part = level.parts[i]
			level.set_state(i, c.get_meta("first").duplicate(true) if c is Boss else {"mode": "away"})
	for i: String in props:
		level.set_state(i, level.parts[i].get_meta("first").duplicate(true))
	level.set_state(id, {"on": false, "wave": 0})


func apply(old: Dictionary, instant: bool) -> void:
	if instant:
		return
	if state.done and not old.get("done", false):
		Sfx.jingle("solved", 1.6)
		level.toast.emit(won_)
	elif state.on and (not old.get("on", false) or old.get("wave", 0) != state.wave):
		level.toast.emit(calls[state.wave] if calls.size() > state.wave and calls[state.wave] != "" else call_)
		var first: Part = level.parts[waves[state.wave][0]]
		if not (first is StormEagle or first is Boss): # those make their own entrance
			Sfx.play("growl" if state.wave == 0 else "roar", 0.8, 4.0, level.parts[waves[state.wave][0]].spot)
