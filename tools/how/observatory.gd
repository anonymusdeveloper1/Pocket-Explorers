extends RefCounted
## The strips of Star Observatory, see tools/how.gd.

const INK := Color(0.29, 0.12, 0.08)
const NIGHT := Color(0.13, 0.13, 0.24) ## of a dark tile
const SHINE := [Color(1.0, 0.94, 0.12), Color(0.95, 0.60, 1.0), Color(0.12, 0.98, 0.96), Color(1.0, 0.58, 0.54)] ## the signs on it


# --- 1: constellations -----------------------------------------------------------------------

## A star map of our own and a bit smaller, so no real one is given away. spots: places on a field of 5 by 3; stars 0, 2, 4 are
## orange, 1, 3, 5 coral. now: the star where the line is, drawn: links that glow already
func _map(t: HowTool, spots: Array, links: Array, now: int, drawn: Array, size := 0.8) -> void:
	var m: Machines2.StarMap = t.lv.parts.stars
	var l := Puzzles2.OneLine.new()
	l.cfg = {"spots": spots, "edges": links}
	m.rounds = [l]
	var bits := 0
	for i: int in drawn:
		bits |= 1 << i
	m.state = {"round": 0, "s": [now, bits]}
	m.scale = Vector3(size, 1, size)
	m.apply({}, true)
	for id: String in ["b0", "stars_r"]:
		t.hide(id)


## Where star n is.
func _star(t: HowTool, n: int, up := 0.0) -> Vector3:
	var m: Machines2.StarMap = t.lv.parts.stars
	return m.to_global(m.at(n)) + Vector3(0, up, 0)


func _on(t: HowTool, who: String, n: int, to: Variant = null) -> void:
	t.put_at(who, _star(t, n, 0.18), to)


const SQUARE := [11, 12, 7, 6]
const LINKS := [[0, 1], [1, 2], [2, 3], [3, 0], [0, 2]] ## round it, and one across


## From Orange's star to Coral's: a line.
func s1_1(t: HowTool) -> void:
	_map(t, SQUARE, LINKS, 1, [0])
	_on(t, "orange", 0, Vector3(14.0, 1, 7.0))
	_on(t, "coral", 1, Vector3(13.0, 1, 7.0))
	await t.wait(0.4)
	t.pose("orange", "wave", 0.7)
	t.pose("coral", "swing", 0.3)
	t.only_labels()
	var a := _star(t, 0)
	var b := _star(t, 1)
	var mid := (a + b) * 0.5
	t.look(mid + Vector3(0.2, 3.2, 5.7), mid + Vector3(0.2, 0.9, 0), 37)
	t.arrow([a + Vector3(0.55, 1.35, 0.3), b + Vector3(-0.7, 1.25, 0.3)], t.CORAL, 0.0, 15, 24)
	t.icon("push", b, 0.0, 64, Vector2(92, -46))


## All links, one after the other.
func s1_2(t: HowTool) -> void:
	_map(t, SQUARE, LINKS, 2, [0, 1, 2, 3, 4])
	var mid := (_star(t, 0) + _star(t, 2)) * 0.5
	_on(t, "orange", 2, mid + Vector3(0, 0, 8))
	_on(t, "coral", 3, mid + Vector3(0, 0, 8))
	await t.wait(0.4)
	t.pose("orange", "fall", 0.1)
	t.pose("coral", "fall", 0.1)
	t.only_labels()
	t.look(mid + Vector3(0, 6.0, 5.4), mid + Vector3(0, 0.45, -0.1), 38)
	for i in 5:
		t.number(i + 1, (_star(t, LINKS[i][0]) + _star(t, LINKS[i][1])) * 0.5)


## Back along a link that glows already: no.
func s1_3(t: HowTool) -> void:
	_map(t, SQUARE, LINKS, 1, [0])
	var a := _star(t, 0)
	var b := _star(t, 1)
	_on(t, "coral", 1, a + Vector3(-1.0, 0, 2.6))
	t.put("orange", a.x - 1.3, a.z - 1.7, a + Vector3(-0.6, 0, 6))
	await t.wait(0.4)
	t.pose("coral", "walk", 0.1)
	t.pose("orange", "pulled", 0.2)
	t.only_labels()
	t.look(a + Vector3(-1.5, 3.7, 5.4), a.lerp(b, 0.34) + Vector3(0, 0.75, 0), 36)
	t.arrow([b + Vector3(-0.75, 1.15, 0.3), a + Vector3(0.1, 0.3, 0)], t.CORAL, 0.0, 15, 34)
	t.cross(a.lerp(b, 0.5), 1.75, 74)


## Three links at this star: a good beginning. Two at that one: a bad one.
func s1_4(t: HowTool) -> void:
	_map(t, [5, 8, 10, 11, 6, 13, 12], [[0, 2], [0, 3], [0, 4], [1, 5], [1, 6]], -1, [], 0.52)
	var a := _star(t, 0)
	var b := _star(t, 1)
	_on(t, "orange", 0, a + Vector3(0.8, 0, 6))
	_on(t, "coral", 1, b + Vector3(-0.8, 0, 6))
	await t.wait(0.4)
	t.pose("orange", "fall", 0.1)
	t.pose("coral", "idle", 0.1)
	t.only_labels()
	var mid := (a + b) * 0.5
	t.look(mid + Vector3(0, 4.9, 7.0), mid + Vector3(0, 0.65, 0.5), 38)
	for q: Array in [[1, 2], [2, 3], [3, 4], [1, 6], [2, 5]]:
		t.number(q[0], _star(t, q[1]))
	t.icon("play", a, 1.3, 58, Vector2(68, -2))
	t.tick(a, 1.3, 42, Vector2(96, 24))
	t.icon("play", b, 1.3, 58, Vector2(-76, -2))
	t.cross(b, 1.3, 42, Vector2(-48, 24))


# --- 2: planet discs --------------------------------------------------------------------------

## The stands closer together and further in front. s: on which stand each disc lies, the smallest first
func _discs(t: HowTool, s: Array) -> Machines2.DiscStumps:
	var d: Machines2.DiscStumps = t.lv.parts.discs
	d.scale = Vector3.ONE * 0.7
	d.position = Vector3(44, 1, 0.4)
	d.state = {"round": s.size() - 3, "s": s}
	d.apply({}, true)
	for id: String in ["b1", "discs_r", "discs_0", "discs_1", "discs_2", "discs_3", "discs_4", "discs_5"]:
		t.hide(id)
	return d


## Over stand p, as high as disc number h would be.
func _over(d: Machines2.DiscStumps, p: int, h: float) -> Vector3:
	return d.to_global(d.spot(p, 0) + Vector3(0, h * 0.36, 0))


## An explorer presses a button that stands on this side of him; what is written over it moves away from his face.
func _press(t: HowTool, who: String, id: String, x: float, z: float, side: float) -> void:
	t.move(id, x, z)
	t.lv.parts[id].visible = true
	for l: Label3D in t.lv.parts[id].find_children("*", "Label3D", true, false):
		l.position.x += side * 0.18
	t.put(who, x - side * 1.12, z - 0.15, Vector3(x + side * 0.6, 1, z + 1.9))


## Orange's button: the top disc of A flies to B.
func s2_1(t: HowTool) -> void:
	var d := _discs(t, [2, 0, 0, 0])
	_press(t, "orange", "discs_0", 42.6, 2.9, 1.0)
	await t.wait(0.4)
	t.pose("orange", "swing", 0.3)
	d._discs[1].position = d.spot(0, 0) + Vector3(2.7, 3.2, 0)
	t.only_labels(["discs", "discs_0"])
	t.look(Vector3(42.1, 4.4, 8.6), Vector3(42.1, 1.8, 0.0), 40)
	t.arrow([_over(d, 0, 3), _over(d, 1, 1)], t.ORANGE, 0.0, 14, 40)
	t.icon("push", "discs_0", 0.4, 60, Vector2(66, 0))


## The large one does not hold on the small one.
func s2_2(t: HowTool) -> void:
	var d := _discs(t, [1, 1, 1])
	t.put("coral", 42.15, 0.3, Vector3(43.0, 1, 6))
	await t.wait(0.4)
	t.pose("coral", "pulled", 0.2)
	d._discs[0].position = d.spot(1, 0) + Vector3(0, 0.05, 0.3)
	d._discs[2].position = d.spot(1, 1) + Vector3(0.1, 0.24, 0)
	d._discs[2].rotation.z = -0.2
	d._discs[1].visible = false
	t.only_labels()
	t.look(Vector3(43.5, 2.7, 4.4), Vector3(43.5, 1.7, -1.6), 36)
	t.cross(_over(d, 1, 3), 0.0, 90, Vector2(104, -16))


## Everybody has other buttons.
func s2_3(t: HowTool) -> void:
	var d := _discs(t, [1, 0, 0])
	_press(t, "orange", "discs_0", 42.4, 3.7, 1.0)
	_press(t, "coral", "discs_1", 45.6, 3.7, -1.0)
	await t.wait(0.4)
	t.pose("orange", "swing", 0.3)
	t.pose("coral", "swing", 0.3)
	t.only_labels(["discs", "discs_0", "discs_1"])
	t.look(Vector3(44.0, 5.0, 9.8), Vector3(44.0, 1.75, 0.2), 42)
	t.arrow([_over(d, 0, 2.6), _over(d, 1, 2.6)], t.ORANGE, 0.0, 14, 14)
	t.arrow([_over(d, 1, 2.6), _over(d, 2, 2.6)], t.CORAL, 0.0, 14, 14)


## All of them on C.
func s2_4(t: HowTool) -> void:
	var d := _discs(t, [2, 2, 2])
	t.put("orange", 46.2, 0.4, Vector3(46.9, 1, 6))
	t.put("coral", 49.6, 0.4, Vector3(48.9, 1, 6))
	await t.wait(0.4)
	t.pose("orange", "fall", 0.1)
	t.pose("coral", "fall", 0.1)
	t.only_labels(["discs"])
	t.look(Vector3(47.9, 2.9, 4.9), Vector3(47.9, 1.85, -2.0), 38)
	t.tick(_over(d, 2, 0), 0.0, 66, Vector2(0, 50))


# --- 3: star grid -----------------------------------------------------------------------------

## A grid of our own, smaller and with its tiles closer together. shown: tiles that carry a sign, fixed: those with a frame, and
## the explorer who can see their sign
const GRID := [0, 1, 2, 3, 2, 3, 0, 1, 1, 0, 3, 2, 3, 2, 1, 0]


func _grid(t: HowTool, shown: Array, fixed := {}, size := 0.75) -> Machines2.StarGrid:
	var g: Machines2.StarGrid = t.lv.parts.grid
	var l := Puzzles2.Grid.new()
	var given := range(16).map(func(i): return GRID[i] if i in shown else -1)
	l.cfg = {"n": 4, "answer": GRID, "given": given, "owner": fixed, "left": 0}
	g.rounds = [l]
	g.cell = 1.55
	g.scale = Vector3.ONE * size
	g.state = {"round": 0, "s": given}
	g.apply({}, true)
	for id: String in ["b2", "b2o", "b2c", "b3", "boss"]:
		t.hide(id)
	return g


func _tile(g: Machines2.StarGrid, i: int, up := 0.12) -> Vector3: return g.to_global(g.at(i)) + Vector3(0, up, 0)


## A frame round the tiles from a to b.
func _frame(t: HowTool, g: Machines2.StarGrid, a: int, b: int, col := HowTool.GOLD) -> void:
	var r := g.cell * g.scale.x * 0.5
	var p := _tile(g, a, 0.2) + Vector3(-r, 0, -r)
	var q := _tile(g, b, 0.2) + Vector3(r, 0, r)
	var way := [p, Vector3(q.x, p.y, p.z), q, Vector3(p.x, p.y, q.z), p]
	t._marks.append(func():
		var s := PackedVector2Array(way.map(func(v: Vector3): return t.seen(v)))
		for k: Array in [[INK, 15.0], [col, 8.0]]:
			t._paper.draw_polyline(s, k[0], k[1], true)
			for v in s:
				t._paper.draw_circle(v, k[1] * 0.5, k[0]))


## Signs on small dark tiles, one after the other with arrows in between.
func _signs(t: HowTool, all: Array, at: Variant, up: float, off := Vector2.ZERO) -> void:
	t._marks.append(func():
		var p := t.seen(at, up) + off - Vector2(84.0 * (all.size() - 1) * 0.5, 0)
		for i in all.size():
			_plate(t, p + Vector2(84.0 * i, 0), all[i], 50.0)
			if i > 0:
				t._arrow(PackedVector2Array([p + Vector2(84.0 * i - 54, 0), p + Vector2(84.0 * i - 28, 0)]), t.GOLD, 9.0))


func _plate(t: HowTool, c: Vector2, sign_: int, size: float) -> void:
	var r := Rect2(c - Vector2.ONE * size * 0.5, Vector2.ONE * size)
	t._paper.draw_rect(r.grow(4), INK)
	t._paper.draw_rect(r, NIGHT)
	var u := size * 0.16
	for i in 25: # as they shine on the tiles
		if Glyphs.BITS[sign_][i] == "1":
			t._paper.draw_rect(Rect2(c + Vector2(i % 5 - 2.5, i / 5 - 2.5) * u, Vector2.ONE * (u + 0.6)), SHINE[sign_])


## An explorer says a sign, or asks for one with -1. off: from the head to the middle of the bubble
func _says(t: HowTool, who: String, sign_: int, off: Vector2) -> void:
	t._marks.append(func():
		var head := t.seen(who, 1.45)
		var c := head + off
		var r := Rect2(c - Vector2(46, 38), Vector2(92, 76))
		var side := Vector2(16, 0)
		var foot := Vector2(clampf(head.x, r.position.x + 26, r.end.x - 26), r.end.y - 6)
		for k: Array in [[INK, 5.0], [t.WHITE, 0.0]]:
			var box := StyleBoxFlat.new()
			box.bg_color = k[0]
			box.set_corner_radius_all(18)
			t._paper.draw_colored_polygon(PackedVector2Array([foot - side - Vector2(k[1], 0), foot + side + Vector2(k[1], 0), head.lerp(foot, 0.42 - k[1] * 0.02)]), k[0])
			t._paper.draw_style_box(box, r.grow(k[1]))
		if sign_ < 0:
			Icons.draw(t._paper, "question", c, 62.0)
		else:
			_plate(t, c, sign_, 48.0))


## Step on your tile: the next sign.
func s3_1(t: HowTool) -> void:
	var g := _grid(t, [8, 9, 11, 13, 14])
	t.put_at("orange", _tile(g, 13) + Vector3(0, 0, -0.45), _tile(g, 13) + Vector3(0.4, 0, 8))
	await t.wait(0.3)
	t.pose("orange", "swing", 0.3)
	t.only_labels()
	t.look(_tile(g, 13) + Vector3(0.5, 3.5, 4.2), _tile(g, 13) + Vector3(0.3, 0.95, -0.3), 36)
	_frame(t, g, 13, 13, t.ORANGE)
	_signs(t, [0, 1, 2], "orange", 2.2)
	t.icon("push", "orange", 0.8, 58, Vector2(84, 0))


## In a row and in a column every sign once.
func s3_2(t: HowTool) -> void:
	var g := _grid(t, range(16), {}, 0.66)
	t.put("orange", 69.35, 0.5, Vector3(70, 1, 9))
	t.put("coral", 74.65, 0.5, Vector3(74, 1, 9))
	await t.wait(0.3)
	t.pose("orange", "fall", 0.1)
	t.pose("coral", "fall", 0.1)
	t.only_labels()
	t.look(Vector3(72, 6.4, 5.4), Vector3(72, 1.15, -0.4), 39)
	_frame(t, g, 1, 13)
	_frame(t, g, 12, 15)
	t.tick(_tile(g, 14), 0.0, 60, Vector2(20, 56))


## The same for the gold squares.
func s3_3(t: HowTool) -> void:
	var g := _grid(t, [8, 9, 12, 13])
	t.put("coral", 73.3, 0.5, Vector3(72.6, 1, 9))
	await t.wait(0.3)
	t.pose("coral", "fall", 0.1)
	t.only_labels()
	t.look(Vector3(71.7, 4.2, 4.7), Vector3(71.7, 1.2, 0.0), 38)
	_frame(t, g, 8, 13)
	t.tick(_tile(g, 8), 0.0, 66, Vector2(-70, 0))


## Orange sees a question mark where Coral sees a sign, so she tells him.
func s3_4(t: HowTool) -> void:
	var g := _grid(t, [8, 10, 13, 15], {8: "orange", 10: "orange", 13: "coral", 15: "coral"})
	t.put("orange", 70.0, 1.6, Vector3(71.6, 1, 3.4))
	t.put("coral", 73.7, 1.6, Vector3(72.0, 1, 3.4))
	await t.wait(0.3)
	t.pose("orange", "idle", 0.1)
	t.pose("coral", "wave", 0.7)
	t.only_labels(["grid"])
	t.look(Vector3(71.85, 3.9, 6.4), Vector3(71.85, 1.75, 0.2), 38)
	_says(t, "orange", -1, Vector2(50, -80))
	_says(t, "coral", 2, Vector2(-50, -80))


# --- 4: Ursa -----------------------------------------------------------------------------------

const PIC := ["GH", "GH"] ## a box round her, and one link on both sides in front


## The stars that shine golden are good beginnings.
func s4_1(t: HowTool) -> void:
	await t.fight("live", {"pic": PIC, "lines": [[], []], "hp": 2}) # from round two on no star is golden
	t.put("orange", 66.9, 5.5, Vector3(68.7, 1, 6.6))
	t.put("coral", 62.0, 5.4)
	await t.wait(0.8)
	t.pose("orange", "jump", 0.25)
	t.only_labels()
	t.look(Vector3(68.8, 4.8, 10.8), Vector3(69.1, 1.9, 1.4), 40)
	t.arrow([Vector3(67.3, 2.4, 5.3), Vector3(68.5, 1.4, 4.2)], t.ORANGE, 0.0, 13, 20)
	t.tick(Vector3(68.5, 1.1, 4.1), 0.0, 60, Vector2(78, 0))


## Each of them has come from a star at the back, and the way is drawn behind them.
func s4_2(t: HowTool) -> void:
	await t.fight("live", {"pic": PIC, "lines": [[1, 6], [2, 5]]})
	t.put("orange", 68.5, 4.1, Vector3(69, 1, 12))
	t.put("coral", 75.5, 3.9, Vector3(75, 1, 12))
	await t.wait(0.8)
	t.pose("orange", "run", 0.1)
	t.pose("coral", "run", 0.3)
	t.only_labels()
	t.look(Vector3(72, 5.4, 11.4), Vector3(72, 2.0, 1.0), 40)
	t.arrow([Vector3(69.4, 1.2, -1.8), Vector3(69.5, 1.2, 2.6)], t.ORANGE)
	t.arrow([Vector3(74.6, 1.2, -1.8), Vector3(74.5, 1.2, 2.6)], t.CORAL)


## She gallops along the red line, right toward us.
func s4_3(t: HowTool) -> void:
	await t.fight("run", {"pic": PIC, "lines": [[1, 6], [4]], "prey": "orange", "way": [1, 6], "last": "orange"})
	var b := t.lv.parts.boss as Ursa
	while b.state.mode == "hunt" and (b._t < 2.6 or b.spot.z < -2.4): # she has turned and comes toward us
		await t.get_tree().physics_frame
	t.put("orange", 71.2, 5.0, Vector3(73, 1, 9))
	t.pose("orange", "jump", 0.25)
	t.only_labels()
	t.look(Vector3(71.2, 5.0, 11.0), Vector3(70.2, 1.95, 1.0), 40)
	t.arrow([Vector3(68.7, 1.3, 4.3), Vector3(70.7, 2.0, 5.0)], t.ORANGE, 0.0, 14, 26)
	t.icon("warning", Vector3(68.4, 1.0, 1.4), 0.0, 60, Vector2.ZERO, false)


## The stars hold her fast. Now quickly!
func s4_4(t: HowTool) -> void:
	await t.fight("sit", {"pic": PIC, "lines": [[7, 6, 1, 2], [4, 5, 2]], "got": ""})
	t.put("orange", 70.5, 3.7, "boss_gold")
	t.put("coral", 73.5, 3.7, "boss_gold")
	await t.wait(0.8)
	t.pose("orange", "hold", 0.2)
	t.pose("coral", "hold", 0.2)
	t.only_labels()
	t.look(Vector3(72, 4.2, 9.2), Vector3(72, 2.0, 1.4), 38)
	var moon := (t.lv.parts.boss as Ursa).rig.gold_at()
	t.arrow([t.spot("orange", 1.8), moon + Vector3(-0.8, 0, 0)], t.ORANGE, 0.0, 13, 22)
	t.arrow([t.spot("coral", 1.8), moon + Vector3(0.8, 0, 0)], t.CORAL, 0.0, 13, 22)
