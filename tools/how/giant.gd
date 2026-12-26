extends RefCounted
## The strips of Sleeping Giant. The walls and the totem in these pictures are made for them: only a few things on them, so
## the rule is easy to see, and none of them is the solution of a real one.

const W := Crag.W
const SUN := Color(1.0, 0.76, 0.12) ## the two signs of crystals and stones
const VIOLET := Color(0.70, 0.40, 0.96)
const HOOK := Vector3(0, 0.1, -0.42) ## where the chain begins on Coral's tool


# --- Helpers ---------------------------------------------------------------------------------

## A wall with only these things on it, the lowest row first, signs as in Climb; the sun shines along the rows `ray`.
## Both are on it, x: 1 the blade sends the light up, 2 down.
func _wall(t: HowTool, id: String, rows: String, ray: Array, o: int, c: int, x := 0) -> Crag:
	var old: Crag = t.lv.parts[id]
	var m := Crag.new()
	m.kind = "giant"
	m.begin([Climb.from("giant", {"r": rows, "ray": ray})] + old.rounds.slice(1))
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


## Column and row of a cell, both from 0; row 0 is the floor.
func _at(x: int, y: int) -> int: return y * W + x


## The middle of a cell, in the world.
func _cell(m: Crag, x: float, y: float, out := 0.3) -> Vector3:
	return m.global_position + Vector3((x - 3) * Crag.S, (y + 0.5) * Crag.S, out)


## An explorer in a clip, turned to `yaw` (0 looks south to the camera, PI at the wall), the tool in the hand or not.
func _pose(t: HowTool, who: String, clip: String, at: float, yaw: float, tool := false) -> void:
	var a: Avatar = t.lv.players[who].avatar
	a.hold_gear(tool)
	(a.skeleton.get_node("Springs") as SkeletonModifier3D).active = false # hair and backpack would hang where they were before
	a.rotation.y = yaw
	t.pose(who, clip, at)


## Turns the head to the left (plus) or right and bends the body up (plus) or down, as HeadTurn does while the game runs.
func _bend(t: HowTool, who: String, yaw: float, pitch := 0.0, twist := 0.0) -> void:
	var s: Skeleton3D = t.lv.players[who].avatar.skeleton
	var side := Vector3(sin(yaw), 0, cos(yaw)).cross(Vector3.UP).normalized()
	for q: Array in [["Spine", Basis(side, pitch) * Basis(Vector3.UP, twist)], ["Head", Basis(Vector3.UP, yaw - twist)]]:
		var i := s.find_bone(q[0])
		var g := s.get_bone_global_pose(i)
		g.basis = q[1] * g.basis
		s.set_bone_global_pose(i, g)
	s.force_update_all_bone_transforms()


## A place on the tool in an explorer's hand, measured as in Gear.boxes. Right at once: the tool itself follows the hand
## one picture later.
func _tool(t: HowTool, who: String, at: Vector3) -> Vector3:
	var s: Skeleton3D = t.lv.players[who].avatar.skeleton
	return s.global_transform * s.get_bone_global_pose(s.find_bone("RightHand")) * Gear.in_hand() * at


## A chain from Coral's hook to a place.
func _chain(t: HowTool, to: Vector3) -> void:
	var c := Links.new(18)
	t.lv.add_child(c)
	c.span(_tool(t, "coral", HOOK), to, 0.03)


## The middle of Orange's blade.
func _blade(t: HowTool) -> Vector3: return _tool(t, "orange", Vector3(0, 0.6, 0))


## Orange holds the blade up on the wall, where the sun shines. The light goes on from his blade to cell `to`.
func _shine(t: HowTool, m: Crag, to: Vector2, yaw := 0.4) -> void:
	_pose(t, "orange", "raise", 0.4, yaw, true)
	var a := m.to_local(_blade(t))
	var b := m.to_local(_cell(m, to.x, to.y, 0.5))
	b.x = a.x
	b.z = a.z
	m.clear(m._beam)
	for w: float in [0.42, 0.18]:
		m._shaft(Vector3(-5.6, a.y, a.z), a, w, Color(1.0, 0.88, 0.45, 0.42))
		m._shaft(a, b, w, Color(1.0, 0.90, 0.50, 0.42))
	for n in m.get_children(): # the window is as high as the blade
		if n is MeshInstance3D and n.mesh.has_meta("boxes") and n.mesh.get_meta("boxes")[0][1] == Vector3(0.9, 1.0, 0.9):
			n.position.y = a.y - (n.mesh.get_meta("boxes")[0][0] as Vector3).y


## The way of a bent arrow from a to b, pulled toward c.
func _bow(a: Vector3, c: Vector3, b: Vector3) -> Array:
	return range(13).map(func(i): return a.lerp(c, i / 12.0).lerp(c.lerp(b, i / 12.0), i / 12.0))


## Glowing cubes that fly from a crystal to its stones.
func _sparks(t: HowTool, a: Vector3, b: Vector3, col: Color, high := 0.5) -> void:
	var l := []
	var n := maxi(int(a.distance_to(b) / 0.24), 3)
	for i in range(1, n):
		var u := float(i) / n
		l.append([a.lerp(b, u) + Vector3(0, high * 4.0 * u * (1.0 - u), 0.25 * sin(u * PI)), Vector3.ONE * lerpf(0.08, 0.18, u), col])
	var v := Vox.node(l, 0.0)
	v.material_override = Vox.glow(col, 0.8)
	t.lv.add_child(v)


## The sun, where its light comes from.
func _sun(t: HowTool, at: Vector3, r := 24.0) -> void:
	t._marks.append(func():
		var p := t.seen(at)
		for pass_ in 2:
			var ink := Color(0.29, 0.12, 0.08) if pass_ == 0 else Color(1.0, 0.80, 0.22)
			var more := 4.0 if pass_ == 0 else 0.0
			for i in 10:
				var d := Vector2.from_angle(TAU * i / 10.0)
				t._paper.draw_line(p + d * r * 1.22, p + d * r * 1.62, ink, 7.0 + more * 2.0, true)
				for q: float in [1.22, 1.62]:
					t._paper.draw_circle(p + d * r * q, 3.5 + more, ink)
			t._paper.draw_circle(p, r + more, ink)
		t._paper.draw_circle(p - Vector2(r, r) * 0.22, r * 0.55, Color(1.0, 0.93, 0.62)))


# --- 1: light and hook --------------------------------------------------------------------------

## The sunlight meets the blade and goes on to the crystal.
func s1_1(t: HowTool) -> void:
	var m := _wall(t, "wall_a", "......./..o..../..S....", [2], _at(2, 2), _at(6, 0), 1)
	await t.wait(0.3)
	t.o.global_position += Vector3(0.35, 0, 0)
	_shine(t, m, Vector2(2, 3), -0.1)
	_clean(t)
	t.look(Vector3(11.4, 5.9, 1.8), Vector3(10.9, 5.35, -4.6), 37)
	_sun(t, m.to_global(Vector3(-5.75, 0, 0.8)) + Vector3(0, _blade(t).y - 1.0, 0))


## The crystal shines, and the stones with its sign come out of the wall.
func s1_2(t: HowTool) -> void:
	var m := _wall(t, "wall_a", "......./..o.so./..S.s..", [2], _at(2, 2), _at(5, 2), 1)
	await t.wait(0.3)
	t.o.global_position += Vector3(0.35, 0, 0)
	_shine(t, m, Vector2(2, 3))
	_pose(t, "coral", "wave", 1.89, 0.2)
	for y in 2:
		_sparks(t, _cell(m, 2.3, 3.0, 0.5), _cell(m, 3.5, y + 2.1, 0.7), SUN, 0.3)
	_clean(t)
	t.look(Vector3(17.6, 6.5, 1.2), Vector3(15.45, 5.35, -4.6), 37)
	for y in 2:
		t.icon("sparkle", _cell(m, 4, y + 2, 0.6), 0.0, 46, Vector2(44, -30), false)


## Coral climbs, Orange has to keep the light on.
func s1_3(t: HowTool) -> void:
	var m := _wall(t, "wall_a", "....s../..o.s../..S.s..", [2], _at(2, 2), _at(4, 2), 1)
	await t.wait(0.3)
	t.o.global_position += Vector3(0.35, 0, 0)
	_shine(t, m, Vector2(2, 3))
	_pose(t, "coral", "climb_l", 0.2, -2.4)
	_bend(t, "coral", 1.0)
	t.c.global_position += Vector3(0, -0.4, 0.5)
	_clean(t)
	t.look(Vector3(15.1, 6.2, 1.4), Vector3(14.9, 5.0, -4.6), 38)
	t.arrow([_cell(m, 4.9, 1.7, 0.6), _cell(m, 4.9, 3.0, 0.6)], t.CORAL)
	t.hand("orange", 0.7, 60, Vector2(-60, 20))


## She is on the ledge, and her chain brings him up.
func s1_4(t: HowTool) -> void:
	var m := _wall(t, "wall_a", "..o..../......./..o..r.", [2], _at(2, 1), _at(2, 3), 0)
	await t.wait(0.3)
	_pose(t, "coral", "hold", 0.4, 0.0, true)
	_pose(t, "orange", "pulled", 0.2, 0.4)
	t.o.global_position = _cell(m, 2, 0.9, 0.9)
	_chain(t, t.spot("orange", 1.6))
	m.clear(m._beam)
	_clean(t)
	t.look(Vector3(15.3, 6.0, 2.9), Vector3(14.8, 5.2, -5.0), 40)
	t.arrow([_cell(m, 1.2, 0.9, 0.6), _cell(m, 1.2, 2.4, 0.6)], t.ORANGE)
	t.arrow([_cell(m, 2.7, 3.55, 0.7), _cell(m, 4.5, 3.4, 0.7)], t.CORAL, 0.0, 14, 24)


# --- 2: the totem ---------------------------------------------------------------------------------

## A totem of our own: the faces from the bottom up. The small one shows 0, 1, 2, 3.
func _totem(t: HowTool, faces: Array) -> Machines3.TotemPole:
	var m: Machines3.TotemPole = t.lv.parts.puzzle
	m.state = {"round": 0, "s": faces, "won": 0, "m": -1}
	m.apply({}, true)
	t.hide("puzzle_r")
	t.hide("b1")
	return m


## The two on top change places: one goes down on the left, the other up on the right.
func s2_1(t: HowTool) -> void:
	var m := _totem(t, [0, 1, 3, 2])
	t.put("orange", 35.4, -14.4)
	t.put("coral", 46.0, -7.4)
	await t.wait(0.4)
	_pose(t, "orange", "swing", 0.24, 0.9, true)
	m._stones[2].position += Vector3(-0.95, -0.25, 0.3)
	m._stones[3].position += Vector3(0.95, 0.65, 0.3)
	_clean(t)
	t.look(Vector3(38.0, 19.2, -6.2), Vector3(37.8, 18.6, -16.0), 37)
	var c := m.to_global(m.seat(2)) + Vector3(0, 0.76, 1.2)
	t.arrow(_bow(c + Vector3(-0.9, 1.4, 0), c + Vector3(-3.2, 0.7, 0), c + Vector3(-1.6, -1.0, 0)), t.ORANGE, 0.0, 14)
	t.arrow(_bow(c + Vector3(1.3, -1.2, 0), c + Vector3(3.3, -0.5, 0), c + Vector3(1.6, 1.2, 0)), t.ORANGE, 0.0, 14)


## The lowest one comes out, the others drop, and it goes on top.
func s2_2(t: HowTool) -> void:
	var m := _totem(t, [3, 0, 1, 2]) # with the lowest one on top it is right, as the next picture shows
	t.put("orange", 30.6, -7.4)
	t.put("coral", 42.4, -13.8)
	await t.wait(0.4)
	_pose(t, "coral", "hold", 0.4, -1.0, true)
	m._stones[3].position = m.seat(0) + Vector3(1.6, 0, 0.7)
	for i in 3:
		m._stones[i].position = m.seat(i)
	_chain(t, m._stones[3].global_position + Vector3(0.95, 0.1, 0.2))
	_clean(t)
	t.look(Vector3(40.0, 19.0, -6.2), Vector3(40.0, 18.25, -16.0), 36)
	var a := m._stones[3].global_position + Vector3(0.3, 0.8, 0.8)
	t.arrow(_bow(a, a + Vector3(0.9, 4.6, 0), m.to_global(m.seat(3)) + Vector3(0.1, -0.2, 0.8)), t.CORAL, 0.0, 15)


## Both totems show the same faces.
func s2_3(t: HowTool) -> void:
	var m := _totem(t, [0, 1, 2, 3])
	t.put("orange", 40.7, -13.6)
	t.put("coral", 42.2, -13.6)
	await t.wait(0.4)
	_pose(t, "orange", "wave", 1.89, 0.1)
	_pose(t, "coral", "wave", 2.23, 0.1)
	_clean(t)
	t.look(Vector3(43.0, 19.2, -6.0), Vector3(41.1, 18.2, -16.0), 37)
	t.word("=", m.to_global(Vector3(2.9, 2.7, -3.0)), 0.0, 96)
	t.tick(m.to_global(Vector3(5.6, 4.4, -3.4)), 0.0, 66)


# --- 3: on the giant's chest ------------------------------------------------------------------------

## Light up: the yellow crystal and its stone.
func s3_1(t: HowTool) -> void:
	var m := _wall(t, "wall_b", "..T.t../..o..../..S.s../......./.......", [2], _at(2, 2), _at(6, 0), 1)
	await t.wait(0.3)
	t.o.global_position += Vector3(0.35, 0, 0)
	_shine(t, m, Vector2(2, 3), 0.1)
	_sparks(t, _cell(m, 2.3, 3.0, 0.5), _cell(m, 3.6, 3, 0.7), SUN, 0.3)
	_clean(t)
	t.look(Vector3(66.6, 20.9, -9.8), Vector3(66.0, 19.9, -16.6), 38)


## Light down: the purple ones, and the yellow stone is gone.
func s3_2(t: HowTool) -> void:
	var m := _wall(t, "wall_b", "..T.t../..o..../..S.s../......./.......", [2], _at(2, 2), _at(6, 0), 2)
	await t.wait(0.3)
	t.o.global_position += Vector3(0.35, 0, 0)
	_shine(t, m, Vector2(2, 1), 0.1)
	_sparks(t, _cell(m, 2.3, 1.0, 0.5), _cell(m, 3.6, 1, 0.7), VIOLET, 0.3)
	_clean(t)
	t.look(Vector3(66.6, 20.9, -9.8), Vector3(66.0, 19.9, -16.6), 38)


## He leaves the sunlight, and the stone under her goes back into the wall.
func s3_3(t: HowTool) -> void:
	var m := _wall(t, "wall_b", "......./.o..s../.S...../......./.......", [2], _at(1, 2), _at(4, 2), 0)
	await t.wait(0.3)
	_pose(t, "coral", "hold", 0.4, -0.7, true)
	t.c.avatar.rotation.z = -0.35
	t.c.global_position += Vector3(0.1, -1.0, 0.45)
	_pose(t, "orange", "pulled", 0.2, 0.9)
	t.o.global_position = _cell(m, 2.0, 1.7, 0.9)
	_chain(t, t.spot("orange", 1.2) + Vector3(0.3, 0, 0))
	m.clear(m._beam)
	_clean(t)
	var stone: Node3D = m._nodes[0].stones[0][0]
	stone.position.z = 0.02
	for n: MeshInstance3D in stone.get_children(): # it is as dark as the crystal now
		for i in n.mesh.get_surface_count():
			if n.mesh.surface_get_material(i) is StandardMaterial3D:
				n.set_surface_override_material(i, Vox.glow(SUN.darkened(0.45), 0.25))
	t.look(Vector3(67.2, 21.4, -9.2), Vector3(66.4, 19.7, -16.6), 36)
	t.cross(_cell(m, 4.55, 2.45, 0.5), 0.0, 66)
	t.arrow([_cell(m, 4.85, 1.65, 0.6), _cell(m, 4.85, 0.75, 0.6)], t.CORAL, 0.0, 14)


## The same from a hold that needs no light.
func s3_4(t: HowTool) -> void:
	var m := _wall(t, "wall_b", "......./.o..o../.S...../......./.......", [2], _at(1, 2), _at(4, 2), 0)
	await t.wait(0.3)
	_pose(t, "coral", "hold", 0.4, -0.7, true)
	_pose(t, "orange", "pulled", 0.2, 0.9)
	t.o.global_position = _cell(m, 2.4, 1.7, 0.9)
	_chain(t, t.spot("orange", 1.2) + Vector3(0.3, 0, 0))
	m.clear(m._beam)
	_clean(t)
	t.look(Vector3(66.8, 21.4, -9.6), Vector3(66.0, 19.8, -16.6), 36)
	t.tick(_cell(m, 4, 1.2, 0.6), 0.0, 66)
	t.arrow([_cell(m, 1.7, 2.9, 0.6), _cell(m, 3.1, 2.9, 0.6)], t.ORANGE, 0.0, 14)


# --- 4: Grum ------------------------------------------------------------------------------------------

## A moment with stones of our own: [side, column, row, height, sign], and which of them are up.
func _grum(t: HowTool, scene: String, stones: Array, up: Array, more := {}) -> Grum:
	var s := {"hp": 3, "stones": stones, "up": up, "fade": stones.map(func(_q): return -1.0), "broken": stones.map(func(_q): return 0.0)}
	s.merge(more, true)
	await t.fight(scene, s)
	return t.lv.parts.boss


## Orange with the blade, turned a bit toward us. The light starts at his blade again.
func _light(t: HowTool, g: Grum, yaw: float) -> void:
	_pose(t, "orange", "raise", 0.4, yaw, true)
	g._ray(g._rays[0], _tool(t, "orange", Vector3(0, 0.8, 0)), Grum.CRYSTAL[g.state.lit], 0.18)


## Light on the left crystal, and all stones with its sign rise.
func s4_1(t: HowTool) -> void:
	var g := await _grum(t, "light", [[-1, 1, 1, 1, 0], [-1, 2, 0, 2, 0]], [1, 1])
	t.put("orange", 61.0, -23.1)
	t.put("coral", 70.0, -21.8)
	await t.wait(0.5)
	_light(t, g, -0.9)
	_clean(t)
	t.look(Vector3(60.6, 49.3, -12.0), Vector3(59.0, 48.5, -24.0), 32)
	for i in 2:
		var at := g.top_of(i)
		t.arrow([at + Vector3(0, 0.3, 0), at + Vector3(0, 1.7, 0)], t.GOLD, 0.0, 13)


## She hops on. The light is on the other sign now, and her next stone is up.
func s4_2(t: HowTool) -> void:
	var g := await _grum(t, "light", [[-1, 1, 1, 1, 0], [-1, 0, 0, 2, 1]], [1, 1])
	t.lv._keep_dir("orange", 1)
	await t.wait(1.9) # the other stone sinks first, then it rises
	_light(t, g, 0.1)
	_pose(t, "coral", "jump", 0.10, 1.2)
	t.c.global_position = g.top_of(0) + Vector3(-0.1, 0.12, 0)
	_clean(t)
	t.look(Vector3(61.6, 49.4, -13.4), Vector3(61.4, 48.3, -26.0), 32)
	t.arrow([g.top_of(0) + Vector3(0.8, 1.2, 0), g.top_of(1) + Vector3(0.1, 0.4, 0)], t.CORAL, 0.0, 14, 34)


## He is about to jump, and the crack will run along the red lane. Orange leaps aside.
func s4_3(t: HowTool) -> void:
	var g := await _grum(t, "jump", [], [], {"marks": [Vector3(63.8, 46, -23.1)]})
	t.put("coral", 54.0, -21.8)
	await t.wait(0.8)
	t.put("orange", 61.4, -23.6)
	_pose(t, "orange", "jump", 0.25, -0.6)
	t.o.global_position.y += 0.3
	for r in g._rays:
		r.visible = false
	_clean(t)
	t.look(Vector3(62.8, 50.8, -14.2), Vector3(62.9, 47.7, -26.0), 36)
	t.arrow([Vector3(63.4, 46.2, -22.6), Vector3(60.2, 46.2, -22.6)], t.ORANGE)
	t.icon("warning", Vector3(66.0, 46.2, -23.4), 0.0, 62, Vector2.ZERO, false)


## Beside his chest she pulls at the golden sun, and Orange keeps the light on her stone.
func s4_4(t: HowTool) -> void:
	var g := await _grum(t, "pull", [[-1, 0, 0, 2, 1]], [1])
	t.put("orange", 65.4, -23.8)
	await t.wait(0.3)
	_light(t, g, 0.1)
	_pose(t, "coral", "hold", 0.4, 1.3, true)
	g._chain.span(_tool(t, "coral", HOOK), g.rig.gold_at(), 0.02)
	g.rig.skin.set_shader_parameter("crown", 1.0) # it pulses
	_clean(t)
	t.look(Vector3(63.0, 49.4, -13.6), Vector3(63.3, 48.4, -28.0), 32)
	t.icon("pull", "coral", 0.9, 58, Vector2(-62, 0))
	t.hand("orange", 0.7, 58, Vector2(62, 6))
