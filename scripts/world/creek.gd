class_name Creek
extends Level
## Challenge 1, Creek Crossing. A bridge latch and two scales, a freight lift
## with a delivery order, then a ferry and a raft maze between rocks. On the last
## meadow the mossy bridge turns out to be a turtle.

const MAZE := Vector2(64.0, -6.5) ## north-west corner of the raft maze
const EXIT_X := 82 ## where the raft lands
const SHORE_X := 98 ## the last creek
const BANK_X := 103 ## and behind it
const GATE_X := 107
const STONES := Rect2(98.0, 1.7, 5.0, 2.4) ## the way over the last creek, once the turtle sleeps again

var shape_latch := "cube" ## fits the bridge plate
var shape_decoy := "cross"
var first := "orange" ## who runs the lift first
var order: Clues ## delivery order of the four freight crates
var scales: Puzzles.Scales
var maze: Puzzles.Slide
var _finish_hold := 0.0


func title() -> String:
	return "Creek Crossing"


func spawn(s: int, who: String) -> Vector3:
	var z := 0.9 if who == "orange" else -0.9
	return [Vector3(0.5, 1.0, z), Vector3(27.0, 1.0, z + 0.5), Vector3(48.0, 1.0, z)][mini(s, 2)]


func fresh(kind: String) -> int:
	var b: Array = Bank.SEEDS[kind]
	return b[rng.randi_range(0, b.size() - 1)]


func _build() -> void:
	var shapes := ["cube", "cross", "tower"]
	for i in range(2, 0, -1): # shuffle with the shared seed, so both phones agree
		var j := rng.randi_range(0, i)
		var tmp: String = shapes[i]
		shapes[i] = shapes[j]
		shapes[j] = tmp
	shape_latch = shapes[0]
	shape_decoy = shapes[1]
	var swap := rng.randi() % 2 == 0
	first = "orange" if rng.randi() % 2 == 0 else "coral"
	order = Clues.create(4, fresh("clues4"))
	scales = Puzzles.Scales.new().make(fresh("scales"))
	maze = Puzzles.Slide.new().make(fresh("slide"))
	Atmosphere.add(self, Vector3(-50, -36, 0))
	Atmosphere.clouds(self, Vector3(44, 2, 0), 66.0, 9)
	_ground()
	_parts(swap)
	_dress()


func _ground() -> void:
	var t := terrain
	t.fill(-6, -7, 8, 7, 1)
	t.fill(14, -7, 25, 6, 1)
	t.fill(17, 8, 22, 11, 1) # side islet with the weights
	t.put(19, 7, 1, "stone")
	t.fill(25, -3, 46, 6, 1)
	t.fill(25, -9, 46, -3, 4)
	way(25, -9, 46, -3) # the upper bank
	t.clear(33, -3, 36, 0) # lift shaft
	t.fill(46, -6, 51, 6, 1)
	t.fill(58, -6, 64, 6, 1)
	t.fill(EXIT_X, -7, SHORE_X, 6, 1) # up to the rock, so nobody falls behind it in the fight
	t.fill(BANK_X, -6, 114, 6, 1)
	# cliffs behind, with a waterfall in every creek
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for x in range(-14, 122):
		var creek := x >= 8 and x < 14 or x >= 51 and x < 58 or x >= 66 and x < 81 or x >= SHORE_X and x < BANK_X
		var edge := -9 if creek or (x >= 25 and x < 46) else -7
		for z in range(-18, edge):
			if creek:
				t.put(x, z, 5, "dark")
				continue
			var h := 3 + int((edge - z) * 0.75) + r.randi_range(0, 1)
			if x >= 25 and x < 46:
				h += 3
			t.put(x, z, h, "grass" if r.randf() > 0.08 else "stone")
	for z in range(-7, 8): # walls between the stages
		for w: Array in [[24, 3], [46, 6], [GATE_X, 4]]:
			var h: int = w[1] + r.randi_range(0, 1) if z < 0 or w[0] == GATE_X else 3
			t.put(w[0], z, 1 if z >= -2 and z < 2 else h, "path" if z >= -2 and z < 2 else "grass")
	for z in range(-9, -3):
		t.put(46, z, 7)
	for x in range(-14, -6):
		for z in range(-9, 9):
			t.put(x, z, 3 + mini(-7 - x + 1, 3) + r.randi_range(0, 1))
	for x in range(114, 122):
		for z in range(-9, 9):
			t.put(x, z, 2 + mini(x - 113, 4) + r.randi_range(0, 1))
	for k in 26: # stones in the water
		var x := r.randi_range(-4, 60)
		var z := r.randi_range(8, 15)
		if x < 15 or x > 23:
			t.put(x, z, r.randi_range(0, 1), "stone")
	for p: Vector2i in [Vector2i(9, -7), Vector2i(12, -8), Vector2i(12, 5), Vector2i(52, -7), Vector2i(56, 6)]:
		t.put(p.x, p.y, 0 if p.x % 2 else 1, "stone")
	t.paint(-6, -1, 8, 1, "path")
	t.paint(3, 1, 8, 4, "path")
	t.paint(14, -1, 33, 1, "path")
	t.paint(15, 1, 19, 6, "path")
	t.paint(36, -1, 51, 1, "path")
	t.paint(36, 1, 43, 4, "path")
	t.paint(27, 1, 31, 5, "path")
	t.paint(26, -7, 45, -5, "path")
	t.paint(58, -3, 64, 6, "path")
	t.paint(EXIT_X, -1, 86, 1, "path")
	t.paint(BANK_X, -1, 113, 3, "path")
	t.paint(BANK_X + 1, -4, GATE_X, 5, "path")
	for g: float in [24.0, 46.0, float(GATE_X)]:
		barrier(g + 0.3, -12, g + 0.7, -2)
		barrier(g + 0.3, 2, g + 0.7, 14)
		barrier(g + 0.3, -2, g + 0.7, 2, 5.2)
	barrier(-8, -7.3, 25, -7.05) # hills behind the banks
	barrier(25, -9.3, 47, -9.05)
	barrier(47, -7.3, 116, -7.05)
	barrier(EXIT_X, 6.05, SHORE_X, 6.3) # nobody falls off the meadow in the middle of a fight
	for l: float in [-8.0, 8.0]: # the raft maze is the only way over
		barrier(EXIT_X - 0.2, minf(l, 0.0) - 3 if l < 0 else 6.6, EXIT_X + 0.1, -6.4 if l < 0 else 12.0)
	t.build()
	t.add_water(Rect2(-20, -20, 150, 60), Vector3(0, 0, 0.8))
	Horizon.add(self, t, "green", 1)


func _parts(swap: bool) -> void:
	_building = 0
	add_part(Lever.new(), "lever_a", Vector3(5.5, 1, 2.6), {"by": ""})
	add_part(Bridge.new(), "bridge", Vector3(8, 1, 0), {"down": false, "latched": false})
	var spots := [Vector3(18.0, 1, 9.6), Vector3(20.8, 1, 9.6)]
	if swap:
		spots.reverse()
	add_weight("w_latch", shape_latch, spots[0])
	add_weight("w_decoy", shape_decoy, spots[1])
	add_socket("latch", shape_latch, Vector3(16.6, 1, 3.4))
	var pips := [Vector3(-3.4, 1, 1.8), Vector3(0.8, 1, 5.2), Vector3(3.0, 1, -5.4), Vector3(15.2, 1, 5.0), Vector3(21.8, 1, 4.6), Vector3(18.4, 1, 1.9)]
	for i in 6:
		add_weight("p%d" % i, "p%d" % scales.cfg.pips[i], pips[i])
	for i in 2:
		var sc := Machines.Scale.new()
		sc.target = scales.cfg.targets[i]
		add_part(sc, "scale_%d" % i, Vector3(18.2 + i * 3.6, 1, -3.0))
	_sign("b_scales", Vector3(15.3, 1, -2.6), "Two scales", [["Every weight shows its number in dots."], ["Load each scale to exactly its target."], ["One or two weights stay unused."], ["Changed your mind? Pick a weight up again."]])
	add_part(Gate.new(), "gate_a", Vector3(24.5, 1, 0), {"open": false})

	_building = 1
	add_part(Lever.new(), "lift_lever", Vector3(29.5, 1, 2.6), {"by": "", "only": first})
	var lift := Mover.new()
	lift.size = Vector3(2.9, 0.3, 2.9)
	lift.to = Vector3(34.5, 4.0, -1.5)
	add_part(lift, "lift", Vector3(34.5, 1.0, -1.5))
	for i in 4: # crates 0 and 1 start above and belong below, 2 and 3 the reverse
		add_weight("f%d" % i, "g%d" % i, [Vector3(27.8, 4, -6), Vector3(31.0, 4, -6), Vector3(38.0, 1, 4.8), Vector3(41.4, 1, 4.8)][i])
		add_socket("s%d" % i, "g%d" % i, [Vector3(38.6, 1, 1.6), Vector3(42.4, 1, 1.6), Vector3(38.6, 4, -6), Vector3(42.4, 4, -6)][i])
	_sign("b_freight", Vector3(31.4, 1, 4.6), "Freight lift", [["Hold the lever to lift, let go to lower."], ["After each delivery the lever changes hands."], ["The crates must arrive in one exact order."], ["Your boards hold the clues. Compare them!"]])
	_sign("b_fo", Vector3(27.0, 1, 4.9), "Delivery order", OrderLock.lines(order, "orange", true), "orange")
	_sign("b_fc", Vector3(35.0, 1, 4.9), "Delivery order", OrderLock.lines(order, "coral", true), "coral")
	add_part(Gate.new(), "gate_b", Vector3(46.5, 1, 0), {"open": false})

	_building = 2
	_wheel("k0", Vector3(48.6, 1, 3.4))
	_wheel("k1", Vector3(60.0, 1, 3.4), true)
	var rel := Lever.new()
	rel.kind = "button"
	rel.label = "USE"
	add_part(rel, "release", Vector3(60.6, 1, -4.6), {"done": false})
	var f := Mover.new()
	f.to = Vector3(56.5, 1, 0)
	f.hum = "loop_water"
	f.stop = "place"
	add_part(f, "ferry", Vector3(52.5, 1, 0))
	_sign("b_ferry", Vector3(48.4, 1, -4.0), "The ferry", [["Hold the wheel: the ferry goes to the other side."], ["Let go and hold again: it comes back."], ["The far wheel is locked. Someone has to free it."]])
	var sf := SlideFerry.new()
	sf.begin([maze])
	sf.land = Vector3(EXIT_X + 1.6, 1, 0)
	sf.view_at = Vector3(MAZE.x + 9.1, 1, MAZE.y + 7.0)
	sf.view_scale = 2.1
	sf.view_pull = 0.72
	sf.view_area = Rect2(MAZE.x - 2.0, MAZE.y - 1, 21.5, 15)
	add_part(sf, "raft", Vector3(MAZE.x, 1, MAZE.y))
	_sign("b_raft", Vector3(61.8, 1, -2.4), "The raft", [["Both ride the raft. It slides until a rock stops it."], ["Orange steers east and west."], ["Coral steers north and south."], ["Stop exactly at the green dock. Plan ahead!"]])
	Mossback.settle(self, rng)
	add_part(Lever.new(), "h1", Vector3(GATE_X - 2.4, 1, -3.4), {"by": "", "locked": true})
	add_part(Lever.new(), "h2", Vector3(GATE_X - 2.4, 1, 3.4), {"by": "", "locked": true})
	add_part(Gate.new(), "gate_c", Vector3(GATE_X + 0.5, 1, 0), {"open": false})


func _sign(id: String, at: Vector3, title_: String, lines: Array, only := "") -> void:
	var b := Board.new()
	b.title = title_
	b.lines = lines
	b.only = only
	add_part(b, id, at)


func _wheel(id: String, pos: Vector3, locked := false) -> void:
	var l := Lever.new()
	l.kind = "wheel"
	add_part(l, id, pos, {"by": "", "locked": locked})


func refuse_place(w: Weight, s: Socket) -> String:
	if stage == 1 and s.id.begins_with("s") and int(w.id.substr(1)) != order.cfg.answer[delivered()]:
		return "Not this one yet. Check the delivery order"
	return ""


func delivered() -> int:
	var n := 0
	for i in 4:
		n += 1 if parts["s%d" % i].state.filled != "" else 0
	return n


# --- Rules (host only) -----------------------------------------------------------

func _rules(delta: float) -> void:
	match stage:
		0: _stage_bridge()
		1: _stage_lift(delta)
		2: _stage_ferries(delta)


func _everyone(test: Callable) -> bool:
	return test.call(players.orange.global_position) and test.call(players.coral.global_position)


func _stage_bridge() -> void:
	var b := parts.bridge as Bridge
	if parts.latch.state.filled != "" and not b.state.latched:
		set_state("bridge", {"latched": true, "down": true})
	var down: bool = parts.lever_a.held() or b.state.latched
	if down != b.state.down:
		set_state("bridge", {"down": down})
	if b.state.latched:
		if not parts.gate_a.state.open and parts.scale_0.right() and parts.scale_1.right() and _everyone(func(p): return p.x > 14.0):
			set_state("gate_a", {"open": true})
		if parts.gate_a.state.open and _everyone(func(p): return p.x > 25.4):
			next_stage()


func _stage_lift(delta: float) -> void:
	var lift := parts.lift as Mover
	lift.dir = 1.0 if parts.lift_lever.held() else -1.0
	lift.drive(delta, 1.9)
	var n := delivered()
	var op := first if n % 2 == 0 else other(first)
	if n < 4 and parts.lift_lever.state.only != op:
		set_state("lift_lever", {"only": op, "by": ""})
	if n == 4 and not parts.gate_b.state.open:
		set_state("gate_b", {"open": true})
	if parts.gate_b.state.open and _everyone(func(p): return p.x > 47.3):
		next_stage()


## A held wheel moves its ferry to the other side and stops there. It goes back when somebody lets go and holds again,
## or steps aboard while the wheel is held. Let go on the way with a passenger, and it goes on where it was going.
func _ferry(m: Mover, wheels: Array, delta: float, secs: float, limit := 1.0) -> bool:
	var on: bool = wheels.any(func(w): return parts[w].held())
	var aboard: bool = players.values().any(func(p): return p.platform_id == m.id)
	var ashore: bool = m.goal.x < 0.01 or m.goal.x > limit - 0.01
	var empty: float = m.get_meta("empty", 9.0) # seconds since the last one left it; a hop on the spot is shorter
	var came: bool = m.get_meta("came", false) # jumped aboard over the last gap, before it has landed
	if not aboard and empty > 1.0:
		came = false
	elif aboard and empty > 1.0 and not ashore and (m.goal.x < limit * 0.5) == (m.dir < 0.0):
		came = true
	if on and (not m.get_meta("on", false) and (ashore or not aboard) or ashore and aboard and (empty > 1.0 or came)):
		m.dir = -1.0 if m.goal.x > 0.5 else 1.0
		came = false
	m.set_meta("came", came)
	m.set_meta("on", on)
	m.set_meta("empty", 0.0 if aboard else empty + delta)
	return on and not m.drive(delta, secs, limit)


func _stage_ferries(delta: float) -> void:
	_ferry(parts.ferry, ["k0", "k1"], delta, 2.6)
	if parts.release.state.done and parts.k1.state.locked:
		set_state("k1", {"locked": false})
	if solved(2) and parts.h1.state.locked:
		set_state("h1", {"locked": false})
		set_state("h2", {"locked": false})
	var both: bool = parts.h1.held() and parts.h2.held()
	_finish_hold = _finish_hold + delta if both else 0.0
	if _finish_hold > 0.8 and not parts.gate_c.state.open:
		set_state("gate_c", {"open": true})
	if parts.gate_c.state.open and _everyone(func(p): return p.x > GATE_X + 1.6):
		finish()


## The raft has landed; then the turtle has to be tipped over three times.
func puzzle_done(s: int) -> bool:
	return s == 2 and (parts.raft as SlideFerry).solved()


func solved(s: int) -> bool:
	return puzzle_done(s) and parts.pack_boss.state.done


func skip_to_boss() -> void:
	set_state("k1", {"locked": false})
	set_state("release", {"done": true})
	set_state("gate_a", {"open": true})
	set_state("gate_b", {"open": true})
	solve_now("raft")
	stage = 2
	notes.clear()
	for who: String in players:
		players[who].teleport(parts.pack_boss.start_at[0 if who == "orange" else 1])
	objective_changed.emit()


## The five stones in the last creek carry you as soon as they are up.
func walk_height(x: float, z: float) -> float:
	if x >= SHORE_X and x < BANK_X and parts.has("boss") and (parts.boss as Mossback).crossing() and STONES.has_point(Vector2(x, z)):
		return 1.0
	return super(x, z)


# --- What each explorer should do next ---------------------------------------------

func objective(who: String) -> String:
	var p: Player = players[who]
	var x := p.global_position.x
	var fx: float = players[other(who)].global_position.x
	var name_f := other(who).capitalize()
	match stage:
		0:
			if parts.gate_a.state.open:
				return "Go through the gate together"
			if parts.bridge.state.latched:
				if parts.scale_0.right() and parts.scale_1.right():
					return "Both scales match! Meet at the gate"
				return "Load both scales to their numbers"
			if x < 14.0:
				if p.holding != "":
					return "Keep holding for %s" % name_f if fx < 14.0 else "Hold on! %s needs a weight" % name_f
				return "Cross the bridge now" if parts.lever_a.held() else "Hold the bridge lever"
			if p.carrying != "":
				return "Set it on the matching plate"
			return "Find the weight that fits the plate"
		1:
			if parts.gate_b.state.open:
				return "Head to the next gate"
			var n := delivered()
			if who == parts.lift_lever.state.only:
				return "Delivery %d of 4: run the lift" % (n + 1)
			return "Delivery %d of 4: carry the right crate" % (n + 1)
		_:
			if parts.gate_c.state.open:
				return "Step through the gate together!"
			if fighting():
				if p.down:
					return "Your friend has to help you up"
				return "Help your friend up!" if players[other(who)].down else parts.boss.task(who)
			if parts.pack_boss.state.done:
				return "Hold both gate handles at once" if x > SHORE_X and fx > SHORE_X else "Over the stones to the gate!"
			if x > EXIT_X and fx > EXIT_X:
				return "Look at that mossy bridge"
			if x < 57.8:
				return "Hold the wheel, or ride across" if fx < 57.8 else ("Ride the ferry to %s" % name_f if parts.release.state.done else "Wait for %s to free the wheel" % name_f)
			if fx < 57.8:
				return "Bring %s across with the wheel" % name_f if parts.release.state.done else "Free the ferry wheel here"
			if p.platform_id == "raft":
				return "Off the raft, onto the meadow!" if parts.raft.solved() else "Steer to the green dock together"
			return "Board the raft with %s" % name_f if x < EXIT_X else "Wait for %s" % name_f


func hint(who: String) -> String:
	if fighting():
		return parts.boss.hint(who)
	match stage:
		0: return "Hold the lever while the friend crosses and latches the bridge with the matching shape. Then share out the dotted weights: start with the largest ones." if not parts.bridge.state.latched else "Add up all the dots you have. The two targets together tell you how much must stay unused."
		1: return "Read your own board aloud. Together the clues leave only one order. The next crate is number %d." % (delivered() + 1)
	if parts.raft.solved():
		return "Go on together. The gate at the end opens when both of you hold a handle." if parts.pack_boss.state.done else "Go onto the meadow together and look at the mossy bridge."
	return "Work backwards from the green dock: which rock could stop you in that row or column?" if players[who].global_position.x > 57.8 else "One rides, one turns the wheel. The first to arrive presses the gold button to free the far wheel."


# --- Dressing ------------------------------------------------------------------------

func _dress() -> void:
	for c: Array in [[11.0, 6.0], [54.5, 7.0], [73.5, 14.0], [100.5, 5.0]]:
		var w := Props.waterfall(c[1] - 0.2, 5.4)
		w.position = Vector3(c[0], 2.35, -8.9)
		add_child(w)
		var top := Props.waterfall(c[1] - 0.2, 9.0)
		top.rotation.x = -PI / 2
		top.position = Vector3(c[0], 5.06, -13.4)
		add_child(top)
		var m := Fx.mist(c[1])
		m.position = Vector3(c[0], -0.2, -8.3)
		add_child(m)
	for l: Vector3 in [Vector3(-3.4, 1, -4.4), # the one at x 82.9 stands between two places where the raft may land
		 Vector3(7.1, 1, -4.6), Vector3(15.1, 1, -4.8), Vector3(23.0, 1, 4.6), Vector3(26.4, 1, -2.0), Vector3(44.6, 1, 4.6), Vector3(44.4, 4, -8.0), Vector3(26.6, 4, -8.0), Vector3(47.9, 1, -4.6), Vector3(58.9, 1, -5.0), Vector3(82.9, 1, -3.93), Vector3(106.0, 1, -5.2), Vector3(106.0, 1, 5.2)]:
		var n := Props.lantern()
		n.position = l
		add_child(n)
	for c: Array in [[Vector3(-4.6, 1, 3.6), 1.0, 0.3], [Vector3(-4.4, 2, 3.7), 0.6, 0.8], [Vector3(44.4, 1, -2.48), 0.9, 0.0], [Vector3(31.0, 4, -8.2), 0.9, 0.5]]:
		var cr := Props.crate(c[1])
		cr.position = c[0]
		cr.rotation.y = c[2]
		add_child(cr)
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3.ONE * c[1]
		cs.shape = bs
		cs.position.y = c[1] * 0.5
		sb.add_child(cs)
		sb.position = c[0]
		add_child(sb)
	var fences := []
	for f: Array in [[-2, 6.6], [0.2, 6.6], [2.4, 6.6], [15.5, -6.6], [17.7, -6.6], [19.9, -6.6], [38, 5.7], [40.2, 5.7], [59.4, 5.7], [83.1, 5.9], [85.1, 5.9], [87.1, 5.9], [89.2, 5.9], [91.2, 5.9], [93.2, 5.9], [95.2, 5.9], [109.5, 5.7], [111.7, 5.7]]:
		fences.append(Transform3D(Basis(), Vector3(f[0], 1, f[1])))
	for x: float in [29.0, 31.2, 38.4, 40.6]: # rail along the upper ledge
		fences.append(Transform3D(Basis(), Vector3(x, 4, -3.2)))
	Props.scatter(self, Props.fence_mesh(), fences)
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var near := [[], [], []]
	var far := [[], [], []]
	for x in range(-13, 121, 3):
		var creek := x >= 7 and x < 15 or x >= 50 and x < 59 or x >= 64 and x < 82 or x >= SHORE_X - 1 and x < BANK_X + 1
		if creek:
			continue
		for row in 2:
			var px := x + r.randf_range(-0.8, 0.8)
			var pz := -10.6 - row * 3.6 + r.randf_range(-0.9, 0.9)
			if x >= 24 and x < 48:
				pz -= 1.2
			var at := Vector3(px, terrain.height(px, pz), pz)
			(near if row == 0 else far)[r.randi() % 3].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.35)), at))
	for rk: Vector2i in maze.cfg.rocks: # rocks of the raft maze, too tall to climb
		var c := SlideFerry.CELL
		var at := Vector3(MAZE.x + (rk.x + 0.5) * c, 0, MAZE.y + (rk.y + 0.5) * c)
		var rock := Vox.node([[Vector3(0, 0.3, 0), Vector3(2.3, 2.8, 2.3), Props.GREY_D], [Vector3(0.2, 1.9, -0.1), Vector3(1.6, 1.0, 1.6), Props.GREY], [Vector3(-0.3, 2.6, 0.2), Vector3(0.9, 0.7, 0.9), Props.GREY.lightened(0.1)], [Vector3(0.75, 1.55, 0.7), Vector3(0.6, 0.4, 0.6), Props.LEAF]], 0.08)
		rock.position = at
		add_child(rock)
	var dock := Vox.node([[Vector3.ZERO, Vector3(2.4, 0.12, 2.4), Color(0.35, 1.0, 0.55), true]], 0.0)
	dock.position = Vector3(MAZE.x + (maze.cfg.to.x + 0.5) * SlideFerry.CELL, -0.28, MAZE.y + (maze.cfg.to.y + 0.5) * SlideFerry.CELL)
	add_child(dock)
	var solid := StaticBody3D.new() # trees standing where people walk
	solid.set_meta("slip", true)
	add_child(solid)
	for p: Array in [[-4.2, -4.6], [5.6, -5.4], [22.6, -5.9], [29.6, -8.2], [35.0, -8.2], [49.8, -5.0], [62.6, -5.4], [104.4, -5.4], [111.4, -4.2], [108.9, -5.3]]: # none in front of the last picture
		var y := terrain.height(p[0], p[1])
		near[int(absf(p[0]) * 3) % 3].append(Transform3D(Basis(Vector3.UP, p[0]).scaled(Vector3.ONE * 0.92), Vector3(p[0], y, p[1])))
		var tc := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.38
		cyl.height = 3.0
		tc.shape = cyl
		tc.position = Vector3(p[0], y + 1.5, p[1])
		solid.add_child(tc)
	for i in 3:
		Props.scatter(self, Props.tree_mesh(i), near[i])
		Props.scatter(self, Props.tree_mesh(i, true), far[i], false)
	Camp.decorate(self, terrain, Rect2(-13, -14, 133, 25), 0.30, 23, _busy)
	for x: float in [6.0, 30.0, 55.0, 74.0, 92.0, 108.0]:
		var m := Fx.motes(Vector3(12, 2.5, 6), 26)
		m.position = Vector3(x, 3.5, 0)
		add_child(m)
		var lv := Fx.leaves(Vector3(11, 1, 5))
		lv.position = Vector3(x, 7.0, -4)
		add_child(lv)
	for x: float in [3.0, 21.0, 40.0, 60.0, 106.0]:
		for i in 2:
			var ray := Props.sun_ray(Vector2(2.2, 15), 0.11)
			ray.position = Vector3(x + i * 3.2, 7.0, -7.4)
			ray.rotation_degrees = Vector3(0, 0, -28 - i * 5)
			add_child(ray)


## Keeps plants off the paths people use and away from puzzle objects.
func _busy(x: float, z: float) -> bool:
	if x > EXIT_X - 1.0 and x < BANK_X + 1.0 and z > -5.9 and z < 6.0: # the turtle needs room
		return true
	for p: Part in parts.values():
		if Vector2(p.position.x - x, p.position.z - z).length() < 1.7:
			return true
	return false
