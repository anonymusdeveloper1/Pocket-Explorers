class_name Trail
extends Level
## Shared frame for the machine worlds: three rooms in a row, each closed by a
## gate that opens when its puzzle is solved. The last gate also needs both
## explorers to hold a handle at the same time.

var rooms: Array = [] ## [first x, last x, gate z] per room
var wall_kind := "dark"
var _handles := 0.0


func fresh(kind: String) -> int:
	var b: Array = Bank.SEEDS[kind]
	return b[rng.randi_range(0, b.size() - 1)]


func rect(k: int, z0 := -9.0, z1 := 9.0) -> Rect2:
	return Rect2(rooms[k][0] - 0.5, z0, rooms[k][1] - rooms[k][0], z1 - z0)


func spawn(s: int, who: String) -> Vector3:
	var r: Array = rooms[mini(s, 2)]
	var gz: int = 0 if s == 0 else rooms[s - 1][2]
	return Vector3(r[0] + 1.6, 1.0, gz + (0.9 if who == "orange" else -0.9))


func floor_room(k: int, z0: int, z1: int, kind := "path") -> void:
	terrain.fill(rooms[k][0], z0, rooms[k][1], z1, 1, kind)


## Wall with a gate at the end of a room.
func close_room(k: int, z0: int, z1: int, h := 5) -> void:
	var x: int = rooms[k][1]
	var gz: int = rooms[k][2]
	_cross_wall(x, gz, z0, z1, h)
	barrier(rooms[k][0] - 1, z0 - 0.3, x + 1, z0 - 0.05) # hills behind the room
	_building = k
	add_part(Gate.new(), "gate_%d" % k, Vector3(x + 0.5, 1, gz), {"open": false})
	if k == 2:
		for i in 2:
			var l := Lever.new()
			add_part(l, "h%d" % (i + 1), Vector3(x - 3.0, 1, gz + (-3.2 if i == 0 else 3.2)), {"by": "", "locked": true})


## A wall across the way with a gap for a gate.
func _cross_wall(x: int, gz: int, z0: int, z1: int, h: int) -> void:
	for z in range(z0, z1):
		var gap := z >= gz - 2 and z < gz + 2
		terrain.put(x, z, 1 if gap else h + (absi(z * 7 + x) % 2), "path" if gap else wall_kind)
	barrier(x + 0.3, z0 - 4, x + 0.7, gz - 2)
	barrier(x + 0.3, gz + 2, x + 0.7, z1 + 6)
	barrier(x + 0.3, gz - 2, x + 0.7, gz + 2, 5.2) # above the arch


## The hall of a boss behind the last puzzle: a wall with a door of its own at x. The door opens when
## the puzzle is solved and shuts behind both; then the fight begins.
func boss_hall(b: Boss, x: int, gz: int, z0: int, z1: int, at: Vector3, first: Dictionary, h := 5) -> Pack:
	_cross_wall(x, gz, z0, z1, h)
	_building = 2
	add_part(Gate.new(), "gate_boss", Vector3(x + 0.5, 1, gz), {"open": false})
	add_part(b, "boss", at, first)
	var k := Pack.new()
	k.area = Rect2(x + 1.0, z0, rooms[2][1] - x - 0.8, z1 - z0) # as far as somebody can lean against the doors
	k.waves = [["boss"]]
	k.may_start = func(): return puzzle_done(2) and not parts.gate_boss.state.open
	k.start_at = [Vector3(x + 3.0, 1.05, gz + 0.9), Vector3(x + 3.0, 1.05, gz - 0.9)]
	return add_part(k, "pack_boss", Vector3(x + 0.5, 1, gz), {"on": false, "wave": 0, "done": false})


## The boss comes to the room of the third puzzle itself. As soon as the fight begins, the parts
## named in `make_room` sink into the floor. at: where it is, first: its first state.
func boss_room(b: Boss, area: Rect2, floor_: float, at: Vector3, first: Dictionary, make_room: Array, starts: Array) -> Pack:
	add_part(b, "boss", at, first)
	gone = make_room
	for id: String in gone: # scenery becomes solid for good, but these have to go
		for n: Node in parts[id].find_children("*", "GeometryInstance3D", true, false):
			n.set_meta("optional", true)
	var k := Pack.new()
	k.area = area
	k.waves = [["boss"]]
	k.may_start = func(): return puzzle_done(2) and _since_puzzle > 2.2
	k.start_at = starts
	return add_part(k, "pack_boss", Vector3(area.get_center().x, floor_, area.get_center().y), {"on": false, "wave": 0, "done": false})


var gone: Array = [] ## ids of parts that make room for the boss
var gone_deep := 3.4 ## how far they sink
var _gone := 0.0 ## 1: they are gone
var _since_puzzle := 0.0
var _shapes: Array = []


func _physics_process(delta: float) -> void:
	super(delta)
	if stage == 2 and parts.has("pack_boss"):
		_since_puzzle = _since_puzzle + delta if puzzle_done(2) else 0.0
	if gone.is_empty():
		return
	var away: bool = parts.pack_boss.state.on or parts.pack_boss.state.done
	if away == (_gone >= 1.0) and away == (_gone > 0.0):
		return
	var b := parts.boss as Boss
	if away and _gone == 0.0 and (not b.state.mode in ["still", "enter"] or b.state.mode == "enter" and b._t > 1.5): # whoever joins later finds them gone already
		_gone = 0.999
	elif away and _gone == 0.0:
		Sfx.play("slab", 0.7, 3.0, parts.pack_boss.global_position)
		shake(0.2)
	_gone = move_toward(_gone, 1.0 if away else 0.0, delta / 1.3)
	if away and _shapes.is_empty() or not away and not _shapes.is_empty():
		if away:
			for id: String in gone:
				parts[id].set_meta("gone", true)
				_shapes.append_array(parts[id].find_children("*", "CollisionShape3D", true, false).filter(func(c): return not c.disabled))
		else:
			for id: String in gone:
				parts[id].remove_meta("gone")
		for c: CollisionShape3D in _shapes:
			c.set_deferred("disabled", away)
		if not away:
			_shapes = []
		if companion:
			companion.remap(parts.pack_boss.area)
	for id: String in gone:
		var p: Part = parts[id]
		if not p.has_meta("floor"):
			p.set_meta("floor", p.position.y)
		p.position.y = float(p.get_meta("floor")) - gone_deep * smoothstep(0.0, 1.0, _gone)
		p.visible = _gone < 1.0


func add_board(id: String, at: Vector3, title_: String, only: String, lines: Array, source := Callable()) -> Board:
	var b := Board.new()
	b.title = title_
	b.only = only
	b.lines = lines
	b.source = source
	return add_part(b, id, at)


func add_knob(m: Machine, id: String, at: Vector3, index: int, caption: String, only: String, label := "PUSH") -> Knob:
	var k := Knob.new()
	k.machine = m
	k.index = index
	k.caption = caption
	k.only = only
	k.label = label if caption != "START OVER" else caption
	return add_part(k, id, at)


func solved(s: int) -> bool:
	return puzzle_done(s) and (s < 2 or not parts.has("pack_boss") or parts.pack_boss.state.done)


func _rules(delta: float) -> void:
	var g: Part = parts["gate_%d" % stage]
	if stage == 2 and parts.has("gate_boss"): # open until both are in
		var in_: float = parts.gate_boss.global_position.x + 1.6
		var open: bool = puzzle_done(2) and not parts.pack_boss.state.on and not (players.orange.global_position.x > in_ and players.coral.global_position.x > in_)
		if parts.gate_boss.state.open != open:
			set_state("gate_boss", {"open": open})
	if not g.state.open and solved(stage):
		if stage < 2:
			set_state(g.id, {"open": true})
		else:
			if parts.h1.state.locked:
				set_state("h1", {"locked": false})
				set_state("h2", {"locked": false})
			_handles = _handles + delta if parts.h1.held() and parts.h2.held() else 0.0
			if _handles > 0.8:
				set_state(g.id, {"open": true})
	if g.state.open:
		var x: float = rooms[stage][1] + 1.6
		if players.orange.global_position.x > x and players.coral.global_position.x > x:
			if stage < 2:
				next_stage()
			else:
				finish()


func objective(who: String) -> String:
	if parts["gate_%d" % mini(stage, 2)].state.open:
		return "Go through the gate together"
	if stage == 2 and solved(2):
		return "Hold both gate handles at once"
	if stage == 2 and parts.has("boss") and puzzle_done(2):
		var b: Boss = parts.boss
		if parts.pack_boss.active():
			if players[who].down:
				return "Your friend has to help you up"
			if players[other(who)].down:
				return "Help your friend up!"
			return "Well done!" if b.over() else b.task(who)
		return "Go through the door together" if parts.has("gate_boss") else "Something is coming..."
	return task(stage, who)


func task(_s: int, _who: String) -> String:
	return ""


## Ground behind the last gate, where the explorers celebrate.
func finish_ground(z0: int, z1: int, kind := "grass") -> void:
	terrain.fill(rooms[2][1] + 1, z0, rooms[2][1] + 11, z1, 1, kind)


var leaves: Array[Color] = Props.LEAVES ## of the trees in this world: below, middle, above


func trees(spots: Array) -> void:
	var by := [[], [], []]
	var solid := StaticBody3D.new()
	solid.set_meta("slip", true)
	add_child(solid)
	for p: Array in spots:
		var y := terrain.height(p[0], p[1])
		by[absi(int(p[0] * 3)) % 3].append(Transform3D(Basis(Vector3.UP, p[0]).scaled(Vector3.ONE * (p[2] if p.size() > 2 else 0.95)), Vector3(p[0], y, p[1])))
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = 0.38
		s.height = 3.0
		c.shape = s
		c.position = Vector3(p[0], y + 1.5, p[1])
		solid.add_child(c)
	for i in 3:
		Props.scatter(self, Props.tree_mesh(i, false, leaves), by[i])


func lanterns(spots: Array) -> void:
	for p: Vector3 in spots:
		var n := Props.lantern()
		n.position = p
		add_child(n)


func busy(x: float, z: float) -> bool:
	for p: Part in parts.values():
		if Vector2(p.global_position.x - x, p.global_position.z - z).length() < 1.6:
			return true
	return false
