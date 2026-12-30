class_name Machines2
## Visible forms of the puzzles in Puzzles2.


## A floor of tiles you stand on and touch. Pads move when a round changes size.
class PadField extends Machine:
	var cell := 2.2
	var pads: Array = []
	var word := "TOUCH"

	func cols() -> int: return 1
	func rows() -> int: return ceili(float(logic().moves()) / cols())
	func at(m: int) -> Vector3: return Vector3((m % cols() - (cols() - 1) * 0.5) * cell, 0, (m / cols() - (rows() - 1) * 0.5) * cell)

	func _ready() -> void:
		var n := 0
		for r: Logic in rounds:
			n = maxi(n, r.moves())
		for i in n:
			var p := Machines.TilePad.new()
			p.machine = self
			p.index = i
			level.add_part(p, "%s_t%d" % [id, i], Vector3.ZERO, {}, self)
			p.label = word
			pads.append(p)
		_scenery()

	func _scenery() -> void: pass

	func _load_round(_instant: bool) -> void:
		for p: Machines.TilePad in pads:
			var on := p.index < logic().moves()
			p.position = at(p.index) if on else Vector3(0, -60, 0)
			p.only = logic().who(p.index) if on else ""

	func plate(m: int, inset := 0.16) -> Array:
		var c := Props.who_color(logic().who(m))
		return [[at(m) + Vector3(0, 0.03, 0), Vector3(cell - 0.06, 0.08, cell - 0.06), c.darkened(0.2)], [at(m) + Vector3(0, 0.05, 0), Vector3(cell - inset * 2, 0.09, cell - inset * 2), Color(0.24, 0.24, 0.32)]]

	## True when this phone may see what `who` alone can see.
	func sees(who: String) -> bool:
		return who == level.active or who == level.ai and level.companion != null and level.companion._shared.size() > 0

	func say_cell(m: int) -> String: return "the tile in row %d, place %d" % [m / cols() + 1, m % cols() + 1]


class LightField extends PadField:
	var _base: Node3D
	var _caps: Array = []

	func cols() -> int: return logic().cfg.w

	func _scenery() -> void:
		_base = Node3D.new()
		add_child(_base)

	func _load_round(instant: bool) -> void:
		super(instant)
		clear(_base)
		_caps.clear()
		var b := []
		for m in logic().moves():
			b.append_array(plate(m))
		_base.add_child(Vox.node(b, 0.02))
		for m in logic().moves():
			var n := Vox.node([[Vector3(0, 0.13, 0), Vector3(1.5, 0.12, 1.5), Color.WHITE], [Vector3(0, 0.20, 0), Vector3(1.15, 0.10, 1.15), Color.WHITE], [Vector3(0, 0.26, 0), Vector3(0.7, 0.07, 0.7), Color.WHITE]], 0.03)
			n.position = at(m)
			_base.add_child(n)
			_caps.append(n)

	func _show(old: Array, instant: bool) -> void:
		var up := 0
		for m in _caps.size():
			var on: bool = state.s[m] == 1
			up += int(on)
			_caps[m].material_override = Vox.glow([Color(0.30, 0.95, 0.85), Color(0.75, 0.45, 1.0)][(m % cols() + m / cols()) % 2] if on else Color(0.20, 0.18, 0.28), 1.9 if on else 0.08)
			if not instant and old[m] != state.s[m]:
				_caps[m].scale = Vector3(1.12, 0.3, 1.12)
				_caps[m].create_tween().tween_property(_caps[m], "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if not instant:
			Sfx.play("mushroom", 0.8 + up * 0.05, 0.0, global_position)

	func move_time() -> float: return 0.18


class PictureFloor extends PadField:
	var _base: Node3D
	var _cells: Array = []
	var _tags: Array = []

	func cols() -> int: return logic().cfg.w

	func _scenery() -> void:
		_base = Node3D.new()
		add_child(_base)

	func _load_round(instant: bool) -> void:
		super(instant)
		clear(_base)
		_cells.clear()
		_tags.clear()
		var b := []
		for m in logic().moves():
			b.append_array(plate(m, 0.10))
		_base.add_child(Vox.node(b, 0.02))
		for m in logic().moves():
			var n := Node3D.new()
			n.position = at(m)
			_base.add_child(n)
			_cells.append(n)
		for k in rows() + cols():
			var side := k < rows()
			var l := Glyphs.label("?", 0.62, Props.who_color("orange" if side else "coral").lightened(0.4))
			l.position = Vector3(at(0).x - cell * 0.95, 0.55, at(k * cols()).z) if side else Vector3(at(k - rows()).x, 0.9, at(0).z - cell * 0.85)
			_base.add_child(l)
			_tags.append(l)

	func _process(_d: float) -> void:
		for k in _tags.size():
			var side := k < rows()
			var ok := sees("orange" if side else "coral")
			var g: Array = logic().cfg.rows[k] if side else logic().cfg.cols[k - rows()]
			_tags[k].text = ("  " if side else "\n").join(g.map(func(v): return str(v))) if ok else "?"

	func _show(old: Array, instant: bool) -> void:
		for m in _cells.size():
			if _cells[m].get_meta("v", -1) == state.s[m]:
				continue
			_cells[m].set_meta("v", state.s[m])
			clear(_cells[m])
			if state.s[m] == 1:
				var c: Color = [Color(0.35, 0.80, 1.0), Color(0.80, 0.50, 1.0), Color(0.30, 0.95, 0.75)][m % 3]
				_cells[m].add_child(Vox.node([[Vector3(0, 0.14, 0), Vector3(cell * 0.74, 0.14, cell * 0.74), c, true], [Vector3(0.2, 0.24, -0.1), Vector3(0.5, 0.12, 0.4), c, true]], 0.0))
			elif state.s[m] == 2:
				var x := Vox.node([[Vector3.ZERO, Vector3(1.1, 0.06, 0.16), Color(0.62, 0.60, 0.70)], [Vector3.ZERO, Vector3(0.16, 0.06, 1.1), Color(0.62, 0.60, 0.70)]], 0.0)
				x.position.y = 0.12
				x.rotation.y = PI / 4
				_cells[m].add_child(x)
		if not instant and old != state.s:
			Sfx.play("crystal", 0.8 + state.s.count(1) * 0.04, 0.0, global_position)

	func move_time() -> float: return 0.12

	static func lines(p: Logic, who: String) -> Array:
		var g: Array = p.cfg.rows if who == "orange" else p.cfg.cols
		return range(g.size()).map(func(i): return ["%s %d:  %s" % ["Row" if who == "orange" else "Column", i + 1, "  ".join(g[i].map(func(v): return str(v)))]])


class StarGrid extends PadField:
	var _base: Node3D
	var _cells: Array = []

	func cols() -> int: return logic().cfg.n

	func _scenery() -> void:
		word = "NEXT"
		_base = Node3D.new()
		add_child(_base)

	func _load_round(instant: bool) -> void:
		super(instant)
		clear(_base)
		_cells.clear()
		var b := []
		for m in logic().moves():
			b.append_array(plate(m, 0.10))
		var g := logic() as Puzzles2.Grid
		if g.blocks: # gold bars between the 2x2 blocks
			b.append([Vector3(0, 0.12, 0), Vector3(cell * g.n, 0.12, 0.14), Props.GOLD])
			b.append([Vector3(0, 0.12, 0), Vector3(0.14, 0.12, cell * g.n), Props.GOLD])
		_base.add_child(Vox.node(b, 0.02))
		for m in logic().moves():
			var n := Node3D.new()
			n.position = at(m)
			_base.add_child(n)
			_cells.append(n)

	func _process(_d: float) -> void: _draw_cells()

	func _draw_cells() -> void:
		for m in _cells.size():
			var fixed: bool = logic().cfg.owner.has(m)
			var hidden: bool = fixed and not sees(logic().cfg.owner[m])
			var v: int = -2 if hidden else state.s[m]
			if _cells[m].get_meta("v", -9) == v:
				continue
			_cells[m].set_meta("v", v)
			clear(_cells[m])
			if fixed:
				_cells[m].add_child(Vox.node([[Vector3(0, 0.11, 0), Vector3(cell * 0.86, 0.06, cell * 0.86), Props.who_color(logic().cfg.owner[m]).darkened(0.35)]], 0.02))
			if v >= 0:
				var n := Glyphs.node(v, 1.25, 0.10)
				n.rotation.x = -PI / 2
				n.position.y = 0.18
				_cells[m].add_child(n)
			elif v == -2:
				var l := Glyphs.label("?", 0.9, Color(0.75, 0.75, 0.85))
				l.position.y = 0.5
				_cells[m].add_child(l)

	func _show(_old: Array, instant: bool) -> void:
		_draw_cells()
		if not instant:
			Sfx.play("dial", 1.2, 0.0, global_position)

	func can(who: String, m: int) -> bool:
		return super(who, m) and (m < 0 or not logic().cfg.owner.has(m))

	func move_time() -> float: return 0.10

	static func lines(p: Logic, who: String) -> Array:
		var out := []
		for m: int in p.cfg.owner:
			if p.cfg.owner[m] == who:
				out.append([m, p.cfg.answer[m]])
		out.sort()
		return out.map(func(q): return ["Row %d, place %d:" % [q[0] / p.cfg.n + 1, q[0] % p.cfg.n + 1], q[1]])


class StarMap extends PadField:
	var _base: Node3D
	var _links: Array = []
	var _stars: Array = []

	func at(m: int) -> Vector3:
		if m >= logic().moves():
			return Vector3.ZERO
		var k: int = logic().cfg.spots[m]
		return Vector3((k % Puzzles2.OneLine.W - 2) * 3.7, 0, (k / Puzzles2.OneLine.W - 1) * 3.5)

	func _scenery() -> void:
		word = "DRAW"
		_base = Node3D.new()
		add_child(_base)

	func _load_round(instant: bool) -> void:
		super(instant)
		clear(_base)
		_links.clear()
		_stars.clear()
		for e: Array in logic().cfg.edges:
			var a := at(e[0])
			var b := at(e[1])
			var n := Vox.node([[Vector3.ZERO, Vector3(a.distance_to(b) - 1.3, 0.08, 0.26), Color.WHITE]], 0.0)
			n.position = (a + b) * 0.5 + Vector3(0, 0.07, 0)
			n.rotation.y = -atan2(b.z - a.z, b.x - a.x)
			_base.add_child(n)
			_links.append(n)
		for m in logic().moves():
			var c := Props.who_color(logic().who(m))
			var n := Vox.node([[Vector3(0, 0.05, 0), Vector3(1.6, 0.1, 1.6), c.darkened(0.25)], [Vector3(0, 0.12, 0), Vector3(1.2, 0.1, 0.4), c, true], [Vector3(0, 0.12, 0), Vector3(0.4, 0.1, 1.2), c, true], [Vector3(0, 0.13, 0), Vector3(0.8, 0.1, 0.8), c, true]], 0.02)
			n.position = at(m)
			_base.add_child(n)
			_stars.append(n)

	func _show(old: Array, instant: bool) -> void:
		for i in _links.size():
			var on: bool = state.s[1] >> i & 1
			_links[i].material_override = Vox.glow(Color(1.0, 0.86, 0.40) if on else Color(0.30, 0.36, 0.62), 2.2 if on else 0.25)
		for m in _stars.size():
			_stars[m].scale = Vector3.ONE * (1.22 if m == state.s[0] else 1.0)
		if not instant and state.s != old:
			var n := 0
			for i in 20: n += int(state.s[1]) >> i & 1
			Sfx.play("star", 0.75 + n * 0.055, 0.0, global_position)
			if state.s[0] >= 0:
				Fx.ring(level, to_global(at(state.s[0])) + Vector3(0, 0.2, 0), Color(1, 0.9, 0.5), 2.6, 0.5)

	func move_time() -> float: return 0.22
	func refusal() -> String: return "No free link leads there"
	func say_cell(m: int) -> String: return "the star in row %d, column %d" % [logic().cfg.spots[m] / 5 + 1, logic().cfg.spots[m] % 5 + 1]


class SlabYard extends PadField:
	var _slabs: Array[Node3D] = []

	func _init() -> void:
		cell = 1.9
		word = "PUSH"

	func spot(x: float, y: float) -> Vector3: return Vector3((x - 2.5) * cell, 0, (y - 2.5) * cell)

	func end_of(m: int, s: Array) -> Vector3:
		var b: Array = logic().cfg.slabs[m / 2]
		var i: int = s[m / 2] + (b[2] - 1 if m % 2 else 0)
		return spot(b[0], i) if b[3] else spot(i, b[1])

	func at(m: int) -> Vector3: return end_of(m, state.s) if m < logic().moves() else Vector3.ZERO

	func _scenery() -> void:
		var w := cell * 6
		add_child(Vox.node([[Vector3(0, 0.02, 0), Vector3(w, 0.05, w), Color(0.20, 0.19, 0.27)], [Vector3(0, 0.2, -w / 2 - 0.15), Vector3(w + 0.6, 0.4, 0.3), Props.GREY_D], [Vector3(0, 0.2, w / 2 + 0.15), Vector3(w + 0.6, 0.4, 0.3), Props.GREY_D], [Vector3(-w / 2 - 0.15, 0.2, 0), Vector3(0.3, 0.4, w), Props.GREY_D],
			[Vector3(w / 2 + 0.15, 0.2, -cell * 1.75), Vector3(0.3, 0.4, cell * 2.5), Props.GREY_D], [Vector3(w / 2 + 0.15, 0.2, cell * 1.5), Vector3(0.3, 0.4, cell * 3.0), Props.GREY_D], [Vector3(w / 2 + 0.8, 0.05, -cell * 0.5), Vector3(1.5, 0.1, cell * 0.9), Color(0.35, 1.0, 0.55), true]], 0.03))

	func _load_round(instant: bool) -> void:
		super(instant)
		for n in _slabs:
			n.queue_free()
		_slabs.clear()
		for k in logic().cfg.slabs.size():
			var b: Array = logic().cfg.slabs[k]
			var c := Props.GOLD if k == 0 else Props.who_color("coral" if b[3] else "orange").darkened(0.12 + (k % 3) * 0.10)
			var L: float = b[2] * cell - 0.12
			var size := Vector3(cell - 0.12, 0.26, L) if b[3] else Vector3(L, 0.26, cell - 0.12)
			var bx := [[Vector3(0, 0.15, 0), size, c], [Vector3(0, 0.27, 0), size * Vector3(0.86, 0.4, 0.86), c.lightened(0.12)]]
			for s: float in [-1.0, 1.0]: # arrow heads at both ends
				var e := s * (L * 0.5 - 0.42)
				for t in 3:
					var a := e + s * (t - 1) * 0.16
					var wide := 0.62 - t * 0.2
					bx.append([Vector3(0, 0.34, a) if b[3] else Vector3(a, 0.34, 0), Vector3(wide, 0.05, 0.16) if b[3] else Vector3(0.16, 0.05, wide), Props.CREAM])
			if k == 0:
				bx.append([Vector3(0, 0.36, 0), Vector3(0.5, 0.12, 0.5), Props.GLOW, true])
			var n := Vox.node(bx, 0.03)
			add_child(n)
			Hum.on(n, "loop_slab", 1.0, 6.0, "place")
			_slabs.append(n)

	func _show(_old: Array, instant: bool) -> void:
		for k in _slabs.size():
			var to := (end_of(k * 2, state.s) + end_of(k * 2 + 1, state.s)) * 0.5
			if instant:
				_slabs[k].position = to
			elif _slabs[k].position.distance_to(to) > 0.01:
				glide(_slabs[k], to, 0.26)
				Fx.dust(level, to_global(to), 5)
		for p: Machines.TilePad in pads:
			if p.index < logic().moves():
				p.position = at(p.index)

	func move_time() -> float: return 0.28
	func refusal() -> String: return "Something blocks that slab"
	func say_cell(m: int) -> String:
		var b: Array = logic().cfg.slabs[m / 2]
		var way: String = ["up", "down"][m % 2] if b[3] else ["left", "right"][m % 2]
		return "the %s slab in %s %d, push it %s" % ["gold" if m < 2 else "", "column" if b[3] else "row", (b[0] if b[3] else b[1]) + 1, way]


class DiscStumps extends Machine:
	var _discs: Array[Node3D] = []

	func spot(p: int, h: int) -> Vector3: return Vector3((p - 1) * 5.6, 0.32 + h * 0.36, -3.8)

	func _ready() -> void:
		view_at = global_position + Vector3(0, 1.6, -2)
		var b := []
		for p in 3:
			b.append([spot(p, 0) + Vector3(0, -0.22, 0), Vector3(4.3, 0.24, 3.6), Props.GREY_D])
			b.append([spot(p, 0) + Vector3(0, 1.0, 0), Vector3(0.26, 2.3, 0.26), Props.GOLD])
			body(Vector3(4.2, 2.4, 3.4), spot(p, 0) + Vector3(0, 0.9, 0)).collision_layer = Level.THIN
			var l := Glyphs.label("ABC"[p], 0.8, Props.GOLD)
			l.position = spot(p, 0) + Vector3(0, 2.65, 0)
			add_child(l)
		b.append([spot(2, 0) + Vector3(0, -0.12, 0), Vector3(4.5, 0.1, 3.8), Color(0.35, 1.0, 0.55), true])
		add_child(Vox.node(b, 0.04))

	func _load_round(_instant: bool) -> void:
		for d in _discs:
			d.queue_free()
		_discs.clear()
		for i in logic().cfg.n:
			var w: float = 1.3 + i * 0.62
			var c: Color = Glyphs.COLORS[[4, 2, 0, 3, 1][i]]
			var n := Vox.node([[Vector3.ZERO, Vector3(w, 0.33, w * 0.72), c], [Vector3.ZERO, Vector3(w * 0.72, 0.33, w), c], [Vector3(0, 0.02, 0), Vector3(w * 0.9, 0.35, w * 0.9), c.lightened(0.1)]], 0.05)
			add_child(n)
			_discs.append(n)

	func _place(s: Array, i: int) -> Vector3:
		var h := 0
		for k in range(i + 1, s.size()):
			h += 1 if s[k] == s[i] else 0
		return spot(s[i], h)

	func _show(old: Array, instant: bool) -> void:
		for i in _discs.size():
			var to := _place(state.s, i)
			if instant:
				_discs[i].position = to
			elif old[i] != state.s[i]:
				var a := _discs[i].position
				var t := _discs[i].create_tween()
				t.tween_property(_discs[i], "position", Vector3(a.x, 2.9, a.z), 0.18)
				t.tween_property(_discs[i], "position", Vector3(to.x, 2.9, to.z), 0.24)
				t.tween_property(_discs[i], "position", to, 0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				Sfx.play("whoosh", 1.2, -4.0, global_position)
				get_tree().create_timer(0.56).timeout.connect(func():
					if is_inside_tree():
						Sfx.play("disc", 1.35 - i * 0.12, 0.0, to_global(to)))

	func move_time() -> float: return 0.62
	func refusal() -> String: return "A larger disc can't lie on a smaller one"


class FlowerRings extends Machine:
	const R := 3.3
	const ANGLES := {1: 60, 2: 0, 3: -60, 4: -120, 5: 180, 0: 120}
	const COLORS := [Color(1.0, 0.76, 0.12), Color(0.72, 0.42, 0.98), Color(0.16, 0.90, 0.80)]
	var _beads: Array = [] # node on each of the ten places

	func spot(p: int) -> Vector3:
		if p <= 5:
			var a: float = deg_to_rad(ANGLES[p])
			return Vector3(-R / 2 + cos(a) * R, 0.55, -sin(a) * R)
		var b := deg_to_rad({6: 60, 7: 0, 8: -60, 9: 180}[p])
		return Vector3(R / 2 + cos(b) * R, 0.55, -sin(b) * R)

	func _ready() -> void:
		view_at = global_position + Vector3(0, 0.6, -0.6)
		var b := []
		for side: float in [-1.0, 1.0]:
			var c := Props.who_color("orange" if side < 0 else "coral")
			for i in 30:
				var a := TAU * i / 30.0
				b.append([Vector3(side * R / 2 + cos(a) * R, 0.12 + (0.012 if side > 0 else 0.0) + (i % 2) * 0.005, -sin(a) * R), Vector3(0.62, 0.18, 0.62), c.darkened(0.15 + (i % 2) * 0.12)])
			b.append([Vector3(side * (R / 2 + 0.9), 0.1, 0), Vector3(1.0, 0.2, 1.0), c])
			# the finished picture, small, on a stone at the back
		b.append([Vector3(0, 1.5, -5.6), Vector3(5.2, 3.0, 0.4), Props.GREY_D])
		b.append([Vector3(0, 1.6, -5.36), Vector3(4.7, 2.5, 0.1), Color(0.09, 0.12, 0.20)])
		for p in 10:
			var q := spot(p) * 0.33
			b.append([Vector3(q.x, 1.6 - q.z, -5.28), Vector3(0.40, 0.40, 0.12), COLORS[Puzzles2.Rings.GOAL[p]], true])
		add_child(Vox.node(b, 0.03))
		body(Vector3(5.2, 3, 0.5), Vector3(0, 1.5, -5.6))
		body(Vector3(R * 3 + 0.8, 1.6, R * 2 + 0.8), Vector3(0, 0.8, 0)).collision_layer = Level.THIN
		var l := Node3D.new()
		Glyphs.row(l, ["look", ["GOAL"]], 0.6, Props.GOLD)
		l.position = Vector3(0, 3.35, -5.4)
		add_child(l)

	func _load_round(_instant: bool) -> void:
		for n: Node3D in _beads:
			n.queue_free()
		_beads.clear()
		for p in 10:
			var c: Color = COLORS[state.s[p]]
			var n := Vox.node([[Vector3.ZERO, Vector3(0.62, 0.62, 0.62), c, true], [Vector3(0, -0.12, 0), Vector3(1.05, 0.22, 0.42), c, true], [Vector3(0, -0.12, 0), Vector3(0.42, 0.22, 1.05), c, true]], 0.04)
			n.position = spot(p)
			add_child(n)
			_beads.append(n)

	func _show(old: Array, instant: bool) -> void:
		if instant or old == state.s:
			return
		var m: int = state.get("m", -1)
		if m < 0 or logic().step(old, m) != state.s: # start over: just rebuild
			_load_round(true)
			return
		var ring: Array = Puzzles2.Rings.LEFT if m < 2 else Puzzles2.Rings.RIGHT
		var was := _beads.duplicate()
		for k in 6:
			var to: int = ring[(k + (1 if m % 2 == 0 else 5)) % 6]
			_beads[to] = was[ring[k]]
			glide(_beads[to], spot(to), 0.34)
		Sfx.play("ring", 1.0 if m < 2 else 1.15, 0.0, global_position)

	func press(who: String, m: int) -> void:
		state["m"] = m
		super(who, m)

	func _advance(n: Array) -> void:
		busy = move_time()
		var patch := {"s": n, "m": state.get("m", -1)}
		if logic().won(n):
			patch.won = state.round + 1
		level.set_state(id, patch)

	func move_time() -> float: return 0.38


class GolemMap extends Machine:
	const CELL := 1.62
	const TURN := 0.30
	var _map: Node3D
	var _golem: Node3D
	var _slots: Array = []
	var _times: Label3D
	var _run := 0

	func cell(c: Vector2i, y := 0.0) -> Vector3: return Vector3((c.x - 3) * CELL, y, (c.y - 2) * CELL - 3.2)
	func slot(i: int) -> Vector3: return Vector3((i - 2.5) * 1.75, 0, 2.9)

	func _ready() -> void:
		view_at = global_position + Vector3(0, 0.6, -0.9)
		_map = Node3D.new()
		add_child(_map)
		body(Vector3(CELL * 7 + 0.4, 4, CELL * 5 + 0.4), cell(Vector2i(3, 2), 2.0)).collision_layer = Level.THIN
		_golem = Vox.node([[Vector3(0, 0.55, 0), Vector3(0.72, 0.62, 0.52), Props.GREY], [Vector3(0, 1.08, 0.04), Vector3(0.54, 0.46, 0.50), Props.GREY.lightened(0.1)], [Vector3(-0.13, 1.12, 0.30), Vector3(0.12, 0.14, 0.06), Props.GLOW, true], [Vector3(0.13, 1.12, 0.30), Vector3(0.12, 0.14, 0.06), Props.GLOW, true], [Vector3(-0.50, 0.55, 0.05), Vector3(0.24, 0.60, 0.30), Props.GREY_D], [Vector3(0.50, 0.55, 0.05), Vector3(0.24, 0.60, 0.30), Props.GREY_D], [Vector3(-0.2, 0.13, 0), Vector3(0.26, 0.28, 0.36), Props.GREY_D], [Vector3(0.2, 0.13, 0), Vector3(0.26, 0.28, 0.36), Props.GREY_D], [Vector3(0, 0.58, 0.28), Vector3(0.24, 0.24, 0.06), Color(0.35, 0.85, 1.0), true], [Vector3(0.1, 1.36, -0.02), Vector3(0.3, 0.12, 0.3), Props.LEAF]], 0.04)
		add_child(_golem)
		var b := []
		for i in 6:
			b.append([slot(i) + Vector3(0, 0.42, 0), Vector3(1.3, 0.84, 0.7), Props.GREY])
			b.append([slot(i) + Vector3(0, 0.88, 0), Vector3(1.4, 0.10, 0.8), Props.who_color("orange" if i % 2 == 0 else "coral")])
			var f := Node3D.new()
			f.position = slot(i) + Vector3(0, 0.98, 0)
			add_child(f)
			_slots.append(f)
			body(Vector3(1.3, 1.0, 0.7), slot(i) + Vector3(0, 0.5, 0))
		add_child(Vox.node(b, 0.04))
		_times = Glyphs.label("", 0.6, Props.GOLD)
		_times.position = slot(0) + Vector3(-1.9, 1.3, 0)
		add_child(_times)

	## Arrow lying on the plate: 0 ahead, 1 turn left, 2 turn right.
	static func sign_(c: int) -> Array:
		var g := Color(0.55, 1.0, 0.70) if c == 0 else Color(1.0, 0.86, 0.40)
		if c == 0:
			return [[Vector3(0, 0, 0.10), Vector3(0.18, 0.08, 0.40), g, true], [Vector3(0, 0, -0.14), Vector3(0.58, 0.08, 0.14), g, true], [Vector3(0, 0, -0.26), Vector3(0.32, 0.08, 0.14), g, true]]
		var s := -1.0 if c == 1 else 1.0
		return [[Vector3(-s * 0.12, 0, 0.14), Vector3(0.18, 0.08, 0.40), g, true], [Vector3(s * 0.04, 0, -0.08), Vector3(0.44, 0.08, 0.16), g, true], [Vector3(s * 0.26, 0, -0.08), Vector3(0.14, 0.08, 0.52), g, true], [Vector3(s * 0.38, 0, -0.08), Vector3(0.12, 0.08, 0.26), g, true]]

	func _load_round(_instant: bool) -> void:
		clear(_map)
		var c: Dictionary = logic().cfg
		var b := []
		for x in 7:
			for y in 5:
				b.append([cell(Vector2i(x, y), 0.04), Vector3(CELL - 0.05, 0.1, CELL - 0.05), Color(0.46, 0.42, 0.52).darkened(((x + y) % 2) * 0.16)])
		for q: Vector2i in c.blocks:
			b.append([cell(q, 0.55), Vector3(CELL - 0.2, 1.1, CELL - 0.2), Props.GREY_D])
			b.append([cell(q, 1.2), Vector3(0.7, 0.4, 0.7), Color(0.40, 0.75, 1.0), true])
		b.append([cell(c.goal, 0.12), Vector3(CELL - 0.2, 0.1, CELL - 0.2), Color(0.35, 1.0, 0.55), true])
		b.append([cell(c.from, 0.11), Vector3(CELL - 0.5, 0.08, CELL - 0.5), Props.GOLD])
		_map.add_child(Vox.node(b, 0.03))
		_times.text = "x%d" % c.loops
		_pose(c.from, c.dir, 0.0)

	func _yaw(d: int) -> float: return [PI / 2, 0.0, -PI / 2, PI][d]

	func _pose(c: Vector2i, d: int, time: float) -> void:
		if time <= 0.0:
			_golem.position = cell(c, 0.1)
			_golem.rotation.y = _yaw(d)

	func _show(old: Array, instant: bool) -> void:
		var n: int = logic().cfg.n
		for i in 6:
			var v: int = state.s[i] if i < n else -1
			if _slots[i].get_meta("v", -2) != v:
				_slots[i].set_meta("v", v)
				clear(_slots[i])
				if v >= 0:
					_slots[i].add_child(Vox.node(sign_(v), 0.0))
		if not instant and state.s[n] != old[n]:
			_play((logic() as Puzzles2.Golem).run(state.s.slice(0, n)))
		elif not instant:
			Sfx.play("dial", 1.0, 0.0, global_position)

	func _play(path: Array) -> void:
		_run += 1
		var mine := _run
		_pose(path[0][0], path[0][1], 0.0)
		for i in range(1, path.size()):
			var t := _golem.create_tween().set_parallel()
			var to := cell(path[i][0], 0.1)
			var turn := _golem.rotation.y + angle_difference(_golem.rotation.y, _yaw(path[i][1]))
			if path[i][2]: # bump
				var d: Vector2i = Puzzles2.Golem.DIRS[path[i][1]]
				t.tween_property(_golem, "position", to + Vector3(d.x, 0, d.y) * 0.4, TURN * 0.4)
			else:
				t.tween_property(_golem, "position", to, TURN * 0.9)
			t.tween_property(_golem, "rotation:y", turn, TURN * 0.8)
			Sfx.play("golem", randf_range(0.9, 1.1), 0.0, _golem.global_position)
			await get_tree().create_timer(TURN).timeout
			if mine != _run or not is_inside_tree():
				return
		if not logic().won(state.s):
			Sfx.play("wrong", 0.9, 0.0, _golem.global_position)
			Fx.dust(level, _golem.global_position, 12)
			await get_tree().create_timer(0.5).timeout
			if mine == _run and is_inside_tree():
				_pose(logic().cfg.from, logic().cfg.dir, 0.0)

	func move_time() -> float:
		var n: int = logic().cfg.n
		return (logic() as Puzzles2.Golem).run(state.s.slice(0, n)).size() * TURN + 0.6 if running else 0.12
	var running := false

	func press(who: String, m: int) -> void:
		running = m >= logic().cfg.n
		super(who, logic().cfg.n if m == 99 else m)

	func can(who: String, m: int) -> bool:
		return super(who, m) and (m == 99 or m < logic().cfg.n)


class StoneField extends Machine:
	## Stepping stones over water. 0 unknown, 1 stood on, 2 known to be loose.
	const CELL := 2.0
	const DOWN := -1.62 ## there a loose stone lies in the end, just under the water
	var _nodes: Array[Node3D] = []
	var _tags: Array[Label3D] = []

	func begin(r: Array) -> Machine:
		rounds = r
		var a := []
		a.resize(r[0].cfg.w * r[0].cfg.h)
		a.fill(0)
		state = {"round": 0, "s": a}
		set_meta("first", state.duplicate(true))
		return self

	func f() -> Puzzles2.Stones: return rounds[0]
	func at(m: int) -> Vector3: return Vector3((m % f().cfg.w + 0.5) * CELL, 0, (m / f().cfg.w + 0.5) * CELL)
	func owner_of(m: int) -> String: return Puzzles2.checker(m, f().cfg.w)

	func cell_of(p: Vector3) -> int:
		var q := to_local(p)
		var x := floori(q.x / CELL)
		var z := floori(q.z / CELL)
		return z * f().cfg.w + x if x >= 0 and z >= 0 and x < f().cfg.w and z < f().cfg.h else -1

	func _ready() -> void:
		for m in f().cfg.w * f().cfg.h:
			var c := Props.who_color(owner_of(m))
			var n := Node3D.new()
			n.position = at(m)
			n.add_child(Vox.node([[Vector3(0, -0.45, 0), Vector3(1.72, 0.9, 1.72), Props.GREY.darkened((m * 7 % 5) * 0.03)], [Vector3(0, 0.02, 0), Vector3(1.5, 0.06, 1.5), c.darkened(0.25)], [Vector3(0, 0.05, 0), Vector3(1.24, 0.04, 1.24), Props.GREY.lightened(0.12)]], 0.05))
			add_child(n)
			_nodes.append(n)
			if f().cfg.loose[m] == 0:
				body(Vector3(1.86, 0.9, 1.86), at(m) + Vector3(0, -0.45, 0))
			var l := Glyphs.label("", 0.85, c.lightened(0.45))
			l.position = at(m) + Vector3(0, 0.62, 0)
			add_child(l)
			_tags.append(l)

	func host_tick(_d: float) -> void:
		for p: Player in level.players.values():
			var m := cell_of(p.global_position)
			if m < 0 or state.s[m] != 0:
				continue
			var y := p.global_position.y - global_position.y
			var v := 0
			if f().cfg.loose[m] == 0 and p.grounded() and absf(y) < 0.2:
				v = 1
			elif f().cfg.loose[m] == 1 and y < -0.25:
				v = 2
			if v > 0:
				var s: Array = state.s.duplicate()
				s[m] = v
				level.set_state(id, {"s": s})

	func can(_w: String, _m: int) -> bool: return false
	func press(_w: String, _m: int) -> void: pass

	func _show(old: Array, instant: bool) -> void:
		for m in _nodes.size():
			if instant:
				_nodes[m].position.y = DOWN if state.s[m] == 2 else 0.0
			elif old[m] != state.s[m]:
				if state.s[m] == 1:
					Sfx.play("stone_on", 0.9 + f().number(m) * 0.07, 0.0, to_global(at(m)))
					Fx.ring(level, to_global(at(m)) + Vector3(0, 0.1, 0), Props.who_color(owner_of(m)), 1.8, 0.35)
				else:
					Sfx.play("sink", 1.0, 0.0, to_global(at(m)))
		_text()

	## A loose stone gives way under whoever steps on it, goes down below their feet and stays under water.
	func _process(delta: float) -> void:
		for m in _nodes.size():
			if f().cfg.loose[m] == 0:
				continue
			var low := DOWN if state.s[m] == 2 else 0.0
			for p: Player in level.players.values():
				if cell_of(p.global_position) == m:
					low = minf(low, maxf(p.global_position.y - global_position.y, DOWN))
			var n := _nodes[m]
			n.position.y = low if low < n.position.y else move_toward(n.position.y, low, delta * 2.0)
			n.rotation.z = smoothstep(0.7, 1.5, -n.position.y) * (0.24 if m % 2 else -0.24)

	func _text() -> void:
		for m in _tags.size():
			var mine: bool = owner_of(m) == level.active or level.ai != ""
			_tags[m].text = "" if state.s[m] == 0 else ("X" if state.s[m] == 2 else (str(f().number(m)) if mine else "?"))
			_tags[m].modulate = Color(1.0, 0.45, 0.40) if state.s[m] == 2 else (Props.who_color(owner_of(m)).lightened(0.45) if mine else Color(0.7, 0.7, 0.78))
