extends RefCounted
## The strips of Clockwork Tower, see tools/how.gd. On the walls everybody shows their back, so here they stand sideways
## on the grips, and the walls are our own: only the blocks a picture is about.

const S := Crag.S


# --- Helpers ----------------------------------------------------------------------------------

## A wall of our own in the place of this part. rows: from the bottom up, seven signs each: o rung, r ring, * and x wheel,
## . smooth. wheels: [column, row, green knobs], one bit for each knob: 1 top, 4 right, 16 bottom, 64 left
func _wall(t: HowTool, id: String, rows: Array, wheels := []) -> Crag:
	var old: Crag = t.lv.parts[id]
	old.visible = false
	old.process_mode = Node.PROCESS_MODE_DISABLED
	var m := Crag.new()
	m.kind = old.kind
	m.begin(old.rounds.duplicate())
	m.rounds[0] = Climb.from("clock", {"r": "/".join(rows), "wh": wheels})
	t.lv.add_part(m, id, old.position)
	m.state = {"on": [false, false], "round": 0, "s": [2, 4, 0], "won": 0, "m": -1, "c": 0}
	m.apply({}, true)
	return m


## Middle of a block. Columns 0 to 6, rows from 0, the ledge below; parts of a block are fine too.
func _block(m: Crag, col: float, row: float, out := 0.3) -> Vector3:
	return m.to_global(Vector3((col - 3) * S, (row + 0.5) * S, out))


## An explorer on the grips of a block. turn: 0 looks at the wall, PI/2 to the right, -PI/2 to the left, PI at us
## up: how high in the block, 0.32 stands on the lower bar, 0.04 hangs like in the game
func _on(t: HowTool, m: Crag, who: String, col: float, row: float, clip: String, at: float, turn: float, tool := true, up := 0.32) -> void:
	var p: Player = t.lv.players[who]
	p.teleport(_block(m, col, row, 0.44) + Vector3(0, up - 0.75, 0))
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
func _see(t: HowTool, m: Crag, col: float, row: float, wide: float) -> void:
	_look(t, _block(m, col, row, 0.3 + wide * S / 0.917), _block(m, col, row), 34)


## The chain from the hook in Orange's hand to this place. Call it after his pose.
func _chain(t: HowTool, to: Vector3, slack := 0.1) -> void:
	await t.wait(0.05) # his hand moves with the next picture
	var a := t.o.avatar.gear_point()
	var c := Links.new(maxi(int(a.distance_to(to) / 0.26), 4))
	t.lv.add_child(c)
	c.span(a, to, slack)


## Places along a part of a circle, in hours: 0 is the top, 3 the right side.
func _arc(m: Crag, col: float, row: float, r: float, from: float, to: float) -> Array:
	return range(13).map(func(i: int) -> Vector3:
		var a := lerpf(from, to, i / 12.0) * TAU / 12.0
		return _block(m, col, row, 0.9) + Vector3(sin(a), cos(a), 0) * r)


## Sparks where the hammer hits, always the same.
func _sparks(t: HowTool, at: Vector3, r := 0.5, n := 12) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 3
	var b := []
	for i in n:
		var a := TAU * (i + rnd.randf() * 0.6) / n
		b.append([Vector3(cos(a), sin(a), rnd.randf_range(-0.3, 0.3)) * r * rnd.randf_range(0.8, 1.4), Vector3.ONE * rnd.randf_range(0.08, 0.17), Color(1.0, 0.86, 0.35) if i % 2 else Color.WHITE, true])
	var v := Vox.node(b, 0.0)
	v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	t.lv.add_child(v)
	v.global_position = at


# --- 1: hook and wheels -----------------------------------------------------------------------

func s1_1(t: HowTool) -> void:
	var m := _wall(t, "wall_a", [".......", ".o..r..", "......."])
	await t.wait(0.4)
	_on(t, m, "orange", 1.0, 2, "throw", 0.4, 2.1)
	await _chain(t, _block(m, 4, 2, 0.4) + Vector3(-0.3, 0.06, 0))
	_see(t, m, 2.55, 2.15, 4.6)
	t.arrow([_block(m, 1.5, 2.85, 0.8), _block(m, 3.8, 2.75, 0.8)], t.ORANGE, 0.0, 15, 20)


## Orange stands on the ledge, Coral flies up to the free grip below him.
func s1_2(t: HowTool) -> void:
	var m := _wall(t, "wall_a", ["...o...", "...o...", "...o..."])
	await t.wait(0.4)
	_on(t, m, "orange", 3.2, 4, "throw", 0.5, -2.2)
	t.o.global_position.z -= 0.34
	_on(t, m, "coral", 3.0, 1.55, "pulled", 0.25, -2.9, false)
	await _chain(t, t.spot("coral", 1.75) + Vector3(-0.1, 0, 0.3), 0.0)
	_see(t, m, 3.0, 3.05, 5.7)
	t.arrow([_block(m, 4.1, 1.7, 0.8), _block(m, 4.1, 3.05, 0.8)], t.CORAL, 0.0, 15)


func s1_3(t: HowTool) -> void:
	var m := _wall(t, "wall_a", [".o.***.", ".o.*x*.", ".o.***."], [[4, 2, 1]])
	await t.wait(0.4)
	_on(t, m, "coral", 1.95, 2, "swing", 0.3, 1.9)
	_sparks(t, _block(m, 2.75, 2.5, 0.6))
	_see(t, m, 3.4, 2.05, 4.9)
	t.arrow(_arc(m, 4, 2, 1.5, 0.95, 2.75), t.CORAL, 0.0, 16)


## Orange rides on a knob from the left to the top.
func s1_4(t: HowTool) -> void:
	var m := _wall(t, "wall_a", [".***...", ".*x*..o", ".***..."], [[2, 2, 64]])
	await t.wait(0.4)
	_on(t, m, "coral", 4.05, 2, "swing", 0.3, -1.9)
	_on(t, m, "orange", 1.0, 2, "hang", 0.4, 0.5, false, 0.04)
	_sparks(t, _block(m, 3.25, 2.5, 0.6))
	_see(t, m, 2.6, 2.2, 5.1)
	t.arrow(_arc(m, 2, 2, 2.0, 9.9, 12.2), t.ORANGE, 0.0, 15)


# --- 2: brass weights -------------------------------------------------------------------------

## A small yard of our own: places are column + row * 4. first: the gold weight, then the others. goal: the green plate
func _yard(t: HowTool, first: Array, goal: int) -> Machines3.HeavyYard:
	var m: Machines3.HeavyYard = t.lv.parts.puzzle
	m.rounds[0] = Gearplay.Heavy.from({"n": 4, "b": first, "p": [], "g": goal})
	m.state = {"round": 0, "s": first, "won": 0}
	m.apply({}, true)
	t.hide("b1")
	return m


## Column and row of a place, from 0. Row 3 is in front.
func _cell(m: Machines3.HeavyYard, c: float, r: float, up := 0.8) -> Vector3: return m.to_global(Vector3((c - 1.5) * m.CELL, up, (r - 1.5) * m.CELL))


## On the plate of this move: 0 to 3 are on the left side, 4 to 7 on the right.
func _stand(t: HowTool, m: Machines3.HeavyYard, who: String, plate: int, to: Vector3, clip: String, at: float, tool := true) -> void:
	t.put_at(who, m.to_global(m.pad_at(plate)) + Vector3(0, 0.12, 0), to)
	_pose(t, who, clip, at, tool)


func s2_1(t: HowTool) -> void:
	var m := _yard(t, [1, 10], 3)
	m._weights[0].visible = false
	await t.wait(0.4)
	_stand(t, m, "orange", 2, _cell(m, 2, 3.4), "throw", 0.4)
	await _chain(t, _cell(m, 2, 2) - Vector3(0.6, 0, 0))
	_look(t, Vector3(36.6, 20.0, -4.6), Vector3(36.95, 16.9, -11.4), 36)
	t.arrow([_cell(m, 2, 2, 2.0), _cell(m, 0, 2, 2.0)], t.ORANGE, 0.0, 15)


func s2_2(t: HowTool) -> void:
	var m := _yard(t, [1, 11], 0)
	m._weights[0].visible = false
	await t.wait(0.4)
	_stand(t, m, "coral", 6, _cell(m, 2, 2.6), "swing", 0.3)
	_sparks(t, _cell(m, 3.5, 2, 1.0))
	_look(t, Vector3(40.4, 20.0, -5.0), Vector3(40.0, 16.9, -11.4), 36)
	t.arrow([_cell(m, 2.6, 2, 0.9), _cell(m, 0.8, 2, 0.9)], t.CORAL, 0.0, 15)


## Nothing stops the gold weight on the green plate.
func s2_3(t: HowTool) -> void:
	var m := _yard(t, [7], 6)
	await t.wait(0.4)
	_stand(t, m, "coral", 1, _cell(m, 2, 2.4), "swing", 0.3)
	_look(t, Vector3(37.8, 21.2, -4.8), Vector3(38.0, 16.9, -12.2), 38)
	t.arrow([_cell(m, -0.2, 1, 0.6), _cell(m, 2.2, 1, 0.6)], t.GOLD, 0.0, 15)
	t.cross(_cell(m, 3, 1, 1.0), 0.7, 62)


## Now a weight stands behind it.
func s2_4(t: HowTool) -> void:
	var m := _yard(t, [6, 7], 6)
	await t.wait(0.4)
	_stand(t, m, "orange", 5, Vector3(41.4, 16, 0), "cheer", 1.4, false)
	t.put_at("coral", _cell(m, 0.7, 1, 0.12), Vector3(38.6, 16, 0))
	_pose(t, "coral", "cheer", 3.6, false)
	_look(t, Vector3(40.0, 20.0, -5.6), Vector3(39.9, 16.9, -12.7), 37)
	t.tick(_cell(m, 2, 1, 1.0), 0.8, 66)


# --- 3: behind the clock face -----------------------------------------------------------------

func s3_1(t: HowTool) -> void:
	var m := _wall(t, "wall_b", ["..***..", "..*x*..", "..***..", ".......", "......."], [[3, 2, 1 | 64]])
	await t.wait(0.4)
	_on(t, m, "orange", 3.0, 3, "hang", 0.4, 0.4, false, 0.04)
	_see(t, m, 3.0, 2.15, 5.0)
	t.tick("orange", 1.0, 62, Vector2(74, 0))
	t.cross(_block(m, 4, 2), 0.0, 62)


## Two hits, and the knob is next to Orange.
func s3_2(t: HowTool) -> void:
	var m := _wall(t, "wall_b", ["..***..", "oo*x*o.", "..***..", ".......", "......."], [[3, 2, 64]])
	await t.wait(0.4)
	_on(t, m, "coral", 0.9, 2, "swing", 0.3, 1.9)
	_on(t, m, "orange", 5.0, 2, "wave", 1.3, 3.4, false)
	_see(t, m, 2.95, 2.15, 5.5)
	t.arrow(_arc(m, 3, 2, 1.5, 10.0, 14.2), t.GOLD, 0.0, 14)
	t.number(1, _block(m, 3, 3.0))
	t.number(2, _block(m, 4, 2.0))


func s3_3(t: HowTool) -> void:
	var m := _wall(t, "wall_b", ["..***..", "..*x*..", "..***..", ".......", "......."], [[3, 2, 1 | 4 | 64]])
	await t.wait(0.4)
	_on(t, m, "coral", 1.95, 2, "swing", 0.3, 2.0, true, 0.04)
	_see(t, m, 2.35, 2.2, 3.5)
	t.cross(_block(m, 3.05, 2), 0.0, 84)


## No grip beside Orange, so she can't come.
func s3_4(t: HowTool) -> void:
	var m := _wall(t, "wall_b", [".......", ".o..o..", ".......", ".......", "......."])
	await t.wait(0.4)
	_on(t, m, "orange", 1.0, 2, "throw", 0.4, 2.1)
	_on(t, m, "coral", 4.0, 2, "idle", 0.4, -2.5, false)
	await _chain(t, t.spot("coral", 1.0) - Vector3(0.25, 0, -0.1), 0.0)
	_see(t, m, 2.55, 2.1, 4.6)
	t.arrow([_block(m, 3.4, 1.75, 0.8), _block(m, 2.4, 1.75, 0.8)], t.CORAL, 0.0, 15)
	t.cross(_block(m, 1.95, 1.75), 0.0, 66)


# --- 4: Ticktock ------------------------------------------------------------------------------

## The beetle at the end of two lit lanes, a weight in each.
func s4_1(t: HowTool) -> void:
	await t.fight("tick", {"w": [2, 2, 2, 1], "lanes": [2, 1], "end": "+30"})
	await t.wait(0.7)
	t.put("orange", 69.4, -24.3, Vector3(71.6, 46, -18))
	t.put("coral", 67.0, -29.0, Vector3(75, 46, -20))
	_pose(t, "orange", "wave", 1.3, false)
	_pose(t, "coral", "cheer", 1.4, false)
	var b: Ticktock = t.lv.parts.boss
	for r in 3: # the numbers only on his side
		b._lanes[r][1].text = "" if r == 0 else str(3 - r)
		b._lanes[r][1].modulate = Color(1.0, 0.95, 0.70)
		b._lanes[r][2].text = ""
	_look(t, Vector3(74.4, 50.6, -18.8), Vector3(63.9, 46.9, -26.0), 37)
	for z: float in [-24.65, -27.55]:
		t.arrow([Vector3(59.9, 46.1, z), Vector3(62.9, 46.1, z)], t.GOLD, 0.0, 11)


## Red lane: whoever stands there jumps out.
func s4_2(t: HowTool) -> void:
	await t.fight("windup", {"mode": "run", "w": [1, 0, 3, 2], "lanes": [2, 0], "_spot": Vector3(58.6, 46, -24.65)})
	await t.wait(0.12)
	t.put_at("coral", Vector3(64.6, 46.7, -22.6), Vector3(64.6, 46, -10))
	t.put("orange", 66.6, -28.0, Vector3(66.0, 46, -10))
	_pose(t, "coral", "jump", 0.25)
	_pose(t, "orange", "wave", 1.3, false)
	_look(t, Vector3(64.6, 50.0, -14.0), Vector3(63.0, 47.2, -25.0), 41)
	t.arrow([Vector3(63.0, 46.3, -24.6), Vector3(63.0, 46.3, -21.4)], t.CORAL, 0.0, 15)
	t.icon("warning", Vector3(66.4, 46.4, -24.6), 0.0, 56, Vector2.ZERO, false)


## The beetle is stuck in the middle, Orange has its key on the hook. Returns where the key is.
func _stuck(t: HowTool, at: Vector3) -> Vector3:
	await t.fight("stuck", {"w": [2, 1, 3, 2], "lanes": [1], "leg": 0, "_spot": Vector3(61.3, 46, -27.55)})
	await t.wait(0.4)
	var b: Ticktock = t.lv.parts.boss
	t.state("boss", {"hook": t.lv.clock}) # only now, before that its key was still where it sleeps
	b.rig.turned = 0.0 # the key from the front
	await t.wait(0.3)
	var g := b.rig.gold_at()
	t.put_at("orange", at, g + Vector3(0, 0, 5.0)) # half to us, so we see his face
	_pose(t, "orange", "throw", 0.5)
	b._box[1].visible = false
	b._chain.visible = false # ours is easier to see
	await _chain(t, g, 0.2)
	return g


func s4_3(t: HowTool) -> void:
	t.put("coral", 57.0, -23.0)
	await _stuck(t, Vector3(66.6, 46.03, -24.4))
	_look(t, Vector3(65.6, 49.8, -15.8), Vector3(64.7, 48.0, -26.6), 38)
	t.arrow([t.spot("orange", 0.7) + Vector3(0.7, 0, 0), t.spot("orange", 0.7) + Vector3(2.2, 0, 0)], t.ORANGE, 0.0, 14)


func s4_4(t: HowTool) -> void:
	var g := await _stuck(t, Vector3(65.7, 46.03, -25.4))
	t.put_at("coral", g + Vector3(-1.6, -1.15, 1.0), g + Vector3(0, 0, 1.6))
	_pose(t, "coral", "swing", 0.27)
	_sparks(t, g + Vector3(-0.5, 0.2, 0.9), 0.8, 16)
	_look(t, Vector3(62.9, 50.2, -17.6), Vector3(63.0, 48.2, -27.6), 38)
