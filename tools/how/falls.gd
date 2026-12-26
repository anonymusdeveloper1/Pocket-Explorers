extends RefCounted
## The strips of Frozen Falls, see tools/how.gd. On the walls everybody shows their back, so here they stand sideways on
## the grips, and the walls are our own: only the blocks a picture is about.

const S := Crag.S
const ICE := Color(0.62, 0.92, 1.0)


# --- Helpers ----------------------------------------------------------------------------------

## A wall of our own in the place of this part. rows: from the bottom up, seven signs each: o rock, w water, . smooth
## hail: columns with falling ice. r: which wall of the part, from 0
func _wall(t: HowTool, id: String, r: int, rows: Array, hail := []) -> Crag:
	var old: Crag = t.lv.parts[id]
	old.visible = false
	old.process_mode = Node.PROCESS_MODE_DISABLED
	var m := Crag.new()
	m.kind = old.kind
	m.begin(old.rounds.duplicate())
	m.rounds[r] = Climb.from("falls", {"r": "/".join(rows), "k": 2, "hail": hail})
	t.lv.add_part(m, id, old.position)
	m.state = {"on": [false, false], "round": r, "s": [2, 4, 0], "won": 0, "m": -1, "c": 0}
	m.apply({}, true)
	return m


## Middle of a block. Columns 0 to 6, rows from 0, the ledge below; parts of a block are fine too.
func _block(m: Crag, col: float, row: float, out := 0.3) -> Vector3:
	var r: int = m.state.round
	return m.to_global(Vector3((col - 3) * S, m._bottom[r] + (row + 0.5) * S, -Crag.BACK * r + out))


## An explorer on the grips of a block. turn: 0 looks at the wall, PI/2 to the right, -PI/2 to the left, PI at us
func _on(t: HowTool, m: Crag, who: String, col: float, row: float, clip: String, at: float, turn: float, tool := true) -> void:
	var p: Player = t.lv.players[who]
	p.teleport(_block(m, col, row, 0.44) + Vector3(0, -0.43 if row > 0.0 else -0.73, 0))
	p.facing = PI - turn
	_pose(t, who, clip, at, tool)


## The tool is in the right hand and hides the face of whoever looks to the right, so they are shown mirrored.
func _pose(t: HowTool, who: String, clip: String, at: float, tool := true) -> void:
	var p: Player = t.lv.players[who]
	t.pose(who, clip, at)
	p.avatar.rotation.y = p.facing
	p.avatar.hold_gear(tool)
	if sin(p.facing) > 0.1:
		p.avatar.scale.x = -1.0
		for q: MeshInstance3D in p.avatar.find_children("*", "MeshInstance3D", true, false):
			for i in q.mesh.get_surface_count():
				var k := q.get_active_material(i) as BaseMaterial3D
				if k and k.cull_mode == BaseMaterial3D.CULL_DISABLED: # mirrored, both sides would be lit the wrong way
					k = k.duplicate()
					k.cull_mode = BaseMaterial3D.CULL_BACK
					q.set_surface_override_material(i, k)


## The camera. Dust that drifts about could float right in front of it, so it goes. Splinters and sparks stay.
func _look(t: HowTool, eye: Vector3, at: Vector3, fov: float) -> void:
	for n: CPUParticles3D in t.lv.find_children("*", "CPUParticles3D", false, false):
		n.visible = n.visible and n.one_shot
	t.look(eye, at, fov)


## The camera in front of the wall: this place in the middle, so many blocks from left to right.
func _see(t: HowTool, m: Crag, col: float, row: float, wide: float, side := 0.0, up := 0.0) -> void:
	var at := _block(m, col, row)
	var d := wide * S / 0.917
	_look(t, at + Vector3(side, up, sqrt(d * d - side * side - up * up)), at, 34)


func _boxes(t: HowTool, at: Vector3, b: Array) -> void:
	var v := Vox.node(b, 0.02)
	v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	t.lv.add_child(v)
	v.global_position = at


## A cloud of small ice cubes round a place, always the same. light: they glow
func _bits(t: HowTool, at: Vector3, r: float, n: int, light := false, big := 1.0) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 3
	var b := []
	for i in n:
		var a := TAU * (i + rnd.randf() * 0.6) / n
		b.append([Vector3(cos(a), sin(a), rnd.randf_range(-0.2, 0.4)) * r * rnd.randf_range(0.8, 1.25), Vector3.ONE * rnd.randf_range(0.10, 0.20) * big, ICE if i % 2 else Color.WHITE, light])
	_boxes(t, at, b)


# --- Ice on a wall. Blocks are [column, row] ----------------------------------------------------

func _num(m: Crag, cell: Array) -> int: return m.pitch().num[cell[1] * Climb.W + cell[0]]


## These blocks of water are ice, the oldest first.
func _ice(m: Crag, cells: Array) -> void:
	var x := 0
	for i in cells.size():
		x |= (_num(m, cells[i]) + 1) << (1 + 4 * (i + 2 - cells.size()))
	m.state.s[2] = x
	m.apply({}, true)
	for l: Label3D in m._nodes[m.state.round].tag.values(): # the numbers on it, large
		l.pixel_size = 0.95 / 64.0
		l.position += Vector3(-0.38, 0.08, 0)


## This one is melting away.
func _melt(t: HowTool, m: Crag, cell: Array) -> void:
	var d: Dictionary = m._nodes[m.state.round]
	var q := _num(m, cell)
	(d.ice[q] as Node3D).scale = Vector3(0.86, 0.5, 1.0)
	(d.ice[q] as Node3D).position.y -= 0.32
	(d.water[q] as Node3D).visible = true
	var b := []
	for p: Array in [[-0.45, -0.75, 0.15], [-0.1, -0.95, 0.20], [0.35, -0.7, 0.14], [0.2, -1.25, 0.16], [-0.35, -1.4, 0.13]]:
		b.append([Vector3(p[0], p[1], 0), Vector3(p[2], p[2] * 1.5, p[2]), Color(0.35, 0.75, 1.0)])
	_boxes(t, _block(m, cell[0], cell[1], 0.6), b)


## And this one has just frozen.
func _fresh(t: HowTool, m: Crag, cell: Array) -> void:
	var d: Dictionary = m._nodes[m.state.round]
	(d.ice[_num(m, cell)] as Node3D).visible = true
	(d.water[_num(m, cell)] as Node3D).visible = false
	_bits(t, _block(m, cell[0], cell[1], 0.6), 0.9, 14, true)


## Falling chunks where this picture needs them: [column, row]
func _hail(m: Crag, list: Array) -> void:
	for i in m._hail.size():
		var n: Node3D = m._hail[i][0]
		n.visible = i < list.size()
		if n.visible:
			n.global_position = _block(m, list[i][0], list[i][1], 0.75)
			n.scale = Vector3.ONE * 1.45
			n.rotation = Vector3(i * 0.7, i * 1.3, 0.3)


# --- 1: ice and shield ------------------------------------------------------------------------

func s1_1(t: HowTool) -> void:
	var m := _wall(t, "wall_a", 0, ["....w..", "oo..w..", "....w.."])
	await t.wait(0.4)
	_on(t, m, "coral", 1.1, 2, "cast", 0.46, 2.1)
	_fresh(t, m, [4, 2])
	_see(t, m, 2.7, 2.1, 4.7)
	t.arrow([_block(m, 1.8, 2.3, 0.8), _block(m, 3.3, 2.1, 0.8)], t.CORAL, 0.0, 15)


## The third block melts the first one.
func s1_2(t: HowTool) -> void:
	var m := _wall(t, "wall_a", 0, [".......", "o.www..", "......."])
	_ice(m, [[2, 2], [3, 2]])
	await t.wait(0.4)
	_on(t, m, "coral", 0.6, 2, "cast", 0.46, 2.1)
	_melt(t, m, [2, 2])
	_fresh(t, m, [4, 2])
	_see(t, m, 2.45, 2.0, 5.2)
	t.arrow([_block(m, 1.2, 2.8, 0.8), _block(m, 4.0, 2.7, 0.8)], t.CORAL, 0.0, 15, 22)
	t.cross(_block(m, 2, 1.1), 0.0, 58)


func s1_3(t: HowTool) -> void:
	var m := _wall(t, "wall_a", 0, [".o.oo..", ".o.oo..", ".o.oo.."], [3, 4])
	await t.wait(0.4)
	_on(t, m, "coral", 3.0, 1, "fall", 0.2, 2.8, false)
	_hail(m, [[3, 2.25], [3, 3.1], [4, 1.3], [4, 2.3], [4, 3.2]])
	_bits(t, t.spot("coral", 1.8), 0.6, 9, false, 1.2)
	_see(t, m, 3.0, 2.15, 5.0)
	t.cross("coral", 0.9, 66, Vector2(-86, 0))


## The same place, but now with a roof.
func s1_4(t: HowTool) -> void:
	var m := _wall(t, "wall_a", 0, [".o.oo..", ".o.oo..", ".o.oo.."], [3, 4])
	await t.wait(0.4)
	_on(t, m, "orange", 3.0, 2.05, "guard", 0.6, PI)
	_on(t, m, "coral", 3.0, 0.8, "wave", 1.3, PI, false)
	(t.o.avatar._in_hand.get_child(0) as Node3D).scale *= 1.4 # it is what matters here
	_hail(m, [[3, 3.1], [4, 1.3], [4, 2.3], [4, 3.2]])
	_bits(t, t.spot("orange", 1.9), 0.95, 14, false, 1.3)
	_see(t, m, 3.0, 2.0, 4.9, 0.0, 4.0)
	t.hand("orange", 0.9, 62, Vector2(-108, 0))
	t.tick("coral", 0.8, 62, Vector2(-82, 0))


# --- 2: frost picture -------------------------------------------------------------------------

## A small picture of our own. goal and now: one sign per tile, 1 is ice
func _floor(t: HowTool, goal: String, now: String) -> Machines3.FrostFloor:
	var m: Machines3.FrostFloor = t.lv.parts.puzzle
	m.rounds[0] = Gearplay.Frost.from({"w": 3, "h": 3, "g": goal})
	m.state = {"round": 0, "s": Array(now.split("")).map(func(q): return int(q)), "won": 0}
	m.apply({}, true)
	t.hide("b1")
	return m


## Column and row of a tile, from 0. Row 2 is in front.
func _tile(m: Machines3.FrostFloor, c: float, r: float, up := 0.4) -> Vector3: return m.to_global(Vector3((c - 1) * m.CELL, up, (r - 1) * m.CELL))


## On the plate of this move: 2 is Coral's for the middle row, 7, 9 and 11 are Orange's at the back.
func _stand(t: HowTool, m: Machines3.FrostFloor, who: String, plate: int, to: Vector3, clip: String, at: float, tool := true) -> void:
	t.put_at(who, m.to_global(m.pad_at(plate)) + Vector3(0, 0.12, 0), to)
	_pose(t, who, clip, at, tool)


func s2_1(t: HowTool) -> void:
	var m := _floor(t, "000000000", "000111000")
	await t.wait(0.4)
	_stand(t, m, "coral", 2, _tile(m, 1, 2.4), "cast", 0.46)
	_bits(t, _tile(m, 2.2, 1, 0.8), 0.7, 14, true)
	_look(t, Vector3(37.6, 21.6, -5.2), Vector3(38.0, 16.6, -11.9), 36)
	t.arrow([_tile(m, -0.45, 0.6, 0.9), _tile(m, 2.4, 0.6, 0.9)], t.CORAL, 0.0, 14)


func s2_2(t: HowTool) -> void:
	var m := _floor(t, "000000000", "101101101")
	await t.wait(0.4)
	_stand(t, m, "orange", 9, _tile(m, 1, 1), "cast", 0.46)
	for r in 3:
		_bits(t, _tile(m, 1, r, 0.8), 0.75, 9, false, 1.9)
	_look(t, Vector3(40.6, 21.2, -5.4), Vector3(38.8, 16.7, -12.6), 38)
	t.arrow([_tile(m, 1, 0, 1.0), _tile(m, 1, 2, 1.0)], t.ORANGE, 0.0, 15)


## Coral was first, Orange second: the tile where they cross is his.
func s2_3(t: HowTool) -> void:
	var m := _floor(t, "000000000", "000101000")
	await t.wait(0.4)
	_stand(t, m, "orange", 9, _tile(m, 1, 1), "cast", 0.46)
	_stand(t, m, "coral", 2, _tile(m, 1, 2.4), "cast", 0.46)
	_look(t, Vector3(37.6, 22.6, -5.4), Vector3(38.2, 16.9, -12.6), 38)
	t.arrow([_tile(m, 0, 1, 0.8) - Vector3(0.9, 0, 0), _tile(m, 0.6, 1, 0.8)], t.CORAL, 0.0, 14)
	t.arrow([_tile(m, 1, 0, 0.8) - Vector3(0, 0, 0.7), _tile(m, 1, 0.5, 0.8)], t.ORANGE, 0.0, 14)
	t.number(1, "coral", 2.4, t.CORAL)
	t.number(2, "orange", 1.0, t.ORANGE, Vector2(56, 0))
	t.icon("orange_head", _tile(m, 1, 1.1), 0.0, 50)


## Only here the gold corners show up.
func s2_4(t: HowTool) -> void:
	var m := _floor(t, "010111010", "010111010")
	await t.wait(0.4)
	_stand(t, m, "coral", 0, Vector3(35.6, 16, 0), "wave", 1.3, false)
	_stand(t, m, "orange", 1, Vector3(41.0, 16, 0), "cheer", 1.4, false)
	_look(t, Vector3(38.9, 21.5, -5.0), Vector3(38.9, 16.5, -12.0), 37)
	t.tick(_tile(m, 1, 1), 0.0, 66)


# --- 3: the great fall ------------------------------------------------------------------------

func s3_1(t: HowTool) -> void:
	t.hide("b2")
	await t.wait(0.4)
	t.put_at("orange", Vector3(65.2, 17.02, -3.5), Vector3(66.0, 16, 10))
	t.put_at("coral", Vector3(67.8, 17.02, -3.5), Vector3(66.6, 16, 10))
	_pose(t, "orange", "cheer", 3.6, false)
	_pose(t, "coral", "cheer", 1.4, false)
	_look(t, Vector3(66.5, 17.6, 2.4), Vector3(66.5, 21.0, -4.6), 66)
	for i in 3: # so many blocks stay frozen on each wall
		var at := Vector3(66.5, [22.5, 30.5, 40.0][i], [-17.0, -19.0, -21.0][i])
		t.icon("ice", at, 0.0, [58, 48, 42][i], Vector2(-24, 0))
		t.word("x%d" % [3, 2, 2][i], at, 0.0, [36, 30, 26][i], t.WHITE, Vector2(30, 0))


const BLOCKS := [".......", "o.w.wo.", "...w...", ".......", "......."] ## of the next two pictures


## Orange stands on number 1, so there is no new ice.
func s3_2(t: HowTool) -> void:
	var m := _wall(t, "wall_b", 1, BLOCKS)
	_ice(m, [[4, 2], [3, 3]])
	await t.wait(0.4)
	_on(t, m, "coral", 0.6, 2, "cast", 0.46, 2.1)
	_on(t, m, "orange", 3.95, 2, "idle", 0.4, 3.5, false)
	(m._nodes[1].tag[_num(m, [4, 2])] as Label3D).position += Vector3(0.42, -0.25, 0.5) # beside him
	_see(t, m, 2.7, 2.35, 5.4)
	t.arrow([_block(m, 1.2, 2.4, 0.8), _block(m, 1.8, 2.3, 0.8)], t.CORAL, 0.0, 15)
	t.cross(_block(m, 2.1, 2), 0.0, 62)


## First he steps onto the rock.
func s3_3(t: HowTool) -> void:
	var m := _wall(t, "wall_b", 1, BLOCKS)
	_ice(m, [[4, 2], [3, 3]])
	await t.wait(0.4)
	_on(t, m, "coral", 0.6, 2, "cast", 0.46, 2.1)
	_on(t, m, "orange", 5.0, 2, "cheer", 1.4, 3.3, false)
	_melt(t, m, [4, 2])
	_fresh(t, m, [2, 2])
	_see(t, m, 2.85, 2.35, 5.6)
	t.arrow([_block(m, 1.2, 2.4, 0.8), _block(m, 1.7, 2.3, 0.8)], t.CORAL, 0.0, 15)
	t.arrow([_block(m, 4.0, 2.85, 0.8), _block(m, 4.85, 3.0, 0.8)], t.ORANGE, 0.0, 15, 16)
	t.tick("orange", 0.0, 58, Vector2(0, 26))


## Both have reached the ledge: the next wall.
func s3_4(t: HowTool) -> void:
	var m := _wall(t, "wall_b", 2, ["..o.o..", ".o...o.", "...o...", ".......", ".......", ".......", "......."])
	await t.wait(0.4)
	_on(t, m, "coral", 2.3, 0, "cheer", 1.4, 3.0, false)
	_on(t, m, "orange", 3.7, 0, "cheer", 3.6, 3.4, false)
	for who: String in ["orange", "coral"]:
		t.lv.players[who].global_position.z += 0.7
	_see(t, m, 3.0, 0.35, 4.8, 2.0, 0.6)
	t.arrow([_block(m, 4.75, 0.3, 0.8), _block(m, 4.75, 1.45, 0.8)], t.GOLD, 0.0, 15)


# --- 4: Tundro --------------------------------------------------------------------------------

## The hoof marks over his back show how many puddles have to be ice.
func s4_1(t: HowTool) -> void:
	await t.fight("wait", {"hp": 2, "ice": [3, 4]})
	t.put("coral", 68.6, -23.4, Vector3(60, 46, -22.4))
	t.put("orange", 71.0, -28.0)
	await t.wait(0.5)
	_pose(t, "coral", "cast", 0.46)
	var h: Node3D = t.lv.parts.boss._hoofs
	h.scale = Vector3.ONE * 1.6
	h.global_position = Vector3(59.4, 50.7, -24.5)
	_look(t, Vector3(69.4, 49.6, -15.2), Vector3(64.4, 47.7, -24.6), 42)
	t.arrow([t.spot("coral", 1.4) - Vector3(0.6, 0, 0), Vector3(64.2, 46.6, -23.9)], t.CORAL, 0.0, 14)


## Orange calls him along the row with the ice.
func s4_2(t: HowTool) -> void:
	await t.fight("slip", {"_spot": Vector3(61.4, 46, -23.9), "ice": [4]})
	t.put("coral", 67.0, -27.8, Vector3(70, 46, -10))
	await t.wait(0.12)
	t.turn("orange", Vector3(64.0, 46, -18.0)) # so we see his shield
	_pose(t, "orange", "raise", 0.6)
	for n in t.lv.parts.boss._marks:
		n.get_child(1).visible = false
	_look(t, Vector3(69.4, 48.6, -16.4), Vector3(67.7, 47.7, -24.0), 45)
	t.hand("orange", 2.8, 60, Vector2(-14, 0))


## His feet are frozen: Orange bashes the golden bell.
func s4_3(t: HowTool) -> void:
	await t.fight("down")
	await t.wait(0.8)
	var g: Vector3 = t.lv.parts.boss.rig.gold_at()
	t.put_at("orange", g + Vector3(2.3, -2.15, -1.3), g)
	t.put_at("coral", Vector3(66.6, 46.02, -21.4), Vector3(69.4, 46, -20.6))
	for who: String in ["orange", "coral"]:
		_pose(t, who, "cast", 0.46)
	_look(t, Vector3(73.4, 49.4, -15.6), Vector3(69.4, 47.9, -24.2), 41)
	t.arrow([t.spot("orange", 2.15) + Vector3(0.2, 0, 0), g + Vector3(0.8, -0.2, 0)], t.ORANGE, 0.0, 14)
	t.arrow([Vector3(67.3, 47.1, -21.4), Vector3(68.4, 46.7, -22.0)], t.CORAL, 0.0, 12)


## The storm breaks at the shield.
func s4_4(t: HowTool) -> void:
	seed(4) # the same snow every time
	var snow: CPUParticles3D = t.lv.parts.boss._snow
	snow.use_fixed_seed = true
	snow.seed = 4
	await t.fight("blow")
	t.put("orange", 64.9, -25.4, Vector3(58.8, 46, -26.0))
	t.put("coral", 66.3, -25.2, Vector3(64.0, 46, -10))
	await t.wait(0.2)
	t.turn("orange", Vector3(60.0, 46, -20.0))
	_pose(t, "orange", "raise", 0.6)
	_pose(t, "coral", "idle", 0.4)
	_look(t, Vector3(62.8, 48.4, -17.0), Vector3(62.6, 47.8, -25.0), 42)
	t.tick("coral", 2.4, 60)
