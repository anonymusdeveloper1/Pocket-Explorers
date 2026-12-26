extends RefCounted
## The strips of Elder Tree. The walls and trunks in these pictures are made for them: only a few things on them, so the
## rule is easy to see, and none of them is the solution of a real one.

const W := Crag.W
const RED := Color(0.98, 0.38, 0.36) ## the colours of two signs on leaves and flowers
const BLUE := Color(0.28, 0.58, 1.0)


# --- Helpers ---------------------------------------------------------------------------------

## A wall with only these things on it, the lowest row first, signs as in Climb. Both are on it, x: which kinds are turned.
func _wall(t: HowTool, id: String, rows: String, o: int, c: int, x := 0) -> Crag:
	var old: Crag = t.lv.parts[id]
	var m := Crag.new()
	m.kind = "tree"
	m.begin([Climb.from("tree", {"r": rows})] + old.rounds.slice(1))
	t.lv.remove_child(old)
	old.queue_free()
	t.lv.add_part(m, id, old.position)
	m.state = {"on": [true, true], "round": 0, "s": [o, c, x], "won": 0, "m": -1, "c": 0}
	m.apply({}, true)
	return m


## Numbers over things, the marks for the next shot and what drifts about in the air go away.
func _clean(t: HowTool) -> void:
	t.freeze()
	t.only_labels()
	for id: String in ["wall_a", "wall_b"]:
		for m in (t.lv.parts[id] as Crag)._marks:
			m.visible = false
	for n: Node3D in t.lv.find_children("*", "CPUParticles3D", true, false):
		n.visible = n.get_parent() is Warn
	for q: Array in (t.lv as ElderTree)._flies:
		q[0].visible = false


## Column and row of a cell, both from 0; row 0 is the floor.
func _at(x: int, y: int) -> int: return y * W + x


## The middle of a cell, in the world.
func _cell(m: Crag, x: float, y: float, out := 0.3) -> Vector3:
	return m.global_position + Vector3((x - 3) * Crag.S, (y + 0.5) * Crag.S, out)


## A leaf in the middle of its turn. fold: 0 open, 1 folded
func _leaf(m: Crag, cell: int, fold: float) -> void:
	for q: Array in m._nodes[0].leaves:
		if q[1] == cell:
			var n: Node3D = q[0].get_child(0)
			n.rotation.x = 1.35 * fold
			n.scale = Vector3.ONE * lerpf(1.0, 0.55, fold)


## An explorer in a clip, turned to `yaw` (0 looks south to the camera, PI at the wall), the tool in the hand or not.
func _pose(t: HowTool, who: String, clip: String, at: float, yaw: float, tool := false) -> void:
	var a: Avatar = t.lv.players[who].avatar
	a.hold_gear(tool)
	(a.skeleton.get_node("Springs") as SkeletonModifier3D).active = false # hair and backpack would hang where they were before
	a.rotation.y = yaw
	t.pose(who, clip, at)


## Turns the head to the left (plus) or right and bends the body up (plus) or down, as HeadTurn does while the game runs.
## The head only follows halfway up, or we would see nothing but the chin.
func _bend(t: HowTool, who: String, yaw: float, pitch := 0.0, twist := 0.0) -> void:
	var s: Skeleton3D = t.lv.players[who].avatar.skeleton
	var side := Vector3(sin(yaw), 0, cos(yaw)).cross(Vector3.UP).normalized()
	for q: Array in [["Spine", Basis(side, pitch) * Basis(Vector3.UP, twist)], ["Head", Basis(side, pitch * -0.5) * Basis(Vector3.UP, yaw - twist)]]:
		var i := s.find_bone(q[0])
		var g := s.get_bone_global_pose(i)
		g.basis = q[1] * g.basis
		s.set_bone_global_pose(i, g)
	s.force_update_all_bone_transforms()


## Orange has drawn his bow and aims to the right, `up` metres high for each metre. An archer stands sideways, so we see his
## face: he aims past what stands further back than he does, in the picture it looks right.
func _draw(t: HowTool, up := 0.0) -> void:
	_pose(t, "orange", "shoot", 0.40, PI * 0.5 - Player.STANCE, true)
	_bend(t, "orange", Player.STANCE * 0.85, atan(up) * 0.85, 0.30)
	t.o.avatar.pull(1.0, true)


## An arrow that sticks in something, it came from the left (turn < 0) or right.
func _stuck(t: HowTool, at: Vector3, turn := -0.8, up := 0.0) -> void:
	var a := Vox.node(Gear.ARROW, 0.01)
	a.scale = Vector3.ONE * 1.5
	t.lv.add_child(a)
	a.rotation = Vector3(up, turn, 0)
	a.global_position = at + a.global_basis * Vector3(0, 0, 0.48)


## Glowing cubes that fly from a flower to its leaves.
func _sparks(t: HowTool, a: Vector3, b: Vector3, col: Color, high := 0.5) -> void:
	var l := []
	var n := maxi(int(a.distance_to(b) / 0.24), 3)
	for i in range(1, n):
		var u := float(i) / n
		l.append([a.lerp(b, u) + Vector3(0, high * 4.0 * u * (1.0 - u), 0.25 * sin(u * PI)), Vector3.ONE * lerpf(0.08, 0.18, u), col])
	var v := Vox.node(l, 0.0)
	v.material_override = Vox.glow(col, 0.8)
	t.lv.add_child(v)


## A star where something hits.
func _bang(t: HowTool, at: Vector3, size := 34.0) -> void:
	t._marks.append(func():
		var p := t.seen(at)
		for q: Array in [[1.0, Color(0.29, 0.12, 0.08)], [0.78, HowTool.GOLD], [0.46, HowTool.WHITE]]:
			var s := PackedVector2Array()
			for i in 18:
				s.append(p + Vector2.from_angle(TAU * i / 18.0 + 0.2) * size * q[0] * (1.0 if i % 2 == 0 else 0.56))
			t._paper.draw_colored_polygon(s, q[1]))


# --- 1: leaves and shield --------------------------------------------------------------------

## Orange aims at a flower in his row.
func s1_1(t: HowTool) -> void:
	var m := _wall(t, "wall_a", "......./..o.1../..o..o.", _at(2, 2), _at(5, 0))
	await t.wait(0.3)
	t.o.global_position += Vector3(0, 0, 0.4)
	_draw(t)
	_clean(t)
	t.look(Vector3(15.6, 5.5, 1.0), Vector3(14.6, 4.85, -4.6), 33)
	t.arrow([_cell(m, 3.0, 2.1, 0.7), _cell(m, 3.62, 2.1, 0.5)], t.ORANGE, 0.0, 15)


## The flower is hit: one leaf with its sign folds, the other one opens.
func s1_2(t: HowTool) -> void:
	var m := _wall(t, "wall_a", "......./.1aAo../.......", _at(1, 0), _at(4, 2), 1)
	await t.wait(0.3)
	_pose(t, "coral", "wave", 1.89, -0.5)
	_leaf(m, _at(2, 2), 0.66)
	_stuck(t, _cell(m, 1, 2, 0.3))
	_sparks(t, _cell(m, 1.2, 2.2, 0.5), _cell(m, 2, 2.3, 0.7), RED, 0.5)
	_sparks(t, _cell(m, 1.2, 2.2, 0.5), _cell(m, 3, 2.4, 0.7), RED, 1.1)
	_clean(t)
	t.look(Vector3(13.8, 6.6, 1.8), Vector3(13.75, 4.8, -4.6), 34)
	t.arrow([_cell(m, 2, 1.75, 0.9), _cell(m, 2, 1.15, 0.9)], t.GOLD, 0.0, 14)
	t.arrow([_cell(m, 3, 1.15, 0.9), _cell(m, 3, 1.75, 0.9)], t.GOLD, 0.0, 14)


## An open leaf on the left, a folded one on the right.
func s1_3(t: HowTool) -> void:
	var m := _wall(t, "wall_a", "......./..aoA../.......", _at(2, 0), _at(3, 2))
	await t.wait(0.3)
	_pose(t, "coral", "throw", 0.84, -0.5)
	_clean(t)
	t.look(Vector3(14.5, 6.8, 0.8), Vector3(14.5, 4.85, -4.6), 32)
	t.tick(_cell(m, 2, 1.5), 0.0, 62)
	t.cross(_cell(m, 4, 1.5), 0.0, 62)


## Her shield sends him over the gap to the next hold.
func s1_4(t: HowTool) -> void:
	var m := _wall(t, "wall_a", "......./.oo.o../.......", _at(2, 2), _at(1, 2))
	await t.wait(0.3)
	_pose(t, "coral", "swing", 0.31, 1.5, true)
	_bend(t, "coral", -0.8)
	_pose(t, "orange", "jump", 0.25, 0.7)
	t.o.global_position = _cell(m, 2.9, 1.9, 0.9)
	_clean(t)
	t.look(Vector3(14.6, 6.0, 1.4), Vector3(13.8, 5.1, -4.6), 34)
	_bang(t, _cell(m, 1.72, 2.3, 0.6))
	t.arrow([_cell(m, 2.0, 2.95, 0.9), _cell(m, 3.9, 2.9, 0.7)], t.ORANGE, 0.0, 14, 20)


# --- 2: the squirrels' store ------------------------------------------------------------------

## Trunks of our own, the lowest nut first. held: the nut on Coral's shield, or -1
func _nuts(t: HowTool, trunks: Array, held := -1) -> Machines3.NutTrunks:
	var m: Machines3.NutTrunks = t.lv.parts.puzzle
	var l := Gearplay.Nuts.from({"c": 3, "t": trunks})
	m.rounds[0] = l
	var s := l.start()
	s[-2] = held
	m.state = {"round": 0, "s": s, "won": 0, "m": -1}
	m.apply({}, true)
	t.hide("puzzle_r")
	t.hide("b1")
	return m


## The plate in front of a trunk, somewhere else.
func _plate(t: HowTool, m: int, x: float, z: float) -> void:
	t.lv.parts["puzzle_%d" % m].global_position = Vector3(x, 16, z)


## Orange stands on his plate and aims at the nut on top.
func s2_1(t: HowTool) -> void:
	var m := _nuts(t, [[0, 0, 1], [1, 1], []])
	_plate(t, 0, 33.3, -15.9)
	t.put("orange", 33.3, -15.9)
	t.put("coral", 42.0, -7.4)
	await t.wait(0.4)
	_draw(t, 0.6)
	_clean(t)
	t.look(Vector3(35.6, 18.4, -7.9), Vector3(35.0, 17.75, -16.4), 32)
	t.arrow([t.spot("orange", 1.95) + Vector3(0.7, 0, -0.1), m.to_global(m.spot(2)) + Vector3(-0.75, -0.2, 0.7)], t.ORANGE, 0.0, 15)


## The nut has flown over to Coral.
func s2_2(t: HowTool) -> void:
	var m := _nuts(t, [[0, 0]], 1)
	for k in 2:
		_plate(t, k, 0, 0)
	_plate(t, 1, 42.2, -14.4)
	t.put("orange", 34.0, -7.4)
	t.put("coral", 42.2, -14.4)
	await t.wait(0.4)
	_pose(t, "coral", "guard", 0.4, -0.3, true)
	_clean(t)
	m._nuts[-1][0].global_position.y -= 0.14
	t.look(Vector3(40.6, 18.7, -6.6), Vector3(40.4, 17.9, -15.4), 34)
	t.arrow([m.to_global(m.spot(2)) + Vector3(0.1, 0.1, 0.6), t.spot("coral", 2.6) + Vector3(-0.7, 0.1, 0)], t.GOLD, 0.0, 16, 44)


## The same kind and the empty trunk are right, another kind is wrong.
func s2_3(t: HowTool) -> void:
	var m := _nuts(t, [[1, 1], [], [2, 2]], 1)
	t.put("orange", 33.0, -4.4)
	t.put("coral", 34.3, -13.8)
	await t.wait(0.4)
	_pose(t, "coral", "swing", 0.31, 1.45, true)
	_bend(t, "coral", -0.8)
	_clean(t)
	t.look(Vector3(37.8, 19.2, -4.6), Vector3(37.7, 18.15, -15.4), 34)
	t.arrow([t.spot("coral", 2.6) + Vector3(0.7, 0.3, 0), m.to_global(m.spot(2)) + Vector3(-0.1, 0.0, 0.6)], t.CORAL, 0.0, 14, 24)
	t.tick(m.to_global(m.trunk(0)) + Vector3(0, 4.4, 0.8), 0.0, 60)
	t.tick(m.to_global(m.trunk(1)) + Vector3(0, 4.4, 0.8), 0.0, 60)
	t.cross(m.to_global(m.trunk(2)) + Vector3(0, 4.4, 0.8), 0.0, 60)


## All sorted.
func s2_4(t: HowTool) -> void:
	var m := _nuts(t, [[0, 0, 0], [1, 1, 1], [2, 2, 2]])
	t.put("orange", 37.5, -13.6)
	t.put("coral", 39.9, -13.6)
	await t.wait(0.4)
	_pose(t, "orange", "wave", 1.89, 0.1)
	_pose(t, "coral", "wave", 2.23, -0.1)
	_clean(t)
	t.look(Vector3(38.7, 18.6, -5.8), Vector3(38.7, 18.05, -15.4), 34)
	for k in 3:
		t.tick(m.to_global(m.trunk(k)) + Vector3(0, 4.4, 0.8), 0.0, 54)


# --- 3: into the crown -------------------------------------------------------------------------

## The arrow at the blue flower opens the blue leaves near and far, the red ones stay folded.
func s3_1(t: HowTool) -> void:
	var m := _wall(t, "wall_b", "......./.o2.b../..a..b./.a.b.../.......", _at(1, 2), _at(6, 0), 1)
	await t.wait(0.3)
	t.o.global_position += Vector3(0, 0, 0.4)
	_draw(t)
	for q: Vector2i in [Vector2i(4, 2), Vector2i(5, 3), Vector2i(3, 4)]:
		_leaf(m, _at(q.x, q.y), 0.3)
		_sparks(t, _cell(m, 2.2, 2.2, 0.5), _cell(m, q.x - 0.25, q.y + 0.1, 0.7), BLUE, 0.4)
	_clean(t)
	t.look(Vector3(67.3, 22.4, -9.4), Vector3(66.6, 21.1, -16.6), 38)


## She hangs on a leaf with the sign of the flower.
func s3_2(t: HowTool) -> void:
	var m := _wall(t, "wall_b", "......./.o2.b../......./......./.......", _at(1, 2), _at(4, 2), 0)
	await t.wait(0.3)
	t.o.global_position += Vector3(0, 0, 0.4)
	_draw(t)
	_pose(t, "coral", "hang", 0.4, -0.5)
	t.c.avatar._on_back.visible = false
	t.c.global_position += Vector3(0, -0.42, -0.22) # below it, so one sees the leaf
	_clean(t)
	t.look(Vector3(66.2, 21.4, -9.8), Vector3(65.75, 20.1, -16.6), 34)
	t.cross(_cell(m, 2, 2), 0.0, 66)
	t.icon("lock", _cell(m, 4, 2.95), 0.0, 66)


## She stands on real wood, so the leaf may turn.
func s3_3(t: HowTool) -> void:
	var m := _wall(t, "wall_b", "......./.o2Bo../......./......./.......", _at(1, 2), _at(4, 2), 0)
	await t.wait(0.3)
	t.o.global_position += Vector3(0, 0, 0.4)
	_draw(t)
	_pose(t, "coral", "wave", 1.89, -0.2)
	_leaf(m, _at(3, 2), 0.3)
	_clean(t)
	t.look(Vector3(69.6, 21.0, -11.4), Vector3(66.5, 20.0, -16.6), 34)
	_bang(t, _cell(m, 1.72, 2.1, 0.5), 32.0)
	t.arrow([_cell(m, 3, 1.1, 0.8), _cell(m, 3, 1.75, 0.8)], t.GOLD, 0.0, 14)
	t.tick(_cell(m, 4, 1.5))


# --- 4: King Nutkin ------------------------------------------------------------------------------

## He has thrown a nut that comes down at x, z. It hangs in the air at `up` metres.
func _throw(t: HowTool, kind: int, seat: int, x: float, z: float, up: Vector3) -> KingNutkin:
	await t.fight("nuts", {"hp": 3, "seat": seat, "_air": [[kind, x, z, -0.35, 1.0]]})
	await t.wait(0.72)
	t.freeze()
	var b: KingNutkin = t.lv.parts.boss
	b._nuts[0][kind].global_position = Vector3(x, 46, z) + up
	b._sign.visible = false
	b._mine.visible = false
	return b


## The round nut comes down on her shield in the blue square.
func s4_1(t: HowTool) -> void:
	var b := await _throw(t, KingNutkin.ROUND, 1, 68.2, -24.2, Vector3(-0.25, 2.7, 0))
	t.put("coral", 68.2, -24.2)
	t.put("orange", 54.0, -23.4)
	_pose(t, "coral", "guard", 0.4, -0.3, true)
	_clean(t)
	t.look(Vector3(66.9, 49.0, -15.6), Vector3(66.2, 48.0, -26.0), 35)
	t.arrow([b.rig.at_bone("Head") + Vector3(1.4, 0.6, 0.5), b._nuts[0][0].global_position + Vector3(-0.55, 0.45, 0)], t.GOLD, 0.0, 15, 26)
	t.icon("round_nut", b._nuts[0][0].global_position, 0.0, 44)


## The prickly nut comes down in the red ring, and Orange leaps out of it.
func s4_2(t: HowTool) -> void:
	var b := await _throw(t, KingNutkin.PRICK, 2, 65.2, -25.0, Vector3(0.3, 3.3, 0))
	t.put("orange", 62.9, -24.6)
	t.put("coral", 54.0, -23.4)
	_pose(t, "orange", "jump", 0.25, -0.6)
	t.o.global_position.y += 0.35
	_clean(t)
	t.look(Vector3(65.3, 50.3, -15.4), Vector3(65.3, 48.05, -25.6), 36)
	t.arrow([Vector3(64.6, 46.2, -23.3), Vector3(62.0, 46.2, -23.3)], t.ORANGE)
	t.arrow([b._nuts[0][1].global_position + Vector3(0, -0.8, 0), Vector3(65.3, 46.4, -25.0)], t.GOLD, 0.0, 14)
	t.icon("warning", Vector3(67.4, 46.2, -23.9), 0.0, 62, Vector2.ZERO, false)


## Orange aims at the giant nut that the king holds over his head.
func s4_3(t: HowTool) -> void:
	await t.fight("wind")
	t.put("orange", 65.2, -23.6)
	t.put("coral", 54.0, -23.4)
	await t.wait(0.6)
	var b: KingNutkin = t.lv.parts.boss
	_draw(t, 0.7)
	b._mine.visible = false
	_clean(t)
	t.look(Vector3(66.6, 47.5, -15.2), Vector3(67.2, 48.9, -28.0), 37)
	t.arrow([t.spot("orange", 2.0) + Vector3(0.6, 0, -0.3), b._big.global_position + Vector3(-1.1, -0.4, 0.9)], t.ORANGE, 0.0, 16)


## Stars and light round the crown: now Coral bats her nut at it.
func s4_4(t: HowTool) -> void:
	await t.fight("dizzy", {"hp": 3})
	t.put("coral", 67.4, -23.6)
	t.put("orange", 54.0, -23.4)
	await t.wait(1.0)
	var b: KingNutkin = t.lv.parts.boss
	_pose(t, "coral", "swing", 0.31, -1.4, true)
	b._mine.global_position = t.spot("coral", 1.9) + Vector3(-1.0, 0, 0)
	b.rig.skin.set_shader_parameter("crown", 1.0) # it pulses
	_clean(t)
	t.look(Vector3(65.4, 47.5, -15.2), Vector3(65.2, 48.8, -28.0), 36)
	t.arrow([t.spot("coral", 2.6) + Vector3(-1.1, 0, 0), b.rig.gold_at() + Vector3(0.5, 0.2, 0.4)], t.CORAL, 0.0, 16, 20)
	t.icon("round_nut", b._mine.global_position, 0.0, 44)
