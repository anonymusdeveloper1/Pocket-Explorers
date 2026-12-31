class_name Team
extends Trail
## A challenge for four. Rusty, Coral, Cobalt and Violet are all there, and each is a part of its own, with its own colour:
## who one plays is what one picked in the camp. Up to four phones play it, and whoever has no player is played by the AI, on the
## phone of the host. When a friend is lost nobody waits: an AI steps in, until they are back.

const MOST := 3 ## so many moves the AIs make between them after your last one, then they wait for you

var bots: Array[String] = [] ## played by the AI here
var mates: Array[TeamMate] = []
var ahead := 0 ## host: moves of the AIs since a person made one
var _in := {} ## host: the phones that have built the level


func crew() -> Array: return TeamLogic.FOUR


## The explorers that are played by people.
func people() -> Array:
	return crew().filter(func(w): return offline or Net.lobby.claims.get(w, 0) > 0)


## Whose phone moves it: that of the player, or that of the host.
func peer_of(who: String) -> int: return maxi(Net.lobby.claims.get(who, 1), 1)
func is_mine(who: String) -> bool: return offline or peer_of(who) == Net.my_id()


## The next one who is played by a person, or simply the next one.
func other(who: String) -> String:
	for w: String in people():
		if w != who:
			return w
	return others(who)[0]


func has_boss() -> bool: return parts.has("pack_boss")
func robots() -> Array: return crew().filter(func(w): return not w in people())
func taken_over() -> bool: return people().any(func(w): return w in bots)


func _init() -> void:
	for w: String in crew():
		hearts[w] = HEARTS


func _ready() -> void:
	ai = "" # there may be three, and each knows by itself what to do
	super()
	if offline or not Net.is_host():
		return
	for who: String in robots():
		_mate(who)
	_all_in()


func _came_in(peer: int) -> void:
	_in[peer] = true
	if not started:
		_all_in()
		return
	_begin.rpc_id(peer, _all_states(), _spots(), stage, clock) # the others play on meanwhile
	if done:
		_finish.rpc_id(peer, clock)


## Host: it begins when every phone has built the level.
func _all_in() -> void:
	if not started and Net.guests().all(func(id): return _in.has(id)):
		_begin.rpc(_all_states(), _spots(), stage, clock)


func _spots() -> Dictionary: return crew().reduce(func(all, w): all[w] = players[w].global_position; return all, {})


func _mate(who: String) -> void:
	if who in bots:
		return
	var m := TeamMate.new()
	m.level = self
	m.who = who
	bots.append(who)
	mates.append(m)
	_count()
	add_child(m)


func _count() -> void:
	for i in mates.size():
		mates[i].nth = i


## Host. "": the friend who just came plays their explorer from now on. Else the AI steps in for a friend who is lost.
func set_ai(who: String) -> void:
	if who != "":
		_let_loose(players[who])
		players[who].local = true
		if not players[who].seated(): # who rides goes on riding
			players[who].teleport(players[who].safe_point)
		_mate(who)
		_all_in() # perhaps the others have only waited for this one
		return
	for m: TeamMate in mates.duplicate():
		if m.who in people():
			var p: Player = players[m.who]
			if p.holding != "":
				_sync_part(p.holding, {"by": ""})
			p.local = false
			p._net_seen = false
			p.move = Vector2.ZERO
			bots.erase(m.who)
			mates.erase(m)
			m.queue_free()
	_count()


func moved(who: String) -> void:
	ahead = ahead + 1 if who in bots else 0


func _think_anew() -> void:
	ahead = 0
	for m in mates:
		m.reset()


## A lane of their own for each through a gate, which is a bit more than two explorers wide.
func lane(who: String) -> float: return _in_row(who) * 0.4


func spawn(s: int, who: String) -> Vector3:
	var r: Array = rooms[mini(s, 2)]
	var gz: int = 0 if s == 0 else rooms[s - 1][2]
	var i := crew().find(who)
	return Vector3(r[0] + (3.0 if i < 2 else 1.6), 1.0, gz + (0.9 if i % 2 == 0 else -0.9))


## The last gate has a handle for each.
func close_room(k: int, z0: int, z1: int, h := 5) -> void:
	super(k, z0, z1, h)
	if k == 2:
		var at: Vector3 = parts.gate_2.global_position - Vector3(3.5, 0, 0)
		for i in 4:
			var id := "h%d" % (i + 1)
			var z: float = [-2.9, 2.9, -5.1, 5.1][i]
			if i < 2:
				parts[id].position.z = at.z + z
				parts[id].state.only = crew()[i]
				parts[id].get_meta("first").only = crew()[i]
			else:
				add_part(Lever.new(), id, Vector3(at.x, 1, at.z + z), {"by": "", "locked": true, "only": crew()[i]})
			_whose(parts[id], crew()[i], 1.75)


## The head of whoever it belongs to, over a button or a handle: the colour alone says too little to some.
func _whose(p: Part, who: String, y: float) -> void:
	var n := Node3D.new()
	n.position.y = y
	p.add_child(n)
	Glyphs.row(n, [who + "_face"], 0.56)


## All four look into the camera.
func _end_facing(who: String) -> float: return end_yaw + 0.15 + 0.1 * _in_row(who)
func handle_of(who: String) -> Part: return parts["h%d" % (crew().find(who) + 1)]
func _all(test: Callable) -> bool: return players.values().all(test)


func _rules(delta: float) -> void:
	var g: Part = parts["gate_%d" % stage]
	if not g.state.open and solved(stage):
		if stage < 2:
			set_state(g.id, {"open": true})
		else:
			var hs := crew().map(handle_of)
			if hs[0].state.locked:
				for h: Part in hs:
					set_state(h.id, {"locked": false})
			_handles = _handles + delta if hs.all(func(h): return h.held()) else 0.0
			if _handles > 0.8:
				set_state(g.id, {"open": true})
	if g.state.open:
		var x: float = rooms[stage][1] + 1.6
		if _all(func(p: Player): return p.global_position.x > x):
			if stage < 2:
				next_stage()
			else:
				finish()


func objective(who: String) -> String:
	if parts["gate_%d" % mini(stage, 2)].state.open:
		return "Go through the gate, all four"
	if stage == 2 and solved(2):
		return "Everybody holds the handle in their colour"
	return task(stage, who)
