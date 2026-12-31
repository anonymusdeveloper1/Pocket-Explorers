class_name Level
extends Node3D
## Shared framework for every challenge: players, puzzle state sync, stages,
## recovery, ping and camera. A challenge extends this and fills in the rest.

signal objective_changed
signal stage_changed(stage: int)
signal finished(seconds: float)
signal pinged(who: String, pos: Vector3)
signal toast(text: String)
signal spoke(who: String, text: String)
signal read_sign(id: String) ## on this phone only

const STAGES := 3
const SOLID := 1 ## collision layer of everything you can see and bump into
const UNSEEN := 4 ## layer of the invisible walls; the camera looks through them
const THIN := 8 ## posts and other slim things: solid, but the camera ignores them
const BUMP := SOLID | UNSEEN | THIN ## everything that stops an explorer
const BEAST := 16 ## bodies of animals: they stop explorers and nothing else

var world_seed := 0
var offline := false ## a level without a room: the tutorial, and automated checks
var ai := "" ## explorer played by the companion, if any
var companion: Companion
var terrain: Terrain
var players := {}
var parts := {}
var stage := 0
var clock := 0.0
var started := false
var done := false
var cam: Camera3D
var eye: Eye ## the same camera, for everything that wants to know what it shows
var cam_yaw := 0.0 ## how far the finger has turned it to the side...
var cam_tilt := 0.0 ## ...and up or down
var active := "orange"
var rng := RandomNumberGenerator.new()
var use_at := Vector3.ZERO ## where the explorer stood when pressing the button
var notes := {} ## boards this explorer has read, by stage
var _building := 0 ## stage that new parts belong to
var _shake := 0.0
var _tick := 0.0
var _hint := ""
var _walls: StaticBody3D
var end_yaw := 0.85 ## direction of the camera for the victory picture
var _aim_since := 0.0
var _aim_drag := 0.0
var _aim_moved := 0.0 ## seconds for which a target close to the aiming point still draws the look a little...
var _aim_way := Vector2.ZERO ## ...and how the thumb moves meanwhile, in radians a second
var locked := "" ## target under the aiming point
var locked_at := Vector3.ZERO
var five: HighFive ## the two can clap hands, null where that would only disturb
var pals: Array[Pal] = [] ## an animal to pet, one for every stage
var _treads := [Vector4(0, -1000, 0, 0), Vector4(0, -1000, 0, 0)] ## where the two press the grass down


func _ready() -> void:
	name = "Level"
	active = "orange" if offline else part_of(Net.my_id()) # the parts already ask for it when they are built
	rng.seed = world_seed
	terrain = Terrain.new()
	add_child(terrain)
	_build()
	_fence_in()
	_building = -1
	_note_things()
	for w: String in crew():
		var h := Rescue.new()
		h.of = w
		add_part(h, "rescue_" + w, Vector3.ZERO)
	if playful():
		_toys()
	_solidify()
	_settle_plants()
	for id: String in parts:
		parts[id].apply({}, true)
	_slippery()
	for who: String in crew():
		var p := Player.new()
		p.who = who
		p.level = self
		p.position = spawn(0, who)
		p.local = is_mine(who)
		players[who] = p
		add_child(p)
		p.fell.connect(_on_fell)
	eye = Eye.new(self)
	cam = eye
	add_child(cam)
	cam.make_current()
	eye.snap()
	add_child(Pace.new())
	if offline or ai != "":
		started = true
		if ai != "":
			companion = Companion.new()
			companion.level = self
			companion.who = ai
			add_child(companion)
	elif not Net.is_host():
		_loaded.rpc_id(1)


# --- To override --------------------------------------------------------------

func title() -> String:
	return ""


func _build() -> void:
	pass


func _rules(_delta: float) -> void:
	pass


func spawn(_stage: int, _who: String) -> Vector3:
	return Vector3.ZERO


func objective(_who: String) -> String:
	return ""


func stage_parts(s: int) -> Array:
	return parts.keys().filter(func(id): return parts[id].get_meta("stage", -1) == s)


## A more direct nudge, shown behind the compass.
func hint(who: String) -> String:
	return objective(who)


## Height below which an explorer has fallen in at this spot.
func fall_y(_p: Vector3) -> float:
	return terrain.water_y - 0.55


## Are there things here that are only for fun: clapping hands and petting animals?
func playful() -> bool: return true


## Reason why a weight may not go on a socket yet, or "".
func refuse_place(_w: Weight, _s: Socket) -> String:
	return ""


## Where the two stand for the victory picture.
func victory_spot(mid: Vector3) -> Vector3:
	var g: Part = parts.get("gate_2", parts.get("gate_c"))
	for far: float in [5.0, 4.5, 4.0, 3.5, 3.0] if g else []: # a few steps beyond the last gate, so that no pillar is in the way
		var at := Vector3(maxf(mid.x, g.global_position.x + far), mid.y, clampf(mid.z, g.global_position.z - 1.0, g.global_position.z + 1.0))
		if [Vector2(-1.2, 0), Vector2(1.2, 0), Vector2(0, -1.2), Vector2(0, 1.2), Vector2.ZERO].all(func(q: Vector2): return not is_nan(walk_height(at.x + q.x, at.z + q.y))):
			return at
	return mid


## Something special when the challenge is complete.
func finish_look() -> void:
	pass


# --- Helpers ------------------------------------------------------------------

func me() -> Player:
	return players[active]


## Who is in this challenge: the two parts "orange" and "coral", or in a challenge for four all figures (Team).
func crew() -> Array: return ["orange", "coral"]
func others(who: String) -> Array: return crew().filter(func(w): return w != who)
## The part a phone plays.
func part_of(peer: int) -> String: return Net.character_of(peer)
## Does this phone move this explorer?
func is_mine(who: String) -> bool: return offline or who == ai or part_of(Net.my_id()) == who
## Is there a fight at the end?
func has_boss() -> bool: return true
## The parts that the AI plays.
func robots() -> Array: return [ai] if ai != "" else []
## Host: does the friend who just came play one of them from now on?
func taken_over() -> bool: return ai != ""
## Host: somebody has made a move in a puzzle.
func moved(_who: String) -> void: pass


func other(who: String) -> String:
	return "coral" if who == "orange" else "orange"


func friend() -> Player:
	return players[other(active)]


func peer_of(who: String) -> int:
	return Net.lobby.claims.get(who, 0)


func linked() -> bool:
	return started and not offline and not multiplayer.get_peers().is_empty()


func is_host() -> bool:
	return offline or Net.is_host()


func add_part(p: Part, id: String, pos: Vector3, first := {}, parent: Node = null) -> Part:
	if p is Machine: # keeps the state it was given in begin()
		first = p.state
	p.setup(self, id, pos, first)
	p.set_meta("stage", _building)
	parts[id] = p
	(parent if parent else self).add_child(p)
	return p


func add_weight(id: String, shape: String, pos: Vector3) -> void:
	var w := Weight.new()
	w.shape = shape
	var pad := Props.pad(Props.shape_color(shape).darkened(0.2))
	pad.position = pos
	add_child(pad)
	add_part(w, id, pos + Vector3(0, 0.08, 0), {"at": "pad", "by": "", "on": "", "pos": pos})


func add_socket(id: String, shape: String, pos: Vector3) -> void:
	var s := Socket.new()
	s.shape = shape
	add_part(s, id, pos, {"filled": ""})


func platform_node(id: String) -> Node3D:
	var base := id.get_slice("#", 0)
	if id == "" or not parts.has(base):
		return null
	return parts[base].platform_n(int(id.get_slice("#", 1))) if "#" in id else parts[base].platform()


## The scale or numbered plate at this spot that still has room.
func rest_near(p: Vector3) -> Part:
	var best: Part = null
	var best_d := 1.75
	for part: Part in parts.values():
		if (part is Slot and part.room()) or part is Machines.Scale:
			var d := part.global_position - p
			var flat := Vector2(d.x, d.z).length()
			if flat < best_d and absf(d.y) < 0.9:
				best = part
				best_d = flat
	return best


var sign_near := "" ## a sign next to you that is closed, set by the display


func board_near() -> Board:
	var best: Board = null
	var best_d := 2.7
	for part: Part in parts.values():
		if part is Board and not part.has_meta("gone"):
			var d := part.global_position.distance_to(me().global_position)
			if d < best_d:
				best = part
				best_d = d
	return best


func machine_near() -> Machine:
	if me().mount or fighting():
		return null
	var p := me().global_position
	for part: Part in parts.values():
		if part is Machine and not part.solved() and (part as Machine).view_area.has_point(Vector2(p.x, p.z)) and absf(p.y - part.global_position.y) < 3.0:
			return part
	return null


func open_socket_near(p: Vector3) -> Socket:
	for part: Part in parts.values():
		if part is Socket and part.state.get("filled", "") == "":
			var d := part.global_position - p
			if Vector2(d.x, d.z).length() < 1.7 and absf(d.y) < 0.8:
				return part
	return null


## Host: a friend joined and plays on from where the companion stands, or the
## companion steps in for a friend who left.
func set_ai(who: String) -> void:
	if companion:
		companion.queue_free()
		companion = null
		if players[ai].holding != "":
			_sync_part(players[ai].holding, {"by": ""})
		players[ai].keep_tool(false)
		if players[ai].aim_on: # it was just aiming
			players[ai].end_aim(false)
		players[ai].local = false
		players[ai]._net_seen = false
		players[ai].move = Vector2.ZERO
	ai = who
	if who != "":
		players[who].local = true
		players[who].teleport(players[who].safe_point)
		_rides_back()
		started = true
		companion = Companion.new()
		companion.level = self
		companion.who = who
		add_child(companion)


## Host: the friend dropped out. Free whatever they were using.
func friend_gone() -> void:
	_let_loose(friend())


func _let_loose(p: Player) -> void:
	if p.cling:
		p.take_hold(null, Vector2.ZERO)
	p.keep_tool(false)
	if p.aim_on: # who aims can't walk, and nobody is left to let go
		p.end_aim(false)
	if p.down:
		hearts[p.who] = HEARTS
	p.down = false
	if p.carrying != "":
		_sync_part(p.carrying, {"at": "pad", "by": ""})
	if p.holding != "":
		_sync_part(p.holding, {"by": ""})


## Invisible wall, so no puzzle can be skipped by climbing or jumping around.
func barrier(x0: float, z0: float, x1: float, z1: float, y0 := -3.0) -> void:
	_unseen(Vector3(x0, y0, z0), Vector3(x1, y0 + 24.0, z1))


func _unseen(from: Vector3, to: Vector3) -> void:
	if _walls == null:
		_walls = StaticBody3D.new()
		_walls.name = "Barriers"
		_walls.collision_layer = UNSEEN
		add_child(_walls)
	var b := BoxShape3D.new()
	b.size = to - from
	var c := CollisionShape3D.new()
	c.shape = b
	c.position = (from + to) * 0.5
	_walls.add_child(c)


# --- The edge of the map ---------------------------------------------------------------------

const SHORE := 3 ## so many metres beyond the way a low stone in the water may be stood on
const BEYOND := 9 ## and so far all other ground there is shut

var _extra: Array[Rect2i] = []
var _way := {} ## every square metre that belongs to the way
var _lost := {} ## who -> seconds spent somewhere else
var _gap := {} ## who -> where they got stuck between two things
var _brought := -99.0 ## when this phone's explorer last asked to be brought back


## Ground that belongs to the way although `walk_height` does not know it: ledges, terraces, stone paths.
func way(x0: int, z0: int, x1: int, z1: int) -> void:
	_extra.append(Rect2i(x0, z0, x1 - x0, z1 - z0))


func on_way(at: Vector3) -> bool: return _way.has(Vector2i(floori(at.x), floori(at.z)))


## Is the way less than `far` metres from here?
func near_way(at: Vector3, far := SHORE) -> bool:
	var c := Vector2i(floori(at.x), floori(at.z))
	for dx in range(-far, far + 1):
		for dz in range(-far, far + 1):
			if _way.has(c + Vector2i(dx, dz)):
				return true
	return false


## The ground on which the challenge happens: everything flat that hangs together with a starting place or
## with something to use.
func _find_way() -> void:
	var may := {}
	for c: Vector2i in terrain.cols:
		if not is_nan(walk_height(c.x + 0.5, c.y + 0.5)) or _extra.any(func(r: Rect2i): return r.has_point(c)):
			may[c] = true
	var queue: Array[Vector2i] = []
	for k in STAGES:
		for who: String in crew():
			var s := spawn(k, who)
			queue.append(Vector2i(floori(s.x), floori(s.z)))
	for p: Part in parts.values():
		if not p is Machine and not p is Creature:
			queue.append(Vector2i(floori(p.global_position.x), floori(p.global_position.z)))
	for r in _extra:
		queue.append(r.position)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		if _way.has(c) or not may.has(c):
			continue
		_way[c] = true
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				queue.append(c + Vector2i(dx, dz))


## Nobody leaves the map: the air over all ground beside the way is shut by unseen walls. Water stays open, who
## falls in comes back.
func _fence_in() -> void:
	_find_way()
	var far := {} # metres from the way
	var queue := _way.keys()
	var top := 0.0
	for c: Vector2i in queue:
		far[c] = 0
		top = maxf(top, terrain.height(c.x + 0.5, c.y + 0.5))
	var i := 0
	while i < queue.size():
		var c: Vector2i = queue[i]
		i += 1
		if far[c] < BEYOND:
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					var d := c + Vector2i(dx, dz)
					if not far.has(d):
						far[d] = far[c] + 1
						queue.append(d)
	var shut := {}
	for c: Vector2i in far:
		if far[c] == 0 or not terrain.cols.has(c):
			continue
		var h: float = terrain.cols[c][0]
		if h > terrain.water_y and not (h <= 1.0 and far[c] < SHORE and top < 2.0) and not stays_open(c):
			shut[c] = true
	var keys := shut.keys()
	keys.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for c: Vector2i in keys: # as few and as large walls as possible
		if not shut.has(c):
			continue
		var w := 1
		while shut.has(c + Vector2i(w, 0)):
			w += 1
		var d := 1
		while range(w).all(func(k): return shut.has(c + Vector2i(k, d))):
			d += 1
		for a in w:
			for b in d:
				shut.erase(c + Vector2i(a, b))
		_unseen(Vector3(c.x, -4.0, c.y), Vector3(c.x + w, top + 26.0, c.y + d))


## Ground beside the way over which something else has to pass, like a boss.
func stays_open(_c: Vector2i) -> bool: return false


## Every step: whoever got somewhere else after all is brought back, and so is who is stuck between two things.
func _stray(delta: float) -> void:
	for p: Player in players.values():
		if not p.local or p.mount or p.cling or p.seated() or p.platform_id != "" or p.frozen:
			_lost[p.who] = 0.0
			continue
		if fmod(clock, 0.25) >= delta:
			continue
		var off := p.is_on_floor() and not (near_way(p.global_position) or _on_part(p))
		if p.wedged():
			off = true
			if not _gap.has(p.who):
				_gap[p.who] = p.global_position
		elif p.global_position.distance_to(_gap.get(p.who, Vector3.INF)) < 0.8: # what holds them may move a little, like a sleeping snail
			continue
		else:
			_gap.erase(p.who)
		_lost[p.who] = float(_lost.get(p.who, 0.0)) + 0.25 if off else 0.0
		if _lost[p.who] > 1.4:
			_lost[p.who] = 0.0
			_gap.erase(p.who)
			if OS.is_debug_build():
				print("STRAY %s at %s, back to %s" % [p.who, p.global_position.snappedf(0.1), p.safe_point.snappedf(0.1)])
			_put_back(p.who, p.safe_point)


## Does this explorer stand on something of a puzzle, like a stone in a pond?
func _on_part(p: Player) -> bool:
	for i in p.get_slide_collision_count():
		var hit := p.get_slide_collision(i)
		for j in hit.get_collision_count():
			var n := hit.get_collider(j) as Node
			while n and n != self and hit.get_normal(j).y > 0.7:
				if n is Part:
					return true
				n = n.get_parent()
	return false


## You are stuck: back to the last safe place, and if that did not help to where this stage begins.
func bring_back() -> void:
	var p := me()
	if done or p.down:
		return
	if p.seat: # it only gets them down, and only where they may get off
		stand_up()
		return
	var at := p.safe_point
	if clock - _brought < 25.0 or at.distance_to(p.global_position) < 2.0:
		at = _begin_at(active)
	_brought = clock
	if p.aim_on:
		_raise.rpc(active, false, false)
	if p.tool_on:
		keep_tool(active, false)
	if p.mount: # both hang on it, so they begin this part of the wall again
		_wall_again.rpc(p.mount.id)
		return
	if p.cling:
		hold_wall(active, null, Vector2.ZERO)
	_put_back(active, at)


## Where an explorer can begin again now: where the fight or the stage begins. What both have crossed already, a wall, a
## raft or the door of a boss, takes nobody over a second time, so from then on it is where the friend is.
func _begin_at(who: String) -> Vector3:
	var k := pack()
	var i := 0 if who == "orange" else 1
	if k:
		return k.start_at[i] if not k.start_at.is_empty() else Vector3(k.area.position.x + 1.6, k.global_position.y + 0.05, k.area.get_center().y + 0.9 - 1.8 * i)
	var g: Part = parts.get("gate_%d" % stage, parts.get("gate_" + "abc"[clampi(stage, 0, 2)]))
	if g and g.state.get("open", false) or stage == 2 and (puzzle_done(2) or solved(2)):
		return players[other(who)].safe_point
	return spawn(stage, who)


@rpc("any_peer", "call_local", "reliable")
func _wall_again(id: String) -> void:
	if is_host() and parts.get(id) is Crag:
		(parts[id] as Crag).again()


func _put_back(who: String, at: Vector3) -> void:
	var p: Player = players[who]
	var was := p.global_position
	p.teleport(at + Vector3(0, 0.7, 0), false)
	_back.rpc(who, was, at)


@rpc("any_peer", "call_local", "reliable")
func _back(who: String, was: Vector3, at: Vector3) -> void:
	Fx.sparkle(self, was + Vector3(0, 0.9, 0), Props.who_color(who), 20)
	Fx.sparkle(self, at + Vector3(0, 0.9, 0), Props.who_color(who), 26)
	Fx.ring(self, at + Vector3(0, 0.06, 0), Props.who_color(who), 2.2)
	Sfx.play("chime", 1.1, -3.0, at)
	_empty_hands(who)


## Host: what somebody carried goes back to its place, and a lever they held springs back.
func _empty_hands(who: String) -> void:
	var p: Player = players[who]
	if not p.local:
		p._net_seen = false
	if is_host():
		if p.carrying != "":
			set_state(p.carrying, {"at": "pad", "by": ""})
		if p.holding != "":
			set_state(p.holding, {"by": ""})
		_rides_back()


## Host: a ride that somebody has left goes back to where it is boarded.
func _rides_back() -> void:
	for id: String in RIDES:
		if rides_out(id):
			set_state(id, {"s": (parts[id] as Machine).logic().start()})


## Raft and carts, whose buttons are on board: from the bank nobody can call them.
const RIDES := ["raft", "carts"]


func rides_out(id: String) -> bool:
	var m := parts.get(id) as Machine
	return m != null and m.state.get("won", 0) <= m.state.round and not m.solved() and m.state.s != m.logic().start()


## Makes every decoration solid that stands where explorers walk, from the boxes
## it is built of. Parts of a puzzle look after themselves.
func _solidify() -> void:
	var thick := StaticBody3D.new()
	thick.name = "Decorations"
	add_child(thick)
	var thin := StaticBody3D.new()
	thin.name = "Posts"
	thin.collision_layer = THIN
	thin.set_meta("slip", true)
	add_child(thin)
	var frames := StaticBody3D.new() # of the machines
	frames.name = "Frames"
	frames.set_meta("slip", true)
	add_child(frames)
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		var frame := n.get_parent() is Machine and not (n.get_parent() is Crag or n.get_parent() is SlideFerry or n.get_parent() is Machines.TwinCarts or n.get_parent() is Machines.Canal or n.get_parent() is Machines2.StoneField)
		if m == null or not m.has_meta("boxes") or n.has_meta("optional") or _in_part(n) and not frame:
			continue
		var g := _place_of(n)
		if frame: # the fixed frame of a machine; low tiles stay walkable
			for b: Array in m.get_meta("boxes"):
				_solid_from([b], g, thick if n.get_parent() is FreeWall else frames, thin, 0.62) # on a cliff one climbs over them
		elif n is MeshInstance3D:
			_solid_from(m.get_meta("boxes"), g, thick, thin)
		else:
			for at: Transform3D in n.get_meta("places", []):
				_solid_from(m.get_meta("boxes"), g * at, thick, thin)


## Nobody stands on signs, buttons, levers, machines, animals or posts: whoever lands there slides off again
## (Player._slips). From a button one could otherwise jump on top of a whole puzzle. What carries somebody stays as it is.
func _slippery() -> void:
	for p: Part in parts.values():
		if not (p is Knob or p is Lever or p is Board or p is GearStand or p is GearPad or p is Machine) or p is Crag or p is FreeWall: # animals are all slopes, one would only get caught between them
			continue
		for b: Node in p.find_children("*", "CollisionObject3D", true, false):
			if not b.has_meta("platform") and not b.has_meta("carries"):
				b.set_meta("slip", true)


## Is this place well above a floor on which one can walk?
func over_floor(at: Vector3) -> bool:
	var y := NAN
	for d: Vector2 in [Vector2.ZERO, Vector2(1.0, 0), Vector2(-1.0, 0), Vector2(0, 1.0), Vector2(0, -1.0)]:
		var h := walk_height(at.x + d.x, at.z + d.y)
		if not is_nan(h) and h <= at.y + 0.1:
			y = h if is_nan(y) else maxf(y, h)
	return not is_nan(y) and at.y - y > 0.35


var settled := false ## bushes and stones are sorted out


## Bushes and stones are scattered by chance. Each one stays, and is solid, only where
## the free ground around it still hangs together; otherwise it is taken away. Nobody
## should have to squeeze past a bush to get to a button.
func _settle_plants() -> void:
	for i in 2: # the solid shapes of the level have to be known first
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	var free := {} # half-metre cell -> does an explorer fit there
	var keep: Array[Vector3] = [] # x, metres, z: round everything you use, the ground is clear
	for p: Part in parts.values():
		keep.append(Vector3(p.global_position.x, 2.8 if p is Gate else 1.3, p.global_position.z))
	for k in 3:
		for who: String in players:
			var at := spawn(k, who)
			keep.append(Vector3(at.x, 1.3, at.z))
	for n: Node in find_children("*", "MultiMeshInstance3D", true, false):
		if not n.has_meta("optional"):
			continue
		var m: Mesh = n.multimesh.mesh
		var g := _place_of(n)
		var all: Array = n.get_meta("places")
		var stay := all.filter(func(at: Transform3D): return not _in_thing(m, g * at) and _leaves_way(m, g * at, free, keep))
		for at: Transform3D in stay:
			_solid_from(m.get_meta("boxes"), g * at, get_node("Decorations"), get_node("Posts"))
			var whole: AABB = g * at * m.get_aabb() # what comes next does not grow into it
			whole = whole.grow(-minf(whole.size.x, minf(whole.size.y, whole.size.z)) * 0.25)
			_things.get_or_add(Vector2i(floori(whole.get_center().x / 4.0), floori(whole.get_center().z / 4.0)), []).append(whole)
		if stay.size() < all.size():
			n.multimesh.instance_count = stay.size()
			for i in stay.size():
				n.multimesh.set_instance_transform(i, stay[i])
			n.set_meta("places", stay)
	if is_host():
		await _place_pals(free, keep)
	settled = true


# --- Only for fun -----------------------------------------------------------------------------

func _toys() -> void:
	five = HighFive.new()
	add_part(five, "five", Vector3.ZERO, {"up": "", "n": 0})
	for k in STAGES:
		var p := Pal.new()
		p.kind = Pal.LIVES.get(How.world_of(self), "duck")
		p.coat = k
		pals.append(p)
		add_part(p, "pal_%d" % k, Vector3(0, -90, 0)) # `_place_pals` finds a place for it


## What the hand button does when there is nothing else to do: an animal to pet, or the friend's hand.
func toy(who: String) -> Part:
	var p: Player = players[who]
	if five == null or p.down or p.seated() or p.holding != "" or p.carrying != "" or p.mount or p.cling:
		return null
	if five.prompt(who) == "CLAP":
		return five
	for a: Pal in pals:
		if Vector2(a.global_position.x - p.global_position.x, a.global_position.z - p.global_position.z).length() < a.reach and a.prompt(who) != "":
			return a
	return five if five.prompt(who) != "" else null


## Host: every stage gets its animal, not far from where the stage begins. The host tells the guest where.
func _place_pals(free: Dictionary, keep: Array[Vector3]) -> void:
	for a in pals:
		await get_tree().physics_frame # one after the other, so that no phone stutters
		if not is_inside_tree():
			return
		var k := pals.find(a)
		var at := _pal_place(k, free, keep)
		if at == Vector3.INF:
			continue
		var to := spawn(k, "orange") - at
		var patch := {"at": at, "yaw": clampf(atan2(to.x, to.z), -1.1, 1.1)} # its face can be seen
		if started:
			set_state(a.id, patch)
		else: # who comes later is told in `_begin`
			_sync_part(a.id, patch)


## A place on the same floor as the start of the stage, that can be reached from there, beside the way, clear of
## everything that is used, of the tiles of a puzzle and of any fight. INF if there is none.
func _pal_place(k: int, free: Dictionary, keep: Array[Vector3]) -> Vector3:
	var s := (spawn(k, "orange") + spawn(k, "coral")) * 0.5
	var used: Array[Rect2] = [] # as much room as possible...
	var tight: Array[Rect2] = [] # ...and if that leaves nothing, a little less
	for p: Part in parts.values():
		if p is Pack:
			used.append((p as Pack).area.grow(1.0))
			tight.append((p as Pack).area.grow(1.0))
		if p is Pal or p is Rescue or p is HighFive or p is Pack or p.global_position.distance_to(s) > 60.0:
			continue
		used.append(Rect2(p.global_position.x, p.global_position.z, 0, 0).grow(3.4 if p is Gate else 2.3))
		tight.append(Rect2(p.global_position.x, p.global_position.z, 0, 0).grow(3.4 if p is Gate else 1.9))
		for g: GeometryInstance3D in p.find_children("*", "GeometryInstance3D", true, false):
			if g is Label3D or g is Sprite3D or g is GPUParticles3D or g is CPUParticles3D or not g.is_visible_in_tree():
				continue
			var box := g.global_transform * g.get_aabb()
			if box.end.y > s.y - 0.3 and box.position.y < s.y + 2.2:
				used.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(1.0))
				tight.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(0.6))
	var signs := parts.values().filter(func(p): return p is Board).map(func(p): return p.global_position)
	var begin := Vector2i(floori(s.x * 2.0), floori(s.z * 2.0))
	var queue: Array[Vector2i] = [begin]
	var seen := {begin: true}
	var good := []
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var e := c + d
			var at := Vector3((e.x + 0.5) * 0.5, s.y, (e.y + 0.5) * 0.5)
			var far := Vector2(at.x - s.x, at.z - s.z).length()
			if seen.has(e) or far > 11.0:
				continue
			seen[e] = true
			if absf(walk_height(at.x, at.z) - s.y) > 0.1 or is_nan(walk_height(at.x, at.z)) or not _fits_at(e, free):
				continue
			queue.append(e)
			if far > 2.8 and on_way(at) and not tight.any(func(r: Rect2): return r.has_point(Vector2(at.x, at.z))):
				var close := 20.0 if used.any(func(r: Rect2): return r.has_point(Vector2(at.x, at.z))) else 0.0
				close += 4.0 if signs.any(func(b: Vector3): return absf(b.x - at.x) < 1.7 and b.z > at.z and b.z < at.z + 4.0) else 0.0 # hidden behind a sign
				for r: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2), Vector2i(2, 2), Vector2i(-2, 2)]: # room for two around it
					close += 0.0 if _fits_at(e + r, free) else 1.5
				good.append([close + absf(far - 5.0) + (at.z - s.z) * 0.4 + maxf(2.5 - absf(at.z - s.z), 0.0) + (3.0 if at.z > s.z + 1.5 else 0.0) + (2.0 if at.x < s.x + 1.0 else 0.0), at])
	good.sort_custom(func(a, b): return a[0] < b[0])
	var m := BoxMesh.new()
	m.size = Vector3(0.9, 0.9, 0.9)
	for q: Array in good:
		if _leaves_way(m, Transform3D(Basis(), q[1]), free, keep):
			return q[1]
	return Vector3.INF


## Grass and flowers bend away from the feet, see shaders/foliage.gdshaderinc.
func _tread(delta: float) -> void:
	for i in 2:
		var p: Player = players[["orange", "coral"][i]]
		var at := p.get_global_transform_interpolated().origin
		var was: Vector4 = _treads[i]
		var now := Vector4(at.x, at.y, at.z, 1.0 if p.visible else 0.0)
		_treads[i] = now if absf(was.x - now.x) + absf(was.y - now.y) + absf(was.z - now.z) > 3.0 else was.lerp(now, 1.0 - exp(-14.0 * delta))
		RenderingServer.global_shader_parameter_set(["tread_a", "tread_b"][i], _treads[i])


func _exit_tree() -> void:
	for n: String in ["tread_a", "tread_b"]:
		RenderingServer.global_shader_parameter_set(n, Vector4(0, -1000, 0, 0))


var _things := {} ## patches of 4 x 4 metres -> the boxes of everything that stands there, before anything has moved


## Remembers where things stand, so that no bush and no stone grows through a post, a sign or a lantern.
func _note_things() -> void:
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		if m == null or not m.has_meta("boxes") or n.has_meta("optional") or n.has_meta("soft") or terrain.is_ancestor_of(n):
			continue
		var g := _place_of(n)
		for at: Transform3D in [Transform3D()] if n is MeshInstance3D else n.get_meta("places", []):
			for b: Array in m.get_meta("boxes"):
				var box := g * at * AABB(b[0] - b[1] * 0.5, b[1])
				if box.size.y > 60.0 or box.position.y > terrain.height(box.get_center().x, box.get_center().z) + 1.8: # the crown of a tree
					continue
				for x in range(floori(box.position.x / 4.0), floori(box.end.x / 4.0) + 1):
					for z in range(floori(box.position.z / 4.0), floori(box.end.z / 4.0) + 1):
						_things.get_or_add(Vector2i(x, z), []).append(box)


func _in_thing(m: Mesh, t: Transform3D) -> bool:
	for b: Array in m.get_meta("boxes"):
		var box := (t * AABB(b[0] - b[1] * 0.5, b[1])).grow(-0.05)
		if box.size.x <= 0.0 or box.size.y <= 0.0 or box.size.z <= 0.0:
			continue
		for x in range(floori(box.position.x / 4.0), floori(box.end.x / 4.0) + 1):
			for z in range(floori(box.position.z / 4.0), floori(box.end.z / 4.0) + 1):
				for q: AABB in _things.get(Vector2i(x, z), []):
					if q.intersects(box):
						return true
	return false


## Stretches where a world wants no bushes and stones at all.
func plant_fits(_x: float, _z: float) -> bool: return true


func _leaves_way(m: Mesh, t: Transform3D, free: Dictionary, keep: Array[Vector3]) -> bool:
	const R := 6
	var box := m.get_aabb().size
	var wide := maxf(box.x, box.z) * 0.5 * t.basis.get_scale().x + 0.42
	for k in keep:
		if Vector2(k.x - t.origin.x, k.z - t.origin.z).length() < k.y + wide - 0.42:
			return false
	var mid := Vector2i(floori(t.origin.x * 2.0), floori(t.origin.z * 2.0))
	var under := {}
	var open_ := {}
	for dx in range(-R, R + 1):
		for dz in range(-R, R + 1):
			var c := mid + Vector2i(dx, dz)
			if _fits_at(c, free):
				if Vector2((c.x + 0.5) * 0.5 - t.origin.x, (c.y + 0.5) * 0.5 - t.origin.z).length() < wide:
					under[c] = true
				else:
					open_[c] = true
	if under.is_empty():
		return true # nobody walks there
	if not plant_fits(t.origin.x, t.origin.z):
		return false
	var sides := 0 # separate stretches of ground that the plant would part from each other
	var seen := {}
	for u: Vector2i in under:
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			if not open_.has(u + d) or seen.has(u + d):
				continue
			var queue := [u + d]
			seen[u + d] = true
			var size := 0
			var leads_on := false
			while not queue.is_empty():
				var c: Vector2i = queue.pop_back()
				size += 1
				leads_on = leads_on or maxi(absi(c.x - mid.x), absi(c.y - mid.y)) == R
				for e: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
					if open_.has(c + e) and not seen.has(c + e):
						seen[c + e] = true
						queue.append(c + e)
			sides += 1 if leads_on or size > 5 else 0
	if sides > 1:
		return false
	for u: Vector2i in under:
		free[u] = false
	return true


func _fits_at(c: Vector2i, free: Dictionary) -> bool:
	if not free.has(c):
		var x := (c.x + 0.5) * 0.5
		var z := (c.y + 0.5) * 0.5
		var y := walk_height(x, z)
		var ok := not is_nan(y)
		if ok:
			var q := PhysicsShapeQueryParameters3D.new()
			var s := CylinderShape3D.new()
			s.radius = 0.40
			s.height = 1.0
			q.shape = s
			q.collision_mask = BUMP
			q.transform.origin = Vector3(x, y + 0.75, z)
			ok = get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
		free[c] = ok
	return free[c]


func _in_part(n: Node) -> bool:
	while n and n != self:
		if n is Part or n == terrain or n.has_meta("soft"):
			return true
		n = n.get_parent()
	return false


func _place_of(n: Node) -> Transform3D:
	var t := Transform3D()
	while n != self and n is Node3D:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## Small things get one box around the part at body height, which is easier to
## walk along; large ones, like a hall, get one for each of their boxes.
func _solid_from(boxes: Array, t: Transform3D, thick: StaticBody3D, thin: StaticBody3D, least := 0.35) -> void:
	var some := []
	var all: Variant = null
	for b: Array in boxes:
		var c: Vector3 = t * (b[0] as Vector3)
		var up: float = absf((t.basis * Vector3(0, b[1].y * 0.5, 0)).y)
		var y := _floor_near(c, t.basis * (b[1] as Vector3))
		if is_nan(y) or c.y + up < y + least or c.y - up > y + 1.45:
			continue
		some.append(b)
		var box := AABB(b[0] - b[1] * 0.5, b[1])
		all = box if all == null else (all as AABB).merge(box)
	if some.is_empty():
		return
	var whole := all as AABB
	var size := whole.size * t.basis.get_scale()
	if maxf(size.x, size.z) < 3.0:
		some = [[whole.get_center(), whole.size]]
	for b: Array in some:
		var s: Vector3 = (b[1] as Vector3) * t.basis.get_scale()
		var shape := BoxShape3D.new()
		shape.size = s
		var c := CollisionShape3D.new()
		c.shape = shape
		var turn := t.basis.orthonormalized()
		if turn.y.y < 0.999 and maxf(s.x, s.z) < 3.0 and s.y < 1.2: # small and leaning over, like a crystal: an upright box, or explorers get wedged under its edge
			var all_ := t * AABB((b[0] as Vector3) - (b[1] as Vector3) * 0.5, b[1])
			shape.size = all_.size
			c.position = all_.get_center()
			thin.add_child(c)
			continue
		c.transform = Transform3D(turn, t * (b[0] as Vector3))
		(thin if maxf(s.x, s.z) < 0.75 else thick).add_child(c)


## Height of walkable ground at or right beside a box, or NAN.
func _floor_near(c: Vector3, size: Vector3) -> float:
	var rx := absf(size.x) * 0.5 + 0.4
	var rz := absf(size.z) * 0.5 + 0.4
	for d: Vector2 in [Vector2.ZERO, Vector2(rx, 0), Vector2(-rx, 0), Vector2(0, rz), Vector2(0, -rz)]:
		var y := walk_height(c.x + d.x, c.z + d.y)
		if not is_nan(y) and absf(y - c.y) < 6.0:
			return y
	return NAN


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


# --- Tools ---------------------------------------------------------------------

## Floor height an explorer walks on here, or NAN where nobody can stand.
func walk_height(x: float, z: float) -> float:
	return 1.0 if terrain.height(x, z) == 1.0 else NAN


## The part of the map the companion has to know: first and last column.
func walk_area() -> Rect2i:
	var lo := Vector2i(9999, 9999)
	var hi := Vector2i(-9999, -9999)
	for k: Vector2i in terrain.cols:
		if terrain.cols[k][0] == 1:
			lo = lo.min(k)
			hi = hi.max(k)
	lo.y = maxi(lo.y, -10)
	hi.y = mini(hi.y, 12)
	return Rect2i(lo, hi - lo + Vector2i.ONE)


## The floor plate next to this explorer that works with a tool.
func gear_pad(who: String) -> GearPad:
	var p: Player = players[who]
	if p.gear == "" or p.mount or p.holding != "" or p.carrying != "":
		return null
	var best: GearPad = null
	var best_d := 1.15
	for part: Part in parts.values():
		if part is GearPad and part.tool_prompt(who) != "":
			var d := part.global_position - p.global_position
			if Vector2(d.x, d.z).length() < best_d and absf(d.y) < 1.1:
				best = part
				best_d = Vector2(d.x, d.z).length()
	return best


## Word on the gear button, "" when there is nothing to do with it here.
func gear_label(who: String) -> String:
	var p: Player = players[who]
	if p.gear == "":
		return ""
	var b := boss()
	if b:
		return b.tool_word(who)
	if p.mount:
		var x: int = p.mount.state.s[2]
		if who == "orange" and p.mount.pitch()._shield_up(x):
			return "LOWER"
		return Gear.KINDS[p.gear].word if p.mount.options(who).size() > 0 else ""
	if free_aim():
		return "" if p.cling or p.holding != "" or p.carrying != "" else Gear.KINDS[p.gear].word
	return Gear.KINDS[p.gear].word if gear_pad(who) else ""


## Pressing lets you aim with the stick, letting go uses the tool.
func press_gear(down: bool) -> void:
	_gear_down = down
	var p := me()
	if p.tool_on and not down:
		keep_tool(active, false)
		return
	if p.gear == "" or done or p.down:
		return
	if p.aim_on and not down: # also when the fight has ended meanwhile, or the explorer would aim for ever
		_free_gear(false)
		return
	var b := boss()
	if b:
		if not down:
			return
		match b.tool_mode(active):
			"aim":
				_free_gear(true)
			"hold":
				keep_tool(active, true)
			"tap":
				tap_tool(active)
			_:
				_flourish.rpc(active)
		return
	if free_aim():
		_free_gear(down)
		return
	if down:
		p.aiming = p.mount != null
		if p.mount == null:
			_tool_down()
		return
	if not p.aiming:
		return
	p.aiming = false
	if p.mount:
		var m := p.mount.aimed(active)
		if m >= 0:
			p.mount.ask(m)
		else:
			p.mount.no_gear(active)


# --- Tools against a boss --------------------------------------------------------------------
# The boss says how the tool button works now: "aim" as on Eagle Cliff, "hold" for as long as the
# button is down (the stick then picks a side), or "tap".

var _gear_down := false ## the finger is on the tool button
var _kept := {} ## when a phone last said that its button is still down
var _beat := 0.0


## The boss you are fighting now, or null.
func boss() -> Boss:
	var k := pack()
	return k.foes()[0] as Boss if k else null


func keep_tool(who: String, on: bool) -> void:
	var p: Player = players[who]
	if p.tool_on == on or on and (p.gear == "" or p.down or p.frozen or p.aim_on or p.holding != "" or p.carrying != "" or p.hurt_left > 1.35):
		return
	_keep.rpc(who, on)


@rpc("any_peer", "call_local", "reliable")
func _keep(who: String, on: bool) -> void:
	var p: Player = players.get(who)
	if p and p.gear != "":
		_kept[who] = clock
		p.keep_tool(on)


@rpc("any_peer", "call_local", "reliable")
func _keep_dir(who: String, d: int) -> void:
	if players.has(who):
		players[who].tool_dir = d


@rpc("any_peer", "call_remote", "unreliable")
func _keep_alive(who: String) -> void:
	_kept[who] = clock


## Every step: where the stick points while a tool is held up, and a hand that went away.
func _keep_on(delta: float) -> void:
	if _gear_down and not me().tool_on and boss() and boss().tool_mode(active) == "hold": # it was pressed too early, or a hit has knocked the tool down
		keep_tool(active, true)
	for p: Player in players.values():
		if p.local and p.holding != "" and parts.get(p.holding) is TurnPost:
			(parts[p.holding] as TurnPost).turn(p.move.x, delta)
		if not p.tool_on:
			continue
		if p.local:
			var b := boss()
			if b == null or b.tool_mode(p.who) != "hold" or p.down or p.holding != "":
				keep_tool(p.who, false)
				continue
			var d := int(signf(p.move.x)) if absf(p.move.x) > 0.45 else 0
			if d != 0 and d != p.tool_dir:
				_keep_dir.rpc(p.who, d)
			_beat -= delta
			if _beat < 0.0 and not is_host():
				_beat = 0.2
				_keep_alive.rpc_id(1, p.who)
		elif is_host() and clock - float(_kept.get(p.who, 0.0)) > 0.7:
			_keep.rpc(p.who, false)


## One press. Everybody sees the swing, the host says what it did.
func tap_tool(who: String) -> void:
	_flourish.rpc(who)
	if is_host():
		_tapped(who, players[who].global_position)
	else:
		_ask_tap.rpc_id(1, players[who].global_position)


@rpc("any_peer", "call_remote", "reliable")
func _ask_tap(at: Vector3) -> void:
	if is_host():
		_tapped(part_of(multiplayer.get_remote_sender_id()), at)


func _tapped(who: String, at: Vector3) -> void:
	var b := boss()
	if b and who != "" and not players[who].down and b.tool_mode(who) == "tap":
		use_at = at
		b.tapped(who, at)


## A post that is being turned tells where it is now.
func turned(id: String, to: float) -> void:
	if is_host():
		set_state(id, {"angle": to})
	else:
		_ask_turned.rpc_id(1, id, to)


@rpc("any_peer", "call_remote", "reliable")
func _ask_turned(id: String, to: float) -> void:
	if is_host() and parts.get(id) is TurnPost and parts[id].state.get("by", "") == part_of(multiplayer.get_remote_sender_id()):
		set_state(id, {"angle": to})


# --- Fights -------------------------------------------------------------------------------

## Host: where an explorer is by now. The place of a friend's explorer arrives a little late, so it counts
## where they have gone meanwhile.
func place_of(who: String) -> Vector3:
	var p: Player = players[who]
	return p.global_position if p.local else p.global_position + p.velocity * 0.12


const HEARTS := 3
var hearts := {"orange": HEARTS, "coral": HEARTS}
var _both_down := 0.0


func pack() -> Pack:
	for p: Part in parts.values():
		if p is Pack and p.active() and p.get_meta("stage", -1) == stage:
			return p
	return null


func fighting() -> bool: return pack() != null


## One animal at a time, so nobody is hit from two sides.
func may_attack(c: Creature) -> bool:
	return parts.values().all(func(p): return not p is Creature or p == c or not p.state.mode in ["warn", "leap"])


func creature_fits(_c: Creature, to: Vector3) -> bool:
	var k := pack()
	if k and not k.area.has_point(Vector2(to.x, to.z)):
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.35
	q.shape = s
	q.transform.origin = to + Vector3(0, 0.75, 0)
	q.collision_mask = SOLID | UNSEEN
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Host: something hit this explorer.
func hurt(who: String, from: Vector3) -> void:
	var p: Player = players[who]
	if p.down or p.hurt_left > 0.0 or done:
		return
	_let_go(who)
	var n: int = hearts[who] - 1
	_hurt.rpc(who, n if n > 0 or p.cling == null else HEARTS, from, n <= 0)


## Host: a hit makes hands open. A lever springs back, and what is carried falls to the ground.
func _let_go(who: String) -> void:
	var p: Player = players[who]
	if p.tool_on:
		_keep.rpc(who, false)
	if p.holding != "":
		set_state(p.holding, {"by": ""})
	if p.carrying != "":
		var at := p.global_position
		var y := terrain.height(at.x, at.z)
		set_state(p.carrying, {"at": "ground", "by": "", "pos": Vector3(at.x, y, at.z)} if y > terrain.water_y else {"at": "pad", "by": ""})


@rpc("authority", "call_local", "reliable")
func _hurt(who: String, n: int, from: Vector3, out: bool) -> void:
	hearts[who] = n
	var p: Player = players[who]
	p.hit_by(from, out and p.cling == null)
	if out and p.cling and p.local:
		p.drop()
	Sfx.play("bash", 1.0, 0.0, p.global_position)
	Fx.sparkle(self, p.global_position + Vector3(0, 1.0, 0), Color(1, 0.35, 0.3), 20)
	shake(0.22 if who == active else 0.08)
	if who == active:
		Settings.buzz(70)
	if out and n <= 0:
		toast.emit("Your friend has to help you up" if who == active else "Help your friend up!")
	objective_changed.emit()


func help_up(who: String) -> void:
	_up.rpc(who, HEARTS)


func heal_all() -> void:
	for who: String in players:
		_up.rpc(who, HEARTS)


@rpc("authority", "call_local", "reliable")
func _up(who: String, n: int) -> void:
	var p: Player = players[who]
	if p.down:
		Sfx.play("grab", 1.0, 0.0, p.global_position)
		Fx.sparkle(self, p.global_position + Vector3(0, 1.0, 0), Color(1, 0.5, 0.5), 24)
		p.hurt_left = 1.2
		p.avatar.anim.speed_scale = 1.0
	p.down = false
	hearts[who] = n
	objective_changed.emit()


## Host: moves the animals, and starts a lost fight again.
func _fights(delta: float) -> void:
	for p: Part in parts.values():
		if (p is Pack or p is Swooper) and p.get_meta("stage", -1) == stage:
			p.host_step(delta)
	_both_down = _both_down + delta if players.values().all(func(p: Player): return p.down) else 0.0
	if _both_down > 2.2:
		_both_down = 0.0
		var k := pack()
		var b := boss()
		heal_all()
		if b and (int(b.state.hp) <= 0 or b.state.mode == "boil" and int(b.state.hp) == 1): # beaten by what was on its way already: they only get up
			return
		if k:
			k.again()
		_back_to_start.rpc(k.id if k else "")


@rpc("authority", "call_local", "reliable")
func _back_to_start(id: String) -> void:
	get_tree().create_timer(0.25).timeout.connect(func(): # after what is said when the fight begins
		if is_inside_tree():
			toast.emit("Once more, together!"))
	for who: String in players:
		if players[who].local:
			var k := parts.get(id) as Pack
			var at := spawn(stage, who)
			if k and not k.start_at.is_empty():
				at = k.start_at[0 if who == "orange" else 1]
			elif k:
				at = Vector3(k.area.position.x + 1.6, k.global_position.y + 0.05, k.area.get_center().y + (0.9 if who == "orange" else -0.9))
			players[who].teleport(at)


# --- Climbing freely -----------------------------------------------------------------

## For videos and tests of the last fight: everything before it is done.
func skip_to_boss() -> void: pass
## For `skip_to_boss`: this machine or climbing wall is solved.
func solve_now(id: String) -> void:
	var m: Machine = parts[id]
	var last: Logic = m.rounds[-1]
	var s: Array = last.start()
	for q: int in last.solve(s):
		s = last.step(s, q)
	set_state(id, {"round": m.rounds.size(), "won": m.rounds.size(), "s": s})


## The puzzle of a stage, without a boss behind it, and both together.
## The longer hint for this moment. When there is nothing left to think about, it is just the task.
func tip(who: String) -> String:
	var g: Part = parts.get("gate_%d" % stage, parts.get("gate_" + "abc"[clampi(stage, 0, 2)]))
	if g and g.state.get("open", false) or stage == 2 and not fighting() and parts.has("pack_boss") and puzzle_done(2):
		return objective(who)
	return hint(who)


func puzzle_done(_s: int) -> bool: return false
func solved(s: int) -> bool: return puzzle_done(s)


## Id of a platform with walls that holds everybody who is inside it, or "".
func basket_at(_p: Vector3) -> String: return ""


## Cliffs that can be climbed now.
func free_walls() -> Array: return []
func section_open(_w: FreeWall) -> bool: return true


## This phone's explorer takes hold of a cliff, or lets go of it with null.
func hold_wall(who: String, w: FreeWall, uv: Vector2) -> void:
	_hold_wall.rpc(who, w.id if w else "", uv)


@rpc("any_peer", "call_local", "reliable")
func _hold_wall(who: String, id: String, uv: Vector2) -> void:
	if players.has(who):
		players[who].take_hold(parts.get(id) as FreeWall, uv)


## A camera of its own for special places: [eye, what it looks at], or [].
func camera_for(p: Player, x: Vector3) -> Array:
	if p.cling: # behind the climber, looking up the wall a little
		var yaw := cam_yaw * 0.7
		return [x + Vector3(sin(yaw) * 5.6, 1.5, cos(yaw) * 5.6), x + Vector3(0, 1.75, 0)]
	var k := pack()
	if k and k.foes()[0] is Boss: # it has a camera of its own; on a narrow screen that stands further back
		var v: Array = (k.foes()[0] as Boss).view(p, x)
		var s := get_viewport().get_visible_rect().size
		return [(v[1] as Vector3) + ((v[0] as Vector3) - (v[1] as Vector3)) * clampf(1.72 / (s.x / maxf(s.y, 1.0)), 1.0, 1.5), v[1]]
	return _fight_view(k.foes().filter(func(c): return c.fighting()), x) if k else []


const SIDE := 0.66 ## how much the camera sees to each side at one metre, with some room to spare


## In a fight you and every animal stay in the picture, and your friend too if there is
## room: the further apart they are, the further back the camera goes.
func _fight_view(foes: Array, x: Vector3) -> Array:
	var big := foes.any(func(c): return c is StormEagle)
	var back := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	var v := Vector2(3.4, 3.4 if big else 2.4) / SIDE # room round yourself, right and left: there are the buttons and the stick
	var far := 12.5 if big else 7.4
	var deep := 0.0
	for c: Creature in foes:
		var d := c.spot - x
		v = _take_in(v, d, 3.8 if big else 2.6, 18.0 if big else 13.0)
		deep += d.dot(back) * 0.5 / foes.size()
		if big: # tall, and high up in the air
			far = maxf(far, d.dot(back) + 10.0)
	v = _take_in(v, friend().global_position - x, 2.2, 14.5 if big else 9.5)
	far = maxf(far, (v.x + v.y) * 0.5)
	var mid := x + Vector3(cos(cam_yaw), 0, -sin(cam_yaw)) * SIDE * (v.x - v.y) * 0.5
	if big:
		return [mid + back * far + Vector3(0, 6.3, 0), mid + back * deep + Vector3(0, 3.7, 0)]
	return [mid + back * far + Vector3(0, 0.75 * far, 0), mid + back * clampf(deep, -3.0, 1.0) + Vector3(0, 0.7, 0)]


## Widens the picture so that something `d` away is in it, up to `most` metres back.
func _take_in(v: Vector2, d: Vector3, room: float, most: float) -> Vector2:
	var near := d.dot(Vector3(sin(cam_yaw), 0, cos(cam_yaw)))
	var side := d.dot(Vector3(cos(cam_yaw), 0, -sin(cam_yaw)))
	var left := maxf(most * 2.0 - v.x - v.y, 0.0)
	var a := clampf(near + (room + side) / SIDE - v.x, 0.0, left)
	var b := clampf(near + (room - side) / SIDE - v.y, 0.0, left - a)
	return v + Vector2(a, b)


# --- Aiming freely ------------------------------------------------------------------

## Worlds where tools are aimed by eye instead of from floor plates.
func free_aim() -> bool: return false


## What this explorer's tool can hit now: [id, point, radius]. The id may carry a
## number behind an @, which the part understands.
func targets(_who: String) -> Array:
	var out := []
	for p: Part in parts.values():
		if p.has_method("aim_spots"):
			out.append_array(p.aim_spots(_who))
	return out


func _free_gear(down: bool) -> void:
	var p := me()
	if down:
		if p.frozen or p.holding != "" or p.carrying != "" or p.mount or p.cling:
			return
		_aim_since = clock
		_aim_drag = 0.0
		var look := _first_look(p)
		_raise.rpc(active, true, false)
		if look != Vector3.ZERO:
			p.aim_yaw = atan2(look.x, look.z)
			p.aim_pitch = clampf(asin(look.y), -0.6, 0.8)
		return
	if not p.aim_on:
		return
	var quick := clock - _aim_since < 0.24 and _aim_drag < 12.0
	if quick: # a tap: at the closest thing in front
		var t := _closest(p)
		_raise.rpc(active, false, true)
		_loose.rpc(active, t[1], t[0])
	elif p.draw < 0.35:
		_raise.rpc(active, false, false)
	else:
		_raise.rpc(active, false, true)
		_loose.rpc(active, locked_at, locked)


## Where the look starts when a tool is raised: at the animal you fight, or at the closest
## thing to hit if you stand with your back to it. The aiming itself stays with the player.
func _first_look(p: Player) -> Vector3:
	var eye := p.global_position + Vector3(0, 1.62, 0)
	var to := Vector3.INF
	var k := pack()
	if k:
		for c: Creature in k.foes():
			if c.fighting() and eye.distance_to(c.heart()) < eye.distance_to(to):
				to = c.heart()
		if k.foes()[0] is Boss:
			var l: Vector3 = (k.foes()[0] as Boss).look_first(p.who)
			to = l if l != Vector3.INF else to
	else:
		var f := Vector3(sin(p.facing), 0, cos(p.facing))
		for t: Array in targets(p.who):
			var d: Vector3 = t[1] - eye
			if d.length() < 26.0 and Vector3(d.x, 0, d.z).normalized().dot(f) > 0.7:
				return Vector3.ZERO
			if d.length() < minf(26.0, eye.distance_to(to)):
				to = t[1]
	if to == Vector3.INF:
		return Vector3.ZERO
	var look := (to - eye).normalized()
	for i in 2: # the camera is over the right shoulder
		look = (to - eye - Vector3(-look.z, 0, look.x).normalized() * 1.16).normalized()
	return look


func aim_by(d: Vector2) -> void:
	_aim_drag += d.length()
	me().aim_by(d)


## A thumb on the glass: moved slowly it aims finely, moved quickly it turns far. Over a target the look gets heavier.
func aim_finger(d: Vector2, delta: float) -> void:
	var quick := smoothstep(450.0, 2400.0, d.length() / maxf(delta, 0.004))
	var k := lerpf(0.27, 1.1, quick) * lerpf(0.6, 1.4, Settings.look)
	_aim_drag += d.length()
	_aim_moved = 0.4
	d *= k * (lerpf(0.7, 1.0, quick) if locked != "" else 1.0)
	_aim_way = _aim_way.lerp(d * 0.0042 / maxf(delta, 0.004), 0.4)
	me().aim_by(d)


## The stick aims as well: a little push finely, a full one quickly.
func aim_stick(v: Vector2, delta: float) -> void:
	_aim_drag += v.length()
	_aim_moved = 0.4
	var d := v * v.length() * 360.0 * lerpf(0.6, 1.4, Settings.look) * (0.7 if locked != "" else 1.0)
	_aim_way = _aim_way.lerp(d * 0.0042, 0.4)
	me().aim_by(d * delta)


@rpc("any_peer", "call_local", "reliable")
func _raise(who: String, on: bool, shot: bool) -> void:
	var p: Player = players.get(who)
	if p == null or p.gear == "":
		return
	if on:
		p.start_aim()
		Sfx.play("draw", 1.0, 0.0, p.global_position)
	else:
		p.end_aim(shot)


## The arrow flies, or the hammer: every phone shows it, the host decides.
@rpc("any_peer", "call_local", "reliable")
func _loose(who: String, to: Vector3, id: String) -> void:
	var p: Player = players.get(who)
	if p == null:
		return
	var from := p.avatar.gear_point()
	Sfx.play("gear_" + p.gear, 1.0, 0.0, from)
	var land := func():
		if not is_inside_tree():
			return
		Fx.sparkle(self, to, Gear.color(p.gear), 14)
		if id != "" and is_host():
			struck(id, who, p.gear)
	var b := boss()
	if b and b.shoot(who, from, to, land):
		return
	match p.gear:
		"hammer":
			Gear.hurl(self, from, to, who, land)
		"staff":
			Gear.frost(self, from, to, land)
		_:
			Gear.arrow(self, from, to, land)


## Host: something was hit.
func struck(id: String, who: String, tool: String) -> void:
	var p: Part = parts.get(id.get_slice("@", 0))
	if p and p.has_method("struck_by"):
		p.struck_by(who, tool, int(id.get_slice("@", 1)) if "@" in id else 0)


func _closest(p: Player) -> Array:
	var f := Vector3(sin(p.facing), 0, cos(p.facing))
	var head := p.global_position + Vector3(0, 1.2, 0)
	var best := ["", head + f * 14.0]
	var most := -1.0
	var b := boss()
	for t: Array in targets(p.who):
		var d: Vector3 = t[1] - head
		var k := d.normalized().dot(f) - d.length() * 0.008
		var ahead := (Vector3(d.x, 0, d.z).normalized().dot(f) if b else k) # a boss is tall: what hangs high above you is still in front of you
		if d.length() < 26.0 and ahead > 0.55 and k > most:
			most = k
			best = [t[0], t[1]]
	return best


## Follows the look and finds what is under the aiming point, with a little help.
func _look_along() -> void:
	var from := cam.global_position
	var dir := -cam.global_basis.z
	var space := get_world_3d().direct_space_state
	locked = ""
	var least := 1.0
	var close := 2.4 ## within so many times its size a target draws the look
	var draws := Vector3.INF
	for t: Array in targets(active):
		var d: Vector3 = t[1] - from
		if d.dot(dir) <= 1.0:
			continue
		var off := d.normalized().angle_to(dir) / maxf(atan(float(t[2]) / d.length()) * 1.35, 0.036)
		if off < minf(least, close) or off < close:
			var q := PhysicsRayQueryParameters3D.create(from, t[1] - d.normalized() * (float(t[2]) + 0.2), SOLID)
			if space.intersect_ray(q).is_empty():
				close = off
				draws = d.normalized()
				if off < least:
					least = off
					locked = t[0]
					locked_at = t[1]
	if draws != Vector3.INF and _aim_moved > 0.0: # a gentle hand: it never brings the look to a target, only helps it stay
		var gap := Vector2(-angle_difference(atan2(dir.x, dir.z), atan2(draws.x, draws.z)), asin(clampf(dir.y, -1.0, 1.0)) - asin(clampf(draws.y, -1.0, 1.0))) # as a thumb would have to move
		var toward := _aim_way.dot(gap.normalized()) # how quickly the thumb goes there by itself
		var most := 0.0
		if _aim_way.length() < 0.05: # it rests: the look stays with a target that moves
			most = 0.35 if close < 1.0 else 0.0
		elif toward > _aim_way.length() * 0.3:
			most = minf(toward * 0.5, 0.45)
		gap = gap.limit_length(most * get_process_delta_time())
		me().aim_yaw = wrapf(me().aim_yaw - gap.x, -PI, PI)
		me().aim_pitch = clampf(me().aim_pitch - gap.y, -1.1, 1.2)
	_aim_moved -= get_process_delta_time()
	_aim_way *= exp(-9.0 * get_process_delta_time())
	if locked == "":
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + dir * 2.4, from + dir * 60.0, SOLID))
		locked_at = r.position if not r.is_empty() else from + dir * 60.0


func _tool_down() -> void:
	var pad := gear_pad(active)
	if pad == null:
		_flourish.rpc(active)
	elif is_host():
		_use(active, pad.id, true, me().global_position)
	else:
		_ask_use.rpc_id(1, pad.id, true, me().global_position)


@rpc("any_peer", "call_local", "reliable")
func _flourish(who: String) -> void:
	if players.has(who) and players[who].carrying == "" and players[who].holding == "" and players[who].mount == null:
		players[who].use_gear()


## A step or tool move on a climbing wall, asked for from block `from`.
func ask_move(id: String, m: int, from: int) -> void:
	if is_host():
		(parts[id] as Crag).host_move(active, m, from)
	else:
		_ask_move.rpc_id(1, id, m, from)


@rpc("any_peer", "call_remote", "reliable")
func _ask_move(id: String, m: int, from: int) -> void:
	if is_host() and parts.get(id) is Crag:
		(parts[id] as Crag).host_move(part_of(multiplayer.get_remote_sender_id()), m, from)


# --- Use button -----------------------------------------------------------------

func usable(who: String) -> Part:
	var p: Player = players[who]
	if p.down: # who sits on the floor can't use anything
		return null
	if p.seated():
		return p.seat if p.seat and p.seat.prompt(who) != "" else null
	if p.holding != "":
		return parts[p.holding]
	if p.carrying != "":
		return parts[p.carrying]
	if p.mount:
		return p.mount if p.mount.prompt(who) != "" else null
	if p.cling:
		return p.cling if p.cling.prompt(who) != "" else null
	var best: Part = null
	var best_d := 99.0
	for part: Part in parts.values():
		if part.has_meta("gone") or part is Pal or part is HighFive: # it has sunk into the floor, or it is only for fun: see `toy`
			continue
		var d := part.global_position - p.global_position
		var flat := Vector2(d.x, d.z).length()
		if part is Crag:
			flat = part.near(p.global_position)
		if flat > part.reach or absf(d.y) > 1.1 and not part is Crag or flat > best_d and not part is GoldGrip:
			continue
		if part.prompt(who) != "":
			if part is GoldGrip: # the golden thing of a boss goes before whatever lies beside it
				return part
			best = part
			best_d = flat
	return best


func use_label(who: String) -> String:
	var p: Player = players[who]
	if p.holding != "":
		return "HOLD"
	if p.carrying != "":
		return "PLACE" if open_socket_near(p.global_position) or rest_near(p.global_position) else "DROP"
	var u := usable(who)
	if p.cling and u == null:
		return "LET GO"
	if u:
		return u.prompt(who)
	if sign_near != "" and who == active:
		return "READ"
	var t := toy(who)
	return t.prompt(who) if t else ""


var _asked := "" ## what the button was pressed for; the answer of the host may still be on its way


func press_use(down: bool) -> void:
	var p := me()
	var part: Part = usable(active) if down else parts.get(p.holding if p.holding != "" else _asked)
	if down and part == null and p.cling == null and sign_near == "":
		part = toy(active)
	_asked = part.id if down and part else ""
	if part == null:
		if down and p.cling:
			p.drop()
		elif down and sign_near != "":
			read_sign.emit(sign_near)
		return
	if down and part is TurnPost:
		(part as TurnPost).pushed = absf((part as TurnPost).push_of(p.move)) > 0.34
	if is_host():
		_use(active, part.id, down, p.global_position)
	else:
		if not down and part is TurnPost: # the host has to know where the hand has left it
			turned(part.id, (part as TurnPost).left_at())
		_ask_use.rpc_id(1, part.id, down, p.global_position)


@rpc("any_peer", "call_remote", "reliable")
func _ask_use(id: String, down: bool, at: Vector3) -> void:
	if is_host():
		_use(part_of(multiplayer.get_remote_sender_id()), id, down, at)


## `at` comes from the phone that pressed the button and is always believed: the
## host's own copy can be behind during a Wi-Fi hiccup, and then the action would
## not match the label the player saw. Nobody competes here, so nobody cheats.
func _use(who: String, id: String, down: bool, at: Vector3) -> void:
	if who == "" or not parts.has(id) or done or down and players[who].down:
		return
	var part: Part = parts[id]
	use_at = at
	var near: bool = use_at.distance_to(part.global_position) < part.reach + 1.0 or players[who].seat == part
	if near or not down or players[who].carrying == id:
		var before := part.state.duplicate()
		part.host_use(who, down)
		if OS.is_debug_build() and down and part.state == before and not part is GoldGrip and not part is Seat: # those change the boss or the puzzle instead
			print("USE ignored: ", who, " ", id, " carrying=", players[who].carrying, " state=", before)
	elif OS.is_debug_build():
		print("USE too far: ", who, " ", id, " at=", at, " part=", part.global_position)


# --- Seats ----------------------------------------------------------------------------

## The jump button of somebody who sits: off again, if the seat allows it.
func stand_up() -> void:
	if is_host():
		_stand(active)
	else:
		_ask_stand.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _ask_stand() -> void:
	if is_host():
		_stand(part_of(multiplayer.get_remote_sender_id()))


func _stand(who: String) -> void:
	if players.has(who) and players[who].seat and not done:
		players[who].seat.host_leave(who)


## Over to another seat of the same machine: its move m.
func change_seat(id: String, m: int) -> void:
	if is_host():
		_change(active, id, m)
	else:
		_ask_change.rpc_id(1, id, m)


@rpc("any_peer", "call_remote", "reliable")
func _ask_change(id: String, m: int) -> void:
	if is_host():
		_change(part_of(multiplayer.get_remote_sender_id()), id, m)


func _change(who: String, id: String, m: int) -> void:
	var on := parts.get(id) as Machine
	if on and not done and on.can(who, m):
		on.tap(who, m)


# --- State sync -------------------------------------------------------------------

func set_state(id: String, patch: Dictionary) -> void:
	_sync_part.rpc(id, patch)


@rpc("authority", "call_local", "reliable")
func _sync_part(id: String, patch: Dictionary) -> void:
	var part: Part = parts[id]
	var old := part.state.duplicate()
	part.state.merge(patch, true)
	part.apply(old, false)
	objective_changed.emit()


@rpc("any_peer", "call_remote", "reliable")
func _loaded() -> void:
	if is_host():
		_came_in(multiplayer.get_remote_sender_id())


## Host: this phone has built the level too.
func _came_in(peer: int) -> void:
	_rides_back() # the friend begins on the bank
	var spots := {}
	for who: String in players:
		spots[who] = players[who].global_position if players[who].local else players[who].safe_point
	_begin.rpc(_all_states(), spots, stage, clock)
	for who: String in players: # who hangs on a cliff, and how everybody is
		_up.rpc(who, hearts[who] if hearts[who] > 0 else HEARTS)
		if players[who].cling:
			_hold_wall.rpc(who, players[who].cling.id, players[who].grip)
		if players[who].tool_on:
			_keep.rpc(who, true)
			_keep_dir.rpc(who, players[who].tool_dir)
	if done: # all is won already, so the friend sees the result as well
		_finish.rpc_id(peer, clock)


func _all_states() -> Dictionary:
	var states := {}
	for id: String in parts:
		var s: Dictionary = parts[id].state.duplicate(true)
		if parts[id] is Mover:
			s.at = parts[id].goal
		if parts[id] is Boss: # where it is right now, not where it began
			s["_at"] = [parts[id].spot, parts[id]._to_yaw]
		states[id] = s
	return states


## Host: everything that has to be kept to go on with this game later, see SavedGame.
func snapshot() -> Dictionary:
	return {"states": _all_states(), "spots": crew().reduce(func(all, who): all[who] = players[who].safe_point; return all, {}), "stage": stage, "clock": clock}


## Host: goes on with a game this phone has kept, because the app was closed in the middle of it. Nobody holds or
## carries anything any more, and a fight begins again.
func restore(s: Dictionary) -> void:
	_take_over(s.states, s.spots, s.stage, s.clock)
	for p: Player in players.values():
		_let_loose(p)
	_rides_back() # both are on the bank now
	var k := pack()
	if k:
		k.again()
		for who: String in players:
			if not k.start_at.is_empty():
				players[who].teleport(k.start_at[0 if who == "orange" else 1])


@rpc("authority", "call_local", "reliable")
func _begin(states: Dictionary, spots: Dictionary, at_stage: int, at_clock: float) -> void:
	if not Net.is_host():
		_take_over(states, spots, at_stage, at_clock)
	started = true
	objective_changed.emit()


func _take_over(states: Dictionary, spots: Dictionary, at_stage: int, at_clock: float) -> void:
	stage = at_stage
	clock = at_clock
	for who: String in spots:
		players[who].teleport(spots[who])
	for id: String in states:
		parts[id].state = states[id]
		parts[id].apply({}, true)


@rpc("authority", "call_local", "reliable")
func event(kind: String, id: String, who: String) -> void:
	match kind:
		"wrong":
			Sfx.play("wrong", 1.0, 0.0, parts[id].global_position)
			Fx.sparkle(self, parts[id].global_position + Vector3.UP * 0.6, Color(1, 0.3, 0.25), 18)
			shake(0.1)
			if who == active:
				toast.emit("That shape does not fit this plate")
		"wrong_text": # `who` carries the message
			Sfx.play("wrong", 1.0, 0.0, parts[id].global_position)
			shake(0.1)
			toast.emit(who)
		"say":
			toast.emit(who)
		"refuse":
			Sfx.play("wrong", 1.3, -6.0, parts[id].global_position)
			if who == active:
				toast.emit((parts[id] as Machine).refusal())
		"cannot_drop":
			if who == active:
				Sfx.play("wrong", 1.4, -6.0)
				toast.emit("Not here. Find flat ground first")


# --- Stages -------------------------------------------------------------------------

func next_stage() -> void:
	_stage.rpc(stage + 1)


@rpc("authority", "call_local", "reliable")
func _stage(n: int) -> void:
	stage = n
	for p: Player in players.values():
		p.crown = 0.0
	notes.clear()
	stage_changed.emit(n)
	objective_changed.emit()


func finish() -> void:
	if done:
		return
	_finish.rpc(clock)


## Place in a row, counted from its middle: two stand at 0.5 and -0.5.
func _in_row(who: String) -> float: return (crew().size() - 1) * 0.5 - crew().find(who)


func _end_facing(who: String) -> float: return end_yaw - 0.22 + 0.4 * _in_row(who)


@rpc("authority", "call_local", "reliable")
func _finish(seconds: float) -> void:
	done = true
	clock = seconds
	create_tween().tween_property(self, "cam_yaw", end_yaw, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for p: Player in players.values():
		p.frozen = true
		p.keep_tool(false)
		if p.aim_on:
			p.end_aim(false)
		p.facing = _end_facing(p.who)
		p.do_emote("cheer", 9.0)
	# stand side by side for the victory picture
	var mid := victory_spot((me().global_position + friend().global_position) * 0.5)
	var right := Vector3(cos(end_yaw - 0.22), 0, -sin(end_yaw - 0.22))
	for p: Player in players.values():
		if p.local:
			p.teleport(mid + right * (1.6 if players.size() == 2 else 1.2) * _in_row(p.who) + Vector3(0, 0.05, 0))
	Sfx.jingle("win", 5.0)
	finish_look()
	for i in 3:
		get_tree().create_timer(i * 0.8).timeout.connect(func():
			if is_inside_tree():
				Fx.confetti(self, (me().global_position + friend().global_position) * 0.5 + Vector3(0, 1.4, 0)))
	get_tree().create_timer(3.4).timeout.connect(func(): finished.emit(seconds))


func restart_stage() -> void:
	if is_host():
		_restart.rpc()
	else:
		_ask_restart.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _ask_restart() -> void:
	if is_host():
		_restart.rpc()


## The AI forgets what it had in mind.
func _think_anew() -> void:
	if companion:
		companion.reset()


@rpc("authority", "call_local", "reliable")
func _restart() -> void:
	_think_anew()
	var k := pack()
	if k and (k.foes()[0] is Boss or k.foes()[0] is StormEagle): # in the middle of a boss only the fight starts again, not the puzzle before it
		for p: Player in players.values():
			p.holding = ""
			p.carrying = ""
			p.keep_tool(false)
		if is_host():
			heal_all()
			k.again()
			_back_to_start.rpc(k.id)
		return
	for p: Player in players.values():
		p.holding = ""
		p.carrying = ""
		p.down = false
		p.keep_tool(false)
		if p.aim_on:
			p.end_aim(false)
		hearts[p.who] = HEARTS
	for id: String in stage_parts(stage):
		parts[id].state = parts[id].get_meta("first").duplicate(true)
		parts[id].apply({}, true)
	for who: String in players:
		players[who].teleport(spawn(stage, who))
	objective_changed.emit()


# --- Falling and ping -----------------------------------------------------------------

func _on_fell(who: String) -> void:
	var p: Player = players[who]
	var at := p.global_position
	if OS.is_debug_build():
		print("FELL %s at %s, back to %s" % [who, at.snappedf(0.1), p.safe_point.snappedf(0.1)])
	p.teleport(p.safe_point + Vector3(0, 0.9, 0), false) # drop in from just above
	_fell.rpc(who, at)


@rpc("any_peer", "call_local", "reliable")
func _fell(who: String, at: Vector3) -> void:
	Fx.splash(self, Vector3(at.x, terrain.water_y, at.z))
	Sfx.play("splash", 1.0, 2.0, at)
	_empty_hands(who)


func ping() -> void:
	var u := usable(active) if me().mount == null else null
	var at := u.global_position if u else me().global_position + Vector3(sin(me().facing), 0, cos(me().facing)) * 1.6
	_ping.rpc(active, at, u.id if u else "")


## Tap on the world: point out the thing under the finger, or the ground.
func ping_at(screen: Vector2) -> void:
	var wall := me().mount
	if wall:
		var c := wall.cell_at(screen)
		if c >= 0:
			var m := wall.option_at(active, c)
			if m >= 0: # tapping what my tool can reach uses it
				me().aim_dir = m & 3
				wall.ask(m)
			else:
				_ping.rpc(active, wall.to_global(wall.face_of(wall.state.round, c)) + Vector3(0, -0.6, 0.4), "%s@%d" % [wall.id, c])
			return
	var best: Part = null
	var best_d := 74.0
	for part: Part in parts.values():
		if part is Machine or part is Gate or part is Bridge or part is Mover:
			continue
		if part is Rescue or part is HighFive or part is Pal and not part.visible or part is Pack or part is Fence or part is Creature or part is Swooper or part is Balloon or part.has_meta("gone") or part.get_parent().has_meta("gone"): # nothing to see there
			continue
		if part.global_position.y < me().global_position.y - 40.0 or part is Machines.TilePad and part.global_position.y < me().global_position.y - 4.0: # it only waits for a later round
			continue
		var at := part.global_position + Vector3(0, 0.1 if part is Machines.TilePad or part is Spot else 0.6, 0)
		if cam.is_position_behind(at):
			continue
		var d := cam.unproject_position(at).distance_to(screen)
		if d < best_d:
			best = part
			best_d = d
	if best:
		_ping.rpc(active, best.global_position, best.id)
		return
	var from := cam.project_ray_origin(screen)
	var dir := cam.project_ray_normal(screen)
	var y := me().global_position.y
	if dir.y < -0.05:
		_ping.rpc(active, from + dir * ((y - from.y) / dir.y), "")


@rpc("any_peer", "call_local", "reliable")
func _ping(who: String, at: Vector3, id: String) -> void:
	var c := Props.who_color(who)
	Sfx.play("ping_" + who, 1.0, 0.0, at)
	for i in 3:
		get_tree().create_timer(i * 0.35).timeout.connect(func():
			if is_inside_tree():
				Fx.ring(self, at + Vector3(0, 0.1, 0), c, 2.6, 0.7))
	var pin := Vox.node([[Vector3(0, 0.62, 0), Vector3(0.44, 0.44, 0.44), c, true], [Vector3(0, 0.30, 0), Vector3(0.24, 0.24, 0.24), c, true], [Vector3(0, 0.10, 0), Vector3(0.12, 0.2, 0.12), c, true]], 0.04)
	pin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(pin)
	pin.global_position = at + Vector3(0, 3.4, 0)
	var tw := pin.create_tween()
	tw.tween_property(pin, "global_position:y", at.y + 1.1, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pin, "rotation:y", TAU * 2.0, 3.6)
	tw.tween_property(pin, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(pin.queue_free)
	pinged.emit(who, at)
	if companion and who != ai:
		if "@" in id:
			companion.order_cell(int(id.get_slice("@", 1)))
		else:
			companion.order(id, at)


# --- Loop -------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not started or done:
		return
	clock += delta
	if fmod(clock, 0.5) < delta and linked():
		if is_host():
			_time_is.rpc(clock)
		else:
			_still_here.rpc_id(1)
	_keep_on(delta)
	_stray(delta)
	if is_host():
		for id: String in parts:
			if parts[id] is Machine and parts[id].get_meta("stage") == stage:
				(parts[id] as Machine).host_tick(delta)
		_rules(delta)
		_fights(delta)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.2
		var b := board_near()
		if b and b.readable(active):
			notes[b.id] = b
		var h := objective(active)
		if h != _hint:
			_hint = h
			objective_changed.emit()


var _early := 0 ## how often in a row the host's time was before mine


## The guest's clock follows that of the host, because a phone loses time when it stutters or is put
## away for a moment. News that comes late can only show a time that is too early, so a later time
## counts at once, and an earlier one only when it comes again and again.
@rpc("authority", "call_remote", "unreliable_ordered")
func _time_is(t: float) -> void:
	Net.hear_friend(1)
	_early = _early + 1 if t < clock - 0.15 else 0
	if t > clock or _early > 2:
		clock = t
		_early = 0


## The guest is in the level, also while it hangs on a wall and sends no steps.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _still_here() -> void:
	if is_inside_tree(): # else it still comes from the game before this one
		Net.hear_friend(multiplayer.get_remote_sender_id())


## The climbing view looks straight at the wall and keeps both explorers in it.
func _wall_view(wall: Crag, x: Vector3) -> Array:
	var f := friend().get_global_transform_interpolated().origin
	var gap := (f - x) if friend().mount == wall else Vector3(0, 3.0, 0)
	var mid := x + gap.limit_length(12.0) * 0.44
	var at := Vector3(lerpf(wall.global_position.x, mid.x, 0.45), mid.y + 1.7, wall.global_position.z - Crag.BACK * wall.state.round)
	var far := 11.6 + clampf(gap.length() - 4.0, 0.0, 9.0) * 1.0
	var yaw := cam_yaw - 0.17 # a little from the side, so holds stand out
	return [at, Vector3(sin(yaw) * far * 0.9, 1.3, cos(yaw) * far)]


func _process(delta: float) -> void:
	_shake = maxf(_shake - delta * 0.7, 0.0)
	eye.step(delta)
	_tread(delta)
	if me().aim_on:
		_look_along()


func trembling() -> float: return _shake


## For tests and pictures: the camera goes on by this part of its way, 1 is all of it.
func _place_camera(k: float) -> void:
	eye.step(0.0 if k >= 1.0 else -log(1.0 - k) / 6.5)


## How much of the way from an explorer's head to the camera over the shoulder is free, 0 to 1.
func free_way(from: Vector3, to: Vector3) -> float:
	var ball := SphereShape3D.new()
	ball.radius = 0.24
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = SOLID
	q.transform.origin = from
	q.motion = to - from
	var hit := get_world_3d().direct_space_state.cast_motion(q)
	return hit[0] if hit.size() > 0 else 1.0


const TURN := 1.45 ## so far to each side


## A finger drags across the empty part of the screen, or away from the jump or hand button: to the side it turns the
## camera, up and down it tilts it. Every centimetre counts the same; only at the very end it stops softly.
func turn_camera(by: Vector2) -> void:
	if eye.kind == "fight": # there the camera follows the animal
		return
	var s := by * (1280.0 / maxf(get_viewport().get_visible_rect().size.y * 16.0 / 9.0, 1.0)) * lerpf(0.5, 1.5, Settings.look)
	cam_yaw = _yield(cam_yaw, -s.x * 0.0048, TURN)
	cam_tilt = _yield(cam_tilt, -s.y * 0.0028, 0.30)
	eye.by_hand()


static func _yield(v: float, by: float, most: float) -> float:
	var left := clampf((most - v * signf(by)) / (most * 0.14), 0.0, 1.0)
	return clampf(v + by * left, -most, most)


## Where the camera stands behind an explorer.
func camera_back(_at: Vector3) -> Vector3:
	return Vector3(0, 4.9, 7.2) * (0.72 if done else 1.0)


func _lift(_at: Vector3) -> float: return 0.0


## Turns stick input into a world direction, following the camera.
func steer(v: Vector2) -> Vector2:
	if me().mount or me().cling:
		return v
	var k := pack()
	return v if k and k.foes()[0] is Boss else v.rotated(-eye.heading())
