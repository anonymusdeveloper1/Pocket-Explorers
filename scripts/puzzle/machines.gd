class_name Machines
## Visible forms of the puzzle rules in Puzzles. All positions are local.


static func belt(from: Vector3, to: Vector3) -> Array:
	var b := []
	var d := to - from
	var n := maxi(1, int(d.length() / 0.55))
	var along_x := absf(d.x) > absf(d.z)
	for i in n:
		var p := from + d * ((i + 0.5) / n)
		b.append([p + Vector3(0, 0.36, 0), Vector3(0.42, 0.16, 0.9) if along_x else Vector3(0.9, 0.16, 0.42), Props.GREY_D])
	var c := (from + to) * 0.5
	for s: float in [-1.0, 1.0]:
		var o := Vector3(0, 0, s * 0.55) if along_x else Vector3(s * 0.55, 0, 0)
		var size := Vector3(absf(d.x), 0.26, 0.14) if along_x else Vector3(0.14, 0.26, absf(d.z))
		b.append([c + o + Vector3(0, 0.40, 0), size, Props.GOLD])
		b.append([c + o * 0.8 + Vector3(0, 0.15, 0), size * Vector3(0.9 if along_x else 1.0, 1.1, 1.0 if along_x else 0.9), Props.GREY])
	return b


class Sidings extends Machine:
	var _crates: Array[Node3D] = []

	func _ready() -> void:
		view_at = global_position + Vector3(0.6, 1.0, -2)
		var b: Array = Machines.belt(Vector3(-9.6, 0, -1), Vector3(11.0, 0, -1)) + Machines.belt(Vector3(1.2, 0, -3.4), Vector3(5.4, 0, -3.4)) + Machines.belt(Vector3(1.2, 0, -5.8), Vector3(4.2, 0, -5.8)) + Machines.belt(Vector3(0.6, 0, -6.4), Vector3(0.6, 0, -1.6))
		add_child(Vox.node(b, 0.02))
		body(Vector3(20.6, 0.6, 1.2), Vector3(0.7, 0.3, -1))
		for l: Array in [["A", Vector3(5.9, 1.0, -3.4)], ["B", Vector3(4.7, 1.0, -5.8)], ["EXIT", Vector3(11.4, 1.3, -1)]]:
			var t := Node3D.new()
			Glyphs.row(t, ["flag", ["EXIT"]] if l[0] == "EXIT" else [[l[0]]], 0.78, Props.GOLD)
			t.position = l[1]
			add_child(t)

	func _load_round(_instant: bool) -> void:
		for c in _crates:
			c.queue_free()
		_crates.clear()
		for k in Puzzles.Stacks.N:
			var g: int = logic().cfg.glyph[k]
			var n := Node3D.new()
			n.add_child(Vox.node([[Vector3.ZERO, Vector3(0.86, 0.80, 0.86), Glyphs.COLORS[g].darkened(0.45)]], 0.06))
			for r in 2:
				var f := Glyphs.node(g, 0.58, 0.06)
				f.rotation.x = -PI / 2 if r else 0.0
				f.position = Vector3(0, 0.43, 0) if r else Vector3(0, 0, 0.46)
				n.add_child(f)
			add_child(n)
			_crates.append(n)

	func spot(k: int, s: Array) -> Vector3:
		var at: int = logic().cfg.arrive.find(k)
		if at >= s[0]:
			return Vector3(-0.9 - (at - s[0]) * 1.12, 0.86, -1)
		for w in 2:
			var l := Puzzles.Stacks.siding(s, w)
			var j := l.find(k)
			if j >= 0:
				return Vector3(2.0 + (Puzzles.Stacks.CAPS[w] - 1 - j) * 1.12, 0.86, -3.4 if w == 0 else -5.8)
		return Vector3(9.9 - k * 1.12, 0.86, -1)

	func _show(_old: Array, instant: bool) -> void:
		for k in _crates.size():
			var to := spot(k, state.s)
			if instant:
				_crates[k].position = to
			elif _crates[k].position.distance_to(to) > 0.01:
				glide(_crates[k], to, 0.42)
		if not instant:
			Sfx.play("crate", 1.0, 0.0, global_position)

	func move_time() -> float: return 0.45
	func refusal() -> String: return "Wrong crate for the exit, or that siding is full"


class Dials extends Machine:
	const STEP := 3.3
	var _hands: Array[Node3D] = []
	var _lamps: Array[MeshInstance3D] = []
	var _marks: Array[Node3D] = []

	func spot(i: int) -> Vector3: return Vector3((i - 2.5) * STEP, 0, -3.6)

	func _ready() -> void:
		view_at = global_position + Vector3(0, 1.6, -2)
		for i in Puzzles.Gears.N:
			var c := Props.who_color("orange" if i % 2 == 0 else "coral")
			var face := Node3D.new()
			face.position = spot(i) + Vector3(0, 1.45, 0)
			face.rotation.x = -0.35
			add_child(face)
			var b := [[Vector3(0, 0, -0.12), Vector3(1.7, 1.7, 0.22), c.darkened(0.25)]]
			for t in 12:
				var a := TAU * t / 12.0
				b.append([Vector3(cos(a), sin(a), 0) * 1.14 + Vector3(0, 0, -0.1), Vector3(0.40, 0.40, 0.26), c.darkened(0.05 if t % 2 else 0.18)])
			b.append([Vector3(0, 0, 0.02), Vector3(1.35, 1.35, 0.08), Color(0.10, 0.16, 0.22)])
			face.add_child(Vox.node(b, 0.03))
			var hand := Node3D.new()
			hand.position.z = 0.12
			hand.add_child(Vox.node([[Vector3(0, 0.27, 0), Vector3(0.18, 0.74, 0.10), Color(1, 0.95, 0.82)], [Vector3.ZERO, Vector3(0.30, 0.30, 0.14), Props.GOLD]], 0.02))
			face.add_child(hand)
			_hands.append(hand)
			var mark := Node3D.new()
			mark.position.z = 0.10
			mark.add_child(Vox.node([[Vector3(0, 0.82, 0), Vector3(0.34, 0.22, 0.12), Color(0.35, 1.0, 0.55), true]], 0.0))
			face.add_child(mark)
			_marks.append(mark)
			var lamp := Vox.node([[Vector3.ZERO, Vector3(0.24, 0.24, 0.24), Color.WHITE]], 0.02)
			lamp.position = spot(i) + Vector3(0, 2.95, -0.4)
			add_child(lamp)
			_lamps.append(lamp)
			var n := Glyphs.label(str(i + 1), 0.6, c.lightened(0.4))
			n.position = spot(i) + Vector3(0.75, 2.85, -0.3)
			add_child(n)
			add_child(Vox.node([[spot(i) + Vector3(0, 0.4, -0.35), Vector3(0.6, 0.8, 0.5), Props.GREY_D]], 0.04))
			body(Vector3(2.2, 2.4, 0.7), spot(i) + Vector3(0, 1.2, -0.2))

	func _load_round(_instant: bool) -> void:
		for i in _marks.size():
			_marks[i].rotation.z = -PI / 2 * logic().cfg.goal[i]

	func _show(old: Array, instant: bool) -> void:
		for i in _hands.size():
			var to: float = -PI / 2 * state.s[i]
			if instant:
				_hands[i].rotation.z = to
			elif old[i] != state.s[i]:
				_hands[i].rotation.z = -PI / 2 * old[i]
				var goal := _hands[i].rotation.z - PI / 2 * posmod(state.s[i] - old[i], 4)
				_hands[i].create_tween().tween_property(_hands[i], "rotation:z", goal, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var ok: bool = state.s[i] == logic().cfg.goal[i]
			if not instant and i == 0:
				Sfx.play("dial", 1.0, 0.0, global_position)
			_lamps[i].material_override = Vox.glow(Color(0.35, 1.0, 0.55) if ok else Color(0.45, 0.20, 0.20), 2.0 if ok else 0.3)

	func move_time() -> float: return 0.38

	static func lines(g: Puzzles.Gears, who: String) -> Array:
		var out := []
		for i in Puzzles.Gears.N:
			if (i % 2 == 0) == (who == "coral"): # each explorer knows the other's dials
				var l: Array = g.cfg.links[i].slice(1).map(func(v): return str(v + 1))
				out.append(["Dial %d also turns %s" % [i + 1, " and ".join(l)]])
		return out


class MirrorField extends Machine:
	const CELL := 1.9
	var _plates: Array[Node3D] = []
	var _beam: MeshInstance3D
	var _scene: Node3D
	var _gems: Array = []
	var _lit := 0

	func at(c: Vector2i, y := 0.0) -> Vector3: return Vector3((c.x + 0.5) * CELL, y, (c.y + 0.5) * CELL)

	func _ready() -> void:
		view_at = global_position + Vector3(4.5 * CELL, 0, 3.4 * CELL)
		_scene = Node3D.new()
		add_child(_scene)
		_beam = MeshInstance3D.new()
		_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_beam)

	func _load_round(_instant: bool) -> void:
		clear(_scene)
		_plates.clear()
		_gems.clear()
		var l := logic() as Puzzles.Mirrors
		_scene.add_child(_put(Vox.node([[Vector3(0, 0.4, 0), Vector3(1.3, 2.4, 1.3), Props.GREY], [Vector3(0.4, 1.0, 0), Vector3(0.7, 0.7, 0.7), Props.GOLD], [Vector3(0.62, 1.0, 0), Vector3(0.4, 0.4, 0.4), Props.GLOW, true]], 0.05), at(Vector2i(-1, l.cfg.row))))
		for i in l.cfg.mirrors.size():
			var c := Props.who_color("orange" if i % 2 == 0 else "coral")
			_scene.add_child(_put(Vox.node([[Vector3(0, -0.1, 0), Vector3(1.0, 1.0, 1.0), Props.GREY], [Vector3(0, 0.44, 0), Vector3(1.1, 0.14, 1.1), c]], 0.05), at(l.cfg.mirrors[i])))
			var n := Node3D.new()
			n.position = at(l.cfg.mirrors[i], 1.0)
			var tilt := Node3D.new()
			tilt.add_child(Vox.node([[Vector3.ZERO, Vector3(1.55, 0.95, 0.10), Props.GOLD], [Vector3(0, 0, 0), Vector3(1.34, 0.76, 0.16), Color(0.62, 0.90, 1.0), true]], 0.02))
			n.add_child(tilt)
			_scene.add_child(n)
			_plates.append(n)
			var num := Glyphs.label(str(i + 1), 0.5, c.lightened(0.45))
			num.position = at(l.cfg.mirrors[i], 1.70) + Vector3(0, 0, 0.3) # close to its own mirror: higher up it would stand on the one behind
			num.no_depth_test = true # also behind the lamp house
			_scene.add_child(num)
		for c in l.cfg.crystals:
			_scene.add_child(_put(Vox.node([[Vector3(0, -0.2, 0), Vector3(0.7, 0.9, 0.7), Props.GREY_D]], 0.04), at(c)))
			var g := Vox.node([[Vector3.ZERO, Vector3(0.44, 0.9, 0.44), Color.WHITE], [Vector3.ZERO, Vector3(0.66, 0.5, 0.66), Color.WHITE]], 0.02)
			g.position = at(c, 1.0)
			_scene.add_child(g)
			_gems.append([g, c])
		_scene.add_child(_put(Vox.node([[Vector3(0, 0.0, 0), Vector3(1.4, 1.2, 1.4), Color(0.86, 0.22, 0.22)], [Vector3(0, 0.62, 0), Vector3(1.5, 0.16, 1.5), Color.WHITE], [Vector3(0, 2.0, 0), Vector3(1.5, 0.2, 1.5), Color(0.86, 0.22, 0.22)], [Vector3(0, 2.3, 0), Vector3(0.8, 0.4, 0.8), Color(0.86, 0.22, 0.22)]], 0.05), at(l.cfg.prism)))
		var pr := Vox.node([[Vector3.ZERO, Vector3(0.8, 1.0, 0.8), Color.WHITE]], 0.06)
		pr.position = at(l.cfg.prism, 1.2)
		_scene.add_child(pr)
		_gems.append([pr, l.cfg.prism])

	func _put(n: Node3D, p: Vector3) -> Node3D:
		n.position = p
		return n

	func _show(old: Array, instant: bool) -> void:
		for i in _plates.size():
			var k: int = state.s[i]
			var yaw: float = [PI / 4, -PI / 4, 0.0][k]
			var lie := Vector3(-PI / 2 if k == 2 else 0.0, 0, 0)
			var tilt := _plates[i].get_child(0) as Node3D
			if instant or old[i] == k:
				_plates[i].rotation.y = yaw
				tilt.rotation = lie
				tilt.position.y = -0.42 if k == 2 else 0.0
			else:
				var t := _plates[i].create_tween().set_parallel()
				t.tween_property(_plates[i], "rotation:y", yaw, 0.22)
				t.tween_property(tilt, "rotation", lie, 0.22)
				t.tween_property(tilt, "position:y", -0.42 if k == 2 else 0.0, 0.22)
		var path := (logic() as Puzzles.Mirrors).trace(state.s)
		var b := []
		var from := at(Vector2i(-1, logic().cfg.row), 1.0)
		for c: Vector2i in path:
			var to := at(c, 1.0)
			var d := (to - from).abs()
			b.append([(from + to) * 0.5, Vector3(d.x + 0.14, 0.14, d.z + 0.14), Color(1.0, 0.88, 0.42), true])
			from = to
		_beam.mesh = Vox.mesh(b, 0.0)
		for g: Array in _gems:
			var on := path.has(g[1])
			(g[0] as MeshInstance3D).material_override = Vox.glow(Color(0.40, 1.0, 0.75) if on else Color(0.45, 0.50, 0.70), 2.4 if on else 0.15)
		if not instant:
			Sfx.play("mirror", 1.0, 0.0, global_position + Vector3(8, 0, 6))
			if logic().cfg.crystals.filter(func(c): return path.has(c)).size() > _lit:
				Sfx.play("beam", 1.0, 0.0, global_position + Vector3(8, 0, 6))
		_lit = logic().cfg.crystals.filter(func(c): return path.has(c)).size()

	func move_time() -> float: return 0.24


class CipherWall extends Machine:
	var _flash: Node3D
	var _faces: Array[Node3D] = []

	class Round extends Logic:
		static func from(r: Dictionary) -> Round:
			var x := Round.new()
			x.cfg = r
			return x
		func start() -> Array:
			var a := []
			for v in cfg.answer:
				a.append((v + 2) % 5)
			return a + [0]
		func moves() -> int: return cfg.answer.size() + 1
		func who(m: int) -> String: return "" if m >= cfg.answer.size() else ("orange" if m % 2 == 0 else "coral")
		func step(s: Array, m: int) -> Array:
			var r := s.duplicate()
			if m == cfg.answer.size() or m == 99:
				r[-1] = 1
			elif m < cfg.answer.size():
				r[m] = (r[m] + 1) % 5
				r[-1] = 0
			return r
		func won(s: Array) -> bool: return s[-1] == 1 and s.slice(0, -1) == cfg.answer
		func solve(f: Array, _c := 0, _b: Array = []) -> Array:
			var out := []
			for i in cfg.answer.size():
				for k in posmod(cfg.answer[i] - f[i], 5):
					out.append(i)
			return out + [cfg.answer.size()]

	func slot(i: int) -> Vector3: return Vector3((i - 2) * 1.9, 0, -0.9)

	func can(who: String, m: int) -> bool:
		return super(who, m) and (m == 99 or m < logic().cfg.answer.size())

	func _ready() -> void:
		view_at = global_position + Vector3(0, 2.3, -1)
		var b := [[Vector3(0, 2.0, -4.2), Vector3(10.5, 4.0, 0.7), Props.GREY], [Vector3(0, 4.1, -4.2), Vector3(11, 0.4, 1.0), Props.CREAM], [Vector3(0, 2.5, -3.8), Vector3(9.4, 2.0, 0.12), Color(0.08, 0.13, 0.20)]]
		for i in 5:
			b.append([slot(i) + Vector3(0, 0.72, 0), Vector3(1.5, 1.44, 0.5), Props.GREY])
			b.append([slot(i) + Vector3(0, 1.48, 0), Vector3(1.6, 0.18, 0.6), Props.who_color("orange" if i % 2 == 0 else "coral")])
			b.append([slot(i) + Vector3(0, 0.75, 0.27), Vector3(1.15, 1.15, 0.08), Color(0.10, 0.16, 0.22)])
			body(Vector3(1.6, 1.6, 0.6), slot(i) + Vector3(0, 0.8, 0))
			var f := Node3D.new()
			f.position = slot(i) + Vector3(0, 0.75, 0.35)
			add_child(f)
			_faces.append(f)
		add_child(Vox.node(b, 0.05))
		body(Vector3(10.5, 4, 0.8), Vector3(0, 2, -4.2))
		_flash = Node3D.new()
		_flash.position = Vector3(0, 2.5, -3.7)
		add_child(_flash)

	func _load_round(_instant: bool) -> void:
		clear(_flash)
		var f: Array = logic().cfg.flash
		var seen: bool = level.active == "orange"
		for i in f.size():
			var x := slot(i).x # each one above the window it belongs to
			var n: Node3D = Glyphs.node(f[i], 1.2, 0.1) if seen else Glyphs.label("?", 1.4, Color(0.45, 0.60, 0.75))
			n.position = Vector3(x, 0, 0.12)
			_flash.add_child(n)
			n.scale = Vector3.ONE * 0.01
			if seen:
				get_tree().create_timer(i * 0.25).timeout.connect(func(): Sfx.play("flash", 0.8 + f[i] * 0.12))
			n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.3).set_delay(i * 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _show(old: Array, instant: bool) -> void:
		for i in 5:
			var k: int = state.s[i] if i < state.s.size() - 1 else -1
			if _faces[i].get_meta("k", -2) != k:
				_faces[i].set_meta("k", k)
				clear(_faces[i])
				if k >= 0:
					_faces[i].add_child(Glyphs.node(k, 0.85))
					if not instant:
						Sfx.play("dial", 1.0, 0.0, global_position)
		if not instant and state.s[-1] == 1 and old[-1] == 0 and not logic().won(state.s):
			Sfx.play("wrong", 1.0, 0.0, global_position)
			level.shake(0.15)
			level.toast.emit("The beacon stays dark. Check the table and the rule")

	func move_time() -> float: return 0.12 if state.s[-1] == 0 else 0.9


class Tanks extends Machine:
	const UNIT := 0.36
	var _water: Array[MeshInstance3D] = []
	var _labels: Array[Node3D] = [] ## its letter, how much is in it, and a tick when that is right
	var _scene: Node3D

	func spot(i: int) -> Vector3: return Vector3((i - 1) * 6.0, 0, -4.4)

	func _ready() -> void:
		view_at = global_position + Vector3(0, 2.6, -2.4)
		_scene = Node3D.new()
		add_child(_scene)
		for i in 3:
			body(Vector3(2.8, 4, 2.4), spot(i) + Vector3(0, 2, 0)).collision_layer = Level.THIN # the camera sees through glass

	func _load_round(_instant: bool) -> void:
		clear(_scene)
		_water.clear()
		_labels.clear()
		var c: Dictionary = logic().cfg
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color(0.75, 0.92, 1.0, 0.16)
		glass.roughness = 0.1
		for i in 3:
			var h: float = c.caps[i] * UNIT
			var b := [[Vector3(0, 0.15, 0), Vector3(3.0, 0.3, 2.6), Props.GREY_D]]
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					b.append([Vector3(sx * 1.35, 0.3 + h * 0.5, sz * 1.15), Vector3(0.2, h + 0.1, 0.2), Props.GOLD])
			for k in range(1, c.caps[i]): # one notch for every unit
				b.append([Vector3(-1.15, 0.3 + k * UNIT, 1.2), Vector3(0.34 if k % 5 else 0.6, 0.05, 0.06), Props.CREAM])
			b.append([Vector3(0, 0.3 + maxf(c.goal[i], 0.08) * UNIT, 1.22), Vector3(2.9, 0.09, 0.08), Color(0.35, 1.0, 0.55), true])
			var n := Vox.node(b, 0.02)
			n.position = spot(i)
			_scene.add_child(n)
			var g := MeshInstance3D.new()
			var gm := BoxMesh.new()
			gm.size = Vector3(2.6, h, 2.2)
			g.mesh = gm
			g.material_override = glass
			g.position = spot(i) + Vector3(0, 0.3 + h * 0.5, 0)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_scene.add_child(g)
			var w := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(2.45, 1.0, 2.05)
			w.mesh = wm
			w.material_override = Vox.glow(Color(0.10, 0.58, 0.92), 0.35)
			_scene.add_child(w)
			_water.append(w)
			var l := Node3D.new()
			l.position = spot(i) + Vector3(0, h + 0.85, 0.6)
			_scene.add_child(l)
			_labels.append(l)
			var full := Glyphs.label(str(c.caps[i]), 0.42, Props.CREAM) # so much fits in, and so much is asked for
			full.position = spot(i) + Vector3(-1.78, 0.3 + h, 1.3)
			_scene.add_child(full)
			var aim := Glyphs.label(str(c.goal[i]), 0.62, Color(0.50, 1.0, 0.66))
			aim.position = spot(i) + Vector3(1.86, 0.3 + maxf(c.goal[i], 0.08) * UNIT, 1.3)
			_scene.add_child(aim)

	func _level(i: int, v: float) -> void:
		var h := maxf(v * UNIT, 0.02)
		_water[i].scale.y = h
		_water[i].position = spot(i) + Vector3(0, 0.3 + h * 0.5, 0)

	func _show(old: Array, instant: bool) -> void:
		for i in 3:
			var ok: bool = state.s[i] == logic().cfg.goal[i]
			if instant or old.size() != 3 or old[i] != state.s[i]:
				Glyphs.row(_labels[i], [["ABC"[i], Props.GOLD], "waterdrop", [str(state.s[i])]] + (["yes"] if ok else []), 0.72)
			if instant or old.size() != 3:
				_level(i, state.s[i])
			elif old[i] != state.s[i]:
				_water[i].create_tween().tween_method(func(v: float): _level(i, v), float(old[i]), float(state.s[i]), 0.7).set_trans(Tween.TRANS_SINE)
		if not instant:
			Sfx.play("pour", 1.0, 0.0, global_position)

	func move_time() -> float: return 0.72
	func refusal() -> String: return "Nothing can flow: that tank is empty or the other is full"


class Canal extends Machine:
	## Islands are 5 m, channels 5 m. Built together with the terrain.
	const HIGH := 0.72
	const LOW := -0.6
	const LETTERS := "ABCD"
	var _planes: Array = [] # [mesh, basin, raft or null, need, rect]

	static func island(n: int) -> Vector2: return Vector2((n % 4) * 10 + 2.5, -5.5 if n < 4 else 4.5)

	static func ground(t: Terrain, ox: int, l: Logic) -> void:
		for n in 8:
			var c := island(n)
			t.fill(ox + int(c.x - 2.5), int(c.y - 2.5), ox + int(c.x + 2.5), int(c.y + 2.5), 1, "path" if n % 2 else "grass")
		for e: Array in l.cfg.edges:
			if e[2] >= 0 and e[3] == 0:
				var r := rect(e)
				t.fill(ox + int(r.position.x), int(r.position.y), ox + int(r.end.x), int(r.end.y), 0, "stone")

	static func rect(e: Array) -> Rect2:
		var a := island(e[0])
		var b := island(e[1])
		if a.y == b.y:
			return Rect2(a.x + 2.5, a.y - 1.5, 5, 3)
		return Rect2(a.x - 1.5, a.y + 2.5, 3, 5)

	func _ready() -> void:
		view_at = global_position + Vector3(17, 0, 0)
		for e: Array in logic().cfg.edges:
			if e[2] < 0:
				continue
			var r := rect(e)
			var c := Vector3(r.get_center().x, 0, r.get_center().y)
			var along := r.size.x > r.size.y
			var pm := BoxMesh.new()
			pm.size = Vector3(r.size.x, 0.05, r.size.y)
			var w := MeshInstance3D.new()
			w.mesh = pm
			var mat := StandardMaterial3D.new()
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(0.10, 0.62, 0.95, 0.72)
			mat.emission_enabled = true
			mat.emission = Color(0.05, 0.35, 0.60)
			mat.emission_energy_multiplier = 0.4
			w.material_override = mat
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(w)
			w.position = c
			Hum.on(w, "loop_water", 0.0, 1.4)
			var col: Color = Glyphs.COLORS[e[2]]
			var b := []
			for s: float in [-1.0, 1.0]:
				var o := Vector3(0, 0, s * 1.65) if along else Vector3(s * 1.65, 0, 0)
				b.append([c + o + Vector3(0, -0.1, 0), Vector3(5.0, 2.2, 0.3) if along else Vector3(0.3, 2.2, 5.0), Props.GREY])
				b.append([c + o + Vector3(0, 1.06, 0), Vector3(5.0, 0.14, 0.36) if along else Vector3(0.36, 0.14, 5.0), col])
				body(Vector3(5.0, 8, 0.3) if along else Vector3(0.3, 8, 5.0), c + o + Vector3(0, 3, 0)).collision_layer = Level.THIN # much higher than what you see of it
			add_child(Vox.node(b, 0.02))
			var l := Node3D.new() # its letter, up or down, and whether one can go there
			l.position = c + (Vector3(0, 1.75, 1.65) if along else Vector3(1.65, 1.75, 0))
			add_child(l)
			var raft: AnimatableBody3D = null
			if e[3] == 1:
				raft = AnimatableBody3D.new()
				raft.sync_to_physics = false
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = Vector3(4.96, 0.3, 2.9) if along else Vector3(2.9, 0.3, 4.96)
				cs.shape = bs
				raft.add_child(cs)
				var rb := []
				for i in 7:
					var off := (i - 3) * 0.69
					rb.append([Vector3(off, 0, 0) if along else Vector3(0, 0, off), Vector3(0.64, 0.3, 2.7) if along else Vector3(2.7, 0.3, 0.64), Color(0.86, 0.47, 0.20).darkened((i % 2) * 0.12)])
				raft.add_child(Vox.node(rb, 0.04))
				add_child(raft)
				raft.position = c
			_planes.append([w, e[2], raft, e[3], Rect2(r.position + Vector2(global_position.x, 0), r.size), l])
		for n: int in logic().cfg.valves:
			var set_: Array = logic().cfg.valves[n]
			var kn := Knob.new()
			kn.machine = self
			kn.index = n
			kn.label = "TURN"
			kn.caption = " + ".join(set_.map(func(v): return LETTERS[v]))
			for v: int in set_: # the basins it changes, in their colours
				if not kn.picture.is_empty():
					kn.picture.append(["+", Color(1, 0.97, 0.87)])
				kn.picture.append([LETTERS[v], Glyphs.COLORS[v].lightened(0.25)])
			level.add_part(kn, "%s_v%d" % [id, n], Vector3(island(n).x, 1, island(n).y), {}, self)

	func start_state() -> Array: return logic().cfg.levels.duplicate()

	func begin(r: Array) -> Machine:
		rounds = r
		state = {"round": 0, "s": r[0].cfg.levels.duplicate()}
		set_meta("first", state.duplicate(true))
		return self

	func can(_who: String, m: int) -> bool: return m >= 0 and not solved()

	func press(_who: String, m: int) -> void:
		if busy > 0.0:
			return
		busy = 0.9
		var r: Array = state.s.duplicate()
		for b: int in logic().cfg.valves[m]:
			r[b] = 1 - r[b]
		level.set_state(id, {"s": r})

	func host_tick(delta: float) -> void:
		busy = maxf(busy - delta, 0.0)
		_next_tap()

	func _show(old: Array, instant: bool) -> void:
		for p: Array in _planes:
			var y := HIGH if state.s[p[1]] == 1 else LOW
			var open_: bool = state.s[p[1]] == p[3]
			if instant or old[p[1]] != state.s[p[1]]:
				Glyphs.row(p[5], [[LETTERS[p[1]], Glyphs.COLORS[p[1]].lightened(0.25)], "up" if y > 0 else "down", "yes" if open_ else "no"])
			if instant:
				(p[0] as Node3D).position.y = y
				if p[2]:
					(p[2] as Node3D).position.y = y + 0.13
			elif old[p[1]] != state.s[p[1]]:
				glide(p[0], Vector3(p[0].position.x, y, p[0].position.z), 0.85)
				if p[2]:
					glide(p[2], Vector3(p[2].position.x, y + 0.13, p[2].position.z), 0.85)
		if not instant:
			Sfx.play("flood", 1.0, -7.0)

	## Height below which an explorer counts as fallen in, or null outside.
	func fall_line(p: Vector3) -> Variant:
		for q: Array in _planes:
			if (q[4] as Rect2).has_point(Vector2(p.x, p.z)):
				if q[3] == 1:
					return -0.25
				return 0.4 if state.s[q[1]] == 1 else -1.6
		return null


class Scale extends Part:
	## Weights with pips go on top; the sum has to match the number.
	var target := 10
	var extra := Callable() ## water units on this side, if any
	var _pan: Node3D
	var _label: Label3D
	var _was := false

	func _ready() -> void:
		reach = 0.0
		add_child(Vox.node([[Vector3(0, 0.05, 0), Vector3(2.7, 0.10, 2.3), Props.GREY_D]], 0.03))
		_pan = Vox.node([[Vector3(0, 0.16, 0), Vector3(2.5, 0.12, 2.1), Props.GOLD], [Vector3(0, 0.20, 0), Vector3(2.2, 0.10, 1.8), Props.GREY]], 0.03)
		add_child(_pan)
		_label = Glyphs.label("", 0.85)
		_label.position = Vector3(0, 2.25, -0.9)
		add_child(_label)

	func load_ids() -> Array:
		var out := []
		for w: Part in level.parts.values():
			if w is Weight and w.state.at == "scale" and w.state.on == id:
				out.append(w.id)
		out.sort()
		return out

	func sum() -> int:
		var s: int = extra.call() if extra.is_valid() else 0
		for w: String in load_ids():
			s += int((level.parts[w] as Weight).shape.substr(1))
		return s

	func right() -> bool: return sum() == target

	func seat(w: String) -> Vector3:
		var i := load_ids().find(w)
		return global_position + Vector3((i % 3 - 1) * 0.76, 0.26, (i / 3) * 0.78 - 0.4)

	func _process(delta: float) -> void:
		var s := sum()
		_label.text = "%d / %d" % [s, target]
		var ok := s == target
		_label.modulate = Color(0.50, 1.0, 0.68) if ok else (Color(1.0, 0.50, 0.42) if s > target else Color(1, 0.97, 0.87))
		_pan.position.y = lerpf(_pan.position.y, -0.05 * clampf(float(s) / target, 0.0, 1.5), 1.0 - exp(-8.0 * delta))
		if ok and not _was:
			Sfx.play("scale", 1.0, 0.0, global_position)
			Sfx.play("chime", 1.0, -3.0, global_position)
			Fx.sparkle(level, global_position + Vector3.UP, Color(0.5, 1.0, 0.7), 24)
		_was = ok


class Track extends Machine:
	const CELL := 2.4
	var _tiles: Array[Node3D] = []

	func at(m: int) -> Vector3: return Vector3((m % Puzzles.Tiles.W + 0.5) * CELL, 0, (m / Puzzles.Tiles.W + 0.5) * CELL)

	func _ready() -> void:
		view_at = global_position + Vector3(6.0, 0, 5.4)
		for m in Puzzles.Tiles.W * Puzzles.Tiles.H:
			var c := Props.who_color(rounds[0].who(m))
			add_child(_moved(Vox.node([[Vector3(0, 0.03, 0), Vector3(2.34, 0.08, 2.34), c.darkened(0.12)], [Vector3(0, 0.05, 0), Vector3(2.02, 0.09, 2.02), Props.CREAM.darkened(0.22)]], 0.02), at(m)))
			var n := Node3D.new()
			n.position = at(m)
			add_child(n)
			_tiles.append(n)
			var pad := TilePad.new()
			pad.machine = self
			pad.index = m
			level.add_part(pad, "%s_t%d" % [id, m], at(m), {}, self)

	func _moved(n: Node3D, p: Vector3) -> Node3D:
		n.position = p
		return n

	static func rails(kind: int, lit: bool) -> Array:
		var steel := Color(1.0, 0.86, 0.35) if lit else Color(0.62, 0.62, 0.72)
		var b := []
		if kind == 0:
			for i in 4:
				b.append([Vector3((i - 1.5) * 0.6, 0.12, 0), Vector3(0.24, 0.08, 1.15), Props.WOOD_D])
			for s: float in [-0.36, 0.36]:
				b.append([Vector3(0, 0.20, s), Vector3(2.4, 0.10, 0.13), steel, lit])
		else: # joins east and south
			for i in 5:
				var a := (i + 0.5) / 5.0 * PI / 2
				var p := Vector3(1.2 - sin(a) * 1.2, 0.12, 1.2 - cos(a) * 1.2)
				b.append([p, Vector3(0.62, 0.08, 0.62), Props.WOOD_D])
				for r: float in [0.84, 1.56]:
					b.append([Vector3(1.2 - sin(a) * r, 0.20, 1.2 - cos(a) * r), Vector3(0.30, 0.10, 0.30) if r < 1.0 else Vector3(0.50, 0.10, 0.50) * Vector3(1, 1, 1), steel, lit])
		return b

	func _load_round(_instant: bool) -> void:
		for n in find_children("stop*", "", false, false):
			n.queue_free()
		var c: Dictionary = logic().cfg
		for i in c.stops.size():
			var s := Node3D.new()
			s.name = "stop%d" % i
			var p: Vector2i = c.stops[i]
			s.position = at(p.y * Puzzles.Tiles.W + p.x)
			s.add_child(Vox.node([[Vector3(0.95, 0.6, -0.95), Vector3(0.14, 1.2, 0.14), Props.WOOD_D], [Vector3(0.95, 1.35, -0.95), Vector3(0.5, 0.42, 0.16), Props.GLOW, true]], 0.02))
			add_child(s)
		for t: Array in [[-1, c.in], [Puzzles.Tiles.W, c.out]]:
			var s := Node3D.new()
			s.name = "stop_end%d" % t[0]
			s.position = Vector3((t[0] + 0.5) * CELL, 0, (t[1] + 0.5) * CELL)
			s.add_child(Vox.node(rails(0, true) + [[Vector3(0, 0.05, 0), Vector3(2.3, 0.1, 1.6), Props.GOLD]], 0.02))
			var l := Node3D.new()
			Glyphs.row(l, ["play", ["START"]] if t[0] < 0 else ["flag", ["END"]], 0.66, Props.GOLD)
			l.position.y = 1.4
			s.add_child(l)
			add_child(s)

	func _show(old: Array, instant: bool) -> void:
		var lit := (logic() as Puzzles.Tiles).reach(state.s)
		for m in _tiles.size():
			var key := "%d%s" % [logic().cfg.kinds[m], lit.has(m)]
			if _tiles[m].get_meta("key", "") != key:
				_tiles[m].set_meta("key", key)
				clear(_tiles[m])
				_tiles[m].add_child(Vox.node(rails(logic().cfg.kinds[m], lit.has(m)), 0.02))
			var to: float = -PI / 2 * state.s[m]
			if instant or old[m] == state.s[m]:
				_tiles[m].rotation.y = to
			else:
				_tiles[m].rotation.y = to + PI / 2
				_tiles[m].create_tween().tween_property(_tiles[m], "rotation:y", to, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func move_time() -> float: return 0.27


class TilePad extends Knob:
	func _ready() -> void:
		reach = 1.15
		label = "TURN"
		only = machine.rounds[0].who(index)
	func apply(_o: Dictionary, instant: bool) -> void:
		if not instant:
			Sfx.play("tile" if machine is Machines.Track else "button", 1.0, -3.0, global_position)
	func _process(_d: float) -> void: pass


class Railway extends Machine:
	var _cart: Node3D
	var _points: Array[Node3D] = []
	var _signs: Array = []

	class Rules extends Logic:
		var sw: Puzzles.Switches
		var order: Array
		static func from(s: Puzzles.Switches, o: Array) -> Rules:
			var r := Rules.new()
			r.sw = s
			r.order = o
			r.cfg = s.cfg
			return r
		func start() -> Array: return cfg.first + [0, -1, 0] # switches, delivered, last platform, trips
		func moves() -> int: return 4
		func who(m: int) -> String: return "orange" if m == 3 else "coral"
		func step(s: Array, m: int) -> Array:
			var r := s.duplicate()
			if m < 3:
				var b := sw.press(s.slice(0, 3), m)
				for i in 3: r[i] = b[i]
				return r
			var leaf := Puzzles.Switches.leaf(s.slice(0, 3))
			r[4] = leaf
			r[5] += 1
			r[3] = r[3] + 1 if cfg.platforms[order[r[3]]] == leaf else maxi(r[3] - 1, 0)
			return r
		func won(s: Array) -> bool: return s[3] >= order.size()
		func solve(f: Array, _c := 0, _b: Array = []) -> Array:
			if won(f): return []
			return sw.route(f.slice(0, 3), cfg.platforms[order[f[3]]]) + [3] # up to the next delivery

	static func leaf_at(i: int) -> Vector3: return Vector3(19.0, 0, -7.0 + i * 2.0)
	static func fork(depth: int, k: int) -> Vector3: return [Vector3(3, 0, 0), Vector3(8, 0, -4.0 + k * 8.0), Vector3(13, 0, -6.0 + k * 4.0)][depth]

	func path(leaf: int) -> Array:
		return [Vector3(0, 0, 0), fork(0, 0), fork(1, leaf >> 2), fork(2, leaf >> 1), leaf_at(leaf)]

	func _ready() -> void:
		view_at = global_position + Vector3(9.6, 1.0, 0.6)
		var b := []
		for l in 8:
			var p := path(l)
			for i in 4:
				_rail(b, p[i], p[i + 1])
			var st: int = rounds[0].cfg.platforms.find(l)
			b.append([leaf_at(l) + Vector3(0.9, 0.2, 0), Vector3(1.4, 0.4, 1.5), Props.GOLD if st >= 0 else Props.GREY_D])
			if st >= 0:
				var g := Glyphs.node(st, 1.0, 0.14)
				g.position = leaf_at(l) + Vector3(1.2, 1.15, 0)
				add_child(g)
				_signs.append([st, g])
		add_child(Vox.node(b, 0.02))
		for d in 3:
			for k in int(pow(2, d)):
				var arm := Node3D.new()
				arm.position = fork(d, k) + Vector3(0, 0.45, 0)
				arm.add_child(Vox.node([[Vector3(0.55, 0, 0), Vector3(1.1, 0.14, 0.20), Glyphs.COLORS[d], true], [Vector3.ZERO, Vector3(0.4, 0.3, 0.4), Props.GREY_D]], 0.02))
				add_child(arm)
				_points.append(arm)
		_cart = Vox.node([[Vector3(0, 0.55, 0), Vector3(1.2, 0.5, 0.9), Props.GOLD], [Vector3(0, 0.86, 0), Vector3(0.7, 0.4, 0.6), Props.WOOD], [Vector3(-0.4, 0.28, 0.4), Vector3(0.3, 0.3, 0.12), Props.GREY_D], [Vector3(0.4, 0.28, 0.4), Vector3(0.3, 0.3, 0.12), Props.GREY_D]], 0.04)
		add_child(_cart)
		Hum.on(_cart, "loop_rail", 2.0, 9.0)

	func _rail(b: Array, a: Vector3, c: Vector3) -> void:
		var n := maxi(2, int(a.distance_to(c) / 0.55))
		for i in n:
			var p := a.lerp(c, (i + 0.5) / n)
			b.append([p + Vector3(0, 0.07, 0), Vector3(0.30, 0.10, 0.74), Props.WOOD_D.lightened((i % 2) * 0.12)])
			for s: float in [-0.24, 0.24]:
				b.append([p + Vector3(0, 0.15, s), Vector3(0.58, 0.09, 0.10), Color(0.70, 0.70, 0.80)])

	func _show(old: Array, instant: bool) -> void:
		var i := 0
		for d in 3:
			for k in int(pow(2, d)):
				var from := fork(d, k)
				var to: Vector3 = fork(d + 1, k * 2 + state.s[d]) if d < 2 else leaf_at(k * 2 + state.s[2])
				_points[i].rotation.y = -atan2(to.z - from.z, to.x - from.x)
				i += 1
		for s: Array in _signs:
			var at: int = (rounds[0] as Rules).order.find(s[0])
			(s[1] as Node3D).position.y = 1.9 if at < state.s[3] else 1.15
		if not instant and state.s[5] != old[5]:
			var p := path(state.s[4])
			var t := _cart.create_tween()
			for k in range(1, 5):
				t.tween_property(_cart, "position", p[k], 0.42)
			var good: bool = state.s[3] > old[3]
			t.tween_callback(func():
				if good:
					Sfx.play("bell", 0.9 + state.s[3] * 0.05, 0.0, to_global(p[4]))
					Fx.sparkle(level, to_global(p[4]) + Vector3.UP, Props.GOLD, 30)
				else:
					Sfx.play("wrong")
					level.shake(0.15)
					level.toast.emit("Wrong stop! The last parcel comes back too"))
			t.tween_interval(0.3)
			for k in [3, 2, 1, 0]:
				t.tween_property(_cart, "position", p[k], 0.22)

	func move_time() -> float: return 3.0 if busy_trip else 0.15
	var busy_trip := false

	func press(who: String, m: int) -> void:
		busy_trip = m == 3
		super(who, m)


class TwinCarts extends Machine:
	const CELL := 2.4
	const GAP := 15.0
	var land := Vector3.ZERO
	var _carts: Array[AnimatableBody3D] = []
	var _walls: Array = [[], []]

	func platform_n(k: int) -> Node3D: return _carts[k]
	func at(k: int, x: int, y: int) -> Vector3: return Vector3(k * GAP + (x + 0.5) * CELL, 0, (y + 0.5) * CELL)

	func _ready() -> void:
		view_at = global_position + Vector3((0.0 if level.offline or Net.my_character() == "orange" else GAP) + 6, 0, 6.4)
		for k in 2:
			var c := Props.who_color("orange" if k == 0 else "coral")
			var b := []
			for x in 5:
				for y in 5:
					b.append([at(k, x, y) + Vector3(0, -0.55, 0), Vector3(2.3, 0.12, 2.3), Color(0.86, 0.93, 1.0).darkened(((x + y) % 2) * 0.10)])
			for q: Vector2i in rounds[0].cfg.blocks[k]:
				b.append([at(k, q.x, q.y) + Vector3(0, 0.3, 0), Vector3(2.0, 1.7, 2.0), Props.GREY])
				b.append([at(k, q.x, q.y) + Vector3(0, 1.4, 0), Vector3(1.3, 0.8, 1.3), Color(0.62, 0.52, 0.86)])
			var to: Vector2i = rounds[0].cfg.to[k]
			b.append([at(k, to.x, to.y) + Vector3(0, -0.46, 0), Vector3(2.2, 0.1, 2.2), Color(0.35, 1.0, 0.55), true])
			add_child(Vox.node(b, 0.03))
			var cart := AnimatableBody3D.new()
			cart.sync_to_physics = false
			cart.set_meta("platform", "%s#%d" % [id, k])
			cart.collision_layer = Level.THIN # it holds explorers, but its unseen sides are never in the way of the camera
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(CELL, 0.3, CELL)
			cs.shape = bs
			cs.position.y = -0.15
			cart.add_child(cs)
			for w in 4: # 0 east, 1 west, 2 north, 3 south
				var r := CollisionShape3D.new()
				var rb := BoxShape3D.new()
				rb.size = Vector3(0.1, 3, CELL) if w < 2 else Vector3(CELL, 3, 0.1)
				r.shape = rb
				r.position = [Vector3(1.25, 1.5, 0), Vector3(-1.25, 1.5, 0), Vector3(0, 1.5, -1.25), Vector3(0, 1.5, 1.25)][w]
				cart.add_child(r)
				_walls[k].append(r)
			cart.add_child(Vox.node([[Vector3(0, -0.13, 0), Vector3(2.3, 0.26, 2.3), c.darkened(0.1)], [Vector3(0, -0.02, 0), Vector3(1.9, 0.08, 1.9), Props.CREAM.darkened(0.15)], [Vector3(-0.7, -0.38, 0), Vector3(0.5, 0.3, 1.9), Props.GREY_D], [Vector3(0.7, -0.38, 0), Vector3(0.5, 0.3, 1.9), Props.GREY_D]], 0.04))
			add_child(cart)
			Hum.on(cart, "loop_rail", 0.0, 5.0, "thunk")
			_carts.append(cart)
			for j in 2:
				var m := k * 2 + j
				var kn := Knob.new()
				kn.machine = self
				kn.index = m
				kn.small = true
				kn.only = "orange" if k == 0 else "coral"
				kn.label = SlideFerry.NAMES[m]
				kn.way = SlideFerry.WAYS[m]
				level.add_part(kn, "%s_%d" % [id, m], [Vector3(0.95, 0, 0), Vector3(-0.95, 0, 0), Vector3(0, 0, -0.95), Vector3(0, 0, 0.95)][m], {}, cart)

	func press(who: String, m: int) -> void:
		if busy > 0.0:
			return
		var ready_ := true
		var soon := true
		for k in 2:
			var p: Player = level.players["orange" if k == 0 else "coral"]
			var d := p.global_position - _carts[k].global_position
			var on: bool = p.platform_id == "%s#%d" % [id, k] and maxf(absf(d.x), absf(d.z)) < 1.05
			ready_ = ready_ and on
			soon = soon and (on or hops(p, _carts[k], 1.05))
		if not ready_ and soon: # they set off when both stand again
			_queued = [who, m]
			return
		if not ready_:
			if state.s != logic().start():
				busy = 1.0
				level.set_state(id, {"s": logic().start()})
			else:
				level.event.rpc("say", id, "Each explorer boards the cart in their own colour")
			return
		super(who, m)

	func _show(_old: Array, instant: bool) -> void:
		if state.get("won", 0) > 0:
			for p: Player in level.players.values():
				p.safe_point = land
		for k in 2:
			var to := at(k, state.s[k * 2], state.s[k * 2 + 1])
			if instant:
				_carts[k].position = to
				_carts[k].reset_physics_interpolation()
			elif _carts[k].position.distance_to(to) > 0.01:
				glide(_carts[k], to, 0.36)

	func _physics_process(_d: float) -> void:
		for k in 2:
			var f: Vector2i = rounds[0].cfg.from[k]
			var t: Vector2i = rounds[0].cfg.to[k]
			_walls[k][3].disabled = _carts[k].position.distance_to(at(k, f.x, f.y)) < 0.1
			_walls[k][2].disabled = solved() and _carts[k].position.distance_to(at(k, t.x, t.y)) < 0.1

	func move_time() -> float: return 0.40
	func refusal() -> String: return "Both carts are blocked that way"
