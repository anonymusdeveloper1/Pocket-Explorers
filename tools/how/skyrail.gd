extends RefCounted
## The strips of Skyrail: broken track, parcel run, twin carts, and Captain Puff with the bell. See tools/how.gd.


## The camera, and no sparks in the air: one that floats close by would cover half of the picture.
func _look(t: HowTool, eye: Vector3, at: Vector3, fov := 38.0) -> void:
	for n in t.lv.get_children():
		if n is CPUParticles3D and n.lifetime == 6.0:
			n.visible = false
	t.look(eye, at, fov)


## Takes away the plants and stones that stand closer than r metres to this place.
func _mow(t: HowTool, x: float, z: float, r: float) -> void:
	for n: MultiMeshInstance3D in t.lv.find_children("*", "MultiMeshInstance3D", true, false):
		if n.has_meta("optional") or n.has_meta("soft"):
			var all: Array = n.get_meta("places", [])
			for i in all.size():
				var o: Vector3 = all[i].origin
				if Vector2(o.x - x, o.z - z).length() < r:
					n.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), o))


# --- 1: broken track -------------------------------------------------------------------------

const DIRS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)] ## as in Puzzles.Tiles
const LAMPS := [Vector2i(1, 1), Vector2i(3, 1)] ## the tiles with a lamp in these pictures
const PAST := [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2)] ## a track that misses both
const RIGHT := [Vector2i(0, 2), Vector2i(1, 2), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 2), Vector2i(4, 2)]
const START := Vector3(6.8, 2.4, 0.6) ## where these two words float
const END := Vector3(21.2, 2.4, 0.6)


## A simple track of our own that goes through these tiles. off: this one is turned once too often
func _track(t: HowTool, path: Array, off := Vector2i(-1, -1)) -> void:
	var m: Machines.Track = t.lv.parts.track
	var kinds := []
	var turns := []
	for i in 20: # the tiles beside it lie any old way
		kinds.append([1, 0, 1, 1, 0][(i * 3 + i / 5) % 5])
		turns.append([0, 3, 1, 2][(i * 5 + i / 4) % 4])
	for i in path.size():
		var c: Vector2i = path[i]
		var a: Vector2i = path[i - 1] if i > 0 else c - DIRS[0]
		var b: Vector2i = path[i + 1] if i < path.size() - 1 else c + DIRS[0]
		var k := c.y * Puzzles.Tiles.W + c.x
		kinds[k] = 0 if c - a == b - c else 1
		for r in 4:
			var o := Puzzles.Tiles.open(kinds[k], r)
			if o.has(DIRS.find(a - c)) and o.has(DIRS.find(b - c)):
				turns[k] = r + (1 if c == off else 0)
				break
	m.logic().cfg = {"kinds": kinds, "first": turns, "path": path, "in": path[0].y, "out": path[-1].y, "stops": LAMPS}
	m.state = {"round": 0, "s": turns}
	m._load_round(true)
	m._show(turns, true)
	t.hide("b0")
	await t.wait(0.05)


func _tile(c: Vector2i) -> Vector3: return Vector3(8.0 + (c.x + 0.5) * 2.4, 1.1, -5.4 + (c.y + 0.5) * 2.4)


## Each has tiles in their own colour. The arrows go the way a tile turns.
func s1_1(t: HowTool) -> void:
	await _track(t, RIGHT, Vector2i(0, 2))
	var a := _tile(Vector2i(1, 3))
	var b := _tile(Vector2i(2, 3))
	t.put("orange", a.x, a.z - 0.2, a + Vector3(0.5, 0, 4))
	t.put("coral", b.x, b.z - 0.2, b + Vector3(-0.5, 0, 4))
	_mow(t, 12.8, 5.4, 3.2)
	await t.wait(0.3)
	t.pose("orange", "idle", 0.4)
	t.pose("coral", "idle", 0.4)
	t.only_labels()
	_look(t, Vector3(12.8, 5.2, 8.8), Vector3(12.8, 1.3, 2.4), 36)
	for q: Array in [[a, t.ORANGE], [b, t.CORAL]]:
		var way := []
		for i in 17:
			var u := deg_to_rad(-5.0 + 185.0 * i / 16.0)
			way.append(q[0] + Vector3(cos(u), 0, sin(u)) * 1.05)
		t.arrow(way, q[1], 0.0, 12)


## Gold as far as it is joined to START. Here a tile lies across.
func s1_2(t: HowTool) -> void:
	await _track(t, PAST, Vector2i(2, 2))
	var a := _tile(Vector2i(2, 2))
	t.put("orange", a.x + 0.3, a.z - 0.3, a + Vector3(-0.6, 0, 4))
	t.c.visible = false
	_mow(t, 11.4, 5.4, 4.0)
	await t.wait(0.3)
	t.pose("orange", "idle", 0.4)
	t.only_labels([START], 1.0)
	_look(t, Vector3(14.2, 4.8, 7.4), Vector3(11.3, 1.2, 0.4), 42)
	t.cross(a + Vector3(-1.2, 0.1, 0), 0.0, 60)


## The whole track with both explorers in front of it, seen from its end.
func _whole(t: HowTool, clips: Array) -> void:
	t.put("orange", 16.9, 5.5, Vector3(17.0, 1, 11))
	t.put("coral", 18.8, 5.0, Vector3(18.8, 1, 11))
	_mow(t, 17.6, 6.0, 4.4)
	_mow(t, 22.0, 2.0, 2.0)
	await t.wait(0.3)
	t.pose("orange", clips[0], clips[1])
	t.pose("coral", clips[2], clips[3])
	t.only_labels([START, END], 1.0)
	_look(t, Vector3(19.3, 6.0, 10.6), Vector3(15.5, 0.9, 0.6), 48)


func _lamp(c: Vector2i) -> Vector3: return _tile(c) + Vector3(0.95, 1.25, -0.95)


## It joins START and END, but that is not enough.
func s1_3(t: HowTool) -> void:
	await _track(t, PAST)
	await _whole(t, ["idle", 0.4, "idle", 0.4])
	for c: Vector2i in LAMPS:
		t.cross(_lamp(c), 0.0, 52, Vector2(0, -42))


func s1_4(t: HowTool) -> void:
	await _track(t, RIGHT)
	await _whole(t, ["cheer", 0.3, "cheer", 0.45])
	for c: Vector2i in LAMPS:
		t.tick(_lamp(c), 0.0, 52, Vector2(0, -42))


# --- 2: parcel run ---------------------------------------------------------------------------

const ORDER := [1, 3, 2] ## cross, diamond, trio: the first three stops, in all four pictures


## The railway with stops of our own: those of ORDER are the ones in front. All switches point to the first of them, and
## of the signs and buttons only `with` stays.
func _railway(t: HowTool, with: Array) -> Machines.Railway:
	var sw := Puzzles.Switches.new()
	sw.cfg = {"sets": [[0, 1], [0, 2], [0, 1, 2]], "platforms": [1, 7, 5, 6, 3], "first": [1, 1, 1]}
	var m := Machines.Railway.new()
	m.begin([Machines.Railway.Rules.from(sw, ORDER + [0, 4])])
	t.lv.parts.rail.free()
	t.lv.add_part(m, "rail", Vector3(33, 1, 0))
	m.apply({}, true)
	for i in 4:
		(t.lv.parts["rail_%d" % i] as Knob).machine = m
	for id: String in ["b1", "b1o", "b1c", "b1s", "rail_0", "rail_1", "rail_2", "rail_3"]:
		if not id in with:
			t.hide(id)
	return m


## A clue as a picture over its sign: this symbol comes before that one.
func _clue(t: HowTool, id: String, first: int, then: int) -> void:
	t._marks.append(func():
		var p := t.seen(id, 2.6)
		var paper := StyleBoxFlat.new()
		paper.bg_color = t.WHITE
		paper.border_color = Color(0.29, 0.12, 0.08)
		paper.set_border_width_all(4)
		paper.set_corner_radius_all(12)
		paper.anti_aliasing_size = 0.4
		t._paper.draw_style_box(paper, Rect2(p - Vector2(60, 25), Vector2(120, 50)))
		Glyphs.draw(t._paper, first, p - Vector2(36, 0), 30)
		Glyphs.draw(t._paper, then, p + Vector2(36, 0), 30)
		t._arrow(PackedVector2Array([p - Vector2(13, 0), p + Vector2(10, 0)]), t.GOLD, 6.0))


## Only both clues together give the order.
func s2_1(t: HowTool) -> void:
	_railway(t, ["b1o", "b1c"])
	t.move("b1o", 43.0, 6.6)
	t.move("b1c", 46.8, 6.6)
	t.put("orange", 44.1, 7.7, Vector3(46.8, 1, 8.4))
	t.put("coral", 45.7, 7.7, Vector3(43.0, 1, 8.4))
	_mow(t, 44.9, 8.4, 4.0)
	await t.wait(0.3)
	t.pose("orange", "wave", 0.5)
	t.pose("coral", "idle", 0.4)
	t.only_labels()
	_look(t, Vector3(44.9, 3.4, 14.4), Vector3(44.9, 1.9, 7.0), 36)
	_clue(t, "b1o", ORDER[0], ORDER[1])
	_clue(t, "b1c", ORDER[1], ORDER[2])
	t.icon("talk", Vector3(44.9, 3.1, 7.7), 0.0, 66)


## Seen from the start of the rails: with one press all of them swing over.
func s2_2(t: HowTool) -> void:
	var m := _railway(t, ["rail_2"])
	t.move("rail_2", 34.6, 2.6)
	t.put("coral", 35.5, 2.7, Vector3(34.0, 1, 2.4))
	t.o.visible = false
	_mow(t, 36.0, 0.0, 6.0)
	for p in m._points: # bigger, or a small picture would not show them
		p.scale = Vector3.ONE * 1.6
	await t.wait(0.3)
	t.pose("coral", "hold", 0.2)
	t.only_labels()
	_look(t, Vector3(30.4, 5.6, 1.0), Vector3(38.0, 0.7, 0.4), 44)
	for q: Array in [[0, 0, 2.5], [1, 0, 3.2], [1, 1, 3.2]]: # from the branch that was open to the one that is now
		var at := m.to_global(m.fork(q[0], q[1])) + Vector3(0, 0.4, 0)
		var a := m.to_global(m.fork(q[0] + 1, q[1] * 2)) - at
		var b := m.to_global(m.fork(q[0] + 1, q[1] * 2 + 1)) - at
		var way := []
		for i in 9:
			var u := lerpf(atan2(a.z, a.x), atan2(b.z, b.x), i / 8.0)
			way.append(at + Vector3(cos(u), 0, sin(u)) * q[2])
		t.arrow(way, t.GOLD, 0.0, 11)


func s2_3(t: HowTool) -> void:
	var m := _railway(t, ["rail_3"])
	m._cart.position = m.fork(2, 3).lerp(m.leaf_at(7), 0.36)
	t.move("rail_3", 47.4, 8.3)
	t.put("orange", 46.7, 7.8, Vector3(47.4, 1, 8.3))
	t.c.visible = false
	_mow(t, 49.0, 8.4, 4.5)
	await t.wait(0.3)
	t.pose("orange", "hold", 0.2)
	t.only_labels()
	_look(t, Vector3(49.0, 4.7, 14.2), Vector3(49.7, 1.6, 6.0), 40)
	t.arrow([Vector3(49.3, 1.5, 6.9), Vector3(51.8, 1.5, 7.2)], t.GOLD)


func s2_4(t: HowTool) -> void:
	var m := _railway(t, [])
	t.put("orange", 48.4, 7.8, Vector3(47.6, 1, 14))
	t.put("coral", 49.9, 8.1, Vector3(46.6, 1, 14))
	_mow(t, 50.0, 8.4, 4.5)
	await t.wait(0.3)
	t.pose("orange", "cheer", 0.3)
	t.pose("coral", "cheer", 0.3)
	t.only_labels()
	_look(t, Vector3(45.8, 5.0, 13.2), Vector3(50.9, 1.5, 5.0), 40)
	for q: Array in m._signs:
		var n := ORDER.find(q[0])
		if n >= 0:
			t.number(n + 1, q[1].global_position, 1.25, t.GOLD, Vector2([8, 0, -16][n], 0))


# --- 3: twin carts ---------------------------------------------------------------------------

## The two fields side by side, with blocks and green tiles of our own. s: where both carts stand. Coral's field comes closer.
func _fields(t: HowTool, blocks: Array, green: Array, s: Array) -> void:
	var l := Puzzles.Carts.new()
	l.cfg = {"blocks": blocks, "from": [Vector2i(0, 4), Vector2i(4, 4)], "to": green}
	var m := Machines.TwinCarts.new()
	m.begin([l])
	m.state.s = s
	t.lv.parts.carts.free()
	for i in 4:
		t.lv.parts.erase("carts_%d" % i)
	t.lv.add_part(m, "carts", Vector3(63, 1, -5))
	m.apply({}, true)
	for i in [2, 3]: # her tiles and her cart
		(m.get_child(i) as Node3D).position.x -= 2.1
	for n in t.lv.get_children(): # a cloud below looks like a floor between the fields
		if n is MeshInstance3D and n.position.y < -6.0:
			n.visible = false
	t.hide("b2")
	await t.wait(0.1)


func _cart(t: HowTool, k: int, off := Vector3.ZERO) -> Vector3: return (t.lv.parts.carts as Machines.TwinCarts)._carts[k].global_position + off


## Both stand on their carts, look that way and do this.
func _ride(t: HowTool, o: Vector3, o_clip: String, o_at: float, c: Vector3, c_clip: String, c_at: float) -> void:
	t.put_at("orange", _cart(t, 0, Vector3(0, 0.05, 0)), _cart(t, 0, o))
	t.put_at("coral", _cart(t, 1, Vector3(0, 0.05, 0)), _cart(t, 1, c))
	await t.wait(0.1)
	t.pose("orange", o_clip, o_at)
	t.pose("coral", c_clip, c_at)
	t.only_labels()


const AHEAD := [Vector3(0.6, 0, 4), Vector3(-0.4, 0, 4)] ## out of the picture
const FAR := [Vector2i(3, 0), Vector2i(1, 0)] ## green tiles that do not matter yet


## North and south: Coral's buttons, and both go the same way.
func s3_1(t: HowTool) -> void:
	await _fields(t, [[Vector2i(2, 1)], [Vector2i(2, 1)]], FAR, [4, 2, 0, 2])
	await _ride(t, AHEAD[0], "idle", 0.4, AHEAD[1], "hold", 0.2)
	_look(t, Vector3(75.4, 6.4, 9.4), Vector3(75.4, 0.9, 2.2), 36)
	for k in 2:
		t.arrow([_cart(t, k, Vector3(0, 0, 1.6)), _cart(t, k, Vector3(0, 0, 3.6))], t.CORAL)


## East and west: Orange's buttons, and Coral's cart goes the other way.
func s3_2(t: HowTool) -> void:
	await _fields(t, [[Vector2i(2, 1)], [Vector2i(2, 1)]], FAR, [4, 3, 0, 3])
	await _ride(t, Vector3(-4, 0, 1.4), "hold", 0.2, AHEAD[1], "idle", 0.4)
	_look(t, Vector3(75.4, 6.2, 11.6), Vector3(75.4, 1.1, 2.6), 42)
	for k in 2:
		var side := k * 2 - 1
		t.arrow([_cart(t, k, Vector3(side * 1.45, 0.3, 0.4)), _cart(t, k, Vector3(side * 3.1, 0.3, 0.4))], t.ORANGE)


## The same button, but Orange can't go on.
func s3_3(t: HowTool) -> void:
	await _fields(t, [[Vector2i(3, 3)], []], FAR, [4, 3, 0, 3])
	await _ride(t, Vector3(-4, 0, 1.4), "hold", 0.2, AHEAD[1], "idle", 0.4)
	_look(t, Vector3(73.8, 5.6, 11.6), Vector3(75.4, 1.0, 2.6), 43)
	t.cross(_cart(t, 0, Vector3(-1.5, 1.0, 0.6)), 0.0, 62)
	t.arrow([_cart(t, 1, Vector3(1.4, 0.3, 0.4)), _cart(t, 1, Vector3(3.2, 0.3, 0.4))], t.ORANGE)


## One more step, and both are there.
func s3_4(t: HowTool) -> void:
	await _fields(t, [[], []], [Vector2i(4, 3), Vector2i(0, 3)], [4, 2, 0, 2])
	await _ride(t, AHEAD[0], "cheer", 0.3, AHEAD[1], "cheer", 0.45)
	_look(t, Vector3(75.4, 6.4, 9.4), Vector3(75.4, 0.9, 2.2), 36)
	for k in 2:
		t.tick(_cart(t, k, Vector3(0, -0.4, 2.4)), 0.0, 60)
	t.icon("same_time", Vector3(75.4, 2.0, 0.6), 0.0, 64)


# --- 4: Captain Puff -------------------------------------------------------------------------

## A moment of the fight, without a red ring, the handles of the last gate and the lantern in front of them.
func _fight(t: HowTool, scene: String, without: Array = []) -> CaptainPuff:
	await t.fight(scene)
	t.state("boss", {"ring": []})
	for id: String in ["h1", "h2"] + without:
		t.hide(id)
	for n in t.lv.get_children():
		if n is Node3D and n.position.distance_to(Vector3(116.8, 1, 5.2)) < 0.3:
			n.visible = false
	return t.lv.parts.boss


## A parcel comes down in the red ring. From there it goes into the cart.
func s4_1(t: HowTool) -> void:
	var b := await _fight(t, "throw", ["pf_send"])
	t.state("boss", {"ring": [107.8, 2.4, t.lv.clock, t.lv.clock + 1.4, true, "orange"]})
	await t.wait(1.28)
	t.put("orange", 106.6, 4.6, Vector3(105.4, 1, 7))
	t.put("coral", 113.1, 4.4, Vector3(110.6, 1, 6))
	t.pose("orange", "jump", 0.25)
	t.pose("coral", "idle", 0.4)
	b._circle.fill(0.92)
	t.only_labels()
	_look(t, Vector3(109.4, 6.2, 12.4), Vector3(109.0, 2.9, -1.0), 44)
	t.icon("warning", Vector3(107.2, 1.0, 2.4), 0.0, 56, Vector2.ZERO, false)
	t.arrow([Vector3(108.6, 1.6, 2.4), Vector3(111.2, 2.0, 3.4)], t.GOLD, 0.0, 13, 26)


## Coral holds the wheel, the rails point at him, Orange presses the button. He is big now.
func s4_2(t: HowTool) -> void:
	var b := await _fight(t, "flies")
	await t.wait(1.0)
	t.state("pf_rail", {"run": 2, "from": t.lv.clock, "track": 2, "far": MailRail.FULL})
	t.state("pf_parcel", {"at": "shot", "on": "", "track": 2, "t0": t.lv.clock - 0.24})
	t.move("pf_send", 108.4, 4.4)
	t.put("orange", 107.6, 4.0, Vector3(108.4, 1, 4.6))
	t.put("coral", 115.2, 2.8, Vector3(114.2, 1, 3.4))
	await t.wait(0.06)
	t.pose("orange", "hold", 0.2)
	t.pose("coral", "hold", 0.2)
	t.only_labels()
	_look(t, Vector3(111.4, 4.2, 11.2), Vector3(111.4, 3.2, 0.0), 46)
	var from := MailRail.STOP + Vector3(0, 0.4, -0.5)
	var knot := MailRail.KNOT + Vector3(0, 0.4, -0.4)
	var way := [] # along the rails and up the ramp
	for i in 11:
		way.append(from.lerp(knot, i / 10.0).lerp(knot.lerp(Vector3(114.2, 2.3, -1.8), i / 10.0), i / 10.0))
	t.arrow(way, t.GOLD, 0.0, 12)
	t.tick(b.rig.gold_at(), 0.0, 50, Vector2(48, -6))
	t.icon("push", "pf_send", 1.0, 56, Vector2(10, -62))
	t.hand("pf_wheel", 0.9, 54, Vector2(-62, 14))


## From round two on he breathes. The parcel has to leave while he is big, for on its way he gets small again.
func s4_3(t: HowTool) -> void:
	await _fight(t, "big")
	await t.wait(1.0)
	t.state("boss", {"lamp": 0})
	t.move("pf_send", 108.4, 4.4)
	t.put("orange", 107.6, 4.0, Vector3(108.4, 1, 4.6))
	t.put("coral", 115.2, 2.8, Vector3(114.2, 1, 3.4))
	await t.wait(0.1)
	t.pose("orange", "hold", 0.2)
	t.pose("coral", "wave", 0.7)
	t.only_labels()
	_look(t, Vector3(111.4, 4.2, 11.2), Vector3(111.4, 3.2, 0.0), 46)
	t.icon("push", "pf_send", 1.0, 62, Vector2(10, -66))
	t.arrow([Vector3(111.5, 2.2, 2.4), Vector3(111.5, 2.6, -1.4)], t.GOLD)


## His lamp and the yellow marks say to which side he goes, and Coral turns the rails there.
func s4_4(t: HowTool) -> void:
	var b := await _fight(t, "slip")
	await t.wait(0.5)
	t.put("coral", 115.2, 2.7, Vector3(114.2, 1, 3.4))
	await t.wait(0.1)
	t.pose("coral", "hold", 0.2)
	b._signs[0].visible = true # they blink
	b._glow[0].visible = true
	t.only_labels()
	_look(t, Vector3(113.0, 4.0, 10.8), Vector3(111.6, 3.3, 0.0), 46)
	var way := []
	for i in 9:
		var u := deg_to_rad(-10.0 - 150.0 * i / 8.0)
		way.append(t.spot("pf_wheel", 2.0) + Vector3(cos(u), 0, sin(u)) * 1.5)
	t.arrow(way, t.CORAL, 0.0, 12)
