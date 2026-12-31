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
	if m is TossField and _with_me(m):
		return await _toss(m)
	if m is YearField and _with_me(m):
		return await _lake(m)
	if me().seated():
		if not me().seat is Glider and me().seat != null: # on a bridge of light it only has to wait
			await _my_move(m) if m else null
		return true
	return m != null and _with_me(m) and await _my_move(m)


## The lake of the seasons. It walks as soon as its path is there, and rings when nobody is over the water any more.
func _lake(m: YearField) -> bool:
	if m.finished():
		return not m.solved()
	var key: Array = [m.state.round] + m.state.s
	if key != _seen:
		_seen = key
		_since = level.clock
		_blocked = 0.0
	var s: Array = m.state.s.duplicate()
	var t := _token
	var same := func() -> bool: return t == _token and key == [m.state.round] + m.state.s and not m.finished()
	var way := await _think(m.y(), s)
	if not same.call():
		return true
	var mv: int = await _next(m.y(), s, way)
	if mv < 0 or not same.call():
		return true
	var long := level.clock - _since
	if mv < 8: # a bell or a lifebuoy
		if long < (1.9 if state_is_new(m) else 0.9) + 0.3 * nth or mv < 4 and m.on_the_way() and long < 7.0:
			return true
		var q := m.part_for(mv) as Knob
		if flat(me().global_position, q.global_position) > q.reach - 0.12:
			if not await go(q.global_position.x, q.global_position.z, q.reach - 0.2, 3.0) and not await walk(q.global_position.x, q.global_position.z, q.reach - 0.12):
				return true
		if same.call() and q.prompt(who) != "":
			me().facing = atan2(q.global_position.x - me().global_position.x, q.global_position.z - me().global_position.z)
			_use(q.id)
			await wait_for(func(): return not same.call(), 0.8)
		return true
	if long < 0.35 + 0.22 * nth:
		return true
	var to := (mv - 8) % YearLogic.NODES
	var i := m.y().path_between(s[TeamLogic.FOUR.find(who)], to)
	if i < 0 or not m.there(m.y().cfg.path[i][0]): # the new season is still on its way
		return true
	for p: Vector3 in m.way(me().global_position, to, TeamLogic.FOUR.find(who)):
		if not await go(p.x, p.z, 0.4, 5.0) or flat(me().global_position, p) > 0.7:
			break
	return true


## Has nobody done anything yet in this round?
func state_is_new(m: YearField) -> bool: return m.state.s == m.y().start()


## The baby penguin. It takes it, turns, throws and catches when its turn comes, and stands in the ring of whoever looks another
## way than it would itself.
func _toss(m: TossField) -> bool:
	if m.solved():
		return false
	if m.busy > 0.0 or m.state.get("won", 0) > m.state.round or me().seated() and me().seat == null:
		return true
	var key: Array = [m.state.round] + m.state.s
	if key != _seen: # the last throw has just landed
		_seen = key
		_since = level.clock
	var t := _token
	var way := await _think(m.t(), m.state.s.duplicate())
	if t != _token or key != [m.state.round] + m.state.s or m.solved():
		return true
	var job := m.job(who, way)
	var held := m.holds()
	if held != "" and not held in team.bots and m.stand_in(team.bots, way) != "":
		job = ["stand", m.ring()] if m.stand_in(team.bots, way) == who else ["wait"]
	var long := level.clock - _since
	match job[0]:
		"grab":
			if long < 1.6: # everybody shall see the ice first
				return true
			var at := m.mound.global_position
			if flat(me().global_position, at) < 1.6 or await walk(at.x, at.z + 1.25, 0.6) or await walk(at.x + 1.25, at.z, 0.6) or await walk(at.x - 1.25, at.z, 0.6):
				if key == [m.state.round] + m.state.s and m.mound.prompt(who) != "":
					_use(m.mound.id)
		"down":
			if long > 2.4:
				say("From here it does not get home. We start again!", "again%d" % level.stage)
				level._stand(who)
		"turn":
			if long > 0.7:
				level._change(who, m.id, TossField.TURN + job[1])
		"throw":
			if long > 1.1:
				_use(me().seat.id) if me().seat else null
		"stand":
			var c: int = job[1]
			if m.live[TeamLogic.FOUR.find(who)] != c or flat(me().global_position, m.stand_at(c)) > 0.6:
				if not await walk(m.stand_at(c).x, m.stand_at(c).z, 0.35):
					_hop_out(m)
		"aside":
			var q := m.asides[TeamLogic.FOUR.find(who)].global_position
			await walk(q.x, q.z, 0.6)
		_:
			var by: String = m.t().who(way[0]) if not way.is_empty() and way[0] >= 8 else ""
			if by == who and long > 3.0:
				say("Stand in the ring, please!", "ring%d.%d" % [level.stage, m.state.round])
			elif by in team.people() and long > 1.2 and way[0] >= 8:
				_your_turn()
	return true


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
	var there := await walk(to.x, to.z, 0.5 if q in m.asides else 0.35)
	if not there:
		_hop_out(m)
	return there


## Wedged in between two bushes or holes: a hop onto the next free place.
func _hop_out(m: GridField) -> void:
	if not m.shut_in(me().global_position) or me().seated():
		return
	Fx.dust(level, me().global_position, 14)
	me().teleport(m.nearest_open(me().global_position) + Vector3(0, 0.05, 0))
	Fx.dust(level, me().global_position, 14)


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
	if (m is GridField or m is BeamField or m is YearField) and _with_me(m): # there everybody has a place of their own
		return
	if flat(me().global_position, p) < (8.0 if m and _with_me(m) else 4.2):
		return
	var side := Vector3(-1.9, 0, 0).rotated(Vector3.UP, (nth - 1) * 0.9)
	var at := p + side
	if not nav.is_point_solid(_cell(at.x, at.z)):
		await walk(at.x, at.z, 0.8)
