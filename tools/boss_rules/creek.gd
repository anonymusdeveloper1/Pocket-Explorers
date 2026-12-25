extends RefCounted
## Mossback: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "wait"
const MODES := ["still", "enter", "wait", "aim", "jet", "warn", "run", "toss", "tip", "down", "hit", "drink", "home", "asleep"]
const LONG := 260
const ROUND := 70
const STAGED := true
const CHECK := true
const NEAR := 15.0 ## the fight is that far from his bed at most
const FLOOR := 1.0 ## the meadow; his bed is in the creek
const UNDER := ["still", "enter", "home", "asleep"] ## then he is in the water
const TOP := -9.0 ## he may walk through the unseen wall that keeps explorers out of the creek
## name: [state of the boss (numbers after "+" count from now), Orange, Coral, who holds what, seconds, who is you, how much is on the scale]
## The picture in the challenge book (tools/photos.sh).
const PHOTO := {"scene": "wait", "eye": Vector3(85.2, 2.3, 1.8), "at": Vector3(95.3, 3.5, -2.4), "orange": Vector3(89.0, 1, -1.4), "coral": Vector3(89.6, 1, 1.5), "fov": 42.0}
const SCENES := {
	"still": [{"mode": "still"}, Vector3(86, 1, 1.4), Vector3(88, 1, 2.2), {}, 0.6, "orange", 0],
	"wait": [{"mode": "wait", "hp": 3, "need": 5}, Vector3(92.4, 1, 4.0), Vector3(89.4, 1, 3.4), {}, 1.4, "orange", 3],
	"aim": [{"mode": "aim", "hp": 3, "need": 5, "to": Vector3(88.5, 1, 3.4)}, Vector3(88.5, 1, 3.4), Vector3(92.4, 1, 4.0), {}, 1.2, "orange", 3],
	"jet": [{"mode": "jet", "hp": 3, "need": 5, "to": Vector3(88.5, 1, 3.4)}, Vector3(86.2, 1, 3.4), Vector3(92.4, 1, 4.0), {}, 0.22, "orange", 3],
	"warn": [{"mode": "warn", "hp": 2, "need": 8, "who": "orange"}, Vector3(87.4, 1, -1.6), Vector3(91.2, 1, 4.1), {"brake": "coral"}, 1.0, "orange", 8],
	"run": [{"mode": "run", "hp": 2, "need": 8, "who": "orange"}, Vector3(87.4, 1, 1.2), Vector3(91.2, 1, 4.1), {"brake": "coral"}, 0.75, "orange", 8],
	"tip": [{"mode": "tip", "hp": 2, "need": 8, "_spot": Vector3(87.2, 1, -2.4)}, Vector3(85.0, 1, 4.6), Vector3(91.2, 1, 4.1), {"brake": "coral"}, 1.05, "orange", 8],
	"down": [{"mode": "down", "hp": 2, "need": 8, "pulls": ["orange"], "pulled": "+0", "_spot": Vector3(87.2, 1, 0.75)}, Vector3(86.4, 1, 4.4), Vector3(88.6, 1, 4.3), {}, 1.0, "coral", 8],
	"toss": [{"mode": "toss", "hp": 2, "why": "heavy", "need": 8, "_spot": Vector3(87.2, 1, -2.4)}, Vector3(86.4, 1, 3.4), Vector3(91.2, 1, 4.1), {}, 0.72, "orange", 9],
	"drink": [{"mode": "drink", "hp": 2, "need": 5}, Vector3(86.4, 1, 3.4), Vector3(91.2, 1, 4.3), {}, 1.7, "orange", 5],
	"last": [{"mode": "wait", "hp": 1, "need": 10, "next": "+4"}, Vector3(91.2, 1, 4.1), Vector3(88.0, 1, 2.0), {"brake": "orange"}, 1.0, "coral", 11],
	"asleep": [{"mode": "asleep", "hp": 0, "_spot": Vector3(100.5, 0.3, -1.7)}, Vector3(96.0, 1, 2.8), Vector3(95.0, 1, 3.6), {}, 2.6, "orange", 11],
}


## For a picture: so much lies on the scale already.
static func stage(lv: Level, s: Array) -> void:
	load_up(lv, s[6])
	await lv.get_tree().physics_frame


static func load_up(lv: Level, sum: int) -> void:
	for n in 32:
		var ids := range(5).filter(func(i): return n & (1 << i))
		if ids.reduce(func(a, i): return a + int((lv.parts["mw%d" % i] as Weight).shape.substr(1)), 0) == sum:
			for i in 5:
				lv.set_state("mw%d" % i, {"at": "scale", "on": "boss_scale", "by": ""} if i in ids else {"at": "pad", "by": ""})
			return


static func rules(t: Node) -> void:
	var lv: Level = t.lv
	var b: Mossback = t.b
	var o: Player = t.p("orange")
	var c: Player = t.p("coral")
	var plate := Mossback.PLATE + Vector3(0.4, 0.05, 0.6)
	var aside := Vector3(87.0, 1.05, 3.8)
	var at_brake := Mossback.BRAKE + Vector3(0, 0.05, 1.05)
	# every number of the three rounds can be weighed out with the five weights
	var ways := {}
	for n in 32:
		var s: int = range(5).filter(func(i): return n & (1 << i)).reduce(func(a, i): return a + i + 1, 0)
		ways[s] = ways.get(s, 0) + 1
	t.check("all his numbers can be loaded, each in more than one way", [4, 5, 6, 8, 10, 11, 12].all(func(q): return ways.get(q, 0) >= 2), str(ways))
	await t.until(func(): return b.state.mode == "wait", 8.0)
	b._cool = 99.0
	t.check("he stands at the creek and shows his weight", b.spot.distance_to(Mossback.STAND) < 0.1 and int(b._number.text) == b.state.need and b.state.need in [4, 5, 6] and lv.parts.boss_scale.target == b.state.need)
	o.teleport(aside)
	c.teleport(Vector3(90.0, 1.05, 1.0))
	await t.wait(0.4)
	t.check("nobody on the plate: he waits", b.state.mode == "wait")
	# carrying a weight onto the scale
	o.teleport((lv.parts.mw0 as Node3D).global_position + Vector3(0, 0.05, -0.9))
	await t.wait(0.05)
	lv._use("orange", "mw0", true, o.global_position)
	await t.wait(0.05)
	o.teleport(Mossback.PAN + Vector3(0, 0.05, 1.3))
	await t.wait(0.05)
	lv._use("orange", "mw0", true, o.global_position)
	await t.wait(0.1)
	t.check("a weight can be carried onto the scale", lv.parts.boss_scale.load_ids() == ["mw0"] and o.carrying == "", str(lv.parts.mw0.state))
	# too light, brake held
	var run := func(load_: int, brake_by: String, stay: bool): # one charge: how much is loaded, who holds the brake, does the other stay on the plate
		await t.until(func(): return b.state.mode == "wait", 12.0)
		load_up(lv, load_)
		lv.heal_all()
		for q: Player in [o, c]:
			q.hurt_left = 0.0
			if q.holding != "":
				lv.set_state(q.holding, {"by": ""})
		await t.wait(0.1)
		var bait: Player = o if brake_by != "orange" else c
		if brake_by != "":
			await t.hold(brake_by, "brake")
		(c if bait == o else o).global_position = at_brake if brake_by != "" else Vector3(90.0, 1.05, 4.2)
		b._cool = 99.0
		b.state.next = lv.clock + 60.0
		await t.wait(0.6)
		bait.teleport(plate)
		await t.until(func(): return b.state.mode == "warn", 2.0)
		if not stay:
			await t.wait(0.3)
			bait.teleport(aside)
		await t.until(func(): return b.state.mode in ["toss", "tip"], 5.0)
	var need: int = b.state.need
	b._cool = 99.0
	load_up(lv, need - 1)
	o.teleport(plate)
	await t.until(func(): return b.state.mode == "warn", 2.0)
	t.check("whoever steps onto the plate makes him charge: his lane is red", b.state.mode == "warn" and b.state.who == "orange" and b._lane.visible and b._lane.has(o.global_position))
	o.teleport(aside)
	t.check("one step aside and you are out of it", not b._lane.has(o.global_position))
	await t.until(func(): return b.state.mode == "toss", 5.0)
	t.check("nobody held the brake: the plate throws him back", b.state.why == "brake" and b.state.hp == 3 and lv.hearts.orange == 3, str(b.state.why))
	await run.call(need - 1, "coral", false)
	t.check("one too light: he is thrown back, and it says so", b.state.mode == "toss" and b.state.why == "light" and b.task("orange").begins_with("Too light"), "%s, %s" % [b.state.why, b.task("orange")])
	await run.call(need + 1, "coral", false)
	t.check("one too heavy: the same", b.state.mode == "toss" and b.state.why == "heavy")
	await run.call(need, "coral", true)
	t.check("whoever stays on the plate is hit, and he does not tip over", b.state.mode == "toss" and b.state.why == "hit" and lv.hearts.orange == 2 and lv.hearts.coral == 3, "%s %s" % [b.state.why, lv.hearts])
	await t.wait(1.6)
	t.check("he lands where he came from", b.spot.distance_to(Mossback.STAND) < 0.1)
	await run.call(need, "coral", false)
	t.check("the right load and the brake held: he tips over", b.state.mode == "tip" and lv.hearts == {"orange": 3, "coral": 3}, "%s %s" % [b.state.mode, b.state.why])
	await t.until(func(): return b.state.mode == "down", 3.0)
	await t.wait(0.3)
	var g := b.rig.gold_at()
	t.check("the golden weight hangs within reach", g.y < 3.4 and g.z > 2.2 and lv.parts.boss_gold.prompt("orange") == "PULL", "at %s" % g.snappedf(0.1))
	o.teleport(Vector3(86.7, 1.05, 4.6))
	await t.wait(0.05)
	t.check("the button says PULL, also right beside a weight", lv.usable("orange") == lv.parts.boss_gold and lv.use_label("orange") == "PULL", lv.use_label("orange"))
	o.teleport(b.grip_at() + Vector3(-0.7, 0.05, 1.0))
	await t.wait(0.05)
	lv._use("orange", "boss_gold", true, o.global_position)
	await t.wait(0.1)
	t.check("one alone can only pull once", b.state.pulls == ["orange"] and lv.parts.boss_gold.prompt("orange") == "" and b.state.hp == 3)
	c.teleport(b.grip_at() + Vector3(0.7, 0.05, 1.0))
	await t.wait(0.05)
	lv._use("coral", "boss_gold", true, c.global_position)
	await t.wait(0.1)
	t.check("both have pulled: round one is won", b.state.hp == 2 and b.state.mode == "hit")
	await t.until(func(): return b.state.mode == "wait", 12.0)
	t.check("he drinks: now he weighs 8, and the brake is Coral's", b.state.need == 8 and lv.parts.boss_scale.target == 8 and lv.parts.brake.prompt("orange") == "" and lv.parts.brake.state.only == "coral", str(b.state.need))
	# the second pull comes too late
	await run.call(8, "coral", false)
	await t.until(func(): return b.state.mode == "down", 3.0)
	o.teleport(b.grip_at() + Vector3(-0.7, 0.05, 1.0))
	await t.wait(0.05)
	lv._use("orange", "boss_gold", true, o.global_position)
	await t.wait(3.4)
	t.check("too long between the pulls: the weight slips back", b.state.pulls.is_empty() and lv.parts.boss_gold.prompt("orange") == "PULL" and b.state.hp == 2)
	await t.until(func(): return b.state.mode == "toss", 9.0)
	t.check("nobody pulls: he gets up again", b.state.why == "up" and b.state.hp == 2)
	# the jet of water
	await t.until(func(): return b.state.mode == "wait", 12.0)
	for q: Player in [o, c]:
		q.hurt_left = 0.0
	lv.heal_all()
	c.teleport(Vector3(90.0, 1.05, 4.2))
	o.teleport(aside)
	b._next_at = "orange"
	b._cool = 0.0
	await t.until(func(): return b.state.mode == "aim", 2.0)
	await t.wait(0.2)
	t.check("now and then he aims a jet of water at somebody", b._wet.visible and b._wet.has(o.global_position) and not b._wet.has(c.global_position))
	await t.until(func(): return b.state.mode == "wait", 4.0)
	t.check("whoever stands in it gets wet", lv.hearts.orange == 2 and lv.hearts.coral == 3, str(lv.hearts))
	# the last round: he drinks on and on
	lv.set_state("boss", {"hp": 1, "hits": 2, "need": 10})
	lv.set_state("brake", {"only": "orange", "by": ""})
	b._cool = 99.0
	lv.set_state("boss", {"next": lv.clock + 0.3})
	var seen := []
	for i in 3:
		await t.until(func(): return b.state.mode == "drink", 3.0)
		await t.until(func(): return b.state.mode == "wait", 6.0)
		seen.append(int(b.state.need))
		b._cool = 99.0
		lv.set_state("boss", {"next": lv.clock + 0.3})
	t.check("in the last round he drinks on: 11, 12 and back to 10", seen == [11, 12, 10], str(seen))
	# round one again: nobody pulls in time
	lv.set_state("boss", {"hp": 3, "hits": 0, "need": 5, "fails": 0, "next": lv.clock + 60.0})
	lv.set_state("brake", {"only": "", "by": ""})
	await run.call(5, "coral", false)
	await t.until(func(): return b.state.mode == "down", 3.0)
	o.teleport(Vector3(84.0, 1.05, 4.2))
	c.teleport(Vector3(90.0, 1.05, 4.2))
	var jump := 0.0
	var was := b.spot
	while b.state.mode in ["down", "toss"]:
		await t.get_tree().physics_frame
		jump = maxf(jump, b.spot.distance_to(was))
		was = b.spot
	t.check("a missed pull in round one: he gets up without a jump and still weighs the same", jump < 0.5 and b.state.mode == "wait" and b.state.need == 5 and b.state.fails == 1, "%.2f m, %s, weighs %d" % [jump, b.state.mode, b.state.need])
	# one explorer does both
	lv.set_state("brake", {"by": ""})
	load_up(lv, 5)
	b._cool = 99.0
	await t.wait(0.6)
	o.teleport(plate)
	await t.until(func(): return b.state.mode == "warn", 2.0)
	await t.hold("orange", "brake")
	t.check("the one he comes for reads that the friend has to brake", b.task("orange") == "Coral has to hold it, not you" and b.task("coral") == "He charges at Orange!", "%s / %s" % [b.task("orange"), b.task("coral")])
	await t.until(func(): return b.state.mode in ["toss", "tip"], 5.0)
	t.check("one explorer alone can't lure and brake, and it says why", b.state.mode == "toss" and b.state.why == "alone", str(b.state.why))
	# beside the red strip and behind its end
	await t.until(func(): return b.state.mode == "wait", 12.0)
	lv.set_state("brake", {"by": ""})
	lv.heal_all()
	b._cool = 99.0
	await t.wait(0.6)
	for q: Player in [o, c]:
		q.hurt_left = 0.0
	o.teleport(plate)
	await t.until(func(): return b.state.mode == "warn", 2.0)
	t.check("the friend reads what to do", b.task("coral") == "Quick, hold the brake!", b.task("coral"))
	o.teleport(aside)
	var beside := Vector3(89.4, 1.05, Mossback.PLATE.z + Mossback.LANE + 0.1)
	c.teleport(beside)
	t.check("the red strip goes as far as his head", b._lane.has(Vector3(83.7, 1.0, Mossback.PLATE.z)) and not b._lane.has(beside))
	await t.until(func(): return b.state.mode == "toss", 5.0)
	t.check("whoever stands right beside the strip is neither hurt nor carried along", lv.hearts.coral == 3 and absf(c.global_position.x - beside.x) < 0.7, "%s, %s" % [lv.hearts, c.global_position.snappedf(0.01)])
	# at the outer edge of the plate
	await t.until(func(): return b.state.mode == "wait", 12.0)
	b._cool = 99.0
	await t.wait(0.6)
	o.teleport(Vector3(87.2, 1.05, Mossback.PLATE.z + Mossback.HALF - 0.2))
	await t.until(func(): return b.state.mode == "warn", 2.0)
	await t.until(func(): return b.state.mode == "toss", 5.0)
	t.check("the edge of the plate is no safe place", b.state.why == "hit" and lv.hearts.orange == 2, str(lv.hearts))
	t.check("the meadow goes on up to the rock", is_equal_approx(lv.walk_height(90.0, -6.5), 1.0) and is_equal_approx(lv.walk_height(83.0, -6.5), 1.0))
	lv.set_state("boss", {"next": lv.clock + 60.0})


## In every step of a fight: does he weigh what he should weigh in this round?
static func wrong(b: Mossback) -> String:
	if not b.state.mode in ["wait", "warn", "run", "tip", "down"]:
		return ""
	var n: int = b.state.need
	return "" if n in [[4, 5, 6], [8], [10, 11, 12]][b.round_()] else "in round %d he weighs %d" % [b.round_() + 1, n]
