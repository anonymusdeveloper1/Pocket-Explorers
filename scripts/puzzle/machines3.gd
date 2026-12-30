class_name Machines3
## The five ground puzzles of the climbing challenges. Explorers stand on gear
## plates and use their tools from a distance.


## Shared: builds the plates and finds them again.
class GearField extends Machine:
	func _plate(m: int, at: Vector3, tag: String, only: String) -> void:
		var p := GearPad.new()
		p.machine = self
		p.index = m
		p.only = only
		p.tag = tag
		level.add_part(p, "%s_%d" % [id, m], at, {}, self)

	func hit(m: int) -> float: ## when the tool strikes, after the button
		var who := logic().who(m)
		var p: Player = level.players.get(who)
		return Gear.KINDS[p.gear].hit if p and p.gear != "" else 0.2

	func after(t: float, what: Callable) -> void:
		get_tree().create_timer(t).timeout.connect(func():
			if is_inside_tree():
				what.call())

	func hand(who: String) -> Vector3:
		return level.players[who].avatar.gear_point()


## Challenge 9: snowballs roll over planks into marked baskets.
class SnowRun extends GearField:
	const GAP := 2.3
	var _planks: Array[Node3D] = []
	var _balls: Array[Node3D] = []
	var _left: Array[Node3D] = [] ## how many blows and shots are left
	var _run := 0

	func plank_at(p: int) -> Vector3:
		var r := 0 if p == 0 else (1 if p < 3 else 2)
		var i := p - r * (r + 1) / 2
		return Vector3((i - r * 0.5) * GAP, 5.2 - r * 1.5, -3.6)

	func basket(b: int) -> Vector3: return Vector3((b - 1.5) * GAP, 0.95, -3.4)
	func wait_at(k: int) -> Vector3: return Vector3(0, 6.6, -3.5) if k == 0 else Vector3(1.3 + k * 0.95, 6.65, -3.5)
	func aim_point(m: int) -> Vector3: return to_global(plank_at(m)) if m < 6 else global_position

	func _ready() -> void:
		view_at = global_position + Vector3(0, 3.0, -2.5)
		var b := []
		var rnd := RandomNumberGenerator.new()
		rnd.seed = 5
		for x in 14: # the snowy slope behind the planks
			for y in 9:
				b.append([Vector3((x - 6.5) * 0.76, 0.4 + y * 0.76, -4.4 + rnd.randf() * 0.08), Vector3(0.75, 0.75, 0.5), Color(0.80, 0.88, 0.98).darkened(rnd.randf() * 0.10)])
		for s: float in [-1.0, 1.0]:
			b.append([Vector3(s * 5.6, 3.6, -4.1), Vector3(0.6, 7.4, 0.9), Props.WOOD_D])
		b.append([Vector3(0, 7.4, -4.1), Vector3(11.8, 0.6, 1.0), Props.WOOD])
		b.append([Vector3(2.9, 6.05, -3.6), Vector3(5.4, 0.2, 1.0), Props.WOOD])
		for k in 4:
			var at := basket(k)
			b.append([at + Vector3(0, -0.55, 0), Vector3(1.7, 0.3, 1.3), Props.WOOD_D])
			for s: float in [-1.0, 1.0]:
				b.append([at + Vector3(s * 0.85, -0.1, 0), Vector3(0.18, 0.9, 1.3), Props.WOOD])
			b.append([at + Vector3(0, -0.15, 0.62), Vector3(1.7, 0.7, 0.14), Props.WOOD.lightened(0.1)])
			var g := Glyphs.node(k, 0.62, 0.10)
			g.position = at + Vector3(0, -0.12, 0.74)
			add_child(g)
		add_child(Vox.node(b, 0.04))
		if level.free_aim(): # thin, so nothing stands between you and the planks
			body(Vector3(11.8, 9, 0.6), Vector3(0, 4.5, -4.5))
		else:
			body(Vector3(11.8, 9, 1.8), Vector3(0, 4.5, -4.0))
		for p in 6:
			var c := Props.who_color(logic().who(p))
			var n := Node3D.new()
			n.position = plank_at(p)
			n.add_child(Vox.node([[Vector3.ZERO, Vector3(1.55, 0.20, 0.9), c], [Vector3(0, 0.12, 0), Vector3(1.40, 0.08, 0.74), Props.WOOD.lightened(0.2)], [Vector3(0, 0, 0.46), Vector3(0.36, 0.36, 0.14), Props.GOLD]], 0.03))
			add_child(n)
			Hum.on(n, "loop_wood", -4.0, 2.0)
			_planks.append(n)
			var l := Glyphs.label(str(p + 1), 0.55, c.lightened(0.45))
			l.position = plank_at(p) + Vector3(0, -0.45, 0.8)
			add_child(l)
			if not level.free_aim():
				_plate(p, Vector3((p - 2.5) * 2.0, 0, 1.6), str(p + 1), logic().who(p))
		for k in 2:
			var l := Node3D.new()
			l.position = Vector3([-7.4, 7.4][k], 3.2, -3.0)
			add_child(l)
			_left.append(l)

	## Planks are hit from where you stand, aimed by eye.
	func aim_spots(who: String) -> Array:
		var out := []
		if level.free_aim() and level.stage == get_meta("stage", -1) and not solved() and not level.fighting():
			for p in 6:
				if logic().who(p) == who:
					out.append(["%s@%d" % [id, p], to_global(plank_at(p)), 0.75])
		return out

	func struck_by(who: String, _tool: String, m: int) -> void:
		if busy <= 0.0 and can(who, m): # not while a snowball rolls, or the shot would come later
			press(who, m)

	func _ball(goal: int) -> Node3D:
		var n := Node3D.new()
		n.add_child(Vox.node([[Vector3.ZERO, Vector3(0.62, 0.62, 0.62), Color.WHITE], [Vector3.ZERO, Vector3(0.80, 0.46, 0.46), Color(0.93, 0.97, 1.0)], [Vector3.ZERO, Vector3(0.46, 0.80, 0.46), Color(0.93, 0.97, 1.0)], [Vector3.ZERO, Vector3(0.46, 0.46, 0.80), Color(0.93, 0.97, 1.0)]], 0.04))
		var g := Glyphs.node(goal, 0.42, 0.08)
		g.position.z = 0.44
		n.add_child(g)
		return n

	func _load_round(_instant: bool) -> void:
		_run += 1
		for n in _balls:
			n.queue_free()
		_balls.clear()
		for i in logic().cfg.t.size():
			var n := _ball(int(logic().cfg.t[i]))
			add_child(n)
			Hum.on(n, "loop_roll", 0.0, 5.0)
			_balls.append(n)

	func _pose(bits: int, instant: bool) -> void:
		for p in 6:
			var to := 0.42 if bits >> p & 1 == 0 else -0.42
			if instant:
				_planks[p].rotation.z = to
			elif absf(_planks[p].rotation.z - to) > 0.05:
				_planks[p].create_tween().tween_property(_planks[p], "rotation:z", to, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _line_up(done: int, instant: bool) -> void:
		for i in _balls.size():
			var to := wait_at(i - done) if i >= done else basket(int(logic().cfg.t[i])) + Vector3(-0.35 + 0.35 * (i % 3), 0.05 * i, 0)
			if instant:
				_balls[i].position = to
			elif i >= done:
				glide(_balls[i], to, 0.4)

	func _show(old: Array, instant: bool) -> void:
		for k in 2:
			if instant or old[2 + k] != state.s[2 + k]:
				Glyphs.row(_left[k], [["hammer", "bow"][k], [str(state.s[2 + k])]], 1.1, Props.who_color(["orange", "coral"][k]).lightened(0.4))
		if instant:
			_pose(state.s[0], true)
			_line_up(state.s[1], true)
			return
		if state.s[1] == old[1] and state.s[4] == old[4]:
			var m := -1
			for p in 6:
				if (state.s[0] ^ old[0]) >> p & 1:
					m = p
			if m < 0 or state.s[2] + state.s[3] > old[2] + old[3]: # start over
				_pose(state.s[0], false)
				return
			var at := to_global(plank_at(m))
			if level.free_aim(): # the arrow or the hammer has just arrived
				Sfx.play("arrow_hit" if m % 2 else "peg", 1.0, 0.0, at)
				Fx.dust(level, at, 10)
				_pose(state.s[0], false)
			elif m % 2:
				after(hit(m), func(): Gear.arrow(level, hand("coral"), at, func(): Sfx.play("arrow_hit", 1.0, 0.0, at); Fx.sparkle(level, at, Props.GOLD, 10); _pose(state.s[0], false)))
			else:
				after(hit(m), func(): Sfx.play("peg", 0.9, 0.0, at); Fx.dust(level, at, 12); level.shake(0.08); _pose(state.s[0], false))
			return
		_roll(old)

	func _roll(old: Array) -> void:
		_run += 1
		var mine := _run
		var way := Gearplay.Run.roll(old[0])
		var ball := _balls[old[1]]
		var bits: int = old[0]
		var good: bool = state.s[1] > old[1]
		for p: int in way[2]:
			await _hop(ball, plank_at(p) + Vector3(0, 0.5, 0), 0.32)
			if mine != _run or not is_inside_tree():
				return
			Sfx.play("plank", randf_range(0.9, 1.1), 0.0, ball.global_position)
			var side := -1.0 if bits >> p & 1 == 0 else 1.0
			await _hop(ball, plank_at(p) + Vector3(side * 0.72, 0.16, 0), 0.22)
			if mine != _run or not is_inside_tree():
				return
			bits ^= 1 << p
			_pose(bits, false)
		await _hop(ball, basket(way[0]), 0.4)
		if mine != _run or not is_inside_tree():
			return
		Fx.dust(level, ball.global_position, 14)
		if good:
			Sfx.play("bell", 0.9 + state.s[1] * 0.06, 0.0, ball.global_position)
			Fx.sparkle(level, ball.global_position, Glyphs.COLORS[way[0]], 26)
			_line_up(state.s[1], false)
		else:
			Sfx.play("wrong", 1.0, 0.0, ball.global_position)
			level.shake(0.15)
			level.toast.emit("Wrong basket! All snowballs go back up")
			await get_tree().create_timer(0.5).timeout
			if mine != _run or not is_inside_tree():
				return
			_pose(state.s[0], false)
			for i in _balls.size():
				glide(_balls[i], wait_at(i), 0.5)

	func _hop(ball: Node3D, to: Vector3, time: float) -> Signal:
		var a := ball.position
		var t := ball.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		t.tween_method(func(k: float):
			ball.position = Vector3(lerpf(a.x, to.x, k), lerpf(a.y, to.y, k * k), lerpf(a.z, to.z, k))
			ball.get_child(0).rotation.z = -ball.position.x * 1.6, 0.0, 1.0, time)
		return t.finished

	var _long := false
	func press(who: String, m: int) -> void:
		_long = m == 6
		super(who, m)
	func move_time() -> float: return 3.0 if _long else 0.75
	func refusal() -> String: return "No shots left. Roll the ball or start over"
	func say_cell(m: int) -> String: return "plank %d" % (m + 1)


## Challenge 10: freeze and shatter whole lines until the picture is right.
class FrostFloor extends GearField:
	const CELL := 1.72
	var _tiles: Array = []
	var _scene: Node3D
	var _pads: Array = []

	func fr() -> Gearplay.Frost: return logic()
	func at(c: int) -> Vector3: return Vector3((c % fr().w - (fr().w - 1) * 0.5) * CELL, 0, (c / fr().w - (fr().h - 1) * 0.5) * CELL)

	func pad_at(m: int) -> Vector3:
		var l := m / 2
		var f := fr()
		var far := m % 2 == 1 # Orange's plates stand opposite of Coral's
		if l < f.h:
			return Vector3((f.w * 0.5 * CELL + 1.15) * (1 if far else -1), 0, (l - (f.h - 1) * 0.5) * CELL)
		return Vector3((l - f.h - (f.w - 1) * 0.5) * CELL, 0, (f.h * 0.5 * CELL + 1.15) * (-1 if far else 1))

	func aim_point(m: int) -> Vector3:
		return to_global(pad_at(m) * Vector3(-1, 0, 1) if m / 2 < fr().h else pad_at(m) * Vector3(1, 0, -1))

	func _ready() -> void:
		view_at = global_position + Vector3(0, 0, -0.4)
		_scene = Node3D.new()
		add_child(_scene)
		for m in 18:
			_plate(m, Vector3(0, -60, 0), "", "coral" if m % 2 == 0 else "orange")

	func can(who: String, m: int) -> bool:
		return super(who, m) and (m < 0 or m < fr().moves())

	func _load_round(_instant: bool) -> void:
		clear(_scene)
		_tiles.clear()
		var f := fr()
		var b := [[Vector3(0, -0.02, 0), Vector3(f.w * CELL + 0.5, 0.10, f.h * CELL + 0.5), Color(0.86, 0.94, 1.0)], [Vector3(0, 0.02, 0), Vector3(f.w * CELL + 0.1, 0.08, f.h * CELL + 0.1), Color(0.16, 0.30, 0.46)]]
		for c in f.w * f.h:
			var want: bool = f.cfg.goal[c] == 1
			for k in 4: # gold corners: here the picture has ice
				var o := Vector3(1 if k % 2 else -1, 0, 1 if k > 1 else -1)
				var col := Props.GOLD if want else Color(0.22, 0.42, 0.62)
				b.append([at(c) + o * 0.70 + Vector3(0, 0.22 if want else 0.08, 0), Vector3(0.26, 0.40 if want else 0.10, 0.26), col, want])
			var n := Node3D.new()
			n.position = at(c)
			n.add_child(Vox.node([[Vector3(0, 0.07, 0), Vector3(1.52, 0.06, 1.52), Color(0.10, 0.44, 0.78)], [Vector3(0.2, 0.11, -0.2), Vector3(0.5, 0.03, 0.12), Color(0.55, 0.85, 1.0)], [Vector3(-0.3, 0.11, 0.3), Vector3(0.4, 0.03, 0.12), Color(0.55, 0.85, 1.0)]], 0.0))
			var ice := Vox.node([[Vector3(0, 0.18, 0), Vector3(1.36, 0.30, 1.36), Color(0.62, 0.92, 1.0), true], [Vector3(0.1, 0.34, 0.1), Vector3(0.95, 0.12, 0.95), Color(0.95, 0.99, 1.0)], [Vector3(-0.35, 0.42, -0.3), Vector3(0.3, 0.3, 0.3), Color(0.80, 0.96, 1.0)]], 0.04)
			ice.visible = false
			n.add_child(ice)
			_scene.add_child(n)
			_tiles.append(ice)
		_scene.add_child(Vox.node(b, 0.02))
		for m in 18:
			(level.parts["%s_%d" % [id, m]] as Node3D).position = pad_at(m) if m < f.moves() else Vector3(0, -60, 0)

	func _show(old: Array, instant: bool) -> void:
		if instant or old.size() != state.s.size():
			for c in _tiles.size():
				_tiles[c].visible = state.s[c] == 1
			return
		var m: int = state.get("m", -1)
		if m < 0:
			for c in _tiles.size():
				_flip(c, state.s[c] == 1, 0.0)
			Sfx.play("melt", 1.0, 0.0, global_position)
			return
		var line := fr().cells(m / 2)
		if m % 2 == 1:
			line.reverse()
		if m / 2 >= fr().h: # columns start at Coral's end in front, Orange's at the back
			line.reverse()
		var start := to_global(at(line[0]))
		var end := to_global(at(line[-1]))
		after(hit(m), func():
			if m % 2 == 0:
				Gear.frost(level, hand("coral"), end + Vector3(0, 0.5, 0))
				Sfx.play("freeze", 1.0, 0.0, start)
			else:
				Sfx.play("bash", 0.9, 0.0, start)
				Sfx.play("shatter", 1.0, 0.0, (start + end) * 0.5)
				level.shake(0.12)
			for i in line.size():
				_flip(line[i], m % 2 == 0, i * 0.07))

	func _flip(c: int, ice: bool, wait: float) -> void:
		var n: Node3D = _tiles[c]
		if n.visible == ice:
			return
		after(maxf(wait, 0.01), func():
			if not is_instance_valid(n):
				return
			if ice:
				n.visible = true
				n.scale = Vector3(1, 0.05, 1)
				n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				n.visible = false
				Fx.burst(level, n.global_position + Vector3(0, 0.3, 0), {"size": 0.18, "amount": 10, "life": 0.7, "speed": 4.5, "spread": 60.0, "gravity": -12.0, "box": Vector3(0.5, 0.05, 0.5), "colors": [Color.WHITE, Color(0.6, 0.9, 1.0)]}))

	func press(who: String, m: int) -> void:
		state["m"] = m
		super(who, m)

	func _advance(n: Array) -> void:
		busy = move_time()
		var patch := {"s": n, "m": state.get("m", -1)}
		if logic().won(n):
			patch.won = state.round + 1
		level.set_state(id, patch)

	func move_time() -> float: return 0.95
	func refusal() -> String: return "That line is already like that"
	func say_cell(m: int) -> String:
		var f := fr()
		return "%s %s %d" % ["freeze" if m % 2 == 0 else "shatter", "row" if m / 2 < f.h else "column", m / 2 + 1 if m / 2 < f.h else m / 2 - f.h + 1]


## Challenge 11: brass weights that slide until something stops them.
class HeavyYard extends GearField:
	const CELL := 1.66
	var _scene: Node3D
	var _weights: Array[Node3D] = []

	func hv() -> Gearplay.Heavy: return logic()
	func at(c: int) -> Vector3: return Vector3((c % hv().size - (hv().size - 1) * 0.5) * CELL, 0, (c / hv().size - (hv().size - 1) * 0.5) * CELL)

	func pad_at(m: int) -> Vector3:
		var w := hv().way(m)
		var e := hv().edge(m)
		return at(hv().id(e)) - Vector3(w.x, 0, w.y) * (CELL * 0.5 + 0.95)

	func aim_point(m: int) -> Vector3: return to_global(at(hv().id(hv().edge(m))))

	func _ready() -> void:
		view_at = global_position + Vector3(0, 0, -0.3)
		_scene = Node3D.new()
		add_child(_scene)
		for m in 24:
			_plate(m, Vector3(0, -60, 0), "", hv_owner(m))

	func hv_owner(_m: int) -> String: return "orange"

	func can(who: String, m: int) -> bool:
		return super(who, m) and (m < 0 or m < hv().moves() and not hv().step(state.s, m).is_empty())

	func _load_round(_instant: bool) -> void:
		clear(_scene)
		_weights.clear()
		var h := hv()
		var L := h.size * CELL
		var brass := Color(0.72, 0.50, 0.22)
		var b := [[Vector3(0, 0.0, 0), Vector3(L + 0.4, 0.10, L + 0.4), brass]]
		for c in h.size * h.size:
			b.append([at(c) + Vector3(0, 0.05, 0), Vector3(CELL - 0.06, 0.08, CELL - 0.06), Color(0.34, 0.25, 0.22).lightened(((c % h.size + c / h.size) % 2) * 0.07)])
		for c: int in h.cfg.posts:
			b.append([at(c) + Vector3(0, 0.55, 0), Vector3(0.9, 1.1, 0.9), Props.GREY_D])
			b.append([at(c) + Vector3(0, 1.15, 0), Vector3(1.1, 0.2, 1.1), brass.lightened(0.15)])
			b.append([at(c) + Vector3(0, 1.36, 0), Vector3(0.4, 0.3, 0.4), Props.CORAL])
		b.append([at(h.cfg.goal) + Vector3(0, 0.10, 0), Vector3(CELL - 0.2, 0.08, CELL - 0.2), Color(0.35, 1.0, 0.55), true])
		_scene.add_child(Vox.node(b, 0.03))
		for m in 24:
			var p: GearPad = level.parts["%s_%d" % [id, m]]
			var here := m < h.moves()
			p.position = pad_at(m) if here else Vector3(0, -60, 0)
			if here and p.get_meta("made", "") != h.who(m) + str(h.size):
				p.set_meta("made", h.who(m) + str(h.size))
				p.only = h.who(m)
				clear(p)
				var c := Props.who_color(p.only)
				var w := h.way(m)
				var pull := p.only == "orange" # the arrow shows where the weight will go
				var d := Vector3(w.x, 0, w.y) * (-1.0 if pull else 1.0)
				var s := Vector3(absf(d.z), 0, absf(d.x))
				p.add_child(Vox.node([[Vector3(0, 0.03, 0), Vector3(1.42, 0.08, 1.42), c.darkened(0.25)], [Vector3(0, 0.06, 0), Vector3(1.16, 0.08, 1.16), Color(0.24, 0.24, 0.32)], [Vector3(0, 0.11, 0) - d * 0.12, d.abs() * 0.56 + s * 0.16 + Vector3(0, 0.05, 0), c, true], [Vector3(0, 0.11, 0) + d * 0.18, d.abs() * 0.14 + s * 0.52 + Vector3(0, 0.05, 0), c, true], [Vector3(0, 0.11, 0) + d * 0.32, d.abs() * 0.14 + s * 0.24 + Vector3(0, 0.05, 0), c, true]], 0.02))
		for k in h.cfg.first.size():
			var gold: bool = k == 0
			var c := Props.GOLD if gold else Color(0.62, 0.64, 0.74)
			var bx := [[Vector3(0, 0.62, 0), Vector3(1.24, 1.0, 1.24), c], [Vector3(0, 0.62, 0), Vector3(1.32, 0.34, 1.32), c.darkened(0.2)], [Vector3(0, 1.18, 0), Vector3(0.66, 0.14, 0.66), c.lightened(0.15)], [Vector3(0, 1.32, 0), Vector3(0.24, 0.20, 0.24), Props.GREY_D]]
			if gold:
				bx.append([Vector3(0, 0.62, 0.64), Vector3(0.5, 0.5, 0.08), Props.GLOW, true])
			var n := Node3D.new()
			n.add_child(Vox.node(bx, 0.05))
			_scene.add_child(n)
			Hum.on(n, "loop_slab", 2.0, 5.0, "thunk")
			_weights.append(n)

	func _show(old: Array, instant: bool) -> void:
		for k in _weights.size():
			var to := at(state.s[k])
			if instant:
				_weights[k].position = to
			elif old[k] != state.s[k]:
				var m: int = state.get("m", -1)
				if m < 0:
					glide(_weights[k], to, 0.35)
					continue
				var who := logic().who(m)
				var from := to_global(at(old[k])) + Vector3(0, 0.8, 0)
				var time := 0.16 + at(old[k]).distance_to(to) * 0.05
				var held := _weights[k].get_instance_id() # by number: a new round removes the weight while the chain still moves
				after(hit(m) + (0.10 if who == "orange" else 0.0), func():
					var n := instance_from_id(held) as Node3D
					if n:
						glide(n, to, time)
					if who == "coral":
						Sfx.play("clang", 0.85, 0.0, from)
						level.shake(0.1)
						Fx.sparkle(level, from, Props.GOLD, 14))
				if who == "orange":
					var end := to_global(to) + Vector3(0, 0.8, 0)
					var hook := func():
						var n := instance_from_id(held) as Node3D
						return n.global_position + Vector3(0, 0.8, 0) if n else end
					after(hit(m), func():
						Sfx.play("chain", 1.0, 0.0, from)
						Gear.chain(level, func(): return hand("orange"), hook, time + 0.1))

	func press(who: String, m: int) -> void:
		state["m"] = m
		super(who, m)

	func _advance(n: Array) -> void:
		busy = move_time()
		var patch := {"s": n, "m": state.get("m", -1)}
		if logic().won(n):
			patch.won = state.round + 1
		level.set_state(id, patch)

	func move_time() -> float: return 0.95
	func say_cell(m: int) -> String:
		var k := m % hv().size + 1
		return "the plate on the %s side, number %d" % [["left", "right", "back", "front"][m / hv().size], k]


## Challenge 12: nuts in hollow trunks, sorted by arrow and shield.
class NutTrunks extends GearField:
	const GAP := 2.5
	var _scene: Node3D
	var _nuts: Array = [] # [node, place] ; place = trunk * deep + height, -1 on the shield

	func nl() -> Gearplay.Nuts: return logic()
	func trunk(t: int) -> Vector3: return Vector3((t - (nl().trunks - 1) * 0.5) * GAP, 0, -3.2)
	func spot(p: int) -> Vector3: return trunk(p / nl().deep) + Vector3(0, 0.85 + (p % nl().deep) * 1.05, 0.25)
	func aim_point(m: int) -> Vector3: return to_global(trunk(m % nl().trunks))

	func _ready() -> void:
		view_at = global_position + Vector3(0, 1.5, -1.6)
		_scene = Node3D.new()
		add_child(_scene)
		for m in 10:
			_plate(m, Vector3(0, -60, 0), "", "orange")
		body(Vector3(14, 5, 1.8), Vector3(0, 2.5, -3.4)).collision_layer = Level.THIN

	func can(who: String, m: int) -> bool:
		return super(who, m) and (m < 0 or m < logic().moves() and not logic().step(state.s, m).is_empty())

	func _load_round(_instant: bool) -> void:
		clear(_scene)
		_nuts.clear()
		var l := nl()
		var b := []
		var h := 0.6 + l.deep * 1.05
		for t in l.trunks:
			var c := trunk(t)
			var bark := Color(0.46, 0.30, 0.20)
			b.append([c + Vector3(0, 0.16, 0), Vector3(2.1, 0.32, 1.8), bark.darkened(0.2)])
			for s: float in [-1.0, 1.0]:
				b.append([c + Vector3(s * 0.84, h * 0.5 + 0.2, 0), Vector3(0.40, h, 1.4), bark.lightened(0.04 * (t % 3))])
				b.append([c + Vector3(s * 1.06, 0.5, 0.2), Vector3(0.3, 0.9, 0.9), bark.darkened(0.12)])
			b.append([c + Vector3(0, h * 0.5 + 0.2, -0.6), Vector3(1.4, h, 0.3), Color(0.20, 0.14, 0.12)])
			for s: float in [-1.0, 1.0]:
				b.append([c + Vector3(s * 0.84, h + 0.28, 0), Vector3(0.52, 0.18, 1.5), Color(0.46, 0.74, 0.22)])
			var n := Glyphs.label(str(t + 1), 0.6)
			n.position = c + Vector3(0, h + 0.85, 0.4)
			_scene.add_child(n)
		_scene.add_child(Vox.node(b, 0.04))
		for m in 10:
			var p: GearPad = level.parts["%s_%d" % [id, m]]
			var here := m < l.moves()
			p.position = trunk(m % l.trunks) + Vector3(0, 0, 3.6 if m < l.trunks else 5.7) if here else Vector3(0, -60, 0)
			if here and p.get_meta("made", "") != l.who(m) + str(m % l.trunks):
				p.set_meta("made", l.who(m) + str(m % l.trunks))
				p.only = l.who(m)
				clear(p)
				p.tag = str(m % l.trunks + 1)
				p._ready()
		for i in l.trunks * l.deep:
			if state.s[i] >= 0:
				_nuts.append([_nut(state.s[i]), i])
		if state.s[-2] >= 0:
			_nuts.append([_nut(state.s[-2]), -1])
		_place_all()

	func _nut(c: int) -> Node3D:
		var col: Color = Glyphs.COLORS[c]
		var n := Node3D.new()
		n.add_child(Vox.node([[Vector3.ZERO, Vector3(0.84, 0.74, 0.74), col], [Vector3.ZERO, Vector3(0.66, 0.90, 0.60), col.lightened(0.08)], [Vector3(0, 0.36, 0), Vector3(0.94, 0.24, 0.84), Props.WOOD_D], [Vector3(0, 0.54, 0), Vector3(0.16, 0.20, 0.16), Props.WOOD]], 0.05))
		var g := Glyphs.node(c, 0.44, 0.08)
		g.position = Vector3(0, -0.08, 0.42)
		(g as MeshInstance3D).material_override = Vox.glow(Color(1, 0.97, 0.9), 0.6)
		n.add_child(g)
		_scene.add_child(n)
		return n

	func _place_all() -> void:
		for q: Array in _nuts:
			if q[1] >= 0:
				(q[0] as Node3D).position = spot(q[1])

	func _process(_d: float) -> void:
		for q: Array in _nuts:
			if q[1] == -1 and not q[0].has_meta("fly") and level.players.has("coral"):
				(q[0] as Node3D).global_position = level.players.coral.get_global_transform_interpolated().origin + Vector3(0, 2.35 + sin(level.clock * 3.0) * 0.05, 0)

	func _fly(n: Node3D, to: Callable, time: float, done: Callable) -> void:
		n.set_meta("fly", true)
		var a := n.global_position
		var t := n.create_tween()
		t.tween_method(func(k: float): n.global_position = a.lerp(to.call(), k) + Vector3(0, sin(k * PI) * 1.4, sin(k * PI) * 0.5); n.get_child(0).rotation.x = k * TAU, 0.0, 1.0, time)
		t.tween_callback(func():
			n.remove_meta("fly")
			n.get_child(0).rotation.x = 0.0
			done.call())

	func _show(old: Array, instant: bool) -> void:
		if instant:
			return
		var l := nl()
		var m: int = state.get("m", -1)
		if m < 0:
			_load_round(true)
			return
		if state.s[-2] >= 0 and old[-2] < 0:
			var t: int = state.s[-1]
			var p := t * l.deep + l.top(old, t) - 1
			for q: Array in _nuts:
				if q[1] == p:
					q[1] = -1
					var n: Node3D = q[0]
					n.set_meta("fly", true)
					var at := n.global_position
					after(hit(m), func(): Gear.arrow(level, hand("orange"), at, func():
						Sfx.play("arrow_hit", 1.0, 0.0, at)
						Fx.dust(level, at, 8)
						_fly(n, func(): return level.players.coral.global_position + Vector3(0, 2.35, 0), 0.45, func():
							Sfx.play("catch", 1.0, 0.0, n.global_position)
							level.players.coral.avatar.kick(-2.0))))
					return
		for i in l.trunks * l.deep:
			if state.s[i] >= 0 and old[i] < 0:
				for q: Array in _nuts:
					if q[1] == -1:
						q[1] = i
						var n: Node3D = q[0]
						n.set_meta("fly", true)
						after(hit(m) + 0.1, func():
							Sfx.play("bash", 1.1, 0.0, n.global_position)
							_fly(n, func(): return to_global(spot(i)), 0.45, func():
								Sfx.play("nut", randf_range(0.92, 1.08), 0.0, n.global_position)
								Fx.dust(level, n.global_position, 6)))
						return

	func press(who: String, m: int) -> void:
		state["m"] = m
		super(who, m)

	func _advance(n: Array) -> void:
		busy = move_time()
		var patch := {"s": n, "m": state.get("m", -1)}
		if logic().won(n):
			patch.won = state.round + 1
		level.set_state(id, patch)

	func move_time() -> float: return 1.05
	func say_cell(m: int) -> String: return "trunk %d" % (m % nl().trunks + 1)


## Challenge 13: a totem cut and stacked until the faces match the small one.
class TotemPole extends GearField:
	const H := 1.12
	var _scene: Node3D
	var _stones: Array[Node3D] = []

	func seat(i: int) -> Vector3: return Vector3(0, 0.75 + i * H, -3.4)
	func aim_point(m: int) -> Vector3: return to_global(Vector3(0, 0, -3.4)) if m < 4 else global_position

	func _ready() -> void:
		view_at = global_position + Vector3(0, 2.6, -2.2)
		_scene = Node3D.new()
		add_child(_scene)
		for m in 4: # turn the upper two or three over, put the lowest one or two on top
			_plate(m, Vector3([-4.2, -1.9, 1.9, 4.2][m], 0, 1.2), "", logic().who(m))
			var p: Part = level.parts["%s_%d" % [id, m]]
			var stand := Vox.node([[Vector3(0, 0.5, -1.15), Vector3(0.24, 1.0, 0.24), Props.GREY_D], [Vector3(0, 1.0, -1.15), Vector3(1.24, 0.12, 0.5), Props.GREY]], 0.04)
			stand.set_meta("sign", true)
			p.add_child(stand)
			p.body(Vector3(1.24, 2.0, 0.5), Vector3(0, 1.0, -1.15)).collision_layer = Level.THIN
			var t := Glyphs.tower(4, [2, 3, 1, 2][m], m < 2, Props.who_color(logic().who(m)))
			t.position = Vector3(-0.30, 1.46, -1.15)
			p.add_child(t)
			var l := Node3D.new()
			l.position = Vector3(0.36, 1.46, -1.15)
			p.add_child(l)
			Glyphs.row(l, ["flip" if m < 2 else "up"], 0.62)
		add_child(Vox.node([[Vector3(0, 0.10, -3.4), Vector3(3.2, 0.20, 3.0), Props.GREY_D], [Vector3(5.6, 0.45, -3.6), Vector3(1.7, 0.9, 1.7), Props.CREAM.darkened(0.1)], [Vector3(5.6, 0.95, -3.6), Vector3(1.9, 0.14, 1.9), Props.GOLD]], 0.05))
		body(Vector3(2.2, 8, 2.2), Vector3(0, 4, -3.4)).collision_layer = Level.THIN
		body(Vector3(1.8, 4, 1.8), Vector3(5.6, 2, -3.6)).collision_layer = Level.THIN
		var l := Node3D.new()
		Glyphs.row(l, ["look", ["GOAL"]], 0.6, Props.GOLD)
		l.position = Vector3(5.6, 3.9, -3.6) # above the small totem; in front of it the word stood on the signs of the plates
		add_child(l)

	## Face stone k. Each has its own colour, sign and expression.
	static func stone(k: int, s := 1.0) -> Node3D:
		var c: Color = [Color(0.93, 0.62, 0.30), Color(0.40, 0.72, 0.62), Color(0.74, 0.54, 0.86), Color(0.90, 0.45, 0.42), Color(0.46, 0.62, 0.92), Color(0.70, 0.80, 0.36)][k]
		var n := Node3D.new()
		var b := [[Vector3.ZERO, Vector3(1.7, 1.04, 1.6), c], [Vector3(0, -0.42, 0), Vector3(1.82, 0.16, 1.72), c.darkened(0.22)], [Vector3(0, 0.42, 0), Vector3(1.82, 0.16, 1.72), c.darkened(0.12)]]
		var white := Color(1.0, 0.97, 0.88)
		var dark := Color(0.16, 0.12, 0.16)
		for e: float in [-1.0, 1.0]:
			b.append([Vector3(e * 0.40, 0.12, 0.80), Vector3(0.34, [0.34, 0.20, 0.34, 0.26, 0.34, 0.12][k], 0.10), white])
			b.append([Vector3(e * 0.36, 0.10, 0.86), Vector3(0.16, [0.2, 0.18, 0.2, 0.2, 0.2, 0.1][k], 0.08), dark])
			b.append([Vector3(e * 0.95, 0.02, 0.1), Vector3(0.26, [0.7, 0.4, 0.55, 0.8, 0.35, 0.6][k], 0.5), c.darkened(0.1)])
		b.append([Vector3(0, -0.20, 0.82), Vector3([0.8, 0.5, 0.3, 0.9, 0.6, 0.4][k], [0.14, 0.22, 0.26, 0.12, 0.10, 0.18][k], 0.10), dark])
		if k in [0, 3]:
			b.append([Vector3(0, -0.15, 0.86), Vector3(0.5, 0.08, 0.06), white])
		n.add_child(Vox.node(b, 0.05))
		n.scale = Vector3.ONE * s
		return n

	func _load_round(_instant: bool) -> void:
		clear(_scene)
		_stones.clear()
		for k in state.s.size():
			var n := stone(k)
			_scene.add_child(n)
			Hum.on(n, "loop_slab", -2.0, 6.0)
			_stones.append(n)
			var g := stone(k, 0.42)
			g.position = Vector3(5.6, 1.28 + k * 0.47, -3.6)
			_scene.add_child(g)

	func _show(old: Array, instant: bool) -> void:
		var m: int = state.get("m", -1)
		if instant or old.size() != state.s.size() or m < 0:
			for i in state.s.size():
				if instant:
					_stones[state.s[i]].position = seat(i)
				else:
					glide(_stones[state.s[i]], seat(i), 0.4)
			return
		var who := logic().who(m)
		var n: int = state.s.size()
		var at := to_global(seat(n - 2 - m) if m < 2 else seat(0)) + Vector3(0, 0.5, 0.9)
		if m >= 2:
			after(hit(m), func():
				Sfx.play("chain", 1.0, 0.0, at)
				Gear.chain(level, func(): return hand("coral"), func(): return _stones[old[0]].global_position + Vector3(0, 0, 0.8) if _stones.size() > old[0] and is_instance_valid(_stones[old[0]]) else null, 0.4))
		after(hit(m) + (0.1 if m >= 2 else 0.0), func():
			if m < 2:
				Sfx.play("slash", 1.0, 0.0, at)
				Fx.sparkle(level, at, Color(1.0, 0.95, 0.6), 30)
				level.shake(0.08)
			for i in n:
				var st := _stones[state.s[i]]
				var from: int = old.find(state.s[i])
				if from == i:
					continue
				var a := seat(from)
				var b := seat(i)
				var moved := from >= n - 2 - m if m < 2 else from < m - 1
				var t := st.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
				if not moved: # the stones above slide down
					t.tween_interval(0.22)
					t.tween_property(st, "position", b, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				else:
					var out := Vector3((1.9 if i % 2 else -1.9) if m < 2 else 0.0, 0, 0.6 if m < 2 else 2.4)
					t.tween_method(func(k: float): st.position = a.lerp(b, k * k * (3.0 - 2.0 * k)) + out * sin(k * PI), 0.0, 1.0, 0.55)
				t.tween_callback(func():
					Sfx.play("disc", 0.8, 0.0, st.global_position)
					Fx.dust(level, st.global_position + Vector3(0, -0.5, 0.8), 6)))

	func press(who: String, m: int) -> void:
		state["m"] = m
		super(who, m)

	func _advance(n: Array) -> void:
		busy = move_time()
		var patch := {"s": n, "m": state.get("m", -1)}
		if logic().won(n):
			patch.won = state.round + 1
		level.set_state(id, patch)

	func move_time() -> float: return 1.2
	func say_cell(m: int) -> String: return ["turn the top 2 over", "turn the top 3 over", "put the lowest on top", "put the lowest 2 on top"][m]
