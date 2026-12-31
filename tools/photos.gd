extends Node
## Takes the pictures for the challenge menu: one inside each of the three stages,
## with the puzzle half solved and both explorers at work.
## Run it with tools/photos.sh, which also makes them small.
## godot --path . --resolution 1280x720 res://tools/photos.tscn -- <out folder> <world> ...

var make := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "tutorial": Tutorial, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore}
## Where a stage has no machine, or a better view: [x, z] the two stand around.
const SPOTS := {"creek0": [18.5, -0.4], "creek1": [35.0, 1.6], "creek2": [61.5, 1.0], "switchworks0": [13.0, 0.6], "floodworks1": [34.4, 1.0], "grove1": [44.4, 1.4]}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for w: String in a.slice(1):
		var lv: Level = make[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		if lv is Ascent:
			for who: String in ["orange", "coral"]:
				lv.set_state("tool_" + who, {"taken": true})
		await wait(0.4)
		for k in (1 if lv is Tutorial else 4 if lv is Cliff else 3): # a fourth one where there is a boss
			lv.stage = mini(k, 2)
			if k == 3:
				await _boss(lv)
			else:
				await _pose(lv, w, k)
			await wait(1.8 if k < 3 else 0.02)
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [a[0], w, k + 1])
			print("PHOTO %s %d" % [w, k + 1])
		remove_child(lv)
		lv.queue_free()
		await wait(0.1)
	get_tree().quit()


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _pose(lv: Level, w: String, k: int) -> void:
	var m: Machine = null
	for p: Part in lv.parts.values():
		if p is Machine and p.get_meta("stage", -1) == k and m == null:
			m = p
	lv.cam_yaw = [0.32, -0.12, 0.42][k]
	if lv is Tutorial: # both at the camp, waving at whoever has just started the game
		lv.cam_yaw = 0.10
		lv.players.orange.teleport(Vector3(2.3, 1.05, -0.3))
		lv.players.coral.teleport(Vector3(4.3, 1.05, -0.7))
		lv.players.orange.facing = 0.35
		lv.players.coral.facing = -0.25
		for who: String in lv.players:
			lv.players[who].do_emote("wave" if who == "coral" else "cheer", 9.0)
		lv.set_process(false) # a closer look than the game takes
		await get_tree().process_frame
		lv.cam.global_position = Vector3(3.1, 3.0, 5.1)
		lv.cam.look_at(Vector3(3.25, 1.95, -0.6))
		return
	if lv is Cliff:
		if k == 1:
			lv.set_state("pack", {"on": true, "wave": 1})
			lv.set_state("ram", {"mode": "stun", "hp": 3})
			lv.parts.ram.spot = Vector3(41.6, 16, -9.4)
			lv.players.orange.teleport(Vector3(37.6, 16.05, -8.2))
			lv.players.coral.teleport(Vector3(39.6, 16.05, -6.4))
			lv.players.orange.facing = 1.9
			lv.players.coral.facing = 2.6
			return
		await _cliff(lv, 1 if k == 0 else 4)
		return
	if w == "grove" and k == 1: # half of the stones are known already
		for id: String in ["stones_a", "stones_b"]:
			var f: Machines2.StoneField = lv.parts[id]
			lv.set_state(id, {"s": range(f.f().cfg.loose.size()).map(func(i): return 1 + int(f.f().cfg.loose[i]) if (i * 7) % 5 < 3 else 0)})
	for id: String in ["wall_a", "wall_b"] if lv is Ascent else []: # nobody keeps hanging there
		lv.set_state(id, {"on": [false, false], "round": 0, "s": lv.parts[id].rounds[0].start(), "won": 0, "m": -1})
	if m and not (m is Machines2.StoneField or m is Machines.Canal or m is Floodworks.ShiftTank):
		var r := mini(1, m.rounds.size() - 1)
		var s: Array = m.rounds[r].start()
		var way: Array = m.rounds[r].solve(s)
		for mv: int in way.slice(0, ceili(way.size() * 0.55)):
			s = m.rounds[r].step(s, mv)
		if m is Crag:
			for who: String in ["orange", "coral"]:
				lv.players[who].teleport(m.to_global(m.spot(r, s[m.idx(who)])))
			m.state = {"on": [true, true], "round": r, "s": s, "won": 0, "m": -1, "c": 0}
			m.apply({}, true)
			return
		m.state.merge({"round": r, "s": s, "won": 0}, true)
		m.apply({}, true)
	if m is Machines.TwinCarts: # both are riding, and both fields are to be seen
		await wait(0.3)
		for i in 2:
			var p: Player = lv.players[["orange", "coral"][i]]
			p.teleport((m as Machines.TwinCarts).platform_n(i).global_position + Vector3(0, 0.05, 0))
			p.facing = 0.5 - i
		await wait(0.6)
		lv.set_process(false)
		lv.cam.fov = 44.0
		lv.cam.global_position = m.global_position + Vector3(13.5, 13.0, 24.5)
		lv.cam.look_at(m.global_position + Vector3(13.5, -0.6, 6.0))
		return
	if lv is Lagoon: # all four on the frog, or on the leaf, one of them still at the edge
		lv.set_process(true)
		for p: Player in lv.players.values():
			p.set_process(true)
		if m is FrogPond:
			for s: Saddle in m.saddles:
				lv.set_state(s.id, {"by": s.only})
			var l: LagoonLogic.Frog = m.l()
			var way := l.solve(l.start())
			var to := l.start()
			for q in way.size() - 1: # as far as it takes until one sees its face
				to = l.step(to, way[q])
				if q > 1 and to[1] < 2:
					break
			await wait(0.8)
			m.state.s = to
			m._at = Vector3.ZERO
			m.apply({}, true)
			await wait(0.9)
			var pond := m as FrogPond
			if k == 0: # in the middle of a leap
				var b := pond._at + Vector3(3.4, 0, 1.2)
				pond._acts = [["leap", pond._at, b, 1.2, 1.2, 1.0]]
				await wait(0.47)
			lv.set_process(false)
			pond.set_process(false)
			for p: Player in lv.players.values():
				p.set_process(false)
			var at := pond._at if k == 0 else pond._at.lerp(pond._next.global_position, 0.4)
			lv.cam.fov = 42.0
			lv.cam.global_position = at + (Vector3(4.6, 3.0, 6.6) if k == 0 else Vector3(3.4, 6.2, 8.6))
			lv.cam.look_at(at + Vector3(0.2, 1.7 if k == 0 else 0.6, 0))
			return
		else:
			var way: Array = m.logic().solve(m.state.s)
			for q in 3:
				lv.set_state(m.id, {"s": m.logic().step(m.state.s, way[q])})
		await wait(1.2)
		return
	if lv is SeasonShore: # a new season is just running over the lake
		var f := m as YearField
		var was: int = [YearLogic.SPRING, YearLogic.SUMMER, YearLogic.WINTER][k]
		var now: int = [YearLogic.WINTER, YearLogic.SPRING, YearLogic.AUTUMN][k]
		var r: int = [0, 1, 0][k]
		lv.set_process(true)
		f.state = {"round": r, "s": f.rounds[r].start(), "won": 0}
		f.state.s[4] = was
		if k == 1:
			f.state.s[5] = f.y().cfg.order.size()
		for i in 4: # on their islands, but for the one who rings
			if i != now:
				f.state.s[i] = f.y().cfg.goal[i]
		f.apply({}, true)
		for p: Player in lv.players.values():
			p.set_process(true)
			p.teleport(f.home(p.who))
			p.facing = 0.5
		lv.players[lv.crew()[now]].teleport(f.bells[0].global_position + Vector3(0.9, 0.05, 0.9))
		(lv as SeasonShore).year.set_process(true)
		(lv as SeasonShore).year.turn(was, Vector3.ZERO, true)
		await wait(3.0)
		var s: Array = f.state.s.duplicate()
		s[4] = now
		lv.set_state(f.id, {"s": s, "rung": [1, now, 0]})
		(lv as SeasonShore).year.turn(now, f.bells[0].global_position)
		await wait([0.80, 0.95, 0.80][k])
		lv.set_process(false)
		f.set_process(false)
		(lv as SeasonShore).year.set_process(false)
		lv.cam.fov = 44.0
		lv.cam.global_position = f.global_position + Vector3(7.4, 10.4, 15.6)
		lv.cam.look_at(f.global_position + Vector3(8.2, -0.4, -0.6))
		return
	if lv is PenguinPass: # it flies, from one to the next
		(lv as PenguinPass).night.want = PenguinPass.DARK[k]
		(lv as PenguinPass).night.jump()
		var f := m as TossField
		f.state = {"round": 1 if k == 1 else 0, "s": f.rounds[1 if k == 1 else 0].start(), "won": 0, "dir": 0}
		f.apply({}, true)
		lv.set_process(true)
		for p: Player in lv.players.values():
			p.set_process(true)
			p.teleport(f.asides[lv.crew().find(p.who)].global_position)
		await wait(0.8)
		var way: Array = f.t().solve(f.state.s)
		for q in 3 if k != 1 else 2: # so many moves, and in the middle of the last one the picture is taken
			var mv: int = way[q]
			var who: String = f.t().who(mv)
			if mv >= 8:
				f.press(who, TossField.TURN + (mv - 8) / 4 % 4)
				lv.players[lv.crew()[(mv - 8) % 4]].teleport(f.stand_at(f.ring()))
				await wait(0.6)
			f.press(who, mv if mv < 8 else TossField.THROW)
			if q < (2 if k != 1 else 1):
				await wait(1.6)
		while f._flights.is_empty() or f._flights.since / f._flights.time < 0.45:
			await get_tree().process_frame
		var mid: Vector3 = f._chick.global_position
		f.set_process(false)
		f._chick.set_process(false)
		lv.set_process(false)
		lv.cam.fov = 44.0
		lv.cam.global_position = f.global_position + Vector3(1.6 + (mid.x - f.global_position.x) * 0.3, 7.8, 13.6)
		lv.cam.look_at(f.global_position.lerp(mid, 0.25) + Vector3(0, 0.2, 0.6))
		return
	if lv is Meadow: # almost solved: one of them is still on the way
		lv.set_process(true)
		(lv as Meadow).night.want = Meadow.DARK[k]
		(lv as Meadow).night.jump()
		for p: Player in lv.players.values():
			p.set_process(true)
		if m is SpotField:
			var f := m as SpotField
			f.state = {"round": 1 if k == 0 else 2, "s": f.rounds[0].start(), "won": 0}
			f.apply({}, true)
			await wait(0.5)
			for who: String in lv.crew():
				lv.players[who].teleport(f.asides[lv.crew().find(who)].global_position)
			var way: Array = f.logic().solve(f.state.s)
			for q in way.size() - (1 if k == 0 else 0):
				var to: int = way[q] % f.l().span()
				var who: String = f.logic().who(way[q])
				if to < f.l().many():
					lv.players[who].teleport(f.global_position + f.at(to) + Vector3(0, 0.05, 0))
					lv.players[who].facing = 0.4
					await wait(0.6)
				else:
					f.press(who, way[q])
					await wait(0.8)
		else:
			var f := m as BeamField
			var way: Array = m.logic().solve(m.logic().start())
			f.state = {"round": 0, "won": 0, "s": m.logic().walk(m.logic().start(), way.slice(0, 4))}
			f.apply({}, true)
			for who: String in lv.crew():
				lv.players[who].teleport(f.home(who))
			await wait(1.2)
			var who: String = m.logic().who(way[4])
			lv.players[who].teleport(f.part_for(way[4]).global_position)
			lv.set_process(false)
			lv.cam.fov = 44.0
			lv.cam.global_position = f.global_position + Vector3(8.6, 8.6, 14.0)
			lv.cam.look_at(f.global_position + Vector3(6.3, 0.6, 0.6))
			lv._use(who, f.part_for(way[4]).id, true, f.part_for(way[4]).global_position)
			while f.gliders[lv.crew().find(who)]._t < 0.5:
				await get_tree().process_frame
			f.gliders[lv.crew().find(who)].set_process(false)
		return
	if lv is Ruins: # all four: on their tiles, or each behind their button
		for i in 4:
			var who: String = lv.crew()[i]
			var at: Vector3 = m.view_at
			if k == 0:
				var tiles := range(m.logic().moves()).filter(func(t): return m.logic().who(t) == who)
				at = lv.parts["lamps_t%d" % tiles[-1 if i % 2 else 0]].global_position
			else:
				at = lv.parts["%s_%d" % [m.id, i]].global_position + Vector3(0, 0, 1.05)
			lv.players[who].teleport(at + Vector3(0, 0.1, 0))
			lv.players[who].facing = PI if k else [0.6, -0.5, 0.2, -0.3][i]
		return
	var x := 0.0
	var z := 0.0
	if SPOTS.has(w + str(k)):
		x = SPOTS[w + str(k)][0]
		z = SPOTS[w + str(k)][1]
	elif m:
		x = m.view_at.x
		z = m.view_at.z + 4.4
	for i in 2:
		var who: String = ["orange", "coral"][i]
		var at := _free(lv, x + (-1.1 if i == 0 else 1.3), z + (0.2 if i == 0 else -0.5))
		lv.players[who].teleport(at)
		var to := (m.view_at if m else at + Vector3(0, 0, -3)) - at
		lv.players[who].facing = atan2(to.x, to.z) + (0.5 if i == 0 else -0.5)


## Low behind the two explorers, looking up at the boss with its wings spread.
func _boss(lv: Cliff) -> void:
	for j in 5:
		lv.set_state("wall_%d" % (j + 1), {"won": 1, "round": 1})
	for who: String in ["orange", "coral"]:
		lv.hold_wall(who, null, Vector2.ZERO)
		lv.players[who].teleport(Vector3(60.7 if who == "orange" else 64.3, 46.05, -22.9 if who == "orange" else -23.3))
	await wait(1.0)
	lv.started = false # nothing moves by itself now, and the picture has its own camera
	lv.set_process(false)
	var e: StormEagle = lv.parts.storm
	e.state.mode = "enter" # wings wide open, screaming, with lightning on both sides
	e.state.ropes = 0
	e.spot = Vector3(62.6, 47.0, -27.4)
	e._was = e.spot
	e._to_yaw = -0.12
	e._t = 1.5
	e._done.clear()
	e.sky.want = 1.0
	e.sky.power = 1.0
	e.rig.place(e.spot, -0.12, "roar")
	for who: String in ["orange", "coral"]:
		var p: Player = lv.players[who]
		p.start_aim()
		var d: Vector3 = e.spot + Vector3(0, 1.6, 0) - p.global_position - Vector3(0, 1.4, 0)
		p.aim_yaw = atan2(d.x, d.z)
		p.aim_pitch = 0.18
	lv.cam.fov = 48.0
	lv.cam.global_position = Vector3(61.4, 47.75, -17.4)
	lv.cam.look_at(Vector3(62.5, 48.35, -27.0))
	while e._t < 1.62:
		await get_tree().process_frame


## One hangs on the rock, the other helps from the balloon; seen from the basket.
func _cliff(lv: Cliff, i: int) -> void:
	for j in i:
		lv.set_state("wall_%d" % (j + 1), {"won": 1, "round": 1})
	var w: FreeWall = lv.cliffs[i]
	var s := w.cl().start()
	for m: int in w.cl().solve(s):
		if s[0] >= FreeWall.W * 3 and w.cl().who(m) == w.cl().helper():
			break
		s = w.cl().step(s, m)
	var b := lv.balloon()
	b.state = {"stop": 3 if i == 1 else 5}
	b.apply({}, true)
	w.state.s = [-1] + s.slice(1)
	w.apply({}, true)
	await get_tree().physics_frame
	var h: Player = lv.players[w.cl().helper()]
	h.teleport(b.platform().global_position + Vector3(0.2, 0.05, 0))
	h.facing = PI
	lv.hold_wall(w.climber(), w, w.middle(s[0]))
	lv.active = w.cl().helper()


## Closest spot where an explorer fits.
func _free(lv: Level, x: float, z: float) -> Vector3:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.4
	c.height = 1.4
	q.shape = c
	q.collision_mask = Level.BUMP
	for r in 14:
		for n in maxi(r * 6, 1):
			var p := Vector2(x, z) + Vector2.from_angle(TAU * n / maxi(r * 6, 1)) * r * 0.5
			var y := lv.walk_height(p.x, p.y)
			if is_nan(y):
				continue
			q.transform.origin = Vector3(p.x, y + 0.85, p.y)
			if lv.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return Vector3(p.x, y + 0.02, p.y)
	return Vector3(x, 1.02, z)
