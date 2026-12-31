class_name TeamMate
extends Companion
## One of up to three AIs in a challenge for four. It thinks like the companion for two, but knows that there are others:
## all of them together are never more than a few moves ahead of the people, and only the first one talks.

var nth := 0 ## the how manieth AI
var team: Team


## The people are followed and waited for, not the other AIs.
func you() -> Player: return level.players[level.active]


func _ready() -> void:
	team = level
	super()


func say(t: String, once := "") -> void:
	if nth == 0:
		super(t, once)


func _live() -> void:
	while is_inside_tree() and not level.started: # the phones of the friends are still building
		await tick()
	say("We three do our part. You do yours!" if team.bots.size() == 3 else "I do my part. You do yours!", "hello")
	while is_inside_tree() and not level.done:
		if level.stage != _stage:
			_stage = level.stage
			_fresh()
		if not await _duty() and not await _my_part():
			await _follow()
		if is_inside_tree():
			await tick()


func _duty() -> bool:
	var k := level.stage
	var gate: Part = level.parts["gate_%d" % k]
	var at := gate.global_position
	if gate.state.open:
		release()
		var gone: bool = team.people().any(func(w): return level.players[w].global_position.x > at.x - 3.0)
		if gone and me().global_position.x < at.x + 2.7:
			await walk(at.x - 1.8, at.z + team.lane(who), 0.5)
			await go(at.x + 2.7, at.z + team.lane(who), 0.4)
			await go(at.x + 3.6 + 0.6 * nth, at.z + team.lane(who) * 3.0, 0.4) # room for the next one
			return true
		return gone
	if k == 2 and level.solved(2):
		var h := team.handle_of(who)
		if not h.state.get("locked", false) and me().holding != h.id and flat(you().global_position, h.global_position) < 14.0:
			say("Everybody takes the handle in their colour!", "handles")
			await hold(h.id)
		return true
	return false


func _my_part() -> bool:
	if _idle() or me().holding != "":
		return me().seated()
	var m := _machine()
	if m is FrogPond and _with_me(m) and not await _rides(m):
		return true
	if me().seated():
		if not me().seat is Glider and me().seat != null: # on a bridge of light it only has to wait
			await _my_move(m) if m else null
		return true
	return m != null and _with_me(m) and await _my_move(m)


## Gets on the frog as soon as the people are there. True when all four sit.
func _rides(m: FrogPond) -> bool:
	var s: Saddle = m.saddles[TeamLogic.FOUR.find(who)]
	if me().seat == null and s.prompt(who) == "RIDE":
		await nap(0.4 * nth)
		if await walk(s.global_position.x, s.global_position.z, 0.6) and s.prompt(who) == "RIDE":
			_use(s.id)
			await wait_for(func(): return me().seat == s, 1.0)
	if not m.aboard() and me().seat:
		say("All four have to sit on the frog!", "ride%d" % level.stage)
	return m.aboard()


## Goes to a place where one only has to stand, and off somebody's shoulders first if need be.
func _stand_at(q: Spot) -> bool:
	var m: SpotField = q.machine
	if me().seated():
		level._stand(who)
		return true
	var to := q.global_position
	if q in m.asides and not nav.is_point_solid(_cell(to.x, to.z)):
		return await walk(to.x, to.z, 0.5)
	return await walk(to.x, to.z, 0.35)


## Up onto the shoulders of somebody who may still be walking.
func _climb_on(s: Shoulders) -> bool:
	for i in 4:
		var to := s.global_position
		if flat(me().global_position, to) < 1.4 or await walk(to.x, to.z + 0.8, 0.7):
			if s.prompt(who) != "" and flat(me().global_position, s.global_position) < 1.6:
				_use(s.id)
				return true
		await tick()
	return false


## A seat is used where one sits. On the leaf the AIs hop over to where they want to sit.
func press(id: String, still := Callable()) -> bool:
	if level.parts[id] is Spot:
		return await _stand_at(level.parts[id])
	if level.parts[id] is Shoulders:
		return await _climb_on(level.parts[id])
	if level.parts[id] is Pier: # one stands on it
		var at := pos(id)
		if not await walk(at.x, at.z, 0.6) or still.is_valid() and not still.call() or level.parts[id].prompt(who) == "":
			return false
		_use(id)
		return true
	var s := level.parts[id] as Seat
	if s == null:
		return await super(id, still)
	if s is Stool and not me().seated():
		var leaf: LeafFloor = s.machine
		var at := leaf.rim(s.slot)
		if not await walk(at.x, at.z, 1.2):
			return false
	if still.is_valid() and not still.call():
		return false
	if s is Stool:
		level._change(who, s.machine.id, (s as Stool).leaf().move_of(who, s.slot))
	else:
		_use(id)
	return true


## One after the other, or three would press at the same moment.
func _calm(key: Array) -> bool:
	return super(key) and level.clock - _since > PACE + 0.45 * nth


## Its next move. It waits when the next step belongs to somebody else, and when the people have something to do meanwhile
## and the AIs are far enough ahead.
func _next(l: Logic, s: Array, way: Array) -> int:
	if way.is_empty():
		return -1
	if way[0] == -1:
		say("I see no way from here. Press start over, then we try again", "stuck%s" % [s])
		return -1
	var i := l.early(s, way, who)
	if i < 0:
		if team.people().any(func(w): return l.early(s, way, w) >= 0):
			_your_turn()
		return await _other_way(l, s, way.size())
	if team.ahead >= Team.MOST and team.people().any(func(w): return l.early(s, way, w) >= 0):
		_your_turn()
		return -1
	return way[i]


## Not all in one place: each on its own side of you.
func _follow() -> void:
	if me().holding != "" or me().seated():
		return
	var p := you().global_position
	var m := _machine()
	if (m is SpotField or m is BeamField) and _with_me(m): # there everybody has a place of their own
		return
	if flat(me().global_position, p) < (8.0 if m and _with_me(m) else 4.2):
		return
	var side := Vector3(-1.9, 0, 0).rotated(Vector3.UP, (nth - 1) * 0.9)
	var at := p + side
	if not nav.is_point_solid(_cell(at.x, at.z)):
		await walk(at.x, at.z, 0.8)
