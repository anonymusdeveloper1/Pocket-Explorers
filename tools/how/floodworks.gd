extends RefCounted
## The strips of Floodworks: tanks, canals, the balance, and Valvejaw in his lock. See tools/how.gd.

const BLUE := Color(0.36, 0.80, 1.0) ## arrows of the water
const LINE := Color(0.20, 0.95, 0.42)


## The camera, and no sparks in the air: one that floats close by would cover half of the picture.
func _look(t: HowTool, eye: Vector3, at: Vector3, fov := 38.0) -> void:
	for n in t.lv.get_children():
		if n is CPUParticles3D and n.lifetime == 6.0:
			n.visible = false
	t.look(eye, at, fov)


## The water rises here, or it sinks: an arrow that stands upright wherever the camera is.
func _rise(t: HowTool, at: Vector3, up := true, long := 100.0) -> void:
	var p := t.seen(at)
	var half := Vector2(0, (-0.5 if up else 0.5) * long)
	t.flat_arrow(PackedVector2Array([p - half, p + half]), BLUE, 14.0)


# --- 1: three tanks --------------------------------------------------------------------------

const GAP := 3.5 ## metres between two tanks, closer than in the game


## Tanks of these sizes with so much water in them, and with green lines if there are any in `goal`.
func _tanks(t: HowTool, caps: Array, water: Array, goal: Array = []) -> void:
	var m: Machines.Tanks = t.lv.parts.tanks
	m.logic().cfg = {"caps": caps, "first": water, "goal": goal if goal else [0, 0, 0]}
	m.state = {"round": 0, "s": water}
	m._load_round(true)
	m._show(water, true)
	await t.wait(0.05)
	for i in goal.size(): # thicker than in the game, or a small picture would not show them
		var l := Vox.node([[Vector3.ZERO, Vector3(2.95, 0.18, 0.12), LINE]], 0.0, Vox.glow(LINE, 0.9))
		l.position = m.spot(i) + Vector3(0, 0.3 + goal[i] * m.UNIT, 1.30)
		m._scene.add_child(l)
	for n: Node3D in m._scene.get_children():
		n.position.x *= GAP / 6.0
	for id: String in t.lv.parts:
		if id.begins_with("tanks_") or id == "b0":
			t.hide(id)


## The front of a tank, so many units above its floor.
func _in(i: int, units: float, x := 0.0) -> Vector3: return Vector3(13.0 + (i - 1) * GAP + x, 1.3 + units * 0.36, -3.9)


## The button of a pipe stands between tank `left` and the next one, and this explorer presses it.
func _pipe(t: HowTool, who: String, id: String, left: int, z := -1.6) -> void:
	var x := 13.0 + (left - 0.5) * GAP
	t.move(id, x, z)
	t.lv.parts[id].visible = true
	t.put(who, x + (-0.62 if who == "orange" else 0.62), z - 0.62, Vector3(x, 1, z))


## Orange has pipes of his own, Coral others.
func s1_1(t: HowTool) -> void:
	await _tanks(t, [8, 6, 4], [5, 3, 1])
	_pipe(t, "orange", "tanks_0", 0, -0.6)
	_pipe(t, "coral", "tanks_1", 1, -0.6)
	await t.wait(0.3)
	t.pose("orange", "hold", 0.2)
	t.pose("coral", "hold", 0.2)
	t.only_labels()
	_look(t, Vector3(13.0, 5.4, 6.4), Vector3(13.0, 2.3, -4.0))
	t.arrow([_in(0, 6.4), _in(1, 4.6, -0.3)], t.ORANGE, 0.0, 14, 34)
	t.arrow([_in(1, 5.2, 0.6), _in(2, 2.6)], t.CORAL, 0.0, 14, 34)


## It runs until nothing is left in the first one.
func s1_2(t: HowTool) -> void:
	await _tanks(t, [6, 8, 4], [0, 5, 0])
	_pipe(t, "orange", "tanks_0", 0)
	t.c.visible = false
	await t.wait(0.3)
	t.pose("orange", "hold", 0.2)
	t.only_labels()
	_look(t, Vector3(11.25, 4.9, 4.2), Vector3(11.25, 2.5, -4.0))
	t.arrow([_in(0, 4.6), _in(1, 6.4)], t.ORANGE, 0.0, 15, 36)
	t.word("0", _in(0, 1.7, -0.25), 0.0, 60)


## Or until the second one is full, and the rest stays where it is.
func s1_3(t: HowTool) -> void:
	await _tanks(t, [9, 8, 5], [0, 4, 5])
	_pipe(t, "coral", "tanks_1", 1)
	t.o.visible = false
	await t.wait(0.3)
	t.pose("coral", "hold", 0.2)
	t.only_labels()
	_look(t, Vector3(14.75, 4.9, 4.2), Vector3(14.75, 2.5, -4.0))
	t.arrow([_in(1, 6.8), _in(2, 5.9)], t.CORAL, 0.0, 15, 36)
	t.word("5 / 5", _in(2, 3.1), 0.0, 46)


## All three stand at their lines.
func s1_4(t: HowTool) -> void:
	var goal := [6, 2, 3]
	await _tanks(t, [8, 6, 4], goal, goal)
	t.put("orange", 11.8, -0.6, Vector3(12.3, 1, 4))
	t.put("coral", 14.2, -0.6, Vector3(13.7, 1, 4))
	await t.wait(0.3)
	t.pose("orange", "cheer", 0.3)
	t.pose("coral", "cheer", 0.45)
	t.only_labels()
	_look(t, Vector3(13.0, 5.4, 6.4), Vector3(13.0, 2.4, -4.0))
	for i in 3:
		t.tick(_in(i, goal[i]), 0.0, 58, Vector2(i * 14 - 14, 0))


# --- 2: canals -------------------------------------------------------------------------------

## Another layout than seed 7 has. In 235 the wheel on the middle island lifts the raft on its left (D) and drains the path
## on its right (C), in 24 the raft on its right (A) is its own.
func _canals(t: HowTool, seed_: int, water: Array) -> void:
	var was := t.seed_
	t._view.remove_child(t.lv)
	t.lv.queue_free()
	t.seed_ = seed_
	await t._begin(2)
	t.seed_ = was
	t.state("canal", {"s": water}) # A, B, C and D: 1 is high, 0 is low
	await t.wait(1.0)
	for p: Array in (t.lv.parts.canal as Machines.Canal)._planes:
		if p[2]: # the rafts a bit smaller, so there is water to be seen around them
			(p[2] as Node3D).scale = Vector3(0.84, 1, 0.80) if (p[4] as Rect2).size.x > 4.0 else Vector3(0.80, 1, 0.84)


func s2_1(t: HowTool) -> void:
	await _canals(t, 235, [0, 0, 0, 1])
	t.put_at("coral", Vector3(39.4, 1.03, 4.6), Vector3(44, 1, 4.6))
	await t.wait(0.2)
	t.pose("coral", "run", 0.1)
	t.only_labels()
	_look(t, Vector3(44.6, 5.0, 8.0), Vector3(39.4, 0.9, 4.6))
	t.arrow([Vector3(40.4, 1.4, 4.7), Vector3(42.6, 1.4, 4.9)], t.CORAL)
	_rise(t, Vector3(37.9, 0.7, 6.4))


func s2_2(t: HowTool) -> void:
	await _canals(t, 235, [0, 0, 0, 1])
	t.put_at("orange", Vector3(47.8, 0.03, 4.5), Vector3(44, 0, 4.5))
	await t.wait(0.2)
	t.pose("orange", "run", 0.1)
	t.only_labels()
	_look(t, Vector3(43.2, 5.0, 8.0), Vector3(48.4, 0.4, 4.6))
	t.arrow([Vector3(47.0, 0.6, 4.6), Vector3(45.0, 0.9, 4.8)], t.ORANGE)
	_rise(t, Vector3(49.4, 0.7, 6.4), false)


## The letters on the wheel are the basins it changes: what was low is high now, and the other way round.
func s2_3(t: HowTool) -> void:
	await _canals(t, 235, [0, 0, 0, 1])
	t.lv.parts.canal_v5.global_position = Vector3(43.5, 1, 6.3)
	t.put("orange", 43.5, 5.5, Vector3(43.5, 1, 9))
	t.c.visible = false
	await t.wait(0.2)
	t.pose("orange", "hold", 0.2)
	t.only_labels()
	_look(t, Vector3(43.5, 5.3, 10.9), Vector3(43.5, 1.0, 4.8), 51)
	_rise(t, Vector3(39.9, 0.6, 6.2), true, 84)
	_rise(t, Vector3(47.1, 0.6, 6.2), false, 84)
	var d: Color = Glyphs.COLORS[3] # like the rims of the two basins
	var c: Color = Glyphs.COLORS[2]
	t.word("D", Vector3(39.8, 1.2, 2.6), 0.0, 52, d)
	t.word("C", Vector3(47.2, 1.2, 2.6), 0.0, 52, c)
	t.word("D", "canal_v5", 0.4, 40, d, Vector2(-34, 0))
	t.word("+", "canal_v5", 0.4, 40)
	t.word("C", "canal_v5", 0.4, 40, c, Vector2(34, 0))


## Never both at once, or somebody falls in.
func s2_4(t: HowTool) -> void:
	await _canals(t, 24, [1, 0, 0, 0])
	t.lv.parts.canal_v5.global_position = Vector3(45.2, 1, 5.0)
	t.put("orange", 44.5, 4.4, Vector3(45.2, 1, 5.0))
	t.put_at("coral", Vector3(48.4, 1.03, 4.5), Vector3(54, 1, 4.5))
	await t.wait(0.2)
	t.pose("orange", "hold", 0.2)
	t.pose("coral", "run", 0.1)
	t.only_labels()
	_look(t, Vector3(48.4, 5.4, 11.4), Vector3(47.9, 1.3, 4.3))
	t.number(1, "canal_v5", 2.6, t.GOLD, Vector2(-14, 0))
	t.number(2, "coral", 2.4)
	t.arrow([Vector3(49.4, 1.8, 4.5), Vector3(51.4, 1.8, 4.5)], t.CORAL)


# --- 3: the balance --------------------------------------------------------------------------

const DOTS := [5, 3, 2, 6, 3, 1] ## three weights for each side: 10, and two units of water make it 12


## Both scales stand closer together, x metres from the middle. dry: only the dots count
func _scales(t: HowTool, x: float, z: float, dry := false) -> void:
	for i in 6:
		var w: Weight = t.lv.parts["w%d" % i]
		w.shape = "p%d" % DOTS[i]
		w._visual.free()
		w._visual = Props.weight(w.shape)
		w.add_child(w._visual)
	for i in 2:
		var s: Machines.Scale = t.lv.parts["pan%d" % i]
		s.target = 12
		t.move(s.id, 86.0 + (i * 2 - 1) * x, z)
		if dry:
			s.extra = Callable()
	t.hide("b2")


## So many of the four units of water are on the left, and the two tanks stand x metres from the middle.
func _shift(t: HowTool, left: int, x := 4.6) -> void:
	var m: Floodworks.ShiftTank = t.lv.parts.shift
	t.state("shift", {"s": [left]})
	for i in 2:
		var side := i * 2 - 1
		m._bars[i].position.x = side * x
		(m.get_child(i * 3) as Node3D).position.x = side * (x - 4.6) # its frame was built around the middle


func _away(t: HowTool, ids: Array) -> void:
	for id: String in ids:
		t.hide(id)


## The last two of the six are on their way.
func s3_1(t: HowTool) -> void:
	_scales(t, 2.6, -2.4, true)
	_away(t, ["shift", "shift_0", "shift_1"])
	for q: Array in [["w0", "pan0"], ["w1", "pan0"], ["w3", "pan1"], ["w4", "pan1"]]:
		t.load_on(q[0], q[1])
	for id: String in ["w3", "w4"]: # so the free place is on her side
		t.lv.parts[id]._visual.position.x = 0.76
	t.put("orange", 85.3, -3.0, Vector3(84.3, 1, -1.6))
	t.put("coral", 86.7, -3.0, Vector3(87.7, 1, -1.6))
	t.carry("orange", "w2")
	t.carry("coral", "w5")
	await t.wait(0.6)
	t.pose("orange", "carry_idle", 0.8)
	t.pose("coral", "carry_idle", 0.8)
	for id: String in ["w2", "w5"]: # or nobody would see their faces
		t.lv.parts[id].global_position.y -= 0.16
	t.only_labels()
	_look(t, Vector3(86.0, 5.0, 4.8), Vector3(86.0, 2.0, -2.6))
	t.word("6 x", Vector3(86.0, 3.7, -2.6), 0.0, 52, t.WHITE, Vector2(-44, 0))
	t.icon("weight", Vector3(86.0, 3.7, -2.6), 0.0, 70, Vector2(48, 0), false)


## Three weights and the water beside them.
func s3_2(t: HowTool) -> void:
	_scales(t, 2.3, -3.4)
	_shift(t, 2)
	_away(t, ["shift_0", "shift_1", "pan1"])
	for i in 3:
		t.load_on("w%d" % i, "pan0")
	t.put("orange", 85.9, -3.0, Vector3(83.7, 1, -1.6))
	t.c.visible = false
	await t.wait(1.8) # until the sparks of the scale are gone
	t.pose("orange", "idle", 0.4)
	t.only_labels(["w0", "w1", "w2", "pan0"])
	_look(t, Vector3(83.4, 4.4, 3.2), Vector3(83.4, 2.2, -4.0))
	t.word("+2", Vector3(81.4, 1.75, -5.3), 0.0, 52)


## What one side gets the other one loses.
func s3_3(t: HowTool) -> void:
	_shift(t, 3, 3.4)
	_away(t, ["pan0", "pan1", "b2"])
	t.put("orange", 84.0, -4.7, "shift_0")
	t.put("coral", 88.0, -4.7, "shift_1")
	await t.wait(0.5)
	t.pose("orange", "hold", 0.2)
	t.pose("coral", "hold", 0.2)
	t.only_labels()
	_look(t, Vector3(86.0, 4.4, 3.0), Vector3(86.0, 2.3, -5.0), 37)
	t.arrow([Vector3(88.7, 3.75, -5.4), Vector3(83.2, 3.75, -5.4)], t.ORANGE)
	t.arrow([Vector3(83.3, 3.0, -5.4), Vector3(88.8, 3.0, -5.4)], t.CORAL)


func s3_4(t: HowTool) -> void:
	_scales(t, 2.7, -2.8)
	_shift(t, 2)
	_away(t, ["shift_0", "shift_1"])
	for i in 6:
		t.load_on("w%d" % i, "pan%d" % (i / 3))
	t.put("orange", 85.45, -2.0, Vector3(85.0, 1, 5))
	t.put("coral", 86.55, -2.0, Vector3(87.0, 1, 5))
	await t.wait(1.8)
	t.pose("orange", "cheer", 0.3)
	t.pose("coral", "cheer", 0.45)
	t.only_labels(["pan0", "pan1"])
	_look(t, Vector3(86.0, 5.0, 5.0), Vector3(86.0, 1.9, -2.8))
	t.tick("pan0", 0.3, 56, Vector2(0, 26))
	t.tick("pan1", 0.3, 56, Vector2(0, 26))


# --- 4: Valvejaw -----------------------------------------------------------------------------

## The levers stand in front of the lock, x metres from its middle, so both explorers fit into the picture.
func _levers(t: HowTool, x: float, z: float) -> void:
	for i in 2:
		t.move("vj%d" % i, ValveLock.MID + (i * 2 - 1) * x, z)
	for who: String in ["orange", "coral"]: # the pointers of the game would hang where the levers were
		t.lv.parts.boss._arrows[who].scale = Vector3.ONE * 0.001


## An explorer stands beside a lever and pulls it, or waits there.
func _pull(t: HowTool, who: String, id: String, down: bool, z := -0.15) -> void:
	if down:
		t.state(id, {"by": who, "side": 1.0})
	var p := t.spot(id)
	t.put(who, p.x + (-0.85 if who == "orange" else 0.85), p.z + z, p + Vector3(0, 0, z + 0.65))


## He bites over the edge, as far as the white line.
func s4_1(t: HowTool) -> void:
	await t.fight("lurk")
	await t.wait(0.6)
	t.put("orange", 112.9, 1.4, Vector3(115.2, 1, 3.1))
	t.c.visible = false
	t.pose("orange", "jump", 0.25)
	var b: Valvejaw = t.lv.parts.boss
	var at := Vector3(Valvejaw.LURK[0].x, 0.14, -3.05) # where he hangs with his chest on the edge, and here with an open mouth
	b.rig.poses["gape"] = (b.rig.poses.hang as Dictionary).merged({"jaw": 0.5, "neck": 0.1, "head": 0.0, "lean": 0.0}, true)
	b.rig.place(at, 0.0, "gape")
	for i in 12:
		b.rig.step(0.016, at, 0.0, "gape")
	b._bite.fill(1.0)
	t.only_labels()
	_look(t, Vector3(113.5, 5.1, 6.2), Vector3(110.8, 1.3, -1.2), 40)
	t.arrow([Vector3(110.4, 1.05, 0.1), Vector3(111.8, 1.05, 1.9)], t.ORANGE)
	t.icon("warning", Vector3(108.4, 1.0, -0.5), 0.0, 60, Vector2.ZERO, false)


## He is wholly in the lock, and the arches of light come closer from both sides.
func s4_2(t: HowTool) -> void:
	await t.fight("inside")
	var b: Valvejaw = t.lv.parts.boss
	b.spot = Vector3(118.6, Valvejaw.LOW, -4.7)
	b._was = b.spot
	b._goal = b.spot
	b._to_yaw = Valvejaw.EAST
	b.rig.place(b.spot, b._to_yaw, "glide")
	b._plot([[127.0, -4.7, Valvejaw.EAST]])
	b._stop_at = 0.4
	b._chance = true
	b._pace = 1.0
	_levers(t, 3.65, 1.0)
	await t.wait(1.2)
	_pull(t, "orange", "vj0", true, 0.35)
	_pull(t, "coral", "vj1", true, 0.35)
	await t.wait(0.1)
	t.pose("orange", "hold", 0.2)
	t.pose("coral", "hold", 0.2)
	t.only_labels()
	_look(t, Vector3(118, 5.0, 9.5), Vector3(118, 1.8, -2.0), 44)
	t.icon("same_time", Vector3(118, 1.6, 1.0), 0.0, 74)


## The doors are down, the levers have become pumps, and the water rises with him.
func s4_3(t: HowTool) -> void:
	await t.fight("shut")
	_levers(t, 2.0, 1.4)
	await t.wait(0.9)
	_pull(t, "orange", "vj0", true)
	_pull(t, "coral", "vj1", false)
	await t.wait(0.1)
	t.pose("orange", "hold", 0.2)
	t.pose("coral", "idle", 0.4)
	t.only_labels()
	_look(t, Vector3(118, 4.2, 8.2), Vector3(118, 2.0, -2.0), 42)
	t.icon("swap_turns", Vector3(118, 1.5, 1.4), 0.0, 70)
	_rise(t, Vector3(119.9, 3.0, -2.0))


## He lies on land, and the golden wheel on his back is in reach.
func s4_4(t: HowTool) -> void:
	await t.fight("ashore")
	_levers(t, 7.6, -1.1)
	await t.wait(1.5)
	t.put("orange", 115.4, 2.9, Vector3(118, 1, 3.6))
	t.put("coral", 118.4, 2.9, Vector3(116, 1, 3.6))
	await t.wait(0.1)
	t.pose("orange", "idle", 0.4)
	t.pose("coral", "hold", 0.2)
	t.only_labels()
	_look(t, Vector3(116.4, 4.0, 8.4), Vector3(116.6, 2.1, 0.8), 42)
	t.icon("swap_turns", Vector3(116.9, 4.0, 1.2), 0.0, 70)
