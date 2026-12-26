extends RefCounted
## The strips of Eagle Cliff, see tools/how.gd.


# --- What all pictures of the rock need --------------------------------------------------------

const LOW := Vector3(14.5, 1, -5) ## foot of the first cliff, on the meadow
const HIGH := Vector3(66.5, 16, -17) ## foot of the first cliff in the snow


## A piece of cliff of our own in front of the real one, so no real way is given away. rows: from the bottom up, 11 letters
## each, see scripts/logic/cling.gd. s: [rope, second rope, planks that have swung, levers that are pulled]
func _wall(t: HowTool, at: Vector3, climber: String, rows: Array, s: Array, more := {}) -> FreeWall:
	var row := {"kind": "bow" if climber == "orange" else "hammer", "r": "/".join(rows), "hang": 3}
	row.merge(more, true)
	for id: String in t.lv.parts:
		if t.lv.parts[id] is FreeWall and t.lv.parts[id].global_position.distance_to(at) < 1.0:
			t.hide(id)
	for id: String in ["b0", "tool_orange", "tool_coral"]:
		t.hide(id)
	(t.lv as Cliff)._eagle.visible = false # the one that only flies about
	var w := FreeWall.new()
	w.begin([Cling.from(row, climber)])
	t.lv.add_part(w, "rock", at)
	w.state.s = [-1] + s
	w.apply({}, true)
	return w


## The middle of a block of the rock. out: so far in front of it
func _at(w: FreeWall, x: float, y: float, out := 0.4) -> Vector3:
	return w.global_position + Vector3(x + 0.5 - FreeWall.W * 0.5, y + 0.5, out)


## Hangs at this block. look: the head is turned that far, above 0 to the left
func _hang(t: HowTool, who: String, w: FreeWall, x: float, y: float, look := 0.0) -> void:
	t.lv.hold_wall(who, w, Vector2(x + 0.5, y + 0.5))
	t.lv.players[who].avatar.head.yaw = look


## The balloon is here with the helper in it. The hot-air part is smaller than it is, or it would fill the picture.
func _balloon(t: HowTool, who: String, at: Vector3, small := 0.5) -> Balloon:
	var b: Balloon = t.lv.parts["balloon_a" if t.lv.stage == 0 else "balloon_b"]
	b.state = {"stop": 1}
	b.apply({}, true)
	b._goal = at
	b._body.position = at
	b._body.reset_physics_interpolation()
	b.set_process(false)
	b._top.visible = true
	b._top.scale = Vector3.ONE * small
	b._top.position.y = 2.6 * (1.0 - small)
	b._veil.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	await t.get_tree().physics_frame
	t.put_at(who, at + Vector3(0, 0.05, -0.2), at + Vector3(0, 0, -5))
	return b


## No tree stands here, it would be in the way.
func _fell(t: HowTool, at: Vector3, r: float) -> void:
	var near := func(p: Vector3) -> bool: return Vector2(p.x - at.x, p.z - at.z).length() < r
	for n in t.lv.get_children():
		if n is MeshInstance3D and near.call(n.global_position):
			n.visible = false
		elif n is MultiMeshInstance3D and n.multimesh.mesh.get_aabb().size.y > 2.0:
			for i: int in n.multimesh.instance_count:
				var tree: Transform3D = n.multimesh.get_instance_transform(i)
				if near.call(tree.origin):
					n.multimesh.set_instance_transform(i, tree.scaled_local(Vector3.ONE * 0.001))


## A soft light of the photographer, for a face or an animal in the shade.
func _light(t: HowTool, at: Vector3, power := 1.6, far := 4.0) -> void:
	t.lv.add_child(Props.light(at, Color(1.0, 0.94, 0.84), power, far))


## Raises the bow or the hammer at a place.
func _aim(t: HowTool, who: String, to: Vector3) -> void:
	var p: Player = t.lv.players[who]
	var d := to - p.global_position - Vector3(0, 1.3, 0)
	p.start_aim()
	p.aim_yaw = atan2(d.x, d.z)
	p.facing = p.aim_yaw
	p.aim_pitch = asin(d.normalized().y)


# --- 1: up the cliff ---------------------------------------------------------------------------

## One on the rock, the other in the balloon, and later the other way round.
func s1_1(t: HowTool) -> void:
	var w := _wall(t, LOW, "orange", ["...##......", "...##......", "...##......", "...##......", "...##......", "....##....."], [-1, -1, 0, 0])
	await _balloon(t, "coral", Vector3(16.6, 2.4, 0.0), 0.46)
	_hang(t, "orange", w, 3.6, 2.7, 1.1)
	await t.wait(0.5)
	t.turn("coral", Vector3(9.0, 3, 0))
	t.pose("orange", "climb_l", 0.1)
	t.pose("coral", "wave", 0.7)
	t.only_labels()
	t.look(Vector3(8.4, 5.2, 2.4), Vector3(14.7, 4.5, -2.4), 41)
	t.arrow([_at(w, 5.6, 2.4), _at(w, 5.6, 4.8)], t.ORANGE)
	t.icon("swap_turns", Vector3(15.6, 6.1, -3), 0.0, 72, Vector2(24, 4))


## He holds on to the rough blocks. One smooth block lies between him and the next ones.
func s1_2(t: HowTool) -> void:
	var w := _wall(t, LOW, "orange", ["..###.###..", "..###.###..", "..###.###..", "..###.###..", "..###.###..", "...##..##.."], [-1, -1, 0, 0])
	t.put("coral", 6.0, 3.0)
	_hang(t, "orange", w, 3.6, 2.3, -1.4)
	await t.wait(0.5)
	t.pose("orange", "climb_r", 0.2)
	t.only_labels()
	t.look(Vector3(18.4, 4.0, 0.3), Vector3(14.5, 3.75, -5.0), 37)
	t.cross(_at(w, 5.0, 1.0), 0.0, 60)
	t.tick(_at(w, 7.1, 1.4), 0.0, 60)
	t.arrow([_at(w, 4.3, 3.2), _at(w, 6.9, 2.9)], t.ORANGE, 0.0, 14, 26)


## Seen from the side where an archer shows her face.
func s1_3(t: HowTool) -> void:
	var w := _wall(t, LOW, "orange", ["....##.....", "....##.....", "...........", "...........", "...##A.....", "...##......"], [0, -1, 0, 0])
	_fell(t, Vector3(20, 1, 0), 4.0)
	await _balloon(t, "coral", Vector3(11.8, 3.5, -1.2))
	_hang(t, "orange", w, 5.0, 2.0, -1.2)
	_aim(t, "coral", _at(w, 5, 4))
	await t.wait(0.8)
	t.pose("orange", "climb_r", 0.2)
	t.only_labels()
	_light(t, t.spot("coral", 1.6) + Vector3(1.4, 0.2, 0.6))
	t.look(Vector3(20.2, 4.9, -0.8), Vector3(13.5, 4.2, -3.1), 40)
	t.arrow([t.spot("coral", 1.4) + Vector3(0.9, 0.1, -0.7), _at(w, 4.7, 4, 0.8)], t.CORAL)


## The bolt and the planks have the same sign, so they belong together.
func s1_4(t: HowTool) -> void:
	var w := _wall(t, LOW, "coral", ["..##.......", "..##..0....", "..##.......", "...4...a...", "...4.......", "..##......."], [-1, -1, 1, 0])
	_fell(t, Vector3(9, 1, 0), 3.0)
	await _balloon(t, "orange", Vector3(17.6, 2.7, -1.0))
	_hang(t, "coral", w, 2.8, 1.9, 1.4)
	_aim(t, "orange", _at(w, 7, 3))
	await t.wait(0.8)
	t.pose("coral", "climb_l", 0.1)
	t.only_labels()
	t.look(Vector3(8.4, 4.6, -0.4), Vector3(14.9, 4.0, -3.1), 41)
	t.arrow([t.spot("orange", 1.5) + Vector3(-0.3, 0.3, -0.8), _at(w, 7.0, 3, 0.9)], t.ORANGE)
	t.arrow([_at(w, 6.0, 3.4), _at(w, 4.1, 3.6)], t.GOLD)
	t.arrow([_at(w, 6.4, 2.6), _at(w, 6.1, 1.7)], t.GOLD, 0.0, 11)
	t.cross(_at(w, 6, 1), 0.0, 44)


# --- 2: snowball run ---------------------------------------------------------------------------

## A smaller run with its own planks. bits: planks that lean to the right, balls: the baskets they belong into
func _run(t: HowTool, size: float, bits: int, balls: Array, home := 0) -> Machines3.SnowRun:
	t.lv.parts.pack.state.done = true # no wolves
	(t.lv as Cliff)._eagle.visible = false
	var m: Machines3.SnowRun = t.lv.parts.puzzle
	m.rounds = [Gearplay.Run.from({"f": bits, "o": 3, "c": 3, "t": balls})]
	m.state = {"round": 0, "s": [bits, home, 3, 3, 0]}
	m.scale = Vector3.ONE * size
	m.apply({}, true)
	for id: String in ["b1", "puzzle_r", "puzzle_6"]:
		t.hide(id)
	return m


## A place on the run, in its own measures.
func _p(m: Machines3.SnowRun, at: Vector3, x := 0.0, y := 0.0, z := 0.6) -> Vector3:
	return m.to_global(at + Vector3(x, y, z))


## Somebody presses ROLL, and the ball goes its way: the basket below has its sign.
func s2_1(t: HowTool) -> void:
	var m := _run(t, 0.62, 0b000010, [1, 2, 0])
	t.lv.parts.puzzle_6.visible = true
	t.move("puzzle_6", 40.5, -11.2)
	t.put("orange", 35.6, -12.4, Vector3(37, 16, -8))
	t.put("coral", 41.5, -11.6, "puzzle_6")
	await t.wait(0.5)
	t.pose("orange", "wave", 0.7)
	t.pose("coral", "hold", 0.4)
	t.only_labels(["puzzle_6"])
	t.look(Vector3(38.5, 18.7, -4.6), Vector3(38.5, 18.15, -14.0), 34)
	t.arrow([_p(m, m.wait_at(0), -0.5), _p(m, m.plank_at(0), -0.8, 0.4), _p(m, m.plank_at(1), 0.3, 0.7), _p(m, m.plank_at(4), -0.1, 0.8), _p(m, m.basket(1), 0.2, 0.3)], t.GOLD)
	t.icon("push", "puzzle_6", 0.9, 56, Vector2(-46, 12))


## The first ball rolls to the left, the second one to the right.
func s2_2(t: HowTool) -> void:
	var m := _run(t, 0.85, 0b010000, [1, 2, 0])
	m._balls[0].position = m.basket(1) + Vector3(0, 0.3, 0.1)
	m._balls[1].position = m.plank_at(4) + Vector3(0.05, 0.5, 0.1)
	m._balls[2].visible = false
	t.put("orange", 35.9, -12.4, Vector3(37.4, 16, -6))
	await t.wait(0.5)
	t.pose("orange", "wave", 0.7)
	t.only_labels()
	t.look(Vector3(38.0, 18.1, -7.0), Vector3(38.0, 17.45, -15.0), 37)
	t.arrow([_p(m, m.plank_at(4), -0.75, 0.75), _p(m, m.basket(1), 0.25, 0.75)], t.GOLD, 0.0, 12, 10)
	t.arrow([_p(m, m.plank_at(4), 0.75, 0.15), _p(m, m.basket(2), 0.1, 0.45)], t.GOLD, 0.0, 12, 10)
	t.number(1, _p(m, m.basket(1), -0.85, 0.85))
	t.number(2, _p(m, m.plank_at(4), 0.75, 0.95))


## Coral hits one of her planks, Orange one of his: both turn.
func s2_3(t: HowTool) -> void:
	var m := _run(t, 0.72, 0b000100, [1, 2, 0])
	t.put("coral", 35.0, -14.0)
	t.put("orange", 42.0, -14.0)
	_aim(t, "coral", m.to_global(m.plank_at(1)))
	_aim(t, "orange", m.to_global(m.plank_at(2)))
	for k in 2: # so many strikes and shots are left
		m._left[k].position = Vector3([4.3, -4.3][k], 5.5, -2.2)
	await t.wait(0.8)
	t.freeze()
	t.only_labels([m._left[0].global_position, m._left[1].global_position], 0.6)
	t.look(Vector3(38.5, 18.4, -5.2), Vector3(38.5, 18.0, -14.4), 36)
	t.arrow([t.spot("coral", 1.6) + Vector3(0.7, 0, 0.3), _p(m, m.plank_at(1), -0.5, -0.45)], t.CORAL)
	t.arrow([t.spot("orange", 1.8) + Vector3(-0.6, 0, 0.3), _p(m, m.plank_at(2), 0.5, -0.45)], t.ORANGE)
	t.arrow([_p(m, m.plank_at(1), 0.85, 0.5), _p(m, m.plank_at(1), -0.8, 0.45)], t.GOLD, 0.0, 11, 22)
	t.arrow([_p(m, m.plank_at(2), -0.85, 0.5), _p(m, m.plank_at(2), 0.8, 0.45)], t.GOLD, 0.0, 11, 22)


## A ball falls into the basket with its sign.
func s2_4(t: HowTool) -> void:
	var m := _run(t, 0.75, 0b000001, [1, 2, 0], 0)
	m._balls[0].position = m.basket(1) + Vector3(0, 1.5, 0.3)
	m._balls[1].position = m.basket(2) + Vector3(0, 0.35, 0.1)
	m._balls[2].position = m.basket(0) + Vector3(0, 0.35, 0.1)
	t.put("orange", 35.8, -12.6, Vector3(37, 16, -4))
	t.put("coral", 41.2, -12.6, Vector3(40, 16, -4))
	await t.wait(0.5)
	t.pose("orange", "fall", 0.1)
	t.pose("coral", "fall", 0.1)
	t.only_labels()
	t.look(Vector3(38.5, 18.2, -5.2), Vector3(38.5, 17.45, -15.0), 36)
	t.arrow([_p(m, m.basket(1), 0.0, 1.05, 0.9), _p(m, m.basket(1), 0.0, 0.4, 0.9)], t.GOLD)
	t.tick(_p(m, m.basket(1)), 0.0, 60, Vector2(0, 58))


# --- 3: the eagle's wall -------------------------------------------------------------------------

## The blue lever has opened the blue shutters. The pink ones stay shut.
func s3_1(t: HowTool) -> void:
	var w := _wall(t, HIGH, "orange", ["....###....", "....#x#....", "....###....", "...........", "...B...A...", "...........", "...........", "...........", ".........y."], [-1, -1, 0, 1], {"shut": {"A": "x", "B": "y"}})
	t.put("coral", 60.0, -9.0)
	_hang(t, "orange", w, 6.2, 1.0, 1.2)
	await t.wait(0.5)
	t.pose("orange", "climb_l", 0.1)
	t.only_labels()
	t.look(Vector3(62.8, 19.0, -10.6), Vector3(66.2, 18.75, -17.0), 42)
	t.hand(_at(w, 5, 1), 0.0, 64, Vector2(-62, 0))
	t.arrow([_at(w, 5.4, 1.8), _at(w, 6.6, 3.3)], FreeWall.DOOR.x)


## He waits beside the rope, because it is about to hang from the other ring.
func s3_2(t: HowTool) -> void:
	var w := _wall(t, HIGH, "orange", ["...........", "......##...", "......##...", "...........", ".A..B......", "...........", "...........", "...........", "..........."], [1, -1, 0, 0])
	_fell(t, Vector3(72, 16, -11), 4.0)
	await _balloon(t, "coral", Vector3(62.2, 17.6, -12.8))
	_hang(t, "orange", w, 6.2, 1.8, -1.2)
	_aim(t, "coral", _at(w, 1, 4))
	await t.wait(0.8)
	t.pose("orange", "hang", 0.1)
	t.only_labels()
	_light(t, t.spot("coral", 1.6) + Vector3(1.4, 0.2, 0.6))
	t.look(Vector3(72.4, 19.4, -11.6), Vector3(65.4, 18.9, -14.9), 41)
	t.arrow([t.spot("coral", 1.4) + Vector3(0.6, 0.2, -0.8), _at(w, 0.6, 4, 0.8)], t.CORAL)
	t.arrow([_at(w, 3.6, 3.2), _at(w, 1.6, 3.2)], t.GOLD, 0.0, 13, 16)
	t.icon("wait", "orange", 2.4, 62)
	t.tick("orange", 2.4, 42, Vector2(30, 28))


## Two rings, two ropes.
func s3_3(t: HowTool) -> void:
	var w := _wall(t, HIGH, "orange", ["...........", "....##.....", "....##.....", "...........", "....A..B...", "...........", "...........", "...........", "..........."], [0, 1, 0, 0], {"ropes": 2})
	await _balloon(t, "coral", Vector3(71.0, 18.6, -12.6))
	_hang(t, "orange", w, 4.0, 1.9, 1.1)
	_aim(t, "coral", _at(w, 7, 4))
	await t.wait(0.8)
	t.pose("orange", "climb_l", 0.1)
	t.only_labels()
	t.look(Vector3(60.6, 19.8, -11.6), Vector3(67.4, 19.2, -15.0), 41)
	t.number(1, _at(w, 4, 4), 0.0, t.GOLD, Vector2(-62, 0))
	t.number(2, _at(w, 7, 4), 0.0, t.GOLD, Vector2(-44, 0))
	t.arrow([t.spot("coral", 1.4) + Vector3(-0.6, 0.0, -0.8), _at(w, 7.4, 4, 0.8)], t.CORAL)


## She hits the eagle, or he leaps out of the red ring.
func s3_4(t: HowTool) -> void:
	var w := _wall(t, HIGH, "orange", ["...........", "....####...", "....####...", "....####...", "...........", "...........", "...........", "...........", "..........."], [-1, -1, 0, 0])
	_fell(t, Vector3(72, 16, -11), 4.0)
	await _balloon(t, "coral", Vector3(61.6, 16.9, -12.2))
	_hang(t, "orange", w, 5.0, 1.5, -1.2)
	var at := Vector3(65.3, 19.9, -13.2)
	_aim(t, "coral", at)
	await t.wait(0.8)
	t.pose("orange", "climb_r", 0.2)
	var eye := Vector3(72.4, 19.4, -11.6)
	var e: Swooper = t.lv.parts.eagle_b
	e.visible = true
	e._body.global_transform = Transform3D(Basis.looking_at(t.spot("orange", 1.4) - at, Vector3(0, 0.75, 0) + (eye - at).normalized() * 0.75, true).scaled(Vector3.ONE * 0.95), at)
	e._wings[0].rotation.z = -0.3
	e._wings[1].rotation.z = 0.5
	e._mark.visible = true
	e._mark.global_position = t.spot("orange", 0.9) + Vector3(0, 0, 0.45)
	_light(t, at.lerp(eye, 0.35), 3.0, 5.0)
	_light(t, t.spot("coral", 1.6) + Vector3(1.4, 0.2, 0.6))
	t.only_labels()
	t.look(eye, Vector3(65.4, 18.9, -14.9), 41)
	t.arrow([t.spot("coral", 1.4) + Vector3(0.6, 0.2, -0.2), at + Vector3(-0.9, 0.0, 0.2)], t.CORAL)
	t.arrow([_at(w, 5.8, 1.6), _at(w, 7.0, 1.6)], t.ORANGE)
	t.arrow([at.lerp(t.spot("orange", 1.2), 0.36), at.lerp(t.spot("orange", 1.2), 0.66)], t.GOLD)


# --- 4: the storm eagle ----------------------------------------------------------------------------

## The summit in the middle of the fight. The eagle is at this place and does what `mode` says.
func _storm(t: HowTool, mode: String, at: Vector3, more := {}) -> StormEagle:
	t.lv.skip_to_boss()
	t.lv.parts.balloon_b.visible = false
	(t.lv as Cliff)._eagle.visible = false
	t.lv.set_state("pack_boss", {"on": true, "wave": 0})
	var e: StormEagle = t.lv.parts.storm
	e.spot = at
	e._was = at
	e._from = at
	var s := {"mode": mode, "hp": 3, "ropes": 0, "pegs": [null, null], "last": 1.0, "to": at}
	s.merge(more, true)
	e.rig.place(at, 0.0, "glide")
	t.lv.set_state("storm", s)
	e.sky.want = 1.0
	e.sky.power = 1.0
	return e


## Up there the hammer is no use.
func s4_1(t: HowTool) -> void:
	var e := _storm(t, "prowl", Vector3(64.6, 48.0, -25.6))
	t.put_at("orange", Vector3(66.9, 46.05, -24.0), Vector3(66, 46, -20))
	t.put_at("coral", Vector3(61.1, 46.05, -25.6))
	await t.wait(0.3)
	_aim(t, "coral", e.foot(0))
	await t.wait(0.7)
	t.freeze()
	e.rig.position = Vector3(64.2, 47.4, -24.9)
	t.only_labels()
	t.look(Vector3(63.9, 48.9, -16.2), Vector3(64.0, 48.35, -26.0), 36)
	t.arrow([t.spot("coral", 1.6) + Vector3(0.6, 0.2, 0), e.foot(0) + Vector3(-0.3, 0, 0)], t.CORAL)
	t.icon("hammer", "orange", 2.5, 58)
	t.cross("orange", 2.5, 40, Vector2(28, 24))


## Both legs are tied.
func s4_2(t: HowTool) -> void:
	var e := _storm(t, "prowl", Vector3(63.8, 48.6, -27.0))
	t.put_at("orange", Vector3(67.0, 46.05, -23.6), Vector3(64, 46, -20))
	t.put_at("coral", Vector3(60.6, 46.05, -23.6), Vector3(64, 46, -20))
	await t.wait(0.3)
	t.lv.set_state("storm", {"mode": "fall", "ropes": 3, "to": Vector3(63.8, 46, -26.4), "pegs": [[Vector3(61.4, 46, -24.6), 4.6], [Vector3(66.2, 46, -24.6), 4.6]]})
	await t.wait(0.35)
	t.freeze()
	t.only_labels()
	t.look(Vector3(63.6, 48.8, -16.8), Vector3(63.8, 48.4, -26.0), 41)
	t.arrow([e.foot(0) + Vector3(-2.6, 1.2, 0), e.foot(0) + Vector3(-2.6, -1.0, 0)], t.GOLD, 0.0, 15)
	t.arrow([e.foot(1) + Vector3(2.6, 1.2, 0), e.foot(1) + Vector3(2.6, -1.0, 0)], t.GOLD, 0.0, 15)


## Down on the ground, and the crown shines.
func s4_3(t: HowTool) -> void:
	var e := _storm(t, "stun", Vector3(65.0, 46.0, -26.4), {"last": 6.0})
	t.put_at("orange", Vector3(61.2, 46.05, -25.2))
	t.put_at("coral", Vector3(70.4, 46.05, -25.6), Vector3(64, 46, -20))
	await t.wait(0.3)
	_aim(t, "orange", e.rig.crown_at())
	await t.wait(0.7)
	t.freeze()
	t.only_labels()
	t.look(Vector3(63.8, 48.0, -18.2), Vector3(63.8, 47.45, -26.0), 38)
	t.arrow([t.spot("orange", 2.0) + Vector3(0.3, 0, 0), e.rig.crown_at() + Vector3(-0.7, 0.2, 0)], t.ORANGE, 0.0, 15, 20)


## It comes down where the red ring is.
func s4_4(t: HowTool) -> void:
	var e := _storm(t, "warn", Vector3(65.4, 48.0, -28.6), {"to": Vector3(64.6, 46, -25.2)})
	t.put_at("orange", Vector3(62.0, 46.05, -23.6), Vector3(58, 46, -18))
	t.put_at("coral", Vector3(67.8, 46.05, -25.6), Vector3(66, 46, -20))
	await t.wait(0.5)
	t.pose("orange", "jump", 0.25)
	e.rig.position = Vector3(65.4, 47.7, -28.2)
	t.only_labels()
	t.look(Vector3(64.0, 49.4, -16.6), Vector3(64.2, 48.3, -26.0), 42)
	t.arrow([Vector3(65.1, 47.6, -26.6), Vector3(64.7, 46.4, -25.4)], t.BAD, 0.0, 15)
	t.arrow([Vector3(64.0, 46.2, -24.6), Vector3(62.6, 46.2, -23.2)], t.ORANGE)


# --- 5: the animals before the snowball run ----------------------------------------------------------

## An animal stands here, looks at a place and does what `mode` says.
func _beast(t: HowTool, id: String, at: Vector3, to: Vector3, mode: String) -> Creature:
	(t.lv as Cliff)._eagle.visible = false
	(t.lv.parts.pack as Pack).may_start = func(): return false # they stay where they are put
	for q: String in ["b1", "puzzle", "puzzle_r", "puzzle_6"]:
		t.hide(q)
	var b: Creature = t.lv.parts[id]
	b.spot = at
	b._goal = at
	b._to_yaw = atan2(to.x - at.x, to.z - at.z)
	b.yaw = b._to_yaw
	b._body.global_position = at
	t.lv.set_state(id, {"mode": mode, "hp": 2, "at": "orange"})
	return b


## It crouches with the red mark, and he gets out of the way.
func s5_1(t: HowTool) -> void:
	_beast(t, "wolf_1", Vector3(39.6, 16, -9.0), Vector3(37.4, 16, -8.6), "warn")
	t.put("coral", 30.0, -14.0)
	t.put("orange", 37.2, -8.6, Vector3(36.0, 16, -5.0))
	await t.wait(0.6)
	t.pose("orange", "run", 0.2)
	t.only_labels()
	t.look(Vector3(38.0, 17.9, -2.6), Vector3(37.9, 16.75, -8.8), 37)
	t.arrow([Vector3(39.0, 16.35, -8.2), Vector3(37.8, 16.35, -8.1)], t.BAD, 0.0, 15)
	t.arrow([Vector3(36.8, 16.3, -7.9), Vector3(35.9, 16.2, -7.2)], t.ORANGE, 0.0, 15)


## He strikes one, she shoots at the other.
func s5_2(t: HowTool) -> void:
	_beast(t, "wolf_1", Vector3(37.8, 16, -8.8), Vector3(36, 16, -8.0), "stun")
	_beast(t, "wolf_2", Vector3(40.4, 16, -9.2), Vector3(42.6, 16, -7.8), "prowl")
	t.put("orange", 36.1, -8.2, Vector3(38, 16, -8.4))
	t.put("coral", 42.6, -8.0, Vector3(40.4, 16, -9.0))
	_aim(t, "coral", Vector3(40.4, 16.7, -9.0))
	await t.wait(0.7)
	t.pose("orange", "swing", 0.32)
	t.only_labels()
	t.look(Vector3(39.3, 18.3, -1.4), Vector3(39.3, 16.95, -8.8), 41)
	t.arrow([t.spot("coral", 1.4) + Vector3(-0.5, 0.0, 0.1), Vector3(40.9, 16.9, -8.8)], t.CORAL)
	t.icon("hit", Vector3(37.2, 17.6, -8.2), 0.0, 66)


## An arrow bounces off its front, the hammer stops it.
func s5_3(t: HowTool) -> void:
	_beast(t, "ram", Vector3(39.6, 16, -9.6), Vector3(36.4, 16, -7.8), "warn")
	t.put("orange", 36.8, -7.8, Vector3(39.4, 16, -9.4))
	t.put("coral", 42.2, -7.8, Vector3(41, 16, -3.0))
	_aim(t, "orange", Vector3(39.2, 17.0, -9.2))
	await t.wait(0.7)
	t.freeze()
	t.only_labels()
	t.look(Vector3(39.3, 18.7, -0.6), Vector3(39.5, 17.2, -9.0), 40)
	t.arrow([t.spot("orange", 1.9) + Vector3(0.4, 0.1, 0.0), Vector3(38.7, 17.2, -8.8)], t.ORANGE)
	t.icon("bow", "coral", 2.3, 60)
	t.cross("coral", 2.3, 42, Vector2(28, 24))


## It sways, and the crystal on its back can be reached.
func s5_4(t: HowTool) -> void:
	_beast(t, "ram", Vector3(38.6, 16, -9.6), Vector3(35.6, 16, -7.6), "stun")
	t.put("orange", 35.6, -8.4, Vector3(37, 16, -3))
	t.put("coral", 41.7, -7.8, Vector3(39, 16, -9.4))
	_aim(t, "coral", Vector3(38.7, 18.1, -9.5))
	await t.wait(0.7)
	t.pose("orange", "cheer", 0.4)
	t.only_labels()
	t.look(Vector3(38.7, 18.8, -0.8), Vector3(38.7, 17.2, -9.0), 40)
	t.arrow([t.spot("coral", 1.7) + Vector3(-0.5, 0.1, 0.0), Vector3(39.3, 17.8, -9.0)], t.CORAL)
