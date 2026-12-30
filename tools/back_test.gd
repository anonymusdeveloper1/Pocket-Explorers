extends Node
## Nobody stays lost: who got off the map after all is back within a few seconds, and "bring me back" in the pause
## menu helps in every situation: hands full, at a lever, aiming, on a wall, in a fight.
## godot --headless --fixed-fps 60 --path . res://tools/back_test.tscn

var bad := 0


func _ready() -> void:
	await _stray()
	await _pond()
	await _gaps()
	await _hands()
	await _walls()
	await _fight()
	await _won()
	await _terrace()
	await _rides()
	await _summit()
	print("BACK-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func check(what: String, ok: bool, more: Variant = "") -> void:
	bad += 0 if ok else 1
	print("  %-4s %s %s" % ["ok" if ok else "BAD", what, "" if ok else more])


func make(l: Level) -> Level:
	l.world_seed = 5
	l.offline = true
	add_child(l)
	for i in 15:
		await get_tree().physics_frame
	return l


func gone(l: Level) -> void:
	remove_child(l)
	l.queue_free()
	await get_tree().process_frame


func nap(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


## Pressed twice right after each other: the second time it does not take the last safe place.
func twice(lv: Level, who: String) -> void:
	lv.active = who
	lv.bring_back()
	await nap(0.6)
	lv.bring_back()
	await nap(0.8)


## What both have crossed carries nobody a second time: a wall, a raft, the shut door of a boss. So after the fight one
## stays with the friend, before the last gate.
func _won() -> void:
	for l: Level in [Creek.new(), Switchworks.new(), Lighthouse.new(), Floodworks.new(), Skyrail.new(), Grove.new(), Mine.new(), Observatory.new(), Falls.new(), Clockwork.new(), ElderTree.new(), Giant.new()]:
		var lv := await make(l)
		lv.skip_to_boss()
		await nap(0.3)
		lv.set_state("pack_boss", {"on": true, "done": true})
		lv.set_state("boss", {"mode": "asleep", "hp": 0})
		var h: Vector3 = lv.parts.h1.global_position
		for who: String in ["orange", "coral"]:
			lv.players[who].teleport(Vector3(h.x - 1.2, h.y + 0.05, h.z + (1.3 if who == "orange" else 2.6)))
		await nap(0.8)
		await twice(lv, "orange")
		check("%s: after the fight it leaves you with your friend" % lv.title(), lv.players.orange.global_position.distance_to(lv.players.coral.global_position) < 4.0, lv.players.orange.global_position)
		await gone(lv)


func _terrace() -> void:
	for l: Level in [Falls.new(), Giant.new()]:
		var lv := await make(l)
		for who: String in ["orange", "coral"]:
			lv.set_state("tool_" + who, {"taken": true})
		lv.solve_now("wall_a")
		lv.set_state("gate_0", {"open": true})
		for who: String in ["orange", "coral"]:
			lv.players[who].teleport(Vector3(17.0, 16.05, -9.5 + (1.4 if who == "orange" else 0.0)))
		await nap(0.8)
		await twice(lv, "coral")
		check("%s: on the terrace above the wall it leaves you up there" % lv.title(), lv.players.coral.global_position.y > 15.0, lv.players.coral.global_position)
		await gone(lv)


## Who is brought back from a raft or cart does not leave it in the middle of the maze.
func _rides() -> void:
	for q: Array in [[Creek.new(), "raft"], [Skyrail.new(), "carts"]]:
		var lv := await make(q[0])
		lv.stage = 2
		var m: Machine = lv.parts[q[1]]
		var s: Array = m.logic().start()
		for mv: int in m.logic().solve(s).slice(0, 2):
			s = m.logic().step(s, mv)
		m.state.s = s
		m.apply({}, true)
		for k in 2:
			var n: Node3D = lv.platform_node("raft") if q[1] == "raft" else (m as Machines.TwinCarts).platform_n(k)
			lv.players[["orange", "coral"][k]].teleport(n.global_position + Vector3(0.4 - 0.8 * k if q[1] == "raft" else 0.0, 0.12, 0))
		await nap(0.6)
		await twice(lv, "orange")
		await twice(lv, "coral")
		await nap(1.0)
		check("%s: the ride waits at its start again" % lv.title(), m.state.s == m.logic().start(), m.state.s)
		await gone(lv)


func _summit() -> void:
	var lv := await make(Cliff.new())
	for who: String in ["orange", "coral"]:
		lv.set_state("tool_" + who, {"taken": true})
	lv.skip_to_boss()
	lv.players.orange.teleport(Vector3(63.0, 46.05, -22.8))
	lv.players.coral.teleport(Vector3(65.0, 46.05, -22.8))
	await nap(1.0)
	lv.active = "orange"
	lv.bring_back()
	await nap(0.3)
	lv.bring_back()
	await nap(0.3)
	check("%s: in the last fight it leaves you on the summit" % lv.title(), lv.players.orange.global_position.y > 45.0, lv.players.orange.global_position)
	await gone(lv)


func _stray() -> void:
	for l: Level in [Creek.new(), Falls.new()]:
		var lv := await make(l)
		var rock := StaticBody3D.new() # somewhere out there
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(6, 1, 6)
		c.shape = b
		rock.add_child(c)
		lv.add_child(rock)
		rock.global_position = Vector3(4, 5, 30)
		var p: Player = lv.players.orange
		var home := p.safe_point
		p.teleport(Vector3(4, 5.6, 30), false)
		await nap(0.8)
		check("%s: stands out there for a moment" % lv.title(), p.global_position.z > 25.0, p.global_position)
		await nap(2.2)
		check("%s: is brought back by itself" % lv.title(), p.global_position.distance_to(home) < 2.0, [p.global_position, home])
		p.teleport(home + Vector3(0, 0.1, 0))
		await nap(4.0)
		check("%s: and is left alone on the way" % lv.title(), p.global_position.distance_to(home) < 1.0, p.global_position)
		await gone(lv)


## The stones in the ponds of Glow Grove are far from the banks, but they belong to the puzzle.
func _pond() -> void:
	var lv := await make(Grove.new())
	var p: Player = lv.players.orange
	var f: Machines2.StoneField = lv.parts.stones_b
	var all := true
	for m: int in range(f.state.s.size()).filter(func(q): return f.f().cfg.loose[q] == 0).slice(4, 18):
		var at := f.to_global(f.at(m))
		p.teleport(at + Vector3(0, 0.1, 0), false)
		await nap(2.2)
		all = all and p.global_position.distance_to(at) < 1.2
	check("%s: nobody is taken off the stones in a pond" % lv.title(), all, p.global_position)
	await gone(lv)


## Two gaps that are just as wide as an explorer: whoever gets in there can move no more, and is freed by itself. One is in the
## scenery, the other is built here, because the scenery may change.
func _gaps() -> void:
	for q: Array in [[Grove.new(), Vector3(86.2, 1.05, -7.7)], [Mine.new(), Vector3(2.0, 1.02, -2.6)]]:
		var lv := await make(q[0])
		if lv is Mine:
			var m: Vector3 = q[1]
			for s: float in [-1.0, 1.0]:
				lv._unseen(m + Vector3(s * 0.63 - 0.30, -0.5, -0.9), m + Vector3(s * 0.63 + 0.30, 2.5, 0.9))
				lv._unseen(m + Vector3(-0.9, -0.5, s * 0.63 - 0.30), m + Vector3(0.9, 2.5, s * 0.63 + 0.30))
			lv._unseen(m + Vector3(-0.9, 1.51, -0.9), m + Vector3(0.9, 2.5, 0.9))
		var p: Player = lv.players.orange
		await nap(0.5)
		check("%s: nobody is stuck on open ground" % lv.title(), not p.wedged(), p.global_position)
		p.teleport(q[1], false)
		await nap(0.1)
		check("%s: stuck in the gap" % lv.title(), p.wedged(), p.global_position)
		for k in 30: # pushes in all directions and jumps
			p.move = Vector2.RIGHT.rotated(k * 0.7)
			p.press_jump()
			await nap(0.1)
		p.move = Vector2.ZERO
		await nap(0.5)
		check("%s: freed from it" % lv.title(), not p.wedged() and p.global_position.distance_to(q[1]) > 1.5 and lv.on_way(p.global_position), p.global_position)
		await gone(lv)


func _hands() -> void:
	var lv := await make(Creek.new())
	var p: Player = lv.players.orange
	p.teleport(Vector3(2.0, 1.05, 2.6))
	await nap(0.6)
	var safe := p.safe_point
	p.teleport(lv.parts.lever_a.global_position + Vector3(0, 0.05, 0.95), false)
	lv._use("orange", "lever_a", true, p.global_position)
	await nap(0.2)
	check("holds the lever", p.holding == "lever_a", p.holding)
	p.safe_point = safe
	lv.bring_back()
	await nap(0.6)
	check("bring me back lets go of the lever", p.holding == "" and lv.parts.lever_a.state.by == "" and p.global_position.distance_to(safe) < 1.5, [p.holding, p.global_position])
	var w: Weight = lv.parts.p0
	p.teleport(w.global_position + Vector3(0.9, 0.05, 0))
	lv._use("orange", "p0", true, p.global_position)
	await nap(0.3)
	check("carries a weight", p.carrying == "p0", p.carrying)
	lv.bring_back()
	await nap(0.6)
	check("the second time leads to the start of the stage, with empty hands", p.carrying == "" and p.global_position.distance_to(lv.spawn(0, "orange")) < 1.5, [p.carrying, p.global_position])
	await gone(lv)


func _walls() -> void:
	var lv := await make(Falls.new())
	for who: String in lv.players:
		lv.set_state("tool_" + who, {"taken": true})
	var w: Crag = lv.parts.wall_a
	for who: String in lv.players:
		lv.players[who].teleport(w.to_global(w.spot(0, w.cell(who))))
		w.host_use(who, true)
	await nap(0.3)
	var s: Array = w.state.s
	for m: int in w.logic().solve(s).slice(0, 3):
		s = w.logic().step(s, m)
	lv.set_state("wall_a", {"s": s, "m": -2})
	await nap(0.5)
	check("both hang on the wall, some way up", lv.players.orange.mount == w and w.state.s != w.logic().start())
	lv.bring_back()
	await nap(0.6)
	check("bring me back begins this part of the wall again", w.state.s == w.logic().start() and lv.players.orange.mount == w, w.state.s)
	await gone(lv)
	lv = await make(Cliff.new())
	for who: String in lv.players:
		lv.set_state("tool_" + who, {"taken": true})
	await nap(0.3)
	var f: FreeWall = lv.cliffs[0]
	lv.active = f.climber()
	var p := lv.me()
	p.teleport(f.global_position + Vector3(0, 0.05, 2.0))
	await nap(0.5)
	lv.hold_wall(lv.active, f, f.middle(f.cl().start()[0] if f.cl().start()[0] >= 0 else 3))
	await nap(0.2)
	check("hangs on the rock", p.cling == f)
	lv.bring_back()
	await nap(0.8)
	check("bring me back puts them on the ground", p.cling == null and p.is_on_floor() and lv.near_way(p.global_position, 1), p.global_position)
	await gone(lv)


func _fight() -> void:
	var lv := await make(Clockwork.new())
	lv.skip_to_boss()
	await nap(3.5)
	check("the fight is on", lv.fighting())
	var p := lv.me()
	p.teleport(p.global_position + Vector3(3, 0.1, 1.0))
	await nap(0.5)
	lv.press_gear(true)
	await nap(0.1)
	p.hurt_left = 0.0
	lv.bring_back()
	await nap(0.2)
	lv.bring_back()
	await nap(0.6)
	var k := lv.pack()
	check("in a fight it leads to where the fight begins", k != null and p.global_position.distance_to(k.start_at[0]) < 3.0 and not p.aim_on, [p.global_position, k.start_at if k else null])
	await gone(lv)
