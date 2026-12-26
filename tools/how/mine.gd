extends RefCounted
## The strips of Crystal Mine, see tools/how.gd.

const INK := Color(0.29, 0.12, 0.08)


## The drifting dust of the cave: close to the camera it is big white squares.
func _calm(t: HowTool) -> void:
	for n: Node in t.lv.get_children():
		if n is CPUParticles3D:
			n.visible = false


## A frame on the floor round some tiles, in one plain colour.
func _frame(t: HowTool, mid: Vector3, col: Color, half: Vector2, thick := 0.18) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	var b := []
	for s: float in [-1.0, 1.0]:
		b.append([Vector3(0, 0, s * half.y), Vector3(half.x * 2.0 + thick, 0.10, thick), col])
		b.append([Vector3(s * half.x, 0, 0), Vector3(thick, 0.10, half.y * 2.0 + thick), col])
	var n := Vox.node(b, 0.0, m)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = mid
	t.lv.add_child(n)


## A speech bubble with what somebody says. off: from the mouth to the middle of the bubble, in points.
func _says(t: HowTool, who: String, what: String, off: Vector2, col := Color.BLACK) -> void:
	if col == Color.BLACK:
		col = t.ORANGE.darkened(0.08) if who == "orange" else t.CORAL.darkened(0.06)
	t._marks.append(func():
		var mouth := t.seen(who, 1.12) + Vector2(signf(off.x) * 15.0, 0)
		var mid := mouth + off
		var f := UI.title_font()
		var w := f.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
		var half := Vector2(maxf(w * 0.5 + 15.0, 32.0), 32.0)
		var d := -off.normalized()
		var base := mid + d * minf(half.x / maxf(absf(d.x), 0.01), half.y / maxf(absf(d.y), 0.01)) * 0.72
		var side := Vector2(-d.y, d.x)
		for pass_ in 2:
			var more := 4.5 if pass_ == 0 else 0.0
			var c := INK if pass_ == 0 else t.WHITE
			t._paper.draw_colored_polygon(PackedVector2Array([base - side * (13.0 + more), base + side * (13.0 + more), base.lerp(mouth, 0.82) + d * more * 1.8]), c)
			var s := StyleBoxFlat.new()
			s.bg_color = c
			s.set_corner_radius_all(int(20 + more))
			s.corner_detail = 12
			t._paper.draw_style_box(s, Rect2(mid - half, half * 2.0).grow(more))
		t._paper.draw_string(f, mid + Vector2(-w * 0.5, 16.5), what, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, col))


# --- 1: the golem ----------------------------------------------------------------------------

const AHEAD := 0
const LEFT := 1
const RIGHT := 2


## A small map of its own. at: [the cell where the golem stands, to where it looks: 0 right, 1 to us, 2 left, 3 back]
func _golem(t: HowTool, list: Array, from: Vector2i, goal: Vector2i, blocks: Array, at: Array) -> void:
	_calm(t)
	t.hide("b0")
	var m: Machines2.GolemMap = t.lv.parts.golem
	m.rounds[0].cfg = {"n": 4, "loops": 2, "from": from, "dir": 0, "blocks": blocks, "goal": goal}
	m.state = {"round": 0, "s": list + [0, 0], "won": 0}
	m.apply({}, true)
	m._pose(at[0], at[1], 0.0)
	for i in 6:
		t.hide("golem_%d" % i)
	await t.wait(0.3)


## The stands with the arrows are not in the way any more.
func _no_list(t: HowTool) -> void:
	var m: Machines2.GolemMap = t.lv.parts.golem
	for n: Node in m.get_children():
		if n is MeshInstance3D and n != m._golem or n in m._slots:
			n.visible = false


func _field(t: HowTool, x: float, y: float, up := 0.25) -> Vector3:
	var m: Machines2.GolemMap = t.lv.parts.golem
	return m.global_position + Vector3((x - 3) * m.CELL, up, (y - 2) * m.CELL - 3.2)


func _slot(t: HowTool, i: int, up := 1.0) -> Vector3:
	var m: Machines2.GolemMap = t.lv.parts.golem
	return m.global_position + m.slot(i) + Vector3(0, up, 0)


const STAIRS := [AHEAD, LEFT, AHEAD, RIGHT]


## Four arrows in a row, and both of them change some.
func s1_1(t: HowTool) -> void:
	await _golem(t, STAIRS, Vector2i(2, 4), Vector2i(5, 1), [Vector2i(5, 3)], [Vector2i(2, 4), 1])
	t.put("orange", _slot(t, 0).x + 0.1, 1.5, _slot(t, 0) + Vector3(0.8, 0, 6))
	t.put("coral", _slot(t, 3).x - 0.1, 1.5, _slot(t, 3) + Vector3(-0.8, 0, 6))
	t.pose("orange", "hold", 0.5)
	t.pose("coral", "hold", 0.5)
	t.only_labels()
	var mid := (_slot(t, 0) + _slot(t, 3)) * 0.5
	t.look(mid + Vector3(0, 4.2, 5.4), mid + Vector3(0, 0.05, -0.5), 37)
	t.icon("push", _slot(t, 0), 0.0, 52, Vector2(0, 78))
	t.icon("push", _slot(t, 3), 0.0, 52, Vector2(0, 78))


## The same steps once more, from where it stands then.
func s1_2(t: HowTool) -> void:
	await _golem(t, STAIRS, Vector2i(2, 4), Vector2i(4, 2), [Vector2i(5, 4), Vector2i(1, 2)], [Vector2i(2, 4), 0])
	_no_list(t)
	t.move("golem_run", 10.7, 1.75)
	t.put("orange", 10.7, 0.8, Vector3(11.3, 1, 9))
	t.put("coral", 24.0, 5.0)
	t.pose("orange", "hold", 0.5)
	t.only_labels()
	t.look(Vector3(13.2, 8.6, 5.0), Vector3(13.2, 1.0, -0.95), 37)
	t.arrow([_field(t, 2.5, 4), _field(t, 3, 4), _field(t, 3, 3.3)], t.GOLD, 0.0, 16)
	t.arrow([_field(t, 3, 3), _field(t, 4, 3), _field(t, 4, 2.2)], t.WHITE, 0.0, 16)
	t.number(1, _field(t, 3, 4), 0.0, t.GOLD, Vector2(42, 12))
	t.number(2, _field(t, 4, 3), 0.0, t.WHITE, Vector2(42, 12))


## A crystal is in the way.
func s1_3(t: HowTool) -> void:
	await _golem(t, STAIRS, Vector2i(1, 3), Vector2i(4, 1), [Vector2i(4, 3), Vector2i(1, 1)], [Vector2i(3, 3), 0])
	_no_list(t)
	t.put("orange", 11.4, 0.9, Vector3(13.0, 1, 9))
	t.put("coral", 24.0, 5.0)
	t.o.avatar.head.pitch = 0.3
	t.pose("orange", "fall", 0.1)
	t.only_labels()
	t.look(Vector3(13.2, 5.6, 4.8), Vector3(13.2, 1.45, -1.6), 37)
	t.arrow([_field(t, 1, 3), _field(t, 2.45, 3)], t.GOLD, 0.0, 16)
	t.cross(_field(t, 4, 3), 1.0, 70, Vector2(0, 4))


## There it is.
func s1_4(t: HowTool) -> void:
	await _golem(t, STAIRS, Vector2i(1, 4), Vector2i(3, 3), [Vector2i(5, 2), Vector2i(1, 2)], [Vector2i(3, 3), 1])
	_no_list(t)
	t.put("orange", 12.2, 0.9, Vector3(12.9, 1, 9))
	t.put("coral", 15.8, 0.9, Vector3(15.1, 1, 9))
	t.pose("orange", "cheer", 1.4)
	t.pose("coral", "cheer", 1.4)
	t.only_labels()
	t.look(Vector3(14.0, 4.6, 5.6), Vector3(14.0, 1.75, -1.2), 36)
	t.tick(_field(t, 3, 3), 1.75, 70, Vector2(0, -34))


# --- 2: crystal picture ----------------------------------------------------------------------

## The first floor of four by four. s: what lies there, 0 dark, 1 glows, 2 crossed out
func _picture(t: HowTool, s: Array) -> void:
	_calm(t)
	for id: String in ["b1", "b1o", "b1c", "picture_r"]:
		t.hide(id)
	t.state("picture", {"s": s})
	await t.wait(0.3)


func _tile(t: HowTool, x: float, y: float, up := 0.12) -> Vector3:
	return (t.lv.parts.picture as Node3D).global_position + Vector3((x - 1.5) * 2.0, up, (y - 1.5) * 2.0)


## A 3 means three that glow, one beside the other.
func s2_1(t: HowTool) -> void:
	await _picture(t, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 0])
	var row := _tile(t, 1.5, 3)
	t.put_at("orange", _tile(t, -0.72, 3, 0.03), _tile(t, 0.4, 3) + Vector3(0, 0, 3))
	t.put("coral", 53.0, 5.0)
	_frame(t, row, t.ORANGE, Vector2(4.0, 1.0))
	t.pose("orange", "cast", 0.2)
	t.only_labels()
	t.look(row + Vector3(-0.6, 5.0, 7.8), row + Vector3(-0.6, 0.9, -0.3), 42)
	t.word("3", "orange", 2.45, 76, t.ORANGE)
	for i in 3:
		t.word(str(i + 1), _tile(t, i, 3, 0.4), 0.0, 40)


## 1 and 2: one that glows, a gap, two that glow. This time from the back to the front.
func s2_2(t: HowTool) -> void:
	await _picture(t, [0, 1, 0, 0, 0, 2, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0])
	var col := _tile(t, 1, 1.5)
	t.put_at("coral", _tile(t, 2.15, 1.35, 0.03), _tile(t, 1.6, 4))
	t.put("orange", 53.0, 5.0)
	_frame(t, col, t.CORAL, Vector2(1.0, 4.0))
	t.pose("coral", "wave", 0.6)
	t.only_labels()
	t.look(col + Vector3(1.0, 7.4, 8.0), col + Vector3(1.0, 0.5, 0.35), 40)
	_says(t, "coral", "1 2", Vector2(94, -46))
	for q: Array in [[0, "1"], [2, "1"], [3, "2"]]:
		t.word(q[1], _tile(t, 1, q[0], 0.3), 0.0, 40)


## Orange has the numbers of the rows, Coral those of the columns.
func s2_3(t: HowTool) -> void:
	await _picture(t, [0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	t.put_at("orange", _tile(t, -0.72, 1, 0.03), _tile(t, 0.6, 3))
	t.put_at("coral", _tile(t, 1, -0.72, 0.03), _tile(t, 0.6, 3))
	t.pose("orange", "cast", 0.2)
	t.pose("coral", "wave", 0.6)
	t.only_labels()
	t.look(_tile(t, 0.8, 1.2) + Vector3(0, 6.6, 7.6), _tile(t, 0.8, 0.75) + Vector3(0, 0.4, 0), 40)
	t.arrow([_tile(t, -0.25, 1), _tile(t, 2.7, 1)], t.ORANGE, 0.0, 16)
	t.arrow([_tile(t, 1, -0.25), _tile(t, 1, 2.35)], t.CORAL, 0.0, 16)
	_says(t, "orange", "3", Vector2(-34, -82))
	_says(t, "coral", "1 2", Vector2(96, -30))


## One touch and it glows, a second one and it is crossed out.
func s2_4(t: HowTool) -> void:
	await _picture(t, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 0])
	t.put_at("orange", _tile(t, 1, 3, 0.03) + Vector3(0, 0, -0.75), _tile(t, 1, 5))
	t.put_at("coral", _tile(t, 2, 3, 0.03) + Vector3(0, 0, -0.75), _tile(t, 2, 5))
	t.pose("orange", "land", 0.06)
	t.pose("coral", "land", 0.06)
	t.only_labels()
	t.look(_tile(t, 1.5, 3) + Vector3(0, 4.6, 6.0), _tile(t, 1.5, 3) + Vector3(0, 0.95, -0.3), 35)
	t.icon("push", "orange", 2.5, 54, Vector2(-14, 0))
	t.icon("push", "coral", 2.5, 54, Vector2(-14, 0))
	t.icon("push", "coral", 2.5, 54, Vector2(50, 0))


# --- 3: heavy slabs --------------------------------------------------------------------------

## A yard with only these slabs: [x, y, length, 0 left to right or 1 up and down], the first one is gold.
func _yard(t: HowTool, slabs: Array) -> void:
	_calm(t)
	t.hide("b2")
	t.hide("yard_r")
	t.hide("boss")
	var m: Machines2.SlabYard = t.lv.parts.yard
	(m.rounds[0] as Logic).cfg = {"slabs": slabs}
	m.state = {"round": 0, "s": m.rounds[0].start(), "won": 0}
	m.apply({}, true)
	await t.wait(0.3)


func _yard_at(t: HowTool, x: float, y: float, up := 0.36) -> Vector3:
	var m: Machines2.SlabYard = t.lv.parts.yard
	return m.global_position + m.spot(x, y) + Vector3(0, up, 0)


## Orange stands on the arrow to the right, and to the right it goes.
func s3_1(t: HowTool) -> void:
	await _yard(t, [[0, 0, 2, 0], [1, 4, 2, 0]])
	t.lv.parts.yard._slabs[0].visible = false
	t.put_at("orange", _yard_at(t, 2, 4), _yard_at(t, 3.4, 4) + Vector3(0, 0, 3))
	t.put("coral", 63.0, 5.0)
	t.pose("orange", "land", 0.06)
	t.only_labels()
	t.look(_yard_at(t, 2.45, 4) + Vector3(0, 4.4, 6.2), _yard_at(t, 2.45, 4) + Vector3(0, 0.75, 0), 39)
	t.arrow([_yard_at(t, 2.8, 4), _yard_at(t, 4.2, 4)], t.ORANGE, 0.0, 18)
	t.icon("push", "orange", 1.9, 56, Vector2(-82, 0))


## The orange ones lie from left to right, the coral ones from back to front.
func s3_2(t: HowTool) -> void:
	await _yard(t, [[0, 0, 2, 0], [1, 3, 2, 0], [4, 2, 2, 1]])
	t.lv.parts.yard._slabs[0].visible = false
	t.put_at("orange", _yard_at(t, 1.5, 3), _yard_at(t, 1.5, 3) + Vector3(0.5, 0, 5))
	t.put_at("coral", _yard_at(t, 4, 2.6), _yard_at(t, 4, 2.6) + Vector3(-0.5, 0, 5))
	t.pose("orange", "wave", 1.8)
	t.pose("coral", "wave", 1.8)
	t.only_labels()
	t.look(_yard_at(t, 2.05, 2.6) + Vector3(0, 7.4, 6.8), _yard_at(t, 2.05, 2.6) + Vector3(0, 0.3, 0.1), 42)
	t.arrow([_yard_at(t, 2.8, 3), _yard_at(t, 3.2, 3)], t.ORANGE, 0.0, 17)
	t.arrow([_yard_at(t, 0.2, 3), _yard_at(t, -0.3, 3)], t.ORANGE, 0.0, 17)
	t.arrow([_yard_at(t, 4, 3.75), _yard_at(t, 4, 4.4)], t.CORAL, 0.0, 17)
	t.arrow([_yard_at(t, 4, 1.25), _yard_at(t, 4, 0.2)], t.CORAL, 0.0, 17)


## The gold one can't get through. Coral takes hers out of the way.
func s3_3(t: HowTool) -> void:
	await _yard(t, [[1, 2, 2, 0], [3, 2, 2, 1]])
	t.put_at("orange", _yard_at(t, 1.2, 2), _yard_at(t, 1.2, 2) + Vector3(0.9, 0, 5))
	t.put_at("coral", _yard_at(t, 3, 3), _yard_at(t, 3, 3) + Vector3(-0.5, 0, 5))
	t.pose("orange", "pulled", 0.2)
	t.pose("coral", "land", 0.06)
	t.only_labels()
	t.look(_yard_at(t, 2.2, 3) + Vector3(0, 5.8, 6.6), _yard_at(t, 2.2, 3) + Vector3(0, 0.3, 0.2), 38)
	t.cross((_yard_at(t, 2, 2) + _yard_at(t, 3, 2)) * 0.5, 0.0, 60, Vector2(0, -16))
	t.arrow([_yard_at(t, 3, 3.65), _yard_at(t, 3, 4.5)], t.CORAL, 0.0, 18)


## The way is free: out with the gold one.
func s3_4(t: HowTool) -> void:
	await _yard(t, [[4, 2, 2, 0], [2, 3, 2, 1]])
	t.put_at("orange", _yard_at(t, 4.35, 2), _yard_at(t, 4.35, 2) + Vector3(0.7, 0, 5))
	t.put("coral", 77.5, -3.7, Vector3(76.6, 1, 5))
	t.pose("orange", "cheer", 1.4)
	t.pose("coral", "cheer", 1.4)
	t.only_labels()
	t.look(_yard_at(t, 5.2, 2) + Vector3(0, 4.4, 6.2), _yard_at(t, 5.2, 2) + Vector3(0, 0.75, -0.2), 37)
	t.arrow([_yard_at(t, 5.0, 2), _yard_at(t, 6.2, 2)], t.GOLD, 0.0, 19)
	t.tick(_yard_at(t, 6.2, 2), 0.0, 64, Vector2(54, 4))


# --- 4: Digmore ------------------------------------------------------------------------------

## The board shows Orange a 3, that is Coral's lamp. His own is a question mark for him.
func s4_1(t: HowTool) -> void:
	_calm(t)
	await t.fight("dig_o", {"col": 1, "row": 2})
	t.hide("b3")
	t.put("coral", 66.8, -1.3, Vector3(64.2, 1, 1.4))
	t.put("orange", 69.0, 0.9, Vector3(67.6, 1, 7))
	await t.wait(1.0)
	t.pose("orange", "cast", 0.2)
	t.pose("coral", "run", 0.1)
	t.only_labels()
	var s: DigSite = t.lv.parts.boss.site
	s._board.position = Vector3(68.7, 1.0, -5.4) # closer than it really is
	s._arrows[1].visible = false
	t.look(Vector3(67.2, 5.0, 7.6), Vector3(67.2, 1.8, -1.8), 40)
	t.arrow([Vector3(66.2, 1.3, -1.1), Vector3(65.0, 1.3, -1.1)], t.CORAL, 0.0, 15)
	_says(t, "orange", "3", Vector2(74, -26), t.CORAL)


## Both lights meet on him.
func s4_2(t: HowTool) -> void:
	_calm(t)
	await t.fight("dazzled", {"col": 1, "row": 2, "at": Digmore.upright(1, 2)})
	t.hide("b3")
	t.put("orange", 68.3, 3.4, Vector3(66.8, 1, 9))
	t.put("coral", 63.7, -1.2, Vector3(64.6, 1, 6))
	await t.wait(0.8)
	t.pose("orange", "cheer", 1.4)
	t.pose("coral", "cheer", 1.4)
	t.only_labels()
	t.look(Vector3(64.9, 5.4, 9.6), Vector3(66.5, 2.6, -0.6), 40)
	t.tick(Vector3(68.3, 5.0, -1.05), 0.0, 66, Vector2(-128, 6))


## The lights were somewhere else: he strikes along the red strips.
func s4_3(t: HowTool) -> void:
	_calm(t)
	await t.fight("claws", {"col": 1, "row": 2, "at": Digmore.upright(1, 2)})
	t.hide("b3")
	t.put("orange", 70.6, 1.6, Vector3(70.0, 1, 7))
	t.put("coral", 65.0, 0.8, Vector3(66.0, 1, 7))
	await t.wait(0.9)
	t.put_at("orange", Vector3(69.7, 1.6, 1.9), Vector3(71.6, 1, 6))
	t.put_at("coral", Vector3(66.2, 1.6, 0.6), Vector3(64.6, 1, 6))
	t.pose("orange", "jump", 0.2)
	t.pose("coral", "jump", 0.2)
	t.only_labels()
	t.look(Vector3(68.3, 5.0, 10.4), Vector3(68.3, 2.2, -0.6), 40)
	t.arrow([Vector3(69.4, 1.1, 2.4), Vector3(71.5, 1.1, 2.4)], t.ORANGE, 0.0, 15)
	t.icon("warning", Vector3(68.3, 1.1, 1.2), 0.0, 64, Vector2.ZERO, false)


## Coral stays on her lamp, so he can't see. Orange puts out the golden one.
func s4_4(t: HowTool) -> void:
	_calm(t)
	await t.fight("down", {"col": 1, "row": 2, "at": Digmore.fallen(1, 2)})
	t.hide("b3")
	t.put("coral", 63.7, -1.2, Vector3(64.6, 1, 6))
	t.put("orange", 70.0, 1.6, Vector3(68.3, 1, 1.4))
	await t.wait(1.6)
	var g := t.spot("boss_gold")
	t.put("orange", g.x + 1.5, g.z + 0.7, g + Vector3(0, 0, 0.5))
	t.pose("orange", "swing", 0.35)
	t.pose("coral", "wave", 1.8)
	t.only_labels()
	t.look(Vector3(67.0, 4.8, 9.2), Vector3(67.0, 1.95, -0.6), 40)
	t.hand("coral", 2.6, 58, Vector2(-14, -10))
	t.icon("push", "orange", 2.6, 58, Vector2(24, -10))
