extends Node
## SHOW ME: in every stage of every world, for both explorers and without a companion, something lights up. And it is
## the right thing: whoever does only what lights up solves the puzzle.
## godot --headless --path . res://tools/guide_test.tscn [-- world ...]

const MACHINES := {"switchworks": [1, 2], "lighthouse": [0, 1, 2], "floodworks": [0], "skyrail": [0, 1, 2], "grove": [0, 2], "mine": [0, 1, 2], "observatory": [0, 1, 2], "cliff": [1], "falls": [1], "clockwork": [1], "tree": [1], "giant": [1], "ruins": [0, 1, 2]}
var lv: Level
var hud: Hud
var layer: CanvasLayer
var bad := 0
var seen := 0


func _ready() -> void:
	Settings.keep = false
	Settings.lessons = FirstSteps.LESSONS.map(func(l): return l[0])
	var only := OS.get_cmdline_user_args()
	for w: String in ["creek", "switchworks", "lighthouse", "floodworks", "skyrail", "grove", "mine", "observatory", "cliff", "falls", "clockwork", "tree", "giant", "ruins", "lagoon", "meadow", "penguins", "seasons"]:
		if not only.is_empty() and not w in only:
			continue
		await _begin(w)
		await _all_stages(w)
		for s: int in MACHINES.get(w, []):
			await _begin(w)
			await _follow(w, s)
		await _begin(w)
		await _loads(w)
		await _begin(w)
		await _feet(w)
		for s: int in MACHINES.get(w, []).filter(func(q): return q < 2).slice(0, 1):
			await _begin(w)
			await _gate(w, s)
		if w in ["creek", "grove", "giant"]:
			await _begin(w)
			await _hop(w)
		if has_method("_more_" + w):
			await _begin(w)
			await call("_more_" + w)
	print("GUIDE-TEST %s, %d places looked at" % ["ok" if bad == 0 else "%d BAD" % bad, seen])
	get_tree().quit(0 if bad == 0 else 1)


func check(what: String, ok: bool, more := "") -> void:
	bad += 0 if ok else 1
	if not ok or more != "":
		print("  %s %s %s" % ["ok  " if ok else "BAD ", what, more])


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func _begin(w: String) -> void:
	if lv:
		remove_child(layer)
		layer.queue_free()
		remove_child(lv)
		lv.queue_free()
	lv = PhraseTest.make(w)
	lv.world_seed = 7
	lv.offline = true
	add_child(lv)
	layer = CanvasLayer.new()
	add_child(layer)
	hud = Hud.new(lv)
	layer.add_child(hud)
	await wait(0.25)


func _at(s: int) -> void:
	lv.stage = s
	if lv is Ascent:
		for who: String in ["orange", "coral"]:
			lv.set_state("tool_" + who, {"taken": true})
	for who: String in lv.crew():
		lv.players[who].teleport(lv.spawn(s, who))
	await wait(0.15)


## What lights up for this explorer when they ask for it.
func _ask(who: String) -> Array[Guide.Mark]:
	lv.active = who
	hud.show_me()
	for i in 240:
		if not hud.guide.marks.is_empty() or hud.guide.button != "" or hud.guide.left <= 0.0:
			break
		await get_tree().process_frame
	return hud.guide.marks


func _all_stages(w: String) -> void:
	for s in 4 if lv.has_boss() else 3:
		if s < 3:
			await _at(s)
		else:
			lv.skip_to_boss()
			await wait(0.3)
			var den: Pack = lv.parts.pack_boss
			if not den.start_at.is_empty():
				lv.players.orange.teleport(den.start_at[0])
				lv.players.coral.teleport(den.start_at[1])
			await wait(4.0) # until the fight has begun
		for who: String in lv.crew():
			var m := await _ask(who)
			var at := hud.guide.first()
			seen += m.size()
			var near := at != Vector3.INF and at.distance_to(lv.players[who].global_position) < 60.0
			check("%s, stage %d, %s: %s" % [w, s + 1, who, lv.objective(who)], near or hud.guide.button != "", "" if near else "marks %d at %s, button '%s'" % [m.size(), at, hud.guide.button])
			hud.guide.stop()
			await wait(0.35)


## Only what lights up is pressed, by whoever it lights up for.
func _follow(w: String, s: int) -> void:
	if w == "cliff": # without the wolves
		lv.set_state("pack", {"on": false, "done": true})
	await _at(s)
	var m := hud.guide.machine()
	if m == null:
		check("%s, stage %d has a puzzle" % [w, s + 1], false)
		return
	if m is Machines.TwinCarts:
		for k in 2: # both on their carts
			lv.players[["orange", "coral"][k]].teleport(m.platform_n(k).global_position + Vector3(0, 0.6, 0))
		await wait(0.6)
	var n := 0
	var quiet := 0
	while not m.solved() and n < 260 and quiet < 40:
		var done := false
		for who: String in lv.crew():
			if m.busy > 0.0 or m.state.get("won", 0) > m.state.round:
				break
			for q in await _ask(who):
				var k: Part = lv.parts.get(q.id)
				if k is Knob and k.machine == m and m.logic().who(m.logic().moves() - 1 if k.index == 99 else k.index) in ["", who] and k.ask_word(who) == "" and k is GearPad:
					lv.players[who].teleport(k.global_position)
				if k is Knob and k.machine == m and m.can(who, k.index):
					m.tap(who, k.index)
					done = true
					n += 1
				elif q.id == "" and lv.free_aim():
					for t: Array in lv.targets(who):
						if (t[1] as Vector3).distance_to(q.at.call()) < 0.1:
							m.press(who, int((t[0] as String).get_slice("@", 1)))
							done = true
							n += 1
				if done:
					break
			hud.guide.stop()
			if done:
				break
		quiet = 0 if done else quiet + 1
		for i in 240:
			await get_tree().physics_frame
			if m.busy <= 0.0 and m.state.get("won", 0) <= m.state.round:
				break
		await get_tree().process_frame
	check("%s, stage %d: solved by doing what lights up" % [w, s + 1], m.solved(), "%d moves" % n)


## The footsteps go round everything solid, from anywhere on the way to every thing of a stage.
func _feet(w: String) -> void:
	var g := hud.guide
	var space := lv.get_world_3d().direct_space_state
	var ways := 0
	var through := {}
	for s in 3:
		await _at(s)
		var here: Vector3 = lv.players.orange.global_position
		g.show(PackedStringArray(["gate"]), 3.0)
		for p: Part in lv.parts.values():
			if p.get_meta("stage", -1) != s or not (p is Knob or p is Board or p is Gate or p is Lever or p is Weight) or absf(p.global_position.y - here.y) > 0.6:
				continue
			for from: Vector3 in [here, here + Vector3(3, 0, 2), here + Vector3(6, 0, -2)]:
				if not lv.on_way(from):
					continue
				var feet := g._way(from, p.global_position)
				ways += int(feet.size() > 1)
				for f in feet:
					var q := PhysicsPointQueryParameters3D.new()
					q.position = f + Vector3(0, 0.7, 0)
					q.collision_mask = Level.BUMP | Level.BEAST
					for hit: Dictionary in space.intersect_point(q, 2):
						through[(hit.collider as Node).get_parent().name if hit.collider is Node else "?"] = true
		g.stop()
	check("%s: footsteps go round everything" % w, through.is_empty(), "%d ways%s" % [ways, "" if through.is_empty() else ", through %s" % [through.keys()]])


## The bridge is a way only while it is down, and what you have asked for is not put out by a new task.
func _more_creek() -> void:
	await _at(0)
	var g := hud.guide
	var from: Vector3 = lv.players.orange.global_position
	var far: Vector3 = lv.parts.latch.global_position
	g.show(PackedStringArray(["gate"]), 3.0)
	check("no footsteps to the other bank while the bridge is up", g._way(from, far).is_empty())
	lv.set_state("bridge", {"latched": true, "down": true})
	await wait(1.2)
	var feet := g._way(from, far)
	check("footsteps toward the bridge when it is down", feet.size() > 6)
	feet = g._way(Vector3(7.0, 1, 2.5), far)
	check("footsteps over the bridge", Array(feet).any(func(f): return f.x > 9.0 and f.x < 12.0) and Array(feet).all(func(f): return absf(f.z) < 1.4 or f.x < 8.0 or f.x > 13.5), str(feet.size()))
	await _ask("orange")
	var left := g.left
	hud._show_task("Cross the bridge now")
	check("a new task does not put out SHOW ME", g.left >= left - 0.1 and g.asked())


## One press shows one step.
## First your own stone on the shore, then the seat of whoever has the next move, and it goes along with the frog.
func _more_lagoon() -> void:
	await _at(0)
	var m: FrogPond = lv.parts.frog
	var marked := await _ask("orange")
	check("before the ride: Rusty's stone on the shore", marked.size() == 1 and marked[0].id == m.saddles[0].id, str(marked.map(func(q): return q.id)))
	for s in m.saddles:
		lv._use(s.only, s.id, true, s.global_position)
	await wait(1.2)
	hud.guide.stop()
	marked = await _ask("orange")
	var next: Saddle = m.saddles[m.logic().solve(m.state.s)[0]]
	check("on the frog: the seat of the one whose turn it is", marked.size() == 1 and marked[0].at.call().distance_to(next.place().origin) < 0.3, str(marked.map(func(q): return q.at.call())))


## First a place to stand, then somebody's shoulders, then the stone at the end of a bridge.
func _more_meadow() -> void:
	await _at(0)
	var m: SpotField = lv.parts.garden
	var mv: int = m.logic().solve(m.state.s)[0]
	var marked := await _ask(m.logic().who(mv))
	check("in the garden: the place where to stand", marked.size() == 1 and marked[0].at.call().distance_to(m.global_position + m.at(mv % m.l().span())) < 0.3, str(marked.map(func(q): return q.at.call())))
	hud.guide.stop()
	await _at(2)
	var b: BeamField = lv.parts.beam1
	mv = b.logic().solve(b.state.s)[0]
	marked = await _ask(b.logic().who(mv))
	check("at the bridges: the stone from which to glide", marked.size() == 1 and marked[0].id == b.part_for(mv).id, str(marked.map(func(q): return q.id)))


## The bell that has to be rung, and then the island to which one of them walks.
func _more_seasons() -> void:
	await _at(0)
	var m: YearField = lv.parts.year1
	var way := m.y().solve(m.state.s)
	var by := m.y().who(way[0])
	var marked := await _ask(by)
	check("first the bell", way[0] < 4 and marked.size() == 1 and marked[0].at.call().distance_to(m.bells[0].global_position) < 0.3, str([way, marked.map(func(q): return q.at.call())]))
	hud.guide.stop()
	m.press(by, way[0])
	await wait(1.5)
	way = m.y().solve(m.state.s)
	by = m.y().who(way[0])
	marked = await _ask(by)
	check("then the next island", way[0] >= 8 and marked.size() >= 1 and marked[0].at.call().distance_to(m.part_for(way[0]).global_position) < 0.3, str([way, marked.map(func(q): return q.at.call())]))


## The baby on its heap of snow, and then the ring in which it has to land.
func _more_penguins() -> void:
	await _at(0)
	var m: TossField = lv.parts.toss1
	var way := m.t().solve(m.state.s)
	var by := m.t().who(way[0])
	var marked := await _ask(by)
	check("first the baby penguin", marked.size() == 1 and marked[0].at.call().distance_to(m.mound.global_position) < 0.3, str(marked.map(func(q): return q.at.call())))
	hud.guide.stop()
	m.press(by, way[0])
	await wait(1.0)
	marked = await _ask(by)
	var c := m.t().aim(m.state.s[0], TeamLogic.FOUR.find(by), (way[1] - 8) / 4 % 4)
	check("then where it has to land", marked.size() >= 1 and marked[0].at.call().distance_to(m.stand_at(c)) < 0.3, str(marked.map(func(q): return q.at.call())))


func _more_grove() -> void:
	await _at(0)
	var m := hud.guide.machine()
	var marked := await _ask("orange")
	var k: Knob = lv.parts.get(marked[0].id)
	m.tap(m.logic().who(k.index), k.index)
	if m.logic().who(k.index) != "orange": # the friend's move does not count
		await wait(0.8)
		marked = hud.guide.marks
		k = lv.parts.get(marked[0].id)
		m.tap("orange", k.index)
	await wait(1.6)
	check("after your step the light is out", hud.guide.left <= 0.0, "%.1f s left" % hud.guide.left)


## On the summit nobody is sent back to the wall.
func _more_falls() -> void:
	lv.skip_to_boss()
	await wait(4.0)
	check("a finished wall does not light up", hud.guide.find("wall", "orange").is_empty() and hud.guide.find("wall", "coral").is_empty())


## A dizzy ram is for the friend's bow: the friend and the ram light up, and not the eagle on the summit.
func _more_cliff() -> void:
	await _at(1)
	lv.players.orange.teleport(Vector3(36.0, 16.05, -7.6))
	lv.players.coral.teleport(Vector3(41.0, 16.05, -7.0))
	lv.set_state("pack", {"on": true, "wave": 1, "done": false})
	for id: String in ["wolf_1", "wolf_2"]:
		lv.set_state(id, {"mode": "gone"})
	lv.parts.ram.spot = Vector3(38.5, 16, -10.0)
	lv.set_state("ram", {"mode": "stun", "hp": 3})
	await wait(0.3)
	var marked := await _ask("orange")
	check("the dizzy ram", not marked.is_empty() and marked.all(func(q): return q.at.call().distance_to(Vector3(38.5, 17, -8.5)) < 5.0), str(marked.map(func(q): return q.at.call())))
	lv.set_state("ram", {"mode": "gone"})
	await wait(0.1)
	var up := hud.guide.find("boss", "orange")
	check("when nobody is left nothing points at the storm eagle", up.is_empty(), "" if up.is_empty() else str(up[0].at.call()))
	lv.set_state("pack", {"wave": 0})
	lv.set_state("ram", {"mode": "away", "hp": 3})
	await wait(0.1)
	up = hud.guide.find("boss", "orange")
	check("between the wolves and the ram it points at where the ram will come", not up.is_empty() and up[0].at.call().y < 30.0, "" if not up.is_empty() else "nothing")


## SHOW ME for the last step of a puzzle: once it is made, the light goes over to the gate.
func _gate(w: String, s: int) -> void:
	if w == "cliff": # without the wolves
		lv.set_state("pack", {"on": false, "done": true})
	await _at(s)
	var m := hud.guide.machine()
	var end := m.rounds.size() - 1 # the last round is enough
	lv.set_state(m.id, {"round": end, "won": end, "s": m.rounds[end].start()})
	await wait(0.4)
	for n in 200:
		var way: Array = m.logic().solve(m.state.s)
		var by: String = m.logic().who(way[0])
		by = by if by != "" else "orange"
		var last: bool = way.size() == 1 and m.state.round == m.rounds.size() - 1
		if last:
			await _ask(by)
			await wait(0.4)
		m.tap(by, way[0])
		if last:
			break
		for q in 600:
			await get_tree().physics_frame
			if m.busy <= 0.0 and m.state.get("won", 0) <= m.state.round:
				break
	var lit := []
	var until := Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		for q: Guide.Mark in hud.guide.marks:
			if not q.id in lit:
				lit.append(q.id)
		if lit.any(func(id): return id.begins_with("gate")):
			break
	check("%s, stage %d: after the last step the gate lights up" % [w, s + 1], lit.any(func(id): return id.begins_with("gate")), "" if lit.any(func(id): return id.begins_with("gate")) else "only %s, task '%s'" % [lit, lv.objective("orange")])


## A hop does not move the picture, also while a card is open.
func _hop(w: String) -> void:
	lv.set_meta("bot", true)
	get_window().size = Vector2i(1280, 720)
	await wait(0.2)
	for tab: String in ["", "bulb", "info"]:
		lv.players.orange.teleport(lv.spawn(0, "orange") + Vector3(4, 0, 0))
		hud._book_open = tab != ""
		if tab != "":
			hud._note.tab = tab
		lv.eye.snap()
		await wait(1.4)
		var spot := lv.me().global_position
		var ys := []
		lv.me().press_jump()
		lv.me().jump_held = true
		for i in 70:
			await get_tree().process_frame
			ys.append(lv.cam.unproject_position(spot).y)
		lv.me().jump_held = false
		check("%s, card '%s': the floor stays where it is while you hop" % [w, tab], ys.max() - ys.min() < 4.0, "" if ys.max() - ys.min() < 4.0 else "%d pixels" % (ys.max() - ys.min()))


## Crates and weights: take the one that lights up, put it where it lights up then.
func _loads(w: String) -> void:
	if not w in ["creek", "switchworks", "floodworks"]:
		return
	var s: int = {"creek": 0, "switchworks": 0, "floodworks": 2}[w]
	if w == "creek":
		lv.set_state("latch", {"filled": "w_latch"})
		lv.set_state("bridge", {"latched": true})
	await _at(s)
	var n := 0
	while n < 40:
		n += 1
		var m := await _ask("orange")
		var p: Player = lv.players.orange
		var q: Part = lv.parts.get(m[0].id) if not m.is_empty() else null
		if q is Weight and p.carrying == "":
			lv.set_state(q.id, {"at": "held", "by": "orange", "on": ""})
		elif q != null and p.carrying != "":
			lv.set_state(p.carrying, {"at": "scale", "on": q.id, "by": ""})
		else:
			break
		hud.guide.stop()
		await wait(0.12)
	var want := hud.guide._mind("orange")._loads()
	check("%s: all crates or weights are where they belong after %d steps" % [w, n], not want.is_empty() and want.keys().all(func(id): return lv.parts[id].state.at == "scale" and lv.parts[id].state.on == want[id]), str(want))
