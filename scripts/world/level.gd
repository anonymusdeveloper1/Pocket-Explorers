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
var offline := false ## automated checks only: a level without a room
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
var cam_yaw := 0.0
var active := "orange"
var rng := RandomNumberGenerator.new()
var use_at := Vector3.ZERO ## where the explorer stood when pressing the button
var notes := {} ## boards this explorer has read, by stage
var _building := 0 ## stage that new parts belong to
var _shake := 0.0
var _focus := Vector3.ZERO
var _tick := 0.0
var _hint := ""
var _zoom := 0.0
var _walls: StaticBody3D
var _wide := Vector3.ZERO
var _wide_scale := 1.5
var _wide_pull := 0.55
var end_yaw := 0.85 ## direction of the camera for the victory picture
var _wall_at: Array = []
var _climb := 0.0 ## how far the camera has moved to its climbing view
var _spot := 0.0 ## how far the camera has moved to a place of its own
var _spot_at: Array = []
var _aim := 0.0 ## how far the camera has moved to the aiming view
var _aim_since := 0.0
var _aim_drag := 0.0
var locked := "" ## target under the aiming point
var locked_at := Vector3.ZERO
var _near := 1.0 ## how much of its distance the camera may keep, 1 is all of it


func _ready() -> void:
	name = "Level"
	active = "orange" if offline else Net.my_character() # the parts already ask for it when they are built
	rng.seed = world_seed
	terrain = Terrain.new()
	add_child(terrain)
	_build()
	_building = -1
	for w: String in ["orange", "coral"]:
		var h := Rescue.new()
		h.of = w
		add_part(h, "rescue_" + w, Vector3.ZERO)
	_solidify()
	_settle_plants()
	for id: String in parts:
		parts[id].apply({}, true)
	for who in ["orange", "coral"]:
		var p := Player.new()
		p.who = who
		p.level = self
		p.position = spawn(0, who)
		p.local = offline or who == ai or Net.my_character() == who
		players[who] = p
		add_child(p)
		p.fell.connect(_on_fell)
	cam = Camera3D.new()
	cam.fov = 45
	cam.far = 160.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.make_current()
	_focus = me().global_position
	_place_camera(1.0)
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


## A more direct nudge, shown in the notebook.
func hint(who: String) -> String:
	return objective(who)


## Height below which an explorer has fallen in at this spot.
func fall_y(_p: Vector3) -> float:
	return terrain.water_y - 0.55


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
		started = true
		companion = Companion.new()
		companion.level = self
		companion.who = who
		add_child(companion)


## Host: the friend dropped out. Free whatever they were using.
func friend_gone() -> void:
	var p := friend()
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
	if _walls == null:
		_walls = StaticBody3D.new()
		_walls.name = "Barriers"
		_walls.collision_layer = UNSEEN
		add_child(_walls)
	var b := BoxShape3D.new()
	b.size = Vector3(x1 - x0, 24.0, z1 - z0)
	var c := CollisionShape3D.new()
	c.shape = b
	c.position = Vector3((x0 + x1) * 0.5, y0 + 12.0, (z0 + z1) * 0.5)
	_walls.add_child(c)


## Makes every decoration solid that stands where explorers walk, from the boxes
## it is built of. Parts of a puzzle look after themselves.
func _solidify() -> void:
	var thick := StaticBody3D.new()
	thick.name = "Decorations"
	add_child(thick)
	var thin := StaticBody3D.new()
	thin.name = "Posts"
	thin.collision_layer = THIN
	add_child(thin)
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		var frame := n.get_parent() is Machine and not (n.get_parent() is Crag or n.get_parent() is SlideFerry or n.get_parent() is Machines.TwinCarts or n.get_parent() is Machines.Canal or n.get_parent() is Machines2.StoneField)
		if m == null or not m.has_meta("boxes") or n.has_meta("optional") or _in_part(n) and not frame:
			continue
		var g := _place_of(n)
		if frame: # the fixed frame of a machine; low tiles stay walkable
			for b: Array in m.get_meta("boxes"):
				_solid_from([b], g, thick, thin, 0.62)
		elif n is MeshInstance3D:
			_solid_from(m.get_meta("boxes"), g, thick, thin)
		else:
			for at: Transform3D in n.get_meta("places", []):
				_solid_from(m.get_meta("boxes"), g * at, thick, thin)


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
		var stay := all.filter(func(at: Transform3D): return _leaves_way(m, g * at, free, keep))
		for at: Transform3D in stay:
			_solid_from(m.get_meta("boxes"), g * at, get_node("Decorations"), get_node("Posts"))
		if stay.size() < all.size():
			n.multimesh.instance_count = stay.size()
			for i in stay.size():
				n.multimesh.set_instance_transform(i, stay[i])
			n.set_meta("places", stay)
	settled = true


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
		c.transform = Transform3D(t.basis.orthonormalized(), t * (b[0] as Vector3))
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
		_tapped(Net.character_of(multiplayer.get_remote_sender_id()), at)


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
	if is_host() and parts.get(id) is TurnPost and parts[id].state.get("by", "") == Net.character_of(multiplayer.get_remote_sender_id()):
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
	_both_down = _both_down + delta if players.orange.down and players.coral.down else 0.0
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
	for t: Array in targets(active):
		var d: Vector3 = t[1] - from
		if d.dot(dir) <= 1.0:
			continue
		var off := d.normalized().angle_to(dir) / maxf(atan(float(t[2]) / d.length()) * 1.35, 0.028)
		if off < least:
			var q := PhysicsRayQueryParameters3D.create(from, t[1] - d.normalized() * (float(t[2]) + 0.2), SOLID)
			if space.intersect_ray(q).is_empty():
				least = off
				locked = t[0]
				locked_at = t[1]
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
		(parts[id] as Crag).host_move(Net.character_of(multiplayer.get_remote_sender_id()), m, from)


# --- Use button -----------------------------------------------------------------

func usable(who: String) -> Part:
	var p: Player = players[who]
	if p.down: # who sits on the floor can't use anything
		return null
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
		if part.has_meta("gone"): # it has sunk into the floor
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
	return u.prompt(who) if u else ("READ" if sign_near != "" and who == active else "")


var _asked := "" ## what the button was pressed for; the answer of the host may still be on its way


func press_use(down: bool) -> void:
	var p := me()
	var part: Part = usable(active) if down else parts.get(p.holding if p.holding != "" else _asked)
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
		_use(Net.character_of(multiplayer.get_remote_sender_id()), id, down, at)


## `at` comes from the phone that pressed the button and is always believed: the
## host's own copy can be behind during a Wi-Fi hiccup, and then the action would
## not match the label the player saw. Nobody competes here, so nobody cheats.
func _use(who: String, id: String, down: bool, at: Vector3) -> void:
	if who == "" or not parts.has(id) or done or down and players[who].down:
		return
	var part: Part = parts[id]
	use_at = at
	var near: bool = use_at.distance_to(part.global_position) < part.reach + 1.0
	if near or not down or players[who].carrying == id:
		var before := part.state.duplicate()
		part.host_use(who, down)
		if OS.is_debug_build() and down and part.state == before and not part is GoldGrip: # that one changes the boss instead
			print("USE ignored: ", who, " ", id, " carrying=", players[who].carrying, " state=", before)
	elif OS.is_debug_build():
		print("USE too far: ", who, " ", id, " at=", at, " part=", part.global_position)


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
	if not is_host():
		return
	var states := {}
	for id: String in parts:
		var s: Dictionary = parts[id].state.duplicate(true)
		if parts[id] is Mover:
			s.at = parts[id].goal
		if parts[id] is Boss: # where it is right now, not where it began
			s["_at"] = [parts[id].spot, parts[id]._to_yaw]
		states[id] = s
	var spots := {}
	for who: String in players:
		spots[who] = players[who].global_position if players[who].local else players[who].safe_point
	_begin.rpc(states, spots, stage, clock)
	for who: String in players: # who hangs on a cliff, and how everybody is
		_up.rpc(who, hearts[who] if hearts[who] > 0 else HEARTS)
		if players[who].cling:
			_hold_wall.rpc(who, players[who].cling.id, players[who].grip)
		if players[who].tool_on:
			_keep.rpc(who, true)
			_keep_dir.rpc(who, players[who].tool_dir)
	if done: # all is won already, so the friend sees the result as well
		_finish.rpc_id(multiplayer.get_remote_sender_id(), clock)


@rpc("authority", "call_local", "reliable")
func _begin(states: Dictionary, spots: Dictionary, at_stage: int, at_clock: float) -> void:
	if not Net.is_host():
		stage = at_stage
		clock = at_clock
		for who: String in spots:
			players[who].teleport(spots[who])
		for id: String in states:
			parts[id].state = states[id]
			parts[id].apply({}, true)
	started = true
	objective_changed.emit()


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
	notes.clear()
	stage_changed.emit(n)
	objective_changed.emit()


func finish() -> void:
	if done:
		return
	_finish.rpc(clock)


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
		p.facing = end_yaw - 0.22 + (0.2 if p.who == "orange" else -0.2)
		p.do_emote("cheer", 9.0)
	# stand side by side for the victory picture
	var mid := victory_spot((me().global_position + friend().global_position) * 0.5)
	var right := Vector3(cos(end_yaw - 0.22), 0, -sin(end_yaw - 0.22))
	for p: Player in players.values():
		if p.local:
			p.teleport(mid + right * (0.8 if p.who == "orange" else -0.8) + Vector3(0, 0.05, 0))
	Sfx.jingle("win", 5.0)
	finish_look()
	for i in 3:
		get_tree().create_timer(i * 0.8).timeout.connect(func():
			if is_inside_tree():
				Fx.confetti(self, _focus + Vector3(0, 0.5, 0)))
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


@rpc("authority", "call_local", "reliable")
func _restart() -> void:
	if companion:
		companion.reset()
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
	var p: Player = players[who]
	if not p.local:
		p._net_seen = false
	if is_host():
		if p.carrying != "":
			set_state(p.carrying, {"at": "pad", "by": ""})
		if p.holding != "":
			set_state(p.holding, {"by": ""})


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
		if part is Rescue or part is Pack or part is Fence or part is Creature or part is Swooper or part is Balloon or part.has_meta("gone") or part.get_parent().has_meta("gone"): # nothing to see there
			continue
		if part is Machines.TilePad and part.global_position.y < me().global_position.y - 4.0:
			continue
		var at := part.global_position + Vector3(0, 0.1 if part is Machines.TilePad else 0.6, 0)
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
	if is_host() and fmod(clock, 0.5) < delta and linked():
		_time_is.rpc(clock)
	_keep_on(delta)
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
	_early = _early + 1 if t < clock - 0.15 else 0
	if t > clock or _early > 2:
		clock = t
		_early = 0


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
	_place_camera(1.0 - exp(-6.5 * delta))


func _place_camera(k: float) -> void:
	var p := me()
	var x := p.get_global_transform_interpolated().origin
	var ahead := Vector3(p.velocity.x, 0, p.velocity.z) * 0.18
	if p.holding != "": # look toward the friend while standing at a control
		ahead = ((friend().global_position - x) * 0.32).limit_length(3.4)
	if done: # frame both explorers, leaving room for the results board
		ahead = (friend().global_position - x) * 0.5 + Vector3(-1.2, 0, 0.9)
	_focus = _focus.lerp(x + ahead + Vector3(0, 0.95, 0), k)
	var back := camera_back(p.global_position)
	_focus.y += _lift(p.global_position) * k
	var m := machine_near() if started and not done else null
	var fresh := _zoom < 0.02 # there is no view of another machine to glide over from
	if k >= 1.0:
		_zoom = 1.0 if m else 0.0
		_zoom_v = 0.0
	else: # like on a spring, so it starts, ends and turns back softly
		var dt := -log(1.0 - k) / 6.5
		_zoom_v += (((1.0 if m else 0.0) - _zoom) * 27.0 - _zoom_v * 10.4) * dt
		_zoom = clampf(_zoom + _zoom_v * dt, 0.0, 1.0)
	if m: # step back so the whole machine is in view, and glide over from the last one
		_over = 0.0 if m != _last_machine else move_toward(_over, 1.0, k * 0.4)
		_last_machine = m
		var over := 1.0 if fresh else minf(k * 0.8, 1.0) * _over
		_wide = _wide.lerp(m.view_at, over)
		_wide_scale = lerpf(_wide_scale, m.view_scale, over)
		_wide_pull = lerpf(_wide_pull, m.view_pull, over)
	back *= lerpf(1.0, _wide_scale, _zoom)
	var aim := _focus.lerp(_focus.lerp(_wide + Vector3(0, 0.5, 0), _wide_pull), _zoom)
	var w := Time.get_ticks_msec() * 0.001 # a swinging shake is softer to the eye than pure chance
	var j := Vector3(sin(w * 61.0) + sin(w * 37.0 + 1.0), sin(w * 53.0 + 2.0) + sin(w * 43.0), 0) * _shake * 0.32
	var yaw := cam_yaw - lerpf(0.22, 0.0, _zoom)
	var eye := aim + back.rotated(Vector3.UP, yaw)
	fresh = _climb < 0.05
	_climb = lerpf(_climb, 1.0 if p.mount and not done else 0.0, minf(k * 0.55, 1.0))
	if p.mount:
		_wall_at = _wall_view(p.mount, x) if fresh or _wall_at.is_empty() else [(_wall_at[0] as Vector3).lerp(_wall_view(p.mount, x)[0], k * 0.7), (_wall_at[1] as Vector3).lerp(_wall_view(p.mount, x)[1], k * 0.5)]
	if _climb > 0.002 and not _wall_at.is_empty():
		eye = eye.lerp(_wall_at[0] + _wall_at[1], _climb)
		aim = aim.lerp(_wall_at[0], _climb)
	var own := camera_for(p, x) if not done else []
	if not own.is_empty():
		_spot_at = own if _spot < 0.02 or _spot_at.is_empty() else [(_spot_at[0] as Vector3).lerp(own[0], minf(k * 1.3, 1.0)), (_spot_at[1] as Vector3).lerp(own[1], minf(k * 1.3, 1.0))]
	_spot = move_toward(_spot, 1.0 if not own.is_empty() else 0.0, k * 0.55)
	if _spot > 0.001 and not _spot_at.is_empty():
		var ease_ := smoothstep(0.0, 1.0, _spot)
		eye = eye.lerp(_spot_at[0], ease_)
		aim = aim.lerp(_spot_at[1], ease_)
	_aim = move_toward(_aim, 1.0 if p.aim_on and not done else 0.0, k * (1.3 if p.aim_on else 0.9))
	if _aim > 0.001: # close over the right shoulder, looking where the tool points
		var soft := smoothstep(0.0, 1.0, _aim)
		var look := p.aim_dir3()
		var side := Vector3(-cos(p.aim_yaw), 0, sin(p.aim_yaw))
		var close := x + Vector3(0, 1.62, 0) + side * 1.16 - look * 2.55
		eye = eye.lerp(close, soft)
		aim = aim.lerp(close + look * 9.0, soft)
	cam.fov = lerpf(45.0, 52.0, _aim)
	var beasts := pack() if started and not done else null
	if beasts:
		for c: Creature in beasts.foes():
			if c.fighting(): # round an animal, never through it
				var room := 3.3 if c is StormEagle else (2.4 if c is Boss else 1.1)
				var out := eye - c.heart()
				if out.length() < room:
					eye = c.heart() + (out.normalized() if out.length() > 0.01 else Vector3.UP) * room
	if _aim < 0.01:
		eye = _over_walls(eye)
	var free := _clear_view(x + Vector3(0, 1.1, 0), eye) if _aim > 0.01 or _spot < 0.98 or beasts == null or not beasts.foes()[0] is Boss else 1.0 # the camera of a boss stands where nothing is in its way
	_near = free if free < _near else lerpf(_near, free, minf(k * 0.5, 1.0)) # in at once, back out slowly
	eye = (x + Vector3(0, 1.1, 0)).lerp(eye, _near)
	cam.global_position = eye + j
	cam.look_at(aim + j * 0.5)
	_peep = move_toward(_peep, 1.0 if _hole and _spot < 0.9 else 0.0, get_process_delta_time() * 7.0)
	terrain.peep(x, cam.global_position, _peep)
	if p.aim_on:
		_look_along()


## Which part of the way from the explorer to the camera is free, 0.3 to 1. So the
## camera never ends up inside a wall or a rock. The wall of a gate does not count: it is thin, you only
## walk through it, and it gets a hole meanwhile.
func _clear_view(from: Vector3, to: Vector3) -> float:
	_hole = false
	var f := _free_way(from, to)
	if f >= 1.0:
		return 1.0
	if _aim < 0.01:
		for w: Array in _gate_walls():
			var out := _leaves(w, from, to, f)
			if out < 1.0:
				_hole = true
				return clampf(out + (1.0 - out) * _free_way(from.lerp(to, out), to), 0.3, 1.0)
	return clampf(f, 0.3, 1.0)


var _hole := false ## the wall of a gate is between the camera and you
var _peep := 0.0
var _over := 0.0 ## how fast the camera glides to the next machine; it starts softly
var _last_machine: Machine
var _zoom_v := 0.0
var _round := {} ## high walls the camera is near: [does it go round their end, or else: is it behind them already]
var _gates: Array = [] ## of all gates: [x, floor, [top behind, top in front], from z, to z]


func _gate_walls() -> Array:
	if _gates.is_empty():
		for g: Part in parts.values():
			if not g is Gate:
				continue
			var at := g.global_position
			var w := [at.x, at.y, [at.y + 4.0, at.y + 4.0], at.z - 2.1, at.z + 2.1]
			for side: int in [-1, 1]:
				for i in range(2, 24):
					var h := terrain.height(at.x, at.z + side * (i + 0.5))
					if h < at.y + 1.5: # its end
						break
					w[2][0 if side < 0 else 1] = maxf(w[2][0 if side < 0 else 1], h)
					w[3 if side < 0 else 4] = at.z + side * (i + 1.0)
			_gates.append(w)
	return _gates


## The way from an explorer to the camera is blocked at `f`. If that is this wall: where the way comes out
## of it again, else 2.
func _leaves(w: Array, from: Vector3, to: Vector3, f: float) -> float:
	var at := from.lerp(to, f)
	var top: float = w[2][1 if to.z > from.z else 0]
	if absf(at.x - w[0]) > 1.0 or at.y < w[1] - 0.5 or at.y > top + 0.5 or at.z < w[3] - 0.5 or at.z > w[4] + 0.5:
		return 2.0
	var d := to - from
	var out := 2.0
	for e: Array in [[d.x, w[0] + signf(d.x) * 0.85 - from.x], [d.y, top + 0.35 - from.y], [d.z, (w[4] + 0.35 if d.z > 0.0 else w[3] - 0.35) - from.z]]:
		if absf(e[0]) > 0.01 and e[1] / e[0] > f - 0.001:
			out = minf(out, e[1] / e[0])
	return out


## The camera passes a little above the wall of a gate, never through it. Round the end of a high one, and
## where that is too far away it changes the side at once, when you are through.
func _over_walls(eye: Vector3) -> Vector3:
	var you := me().global_position.x
	for w: Array in _gate_walls():
		var k: float = smoothstep(2.6, 1.0, absf(eye.x - w[0]))
		var beyond := maxf(w[3] - eye.z, eye.z - w[4])
		if k <= 0.0 or beyond > 1.8 or eye.y < w[1]:
			_round.erase(w[0])
			continue
		var up: float = w[2][1 if eye.z > (w[3] + w[4]) * 0.5 else 0] + 0.8 - eye.y
		if up < 3.0:
			eye.y += maxf(up, 0.0) * k * smoothstep(1.8, 0.5, beyond)
			continue
		if not _round.has(w[0]): # as long as it is near this wall, it stays with one of the two ways
			_round[w[0]] = [w[4] + 0.7 - eye.z < 2.6, you > w[0] + 1.0]
		var way: Array = _round[w[0]]
		if way[0]:
			eye.z += maxf(w[4] + 0.7 - eye.z, 0.0) * k
			continue
		if you > w[0] + 1.3 or you < w[0] + 0.5:
			way[1] = you > w[0] + 1.3
		eye.x = lerpf(eye.x, maxf(eye.x, w[0] + 0.95) if way[1] else minf(eye.x, w[0] - 0.95), smoothstep(1.8, 0.5, beyond))
	return eye


## The camera needs room where it stands and a free line to the explorer. What the line only passes does not count.
func _free_way(from: Vector3, to: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var seen := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, SOLID))
	var ball := SphereShape3D.new()
	ball.radius = 0.28
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = SOLID
	q.transform.origin = to
	if seen.is_empty() and space.intersect_shape(q, 1).is_empty():
		return 1.0
	q.transform.origin = from
	q.motion = to - from
	q.collision_mask = SOLID
	var hit := space.cast_motion(q)
	if hit.size() > 0 and hit[0] < 0.02: # the explorer leans against something
		return 1.0 if seen.is_empty() else clampf((from.distance_to(seen.position) - 0.35) / from.distance_to(to), 0.0, 1.0)
	return hit[0] if hit.size() > 0 else 1.0


## Where the camera stands behind an explorer.
func camera_back(_at: Vector3) -> Vector3:
	return Vector3(0, 4.9, 7.2) * (0.72 if done else 1.0)


func _lift(_at: Vector3) -> float: return 0.0


## Turns stick input into a world direction, following the camera.
func steer(v: Vector2) -> Vector2:
	if me().mount or me().cling:
		return v
	if _spot > 0.5:
		var k := pack()
		return v if k and k.foes()[0] is Boss else v.rotated(-cam_yaw)
	return v.rotated(-(cam_yaw - lerpf(0.22, 0.0, _zoom)))
