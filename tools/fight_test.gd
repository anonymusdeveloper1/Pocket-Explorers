extends Node
## Everything about getting hit, which good players never show: hearts go down, an
## explorer sits, the friend helps up, both down starts the fight again, the ram
## needs both tools, and the eagle throws the climber off unless it is hit.
## godot --headless --fixed-fps 60 --path . res://tools/fight_test.tscn

var lv: Cliff
var bad := 0


func _ready() -> void:
	lv = Cliff.new()
	lv.world_seed = 5
	lv.offline = true
	add_child(lv)
	await wait(0.5)
	for who: String in ["orange", "coral"]:
		lv.set_state("tool_" + who, {"taken": true})
	await wait(0.2)
	var o: Player = lv.players.orange
	var c: Player = lv.players.coral
	lv.stage = 1
	o.teleport(Vector3(36, 16.05, -8.4))
	c.teleport(Vector3(40, 16.05, -8.4))
	var k: Pack = lv.parts.pack
	await until(func(): return k.state.on, 3.0)
	check("the fight starts when both are there", k.state.on and lv.fighting())
	check("planks can't be hit during the fight", (lv.parts.puzzle as Machine).aim_spots("orange").is_empty())
	await until(func(): return lv.hearts.orange < 3 or lv.hearts.coral < 3, 25.0)
	check("a wolf that isn't stopped takes a heart", lv.hearts.orange < 3 or lv.hearts.coral < 3, str(lv.hearts))
	for i in 3:
		o.hurt_left = 0.0
		lv.hurt("orange", o.global_position + Vector3(1, 0, 0))
	check("no hearts left: sits down", o.down and lv.hearts.orange <= 0)
	var at := o.global_position
	o.move = Vector2(1, 0)
	await wait(1.9)
	at = o.global_position
	await wait(0.5)
	check("can't walk while down", o.global_position.distance_to(at) < 0.05)
	o.move = Vector2.ZERO
	c.teleport(o.global_position + Vector3(0.9, 0.05, 0))
	c.down = false
	lv.hearts.coral = 3
	await wait(0.1)
	check("the friend sees HELP UP", lv.use_label("coral") == "HELP UP", lv.use_label("coral"))
	lv._use("coral", "rescue_orange", true, c.global_position)
	await wait(0.1)
	check("helped up with full hearts", not o.down and lv.hearts.orange == 3)
	for who: String in ["orange", "coral"]:
		for i in 4:
			lv.players[who].hurt_left = 0.0
			lv.hurt(who, lv.players[who].global_position + Vector3(1, 0, 0))
	check("both can be down", o.down and c.down)
	await wait(2.6)
	check("both down: up again, fight from the start", not o.down and not c.down and lv.hearts.orange == 3 and k.state.wave == 0, str(k.state))
	# the ram
	for id: String in ["wolf_1", "wolf_2"]:
		lv.set_state(id, {"mode": "gone"})
	lv.set_state("pack", {"on": true, "wave": 1})
	var r: Creature = lv.parts.ram
	r.wake()
	await wait(0.2)
	r.struck_by("coral", "bow", 0)
	check("an arrow alone does nothing to the ram", r.state.hp == 3 and r.state.mode != "stun")
	r.struck_by("orange", "hammer", 0)
	check("the hammer makes it dizzy", r.state.mode == "stun" and r.state.hp == 3)
	r.struck_by("orange", "hammer", 0)
	check("the hammer alone never beats it", r.state.hp == 3)
	r.struck_by("coral", "bow", 0)
	check("then the arrow hits the crystal", r.state.hp == 2)
	for i in 2:
		r.struck_by("orange", "hammer", 0)
		r.struck_by("coral", "bow", 0)
	check("after three rounds it runs", r.state.mode == "flee")
	await until(func(): return k.state.done, 5.0)
	check("the fight is over", k.state.done and not lv.fighting())
	# the eagle
	lv.stage = 0
	lv.set_state("wall_1", {"won": 1, "round": 1})
	lv.set_state("balloon_a", {"stop": 3})
	var w: FreeWall = lv.parts.wall_2
	var stand := -1
	for i in w.cl().g.length():
		if w.cl().holds(i, w.state.s) and i >= FreeWall.W * 2:
			stand = i
			break
	await wait(0.1)
	lv.hold_wall("coral", w, w.middle(stand))
	var e: Swooper = lv.parts.eagle_a
	e._next = 0.1
	await until(func(): return e.state.mode == "scream", 3.0)
	check("the eagle comes for the climber", e.state.mode == "scream")
	check("only the helper can aim at it", not e.aim_spots("orange").is_empty() and e.aim_spots("coral").is_empty())
	await until(func(): return e.state.mode == "flee", 8.0)
	check("nobody hits it: the climber loses a heart", lv.hearts.coral == 2, str(lv.hearts))
	check("and still hangs on", c.cling == w)
	await until(func(): return e.state.mode == "away", 5.0)
	e._next = 0.1
	await until(func(): return e.state.mode == "scream", 3.0)
	e.struck_by("orange", "hammer", 0)
	await wait(2.5)
	check("hit in time: it flies away and does nothing", lv.hearts.coral == 2 and e.state.mode in ["flee", "away"])
	c.hurt_left = 0.0
	lv.hearts.coral = 1
	lv.hurt("coral", c.global_position + Vector3(1, 0, 1))
	await wait(1.2)
	check("no hearts on the rock: falls to the ledge, up again with all hearts", c.cling == null and not c.down and lv.hearts.coral == 3, "%s %s" % [c.global_position.snappedf(0.1), lv.hearts])
	# falling after the climb is done
	for i in 2:
		lv.set_state("wall_%d" % (i + 1), {"won": 1, "round": 1})
	o.teleport(Vector3(20, 1.05, 2))
	await wait(2.0)
	check("who falls after the last ledge is brought up again", o.global_position.y > 15.5, str(o.global_position.snappedf(0.1)))
	# the boss
	lv.stage = 2
	for i in 5:
		lv.set_state("wall_%d" % (i + 1), {"won": 1, "round": 1})
	check("the last gate stays shut before the boss is beaten", not lv.solved(2))
	lv.heal_all()
	o.teleport(Vector3(62, 46.05, -25.4))
	c.teleport(Vector3(66, 46.05, -25.4))
	var b: Pack = lv.parts.pack_boss
	var s: StormEagle = lv.parts.storm
	await until(func(): return b.state.on, 3.0)
	check("the storm eagle comes on the summit", b.state.on and s.state.mode == "prowl")
	check("in the air only arrows can aim at it", s.aim_spots("orange").is_empty() and s.aim_spots("coral").size() == 2)
	s.struck_by("orange", "hammer", 0)
	check("the hammer does nothing up there", s.state.hp == 3 and s.state.mode == "prowl")
	await until(func(): return lv.hearts.orange < 3 or lv.hearts.coral < 3, 20.0)
	check("whoever stays in the red ring loses a heart", lv.hearts.orange < 3 or lv.hearts.coral < 3, str(lv.hearts))
	lv.heal_all()
	for turn in 3:
		await until(func(): return s.air(), 12.0)
		s.struck_by("coral", "bow", 0)
		check("round %d: one rope is not enough" % (turn + 1), s.air())
		s.struck_by("coral", "bow", 1)
		await until(func(): return s.state.mode == "stun", 3.0)
		var hp: int = s.state.hp
		s.struck_by("coral", "bow", 0)
		check("round %d: down, and arrows alone do nothing" % (turn + 1), s.state.mode == "stun" and s.state.hp == hp)
		s.struck_by("orange", "hammer", 0)
		check("round %d: the hammer hits the crown" % (turn + 1), s.state.hp == hp - 1)
	await until(func(): return b.state.done, 8.0)
	check("after three rounds it gives up and the gate can open", b.state.done and lv.solved(2))
	print("FIGHT-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func until(f: Callable, limit: float) -> void:
	var t := 0.0
	while not f.call() and t < limit:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func check(what: String, ok: bool, note := "") -> void:
	print("  %-4s %s %s" % ["ok" if ok else "BAD", what, note])
	bad += 0 if ok else 1
