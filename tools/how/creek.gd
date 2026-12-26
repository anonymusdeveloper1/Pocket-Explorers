extends RefCounted
## The strips of Creek Crossing. This is the example for the other worlds, see tools/how.gd.


# --- 1: bridge and scales --------------------------------------------------------------------

## One holds the lever, the bridge is down, the other runs across.
func s1_1(t: HowTool) -> void:
	t.put("orange", 5.5, 1.4)
	t.use("orange", "lever_a")
	await t.wait(1.6)
	t.put_at("coral", Vector3(10.7, 1.03, 0.2), Vector3(14, 1, 0.2))
	await t.wait(0.4)
	t.pose("coral", "run", 0.1)
	t.only_labels()
	t.look(Vector3(4.2, 4.5, 8.6), Vector3(8.0, 1.2, 0.9), 37)
	t.hand("lever_a", 0.6, 66, Vector2(-70, -8))
	t.arrow([Vector3(11.7, 1.9, 0.2), Vector3(14.5, 1.9, 0.2)], t.CORAL)


## The weight and the plate have the same sign.
func s1_2(t: HowTool) -> void:
	t.state("bridge", {"latched": true, "down": true})
	_sign(t, "cross")
	t.put("coral", 19.2, 3.9, "latch")
	t.carry("coral", "w_latch")
	t.put("orange", 5.5, 3.6)
	await t.wait(0.4)
	t.pose("coral", "carry_walk", 0.2)
	t.only_labels()
	t.look(Vector3(18.2, 4.6, 8.0), Vector3(17.8, 1.15, 3.5), 32)
	t.arrow([Vector3(18.0, 2.0, 3.7), Vector3(16.9, 1.5, 3.4)], t.CORAL, 0.0, 13, 24)
	t.tick("latch", 0.1, 54, Vector2(-74, 6))


## Dots count: three and two are five.
func s1_3(t: HowTool) -> void:
	t.lv.parts.scale_0.target = 5
	_dots(t, [3, 2])
	t.load_on("p0", "scale_0")
	t.put("orange", 20.9, -2.5, "scale_0")
	t.carry("orange", "p1")
	t.hide("scale_1")
	t.hide("b_scales")
	await t.wait(0.5)
	t.pose("orange", "carry_walk", 0.2)
	t.only_labels(["p0", "p1", "scale_0"])
	t.look(Vector3(19.5, 3.9, 3.7), Vector3(19.2, 2.0, -2.7), 36)
	t.arrow([Vector3(20.0, 2.3, -2.4), Vector3(18.75, 1.75, -2.6)], t.ORANGE, 0.0, 12, 20)


## Both numbers are green. One weight is left over.
func s1_4(t: HowTool) -> void:
	_dots(t, [3, 2, 4, 5, 1])
	t.lv.parts.scale_0.target = 5
	t.lv.parts.scale_1.target = 9
	for q: Array in [["p0", "scale_0"], ["p1", "scale_0"], ["p2", "scale_1"], ["p3", "scale_1"]]:
		t.load_on(q[0], q[1])
	t.hide("b_scales")
	t.put("orange", 17.3, -0.8, Vector3(18.6, 1, 6))
	t.put("coral", 22.7, -0.8, Vector3(21.4, 1, 6))
	await t.wait(0.8)
	t.pose("orange", "cheer", 0.95)
	t.pose("coral", "cheer", 0.45)
	t.only_labels(["scale_0", "scale_1"])
	t.look(Vector3(20.0, 5.0, 5.8), Vector3(20.0, 1.95, -2.6), 37)
	t.tick("scale_0", 0.3, 56, Vector2(0, 22))
	t.tick("scale_1", 0.3, 56, Vector2(0, 22))


## Gives the first weights these numbers of dots.
func _dots(t: HowTool, n: Array) -> void:
	for i in n.size():
		_shape(t, "p%d" % i, "p%d" % n[i])


func _shape(t: HowTool, id: String, shape: String) -> void:
	var w: Weight = t.lv.parts[id]
	w.shape = shape
	w._visual.free()
	w._visual = Props.weight(shape)
	w.add_child(w._visual)


## The weight for the bridge and its plate get this sign.
func _sign(t: HowTool, shape: String) -> void:
	_shape(t, "w_latch", shape)
	var s: Socket = t.lv.parts.latch
	for n in s.get_children():
		n.free()
	var v := Props.socket(shape)
	s.add_child(v)
	s._symbol = v.get_node("Symbol")


# --- 2: freight lift -------------------------------------------------------------------------

func _lift(t: HowTool, high: float) -> void:
	var l: Mover = t.lv.parts.lift
	l.goal = Vector2(high, 0)
	l.at = l.goal
	l._body.position = l.where()


func s2_1(t: HowTool) -> void:
	t.state("lift_lever", {"only": "orange"})
	t.put("orange", 29.5, 1.4)
	t.use("orange", "lift_lever")
	t.hide("b_freight")
	_lift(t, 0.5)
	t.put_at("coral", Vector3(34.9, 2.55, -1.2), Vector3(28, 2.55, 1.0))
	t.carry("coral", "f2") # this one belongs up there
	await t.wait(0.12)
	t.freeze()
	t.only_labels()
	t.look(Vector3(30.2, 4.4, 9.6), Vector3(31.9, 2.2, 0.0), 38)
	t.hand("lift_lever", 0.6, 66, Vector2(-70, -6))
	t.arrow([Vector3(37.0, 1.7, -1.0), Vector3(37.0, 4.4, -1.0)], t.CORAL)


## Each reads their own sign and tells the other.
func s2_2(t: HowTool) -> void:
	t.move("b_fo", 29.2, 2.8)
	t.move("b_fc", 33.0, 2.8)
	for id: String in ["lift_lever", "b_freight"]:
		t.hide(id)
	t.put("orange", 30.3, 3.9, Vector3(33, 1, 4.6))
	t.put("coral", 32.0, 3.9, Vector3(29, 1, 4.6))
	await t.wait(0.3)
	t.pose("orange", "wave", 0.5)
	t.pose("coral", "idle", 0.4)
	t.only_labels(["b_fo", "b_fc"])
	t.look(Vector3(31.1, 3.1, 10.6), Vector3(31.1, 1.75, 3.2), 34)
	t.icon("talk", Vector3(31.15, 3.3, 3.9), 0.0, 74)


## Every crate has its plate, and they have to come in one order.
func s2_3(t: HowTool) -> void:
	t.state("f0", {"at": "socket", "by": "", "pos": t.lv.parts.s0.position})
	t.state("s0", {"filled": "f0"})
	for id: String in ["f2", "f3", "b_fc"]:
		t.hide(id)
	t.put("coral", 44.6, 2.0, "s1")
	t.carry("coral", "f1")
	await t.wait(1.2)
	t.pose("coral", "carry_walk", 0.2)
	t.only_labels()
	t.look(Vector3(41.4, 4.4, 9.4), Vector3(41.4, 1.6, 1.5), 38)
	t.number(1, "s0", 1.7)
	t.number(2, "s1", 1.7)
	t.tick("s0", 0.1, 50, Vector2(-64, 8))
	t.arrow([t.spot("coral", 1.3) + Vector3(-1.0, 0, 0), t.spot("s1", 0.3) + Vector3(0.3, 0, 0)], t.CORAL, 0.0, 12, 14)


## After every delivery the other one has the lever.
func s2_4(t: HowTool) -> void:
	t.state("lift_lever", {"only": "coral"})
	t.put("coral", 29.5, 1.4)
	t.use("coral", "lift_lever")
	t.hide("b_freight")
	t.put("orange", 32.7, 2.3, Vector3(40, 1, 2.3))
	t.carry("orange", "f2")
	await t.wait(0.4)
	t.pose("orange", "carry_walk", 0.2)
	t.only_labels()
	t.look(Vector3(31.0, 4.0, 9.0), Vector3(31.4, 1.7, 1.8), 35)
	t.icon("swap_turns", Vector3(31.2, 3.35, 2.0), 0.0, 80)
	t.hand("lift_lever", 0.6, 56, Vector2(-64, 0))


# --- 3: ferry and raft -----------------------------------------------------------------------

func _ferry(t: HowTool, far: float) -> void:
	var f: Mover = t.lv.parts.ferry
	f.goal = Vector2(far, 0)
	f.at = f.goal
	f._body.position = f.where()


func s3_1(t: HowTool) -> void:
	t.put("orange", 48.6, 2.2)
	t.use("orange", "k0")
	_ferry(t, 0.5)
	t.put_at("coral", Vector3(54.4, 1.03, 0.1), Vector3(60, 1, 0.1))
	await t.wait(0.12)
	t.freeze()
	t.only_labels()
	t.look(Vector3(48.6, 5.0, 10.6), Vector3(51.7, 1.1, 0.9), 39)
	t.hand("k0", 0.9, 66, Vector2(-68, 0))
	t.arrow([Vector3(55.7, 1.9, 0.1), Vector3(58.6, 1.9, 0.1)], t.CORAL)


## First the gold button, then the wheel over there.
func s3_2(t: HowTool) -> void:
	t.move("release", 60.4, -2.4)
	t.hide("b_raft")
	t.put("coral", 60.4, -1.2, "release")
	_ferry(t, 0.45)
	t.put_at("orange", Vector3(54.3, 1.03, 0.0), Vector3(60, 1, 0))
	await t.wait(0.15)
	t.pose("coral", "swing", 0.24)
	t.pose("orange", "wave", 0.5)
	t.only_labels()
	t.look(Vector3(60.4, 6.0, 9.6), Vector3(58.0, 1.0, 0.4), 40)
	t.number(1, "release", 1.5, t.GOLD, Vector2(0, -6))
	t.number(2, "k1", 1.0, t.GOLD, Vector2(58, 0))
	t.arrow([Vector3(55.8, 1.4, 0.0), Vector3(58.2, 1.4, 0.0)], t.ORANGE)


## Both are on the raft in this cell of the maze.
func _raft(t: HowTool, x: int, y: int) -> Vector3:
	t.state("raft", {"s": [x, y]})
	var r: SlideFerry = t.lv.parts.raft
	r._raft.position = r.cell_pos([x, y])
	var at := r.to_global(r.cell_pos([x, y]))
	t.put_at("orange", at + Vector3(-0.5, 0.03, 0.1), at + Vector3(6, 0, 0.6))
	t.put_at("coral", at + Vector3(0.5, 0.03, -0.1), at + Vector3(6, 0, 0.6))
	await t.wait(0.1)
	t.freeze()
	t.only_labels()
	return at


## It slides as far as the next rock.
func s3_3(t: HowTool) -> void:
	t.solve("raft", 0)
	var at := await _raft(t, 0, 3)
	t.look(Vector3(69.6, 12.6, 8.6), Vector3(69.4, 0.4, 2.4), 36)
	t.arrow([at + Vector3(1.8, 0.4, 0), at + Vector3(6.0, 0.4, 0)], t.GOLD, 0.0, 15)
	t.cross(at + Vector3(7.7, 2.6, 0), 0.0, 62)


## Orange has the way right and left, Coral up and down.
func s3_4(t: HowTool) -> void:
	var at := await _raft(t, 5, 1)
	t.look(at + Vector3(0.2, 8.6, 6.8), at + Vector3(0.4, 0.2, -0.1), 40)
	for q: Array in [[Vector3.RIGHT, t.ORANGE], [Vector3.LEFT, t.ORANGE], [Vector3.FORWARD, t.CORAL], [Vector3.BACK, t.CORAL]]:
		t.arrow([at + q[0] * 1.5, at + q[0] * 3.2], q[1], 0.0, 14)
	t.tick(at + Vector3(3.6, 0, -0.9), 0.0, 52)


# --- 4: Mossback -----------------------------------------------------------------------------

func _load(t: HowTool, n: int) -> void:
	(load("res://tools/boss_rules/creek.gd") as GDScript).load_up(t.lv, n)


func s4_1(t: HowTool) -> void:
	await t.fight("wait")
	_load(t, 5)
	t.put("orange", 92.3, 3.4, "boss_scale")
	t.put("coral", 86.0, 4.0)
	await t.wait(1.0)
	t.pose("orange", "cheer", 0.45)
	t.only_labels(["boss_scale", "boss"])
	t.look(Vector3(91.6, 4.6, 10.8), Vector3(94.4, 2.6, -0.4), 40)
	t.tick("boss_scale", 0.3, 58, Vector2(0, 24))


func s4_2(t: HowTool) -> void:
	await t.fight("wait")
	_load(t, 5)
	t.put("coral", 91.2, 4.2)
	t.use("coral", "brake")
	t.put("orange", 87.2, -2.2, Vector3(95, 1, -2.4))
	await t.wait(0.3)
	t.freeze()
	t.only_labels(["boss"])
	t.look(Vector3(89.8, 6.8, 11.8), Vector3(90.8, 2.2, -0.6), 41)
	t.hand("brake", 0.6, 64, Vector2(66, -6))
	t.icon("step_on", Vector3(87.2, 1, -2.4), 0.0, 60, Vector2(-80, 16))


func s4_3(t: HowTool) -> void:
	await t.fight("run")
	await t.wait(0.5)
	t.put("orange", 87.3, 1.3, Vector3(87, 1, 6))
	t.pose("orange", "jump", 0.25)
	t.only_labels()
	t.look(Vector3(85.4, 6.6, 10.4), Vector3(89.4, 1.4, -1.0), 42)
	t.arrow([Vector3(86.4, 1.2, -1.4), Vector3(86.4, 1.2, 2.8)], t.ORANGE)
	t.icon("warning", Vector3(84.4, 1.0, -2.4), 0.0, 58, Vector2.ZERO, false)


func s4_4(t: HowTool) -> void:
	await t.fight("down")
	await t.wait(0.6)
	t.put("orange", 85.5, 3.4, "boss_gold")
	t.put("coral", 88.9, 3.4, "boss_gold")
	await t.wait(0.1)
	t.pose("orange", "hold", 0.2)
	t.pose("coral", "hold", 0.2)
	t.only_labels()
	t.look(Vector3(87.2, 5.2, 11.4), Vector3(87.2, 2.2, 0.6), 36)
	t.icon("pull", "orange", 2.3, 58, Vector2(-26, 0))
	t.icon("pull", "coral", 2.3, 58, Vector2(26, 0))
