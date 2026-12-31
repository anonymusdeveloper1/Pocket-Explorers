class_name TeamMachines
## Visible forms of the puzzles in TeamLogic.


## The floor of lamps. The inlay on every tile shows which lamps it switches, in the colour of whoever may use it.
class LampFloor extends Machines2.PadField:
	const LIT := Color(1.0, 0.84, 0.36)
	var _base: Node3D
	var _lamps: Array = []

	func cols() -> int: return logic().cfg.w

	func _scenery() -> void:
		_base = Node3D.new()
		add_child(_base)
		word = "STEP"
		for p: Knob in pads:
			p.label = word

	func _load_round(instant: bool) -> void:
		super(instant)
		clear(_base)
		_lamps.clear()
		var b := []
		for m in logic().moves():
			b.append_array(tile(logic().who(m), at(m), cell, func(d: Vector2i) -> bool:
				var x: int = m % cols() + d.x
				var y: int = m / cols() + d.y
				return x >= 0 and x < cols() and y >= 0 and y < rows()))
		_base.add_child(Vox.node(b, 0.02))
		for m in logic().moves():
			var n := lamp()
			n.position = at(m)
			_base.add_child(n)
			_lamps.append(n)

	## One tile with its sign: arms toward every lamp that it switches. there: is there a lamp in that direction?
	static func tile(who: String, p: Vector3, size: float, there := func(_d: Vector2i) -> bool: return true) -> Array:
		var c := Props.who_color(who)
		var b := [[p + Vector3(0, 0.03, 0), Vector3(size - 0.06, 0.08, size - 0.06), c.darkened(0.25)], [p + Vector3(0, 0.05, 0), Vector3(size - 0.34, 0.09, size - 0.34), Color(0.24, 0.24, 0.32)], [p + Vector3(0, 0.08, 0), Vector3(1.12, 0.09, 1.12), c]]
		for d: Vector2i in TeamLogic.Lamps.REACH[who]:
			if d != Vector2i.ZERO and there.call(d):
				b.append([p + Vector3(d.x, 0, d.y) * size * 0.36 + Vector3(0, 0.08, 0), Vector3(0.62 if d.x else 0.34, 0.09, 0.62 if d.y else 0.34), c])
		return b

	static func lamp() -> MeshInstance3D:
		return Vox.node([[Vector3(0, 0.135, 0), Vector3(0.80, 0.07, 0.80), Color.WHITE], [Vector3(0, 0.18, 0), Vector3(0.52, 0.05, 0.52), Color.WHITE]], 0.02) # flat, one walks over it

	func _show(old: Array, instant: bool) -> void:
		var up := 0
		for m in _lamps.size():
			var on: bool = state.s[m] == 1
			up += int(on)
			_lamps[m].material_override = Vox.glow(LIT if on else Color(0.17, 0.16, 0.24), 2.1 if on else 0.06)
			if not instant and old[m] != state.s[m]:
				_lamps[m].scale = Vector3(1.15, 0.3, 1.15)
				_lamps[m].create_tween().tween_property(_lamps[m], "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if not instant:
			Sfx.play("mushroom", 0.8 + up * 0.04, 0.0, global_position)

	func move_time() -> float: return 0.18
	func say_cell(m: int) -> String: return "the tile in row %d, place %d" % [m / cols() + 1, m % cols() + 1]


## The smooth floor with the rolling stones. A low rim keeps everybody out of their way. Its four buttons stand in front, each an arrow in the colour of whoever may push.
class StoneFloor extends Machine:
	const CELL := 1.5
	var _base: Node3D
	var _balls: Array[Node3D] = []
	var _gems: Array[Node3D] = []

	func at(c: int) -> Vector3:
		var g: Dictionary = logic().cfg
		return Vector3((c % int(g.w) - (g.w - 1) * 0.5) * CELL, 0, (c / int(g.w) - (g.h - 1) * 0.5) * CELL)

	func move_time() -> float: return 0.62
	func refusal() -> String: return "The stone can't roll that way"

	func _ready() -> void:
		_base = Node3D.new()
		add_child(_base)
		var x := 0.0 # as large as the largest round
		var z := 0.0
		for r: TeamLogic.Stones in rounds:
			x = maxf(x, r.w * CELL)
			z = maxf(z, r.h * CELL)
		var b := [[Vector3(0, -0.02, 0), Vector3(x + 0.5, 0.16, z + 0.5), Color(0.36, 0.30, 0.42)]]
		for side: float in [-1.0, 1.0]:
			for q: Array in [[Vector3(0, 0, side * (z * 0.5 + 0.30)), Vector3(x + 1.0, 0, 0.42)], [Vector3(side * (x * 0.5 + 0.30), 0, 0), Vector3(0.42, 0, z + 0.2)]]:
				b.append([q[0] + Vector3(0, 0.18, 0), q[1] + Vector3(0, 0.40, 0), Color(0.86, 0.82, 0.88)])
				var c: Vector3 = global_position + q[0]
				level.barrier(c.x - q[1].x * 0.5, c.z - q[1].z * 0.5, c.x + q[1].x * 0.5, c.z + q[1].z * 0.5, 0.0) # nobody hops in from a button either
			for other: float in [-1.0, 1.0]:
				b.append([Vector3(side * (x * 0.5 + 0.30), 0.26, other * (z * 0.5 + 0.30)), Vector3(0.62, 0.60, 0.62), Props.GOLD])
		add_child(Vox.node(b, 0.04))

	func _load_round(_instant: bool) -> void:
		clear(_base)
		_balls.clear()
		_gems.clear()
		var g: Dictionary = logic().cfg
		var b := []
		for c in int(g.w) * int(g.h):
			var odd := (c % int(g.w) + c / int(g.w)) % 2 == 1
			b.append([at(c) + Vector3(0, 0.05, 0), Vector3(CELL - 0.04, 0.09, CELL - 0.04), Color(0.80, 0.77, 0.86) if odd else Color(0.70, 0.67, 0.78)])
		for c: int in g.rock:
			b.append_array(rock(at(c)))
		for c: int in g.goal:
			b.append_array(goal(at(c)))
		_base.add_child(Vox.node(b, 0.03))
		for c: int in g.gem:
			var n := Vox.node([[Vector3(0, 0.55, 0), Vector3(0.42, 0.42, 0.42), Color(1.0, 0.80, 0.25), true], [Vector3(0, 0.55, 0), Vector3(0.26, 0.66, 0.26), Color(1.0, 0.92, 0.55), true]], 0.0)
			n.position = at(c)
			_base.add_child(n)
			_gems.append(n)
		for i in logic().stones:
			var n := Node3D.new()
			var stone := Color(0.93, 0.90, 0.84)
			n.add_child(Vox.node([[Vector3.ZERO, Vector3(0.92, 0.92, 0.92), stone], [Vector3.ZERO, Vector3(1.14, 0.62, 0.62), stone.darkened(0.06)], [Vector3.ZERO, Vector3(0.62, 1.14, 0.62), stone.lightened(0.05)], [Vector3.ZERO, Vector3(0.62, 0.62, 1.14), stone.darkened(0.10)],
				[Vector3.ZERO, Vector3(0.20, 1.17, 0.20), Color(0.30, 1.0, 0.55), true], [Vector3.ZERO, Vector3(1.17, 0.20, 0.20), Color(0.30, 1.0, 0.55), true], [Vector3.ZERO, Vector3(0.20, 0.20, 1.17), Color(0.30, 1.0, 0.55), true]], 0.05))
			n.position = at(state.s[i]) + Vector3(0, 0.66, 0)
			_base.add_child(n)
			_balls.append(n)

	static func rock(p: Vector3) -> Array:
		return [[p + Vector3(0, 0.42, 0), Vector3(CELL * 0.86, 0.72, CELL * 0.86), Color(0.46, 0.40, 0.52)], [p + Vector3(0.05, 0.86, -0.04), Vector3(CELL * 0.62, 0.24, CELL * 0.62), Color(0.54, 0.47, 0.60)]]

	static func goal(p: Vector3) -> Array:
		return [[p + Vector3(0, 0.10, 0), Vector3(CELL * 0.86, 0.05, CELL * 0.86), Color(0.30, 1.0, 0.55), true], [p + Vector3(0, 0.12, 0), Vector3(CELL * 0.56, 0.05, CELL * 0.56), Color(0.78, 0.76, 0.84)]]

	func _show(old: Array, instant: bool) -> void:
		for k in _gems.size():
			var there: bool = not (int(state.s[-1]) >> k & 1)
			if _gems[k].visible and not there and not instant:
				Fx.sparkle(level, _gems[k].global_position + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.3))
				Sfx.play("chime", 1.2, -2.0, _gems[k].global_position)
			_gems[k].visible = there
		for i in _balls.size():
			var to := at(state.s[i]) + Vector3(0, 0.66, 0)
			if instant or old[i] == state.s[i]:
				_balls[i].position = to
				continue
			var d := to - _balls[i].position
			var time := clampf(d.length() * 0.075, 0.16, 0.56)
			glide(_balls[i], to, time)
			var body_ := _balls[i].get_child(0) as Node3D
			var from := body_.basis
			var axis := Vector3(d.z, 0, -d.x).normalized()
			var turn := roundf(d.length() / (PI * 0.5 * 0.58)) * PI * 0.5 # it comes to rest on a flat side
			body_.create_tween().tween_method(func(k: float): body_.basis = Basis(axis, turn * k) * from, 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_land(to, time)
		if not instant and old != state.s:
			Sfx.play("slab", 1.5, -5.0, global_position)

	func _land(to: Vector3, time: float) -> void:
		get_tree().create_timer(time).timeout.connect(func():
			if is_inside_tree():
				Sfx.play("tile", 0.7, -2.0, to_global(to))
				Fx.dust(level, to_global(to) - Vector3(0, 0.5, 0), 6))
