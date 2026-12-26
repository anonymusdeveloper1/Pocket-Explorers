extends RefCounted
## The strips of Switchworks, see tools/how.gd. What is static at the end (faces to the camera, small numbers, speech
## bubbles) works in every world, lighthouse.gd uses it too.

const INK := Color(0.29, 0.12, 0.08)


# --- 1: loading bays -------------------------------------------------------------------------

## The hall with only these crates in it, and without the signs.
func _bays(t: HowTool, keep: Array) -> void:
	for id: String in ["b0", "b0o", "b0c", "c0", "c1", "c2", "c3", "c4"]:
		if not id in keep:
			t.hide(id)
	t.lv._full = true # nobody says now whether the order is right
	calm(t)
	for i in 5: # the numbers higher up, so they don't hide anybody
		for l: Label3D in t.lv.parts["bay%d" % i].find_children("*", "Label3D", true, false):
			l.position.y = 2.1


## Orange knows something about two crates, Coral about two others.
func s1_1(t: HowTool) -> void:
	_bays(t, ["b0o", "b0c"])
	t.move("b0o", 13.6, 0.0)
	t.move("b0c", 18.6, 0.0)
	t.put("orange", 14.9, 1.2, Vector3(18.0, 1, 3.2))
	t.put("coral", 17.3, 1.2, Vector3(14.0, 1, 3.2))
	await t.wait(0.3)
	t.pose("orange", "cast", 0.4)
	t.pose("coral", "wave", 0.65)
	t.only_labels(["b0o", "b0c"])
	t.look(Vector3(16.1, 2.9, 8.4), Vector3(16.1, 2.2, 0.6), 33)
	glance(t, "orange", 0.5)
	glance(t, "coral", 0.5)
	says(t, "orange", [0, 1], Vector2(24, -72))
	says(t, "coral", [3, 4], Vector2(-24, -72))


## Every plate has a number and takes one crate.
func s1_2(t: HowTool) -> void:
	_bays(t, ["c0", "c1", "c3", "c4"])
	for i in 5:
		t.move("bay%d" % i, 12.5 + i * 1.55, -4.4)
	t.load_on("c3", "bay1")
	t.load_on("c1", "bay3")
	t.put("orange", 11.75, -4.3, Vector3(13, 1, -4.3))
	t.carry("orange", "c4")
	t.put("coral", 19.45, -4.3, Vector3(18, 1, -4.3))
	t.carry("coral", "c0")
	await t.wait(0.4)
	t.pose("orange", "carry_walk", 0.2)
	t.pose("coral", "carry_walk", 0.2)
	t.only_labels(["bay0", "bay1", "bay2", "bay3", "bay4"])
	t.look(Vector3(15.6, 4.5, 4.2), Vector3(15.6, 2.0, -4.4), 39)
	glance(t, "orange", 0.8)
	glance(t, "coral", 0.8)
	t.arrow([Vector3(15.6, 2.45, -4.2), Vector3(15.6, 1.5, -4.2)], t.GOLD, 0.0, 14)


## What the clues say: this one is left of that one.
func s1_3(t: HowTool) -> void:
	_bays(t, ["c0", "c1"])
	t.load_on("c0", "bay1")
	t.put("orange", 8.9, -3.4, Vector3(12, 1, -1.8))
	t.put("coral", 14.95, -4.2, Vector3(13.2, 1, -4.1))
	t.carry("coral", "c1")
	await t.wait(0.4)
	t.pose("orange", "cast", 0.4)
	t.pose("coral", "carry_walk", 0.2)
	t.only_labels(["bay1", "bay2"])
	t.look(Vector3(11.5, 3.8, 3.4), Vector3(11.75, 2.05, -4.4), 36)
	glance(t, "orange", 0.4)
	glance(t, "coral", 0.8)
	says(t, "orange", [0, 1], Vector2(26, -70))
	t.arrow([Vector3(13.9, 2.5, -4.1), Vector3(13.1, 1.35, -4.4)], t.CORAL, 0.0, 12, 14)


## All five are right: the gate opens.
func s1_4(t: HowTool) -> void:
	_bays(t, ["c0", "c1", "c2", "c3", "c4"])
	for i in 5:
		t.move("bay%d" % i, 19.0 + i * 1.5, -4.8)
		t.load_on("c%d" % [3, 0, 1, 4, 2][i], "bay%d" % i)
	t.state("gate_0", {"open": true})
	t.put("orange", 17.9, -0.5, Vector3(15, 1, 2.8))
	t.put("coral", 20.1, 0.0, Vector3(15, 1, 2.8))
	await t.wait(1.8)
	t.pose("orange", "hang", 0.2)
	t.pose("coral", "shoot", 0.44)
	t.only_labels(["bay0", "bay1", "bay2", "bay3", "bay4"])
	t.look(Vector3(14.3, 4.5, 3.5), Vector3(22.0, 1.9, -2.5), 43)
	t.tick(Vector3(20.6, 4.7, -5.6), 0.0, 70)


# --- 2: sorting line -------------------------------------------------------------------------

const GLYPH := [0, 1, 3, 4, 2, 5, 6] ## the symbol of crate k, which leaves as number k
const A := Vector3(47.4, 2, -3.4) ## where the letters of the two sidings are
const B := Vector3(46.2, 2, -5.8)


## The belts with the crates arriving in this order. s: next one of the queue, next one for the exit, siding A, siding B
func _belts(t: HowTool, arrive: Array, s: Array) -> Machines.Sidings:
	var m: Machines.Sidings = t.lv.parts.belts
	m.rounds[0].cfg = {"arrive": arrive, "glyph": GLYPH}
	m.state.s = s
	m.apply({}, true)
	for i in 7:
		t.hide("belts_%d" % i)
	for id: String in ["belts_r", "b1", "b1c"]:
		t.hide(id)
	calm(t)
	return m


func _show(t: HowTool, id: String) -> void: t.lv.parts[id].visible = true


## Coral's sign and what leaves the hall have the same order.
func s2_1(t: HowTool) -> void:
	var m := _belts(t, [0, 1, 2, 3, 4, 5, 6], [7, 7, -1, -1, -1, -1, -1])
	for k in range(3, 7):
		m._crates[k].visible = false
	_show(t, "b1c")
	t.move("b1c", 46.1, 0.6)
	t.put("coral", 47.75, 1.6, Vector3(50.6, 1, 3.4))
	await t.wait(0.3)
	t.pose("coral", "cast", 0.4)
	t.only_labels(["b1c"])
	t.look(Vector3(49.2, 4.4, 8.6), Vector3(49.2, 2.3, -0.4), 36)
	glance(t, "coral", 0.4)
	says(t, "coral", ["1g", "2g", "3g", "/", 0, 1, 3], Vector2(4, -92), 38)
	for k in 3:
		t.number(k + 1, Vector3(51.4 - k * 1.12, 2.95, -1))
	t.arrow([Vector3(52.0, 1.9, -1), Vector3(53.4, 1.9, -1)], t.GOLD, 0.0, 15)


## A button in Orange's colour: the first crate goes into siding A.
func s2_2(t: HowTool) -> void:
	_belts(t, [3, 0, 5, 1, 2, 4, 6], [0, 0, -1, -1, -1, -1, -1])
	_show(t, "belts_1")
	t.move("belts_1", 41.7, 2.1)
	_word(t, "belts_1", Vector3(0.1, 0.15, 0))
	t.put("orange", 40.5, 1.8, "belts_1")
	await t.wait(0.3)
	t.pose("orange", "hold", 0.6)
	t.only_labels(["belts_1", A, B])
	t.look(Vector3(43.0, 6.6, 7.0), Vector3(42.6, 1.35, -1.1), 37)
	glance(t, "orange", 0.7)
	t.arrow([Vector3(41.0, 1.8, -1), Vector3(42.1, 1.8, -1), Vector3(42.1, 1.8, -3.4), Vector3(45.6, 1.8, -3.4)], t.ORANGE, 0.0, 15)


## Coral's buttons empty the sidings.
func s2_3(t: HowTool) -> void:
	_belts(t, [3, 1, 0, 5, 2, 4, 6], [3, 0, 3, 1, 0, -1, -1])
	_show(t, "belts_3")
	t.move("belts_3", 44.9, 2.1)
	_word(t, "belts_3", Vector3(-0.45, 0.15, 0))
	t.put("coral", 46.3, 1.8, "belts_3")
	await t.wait(0.3)
	t.pose("coral", "hold", 0.6)
	t.only_labels(["belts_3", A, B])
	t.look(Vector3(44.6, 6.6, 7.0), Vector3(44.9, 1.35, -1.1), 37)
	glance(t, "coral", 0.7)
	t.arrow([Vector3(43.2, 1.8, -3.4), Vector3(42.1, 1.8, -3.4), Vector3(42.1, 1.8, -1), Vector3(48.4, 1.8, -1)], t.CORAL, 0.0, 15)


## Only the crate at the open end can leave.
func s2_4(t: HowTool) -> void:
	_belts(t, [3, 1, 0, 5, 2, 4, 6], [3, 0, 3, 1, 0, -1, -1])
	t.put("coral", 47.3, -3.2, Vector3(44, 1, -1.0))
	await t.wait(0.3)
	t.pose("coral", "cast", 0.4)
	t.only_labels()
	t.look(Vector3(43.9, 4.6, 3.6), Vector3(44.7, 1.8, -3.0), 38)
	glance(t, "coral", 0.4)
	t.tick(Vector3(43.5, 2.9, -3.4), 0.0, 60)
	t.cross(Vector3(45.7, 2.9, -3.4), 0.0, 60)
	t.arrow([Vector3(42.9, 1.9, -3.4), Vector3(42.1, 1.9, -3.4), Vector3(42.1, 1.9, -1.4)], t.GOLD, 0.0, 15)


## The word over a button, moved a bit so that it hides nobody.
func _word(t: HowTool, id: String, by: Vector3) -> void:
	for l: Label3D in t.lv.parts[id].find_children("*", "Label3D", true, false):
		l.position += by


# --- 3: linked dials -------------------------------------------------------------------------

## The hands stand at `now` and belong at `goal`: 0 up, 1 right, 2 down, 3 left.
func _dials(t: HowTool, now: Array, goal: Array) -> Machines.Dials:
	var m: Machines.Dials = t.lv.parts.dials
	m.rounds[0].cfg.goal = goal
	m.state.s = now
	m.apply({}, true)
	for id: String in ["b2", "b2o", "b2c", "dials_r"]:
		t.hide(id)
	calm(t)
	return m


## A bent arrow on the face of dial i, clockwise from one place to the next, in quarters.
func _turns(t: HowTool, i: int, from: float, to: float, col: Color, r := 0.66, wide := 11.0) -> void:
	var face: Node3D = (t.lv.parts.dials as Machines.Dials)._hands[i].get_parent()
	var way := []
	for k in 13:
		var a := PI * 0.5 * (1.0 - lerpf(from, to, k / 12.0))
		way.append(face.to_global(Vector3(cos(a) * r, sin(a) * r, 0.3)))
	t.arrow(way, col, 0.0, wide)


## The middle of dial i, 0 to 5.
func _dial(i: int) -> Vector3: return Vector3(73.5 + (i - 2.5) * 3.3, 2.45, -5.2)


## A button of Orange, a hand that turns, and the mark where it belongs.
func s3_1(t: HowTool) -> void:
	_dials(t, [3, 1, 2, 0, 1, 3], [0, 3, 1, 2, 3, 0])
	t.put("orange", 66.35, -3.4, "dials_0")
	await t.wait(0.3)
	t.pose("orange", "hold", 0.6)
	t.only_labels()
	t.look(Vector3(64.6, 3.3, 1.8), Vector3(65.6, 2.6, -4.6), 36)
	glance(t, "orange", 0.6)
	_turns(t, 0, 3.05, 3.74, t.ORANGE, 0.62)
	t.tick(_dial(0) + Vector3(0, 1.75, 0), 0.0, 58)


## One button, three dials.
func s3_2(t: HowTool) -> void:
	_dials(t, [0, 1, 2, 0, 1, 3], [3, 3, 1, 2, 3, 0])
	t.put("coral", 69.6, -3.3, "dials_1")
	await t.wait(0.3)
	t.pose("coral", "hold", 0.6)
	t.only_labels()
	t.look(Vector3(67.8, 3.6, 2.8), Vector3(68.5, 2.45, -4.6), 47)
	glance(t, "coral", 0.6)
	for q: Array in [[0, 0.0], [1, 1.0], [2, 2.0]]:
		_turns(t, q[0], q[1], q[1] + 0.9, t.CORAL if q[0] == 1 else t.GOLD, 0.8, 9.0)
		tag(t, "%d%s" % [q[0] + 1, "c" if q[0] == 1 else "o"], Vector3(65.25 + q[0] * 3.3, 1.36, -2.68))
	t.arrow([_dial(1) + Vector3(-0.5, 1.5, 0), _dial(0) + Vector3(0.5, 1.5, 0)], t.GOLD, 0.0, 12, 18)
	t.arrow([_dial(1) + Vector3(0.5, 1.5, 0), _dial(2) + Vector3(-0.5, 1.5, 0)], t.GOLD, 0.0, 12, 18)


## Orange knows what Coral's dial 2 also turns, and she knows it of his dial 1.
func s3_3(t: HowTool) -> void:
	_dials(t, [0, 1, 2, 0, 1, 3], [3, 3, 1, 2, 3, 0])
	for id: String in ["b2o", "b2c"]:
		_show(t, id)
	t.move("b2o", 70.7, 0.0)
	t.move("b2c", 76.3, 0.0)
	t.put("orange", 72.0, 1.2, Vector3(75.4, 1, 3.2))
	t.put("coral", 75.0, 1.2, Vector3(71.4, 1, 3.2))
	await t.wait(0.3)
	t.pose("orange", "cast", 0.4)
	t.pose("coral", "wave", 0.65)
	t.only_labels()
	t.look(Vector3(73.5, 2.9, 8.8), Vector3(73.5, 2.25, 0.6), 34)
	glance(t, "orange", 0.5)
	glance(t, "coral", 0.5)
	says(t, "orange", ["2c", "right", "1o", "3o"], Vector2(-14, -76), 40)
	says(t, "coral", ["1o", "right", "2c", "5o"], Vector2(14, -76), 40)


## Every hand is on its mark, all lamps are green.
func s3_4(t: HowTool) -> void:
	_dials(t, [0, 3, 1, 2, 3, 0], [0, 3, 1, 2, 3, 0])
	t.put("orange", 65.0, -1.2, Vector3(60, 1, 3))
	t.put("coral", 67.2, -1.4, Vector3(61, 1, 3))
	await t.wait(0.3)
	t.pose("orange", "hang", 0.2)
	t.pose("coral", "shoot", 0.44)
	t.only_labels()
	t.look(Vector3(60.8, 2.9, 2.0), Vector3(67.0, 2.35, -3.4), 40)
	t.tick(Vector3(67.0, 4.6, -5.0), 0.0, 74)


# --- 4: Switchclaw ---------------------------------------------------------------------------

const WAY := [2, 1, 0, 3] ## of the current through all four pictures: blue, yellow, red, and the golden switch


## All lamps of the board burn now.
func _lamps(t: HowTool) -> void:
	for l: Array in (t.lv.parts.boss as Switchclaw)._lamps:
		(l[0] as Node3D).visible = false
		(l[1] as Node3D).visible = true


## The way of the current: the lamps on the wall and the levers in the same order.
func s4_1(t: HowTool) -> void:
	await t.fight("show", {"chain": WAY})
	calm(t)
	t.put("orange", 102.9, 3.7, Vector3(104.6, 1, 3.9))
	t.put("coral", 97.5, 3.7, Vector3(99.0, 1, 3.9))
	await t.wait(0.6)
	t.pose("orange", "hold", 0.6)
	t.pose("coral", "run", 0.1)
	_lamps(t)
	t.only_labels()
	t.look(Vector3(99.7, 7.2, 23.0), Vector3(99.7, 4.05, -1.0), 22)
	glance(t, "orange", 0.8)
	glance(t, "coral", 0.8)
	for i in 3:
		t.number(i + 1, Vector3(Switchclaw.X[WAY[i]] - 0.12, 3.15, 3.2))


## Both hold: the current jumps on to the next lever.
func s4_2(t: HowTool) -> void:
	await t.fight("show", {"chain": WAY})
	calm(t)
	t.state("sc2", {"by": "orange", "side": -1.0})
	t.state("sc1", {"by": "coral", "side": -1.0})
	t.state("boss", {"mode": "live", "k": 2, "spark": t.lv.clock + 5.0})
	await t.wait(0.5)
	t.freeze()
	t.o.global_position.x -= 0.5 # beside the handle, or it hides the faces
	t.c.global_position.x -= 0.6
	t.only_labels()
	t.look(Vector3(102.1, 5.8, 11.2), Vector3(102.0, 2.5, 1.6), 36)
	t.hand("sc2", 0.4, 60, Vector2(54, 26))
	t.hand("sc1", 0.4, 60, Vector2(-54, 26))
	t.arrow([Vector3(103.0, 2.75, 3.0), Vector3(101.7, 3.1, 3.0), Vector3(101.9, 2.3, 3.0), Vector3(100.3, 2.45, 3.0)], t.GOLD, 0.0, 12)


## Nobody at the next lever yet: the spark runs to whoever still holds on, and that costs a heart.
func s4_3(t: HowTool) -> void:
	await t.fight("spark")
	calm(t)
	t.state("sc1", {"by": "coral", "side": 1.0})
	t.hide("sc0")
	t.o.visible = false
	await t.wait(1.0)
	t.freeze()
	t.c.global_position.z += 0.32 # the handle would hide her face
	t.only_labels()
	t.look(Vector3(92.9, 4.4, 1.8), Vector3(99.6, 1.95, 1.6), 41)
	glance(t, "coral", 1.15)
	t.icon("warning", Vector3(99.5, 2.7, 0.6), 0.0, 62, Vector2.ZERO, false)
	t.arrow([Vector3(99.5, 1.9, 1.5), Vector3(99.5, 1.9, 2.9)], t.GOLD, 0.0, 12)
	t.icon("heart_empty", "coral", 2.25, 58, Vector2.ZERO, false)


## He has fallen over. One keeps the last lever, the other flips the golden switch.
func s4_4(t: HowTool) -> void:
	await t.fight("out", {"chain": WAY, "k": 3})
	calm(t)
	t.state("sc0", {"by": "orange", "side": -1.0})
	t.put("coral", 100.8, -0.4, Vector3(99.3, 1, -0.7))
	await t.wait(1.4)
	t.pose("coral", "swing", 0.1)
	t.o.global_position.x -= 0.45
	t.hide("sc1")
	for n: Node in t.lv.parts.sc0.get_children(): # the sign of the lever would hide the crab
		if n is MeshInstance3D and (n as MeshInstance3D).get_aabb().position.x > 0.3:
			n.visible = false
	_lamps(t)
	t.only_labels()
	t.look(Vector3(91.0, 4.4, 12.6), Vector3(97.5, 2.95, 0.1), 29.5)
	glance(t, "coral", 0.8)
	t.hand("sc0", 0.4, 60, Vector2(62, 4))
	t.arrow([t.spot("coral", 1.95), Vector3(100.1, 3.6, -1.5)], t.CORAL, 0.0, 14, 10)


# --- For every world -------------------------------------------------------------------------

## The little lights in the air are pretty, but in a small picture they are spots on somebody's face.
static func calm(t: HowTool) -> void:
	for n: Node in t.lv.get_children():
		if n is CPUParticles3D:
			n.visible = false


## Turns the head of an explorer to the camera, so one sees the face while the hands are busy elsewhere. After t.look.
## most: so far at most, in radians
static func glance(t: HowTool, who: String, most := 0.8) -> void:
	var p: Player = t.lv.players[who]
	var d := t._cam.global_position - p.global_position
	p.avatar.head.yaw = clampf(angle_difference(p.avatar.rotation.y, atan2(d.x, d.z)), -most, most) / 0.85
	var s := p.avatar.skeleton
	s.set_bone_pose_rotation(0, s.get_bone_pose_rotation(0)) # or it would not look at the head again
	s.force_update_all_bone_transforms()


## A small round number: "1o" in orange, "2c" in coral, "3g" golden.
static func disc(t: HowTool, n: String, at: Vector2, r: float) -> void:
	t._paper.draw_circle(at, r, INK)
	t._paper.draw_circle(at, r - 3.0, {"o": t.ORANGE, "c": t.CORAL, "g": t.GOLD}[n[1]])
	var f := UI.title_font()
	var fs := int(r * 1.4)
	t._paper.draw_string(f, at + Vector2(-f.get_string_size(n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, fs * 0.36), n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)


## The same on something in the world, as if it were painted there.
static func tag(t: HowTool, n: String, at: Vector3, r := 17.0) -> void:
	t._marks.append(func(): disc(t, n, t.seen(at), r))


## What an explorer says, in pictures. items: numbers are the symbols of crates and locks, "2c", "1o" and "1g" are small
## round numbers, "/" begins a new line, everything else is the name of an icon. off: from above the head to the middle of
## the bubble
static func says(t: HowTool, who: String, items: Array, off: Vector2, cell := 46.0) -> void:
	t._marks.append(func():
		var head := t.seen(who, 1.72)
		bubble(t, head, head + off, items, t.ORANGE if who == "orange" else t.CORAL, cell))


## The bubble itself, in points of the picture. head: where its tip points, mid: its middle
static func bubble(t: HowTool, head: Vector2, mid: Vector2, items: Array, col: Color, cell: float) -> void:
	var p := t._paper
	var rows := [[]]
	for q: Variant in items:
		if q is String and q == "/":
			rows.append([])
		else:
			rows[-1].append(q)
	var size := Vector2(rows.map(func(q): return q.size()).max(), rows.size()) * cell + Vector2(12, 12)
	var r := Rect2(mid - size * 0.5, size)
	var foot := Vector2(clampf(head.x, r.position.x + 28.0, r.end.x - 28.0), r.end.y - 6.0)
	var tip := foot + (head - foot) * 0.85
	for k in 3: # a dark edge, the colour of the explorer, paper
		var more: float = [9.5, 5.0, 0.0][k]
		var c: Color = [INK, col, t.WHITE][k]
		var side := Vector2(8.0 + more, 0)
		p.draw_colored_polygon(PackedVector2Array([foot - side, foot + side, tip + (tip - foot).normalized() * more * 1.6]), c)
		var b := StyleBoxFlat.new()
		b.bg_color = c
		b.set_corner_radius_all(int(11.0 + more))
		p.draw_style_box(b, r.grow(more))
	for y in rows.size():
		for x in rows[y].size():
			_symbol(t, rows[y][x], mid + Vector2(x - (rows[y].size() - 1) * 0.5, y - (rows.size() - 1) * 0.5) * cell, cell)


static func _symbol(t: HowTool, what: Variant, at: Vector2, cell: float) -> void:
	if what is int:
		var b := StyleBoxFlat.new()
		b.bg_color = Color(0.16, 0.13, 0.20)
		b.set_corner_radius_all(6)
		t._paper.draw_style_box(b, Rect2(at - Vector2.ONE * cell * 0.44, Vector2.ONE * cell * 0.88))
		Glyphs.draw(t._paper, what, at, cell * 0.66)
	elif (what as String).length() == 2:
		disc(t, what, at, cell * 0.44)
	else:
		Icons.draw(t._paper, what, at, cell * 0.86)
