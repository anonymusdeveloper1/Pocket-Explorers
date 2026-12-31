extends Node
## Can an explorer leave the map? From every starting place, control and moving platform it tries every
## step, every jump and every drop there is, with the walls as they are in the game, and collects each place
## where one can stand. A place that is neither on the way (Level.on_way) nor on something of a puzzle is OUT; if
## no step or jump leads back from there it is a TRAP. Neither may exist.
## godot --headless --path . res://tools/edge_test.tscn [-- world ... --list --map <folder> --open]
## --open is the control run: it takes the walls round the map away, and the test must find ways out.
## --seeds 3,7,11 looks at these layouts; without it at one.
## --high also lists what one can stand on top of, more than a step above the floor around it.
## --walk 150 (with --fixed-fps 60): a real explorer runs and jumps at the edge so many times, from chance places.

const STEP := 0.5
const UP := 1.42 ## what a jump reaches, with a little to spare
const RUN := 5.0
const JUMP := 8.3
const FALL := 23.0
var ALL := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore, "tutorial": Tutorial}

var lv: Level
var space: PhysicsDirectSpaceState3D
var body := PhysicsShapeQueryParameters3D.new()
var sweep := PhysicsShapeQueryParameters3D.new()
var ray := PhysicsRayQueryParameters3D.new()
var floors := {} ## cell -> heights one can stand on there, from the top
var bad := 0


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var cap := CapsuleShape3D.new()
	cap.radius = 0.31
	cap.height = 1.44
	body.shape = cap
	body.collision_mask = Level.BUMP | Level.BEAST
	sweep.shape = cap
	sweep.collision_mask = Level.BUMP | Level.BEAST
	ray.collision_mask = Level.BUMP | Level.BEAST
	var seeds := [5]
	if a.has("--seeds"):
		seeds = Array(str(a[a.find("--seeds") + 1]).split(",")).map(func(s): return int(s))
	var runs := []
	for w: String in ALL:
		if not a.any(func(q): return ALL.has(q)) or w in a:
			for s: int in seeds:
				runs.append([w, s])
	for run: Array in runs:
		var w: String = run[0]
		lv = ALL[w].new()
		lv.world_seed = run[1]
		lv.offline = true
		add_child(lv)
		for i in 12:
			await get_tree().physics_frame
		for who: String in lv.players: # they are not in their own way
			lv.players[who].collision_layer = 0
		if a.has("--open"):
			lv._walls.queue_free()
			await get_tree().physics_frame
			await get_tree().physics_frame
		space = lv.get_world_3d().direct_space_state
		if a.has("--walk"):
			await _walk(w, int(a[a.find("--walk") + 1]))
		else:
			_check(w, a)
			_shut(w)
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("EDGE-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


# --- Where one can stand -----------------------------------------------------------------

func _cell(x: float, z: float) -> Vector2i: return Vector2i(floori(x / STEP), floori(z / STEP))
func _mid(c: Vector2i) -> Vector2: return Vector2((c.x + 0.5) * STEP, (c.y + 0.5) * STEP)


func _free(at: Vector3) -> bool:
	body.transform.origin = at + Vector3(0, 0.80, 0)
	return space.intersect_shape(body, 1).is_empty()


func _floors(c: Vector2i) -> Array:
	if floors.has(c):
		return floors[c]
	var out := []
	var m := _mid(c)
	var y := 72.0
	for i in 14:
		ray.from = Vector3(m.x, y, m.y)
		ray.to = Vector3(m.x, -12.0, m.y)
		var h := space.intersect_ray(ray)
		if h.is_empty():
			break
		if h.normal.y > 0.7 and not ((h.collider as Node).has_meta("slip") and lv.over_floor(h.position)) and _free(Vector3(m.x, h.position.y + 0.02, m.y)):
			out.append(snappedf(h.position.y, 0.01))
		y = h.position.y - 0.06
	floors[c] = out
	return out


## The highest floor of this cell that is not above y.
func _below(c: Vector2i, y: float) -> float:
	for f: float in _floors(c):
		if f <= y:
			return f
	return NAN


func _way(a: Vector3, b: Vector3) -> float:
	sweep.transform.origin = a + Vector3(0, 0.80, 0)
	sweep.motion = b - a
	var r := space.cast_motion(sweep)
	return r[0] if r.size() > 0 else 1.0


# --- Search ---------------------------------------------------------------------------------

func _key(c: Vector2i, y: float) -> Vector3i: return Vector3i(c.x, roundi(y * 20.0), c.y)


func _wet(p: Vector3) -> bool: return p.y < lv.fall_y(p)


func _starts() -> Array:
	var out := []
	for k in 3:
		for who: String in ["orange", "coral"]:
			out.append(lv.spawn(k, who))
	for g: String in ["gate_2", "gate_c"]: # behind the last gate too
		if lv.parts.has(g):
			out.append(lv.parts[g].global_position + Vector3(2.5, 0.1, 0))
	for p: Part in lv.parts.values():
		if p is Knob or p is Lever or p is Board or p is Weight or p is Slot or p is GearStand or p is Socket:
			for d: Vector2 in [Vector2(0, 0.9), Vector2(0, -0.9), Vector2(0.9, 0), Vector2(-0.9, 0)]:
				out.append(p.global_position + Vector3(d.x, 0.1, d.y))
		if p is Pack:
			for q: Vector3 in p.start_at:
				out.append(q)
		if p is Mover: # all along its way, and in all its lanes
			for i in 9:
				for z: float in [0.0, p.state.get("lane", 0.0)]:
					var at: Vector3 = p.from.lerp(p.to, i / 8.0) + Vector3(0, 0.1, z)
					for d: Vector2 in [Vector2.ZERO, Vector2(1.1, 0), Vector2(-1.1, 0), Vector2(0, 1.1), Vector2(0, -1.1)]:
						out.append(at + Vector3(d.x, 0, d.y))
		if p is Balloon:
			for i in 40:
				if p.has_method("at_stop") and i > 12:
					break
				out.append(p.platform().global_position + Vector3(0, 0.1, 0))
	return out


func _check(w: String, a: Array) -> void:
	var t0 := Time.get_ticks_msec()
	floors = {}
	var seen := {} ## key -> [place, where from]
	var back := {} ## key -> keys one can come from
	var queue := []
	for s: Vector3 in _starts():
		var c := _cell(s.x, s.z)
		var y := _below(c, s.y + 0.5)
		if is_nan(y):
			continue
		var k := _key(c, y)
		if not seen.has(k):
			var m := _mid(c)
			seen[k] = [Vector3(m.x, y, m.y), null]
			queue.append(k)
	var starts := queue.size()
	var i := 0
	var arcs := 0
	while i < queue.size():
		var k: Vector3i = queue[i]
		i += 1
		var at: Vector3 = seen[k][0]
		var c := Vector2i(k.x, k.z)
		var edge := false
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				if dx == 0 and dz == 0:
					continue
				var d := c + Vector2i(dx, dz)
				var to := _step(at, d)
				if to == Vector3.INF:
					edge = true
				else:
					edge = edge or absf(to.y - at.y) > 0.5
					_add(seen, back, queue, k, d, to)
		if edge: # a run and a jump from here
			arcs += 1
			for j in 16:
				for q: Array in _leaps(at, TAU * j / 16.0):
					_add(seen, back, queue, k, q[0], q[1])
	# which of them belong to the way
	var ins := {}
	for k: Vector3i in seen:
		if _inside(seen[k][0]):
			ins[k] = true
	var home := ins.keys()
	var can := ins.duplicate()
	var n := 0
	while n < home.size():
		for q: Vector3i in back.get(home[n], []):
			if not can.has(q):
				can[q] = true
				home.append(q)
		n += 1
	var out := seen.keys().filter(func(k): return not ins.has(k))
	var trap := out.filter(func(k): return not can.has(k))
	bad += 1 if out.size() > 0 else 0
	print("  %-4s %-12s %5d places from %3d starts, OUT %4d, TRAP %4d   (%d ms)" % ["ok" if out.is_empty() else "BAD", w, seen.size(), starts, out.size(), trap.size(), Time.get_ticks_msec() - t0])
	if a.has("--list"):
		for g: Array in _groups(out, seen):
			var tr: int = g.filter(func(k): return not can.has(k)).size()
			var lo := Vector3(1e9, 1e9, 1e9)
			var hi := -lo
			for k: Vector3i in g:
				lo = lo.min(seen[k][0])
				hi = hi.max(seen[k][0])
			var first: Vector3i = g[0]
			for k: Vector3i in g: # the door: a place out here that is reached from inside
				if seen[k][1] != null and ins.has(seen[k][1]):
					first = k
					break
			var from: Variant = seen[first][1]
			print("       %4d places, %4d traps, x %.0f..%.0f  z %.0f..%.0f  y %.1f..%.1f   first at %s from %s" % [g.size(), tr, lo.x, hi.x, lo.z, hi.z, lo.y, hi.y, (seen[first][0] as Vector3).snappedf(0.1), (seen[from][0] as Vector3).snappedf(0.1) if from != null else "a start"])
	if a.has("--high"):
		_high(seen)
	if a.has("--map"):
		_map(a[a.find("--map") + 1] + "/edge_%s.png" % w, seen, ins, can)


## Tops of things: how high, on what, and how much room there is.
func _high(seen: Dictionary) -> void:
	var by := {}
	for k: Vector3i in seen:
		var at: Vector3 = seen[k][0]
		var y := NAN
		for d: Vector2 in [Vector2.ZERO, Vector2(1.0, 0), Vector2(-1.0, 0), Vector2(0, 1.0), Vector2(0, -1.0)]:
			var h := lv.walk_height(at.x + d.x, at.z + d.y)
			if not is_nan(h) and h <= at.y + 0.1:
				y = h if is_nan(y) else maxf(y, h)
		if is_nan(y) or at.y - y < 0.75:
			continue
		ray.from = at + Vector3(0, 0.3, 0)
		ray.to = at - Vector3(0, 0.4, 0)
		var hit := space.intersect_ray(ray)
		var what := "?"
		var n: Node = hit.collider if not hit.is_empty() else null
		if n:
			what = str(n.name)
			while n and n != lv:
				if n is Part:
					what = "%s(%s)" % [n.id, (n.get_script() as GDScript).get_global_name()]
					break
				n = n.get_parent()
		if n == null or n == lv:
			what += " near %d,%d" % [roundi(at.x / 4.0) * 4, roundi(at.z / 4.0) * 4]
		if not by.has(what):
			by[what] = [0, at.y - y, at, seen[k][1]]
		by[what][0] += 1
		if at.y - y > by[what][1]:
			by[what][1] = at.y - y
			by[what][2] = at
	for what: String in by:
		print("       HIGH %3d places, %.1f m up on %s at %s" % [by[what][0], by[what][1], what, (by[what][2] as Vector3).snappedf(0.1)])


func _inside(at: Vector3) -> bool:
	if lv.on_way(at) or lv.on_way(at + Vector3(0.6, 0, 0)) or lv.on_way(at - Vector3(0.6, 0, 0)) or lv.on_way(at + Vector3(0, 0, 0.6)) or lv.on_way(at - Vector3(0, 0, 0.6)):
		return true
	var c: Array = lv.terrain.cols.get(Vector2i(floori(at.x), floori(at.z)), [])
	if lv.near_way(at) and (c.is_empty() or c[0] <= 1): # a stone in the water close to the way: who jumps in is back at once
		return true
	var feet := CylinderShape3D.new()
	feet.radius = 0.32
	feet.height = 0.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = feet
	q.collision_mask = Level.BUMP
	q.transform.origin = at
	for h: Dictionary in space.intersect_shape(q, 8):
		var n: Node = h.collider
		while n and n != lv: # rafts, lifts, stepping stones
			if n is Part:
				return true
			n = n.get_parent()
	return false


func _add(seen: Dictionary, back: Dictionary, queue: Array, from: Vector3i, c: Vector2i, to: Vector3) -> void:
	if _wet(to):
		return
	var k := _key(c, to.y)
	if not back.has(k):
		back[k] = []
	back[k].append(from)
	if not seen.has(k):
		seen[k] = [to, from]
		queue.append(k)


## One step to a neighbour: on the level, up as far as a jump reaches, or down any depth.
func _step(at: Vector3, c: Vector2i) -> Vector3:
	var m := _mid(c)
	var y := _below(c, at.y + UP)
	if is_nan(y):
		return Vector3.INF
	var high := maxf(at.y, y) + 0.06
	var a := Vector3(at.x, high, at.z)
	if high > at.y + 0.1 and _way(at + Vector3(0, 0.04, 0), a) < 0.98:
		return Vector3.INF
	return Vector3(m.x, y, m.y) if _way(a, Vector3(m.x, high, m.y)) > 0.98 else Vector3.INF


## A run, a jump and everything one can land on along the way.
func _leaps(at: Vector3, angle: float) -> Array:
	var out := []
	var dir := Vector3(cos(angle), 0, sin(angle))
	var p := at + Vector3(0, 0.05, 0)
	var t := 0.0
	var speed := RUN
	while t < 2.2:
		var t2 := t + 0.10
		var q := at + dir * (speed * t2 + 0.5) + Vector3(0, 0.05 + JUMP * t2 - FALL * 0.5 * t2 * t2, 0) # 0.5: one can still jump just after the edge
		var f := _way(p, q)
		if f < 1.0 or not _free(q): # bumped into something: up along it, or down in front of it. A sweep that begins inside a wall ignores that wall, so no step may end in one
			p = p.lerp(q, maxf(f - 0.05, 0.0))
			var c0 := _cell(p.x, p.z)
			var y0 := _below(c0, p.y + 0.12)
			if not is_nan(y0):
				var m0 := _mid(c0)
				out.append([c0, Vector3(m0.x, y0, m0.y)])
			break
		p = q
		t = t2
		var c := _cell(p.x, p.z)
		var y := _below(c, p.y + 0.12)
		if is_nan(y):
			if p.y < -11.0:
				break
			continue
		var m := _mid(c)
		out.append([c, Vector3(m.x, y, m.y)])
		if p.y <= y + 0.12 and t > 0.3:
			break
	return out


## Flat ground close to the way that was closed off by mistake.
func _shut(w: String) -> void:
	var may := {}
	for c: Vector2i in lv.terrain.cols:
		if not lv._way.has(c) and not is_nan(lv.walk_height(c.x + 0.5, c.y + 0.5)) and lv.near_way(Vector3(c.x + 0.5, 0, c.y + 0.5), 8):
			may[c] = true
	for c: Vector2i in may.keys():
		if not may.has(c):
			continue
		var some := [c]
		may.erase(c)
		var i := 0
		while i < some.size():
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					var d: Vector2i = some[i] + Vector2i(dx, dz)
					if may.has(d):
						may.erase(d)
						some.append(d)
			i += 1
		if some.any(func(q): return some.has(q + Vector2i.LEFT) and some.has(q + Vector2i.RIGHT) and some.has(q + Vector2i.UP) and some.has(q + Vector2i.DOWN)): # a step of a slope is no ground
			bad += 1
			print("  BAD  %-12s ground of %d square metres at %s is not on the way (layout %d)" % [w, some.size(), c, lv.world_seed])


## The same for real: with the legs, the walls and the falls of the game.
func _walk(w: String, n: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var cells: Array = lv._way.keys()
	var rim: Array = cells.filter(func(c): return not lv._way.has(c + Vector2i(2, 0)) or not lv._way.has(c - Vector2i(2, 0)) or not lv._way.has(c + Vector2i(0, 2)) or not lv._way.has(c - Vector2i(0, 2)))
	var p: Player = lv.players.orange
	lv.players.coral.frozen = true
	lv.active = "orange"
	var out := 0
	var falls := [0]
	p.fell.connect(func(_who): falls[0] += 1)
	var far := 0.0
	for i in n:
		var c: Vector2i = rim[r.randi() % rim.size()]
		var at := Vector3(c.x + 0.5, lv.terrain.height(c.x + 0.5, c.y + 0.5) + 0.05, c.y + 0.5)
		if not _free(at):
			continue
		p.teleport(at)
		var mid := Vector2.ZERO # away from where most of the way is
		for d: Vector2i in cells:
			if absi(d.x - c.x) < 6 and absi(d.y - c.y) < 6:
				mid += Vector2(c - d)
		var dir := (mid.normalized() if mid.length() > 0.5 else Vector2.RIGHT.rotated(r.randf() * TAU)).rotated(r.randf_range(-0.9, 0.9))
		for t in 230:
			if t % 34 == 33:
				dir = dir.rotated(r.randf_range(-0.7, 0.7))
			if r.randf() < 0.06:
				p.press_jump()
			p.jump_held = true
			p.move = dir
			await get_tree().physics_frame
			if p.is_on_floor() and p.platform_id == "" and not _inside(p.global_position):
				out += 1
				if out <= 4:
					print("       out at %s from %s" % [p.global_position.snappedf(0.1), at.snappedf(0.1)])
				break
			far = maxf(far, 0.0 if lv.near_way(p.global_position, 1) else (1.0 if lv.near_way(p.global_position, 2) else (2.0 if lv.near_way(p.global_position, 3) else 3.0)))
	p.move = Vector2.ZERO
	bad += 1 if out > 0 else 0
	print("  %-4s %-12s %d runs at the edge, out of the map %d times, fell and came back %d times, at most %.0f m beside the way" % ["ok" if out == 0 else "BAD", w, n, out, falls[0], far + 1.0])


func _groups(keys: Array, seen: Dictionary) -> Array:
	var left := {}
	for k: Vector3i in keys:
		left[k] = true
	var by := {}
	for k: Vector3i in keys:
		var c := Vector2i(k.x, k.z)
		if not by.has(c):
			by[c] = []
		by[c].append(k)
	var out := []
	for k: Vector3i in keys:
		if not left.has(k):
			continue
		var g := [k]
		left.erase(k)
		var i := 0
		while i < g.size():
			var c := Vector2i(g[i].x, g[i].z)
			i += 1
			for dx in range(-3, 4):
				for dz in range(-3, 4):
					for q: Vector3i in by.get(c + Vector2i(dx, dz), []):
						if left.has(q):
							left.erase(q)
							g.append(q)
		out.append(g)
	out.sort_custom(func(p, q): return p.size() > q.size())
	return out.slice(0, 14)


## From above: grey ground, green the way, orange out of it, red a trap.
func _map(file: String, seen: Dictionary, ins: Dictionary, can: Dictionary) -> void:
	var lo := Vector2i(9999, 9999)
	var hi := -lo
	for k: Vector2i in lv.terrain.cols:
		lo = lo.min(k)
		hi = hi.max(k)
	var u := 8
	var img := Image.create((hi.x - lo.x + 1) * u, (hi.y - lo.y + 1) * u, false, Image.FORMAT_RGB8)
	img.fill(Color(0.15, 0.35, 0.6))
	for k: Vector2i in lv.terrain.cols:
		var h: float = lv.terrain.cols[k][0]
		img.fill_rect(Rect2i((k - lo) * u, Vector2i(u, u)), Color.from_hsv(0, 0, clampf(0.25 + h * 0.045, 0.1, 0.9)))
	for k: Vector3i in seen:
		var at: Vector3 = seen[k][0]
		var p := Vector2i(((Vector2(at.x, at.z) - Vector2(lo)) * u).floor()) - Vector2i(2, 2)
		img.fill_rect(Rect2i(p, Vector2i(4, 4)), Color(0.2, 0.9, 0.3) if ins.has(k) else (Color(1.0, 0.65, 0.1) if can.has(k) else Color(1.0, 0.1, 0.1)))
	img.save_png(file)
