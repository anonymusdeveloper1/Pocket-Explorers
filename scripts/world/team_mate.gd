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
		return false
	var m := _machine()
	return m != null and _with_me(m) and await _my_move(m)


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
	if me().holding != "":
		return
	var p := you().global_position
	var m := _machine()
	if flat(me().global_position, p) < (8.0 if m and _with_me(m) else 4.2):
		return
	var side := Vector3(-1.9, 0, 0).rotated(Vector3.UP, (nth - 1) * 0.9)
	var at := p + side
	if not nav.is_point_solid(_cell(at.x, at.z)):
		await walk(at.x, at.z, 0.8)
