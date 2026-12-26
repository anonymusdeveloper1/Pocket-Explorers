extends RefCounted
## The strips of Glow Grove, see tools/how.gd.

const INK := Color(0.29, 0.12, 0.08)


## The drifting lights of the wood: close to the camera they are big white squares.
func _calm(t: HowTool) -> void:
	for n: Node in t.lv.get_children():
		if n is CPUParticles3D:
			n.visible = false


## A frame on the floor round a tile or a patch of them, in one plain colour.
func _frame(t: HowTool, mid: Vector3, col: Color, half := 1.02, thick := 0.18) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	var b := []
	for s: float in [-1.0, 1.0]:
		b.append([Vector3(0, 0, s * half), Vector3(half * 2.0 + thick, 0.10, thick), col])
		b.append([Vector3(s * half, 0, 0), Vector3(thick, 0.10, half * 2.0 + thick), col])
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


# --- 1: light caps ---------------------------------------------------------------------------

## The patch of nine caps: which of them glow.
func _caps(t: HowTool, s: Array) -> void:
	_calm(t)
	t.hide("b0")
	t.state("lights", {"s": s})
	await t.wait(0.6)


## The middle of a cap, in the world.
func _cap(t: HowTool, m: int, up := 0.28) -> Vector3:
	var f: Machines2.LightField = t.lv.parts.lights
	return f.global_position + f.at(m) + Vector3(0, up, 0)


## Orange has touched the one in the middle: it glows, and the four beside it.
func s1_1(t: HowTool) -> void:
	await _caps(t, [0, 1, 0, 1, 1, 1, 0, 1, 0])
	var at := _cap(t, 4)
	t.put_at("orange", at, at + Vector3(4, 0, 5))
	t.put("coral", 22.0, 5.0)
	t.pose("orange", "land", 0.06)
	t.only_labels()
	t.look(at + Vector3(4.4, 5.6, 5.0), at + Vector3(0.1, 0.5, 0.1), 33)
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		t.arrow([at + d * 0.9, at + d * 2.0], t.GOLD)
	t.icon("push", "orange", 2.0, 58, Vector2(-92, 0))


## The next touch: two light up, but two that glowed are dark again.
func s1_2(t: HowTool) -> void:
	await _caps(t, [0, 1, 1, 1, 0, 0, 0, 1, 1])
	var at := _cap(t, 5)
	t.put_at("coral", at, at + Vector3(-4, 0, 5))
	t.put("orange", 22.0, 5.0)
	t.pose("coral", "land", 0.06)
	t.only_labels()
	t.look(at + Vector3(-5.0, 5.6, 5.0), at + Vector3(-0.8, 0.5, 0.1), 33)
	for d: Vector3 in [Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		t.arrow([at + d * 0.9, at + d * (1.7 if d == Vector3.LEFT else 2.0)], t.GOLD)
	t.cross(_cap(t, 4), 0.0, 60, Vector2(-8, 6))


## Orange stands on the orange ones, Coral on the coral ones.
func s1_3(t: HowTool) -> void:
	await _caps(t, [0, 1, 0, 0, 0, 1, 1, 1, 0])
	t.put_at("orange", _cap(t, 6), Vector3(12.9, 1, 9))
	t.put_at("coral", _cap(t, 7), Vector3(12.9, 1, 9))
	_frame(t, _cap(t, 6, 0.08), t.ORANGE)
	_frame(t, _cap(t, 7, 0.08), t.CORAL)
	t.pose("orange", "wave", 1.8)
	t.pose("coral", "wave", 1.8)
	t.only_labels()
	t.look(Vector3(12.9, 4.4, 6.6), Vector3(12.9, 1.75, 0.6), 33)
	t.tick("orange", 0.1, 60, Vector2(-92, 0))
	t.tick("coral", 0.1, 60, Vector2(92, 0))


func s1_4(t: HowTool) -> void:
	await _caps(t, [1, 1, 1, 1, 1, 1, 1, 1, 1])
	t.put_at("orange", _cap(t, 3), Vector3(14.0, 1, 9))
	t.put_at("coral", _cap(t, 5), Vector3(14.0, 1, 9))
	t.pose("orange", "cheer", 1.4)
	t.pose("coral", "cheer", 1.4)
	t.only_labels()
	t.look(Vector3(14.0, 5.4, 6.0), Vector3(14.0, 1.6, -1.3), 34)
	t.tick(_cap(t, 1), 1.5, 80)


# --- 2: loose stones -------------------------------------------------------------------------

## The first pond, with loose stones where this picture needs them. seen: 1 stood on, 2 found loose
func _pond(t: HowTool, loose: Array, seen := {}) -> void:
	_calm(t)
	t.hide("b1")
	var f: Machines2.StoneField = t.lv.parts.stones_a
	var l := []
	var s := []
	for m in 24:
		l.append(1 if m in loose else 0)
		s.append(seen.get(m, 0))
	f.f().cfg.loose = l
	t.state("stones_a", {"s": s})
	for g: Label3D in f._tags:
		g.layers = 0
	await t.wait(0.5)


func _stone(t: HowTool, m: int, up := 0.07) -> Vector3:
	var f: Machines2.StoneField = t.lv.parts.stones_a
	return f.global_position + f.at(m) + Vector3(0, up, 0)


## This one did not hold: it tips over, and splash.
func s2_1(t: HowTool) -> void:
	await _pond(t, [20], {20: 2, 21: 1})
	var at := _stone(t, 20, 0)
	var n: Node3D = t.lv.parts.stones_a._nodes[20]
	n.position += Vector3(0, 0.05, -0.25)
	n.rotation = Vector3(0.62, 0, 0.10)
	t.put_at("orange", _stone(t, 21), at + Vector3(0.6, 0, 2.6))
	var wet := Vector3(at.x, t.lv.terrain.water_y, at.z + 1.7)
	Fx.splash(t.lv, wet + Vector3(0.1, 0, -0.95))
	await t.wait(0.17)
	t.put_at("coral", wet + Vector3(0, -0.62, 0), wet + Vector3(1.0, 0, 6))
	t.pose("orange", "pulled", 0.2)
	t.pose("coral", "fall", 0.1)
	t.look(at + Vector3(1.0, 3.9, 8.0), at + Vector3(1.0, 0.1, 0.8), 32)
	t.cross(at + Vector3(0, 0.15, 0.1), 0.0, 58)


## Two loose ones around it, so it says 2.
func s2_2(t: HowTool) -> void:
	await _pond(t, [4, 14], {4: 2, 14: 2, 9: 1})
	var at := _stone(t, 9)
	t.put_at("orange", at, at + Vector3(0, 0, 5))
	t.put("coral", 29.0, 5.0)
	_frame(t, at + Vector3(0, 0.03, 0), t.GOLD, 3.0, 0.22)
	t.o.avatar.head.pitch = 0.45
	t.pose("orange", "idle", 0.3)
	t.look(at + Vector3(0, 6.6, 7.0), at + Vector3(0, 0.5, 0.2), 38)
	t.word("2", "orange", 2.35, 74, t.ORANGE)
	t.cross(_stone(t, 4, -0.6), 0.0, 56)
	t.cross(_stone(t, 14, -0.6), 0.0, 56)


## Orange reads the orange stones, Coral the coral ones, and they tell each other.
func s2_3(t: HowTool) -> void:
	await _pond(t, [], {21: 1, 22: 1})
	t.put_at("orange", _stone(t, 21), _stone(t, 21) + Vector3(2.4, 0, 5))
	t.put_at("coral", _stone(t, 22), _stone(t, 22) + Vector3(-2.4, 0, 5))
	_frame(t, _stone(t, 21, 0.06), t.ORANGE, 0.76)
	_frame(t, _stone(t, 22, 0.06), t.CORAL, 0.76)
	t.pose("orange", "cast", 0.2)
	t.pose("coral", "wave", 0.6)
	t.look(_stone(t, 21) + Vector3(1, 3.0, 7.4), _stone(t, 21) + Vector3(1, 1.3, 0), 32)
	_says(t, "orange", "1", Vector2(-78, -72))
	_says(t, "coral", "2", Vector2(78, -72))


## The one loose stone is found, so the others are safe: Coral hops onto one of them.
func s2_4(t: HowTool) -> void:
	await _pond(t, [16], {16: 2, 9: 1, 13: 1})
	var at := _stone(t, 9)
	t.put_at("orange", at, at + Vector3(0.5, 0, 5))
	t.put_at("coral", _stone(t, 13, 0.55) + Vector3(0.2, 0, 0), _stone(t, 14) + Vector3(0, 0, 1.6))
	_frame(t, at + Vector3(0, 0.03, 0), t.GOLD, 3.0, 0.22)
	t.pose("orange", "idle", 0.3)
	t.pose("coral", "jump", 0.2)
	t.look(at + Vector3(-0.7, 6.0, 7.6), at + Vector3(-0.7, 0.5, 0.5), 41)
	t.word("1", "orange", 2.35, 74, t.ORANGE)
	t.cross(_stone(t, 16, -0.6), 0.0, 56)
	t.tick(_stone(t, 15), 0.0, 56)
	t.arrow([_stone(t, 13, 0.3) + Vector3(0.75, 0, 0), _stone(t, 14, 0.2) + Vector3(-0.3, 0, 0)], t.CORAL, 0.0, 14, 12)
	t.tick(_stone(t, 14), 0.0, 56, Vector2(20, 0))


# --- 3: flower rings -------------------------------------------------------------------------

## Places along a ring, 0 the left one, from one angle to another: 0 right, 90 back, 180 left, 270 front.
func _round(t: HowTool, on: int, from: float, to: float, id := "rings") -> Array:
	var mid := (t.lv.parts[id] as Node3D).global_position + Vector3(-1.65 if on == 0 else 1.65, 0.5, 0)
	var out := []
	for i in 13:
		var a := deg_to_rad(lerpf(from, to, i / 12.0))
		out.append(mid + Vector3(cos(a), 0, -sin(a)) * 3.3)
	return out


func _rings(t: HowTool) -> void:
	_calm(t)
	for id: String in ["b2", "b3", "rings_r", "boss"]:
		t.hide(id)


## Each of them has a ring of their own.
func s3_1(t: HowTool) -> void:
	_rings(t)
	await _at_rings(t, 77.7, 83.3)
	t.look(Vector3(80.5, 7.0, 10.6), Vector3(80.5, 1.2, 0.9), 36)
	t.arrow(_round(t, 0, 200, 100), t.ORANGE, 0.0, 15)
	t.arrow(_round(t, 1, -20, 80), t.CORAL, 0.0, 15)


## One button for each of them, so that both fit into the picture, and they push it.
func _at_rings(t: HowTool, x_o: float, x_c: float) -> void:
	t.hide("rings_1")
	t.hide("rings_2")
	t.move("rings_0", x_o, 4.6)
	t.move("rings_3", x_c, 4.6)
	t.put("orange", x_o + 0.15, 3.6, Vector3(x_o + 0.4, 1, 9))
	t.put("coral", x_c - 0.15, 3.6, Vector3(x_c - 0.4, 1, 9))
	await t.wait(0.3)
	t.pose("orange", "hold", 0.5)
	t.pose("coral", "hold", 0.5)
	t.only_labels()


## The blossom in the crossing comes with the left ring and leaves with the right one.
func s3_2(t: HowTool) -> void:
	_rings(t)
	await _at_rings(t, 77.4, 83.6)
	t.look(Vector3(80.5, 8.0, 8.4), Vector3(80.5, 1.1, 2.0), 39)
	t.arrow(_round(t, 0, 200, 283), t.ORANGE, 0.0, 15)
	t.arrow(_round(t, 1, 257, 340), t.CORAL, 0.0, 15)
	t.ring(Vector3(80.5, 1.5, 2.26), 0.8)


## The rings look like the small picture.
func s3_3(t: HowTool) -> void:
	_rings(t)
	for i in 4:
		t.hide("rings_%d" % i)
	t.state("rings", {"s": Puzzles2.Rings.GOAL.duplicate(), "m": -1})
	t.put("orange", 78.6, 4.0, Vector3(79.4, 1, 9))
	t.put("coral", 82.4, 4.0, Vector3(81.6, 1, 9))
	await t.wait(0.3)
	t.pose("orange", "cheer", 1.4)
	t.pose("coral", "cheer", 1.4)
	t.only_labels()
	t.look(Vector3(80.5, 6.0, 10.4), Vector3(80.5, 1.6, -0.9), 37)
	t.word("=", Vector3(80.5, 1.3, -0.6), 0.0, 84)
	t.tick(Vector3(83.2, 3.0, -6.0), 0.0, 64, Vector2(26, 0))


# --- 4: Shroomshell --------------------------------------------------------------------------

## One blossom lies under her head already, the other one is on its way to her tail.
func s4_1(t: HowTool) -> void:
	_calm(t)
	await t.fight("hop", {"eye": ""})
	for id: String in ["b3", "rings_1", "rings_2"]:
		t.hide(id)
	t.move("rings_0", 77.4, 4.6)
	t.move("rings_3", 83.9, 4.6)
	await t.wait(1.0)
	t.put("orange", 78.4, 4.2, Vector3(78.8, 1, 9))
	t.put("coral", 83.8, 3.8, Vector3(83.4, 1, 9))
	t.pose("coral", "hold", 0.5)
	t.pose("orange", "wave", 1.8)
	t.only_labels()
	for p: int in [0, 7]: # a little larger, she is far away
		t.lv.parts.puffs._slots[p].scale *= 1.6
	t.look(Vector3(80.8, 6.2, 10.8), Vector3(80.8, 1.75, -2.0), 40)
	t.tick(Vector3(77.2, 1.4, -3.46), 0.0, 58, Vector2(-56, 0))
	t.arrow(_round(t, 1, 17, 49, "puffs"), t.CORAL, 0.0, 16)


## Coral has hopped: the snail stares at her, and her buttons are stuck. Orange can turn.
func s4_2(t: HowTool) -> void:
	_calm(t)
	await t.fight("hop")
	t.hide("b3")
	await t.wait(1.0)
	t.put_at("coral", Vector3(83.2, 1.95, 4.8), Vector3(82.4, 1, 9))
	await t.wait(0.05)
	t.put("orange", 79.15, 3.8, Vector3(79.4, 1, 9)) # at the last moment: so close to the kerb he is pushed back
	t.pose("orange", "hold", 0.5)
	t.pose("coral", "jump", 0.2)
	t.only_labels()
	t.look(Vector3(81.35, 5.2, 11.3), Vector3(81.35, 2.4, -1.4), 41)
	t.arrow([Vector3(84.35, 1.7, 4.8), Vector3(84.35, 3.4, 4.8)], t.CORAL, 0.0, 15)
	t.icon("look", Vector3(78.2, 4.8, -4.6), 0.0, 50, Vector2(-44, -28))
	t.cross("rings_2", 1.55, 56, Vector2(-14, 0))
	t.tick("orange", 1.2, 56, Vector2(-70, 0))


## The wave runs through under both of them.
func s4_3(t: HowTool) -> void:
	_calm(t)
	await t.fight("wave", {"eye": ""})
	for id: String in ["b3", "rings_0", "rings_1", "rings_2", "rings_3"]:
		t.hide(id)
	await t.wait(2.0)
	t.put_at("orange", Vector3(79.2, 2.1, 5.2), Vector3(79.7, 1, 11))
	t.put_at("coral", Vector3(82.0, 2.1, 5.2), Vector3(81.5, 1, 11))
	t.pose("orange", "jump", 0.2)
	t.pose("coral", "jump", 0.2)
	t.only_labels()
	t.look(Vector3(80.6, 2.7, 12.6), Vector3(80.6, 2.55, -1.4), 38)
	t.arrow([Vector3(77.7, 1.9, 5.2), Vector3(77.7, 3.7, 5.2)], t.ORANGE, 0.0, 15)
	t.arrow([Vector3(83.5, 1.9, 5.2), Vector3(83.5, 3.7, 5.2)], t.CORAL, 0.0, 15)


## She lies there. Both push the golden mushroom, one right after the other.
func s4_4(t: HowTool) -> void:
	_calm(t)
	await t.fight("down")
	for id: String in ["b3", "rings_0", "rings_1", "rings_2", "rings_3"]:
		t.hide(id)
	await t.wait(1.0)
	var g := t.spot("boss_gold")
	t.put("orange", g.x - 1.9, g.z + 0.9, g + Vector3(0, 0, 0.8))
	t.put("coral", g.x + 1.9, g.z + 0.9, g + Vector3(0, 0, 0.8))
	t.pose("orange", "swing", 0.35)
	t.pose("coral", "swing", 0.35)
	t.only_labels()
	t.look(g + Vector3(0, 2.6, 8.0), g + Vector3(0, 1.45, 0), 35)
	t.icon("push", "orange", 2.4, 58, Vector2(-34, 0))
	t.icon("push", "coral", 2.4, 58, Vector2(34, 0))
