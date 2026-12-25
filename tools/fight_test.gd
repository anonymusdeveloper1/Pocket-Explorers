extends Node
## Everything about getting hit, which good players never show: hearts go down, an
## explorer sits, the friend helps up, both down starts the fight again, the ram
## needs both tools, and the eagle throws the climber off unless it is hit.
## godot --headless --fixed-fps 60 --path . res://tools/fight_test.tscn

var lv: Cliff
var bad := 0
var said := "" ## the last message


func _ready() -> void:
	lv = Cliff.new()
	lv.world_seed = 5
	lv.offline = true
	add_child(lv)
	lv.toast.connect(func(t: String): said = t)
	await sounds()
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
	await walk_into(o, r, "the ram", 0.9)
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
	check("the storm eagle comes on the summit", b.state.on and s.state.mode == "enter")
	check("nobody can hit it while it arrives", s.aim_spots("coral").is_empty())
	await until(func(): return s.state.mode == "prowl", 4.0)
	check("in the air only arrows can aim at it", s.aim_spots("orange").is_empty() and s.aim_spots("coral").size() == 2)
	s.struck_by("orange", "hammer", 0)
	check("the hammer does nothing up there", s.state.hp == 3 and s.state.mode == "prowl")
	await until(func(): return lv.hearts.orange < 3 or lv.hearts.coral < 3, 20.0)
	check("whoever stays in the red ring loses a heart", lv.hearts.orange < 3 or lv.hearts.coral < 3, str(lv.hearts))
	var hit_: Player = o if lv.hearts.orange < 3 else c
	var high := 0.0
	for i in 40: # it stood exactly where the eagle came down
		await get_tree().physics_frame
		high = maxf(high, hit_.global_position.y)
	check("who is hit is knocked aside, not up onto its back", high < 47.3 and Vector2(hit_.global_position.x - s.spot.x, hit_.global_position.z - s.spot.z).length() > 1.0, "up to %.1f, %.1f m away" % [high, Vector2(hit_.global_position.x - s.spot.x, hit_.global_position.z - s.spot.z).length()])
	lv.heal_all()
	await until(func(): return s.state.mode == "warn", 12.0)
	hit_ = lv.players[s.state.at]
	hit_.hurt_left = 0.0
	while s.state.mode in ["warn", "leap"]: # not a hair beside the middle of the ring
		hit_.global_position = Vector3(s.state.to.x, hit_.global_position.y, s.state.to.z)
		await get_tree().physics_frame
	high = 0.0
	for i in 40:
		await get_tree().physics_frame
		high = maxf(high, hit_.global_position.y)
	check("the same right under its middle", lv.hearts[hit_.who] == 2 and high < 47.3 and Vector2(hit_.global_position.x - s.spot.x, hit_.global_position.z - s.spot.z).length() > 1.0, "up to %.1f, %.1f m away" % [high, Vector2(hit_.global_position.x - s.spot.x, hit_.global_position.z - s.spot.z).length()])
	lv.heal_all()
	o.teleport(Vector3(70, 46.05, -22.0))
	lv._restart()
	await wait(0.3)
	check("starting the stage again in the fight: the cliffs stay climbed, both stand on the summit", ["wall_3", "wall_4", "wall_5"].all(func(q): return lv.parts[q].solved()) and o.global_position.y > 45.5 and c.global_position.y > 45.5, "%s %s" % [o.global_position.snappedf(0.1), c.global_position.snappedf(0.1)])
	await until(func(): return b.state.on and s.state.mode == "prowl", 9.0)
	check("and the eagle comes again with all its strength", b.state.on and s.state.hp == 3, str(s.state.hp))
	for turn in 3:
		await until(func(): return s.air(), 12.0)
		s.struck_by("coral", "bow", 0)
		check("round %d: one rope is not enough" % (turn + 1), s.air())
		s.struck_by("coral", "bow", 1)
		await until(func(): return s.state.mode == "stun", 3.0)
		var hp: int = s.state.hp
		if turn == 0:
			await wait(0.3)
			await walk_into(o, s, "the storm eagle", 1.2)
		s.struck_by("coral", "bow", 0)
		check("round %d: down, and arrows alone do nothing" % (turn + 1), s.state.mode == "stun" and s.state.hp == hp)
		s.struck_by("orange", "hammer", 0)
		check("round %d: the hammer hits the crown" % (turn + 1), s.state.hp == hp - 1)
		said = ""
		s.struck_by("orange", "hammer", 0) # a second one was already in the air
		check("round %d: a late hammer gets no wrong advice" % (turn + 1), said == "" and s.state.hp == hp - 1, said)
	await until(func(): return b.state.done, 9.0)
	check("after three rounds it gives up and the gate can open", b.state.done and lv.solved(2))
	check("its crown lies on the gate", crowns() == 1, str(crowns()))
	s.apply({}, true)
	await wait(0.1)
	check("whoever joins now sees it there too", crowns() == 1, str(crowns()))
	s._from = Vector3.ZERO
	s.state = {"mode": "leap", "hp": 2, "ropes": 0, "pegs": [null, null], "to": Vector3(64, 46, -26), "last": 1.0, "hits": 1, "turn": 1}
	s.apply({}, true)
	check("whoever joins in the middle of a dive sees it start above the ring", s._from.distance_to(Vector3(64, 46, -26)) < 6.0, str(s._from))
	await dropped_out(o, c)
	print("FIGHT-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


## A phone that is suddenly gone: its explorer must be able to go on, with the AI or later.
func dropped_out(o: Player, c: Player) -> void:
	lv._raise("coral", true, false)
	check("the friend aims", c.aim_on)
	lv.friend_gone()
	check("the friend is gone: the pose is over", not c.aim_on)
	c.down = true
	lv.hearts.coral = 0
	lv.friend_gone()
	check("nobody goes on with no hearts", not c.down and lv.hearts.coral == 3, str(lv.hearts))
	lv._raise("orange", true, false)
	lv._restart()
	await wait(0.1)
	check("starting the stage again ends the aiming", not o.aim_on)
	check("and takes the crown off the gate", crowns() == 0, str(crowns()))
	for who: String in ["orange", "coral"]:
		lv.set_state("tool_" + who, {"taken": true})
	lv._raise("orange", true, false)
	lv._finish(10.0)
	check("nobody aims in the victory picture", not o.aim_on)


func crowns() -> int:
	var at: Vector3 = (lv.parts.gate_2 as Node3D).global_position + Vector3(0, 4.02, 0)
	return lv.get_children().filter(func(n): return n is MeshInstance3D and not n.is_queued_for_deletion() and n.global_position.distance_to(at) < 0.4).size()


## Steps and other short sounds may not cut off the long ones.
func sounds() -> void:
	Sfx.play("eagle_scream", 1.0, 0.0, Vector3.ZERO)
	var p: AudioStreamPlayer3D = Sfx._world[Sfx._next_world - 1] # the one that has just begun; others may still be playing
	var long := p.stream
	for i in 24:
		Sfx.play("step", 1.0, 0.0, Vector3.ZERO)
		await wait(0.045)
	check("a long sound isn't cut off by many short ones", p.playing and p.stream == long)


## Runs straight at an animal: first as a ghost, to see that the test can fail, then for real.
func walk_into(p: Player, c: Creature, name_: String, room: float) -> void:
	for ghost: bool in [true, false]:
		p.collision_mask = Level.BUMP if ghost else Level.BUMP | Level.BEAST
		p.hurt_left = 0.0
		p.teleport(c.spot + Vector3(0, 0.05, 2.7))
		await wait(0.1)
		var least := 9.0
		for i in 50:
			p.move = Vector2(c.spot.x - p.global_position.x, -1.0)
			await get_tree().physics_frame
			least = minf(least, Vector2(p.global_position.x - c.spot.x, p.global_position.z - c.spot.z).length())
		p.move = Vector2.ZERO
		if ghost:
			check("without a body one could walk through %s" % name_, least < 0.5, "%.2f m" % least)
		else:
			check("nobody walks through %s" % name_, least > room, "%.2f m" % least)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func until(f: Callable, limit: float) -> void:
	var t := 0.0
	while not f.call() and t < limit:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func check(what: String, ok: bool, note := "") -> void:
	print("  %-4s %s %s" % ["ok" if ok else "BAD", what, note])
	bad += 0 if ok else 1
