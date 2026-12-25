extends RefCounted
## Ticktock: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "tick"
const MODES := ["still", "enter", "tick", "windup", "run", "bounce", "through", "stuck", "hit", "back", "home", "asleep"]
const LONG := 260
const ROUND := 60
const TOP := 1.55 ## the weights are this high; above that only an unseen wall keeps explorers off them
## name: [state of the boss (numbers after "+" count from now), Orange, Coral, who holds what, seconds, who is you]
## The picture in the challenge book (tools/photos.sh).
const PHOTO := {"scene": "windup", "eye": Vector3(65.8, 47.7, -21.0), "at": Vector3(55.8, 48.5, -30.6), "orange": Vector3(62.6, 46, -25.6), "coral": Vector3(59.9, 46, -23.9)}
const SCENES := {
	"still": [{"mode": "still"}, Vector3(66.6, 46, -22.5), Vector3(64, 46, -22.5), {}, 0.4, "orange"],
	"tick": [{"mode": "tick", "w": [0, 1, 2, 1], "lanes": [0, 2], "end": "+17"}, Vector3(59.9, 46, -22.5), Vector3(65.1, 46, -25.7), {}, 0.9, "orange"],
	"cog": [{"mode": "tick", "w": [1, 0, 3, 2], "lanes": [1], "end": "+22", "hp": 2, "_cog": [1, -1.9]}, Vector3(70, 46, -30.4), Vector3(64.4, 46, -27.5), {}, 0.25, "coral"],
	"windup": [{"mode": "windup", "w": [0, 0, 3, 1], "lanes": [0, 1], "hp": 1}, Vector3(66.6, 46, -22.5), Vector3(64, 46, -22.5), {}, 1.3, "orange"],
	"stuck": [{"mode": "stuck", "w": [1, 0, 2, 2], "lanes": [0, 2], "leg": 1, "hp": 3, "hook": "+0", "_spot": Vector3(61.3, 46, -24.65)}, Vector3(67.6, 46, -26.4), Vector3(61.4, 46, -28.0), {}, 1.0, "coral"],
	"through": [{"mode": "through", "w": [1, 0, 2, 2], "lanes": [1], "hp": 2, "_spot": Vector3(69.0, 46, -27.55)}, Vector3(66.6, 46, -22.5), Vector3(64, 46, -22.5), {}, 1.4, "orange"],
	"hit": [{"mode": "hit", "w": [1, 0, 2, 2], "lanes": [0, 2], "leg": 1, "hp": 1, "_spot": Vector3(61.3, 46, -24.65)}, Vector3(67.6, 46, -26.4), Vector3(61.4, 46, -28.0), {}, 0.4, "coral"],
	"asleep": [{"mode": "asleep", "hp": 0}, Vector3(62.0, 46, -26.4), Vector3(63.4, 46, -25.4), {}, 2.4, "orange"],
}


static func rules(t: Node) -> void:
	var lv: Level = t.lv
	var b: Ticktock = t.b
	var o: Player = t.p("orange")
	var c: Player = t.p("coral")
	# the starts: with both it can be done in as many slides as planned, one alone never manages
	var n := 0
	var ok := 0
	for kind: String in Lanes.START:
		for code: String in Lanes.START[kind]:
			var l := Lanes.new()
			var lanes := []
			for q in kind.get_slice(" ", 0).split("+"):
				lanes.append(int(q))
			l.cfg = {"lanes": lanes, "start": [int(code[0]), int(code[1]), int(code[2]), int(code[3])]}
			var want := 3 if kind in ["0+1", "2+1"] else 2
			n += 1
			ok += int(l.solve(l.start()).size() == want and l.solve(l.start(), 60000, [0, 1, 2]) == [-1] and l.solve(l.start(), 60000, [3, 4, 5, 6]) == [-1])
	t.check("every stored start needs both explorers and the planned number of slides", ok == n, "%d of %d" % [ok, n])
	var dead := []
	for lanes: Array in [[1], [0, 2], [0, 1], [2, 1]]: # and no wrong slide ends it: every place of the two weights can still be won
		for k in 144:
			var s := [k % 4, k / 4 % 3, k / 12 % 4, k / 48]
			var l := Lanes.new()
			l.cfg = {"lanes": lanes, "start": s}
			if (s[0] != s[2] or s[1] != s[3]) and l.solve(s) == [-1]:
				dead.append([lanes, s])
	t.check("no wrong slide leads into a dead end", dead.is_empty(), str(dead.slice(0, 4)))
	await t.until(func(): return b.state.mode == "tick", 8.0)
	t.check("round one: the two outer lanes, both weights in the middle", b.state.lanes.has(0) and b.state.lanes.has(2) and b.state.w[1] == 1 and b.state.w[3] == 1, str(b.state))
	lv.set_state("boss", {"w": [1, 1, 3, 1], "end": lv.clock + 60.0})
	b._next_cog = 99.0
	await t.wait(0.7)
	# Orange pulls towards himself
	o.teleport(Vector3(62.5, 46.05, -22.5))
	c.teleport(Vector3(70.4, 46.05, -22.6))
	await t.wait(0.1)
	t.check("in line south of his weight Orange may hook it", b.tool_word("orange") == "HOOK" and b._slide_from("orange", o.global_position) == 1)
	t.check("from there Coral can't do anything", b.tool_word("coral") == "")
	t.check("the arrow shows where it goes", b._arrow[0].visible and not b._arrow[1].visible)
	lv.tap_tool("orange")
	await t.wait(0.1)
	t.check("it slides to him, to the last lane", b.state.w == [1, 2, 3, 1], str(b.state.w))
	await t.wait(0.7)
	t.check("the weight stands there and is solid", b._box[0].position.distance_to(Ticktock.cell(1, 2)) < 0.05 and not b._shape[0].disabled)
	o.teleport(Vector3(64.0, 46.05, -29.0))
	await t.wait(0.1)
	t.check("inside the field Orange can't pull", b.tool_word("orange") == "")
	o.teleport(Vector3(55.4, 46.05, -24.65))
	await t.wait(0.1)
	t.check("nor from the west, where the beetle waits", b.tool_word("orange") == "")
	# Coral knocks away
	o.teleport(Vector3(64.0, 46.05, -22.5))
	c.teleport(Vector3(65.95, 46.05, -27.55))
	await t.wait(0.1)
	t.check("behind her weight Coral may hammer", b.tool_word("coral") == "HAMMER" and b._slide_from("coral", c.global_position) == 5)
	lv.tap_tool("coral")
	await t.wait(0.1)
	t.check("it is at the edge already: nothing moves", b.state.w == [1, 2, 3, 1])
	c.teleport(Vector3(67.7, 46.05, -29.3))
	await t.wait(0.1)
	o.teleport(Vector3(67.7, 46.05, -24.9))
	await t.wait(0.1)
	lv.tap_tool("coral")
	await t.wait(0.1)
	t.check("a friend stands in the way: refused", b.state.w == [1, 2, 3, 1])
	o.teleport(Vector3(64.0, 46.05, -22.5))
	await t.wait(0.1)
	lv.tap_tool("coral")
	await t.wait(0.1)
	t.check("her weight slides away from her", b.state.w == [1, 2, 3, 2], str(b.state.w))
	# between the beetle and the first column
	b._next_cog = 99.0
	for r in 3:
		lv.set_state("boss", {"lanes": [0, 2], "w": [3, 1, 0, r], "end": lv.clock + 60.0})
		await t.wait(0.6)
		c.teleport(b.stand_for(5) + Vector3(0, 0.05, 0))
		var worst := 0.0
		for i in 280: # a whole round of its walk from lane to lane
			await lv.get_tree().physics_frame
			worst = maxf(worst, Vector2(c.global_position.x - b.stand_for(5).x, c.global_position.z - b.stand_for(5).z).length())
		t.check("Coral fits in between the beetle and a weight in the first column, lane %d" % (r + 1), worst < 0.5 and b.tool_word("coral") == "HAMMER", "moved %.2f, %s, horn at %s" % [worst, b.tool_word("coral"), b.rig.at_bone("Horn", Vector3(0, 0, 0.4)).snappedf(0.1)])
	lv.tap_tool("coral")
	await t.wait(0.1)
	t.check("and knocks it out of there", b.state.w == [3, 1, 3, 2], str(b.state.w))
	# the loose cogs come by themselves
	lv.set_state("boss", {"w": [0, 0, 3, 0], "end": lv.clock + 60.0, "cog": []})
	b._time = 0.0
	b._next_cog = 3.0
	c.teleport(Vector3(63.8, 46.05, -22.45))
	await t.until(func(): return not b.state.cog.is_empty(), 12.0)
	t.check("a cog comes loose in the lane where the beetle stands", not b.state.cog.is_empty() and absf(b.spot.z - Ticktock.ROWS[b.state.cog[0]]) < 0.1, "%s, beetle at %.2f" % [b.state.cog, b.spot.z])
	# an empty lane
	lv.set_state("boss", {"end": lv.clock + 0.1, "w": [1, 1, 3, 1]})
	await t.until(func(): return b.state.mode == "windup", 3.0)
	t.check("time is up: it winds up, the first lane is red", b.state.mode == "windup" and b._red.visible)
	c.teleport(Vector3(65.0, 46.05, Ticktock.ROWS[b.state.lanes[0]]))
	o.teleport(Vector3(64.0, 46.05, -22.45 if b.state.lanes[0] == 0 else -33.0))
	await t.until(func(): return b.state.mode in ["through", "bounce", "stuck"], 6.0)
	t.check("no weight in its way: it runs right through", b.state.mode == "through" and b.state.fails == 1)
	t.check("who stands in the red lane loses a heart, the other one does not", lv.hearts.coral == 2 and lv.hearts.orange == 3, str(lv.hearts))
	await t.until(func(): return b.state.mode == "tick", 14.0)
	t.check("it walks back, and the same start comes again", b.state.w == b.starts[0][0] and b.spot.distance_to(Ticktock.HOME) < 0.3)
	# cogs
	c.hurt_left = 0.0
	b._hit_by = {}
	lv.set_state("boss", {"w": [0, 0, 3, 0], "end": lv.clock + 60.0, "cog": [1, lv.clock]})
	b._next_cog = 99.0
	c.teleport(Vector3(64.0, 46.05, -27.55))
	o.teleport(Vector3(66.0, 46.05, -22.45))
	await t.wait(0.5)
	t.check("its strip is red before a cog rolls", b._strip.visible and is_nan(b.cog_x()))
	var h: int = lv.hearts.coral
	await t.wait(2.2)
	t.check("a cog takes a heart from who stands there", lv.hearts.coral == h - 1, str(lv.hearts))
	c.hurt_left = 0.0
	h = lv.hearts.coral
	lv.set_state("boss", {"cog": [1, lv.clock - 1.0], "w": [0, 0, 1, 1]})
	c.teleport(Vector3(65.0, 46.05, -27.55))
	await t.wait(1.6)
	t.check("a weight stops the cog: behind it you are safe", lv.hearts.coral == h)
	# both lanes blocked
	lv.heal_all()
	lv.set_state("boss", {"w": [1, 0, 2, 2], "lanes": [0, 2], "end": lv.clock + 40.0, "cog": []})
	await t.wait(0.2)
	t.check("both lanes blocked: it doesn't wait any longer", float(b.state.end) - lv.clock < 2.1)
	o.teleport(Vector3(68.5, 46.05, -27.6))
	c.teleport(Vector3(68.5, 46.05, -26.6))
	await t.until(func(): return b.state.mode == "bounce", 6.0)
	t.check("it bounces off the first weight", b.state.mode == "bounce")
	await t.until(func(): return b.state.mode in ["stuck", "through"], 6.0)
	t.check("and sticks in the second one", b.state.mode == "stuck" and absf(b.spot.x - (65.1 - 0.85 - Ticktock.HORN)) < 0.05, "%s at %.1f" % [b.state.mode, b.spot.x])
	var g := b.rig.gold_at()
	c.teleport(Vector3(g.x, 46.05, g.z - 3.0))
	await t.wait(0.1)
	lv.tap_tool("coral")
	await t.wait(0.1)
	t.check("a spinning key throws the hammer back", b.state.hp == 3 and b.state.clang == 1)
	o.teleport(b._hook_from(6.0) + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	t.check("Orange can hook the key from a few steps away", b.tool_word("orange") == "HOOK")
	lv.tap_tool("orange")
	await t.wait(0.1)
	var d := b._to_key(o.global_position)
	await t.wait(1.0)
	t.check("it winds in his chain and pulls him closer", b.state.hook > 0.0 and b._to_key(o.global_position) < d - 1.2, "%.1f, then %.1f" % [d, b._to_key(o.global_position)])
	await t.until(func(): return b.state.hook < 0.0, 4.0)
	t.check("too close: the hook slips off", b.state.hook < 0.0 and b.state.mode == "stuck")
	o.teleport(b._hook_from(6.5) + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	lv.tap_tool("orange")
	await t.wait(0.1)
	lv.tap_tool("orange")
	c.teleport(Vector3(g.x, 46.05, g.z - 3.0))
	await t.wait(0.2)
	lv.tap_tool("coral")
	await t.wait(0.1)
	t.check("held by Orange, hit by Coral: round one is won", b.state.hp == 2 and b.state.mode == "hit")
	await t.until(func(): return b.state.mode == "tick", 14.0)
	t.check("round two: only the middle lane, two blows", b.state.lanes == [1] and b.blows() == 2)
	lv.set_state("boss", {"hp": 1})
	t.check("round three: three blows", b.blows() == 3)
	var third: Array = b.starts[2]
	t.check("and an outer lane together with the middle one", third[1].has(1) and third[1].size() == 2)
