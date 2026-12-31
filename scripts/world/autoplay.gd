class_name Autoplay
extends Node
## Test bot. Plays one explorer with the same inputs a person has: a stick, a
## jump button and the action button. Two of these on two devices or processes
## must finish the level using only the synced state they can see.

signal shot(label: String)
signal never ## what a bot waits for whose level has been taken away

var level: Level
var who := ""
var log_prefix := ""
var stuck := 0.0
var _plan: Array = []
var _plan_from: Array = []
var _args := OS.get_cmdline_user_args()
var _dice := RandomNumberGenerator.new() ## for --clumsy
var _waits := 0
var _ease := 0.15 if OS.get_cmdline_user_args().has("--at-boss") else 0.25 ## how fast it turns to a target; in a video like a person


func say(t: String) -> void:
	print("[bot %s] %6.1fs %s" % [who, level.clock, t])


func me() -> Player: return level.players[who]
func mate() -> Player: return level.players[level.other(who)]


func _ready() -> void:
	while not level.started:
		await get_tree().physics_frame
	if me().carrying != "": # from the bot or the companion before this one
		level.press_use(true)
		level.press_use(false)
		await nap(0.8)
	if not _args.has("--idle") and not _args.has("--at-boss"):
		await _greet()
	await _play()


## With --orders the companion never does anything by itself, also not at the beginning of a stage,
## where it usually goes on by itself again.
func _physics_process(_delta: float) -> void:
	var c := level.companion
	if c and c._stage != level.stage and _args.has("--orders"):
		c._stage = level.stage
		c._stay = false
		c._pause = true
		c._fresh()


func tick() -> void:
	if is_inside_tree():
		await get_tree().physics_frame
	if not is_inside_tree():
		await never
	while get_tree().paused: # while the game waits for a friend, so does the bot
		await get_tree().physics_frame
	var wait := 0.3
	while level.five and level.five.asks(who) and level.usable(who) == null and level.sign_near == "": # the friend holds up a hand
		me().move = Vector2.ZERO
		wait -= get_physics_process_delta_time()
		if wait <= 0.0:
			wait = 0.6
			level.press_use(true)
			level.press_use(false)
		await get_tree().physics_frame


## Both clap hands at the start. With --toys they pet the first animal as well, and it has to turn its somersault.
func _greet() -> void:
	if level.five == null or level.clock > 5.0 or not level.linked() and level.ai == "":
		return
	if who == "orange":
		await nap(0.4)
		if level.toy(who) == level.five and level.usable(who) == null:
			level.press_use(true)
			level.press_use(false)
	if not _args.has("--toys"):
		return
	await until(func(): return level.five.state.n > 0, "the high five", 12.0)
	var a := level.pals[0]
	await until(func(): return a.state.has("at"), "an animal", 5.0)
	var p := a.global_position
	await go(p.x + (0.0 if who == "orange" else 1.0), p.z + (1.05 if who == "orange" else 0.35), 0.3)
	await until(func(): return level.toy(who) == a and level.use_label(who) == "PET", "PET", 6.0)
	level.press_use(true)
	level.press_use(false)
	await until(func(): return a.state.get("both", 0) > 0, "the somersault", 9.0)
	say("TOYS ok: %d claps, petted %d times, somersaults %d" % [level.five.state.n, a.state.n, a.state.both])
	await nap(0.8)


func until(test: Callable, what: String, limit := 60.0) -> void:
	var t := 0.0
	if _args.has("--patient"): # when a second window has to start in between, on a busy PC
		limit *= 6.0
	while not test.call():
		await tick()
		t += get_physics_process_delta_time()
		if t > limit:
			say("STUCK waiting for: %s at %s (stage %d), friend at %s" % [what, me().global_position.snappedf(0.1), level.stage, mate().global_position.snappedf(0.1)])
			get_tree().quit(3)
			return


func go(x: float, z: float, close := 0.25) -> void:
	var t := 0.0
	var best := 1e9
	var idle := 0.0
	var dodge := 0.0
	var turn := 1.0
	while true:
		var p := me().global_position
		if p.y > 7.0 and not level is Ascent:
			say("STUCK too high at %s" % p.snappedf(0.1))
			get_tree().quit(3)
			return
		var d := Vector2(x - p.x, z - p.z)
		if d.length() < close:
			break
		var step := get_physics_process_delta_time()
		idle = 0.0 if d.length() < best - 0.05 or dodge > 0.0 else idle + step # while it goes round something the time stands still, or it circles round its goal for ever
		best = minf(best, d.length())
		if idle > 0.6 and dodge <= 0.0: # something is in the way: walk around it
			dodge = 0.55
			turn = -turn
			idle = 0.0
			best = 1e9
		dodge -= step
		var v := d.normalized()
		me().move = v.rotated(turn * 1.35) if dodge > 0.0 else v * clampf(d.length() * 1.6, 0.35, 1.0)
		# jump at edges and walls, like a player would
		var look := p + Vector3(d.normalized().x, 0, d.normalized().y) * 0.75
		var here := level.terrain.height(p.x, p.z)
		var there := level.terrain.height(look.x, look.z)
		if me().is_on_floor() and me().platform_id == "" and (there > here + 0.6 and there < here + 1.4 and me().is_on_wall()):
			me().press_jump()
			me().jump_held = true
		var near := p + Vector3(d.normalized().x, 0, d.normalized().y) * 0.4
		var beyond := p + Vector3(d.normalized().x, 0, d.normalized().y) * 1.9
		if me().is_on_floor() and me().platform_id == "" and level.terrain.height(near.x, near.z) < here - 0.6 and level.terrain.height(beyond.x, beyond.z) >= here - 0.1:
			me().press_jump()
			me().jump_held = true
		await tick()
		t += get_physics_process_delta_time()
		if t > 25.0:
			say("STUCK walking to (%.1f, %.1f) at %s" % [x, z, p.snappedf(0.1)])
			get_tree().quit(3)
			return
	me().move = Vector2.ZERO


func hop(x: float, z: float) -> void:
	me().press_jump()
	me().jump_held = true
	await go(x, z)
	me().jump_held = false


func use(id: String, down := true) -> void:
	if level.parts[id] is GearPad:
		await until(func(): return level.gear_pad(who) != null and level.gear_pad(who).id == id, "tool plate " + id, 20.0)
		level.press_gear(true)
		level.press_gear(false)
		await get_tree().create_timer(0.15).timeout
		return
	var u := level.usable(who)
	if down and (u == null or u.id != id):
		await until(func(): return level.usable(who) != null and level.usable(who).id == id, "use " + id, 20.0)
	level.press_use(down)
	await get_tree().create_timer(0.15).timeout


func by_plate(id: String) -> void:
	var p: Vector3 = level.parts[id].position
	await go(p.x, p.z + (1.15 if p.z < 0 else -1.15))


func hold(id: String) -> void:
	var p: Vector3 = level.parts[id].position
	await go(p.x, p.z + (1.05 if me().global_position.z > p.z else -1.05))
	await use(id)
	await until(func(): return me().holding == id, "holding " + id, 5.0)


func let_go() -> void:
	var id := me().holding
	level.press_use(false)
	await until(func(): return me().holding != id, "release", 5.0)


func side() -> float: return (level as Team).lane(who) if level is Team else 0.7 if who == "orange" else -0.7
func mine(i: int) -> bool: return (i % 2 == 0) == (who == "orange")
func pos(id: String) -> Vector3: return level.parts[id].global_position
func nap(t: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(t).timeout
	if not is_inside_tree():
		await never


## Push the button `id`, standing in front of it.
func push(id: String) -> void:
	var p := pos(id)
	var k: Part = level.parts[id]
	if k is Knob and k.small: # on a raft or cart: lean toward the button
		var ride := k.get_parent() as Node3D
		var still := 0.0
		while still < 0.2: # wait until the raft or cart has stopped
			var was := ride.global_position
			await tick()
			still = still + get_physics_process_delta_time() if ride.global_position.distance_to(was) < 0.001 else 0.0
		p = k.global_position
		var c := ride.global_position
		await go(lerpf(c.x, p.x, 0.62), lerpf(c.z, p.z, 0.62), 0.18)
	elif k is Machines.TilePad:
		await go(p.x, p.z, 0.4)
	else:
		await go(p.x, p.z + 0.95)
	await use(id)


## Solve a machine with the other bot. Each makes only their own moves.
func machine(id: String, button: Callable) -> void:
	var m: Machine = level.parts[id]
	var n := 0
	while not m.solved():
		if m.state.get("won", 0) > m.state.round or m.busy > 0.0:
			await tick()
			continue
		var s: Array = m.state.s.duplicate()
		var r: int = m.state.round
		if auto() and not await _my_turn(m, s, r):
			continue
		var plan: Array = _plan if _plan_from == s and not _plan.is_empty() else m.logic().solve(s)
		if plan.size() > 1 and plan[0] >= 0: # remember the rest, the big searches are slow
			_plan = plan.slice(1)
			_plan_from = m.logic().step(s, plan[0])
		else:
			_plan = []
		if auto() and not plan.is_empty() and plan[0] == -1 and level.parts.has(id + "_r"):
			say("no way from here, starting over in " + id)
			await push(id + "_r")
			await nap(1.0)
			continue
		if plan.is_empty() or plan[0] == -1:
			await tick()
			n += 1
			if n > 900:
				say("STUCK no plan for %s from %s" % [id, s])
				get_tree().quit(3)
				return
			continue
		n = 0
		var i_ := -1
		if auto():
			var slip := _slip(m.logic(), s)
			var i := m.logic().early(s, plan, who)
			if slip >= 0 or i > 0:
				plan = [slip if slip >= 0 else plan[i]]
				_plan = []
		var w := m.logic().who(plan[0])
		if auto() and w == level.other(who): # we have another way in mind than the companion
			_waits += 1
			if _waits < 4:
				await tick()
				continue
			say("the companion waits for another way in %s, we follow it" % id)
			plan = await level.companion._think(m.logic(), s)
			i_ = m.logic().early(s, plan, who) if plan[0] != -1 else -1
			if i_ < 0:
				await tick()
				continue
			plan = [plan[i_]]
			w = who
		_waits = 0
		if w == who or w == "" and (who == "orange" or auto()):
			for attempt in 4:
				var knob: String = button.call(plan[0])
				if level.free_aim() and not level.parts.has(knob):
					await aim_at("%s@%d" % [id, plan[0]])
				else:
					await push(knob)
				var t := 0.0
				while m.state.s == s and m.state.round == r and t < 1.5:
					await tick()
					t += get_physics_process_delta_time()
				if m.state.s != s or m.state.round != r:
					break
			await nap(m.move_time())
		elif ai() and OS.get_cmdline_user_args().has("--ideas"): # let it think for itself
			level.companion.take(level.companion._idea)
			await until(func(): return m.state.s != s or m.state.round != r or m.solved(), "the companion's idea in %s" % id, 25.0)
			await nap(m.move_time())
		elif ai():
			await ask(button.call(plan[0]), func(): return m.state.s != s or m.state.round != r or m.solved())
			await nap(m.move_time())
		else:
			await until(func(): return m.state.s != s or m.state.round != r or m.solved(), "%s to move in %s" % [w, id], 60.0)
	say("solved " + id)


## Leaves the companion time for its part: true when a person would now move.
func _my_turn(m: Machine, s: Array, r: int) -> bool:
	var plan: Array = await level.companion._think(m.logic(), s)
	if plan.is_empty() or plan[0] == -1:
		return true
	var mine_ := m.logic().who(plan[0]) != level.other(who)
	var t := 0.0
	while t < (1.0 if mine_ else 9.0):
		await tick()
		t += get_physics_process_delta_time()
		if m.state.s != s or m.state.round != r or m.solved():
			return false
	if not mine_ and m.logic().early(s, plan, who) < 0:
		await until(func(): return m.state.s != s or m.state.round != r or m.solved(), "the companion to do move %d by itself in %s" % [plan[0], m.id], 40.0)
		return false
	return true


## Crates and weights in turns with the companion, which decides what goes where.
func _loads(over: Callable) -> void:
	var c := level.companion
	var t := 0.0
	while t < 90.0:
		var want := c._loads()
		var open_ := want.keys().filter(func(id): return level.parts[id].state.at != "scale" or level.parts[id].state.on != want[id])
		if open_.is_empty() and not want.is_empty():
			return
		var ai_has := want.keys().filter(func(id): return c._placed.has(id)).size()
		var i_have := want.size() - open_.size() - ai_has
		open_ = open_.filter(func(id): return level.parts[id].state.at in ["pad", "ground"])
		if i_have >= ai_has or open_.is_empty() or mate().carrying != "":
			await tick()
			t += get_physics_process_delta_time()
			continue
		t = 0.0
		var id: String = open_[-1]
		await over.call(id)
		if level.parts[id].state.at in ["pad", "ground"]:
			await _pick(id)
			await over.call(want[id])
			await _place(id, pos(want[id]))
			say("placed %s" % id)
	say("STUCK sharing crates, the companion stands at %s" % mate().global_position.snappedf(0.1))
	get_tree().quit(3)


## Test of the companion: point at `id` and wait until it has reacted.
func ask(id: String, done: Callable, what := "") -> void:
	for attempt in 3:
		level.companion._pause = _args.has("--orders") # "Wait here": it does only what it is told
		var part: Part = level.parts[id]
		level._ping(who, part.global_position, id)
		var t := 0.0
		while not done.call() and t < 22.0:
			await tick()
			t += get_physics_process_delta_time()
		if done.call():
			return
	say("STUCK companion did not do: %s %s, it stands at %s" % [id, what, mate().global_position.snappedf(0.1)])
	get_tree().quit(3)


func ai() -> bool: return level.ai != ""

## The companion plays its part unasked, so the bot gives no orders. With --orders
## it points at everything the companion should do, with --ideas it asks for ideas.
func auto() -> bool: return ai() and not _args.has("--orders") and not _args.has("--ideas")
## Does it carry crates and weights by itself? There are no ideas to ask for.
func shares() -> bool: return ai() and not _args.has("--orders")


## With --clumsy the bot sometimes makes a random move of its own, like a person who tries things.
func _slip(l: Logic, s: Array) -> int:
	if not _args.has("--clumsy") or _dice.randf() > 0.3:
		return -1
	var can := range(l.moves()).filter(func(m): return l.who(m) == who and not l.step(s, m).is_empty())
	return can[_dice.randi() % can.size()] if not can.is_empty() else -1


func pass_gate(k: int, z := 0.0) -> void:
	await until(func(): return level.parts["gate_%d" % k].state.open, "gate %d" % k)
	var x: float = pos("gate_%d" % k).x
	await go(x - 1.8, z + side(), 0.4)
	await go(x + 2.6, z + side(), 0.4)
	await until(func(): return level.stage > k or level.done, "stage after gate %d" % k)
	say("through gate %d" % k)


func finale(z := 0.0) -> void:
	if level.parts.get("boss") is Boss and not level.parts.pack_boss.state.done:
		await boss()
		await nap(0.6)
	var g: Vector3 = pos("gate_2")
	await go(g.x - 5.0, z + side())
	await until(func(): return not level.parts.h1.state.locked, "handles unlocked")
	await hold(await _free_handle())
	await until(func(): return level.parts.gate_2.state.open, "last gate")
	shot.emit("final")
	await let_go()
	await go(g.x - 1.8, z + side(), 0.4)
	await go(g.x + 3.4, z + side(), 0.4)
	await until(func(): return level.done, "finish")
	say("FINISHED in %.1fs of game time" % level.clock)


## The boss behind the last puzzle: through its door if it has one, and then step by step.
func boss() -> void:
	var k: Pack = level.parts.pack_boss
	if not k.state.on and not level.parts.has("gate_boss"): # it comes to where the puzzle was
		var at: Vector3 = k.start_at[0 if who == "orange" else 1]
		var time := 0.0
		while not k.state.on and time < 30.0:
			if not k.area.grow(-0.5).has_point(Vector2(me().global_position.x, me().global_position.z)): # also when the friend has pushed it out again
				await go(at.x, at.z, 0.5)
			await tick()
			time += get_physics_process_delta_time()
	elif not k.state.on: # whoever comes back in the middle is already inside
		var g := pos("gate_boss")
		await until(func(): return level.parts.gate_boss.state.open or k.state.on, "the door to the boss")
		if not k.state.on: # else it is in there already
			await go(g.x - 1.8, g.z + side(), 0.4)
			await go(g.x + 3.2, g.z + side(), 0.4)
	await until(func(): return k.state.on, "the boss wakes up", 40.0)
	say("the boss wakes up")
	_shot_in(1.6, "boss_enter")
	var b: Boss = level.parts.boss
	var play := BossPlay.new(b, who, _boss_button)
	play.lead = ai() or who == "orange"
	var key := []
	var still := 0.0
	var seen := {}
	while not k.state.done:
		play.step(get_physics_process_delta_time())
		await tick()
		var now := [b.state.mode, b.state.hp, b.state.get("k", 0), b.state.get("fails", 0)]
		if now[0] != "" and (key.is_empty() or key[0] != now[0]):
			if OS.is_debug_build() and who == "orange":
				say("boss %s, %d left" % [now[0], now[1]])
			if not seen.has("%s%d" % [now[0], now[1]]):
				seen["%s%d" % [now[0], now[1]]] = true
				_shot_in(0.9, "boss_%s_%d" % [now[0], now[1]])
		still = 0.0 if now != key else still + get_physics_process_delta_time()
		key = now
		if still > 60.0:
			say("STUCK in the boss fight: %s at %s holding '%s'" % [now, me().global_position.snappedf(0.1), me().holding])
			get_tree().quit(3)
			return
	play.stop()
	say("the boss is beaten, hearts %s" % level.hearts)


func _boss_button(id: String, down: bool) -> void:
	if not down:
		level.press_use(false)
	elif level.usable(who) != null and level.usable(who).id == id:
		level.press_use(true)


func _free_handle() -> String:
	if ai(): # the companion picks one, we take the other
		await until(func(): return mate().holding in ["h1", "h2"], "companion at a handle", 25.0)
		return "h2" if mate().holding == "h1" else "h1"
	return "h1" if who == "orange" else "h2"


## A person who does nothing: the companion may do its part, but no stage may open.
func _idle_test() -> void:
	await until(func(): return level.companion and level.companion._ready_to_walk, "companion", 20.0)
	var opened := 0
	var moves := []
	for k in 3:
		if k > 0:
			level.next_stage()
			for p: Player in level.players.values():
				p.teleport(level.spawn(k, p.who))
		await nap(1.0)
		var seen := {}
		for p: Part in level.parts.values():
			if p is Machine and p.get_meta("stage", -1) == k and not p is Machines2.StoneField and not p is Machines.Canal:
				if p is Crag:
					me().gear = me().gear if me().gear != "" else "hammer"
					level.set_state(p.id, {"on": [true, true]})
				elif not (p is SlideFerry or p is Machines.TwinCarts):
					me().teleport(Vector3(p.view_at.x, me().global_position.y, p.view_at.z + 4.6))
		var t := 0.0
		while t < 75.0:
			await tick()
			t += get_physics_process_delta_time()
			for p: Part in level.parts.values():
				if p is Machine and p.get_meta("stage", -1) == k:
					seen[[p.id, p.state.get("round", 0), p.state.s]] = true
		var gate: String = ["gate_a", "gate_b", "gate_c"][k] if level is Creek else "gate_%d" % k
		moves.append(maxi(seen.size() - 1, 0))
		if level.parts[gate].state.open:
			opened += 1
	print("AI-GAME %s me=%s idle %s, states seen per stage %s" % [level.title(), who, "ok" if opened == 0 else "BAD: %d gates opened" % opened, moves])
	get_tree().quit()


func _play() -> void:
	if _args.has("--idle"):
		await _idle_test()
	elif _args.has("--at-boss"):
		if level.linked() and not level.fighting(): # each phone puts its own explorer there
			level.skip_to_boss()
		if level is Cliff:
			await _boss_only()
		else:
			await nap(1.2)
			if level is Creek:
				await _creek_end()
			else:
				await finale(pos("gate_2").z)
	elif level is Creek: await _creek()
	elif level is Switchworks: await _switchworks()
	elif level is Lighthouse: await _lighthouse()
	elif level is Floodworks: await _floodworks()
	elif level is Skyrail: await _skyrail()
	elif level is Grove: await _grove()
	elif level is Mine: await _mine()
	elif level is Observatory: await _observatory()
	elif level is Cliff: await _free_cliff()
	elif level is Ascent: await _ascent()
	elif level is Ruins: await _ruins()
	elif level is Lagoon: await _lagoon()
	elif level is Meadow: await _meadow()
	elif level is PenguinPass: await _penguins()
	elif level is SeasonShore: await _seasons()


# --- Eagle Cliff: free climbing and the balloon -------------------------------------------

func _free_cliff() -> void:
	if level.stage < 1:
		if me().gear == "":
			var stand: Part = level.parts["tool_" + who]
			await go(stand.global_position.x + 1.2, stand.global_position.z, 0.35)
			await use(stand.id)
		await until(func(): return me().gear != "" and mate().gear != "", "both tools", 20.0)
		await _sections(0)
		await go(20.6, -11.4, 0.6)
		await pass_gate(0, -12.0)
	if level.stage < 2:
		_shot_in(9.0, "machine1")
		await go(33.4 + side() * 2.0, -8.4, 0.5)
		await _fight()
		await go(34.4 + side() * 2.0, -8.4, 0.5)
		await machine("puzzle", func(m): return "puzzle_%d" % m)
		await go(46.6, -7.4, 0.6)
		await go(49.0, -11.6, 0.6)
		await pass_gate(1, -12.0)
	await _sections(2)
	await go(62.0 + side() * 2.0, -25.6, 0.6)
	await _fight("pack_boss")
	await go(70.0, -25.6, 0.6)
	await finale(-26.0)


## Only the last fight and the way through the gate, with --at-boss.
func _boss_only() -> void:
	await until(func(): return level.stage == 2 and me().gear != "", "the summit", 10.0)
	await nap(1.2)
	if who == "coral":
		await go(66.5, -22.4, 0.4)
	await go(62.0 + side() * 2.0, -25.6, 0.6)
	await _fight("pack_boss")
	await nap(0.8)
	await go(70.0, -25.6, 0.6)
	await finale(-26.0)


## --trace: writes down in every picture where the boss is drawn, to compare two phones.
func _process(_delta: float) -> void:
	if not _args.has("--trace") or not level.started or not level is Cliff or not level.parts.storm.visible:
		return
	var e: StormEagle = level.parts.storm
	print("TRACE %.4f %s %.3f %.3f %.3f %.3f" % [Time.get_ticks_usec() / 1e6, e.state.mode, e.rig.position.x, e.rig.position.y, e.rig.position.z, e.rig._now.yaw])


## Fights until the pack has run away, and helps the friend up.
func _fight(id := "pack") -> void:
	var k: Pack = level.parts[id]
	await until(func(): return k.state.on or k.state.done, "the animals", 15.0)
	_shot_in(3.0, "wolves")
	var t := 0.0
	while not k.state.done:
		if t > 150.0:
			say("STUCK in the fight: %s, me down %s, friend down %s, %s" % [k.state, me().down, mate().down, k.foes().map(func(c): return [c.id, c.state, c.spot.snappedf(0.1)])])
			get_tree().quit(3)
			return
		var t0 := level.clock
		await tick()
		var c: Creature = null
		for q: Creature in k.foes():
			if q.fighting() and q.state.mode != "flee" and (c == null or q.spot.distance_to(me().global_position) < c.spot.distance_to(me().global_position)):
				c = q
		if me().down:
			me().move = Vector2.ZERO
		elif mate().down:
			var p := mate().global_position
			me().move = Vector2(p.x - me().global_position.x, p.z - me().global_position.z).limit_length(1.0)
			if me().global_position.distance_to(p) < 1.4:
				me().move = Vector2.ZERO
				level.press_use(true)
				await nap(0.3)
		elif c == null:
			pass
		elif c is StormEagle:
			var spots := c.aim_spots(who)
			var d := (me().global_position - (c.state.to as Vector3)) * Vector3(1, 0, 1)
			if c.state.mode in ["warn", "leap"] and d.length() < StormEagle.RING + 0.7:
				var out := (d.normalized() if d.length() > 0.2 else Vector3.RIGHT)
				if not k.area.grow(-1.0).has_point(Vector2(me().global_position.x + out.x * 2.5, me().global_position.z + out.z * 2.5)):
					out = Vector3(signf(k.area.get_center().x - me().global_position.x), 0, 0)
				me().move = Vector2(out.x, out.z)
				await nap(0.6)
				me().move = Vector2.ZERO
			elif c.beside(me()) and c.state.mode != "leap" and me().global_position.distance_to(c.stand_for(me())) > 0.7:
				var to: Vector3 = c.stand_for(me()) - me().global_position # not from right below it
				me().move = Vector2(to.x, to.z).normalized()
				await nap(0.16)
			elif not spots.is_empty():
				me().move = Vector2.ZERO
				await aim_at(spots[0][0])
			else:
				me().move = Vector2.ZERO
		elif c.state.mode == "warn" and c.state.get("at", "") == who:
			await nap(0.4)
			var d := (me().global_position - c.spot) * Vector3(1, 0, 1)
			var s := d.normalized().cross(Vector3.UP)
			if absf(me().global_position.z + s.z * 2.2 + 9.8) > 5.0: # stay in the arena
				s = -s
			me().move = Vector2(s.x, s.z)
			await nap(0.45)
			me().move = Vector2.ZERO
		elif c.kind != "ram" or (c.state.mode == "stun") != (me().gear == "hammer"):
			await aim_at(c.id)
		t += level.clock - t0
	me().move = Vector2.ZERO
	say("won the fight, hearts %s" % level.hearts)


func _sections(k: int) -> void:
	var c := level as Cliff
	var b := c.balloon()
	var here := func(): return true
	while level.stage == k and c.section() != null:
		var w := c.section()
		if who == w.climber():
			if b.near(who):
				await until(func(): return b.docked(), "balloon at the ledge", 25.0)
				var to := b.platform().global_position
				if b.aboard(who):
					await go(to.x + 0.5, to.z - 2.0, 0.4)
				await go(to.x + 2.7, to.z - 2.4, 0.5) # aside, so the friend can get in
			await until(func(): return b.aboard(level.other(who)) and b.state.stop % 2 == 1, "helper in the balloon, who is at %s on '%s'" % [mate().global_position.snappedf(0.01), mate().platform_id], 40.0)
			_shot_in(4.0, "climb%d" % w.part_no)
			while not w.solved():
				await _rock_move(w, here)
		else:
			if not b.aboard(who):
				await until(func(): return b.docked() and b.state.stop % 2 == 0, "balloon at the dock", 25.0)
				var at := b.platform().global_position
				if me().global_position.z > at.z - 1.6:
					await go(at.x - 2.6, at.z - 2.3, 0.4)
				await until(func(): return not b.aboard(w.climber()), "climber out of the basket", 60.0)
				await go(at.x - 0.4, at.z - 2.3, 0.4)
				await go(at.x, at.z + 0.2, 0.3)
			await until(func(): return b.state.stop % 2 == 1 or w.solved(), "balloon to leave", 15.0)
			_shot_in(4.0, "balloon%d" % w.part_no)
			while not w.solved():
				await _help_move(w)
		say("section %d done" % w.part_no)
	if me().platform_id == b.id:
		await until(func(): return b.docked(), "balloon at the last ledge", 25.0)
		await go(b.platform().global_position.x, b.platform().global_position.z - 2.4, 0.4)


## The next move that is mine, or -1 while the friend has to do something.
func _cling_move(w: FreeWall) -> int:
	var s := w.now()
	var plan := w.cl().solve(s)
	if plan.is_empty() or plan[0] == -1:
		return -1
	var i := w.cl().early(s, plan, who)
	var slip := _slip(w.cl(), s)
	if i < 0:
		return -1
	return slip if slip >= 0 else plan[i]


func _wait_turn(w: FreeWall) -> void:
	var s := w.now()
	var t := 0.0
	while w.now() == s and not w.solved():
		await tick()
		t += get_physics_process_delta_time()
		if t > 45.0:
			say("STUCK on section %d, state %s, plan %s, friend at %s grip %s on '%s', floor %s, balloon %s at %s" % [w.part_no, s, w.cl().solve(s), mate().global_position.snappedf(0.01), mate().grip.snappedf(0.1), mate().platform_id, mate().is_on_floor(), level.balloon().state, level.balloon().platform().global_position.snappedf(0.01)])
			get_tree().quit(3)
			return


func _rock_move(w: FreeWall, alive: Callable) -> void:
	var m := _cling_move(w)
	if m < 0:
		await _wait_turn(w)
		return
	var n := w.cl().marks.length()
	var l := w.cl().levers.length()
	say("section %d: %s from %s" % [w.part_no, "over the top" if m == w.cl().moves() - 1 else ("go to stand %d" % (m - n - l) if m >= n + l else "pull lever %d" % (m - n)), w.now()])
	if m == w.cl().moves() - 1:
		var s := w.now()
		var a := w.cl().area(s)
		var top := a.keys().filter(func(i): return i >= (w.cl().h - 1) * FreeWall.W)
		if await RockWalk.to_cell(me(), w, top[0], alive):
			await RockWalk.over_top(me(), w, alive)
		await until(func(): return w.solved() or me().cling != null or me().global_position.y < w.ledge() - 1.0, "the ledge to count", 5.0)
	elif m >= n + l:
		await RockWalk.to_cell(me(), w, w.cl().stands[m - n - l], alive)
	elif await RockWalk.to_cell(me(), w, w.cl().spot_of(w.cl().levers[m - n]), alive):
		level.press_use(true)
		await nap(0.4)
	await nap(0.2)


func _help_move(w: FreeWall) -> void:
	var m := _cling_move(w)
	if m < 0:
		await _wait_turn(w)
		return
	for p: Part in level.parts.values(): # the eagle first
		if p is Swooper and not p.aim_spots(who).is_empty():
			await aim_at(p.id)
			return
	var s := w.now()
	say("section %d: hit mark %d from %s" % [w.part_no, m, s])
	await aim_at("%s@%d" % [w.id, m])
	var t := 0.0
	while w.now() == s and not w.solved() and t < 1.5:
		await tick()
		t += get_physics_process_delta_time()


## Holds the tool button, moves the aiming point onto the target and lets go.
func aim_at(id: String) -> void:
	await until(func(): return level.targets(who).any(func(t): return t[0] == id), "target " + id, 20.0)
	level.press_gear(true)
	var t := 0.0
	while t < 6.0 and me().aim_on and level.targets(who).any(func(q): return q[0] == id) and not (level.locked == id and me().draw >= 1.0):
		var spot := Vector3.ZERO
		for q: Array in level.targets(who):
			if q[0] == id:
				spot = q[1]
		var d := (spot - level.cam.global_position).normalized()
		var f := -level.cam.global_basis.z
		var yaw := angle_difference(atan2(f.x, f.z), atan2(d.x, d.z))
		var pitch := asin(clampf(d.y, -1, 1)) - asin(clampf(f.y, -1, 1))
		level.aim_by(Vector2(-yaw / 0.0042, -pitch / 0.0036) * _ease)
		await get_tree().process_frame
		t += get_process_delta_time()
	if level.locked != id and t >= 6.0:
		var why := []
		for q: Array in level.targets(who):
			var r := level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(level.cam.global_position, q[1], 1))
			why.append([q[0], (q[1] as Vector3).snappedf(0.1), snappedf((q[1] - level.cam.global_position).normalized().angle_to(-level.cam.global_basis.z), 0.001), str(r.collider.name) + str((r.position as Vector3).snappedf(0.1)) if not r.is_empty() else "free"])
		say("could not aim at %s, locked %s, aiming %s, camera %s: %s" % [id, level.locked, me().aim_on, level.cam.global_position.snappedf(0.1), why])
	level.press_gear(false)
	await nap(0.6)


# --- The climbing worlds ----------------------------------------------------------------

func _ascent() -> void:
	if level.stage < 1:
		if me().gear == "":
			var stand: Part = level.parts["tool_" + who]
			await go(stand.global_position.x + 1.2, stand.global_position.z, 0.35)
			await use(stand.id)
		await until(func(): return me().gear != "", "tool in hand", 6.0)
		await nap(0.6)
		shot.emit("tool")
		await _climb("wall_a")
		await go(20.6, -11.4, 0.6)
		await pass_gate(0, -12.0)
	if level.stage < 2:
		_shot_in(9.0, "machine1")
		await go(30.4, -5.6 + side() * 0.5, 0.5)
		await machine("puzzle", func(m): return "puzzle_%d" % m)
		await go(46.6, -5.4, 0.6)
		await go(49.0, -11.6, 0.6)
		await pass_gate(1, -12.0)
	await _climb("wall_b")
	await go(70.0, -25.6, 0.6)
	await finale(-26.0)


## Up a wall with the friend, one move at a time and through the real controls.
func _climb(id: String) -> void:
	var w: Crag = level.parts[id]
	if w.solved():
		return
	if me().mount != w:
		var at := w.to_global(w.spot(0, w.cell(who)))
		await go(at.x, at.z + 1.6, 0.4)
		await go(at.x, at.z + 0.2, 0.35)
		await use(id)
	await until(func(): return me().mount == w, "on the wall", 6.0)
	if ai():
		await until(func(): return w.on("orange") and w.on("coral"), "companion on the wall", 30.0)
	await until(func(): return w.on("orange") and w.on("coral"), "both on the wall", 60.0)
	say("both on " + id)
	var r := -1
	var n := 0
	while not w.solved():
		if w.moving("orange") or w.moving("coral") or w.state.get("won", 0) > w.state.round:
			await tick()
			continue
		var c: int = w.state.c
		var plan: Array = w.logic().solve(w.state.s)
		if plan.is_empty() or plan[0] == -1:
			n += 1
			await tick()
			if n > 300:
				say("STUCK no way up from %s in %s" % [w.state.s, id])
				get_tree().quit(3)
				return
			continue
		n = 0
		if auto(): # leave it time, then make a step of our own if one is open
			var i := w.logic().early(w.state.s, plan, who)
			var t := 0.0
			while w.state.c == c and not w.solved() and t < (0.6 if i == 0 else (6.0 if i > 0 else 40.0)):
				await tick()
				t += get_physics_process_delta_time()
			if w.state.c != c or w.solved():
				continue
			if i < 0:
				say("STUCK the companion does not do move %d by itself on %s from %s" % [plan[0], id, w.state.s])
				get_tree().quit(3)
				return
			var slip := _slip(w.logic(), w.state.s)
			if slip >= 16 or slip >= 0 and not w.can(who, slip):
				slip = -1
			plan = [slip if slip >= 0 else plan[i]]
		if w.state.round != r:
			r = w.state.round
			_shot_in(5.0 + r * 4.0, "%s_%d" % [id, r])
		var m: int = plan[0]
		var turn := w.logic().who(m)
		var changed := func(): return w.state.c != c or w.solved()
		if turn != who and not ai():
			await until(func(): return changed.call() or ai(), "%s to move on %s" % [turn, id], 60.0)
		elif turn != who:
			if OS.get_cmdline_user_args().has("--ideas"):
				level.companion.take(level.companion._idea)
				await until(changed, "the companion's idea on the wall", 25.0)
			else:
				await _tell(w, m, changed)
		elif m >= 16:
			await use(id)
			await until(changed, "letting go", 6.0)
		elif m < 8:
			me().move = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1)][m & 3]
			await until(changed, "a step %d on %s from %s" % [m, id, w.state.s], 6.0)
			me().move = Vector2.ZERO
		else: # hold the gear button, aim with the stick, let go
			level.press_gear(true)
			me().move = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1)][m & 3]
			await tick()
			await tick()
			me().move = Vector2.ZERO
			await tick()
			level.press_gear(false)
			await until(changed, "tool move %d on %s from %s" % [m, id, w.state.s], 6.0)
		await tick()
	say("climbed " + id)
	await until(func(): return me().mount == null, "standing on top", 5.0)
	await nap(0.3)


## Test of the companion: tap the block it should climb to or use its tool on.
func _tell(w: Crag, m: int, changed: Callable) -> void:
	var o := level.other(who)
	for attempt in 3:
		level.companion._pause = _args.has("--orders")
		var i: int = w._mark(m) if m >= 8 and m < 16 else w.logic().step(w.state.s, m)[w.idx(o)]
		if m >= 16 or m >= 8 and w.pitch().path(w.state.s, o == "coral", i) != [-1]: # from its menu
			level.companion.take(level.companion._wall_move.bind(m, i))
		else:
			level._ping(who, w.to_global(w.face_of(w.state.round, i)), "%s@%d" % [w.id, i])
		var t := 0.0
		while not changed.call() and t < 8.0:
			await tick()
			t += get_physics_process_delta_time()
		if changed.call():
			return
	say("STUCK companion did not do move %d on %s from %s" % [m, w.id, w.state.s])
	get_tree().quit(3)


# --- The three later worlds ------------------------------------------------------------

func _shot_in(t: float, label: String) -> void:
	get_tree().create_timer(t).timeout.connect(func(): shot.emit(label))


func _grove() -> void:
	if level.stage < 1:
		await go(7.0, 0.4, 0.5)
		_shot_in(9.0, "machine0")
		await machine("lights", func(m): return "lights_t%d" % m)
		await go(23.4, 0.4, 0.5)
		await pass_gate(0)
	if level.stage < 2:
		for id: String in ["stones_a", "stones_b"]:
			var f: Machines2.StoneField = level.parts[id]
			var w: int = f.f().cfg.w
			if me().global_position.x > f.global_position.x + w * 2.0: # over it already
				continue
			var row := 1 if who == "orange" else 2
			if ai() or who == "coral":
				await nap(0.5)
			var way := f.f().way(row * w, func(m): return m % w == w - 1)
			if way.is_empty():
				way = f.f().way(0, func(m): return m % w == w - 1)
			await go(f.global_position.x - 0.7, f.to_global(f.at(way[0])).z, 0.4)
			for m: int in way:
				var p := f.to_global(f.at(m))
				await go(p.x, p.z, 0.35)
				await nap(0.25)
				if m == way[way.size() / 2]:
					shot.emit("machine1" if id == "stones_b" else "stones")
			await go(f.global_position.x + w * 2.0 + 1.2, me().global_position.z, 0.4)
		await pass_gate(1)
	if not level.puzzle_done(2): # else the boss is there already
		await go(74.0, 5.4, 0.5)
		_shot_in(7.0, "machine2")
		await machine("rings", func(m): return "rings_%d" % m)
	await finale()


## Rainbow Ruins, as one of four. The others are bots like this one, or the AIs.
func _ruins() -> void:
	var at := [Vector3(8.0, 1, 3.0), Vector3(37.0, 1, 4.6), Vector3(67.0, 1, 4.6)]
	var ids := ["lamps", "roll", "twin"]
	for k in range(level.stage, 3):
		_shot_in(1.6, "stage%d" % (k + 1))
		await go(at[k].x, at[k].z + side(), 0.8)
		await _together(ids[k])
		if k < 2:
			await pass_gate(k)
	var h := (level as Team).handle_of(who)
	await until(func(): return not h.state.locked, "handles unlocked")
	await hold(h.id)
	await until(func(): return level.parts.gate_2.state.open, "last gate")
	shot.emit("final")
	await let_go()
	var g := pos("gate_2")
	await go(g.x - 1.8, g.z + side(), 0.4)
	await go(g.x + 3.0, g.z + side(), 0.4)
	await until(func(): return level.done, "finish")
	say("FINISHED in %.1fs of game time" % level.clock)


func _lagoon() -> void:
	var at := [Vector3(4.6, 1, 0.0), Vector3(38.2, 1, 0.0), Vector3(65.6, 1, 0.0)]
	var ids := ["frog", "leaf", "pike"]
	for k in range(level.stage, 3):
		_shot_in(1.6, "stage%d" % (k + 1))
		if level.me().seat == null and not level.puzzle_done(k):
			await go(at[k].x, at[k].z + side(), 0.8)
		await _together(ids[k])
		await until(func(): return not level.me().seated(), "getting off", 12.0)
		if k == 1: # round the leaf
			var z := 6.7 if who in ["orange", "violet"] else -6.7
			await go(level.me().global_position.x, z, 0.4)
			await go(54.0, z, 0.5)
		if k < 2:
			await pass_gate(k)
	var h := (level as Team).handle_of(who)
	await until(func(): return not h.state.locked, "handles unlocked")
	await hold(h.id)
	await until(func(): return level.parts.gate_2.state.open, "last gate")
	shot.emit("final")
	await let_go()
	var g := pos("gate_2")
	await go(g.x - 1.8, g.z + side(), 0.4)
	await go(g.x + 3.0, g.z + side(), 0.4)
	await until(func(): return level.done, "finish")
	say("FINISHED in %.1fs of game time" % level.clock)


func _meadow() -> void:
	var at := [Vector3(6.6, 1, 0.0), Vector3(37.4, 1, 0.0), Vector3(64.0, 1, 0.0)]
	for k in range(level.stage, 3):
		_shot_in(1.6, "stage%d" % (k + 1))
		if not level.puzzle_done(k) and k < 2:
			await go(at[k].x, at[k].z + side(), 0.8)
		for id: String in [["garden"], ["shadows"], ["beam1", "beam2"]][k]:
			await _together(id)
			await until(func(): return not level.me().seated(), "getting off", 12.0)
		if k < 2: # round the field
			var z := 4.7 if k == 1 else 6.6 if who in ["orange", "violet"] else 5.9 # there between the field and the lamps
			await _over(level.parts[["garden", "shadows"][k]], Vector3(level.me().global_position.x, 0, z))
			await go(level.rooms[k][1] - 5.5, z, 0.5)
			await pass_gate(k)
	var h := (level as Team).handle_of(who)
	await until(func(): return not h.state.locked, "handles unlocked")
	await go(h.global_position.x - 1.5, level.me().global_position.z, 0.5)
	await hold(h.id)
	await until(func(): return level.parts.gate_2.state.open, "last gate")
	shot.emit("final")
	await let_go()
	var g := pos("gate_2")
	await go(g.x - 1.8, g.z + side(), 0.4)
	await go(g.x + 3.0, g.z + side(), 0.4)
	await until(func(): return level.done, "finish")
	say("FINISHED in %.1fs of game time" % level.clock)


func _penguins() -> void:
	for k in range(level.stage, 3):
		_shot_in(1.6, "stage%d" % (k + 1))
		var m: TossField = level.parts[PenguinPass.IDS[k]]
		if not m.solved():
			await go(m.global_position.x - 9.0, side(), 0.8)
		await _toss(m)
		var z := 6.6 if who in ["orange", "violet"] else 5.9
		await until(func(): return not level.me().seated(), "empty hands", 12.0)
		await _over(m, Vector3(level.me().global_position.x, 0, z))
		await go(m.global_position.x + 9.6, z, 0.5)
		if k < 2:
			await pass_gate(k)
	var h := (level as Team).handle_of(who)
	await until(func(): return not h.state.locked, "handles unlocked")
	await hold(h.id)
	await until(func(): return level.parts.gate_2.state.open, "last gate")
	shot.emit("final")
	await let_go()
	var g := pos("gate_2")
	await go(g.x - 1.8, g.z + side(), 0.4)
	await go(g.x + 3.0, g.z + side(), 0.4)
	await until(func(): return level.done, "finish")
	say("FINISHED in %.1fs of game time" % level.clock)


func _seasons() -> void:
	var me_ := TeamLogic.FOUR.find(who)
	for k in range(level.stage, 3):
		_shot_in(1.6, "stage%d" % (k + 1))
		var m := (level as SeasonShore).field(k)
		if not m.solved():
			await go(m.global_position.x - 4.6 + 0.8 * (me_ % 2), side(), 0.8)
		await _lake(m)
		for i in 8: # over the islands and round the lake
			if level.me().global_position.x > m.global_position.x + YearField.WIDE + 1.0:
				break
			for p: Vector3 in m.way_out(level.me().global_position, me_):
				await go(p.x, p.z, 0.5)
		if k < 2:
			await pass_gate(k)
	var h := (level as Team).handle_of(who)
	await until(func(): return not h.state.locked, "handles unlocked")
	await hold(h.id)
	await until(func(): return level.parts.gate_2.state.open, "last gate")
	shot.emit("final")
	await let_go()
	var g := pos("gate_2")
	await go(g.x - 1.8, g.z + side(), 0.4)
	await go(g.x + 3.0, g.z + side(), 0.4)
	await until(func(): return level.done, "finish")
	say("FINISHED in %.1fs of game time" % level.clock)


## Rings and walks with the others, like people who talk to each other: a bell only when nobody is over the water.
func _lake(m: YearField) -> void:
	var from := -1
	var k := TeamLogic.FOUR.find(who)
	while not m.solved():
		if m.state.round != from:
			from = m.state.round
			_shot_in(1.2, "%s_%d" % [m.id, from + 1])
		if m.finished() or m.busy > 0.0:
			await tick()
			continue
		var s: Array = m.state.s.duplicate()
		var changed := func(): return m.state.s != s or m.finished()
		var plan := m.y().solve(s)
		var i := m.y().early(s, plan, who) if plan != [-1] else -1
		if plan == [-1]:
			say("STUCK no way in %s from %s" % [m.id, s])
			get_tree().quit(3)
			return
		if i < 0:
			await until(changed, "the others to move in %s, next is %s" % [m.id, m.y().who(plan[0]) if not plan.is_empty() else "-"], 60.0)
			continue
		var mv: int = plan[i]
		await nap(0.35)
		if changed.call():
			continue
		if mv < 8:
			var q := m.part_for(mv) as Knob
			if m.place_of(level.me().global_position) == 0:
				for p: Vector3 in m.way(level.me().global_position, 0, k):
					await go(p.x, p.z, 0.4)
			if Vector2(q.global_position.x - level.me().global_position.x, q.global_position.z - level.me().global_position.z).length() > q.reach - 0.15:
				await go(q.global_position.x, q.global_position.z, q.reach - 0.25)
			var t := 0.0
			while mv < 4 and m.on_the_way() and t < 8.0 and not changed.call():
				await tick()
				t += get_physics_process_delta_time()
			if not changed.call() and q.prompt(who) != "":
				if i == 0 or mv >= 4:
					_shot_in(0.5, "%s_ring%d" % [m.id, plan.size()])
				await use(q.id)
			await nap(0.3)
			continue
		var to := (mv - 8) % YearLogic.NODES
		var path := m.y().path_between(s[k], to)
		var t := 0.0
		while path >= 0 and not m.there(m.y().cfg.path[path][0]) and t < 4.0 and m.state.s[4] == s[4]:
			await tick()
			t += get_physics_process_delta_time()
		if path < 0 or not m.there(m.y().cfg.path[path][0]):
			continue
		for p: Vector3 in m.way(level.me().global_position, to, k):
			if m.place_of(level.me().global_position) == to and to > 0 and m.state.s[k] == to and p != m.global_position + YearField.corner(to, k):
				continue
			await go(p.x, p.z, 0.45)
		await nap(0.25)
	say("solved " + m.id)


## Throws and catches with the others, like a person who knows the way: with the stick and the buttons.
func _toss(m: TossField) -> void:
	var from := -1
	while not m.solved():
		if m.state.round != from:
			from = m.state.round
			_shot_in(1.2, "%s_%d" % [m.id, from + 1])
		if m.busy > 0.0 or m.state.get("won", 0) > m.state.round or level.me().seated() and level.me().seat == null:
			await tick()
			continue
		var job := m.job(who, m.t().solve(m.state.s))
		match job[0]:
			"grab":
				if level.usable(who) != m.mound:
					await _over(m, m.mound.global_position, 1.4)
				await nap(0.4)
				if level.usable(who) == m.mound:
					await use(m.mound.id)
			"down":
				level.me().press_jump()
				await nap(0.6)
			"turn":
				level.me().move = Vector2(TossLogic.WAYS[job[1]])
				await nap(0.15)
				level.me().move = Vector2.ZERO
				await nap(0.3)
			"throw":
				await nap(0.3)
				if level.me().seat and m.ready_throw() >= 0:
					level.press_use(true)
					level.press_use(false)
					_shot_in(0.25, "%s_fly" % m.id)
				await nap(0.4)
			"stand":
				await _over(m, m.stand_at(job[1]))
				await nap(0.2)
			"aside":
				await _over(m, m.asides[TeamLogic.FOUR.find(who)].global_position)
		await tick()
	say("solved " + m.id)


## Over the field from cell to cell, round whatever stands on it. near: so close is enough.
func _over(m: GridField, to: Vector3, near := 0.35) -> void:
	var t := 0
	while t < 40 and Vector2(level.me().global_position.x - to.x, level.me().global_position.z - to.z).length() > near:
		t += 1
		var way := m.way(level.me().global_position, to)
		if way.size() < 2: # the last one is where they want to be
			break
		await go(way[0].x, way[0].z, 0.45)
	await go(to.x, to.z, near)


## A place to stand, somebody's shoulders, or a bridge.
func _take_place(m: Machine, move: int) -> void:
	var q := m.part_for(move)
	if q is Spot and level.me().seated():
		level.stand_up()
	elif q is Spot:
		await _over(m, q.global_position)
	elif q is Shoulders:
		var t := 0.0
		while level.usable(who) != q and not changed_(m, move) and t < 6.0: # whoever carries may still be walking
			var way: Array = m.way(level.me().global_position, q.global_position)
			var to: Vector3 = way[0] if way.size() > 1 else q.global_position
			await go(to.x, to.z, 0.45 if way.size() > 1 else 1.3)
			await tick()
			t += 0.1
		if level.usable(who) == q:
			await use(q.id)
	else:
		await go(q.global_position.x, q.global_position.z, 0.4)
		await use(q.id)


## Sits down where a seat is, like a person: walks there, presses the button, and on the leaf hops on from cushion to cushion.
func _take_seat(m: Machine, move: int) -> void:
	var p := level.me()
	if m is FrogPond:
		var s: Saddle = m.saddles[TeamLogic.FOUR.find(who)]
		if p.seat == null:
			await go(s.global_position.x, s.global_position.z, 0.5)
			level.press_use(true)
			level.press_use(false)
			await until(func(): return p.seat == s and not p._hop < 1.0, "sitting on the frog", 8.0)
		return
	var leaf: LeafFloor = m
	var to := move % leaf.l().many()
	if p.seat == null:
		await until(func(): return level.usable(who) is Stool or changed_(m, move), "a free cushion", 20.0)
		if not level.usable(who) is Stool:
			return
		level.press_use(true)
		level.press_use(false)
		var t := 0.0
		while (p.seat == null or p._hop < 1.0) and t < 1.5: # somebody else may have been quicker
			await tick()
			t += get_physics_process_delta_time()
	if p.seat and p.seat.slot != to:
		level.change_seat(m.id, move)


func changed_(m: Machine, move: int) -> bool: return m.solved() or not m.can(who, move)


## Solves a machine with three others: makes a move of its own as soon as one is possible, else waits for theirs.
func _together(id: String) -> void:
	var m: Machine = level.parts[id]
	var from := -1
	while not m.solved():
		if m.state.get("won", 0) > m.state.round or m.busy > 0.0:
			await tick()
			continue
		if m.state.round != from: # a picture of every round
			from = m.state.round
			_shot_in(1.2, "%s_%d" % [id, from + 1])
		if m is FrogPond and not m.aboard():
			await _take_seat(m, 0)
			await tick()
			continue
		var s: Array = m.state.s.duplicate()
		var r: int = m.state.round
		var plan := m.logic().solve(s)
		var i := m.logic().early(s, plan, who) if plan != [-1] else -1
		var changed := func(): return m.state.s != s or m.state.round != r or m.solved()
		if plan == [-1]:
			say("STUCK no way in %s from %s" % [id, s])
			get_tree().quit(3)
			return
		if i < 0:
			await until(changed, "the others to move in %s, next is %s" % [id, m.logic().who(plan[0]) if not plan.is_empty() else "-"], 60.0)
			continue
		await nap(0.5)
		if changed.call():
			continue
		if m is LeafFloor:
			await _take_seat(m, plan[i])
		elif m is FrogPond:
			level.press_use(true)
			level.press_use(false)
		elif m is SpotField or m is BeamField:
			await _take_place(m, plan[i])
		else:
			await push(("%s_t%d" if m is Machines2.PadField else "%s_%d") % [id, plan[i]])
		var t := 0.0
		while not changed.call() and t < 1.5:
			await tick()
			t += get_physics_process_delta_time()
		await nap(m.move_time())
	say("solved " + id)


func _mine() -> void:
	if level.stage < 1:
		await go(8.0, 4.2, 0.5)
		_shot_in(8.0, "machine0")
		var g: Machine = level.parts.golem
		await machine("golem", func(m): return "golem_run" if m == g.logic().cfg.n else "golem_%d" % m)
		await go(23.6, 4.6, 0.5)
		await go(24.4, 0.6, 0.5)
		await pass_gate(0)
	if level.stage < 2:
		await go(35.0, 0.4, 0.5)
		_shot_in(14.0, "machine1")
		await machine("picture", func(m): return "picture_t%d" % m)
		await go(51.6, 0.4, 0.5)
		await pass_gate(1)
	if not level.puzzle_done(2): # else the boss is there already
		await go(63.4, 0.4, 0.5)
		_shot_in(14.0, "machine2")
		await machine("yard", func(m): return "yard_t%d" % m)
		await go(78.6, 0.4, 0.5)
	await finale()


func _observatory() -> void:
	if level.stage < 1:
		await go(5.6, 0.4, 0.5)
		_shot_in(9.0, "machine0")
		await machine("stars", func(m): return "stars_t%d" % m)
		await go(24.8, 0.4, 0.5)
		await pass_gate(0)
	if level.stage < 2:
		await go(35.0, 2.6, 0.5)
		_shot_in(7.0, "machine1")
		await machine("discs", func(m): return "discs_%d" % m)
		await go(54.6, 3.4, 0.5)
		await pass_gate(1)
	if not level.puzzle_done(2): # else the boss is there already
		await go(64.4, 0.4, 0.5)
		_shot_in(16.0, "machine2")
		await machine("grid", func(m): return "grid_t%d" % m)
	await finale()


func _pick(id: String) -> void:
	var p := pos(id)
	var d := Vector2(me().global_position.x - p.x, me().global_position.z - p.z).normalized()
	await go(p.x + d.x * 0.8, p.z + d.y * 0.8, 0.2)
	await use(id)
	await until(func(): return me().carrying == id, "carry " + id, 6.0)


func _place(id: String, at: Vector3) -> void:
	await go(at.x, at.z + 1.25, 0.2)
	await use(id)
	await until(func(): return me().carrying == "", "place " + id, 6.0)


# --- Switchworks -------------------------------------------------------------------

func _switchworks() -> void:
	var l := level as Switchworks
	if level.stage < 1:
		if shares():
			await _loads(func(_id): await go(13.0, 3.0, 0.4) if me().carrying == "" else await go(13.0, -1.2, 0.4))
			await go(13.0, -1.2, 0.4)
			await go(13.0, 3.0, 0.4)
		for i in (0 if shares() else 5):
			if level.parts["bay%d" % i].held() == "c%d" % l.clues.cfg.answer[i]: # it has been there since before this phone came back
				continue
			if ai() and not mine(i):
				var c: String = "c%d" % l.clues.cfg.answer[i]
				await ask(c, func(): return mate().carrying == c, "pick")
				await ask("bay%d" % i, func(): return level.parts["bay%d" % i].held() == c, "place")
			if mine(i):
				await _pick("c%d" % l.clues.cfg.answer[i])
				if i == 0:
					shot.emit("carry")
				await go(13.0, 3.0, 0.4)
				await go(13.0, -1.2, 0.4)
				await _place("c%d" % l.clues.cfg.answer[i], pos("bay%d" % i))
				await go(13.0, -1.2, 0.4)
				await go(13.0, 3.0, 0.4)
		await go(20.8, 2.6, 0.5)
		await pass_gate(0)
	if level.stage < 2:
		await go(32.0, 4.0, 0.5)
		get_tree().create_timer(9.0).timeout.connect(func(): shot.emit("machine1"))
		await machine("belts", func(m): return "belts_%d" % m)
		await go(55.0, 3.8, 0.5)
		await pass_gate(1)
	if not level.puzzle_done(2): # else the boss is there already
		await go(64.5, 0.6, 0.5)
		get_tree().create_timer(6.0).timeout.connect(func(): shot.emit("machine2"))
		await machine("dials", func(m): return "dials_%d" % m)
		await go(82.5, 0.0, 0.5)
	await finale()


# --- Lighthouse Cove ------------------------------------------------------------------

func _lighthouse() -> void:
	if level.stage < 1:
		await go(6.6, 0.2, 0.5)
		get_tree().create_timer(5.0).timeout.connect(func(): shot.emit("machine0"))
		await machine("lock", func(m): return "lock_%d" % m)
		await go(20.8, 0.4, 0.5)
		await pass_gate(0)
	if level.stage < 2:
		await go(29.8, 5.9, 0.5)
		get_tree().create_timer(6.0).timeout.connect(func(): shot.emit("machine1"))
		await machine("mirrors", func(m): return "mirrors_%d" % m)
		await go(50.8, 5.8, 0.5)
		await pass_gate(1, 5.0)
	if not level.puzzle_done(2): # else the boss is there already
		await go(61.8, 0.8, 0.5)
		get_tree().create_timer(6.0).timeout.connect(func(): shot.emit("machine2"))
		var c: Machine = level.parts.cipher
		await machine("cipher", func(m): return "cipher_c0" if m == c.logic().cfg.answer.size() else "cipher_%d" % m)
		await go(76.0, 0.6, 0.5)
	await finale()


# --- Floodworks -------------------------------------------------------------------------

func _node(p: Player) -> int:
	if p.platform_id != "" or not p.grounded() or absf(p.global_position.y - 1.0) > 0.2:
		return -1
	for n in 8:
		var c := Machines.Canal.island(n)
		if absf(p.global_position.x - 31.0 - c.x) < 1.9 and absf(p.global_position.z - c.y) < 1.9:
			return n
	return -1


func _walk_edge(a: int, b: int) -> void:
	var p := Machines.Canal.island(a) + Vector2(31, 0)
	var q := Machines.Canal.island(b) + Vector2(31, 0)
	if (a == 0 and b == 4) or (a == 4 and b == 0): # around, over the start bank
		await go(p.x - 1.2, p.y + 1.2, 0.3)
		await go(30.6, p.y + 1.2, 0.3)
		await go(30.6, q.y + 1.2, 0.3)
		await go(q.x - 1.2, q.y + 1.2, 0.3)
	elif p.y == q.y:
		var d := signf(q.x - p.x)
		await go(p.x + d * 1.4, p.y + 0.9, 0.2)
		await go(q.x - d * 1.4, q.y + 0.9, 0.2)
	else:
		var d := signf(q.y - p.y)
		await go(p.x + 0.9, p.y + d * 1.4, 0.2)
		await go(q.x + 0.9, q.y - d * 1.4, 0.2)


func _floodworks() -> void:
	var l := level as Floodworks
	if level.stage < 1:
		await go(4.6, 2.2, 0.5)
		get_tree().create_timer(5.0).timeout.connect(func(): shot.emit("machine0"))
		await machine("tanks", func(m): return "tanks_%d" % m)
		await go(23.0, 2.8, 0.5)
		await pass_gate(0)
	if level.stage < 2:
		if me().global_position.x < 32.0: # else it is among the canals already
			var start := Machines.Canal.island(0 if who == "orange" else 4)
			await go(30.6, start.y + 1.2, 0.3)
			await go(31.0 + start.x - 1.2, start.y + 1.2, 0.3)
		var canal: Machines.Canal = level.parts.canal
		var calm := 0.0
		var moves := 0
		while true:
			if mate().global_position.x > 66.0 and (_node(me()) in [3, 7] or me().global_position.x > 65.0):
				break
			var a := _node(level.players.orange)
			var b := _node(level.players.coral)
			calm = calm + get_physics_process_delta_time() if a >= 0 and b >= 0 and canal.busy <= 0.0 else 0.0
			if calm < 0.7:
				await tick()
				continue
			var s: Array = [a, b] + canal.state.s
			if l.canals.won(s):
				break
			var plan := l.canals.solve(s)
			if plan[0] == -1:
				say("STUCK canals from %s" % [s])
				get_tree().quit(3)
				return
			moves += 1
			if moves == 5:
				shot.emit("machine1")
			var k := 0 if l.canals.who(plan[0]) == who else -1
			if k < 0 and shares() and level.companion._lead >= Companion.LEAD: # it is three moves ahead and waits: one of mine is possible as well
				k = l.canals.early(s, plan, who)
			if k >= 0:
				var e: int = plan[k] % 10
				var at: int = s[0 if who == "orange" else 1]
				if e == 9:
					await push("canal_v%d" % at)
				else:
					var ed: Array = l.canals.cfg.edges[e]
					await _walk_edge(at, ed[1] if ed[0] == at else ed[0])
				await nap(1.0)
			elif shares():
				var was: Array = s
				await until(func(): return [_node(level.players.orange), _node(level.players.coral)] + canal.state.s != was, "the companion's step on the canals", 40.0)
			elif ai():
				var e: int = plan[0] % 10
				var at: int = s[0 if who == "coral" else 1]
				var was: Array = s
				var changed := func(): return [_node(level.players.orange), _node(level.players.coral)] + canal.state.s != was and _node(mate()) >= 0
				if e == 9:
					await ask("canal_v%d" % at, changed)
				else:
					var ed: Array = l.canals.cfg.edges[e]
					var to: int = ed[1] if ed[0] == at else ed[0]
					var c := Machines.Canal.island(to)
					level._ping(who, Vector3(31 + c.x, 1, c.y), "")
					await until(changed, "companion to cross to %d" % to, 30.0)
			else:
				var was: Array = s
				await until(func(): return [_node(level.players.orange), _node(level.players.coral)] + canal.state.s != was, "friend's step on the canals", 60.0)
			calm = 0.0
		say("solved canals in %d steps" % moves)
		await go(67.6, me().global_position.z, 0.4)
		await pass_gate(1)
	if not level.puzzle_done(2): # else the boss is there already
		if shares():
			await _loads(func(_id): pass)
			var need := func() -> int: return l.balance.cfg.targets[0] - ((level.parts.pan0 as Machines.Scale).sum() - level.parts.shift.state.s[0])
			var t := 0.0
			while level.parts.shift.state.s[0] != need.call() and t < 40.0:
				var was: int = level.parts.shift.state.s[0]
				if (was < need.call()) == (who == "orange"):
					await push("shift_0" if who == "orange" else "shift_1")
				await nap(0.4)
				t += 0.4
		for i in (0 if shares() else 6):
			if level.parts["w%d" % i].state.at == "scale":
				continue
			if ai() and not mine(i):
				var pan := "pan%d" % l.balance.cfg.side[i]
				await ask("w%d" % i, func(): return mate().carrying == "w%d" % i, "pick")
				await ask(pan, func(): return level.parts["w%d" % i].state.at == "scale", "place")
			if mine(i):
				await _pick("w%d" % i)
				await _place("w%d" % i, pos("pan%d" % l.balance.cfg.side[i]))
		shot.emit("machine2")
		var shift: Machine = level.parts.shift
		while not shares() and shift.state.s[0] != l.balance.cfg.w:
			var left: bool = shift.state.s[0] < l.balance.cfg.w
			var was: int = shift.state.s[0]
			if left == (who == "orange"):
				await push("shift_0" if left else "shift_1")
			elif ai():
				await ask("shift_0" if left else "shift_1", func(): return shift.state.s[0] != was)
			await until(func(): return shift.state.s[0] != was, "water to shift", 30.0)
			await nap(0.4)
		await until(func(): return level.puzzle_done(2), "balance", 40.0) # behind it waits the boss, see `finale`
		await go(94.4, 1.0, 0.5)
	await finale()


# --- Skyrail --------------------------------------------------------------------------------

func _skyrail() -> void:
	var l := level as Skyrail
	if level.stage < 1:
		await go(6.4, 0.6, 0.5)
		get_tree().create_timer(8.0).timeout.connect(func(): shot.emit("machine0"))
		await machine("track", func(m): return "track_t%d" % m)
		await go(23.0, 0.5, 0.5)
		await pass_gate(0)
	if level.stage < 2:
		await go(31.9, 0.8, 0.4)
		if who == "coral":
			await go(31.9, 5.0, 0.4)
			await go(31.9, 7.9, 0.4)
		get_tree().create_timer(6.0).timeout.connect(func(): shot.emit("machine1"))
		await machine("rail", func(m): return "rail_%d" % m)
		await go(46.0, 5.6, 0.5)
		await pass_gate(1, 5.0)
	if not level.puzzle_done(2): # else the boss is there already
		var k := 0 if who == "orange" else 1
		var c: Machines.TwinCarts = level.parts.carts
		var a: Vector3 = c.to_global(c.at(k, l.carts.cfg.from[k].x, l.carts.cfg.from[k].y))
		await go(63.4, 8.0, 0.4)
		await go(a.x, 8.0, 0.3)
		await go(a.x, a.z, 0.3)
		get_tree().create_timer(5.0).timeout.connect(func(): shot.emit("machine2"))
		await machine("carts", func(m): return "carts_%d" % m)
		var b: Vector3 = c.to_global(c.at(k, l.carts.cfg.to[k].x, l.carts.cfg.to[k].y))
		await go(b.x, b.z, 0.3)
		await go(b.x, -6.4, 0.3)
		await go(94.0, -6.4, 0.4)
	await finale(pos("gate_2").z)


# --- Creek Crossing ----------------------------------------------------------------------------

func _over_bridge(to_far: bool) -> void:
	await go(7.0 if to_far else 15.4, 0, 0.3)
	await go(15.4 if to_far else 7.0, 0, 0.3)


func _fetch(id: String) -> void:
	await go(19.5, 4.6)
	await go(19.5, 7.5)
	await go(19.5, 8.9)
	await _pick(id)
	await go(19.5, 8.9)
	await go(19.5, 7.5)
	await go(19.5, 4.6)


func _creek() -> void:
	var l := level as Creek
	var pt := level.parts
	var lead := who == "orange"
	if level.stage < 1:
		if pt.bridge.state.latched:
			pass
		elif lead:
			await hold("lever_a")
			say("holding the bridge lever")
			get_tree().create_timer(2.5).timeout.connect(func(): shot.emit("hold"))
			await until(func(): return pt.bridge.state.latched, "latch")
			await let_go()
		else:
			await until(func(): return pt.bridge.open >= 1.0, "bridge down")
			await _over_bridge(true)
			await _fetch("w_decoy")
			await go(pos("latch").x, pos("latch").z - 1.15)
			await use("w_decoy")
			await until(func(): return pt.w_decoy.state.at == "pad", "wrong weight sent back", 6.0)
			say("wrong weight was refused")
			await _fetch("w_latch")
			await go(pos("latch").x, pos("latch").z - 1.15)
			await use("w_latch")
			await until(func(): return pt.latch.state.filled == "w_latch", "latch filled", 6.0)
			say("bridge latched")
		if shares():
			await until(func(): return mate().holding == "", "companion to let go", 10.0)
			await _loads(func(id: String):
				var near_bank: bool = pos(id).x < 10.0
				if near_bank != (me().global_position.x < 10.0):
					await _over_bridge(not near_bank)
				if not near_bank:
					await go(17.0, 0.4, 0.4))
		elif ai():
			await until(func(): return mate().holding == "", "companion to let go", 10.0)
			level.companion._pause = _args.has("--orders")
			for i in 6:
				if (i < 3) != lead and l.scales.cfg.side[i] != 2:
					var pan := "scale_%d" % l.scales.cfg.side[i]
					await ask("p%d" % i, func(): return mate().carrying == "p%d" % i, "pick")
					await ask(pan, func(): return level.parts["p%d" % i].state.at == "scale", "place")
		for i in (0 if shares() else 6): # the near bank holds weights 0 to 2, the far bank 3 to 5
			if (i < 3) != lead or l.scales.cfg.side[i] == 2 or pt["p%d" % i].state.at == "scale":
				continue
			if i < 3 and me().global_position.x > 10:
				await _over_bridge(false)
			await _pick("p%d" % i)
			if i < 3:
				await _over_bridge(true)
			await go(17.0, 0.4, 0.4)
			await _place("p%d" % i, pos("scale_%d" % l.scales.cfg.side[i]))
		shot.emit("scales")
		if me().global_position.x < 10:
			await _over_bridge(true)
		await until(func(): return pt.scale_0.right() and pt.scale_1.right(), "both scales", 60.0)
		say("scales balanced")
		await go(20.0, 0.6, 0.6)
		await until(func(): return pt.gate_a.state.open, "gate A")
		await go(22.5, side())
		await go(27.0, side())
		await until(func(): return level.stage == 1, "stage 2")
	if level.stage < 2:
		for d in 4:
			if l.delivered() > d:
				continue
			var op := l.first if d % 2 == 0 else level.other(l.first)
			if op == who:
				await _operate(d)
			else:
				await _deliver(d, l.order.cfg.answer[d])
			await until(func(): return l.delivered() > d, "delivery %d" % (d + 1), 90.0)
			say("delivery %d done" % (d + 1))
		if me().holding != "":
			await let_go()
		await _come_down()
		await go(43.2, 0.0, 0.5)
		await until(func(): return pt.gate_b.state.open, "gate B")
		await go(44.6, side())
		await go(48.6, side())
		await until(func(): return level.stage == 2, "stage 3")
	say("stage 3")
	if not pt.raft.solved(): # else the boss is there already
		if me().global_position.x < 58.0 or mate().global_position.x < 58.0:
			await _ferries(lead)
		await go(62.9, 0.4, 0.4)
		var r: SlideFerry = pt.raft
		var a := r.to_global(r.cell_pos(l.maze.start()))
		await go(63.0, a.z, 0.3)
		await go(a.x, a.z, 0.4)
		get_tree().create_timer(3.0).timeout.connect(func(): shot.emit("machine2"))
		await machine("raft", func(m): return "raft_%d" % m)
		var b := r.to_global(r.cell_pos([l.maze.cfg.to.x, l.maze.cfg.to.y]))
		await go(b.x, b.z, 0.4)
		await go(84.4, b.z, 0.3)
	await _creek_end()


func _creek_end() -> void:
	var pt := level.parts
	await boss()
	await until(func(): return (pt.boss as Mossback).crossing(), "the stones in the creek")
	await go(96.8, 2.9 + side() * 0.4, 0.4)
	await go(104.2, 2.9 + side() * 0.4, 0.4)
	await hold(await _free_handle())
	await until(func(): return pt.gate_c.state.open, "final gate")
	shot.emit("final")
	await let_go()
	await go(105.6, side(), 0.4)
	await go(110.4, side(), 0.4)
	await until(func(): return level.done, "finish")
	say("FINISHED in %.1fs of game time" % level.clock)


func _come_down() -> void:
	if me().global_position.y > 3.0:
		await go(44.6, -4.0, 0.4)
		await go(44.6, 0.4, 0.4)


func _operate(d: int) -> void:
	var l := level as Creek
	var k: int = l.order.cfg.answer[d]
	await _come_down()
	await go(31.6, 1.2, 0.5)
	if ai() and not auto():
		level._ping(who, pos("f%d" % k), "f%d" % k)
	while l.delivered() == d:
		var on := mate().platform_id == "lift"
		var up := mate().global_position.y > 3.0
		var want: bool = (on and not (mate().carrying != "" and k < 2)) or (not on and up and k < 2)
		if want and me().holding == "":
			await nap(0.4)
			await hold("lift_lever")
		elif not want and me().holding != "":
			await nap(0.4)
			await let_go()
		await tick()


func _deliver(d: int, k: int) -> void:
	var lift: Mover = level.parts.lift
	if k < 2: # from the ledge down to the floor
		if me().global_position.y < 3.0 or me().platform_id == "lift": # it may go down again at once
			await _board(true)
		await _pick("f%d" % k)
		await go(34.5, -4.6)
		await until(func(): return lift.at.x > 0.99, "lift up", 40.0)
		await go(34.5, -1.5)
		await until(func(): return lift.at.x < 0.01, "lift down", 40.0)
		if d == 0:
			shot.emit("lift")
		await go(37.0, -0.6)
	else:
		await _come_down()
		await go(39.8, 0.0, 0.5)
		await go(39.8, 3.4, 0.4)
		await _pick("f%d" % k)
		await go(39.8, 3.4, 0.4)
		await go(39.8, -0.4, 0.5)
		await _board(true)
	await _place("f%d" % k, pos("s%d" % k))


func _board(up: bool) -> void:
	var lift: Mover = level.parts.lift
	if me().global_position.x < 33.5: # around the shaft, not across the lift
		await go(32.0, 1.3, 0.4)
	await go(37.0, 1.2, 0.4)
	for attempt in 5: # step on again after a slip, like a person would
		await go(37.2, -1.2)
		await until(func(): return lift.at.x < 0.01, "lift at the bottom", 40.0)
		await go(34.5, -1.5)
		if not up:
			return
		await until(func(): return lift.at.x > 0.99 or me().platform_id != "lift", "lift at the top", 40.0)
		if lift.at.x > 0.99 and me().global_position.y > 3.0:
			await go(34.5, -4.6)
			return


func _ferries(lead: bool) -> void:
	var pt := level.parts
	if lead:
		if ai():
			await go(48.6, 2.3, 0.4)
		await until(func(): return mate().platform_id == "ferry", "coral aboard")
		await nap(0.4)
		await hold("k0")
		await until(func(): return mate().global_position.x > 58.2, "coral across")
		await let_go()
		await go(50.2, 0)
		await until(func(): return pt.ferry.at.x < 0.01, "ferry back")
		await go(52.5, 0)
		await until(func(): return pt.ferry.at.x > 0.99, "ferry over")
		await go(59.2, 0.4)
	else:
		await go(50.2, 0)
		await go(52.5, 0)
		shot.emit("ferry")
		await until(func(): return pt.ferry.at.x > 0.99, "ferry over")
		await go(59.2, 0)
		await go(60.6, -3.5, 0.3)
		await use("release")
		await until(func(): return not pt.k1.state.locked, "wheel free")
		say("return wheel freed")
		await go(59.2, 1.0)
		await hold("k1")
		await until(func(): return pt.ferry.at.x < 0.01, "ferry sent back")
		await let_go()
		await until(func(): return mate().platform_id == "ferry", "orange aboard")
		await nap(0.5)
		await hold("k1")
		await until(func(): return mate().global_position.x > 58.2, "orange across")
		await let_go()
	say("both on the island")
