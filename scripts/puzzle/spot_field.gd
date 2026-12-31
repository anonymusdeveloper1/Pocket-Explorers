class_name SpotField
extends GridField
## A field on which four only have to stand in the right places (MeadowLogic.Places). Every phone sees at once where everybody
## is (`live`). For the rules only what the host says counts: a place is taken as soon as somebody stays there for a moment.

const CALM := 0.35 ## seconds until a place is taken
const HOLD := 0.8 ## and so long everything has to be right

var mounts := {} ## who carries -> Shoulders
var _stay := [0.0, 0.0, 0.0, 0.0]
var _right := 0.0


func l() -> MeadowLogic.Places: return logic() as MeadowLogic.Places
func gw() -> int: return l().w
func gh() -> int: return l().h
func is_open(c: int) -> bool: return l().open_(c)
func most_cells() -> int: return rounds.reduce(func(m, r): return maxi(m, r.many()), 0)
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


func _ready() -> void:
	for r: MeadowLogic.Places in rounds:
		r.answers() # now, and not in the middle of the game
	super()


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
