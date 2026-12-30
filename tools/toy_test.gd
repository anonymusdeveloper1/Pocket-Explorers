extends Node
## The things that are only for fun: clapping hands and petting animals. Do they work, do they always need both, do they
## stay behind everything that matters, and does every animal stand where it is in nobody's way?
## godot --headless --fixed-fps 60 --path . res://tools/toy_test.tscn -- [places [world ...]] [hands] [pet] [ai] [--seeds 3,7]

var WORLDS := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant}
const NONE := ["floodworks 2", "observatory 3"] ## there is no room: a narrow bank, and a hall that belongs to the bear
var lv: Level
var bad := 0


func _ready() -> void:
	Settings.keep = false
	var a := Array(OS.get_cmdline_user_args())
	var seeds := [7]
	if "--seeds" in a:
		seeds = Array((a[a.find("--seeds") + 1] as String).split(",")).map(func(s): return int(s))
		a.remove_at(a.find("--seeds") + 1)
		a.erase("--seeds")
	var worlds := a.filter(func(w): return WORLDS.has(w))
	for f: String in ["places", "hands", "pet", "ai", "none"]:
		if a.is_empty() or f in a:
			if f == "places":
				await _places(worlds if worlds else WORLDS.keys(), seeds)
			else:
				await call("_" + f)
	print("TOY-TEST %s" % ("ok" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(0 if bad == 0 else 1)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func until(f: Callable, s: float) -> bool:
	var t := 0.0
	while not f.call() and t < s:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return f.call()


func check(what: String, ok: bool, more := "") -> void:
	bad += 0 if ok else 1
	print("  %s  %s %s" % ["ok " if ok else "BAD", what, more])


func begin(w: String, sd := 7, ai := false) -> void:
	if lv:
		remove_child(lv)
		lv.queue_free()
	lv = WORLDS[w].new()
	lv.world_seed = sd
	lv.offline = true
	add_child(lv)
	await until(func(): return lv.settled, 5.0)
	lv.active = "orange"
	if ai:
		lv.set_ai("coral")
		await until(func(): return lv.companion._ready_to_walk, 5.0)


func put(who: String, at: Vector3) -> void: lv.players[who].teleport(at + Vector3(0, 0.05, 0))
func hand(who: String) -> void:
	lv.active = who
	lv.press_use(true)
	lv.press_use(false)


## Every animal: is there one, is it clear of what is used, and does a way still lead from the start to it and to the gate?
func _places(worlds: Array, seeds: Array) -> void:
	for w: String in worlds:
		for sd: int in seeds:
			await begin(w, sd, true)
			var nav := lv.companion.nav
			for k in 3:
				var p := lv.pals[k]
				if not p.state.has("at"):
					check("%s %d stage %d has an animal, or there is no room for one" % [w, sd, k + 1], "%s %d" % [w, k + 1] in NONE)
					continue
				var at := p.global_position
				var s := lv.spawn(k, "orange")
				var near := 99.0
				var what := ""
				for q: Part in lv.parts.values():
					if not (q is Pal or q is HighFive or q is Rescue or q is Pack) and q.global_position.distance_to(at) < near:
						near = q.global_position.distance_to(at)
						what = q.id
				var way := 0
				for off: Vector2 in [Vector2(0, 1.05), Vector2(0, -1.05), Vector2(1.05, 0), Vector2(-1.05, 0)]:
					if not nav.get_point_path(lv.companion._cell(s.x, s.z), lv.companion._cell(at.x + off.x, at.z + off.y), false).is_empty():
						way += 1
				check("%s %d stage %d: %s at %s" % [w, sd, k + 1, p.kind, at.snappedf(0.1)], way >= 2 and near > 1.85 and lv.on_way(at) and at.distance_to(s) > 2.0, "%d sides free, %.1f m to %s, %.1f m from the start" % [way, near, what, at.distance_to(s)])


func _hands() -> void:
	await begin("grove")
	lv.players.coral.facing = 0.0
	put("orange", Vector3(4.0, 1, 1.0))
	put("coral", Vector3(5.6, 1, 1.0))
	await wait(0.3)
	check("side by side the button says HIGH FIVE", lv.use_label("orange") == "HIGH FIVE" and lv.toy("coral") == lv.five, lv.use_label("orange"))
	hand("orange")
	await wait(0.4)
	check("a hand goes up, and the friend can clap", lv.five.state.up == "orange" and lv.five.prompt("coral") == "CLAP" and lv.five.prompt("orange") == "" and lv.players.orange.avatar.arm.k > 0.9)
	hand("orange")
	await wait(0.1)
	check("nobody claps alone", lv.five.state.n == 0)
	hand("coral")
	await wait(0.12)
	var high: float = lv.players.orange.global_position.y
	await wait(0.25)
	check("clap: both hop toward each other", lv.five.state.n == 1 and lv.five.state.up == "" and high > 1.3, "height %.2f, gap %.2f" % [high, lv.players.orange.global_position.distance_to(lv.players.coral.global_position)])
	await wait(1.6)
	check("and stand on the floor again, arms down", lv.players.orange.is_on_floor() and lv.players.coral.is_on_floor() and lv.players.orange.avatar.arm.k < 0.05)
	hand("orange")
	await wait(HighFive.WAITS + 0.3)
	check("a hand nobody claps goes down again", lv.five.state.up == "" and lv.five.state.n == 1)
	hand("orange")
	await wait(0.2)
	put("coral", Vector3(12.0, 1, 1.0))
	await wait(0.2)
	check("so it does when the friend walks away", lv.five.state.up == "" and lv.use_label("orange") == "")
	lv.set_state("gate_0", {"open": false})
	lv.done = true
	put("coral", Vector3(5.6, 1, 1.0))
	await wait(0.1)
	check("not when all is won", lv.five.prompt("orange") == "")
	await begin("switchworks") # what matters goes first
	var c: Part = null
	for q: Part in lv.parts.values():
		if c == null and q is Lever and q.get_meta("stage") == 2:
			c = q
	lv.set_state(c.id, {"locked": false})
	put("orange", c.global_position + Vector3(0, 0, 1.05))
	put("coral", c.global_position + Vector3(1.0, 0, 1.6))
	await wait(0.2)
	check("a lever goes before a high five", lv.use_label("orange") == "HOLD", lv.use_label("orange"))
	hand("orange")
	lv.active = "orange"
	lv.press_use(true)
	await wait(0.1)
	check("who holds something has no hand free", lv.players.orange.holding == c.id and lv.five.prompt("coral") == "", lv.players.orange.holding)
	await begin("floodworks") # no hop into the water
	var over := 0
	for x in range(0, 100):
		for z in range(-8, 8):
			put("orange", Vector3(x + 0.5, 1, z + 0.5))
			put("coral", Vector3(x + 2.4, 1, z + 0.5))
			if lv.five.fits() and is_nan(lv.walk_height(x + 1.45, z + 0.5)):
				over += 1
	check("never across water", over == 0, "%d places" % over)


func _pet() -> void:
	await begin("creek")
	var a := lv.pals[0]
	put("orange", a.global_position + Vector3(0, 0, 1.2))
	put("coral", a.global_position + Vector3(6, 0, 1.2))
	await wait(0.3)
	check("beside an animal the button says PET", lv.use_label("orange") == "PET", lv.use_label("orange"))
	hand("orange")
	await wait(0.5)
	check("it is petted, and the hand reaches for it", a.state.n == 1 and lv.players.orange.avatar.arm.k > 0.9 and a._joy > 0.0)
	hand("orange")
	await wait(0.8)
	check("one alone gets no somersault", a.state.get("both", 0) == 0 and a._trick < 0.0 and a.state.n == 2)
	put("coral", a.global_position + Vector3(1.1, 0, 0.2))
	await wait(0.2)
	hand("coral")
	await wait(0.9)
	check("both together do", a.state.both == 1 and a._trick >= 0.0 and a._turn.position.y > 0.6, "%.2f high" % a._turn.position.y)
	await wait(1.0)
	check("it lands again", a._trick < 0.0 and absf(a._turn.position.y - 0.34) < 0.2)
	put("orange", a.global_position + Vector3(0, 0, 2.0))
	lv.active = "orange"
	for i in 90:
		lv.players.orange.move = Vector2(0, -1)
		await get_tree().physics_frame
	lv.players.orange.move = Vector2.ZERO
	var d: Vector3 = lv.players.orange.global_position - a.global_position
	check("nobody walks through it", Vector2(d.x, d.z).length() > 0.6, "%.2f m" % Vector2(d.x, d.z).length())
	lv._restart()
	await wait(0.2)
	check("it is still there after a restart", a.state.has("at") and a.visible)


func _ai() -> void:
	await begin("mine", 7, true)
	var s := lv.spawn(0, "orange")
	await until(func(): return lv.use_label("orange") == "HIGH FIVE", 6.0)
	hand("orange")
	check("the AI claps when you hold up a hand", await until(func(): return lv.five.state.n == 1, 2.0))
	await wait(1.5)
	var a := lv.pals[0]
	put("orange", a.global_position + Vector3(0, 0, 1.15))
	await wait(0.3)
	hand("orange")
	check("it comes and pets the animal too", await until(func(): return a.state.get("both", 0) == 1, 8.0), "%.1f m from it" % lv.players.coral.global_position.distance_to(a.global_position))
	await wait(3.0)
	check("once is enough", a.state.n == 2, "%d times" % a.state.n)
	await wait(9.0)
	lv.active = "orange"
	put("orange", a.global_position + Vector3(4.0, 0, 3.0))
	lv.eye.snap()
	await wait(0.2)
	lv.ping_at(lv.cam.unproject_position(a.global_position + Vector3(0, 0.6, 0)))
	check("tap on the animal: the AI pets it", await until(func(): return a.state.n == 3 and a.state.by == "coral", 8.0), "%d times" % a.state.n)
	await wait(1.5)
	put("orange", s)
	put("coral", s + Vector3(1.6, 0, 0))
	lv.eye.snap()
	await wait(0.2)
	var ids := []
	var hear := func(_w: String, at: Vector3): ids.append(at)
	lv.pinged.connect(hear)
	var between := s + Vector3(0.8, 0, 0.5)
	lv.ping_at(lv.cam.unproject_position(between))
	check("a tap between the two is a tap on the ground", ids.size() == 1 and (ids[0] as Vector3).distance_to(between) < 0.3, str(ids))
	lv.companion.reset()
	put("orange", s)
	await wait(0.3)
	lv.set_state("gate_0", {"open": true})
	check("a stage is solved: it holds up its hand", await until(func(): return lv.five.state.up == "coral", 8.0))
	hand("orange")
	check("and you can clap it", await until(func(): return lv.five.state.n == 2, 1.0))
	put("orange", lv.parts.gate_0.global_position + Vector3(3.4, 0, 0.6))
	check("then it goes on through the gate", await until(func(): return lv.players.coral.global_position.x > lv.parts.gate_0.global_position.x + 1.0, 14.0))
	lv.next_stage()
	put("orange", lv.spawn(1, "orange"))
	put("coral", lv.spawn(1, "coral"))
	await wait(1.0)
	lv.set_state("gate_1", {"open": true})
	await until(func(): return lv.five.state.up == "coral", 8.0)
	put("orange", lv.parts.gate_1.global_position + Vector3(3.4, 0, 0.6))
	check("whoever just walks on is not held up", await until(func(): return lv.players.coral.global_position.x > lv.parts.gate_1.global_position.x + 1.0, 20.0))


## In the tutorial and in a fight there is nothing of all this.
func _none() -> void:
	await begin("creek")
	remove_child(lv)
	lv.queue_free()
	lv = Tutorial.new()
	lv.offline = true
	add_child(lv)
	await until(func(): return lv.settled, 5.0)
	check("the tutorial has no toys", lv.five == null and lv.pals.is_empty() and lv.toy("orange") == null and lv.toy("coral") == null)
	await begin("grove")
	lv.skip_to_boss()
	await until(func(): return lv.fighting(), 6.0)
	put("coral", lv.players.orange.global_position + Vector3(1.2, 0, 0))
	await wait(0.1)
	check("no toys in a fight", lv.fighting() and lv.toy("orange") == null and lv.toy("coral") == null)
