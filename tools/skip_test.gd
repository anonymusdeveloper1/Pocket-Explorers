extends Node
## Tries to cheat: from many spots in every room it runs and jumps in all
## directions, even from on top of levers and signs, and must never end up past
## a closed gate. In the climbing worlds it also cheats with the tools and on the
## walls, alone, while the friend stands still. godot --headless --fixed-fps 60 res://tools/skip_test.tscn -- <world> <seed> [--open]
## --open is the control run: gates stand open, and climbing walls are full of holds
## with both explorers on them. The test must then report that cheating works.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var lv: Level = {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore, "tutorial": Tutorial}[a[0]].new()
	lv.world_seed = int(a[1])
	lv.offline = true
	add_child(lv)
	await get_tree().physics_frame
	if lv is Ascent and lv.free_aim():
		await _free_climbers(lv, a)
		return
	if lv is Ascent:
		await _climbers(lv, a)
		return
	if a.has("--open") and lv._walls: # control run: does the test notice missing barriers?
		lv._walls.queue_free()
	var p: Player = lv.players.orange
	var r := RandomNumberGenerator.new()
	r.seed = 99
	var gates: Array = [24.5, 46.5, Creek.GATE_X + 0.5] if lv is Creek else (lv as Trail).rooms.map(func(q): return q[1] + 0.5)
	var starts: Array = range(3).map(func(k): return lv.spawn(k, "orange").x - 1.0)
	var rail: Fence = lv.parts.get("boss_fence")
	if lv.parts.has("gate_boss"): # the third room ends at the door of the boss, and its hall is a room of its own
		var door: float = lv.parts.gate_boss.global_position.x
		gates.insert(2, door)
		starts.append(door + 1.4)
		if a.has("--open") and rail:
			rail._wall.set_deferred("disabled", true)
	var behind := 0
	var bad := 0
	var tries := 0
	var stop := Time.get_ticks_msec() + 32000
	while Time.get_ticks_msec() < stop:
		var k := tries % gates.size()
		tries += 1
		lv.stage = mini(k, 2)
		var lo: float = starts[k]
		var at := Vector3.INF
		var perch: Array = lv.parts.values().filter(func(q): return (q is Lever or q is Knob or q is Board) and q.global_position.x > lo and q.global_position.x < gates[k] and not (q is Machines.TilePad) and q.global_position.y > -20.0)
		if tries % 2 and perch.size() > 0: # start on top of something tall
			at = perch[r.randi() % perch.size()].global_position + Vector3(0, 2.0, 0)
		else:
			for i in 60:
				var x := r.randf_range(maxf(lo, gates[k] - 12.0), gates[k] - 0.8)
				var z := r.randf_range(-9 if lv is Creek else -7.9, 10)
				if k == 3 and rail and _behind(rail, Vector3(x, 0, z)) > -0.6:
					continue
				if lv.terrain.is_safe(Vector3(x, lv.terrain.height(x, z), z), 0.4):
					at = Vector3(x, lv.terrain.height(x, z) + 0.1, z)
					break
		if at == Vector3.INF:
			continue
		p.teleport(at)
		var dir := Vector2.RIGHT.rotated(r.randf_range(-1.5, 1.5))
		for t in 200:
			if t % 9 == 0:
				p.press_jump()
			if t % 60 == 59:
				dir = dir.rotated(r.randf_range(-1.6, 1.6))
			p.jump_held = true
			p.move = dir
			await get_tree().physics_frame
			if k == 3 and rail and _behind(rail, p.global_position) > 0.7:
				behind += 1
				if behind <= 3: print("SKIP %s behind the rail of the boss, from %s ended %s" % [a[0], at.snappedf(0.1), p.global_position.snappedf(0.1)])
				break
			if p.global_position.x > gates[k] + 0.9:
				bad += 1
				if bad <= 3: print("SKIP %s room %d from %s ended %s" % [a[0], k, at.snappedf(0.1), p.global_position.snappedf(0.1)])
				break
	print("CHEAT" + (" (barriers off)" if a.has("--open") else "") + " %-12s %d attempts, %d got past a closed gate" % [a[0], tries, bad] + (", %d behind the rail of the boss" % behind if rail else ""))
	get_tree().quit()


## How far a place is behind the rail, seen from the door.
func _behind(f: Fence, at: Vector3) -> float:
	var way := f.to - f.from
	var out := Vector3(-way.z, 0, way.x).normalized() # to the side on which the explorers are
	return -(at - f.from).dot(out)


## Free climbing: from the start, and from every point where the plan needs the
## helper next, the climber runs, climbs and leaps about alone. It must never get
## onto the ledge. The helper tries to climb too, and to jump out of the basket.
func _free_climbers(lv: Cliff, a: PackedStringArray) -> void:
	var open := a.has("--open")
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for who: String in ["orange", "coral"]:
		lv.set_state("tool_" + who, {"taken": true})
	for i in 3:
		await get_tree().physics_frame
	var bad := {"ledge": 0, "helper": 0, "gate": 0}
	var tries := 0
	var leaps := 0
	var stop := Time.get_ticks_msec() + 34000
	while Time.get_ticks_msec() < stop:
		var i := tries % 5
		var helper_tries := tries % 4 == 3
		tries += 1
		lv.stage = 0 if i < 2 else 2
		for j in 5: # the sections below are done, this one and those above are not
			lv.set_state("wall_%d" % (j + 1), {"won": 1 if j < i else 0, "round": 1 if j < i else 0, "s": lv.cliffs[j].cl().start()})
		var w: FreeWall = lv.cliffs[i]
		var b := lv.balloon()
		b.state = {"stop": 1 + 2 * (i if i < 2 else i - 2)}
		b.apply({}, true)
		var c := w.cl()
		if open:
			c.g = c.g.replace(".", "#")
			c._index()
		var s := c.start()
		var ends := [s]
		if not open:
			for m: int in c.solve(s): # every state in which the helper has to act next
				if c.who(m) == c.helper():
					ends.append(s)
				s = c.step(s, m)
			s = ends[r.randi() % ends.size()]
		w.state.s = [-1] + s.slice(1)
		w.apply({}, true)
		await get_tree().physics_frame
		var who := c.helper() if helper_tries else c.climber
		var p: Player = lv.players[who]
		var mate: Player = lv.players[lv.other(who)]
		lv.active = who
		mate.move = Vector2.ZERO
		mate.teleport(lv.spawn(lv.stage, mate.who))
		if helper_tries and tries % 8 < 4:
			p.teleport(b.platform().global_position + Vector3(0, 0.05, 0))
		elif s[0] >= 0 and not helper_tries:
			lv.hold_wall(who, w, w.middle(s[0]))
		else:
			p.teleport(w.global_position + Vector3(r.randf_range(-5, 5), 0.05, 1.2))
		var dir := Vector2(r.randf_range(-1, 1), -1).normalized()
		var trail := [] # the cells on the way, to understand a shortcut
		for t in 420:
			var now_: String = ("%s" % Cling.at(w.cell_at(p.grip)) + ("*" if not p._leap.is_empty() else "")) if p.cling == w else ("other wall" if p.cling else "air %s" % p.global_position.snappedf(0.5))
			if trail.is_empty() or trail[-1] != now_:
				trail.append(now_)
			if t % 40 == 0:
				dir = Vector2(r.randf_range(-1, 1), r.randf_range(-1.2, 0.5)).normalized()
			if t % 13 == 0:
				p.press_jump()
				leaps += 1
			p.jump_held = true
			p.move = dir
			await get_tree().physics_frame
			if p.global_position.y > w.ledge() - 0.25 and p.platform_id == "" and p.cling == null:
				var what := "helper" if helper_tries else "ledge"
				bad[what] += 1
				if bad[what] <= 3:
					print("SKIP cliff section %d: %s got up alone to %s from state %s\n    rows from the top: %s\n    way: %s" % [i + 1, who, p.global_position.snappedf(0.1), s, range(c.h - 1, -1, -1).map(func(y): return c.g.substr(y * Cling.W, Cling.W)), trail.slice(-26)])
				break
			if p.global_position.x > Ascent.X[lv.stage][1] + 1.5:
				bad.gate += 1
				break
		p.move = Vector2.ZERO
	print("CHEAT" + (" (open)" if open else "") + " cliff        %d attempts, %d leaps: %d got onto a ledge alone, %d as helper, %d past a gate" % [tries, leaps, bad.ledge, bad.helper, bad.gate])
	get_tree().quit()


## Never past a closed gate, never up on a terrace that was not climbed together.
func _climbers(lv: Ascent, a: PackedStringArray) -> void:
	var open := a.has("--open")
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for who: String in ["orange", "coral"]:
		lv.set_state("tool_" + who, {"taken": true})
	for i in 3: # the gates close their doors at the end of the first frame
		await get_tree().physics_frame
	if open:
		for k in 3:
			(lv.parts["gate_%d" % k] as Gate)._shape.disabled = true
		for w: String in ["wall_a", "wall_b"]:
			for l: Climb in lv.parts[w].rounds:
				l.g = "=".repeat(7) + "o".repeat(l.n - 14) + "=".repeat(7)
	await get_tree().physics_frame
	var bad := {"gate": 0, "terrace": 0, "wall": 0}
	var tries := 0
	var steps := 0
	var tools := 0
	var stop := Time.get_ticks_msec() + 34000
	while Time.get_ticks_msec() < stop:
		var k := tries % 3
		var on_wall := k != 1 and tries % 2 == 0
		var who: String = ["orange", "coral"][(tries / 2) % 2]
		tries += 1
		lv.active = who
		lv.stage = 9 # the rules rest, so nothing opens by itself
		for w: String in ["wall_a", "wall_b"]:
			lv.set_state(w, {"on": [false, false], "round": 0, "s": lv.parts[w].rounds[0].start(), "won": 0, "m": -1})
		lv.stage = k
		var p: Player = lv.players[who]
		var mate: Player = lv.players[lv.other(who)]
		var wall: Crag = null
		if k != 1:
			wall = lv.parts["wall_a" if k == 0 else "wall_b"]
			mate.teleport(wall.to_global(wall.spot(0, wall.cell(mate.who))))
			if tries % 4 < 2 or open: # the friend hangs on but does nothing
				wall.host_use(mate.who, true)
		else:
			mate.teleport(lv.spawn(k, mate.who))
		if on_wall:
			wall.set("state", wall.state)
			p.teleport(wall.to_global(wall.spot(0, wall.cell(who))))
			wall.host_use(who, true)
		else:
			var perch: Array = lv.parts.values().filter(func(q): return (q is Knob and not q is GearPad or q is Board or q is Lever or q is GearStand) and q.get_meta("stage") == k and q.global_position.y < lv.high[k] + 1.0)
			if tries % 3 == 0 and perch.size() > 0:
				p.teleport(perch[r.randi() % perch.size()].global_position + Vector3(0, 2.4, 0))
			else:
				var found := false
				for i in 200:
					var x := r.randf_range(Ascent.X[k][0], Ascent.X[k][1] - 0.6)
					var z := r.randf_range(-21.0 if k == 1 else Ascent.PLANE[k], 8.0)
					if lv.walk_height(x, z) == lv.high[k]:
						p.teleport(Vector3(x, lv.high[k] + 0.1, z))
						found = true
						break
				if not found:
					continue
		var gate: float = Ascent.X[k][1] + 0.9
		var dir := Vector2.RIGHT.rotated(r.randf_range(-PI, PI))
		for t in 1300 if open else 420:
			if t % 9 == 0:
				p.press_jump()
			p.jump_held = true
			if p.mount:
				if t % 14 == 0:
					dir = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.UP, Vector2.UP if open else Vector2.DOWN][r.randi() % 5]
					steps += 1
				if t % 23 == 0:
					lv.press_gear(true)
					p.aim_dir = r.randi() % 4
					lv.press_gear(false)
					tools += 1
				if r.randf() < 0.004:
					lv.press_use(true)
				if open and t % 14 == 7: # both climb
					wall.tap(mate.who, [0, 1, 2, 2, 2][r.randi() % 5] + 4 * wall.idx(mate.who))
			else:
				if open and k == 1: # the control heads for the open gate
					var g := lv.parts.gate_1.global_position as Vector3
					dir = Vector2(g.x + 2.0 - p.global_position.x, (g.z - p.global_position.z) * 3.0).normalized().rotated(r.randf_range(-0.8, 0.8))
				elif t % 60 == 59:
					dir = Vector2.RIGHT.rotated(r.randf_range(-1.8, 1.8))
				if t % 40 == 0:
					lv.press_gear(true)
					lv.press_gear(false)
					tools += 1
				if wall and r.randf() < 0.01:
					lv.press_use(true)
			p.move = dir
			await get_tree().physics_frame
			var at := p.global_position
			var up: float = lv.high[k + 1]
			if at.x > gate:
				bad.gate += 1
			elif wall and wall.solved():
				bad.wall += 1
			elif wall and p.mount == null and at.y > up - 0.6:
				bad.terrace += 1
			else:
				continue
			if bad.values().max() <= 2 and not open:
				print("SKIP %s room %d %s ended %s" % [a[0], k, who, at.snappedf(0.1)])
			break
		p.move = Vector2.ZERO
		mate.move = Vector2.ZERO
	print("CHEAT%s %-10s %d attempts, %d wall moves, %d tool uses: past a gate %d, on a terrace %d, wall climbed alone %d" % [" (control)" if open else "", a[0], tries, steps, tools, bad.gate, bad.terrace, bad.wall])
	get_tree().quit()
