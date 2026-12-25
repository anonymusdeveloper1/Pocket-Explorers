extends RefCounted
## Grum: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "stand"
const MODES := ["still", "enter", "stand", "lift", "blow", "hit", "grow", "home", "asleep"]
const LONG := 260
const ROUND := 60
const STAGED := true
## Stones for the pictures: [side, column, row, height, sign]
const ONE := [[-1, 1, 1, 1, 0], [-1, 0, 0, 2, 1], [1, 0, 1, 1, 1], [1, 0, 0, 2, 0]]
const TWO := [[-1, 2, 1, 1, 0], [-1, 1, 0, 2, 0], [-1, 0, 0, 3, 1], [1, 1, 1, 1, 1], [1, 1, 0, 2, 0]]
const THREE := [[1, 2, 1, 1, 0], [1, 2, 0, 2, 1], [1, 1, 0, 3, 1], [1, 0, 0, 4, 0], [-1, 1, 1, 1, 1], [-1, 1, 0, 3, 0], [-1, 0, 0, 4, 1], [-1, 0, 1, 1, 0]]
const Z4 := [0, 0, 0, 0]
const Z5 := [0, 0, 0, 0, 0]
const Z8 := [0, 0, 0, 0, 0, 0, 0, 0]
const N4 := [-1.0, -1.0, -1.0, -1.0]
const N5 := [-1.0, -1.0, -1.0, -1.0, -1.0]
const N8 := [-1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0]
const O := Vector3(63.4, 46, -23.1)
## name: [state of the boss (numbers after "+" count from now), Orange, Coral, who holds what, seconds, who is you, where Orange's stick points]
## The picture in the challenge book (tools/photos.sh).
const PHOTO := {"scene": "stand", "eye": Vector3(63.6, 47.8, -15.3), "at": Vector3(63.8, 49.0, -31.0), "orange": Vector3(61.9, 46, -21.6), "coral": Vector3(65.6, 46, -21.9)}
const SCENES := {
	"still": [{"mode": "still"}, O, Vector3(66, 46, -22.6), {}, 0.4, "orange", 0],
	"stand": [{"mode": "stand", "hp": 3, "stones": ONE, "up": Z4, "fade": N4, "broken": Z4}, O, Vector3(59.1, 46, -23.4), {}, 0.8, "orange", 0],
	"light": [{"mode": "stand", "hp": 3, "stones": ONE, "up": [1, 0, 0, 1], "fade": N4, "broken": Z4, "lit": 0}, O, Vector3(59.1, 47, -25.3), {"orange": "keep"}, 0.8, "orange", -1],
	"pull": [{"mode": "stand", "hp": 3, "stones": ONE, "up": [1, 1, 1, 0], "fade": N4, "broken": Z4, "lit": 1, "pull": "+0"}, O, Vector3(61.5, 48, -27.7), {"orange": "keep", "coral": "keep"}, 0.45, "coral", 1],
	"jump": [{"mode": "lift", "hp": 2, "stones": TWO, "up": [1, 1, 0, 0, 1], "fade": N5, "broken": Z5, "lit": 0, "marks": [O, Vector3(66, 46, -24)]}, O, Vector3(59.1, 48, -27.7), {"orange": "keep"}, 1.25, "orange", -1],
	"fist": [{"mode": "lift", "hp": 2, "stones": TWO, "up": [0, 1, 1, 1, 0], "fade": N5, "broken": Z5, "lit": 1, "hand": "r", "at": 2, "marks": [O]}, O, Vector3(61.5, 49, -27.7), {"orange": "keep"}, 1.1, "coral", 1],
	"blow": [{"mode": "blow", "hp": 2, "stones": TWO, "up": [1, 1, 0, 0, 0], "fade": N5, "broken": Z5, "lit": 0, "hand": "r", "at": 2, "marks": [O]}, Vector3(65.4, 46, -23.1), Vector3(59.1, 48, -27.7), {"orange": "keep"}, 0.32, "orange", -1],
	"cover": [{"mode": "stand", "hp": 1, "stones": THREE, "up": [1, 0, 0, 1, 0, 1, 0, 1], "fade": N8, "broken": Z8, "lit": 0}, O, Vector3(66.5, 50, -27.7), {"orange": "keep"}, 0.8, "coral", -1],
	"last": [{"mode": "lift", "hp": 1, "stones": THREE, "up": [1, 0, 0, 1, 0, 1, 0, 1], "fade": N8, "broken": Z8, "lit": 0, "hand": "l", "at": 3, "marks": [O], "pull": "+0.4"}, O, Vector3(66.5, 50, -27.7), {"orange": "keep", "coral": "keep"}, 1.0, "coral", -1],
	"hit": [{"mode": "hit", "hp": 1, "stones": TWO, "up": Z5, "fade": N5, "broken": Z5, "hero": "coral"}, O, Vector3(61.5, 47.6, -27.7), {}, 0.4, "coral", 0],
	"home": [{"mode": "home", "hp": 0, "stones": THREE, "up": Z8, "fade": N8, "broken": Z8}, O, Vector3(65.4, 46, -22.6), {}, 2.7, "orange", 0],
	"asleep": [{"mode": "asleep", "hp": 0}, Vector3(62.0, 46, -24.4), Vector3(65.4, 46, -24.4), {}, 2.4, "orange", 0],
}


## For a picture: the stones are up already, and the stick points somewhere.
static func stage(lv: Level, s: Array) -> void:
	var b: Grum = lv.parts.boss
	for i in b.state.stones.size():
		b._high[Grum.slot(b.state.stones[i])] = float(b.state.stones[i][3]) if int(b.state.up[i]) == 1 else 0.0
	b._ped = b._ped_goal()
	b.spot.y = 46.0 + b._ped
	b._was = b.spot
	b._rock.position.y = b.spot.y - 0.03
	b._last = maxi(int(b.state.lit), -1)
	b._cool = 9.0
	for i in 3:
		await lv.get_tree().physics_frame
	lv.players.coral.teleport(s[2] + Vector3(0, 0.06, 0))
	for who: String in s[3]:
		lv.keep_tool(who, true)
	if s[6] != 0:
		lv._keep_dir("orange", s[6])


static func rules(t: Node) -> void:
	var lv: Level = t.lv
	var b: Grum = t.b
	var o: Player = t.p("orange")
	var c: Player = t.p("coral")
	var sun := Vector3(63.0, 46.05, -23.1)
	var hop := BossPlay.new(b, "coral", t.use_for("coral"))
	var light := func(d: int): # -1 left, 1 right, 0 lets go
		if d == 0:
			lv.keep_tool("orange", false)
		else:
			lv.keep_tool("orange", true)
			lv._keep_dir("orange", d)
	# the layouts
	var good := 0
	for sd in 150:
		var r := RandomNumberGenerator.new()
		r.seed = sd
		var sets: Array = Grum.draw_sets(r)
		var ok := true
		for n in 3:
			var l := Stairs.new()
			l.cfg = {"stones": sets[n], "top": n + 2}
			var slots: Array = sets[n].map(Grum.slot)
			for k: int in slots:
				ok = ok and slots.count(k) == 1
			ok = ok and l.fine(n) and l.ways(-1).size() == (2 if n == 0 else 1) and l.ways(-1).all(func(w): return w.size() == n + 2)
		good += int(ok)
	t.check("every set of stones has exactly one way up (two in round one), and one sign alone is never enough", good == 150, "%d of 150" % good)
	await t.until(func(): return b.state.mode == "stand", 8.0)
	b._cool = 99.0
	lv.set_state("boss", {"stones": ONE, "up": Z4, "fade": N4, "broken": Z4})
	c.teleport(Vector3(57.0, 46.05, -23.0))
	o.teleport(Vector3(64.0, 46.05, -25.9))
	await t.wait(0.1)
	t.check("outside of the sun the blade does nothing", b.tool_mode("orange") == "" and b.tool_word("orange") == "")
	o.teleport(sun)
	await t.wait(0.1)
	t.check("in the sun his button says LIGHT, and the stick picks the side", b.tool_word("orange") == "LIGHT" and b.tool_sides("orange"))
	lv.keep_tool("orange", true)
	await t.wait(0.3)
	t.check("without a direction nothing is lit", b.state.lit == -1 and b.state.up == Z4)
	light.call(-1)
	await t.wait(0.7)
	t.check("to the left: all stones with that sign are up, and only those", b.state.lit == 0 and b.state.up == [1, 0, 0, 1] and b.is_up(0) and b.is_up(3) and b.top_of(1).y < 46.1, str(b.state.up))
	c.teleport(b.top_of(0) + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	light.call(1)
	await t.wait(0.7)
	t.check("to the right: the others rise; of the first ones only that on which Coral stands still waits, and trembles", b.state.up == [1, 1, 1, 0] and b.state.fade[0] > 0.0 and b.state.fade[1] < 0.0, str(b.state.up))
	await t.wait(2.6)
	t.check("then it sinks too", b.state.up == [0, 1, 1, 0] and not b.is_up(0), str(b.state.up))
	lv.set_state("boss", {"fails": 0})
	c.teleport(Vector3(57.0, 46.05, -23.0))
	light.call(0)
	await t.wait(4.5)
	t.check("without light everything sinks", b.state.up == Z4 and b.top_of(1).y < 46.1)
	# standing on a stone
	c.teleport(Vector3(59.1, 46.1, -25.3))
	light.call(-1)
	await t.wait(0.8)
	t.check("a stone does not lift anybody", b.state.up[0] == 0 and b.state.up[3] == 1 and absf(c.global_position.y - 46.0) < 0.1)
	c.teleport(Vector3(59.1, 46.05, -23.7))
	await t.wait(0.8)
	t.check("as soon as she steps aside it rises", b.is_up(0))
	var climb := func(i: int, time: float):
		var e := 0.0
		while e < time:
			hop._leap(b.top_of(i))
			await lv.get_tree().physics_frame
			e += 1.0 / 60.0
		c.move = Vector2.ZERO
		c.jump_held = false
	c.teleport(Vector3(68.0, 46.05, -24.9))
	light.call(-1)
	await climb.call(3, 1.6)
	await t.wait(0.6)
	t.check("nobody jumps up two steps at once", c.global_position.y < 46.5, str(c.global_position.snappedf(0.1)))
	c.teleport(Vector3(59.1, 46.05, -23.7))
	await t.wait(0.1)
	await climb.call(0, 1.0)
	t.check("one step up is an easy jump", b.on_stone("coral") == 0 and absf(c.global_position.y - 47.03) < 0.1, str(c.global_position.snappedf(0.01)))
	t.check("the hook does nothing from there", b.tool_mode("coral") == "")
	light.call(1)
	await t.wait(0.6)
	await climb.call(1, 1.0)
	t.check("and from there on to the next one, beside his chest", b.on_stone("coral") == 1 and b.tool_word("coral") == "HOOK", "%s on %d" % [c.global_position.snappedf(0.01), b.on_stone("coral")])
	# tricks: riding up on a stone that rises, and flicking the light to and fro
	light.call(0)
	await t.until(func(): return b.state.up == Z4 and b.top_of(1).y < 46.1, 9.0)
	c.teleport(b.top_of(1) + Vector3(0, 0.05, 2.0))
	c.move = Vector2(0, -1)
	c.jump_held = true
	c.press_jump()
	await t.wait(0.12)
	light.call(1)
	var top := 0.0
	for i in 80:
		if i > 20:
			c.move = Vector2.ZERO
			top = maxf(top, c.global_position.y if c.is_on_floor() else 0.0)
		await lv.get_tree().physics_frame
	c.jump_held = false
	t.check("a rising stone lifts nobody who jumps onto it from the floor", top < 46.9 and b.on_stone("coral") != 1, "%.2f" % top)
	c.teleport(Vector3(57.0, 46.05, -23.0))
	var both_ := 0
	for i in 26:
		light.call(-1 if i % 2 else 1)
		await t.wait(0.5)
		both_ += int(b.is_up(0) and b.is_up(1))
	t.check("flicking the light to and fro never keeps the stones of both signs up", both_ == 0, "%d of 26 times" % both_)
	light.call(0)
	await t.until(func(): return b.state.up == Z4 and b.top_of(1).y < 46.1, 9.0)
	await t.until(func(): return b.state.mode == "stand", 5.0)
	lv.heal_all()
	o.hurt_left = 0.0
	o.teleport(sun) # his cracks have thrown him about meanwhile
	b._dark = []
	b._cool = 99.0
	light.call(-1)
	await t.wait(0.8)
	c.teleport(b.top_of(0) + Vector3(0, 0.05, 0))
	light.call(1)
	await t.wait(0.7)
	await climb.call(1, 0.8)
	b._cool = 99.0
	# pulling
	light.call(0)
	await t.wait(0.1)
	lv.keep_tool("coral", true)
	await t.wait(1.2)
	t.check("without light on her stone she pulls in vain", b.state.pull > 0.0 and b.state.hp == 3 and b._chain.visible, "pull %.1f hp %d on %d mode %s cool %.1f tool %s dark %s up %s" % [b.state.pull, b.state.hp, b.on_stone("coral"), b.state.mode, b._cool, c.tool_on, b._dark, b.state.up])
	await t.wait(3.2)
	t.check("and then it sinks with her, slowly and without harm", b.state.up[1] == 0 and lv.hearts.coral == 3 and c.global_position.y < 46.2 and b.state.why == "dark" and not c.tool_on, "%s %s" % [c.global_position.snappedf(0.1), b.state.why])
	# cracks
	c.teleport(Vector3(57.0, 46.05, -23.0))
	await t.until(func(): return b.state.mode == "stand", 5.0)
	b._cool = 99.0
	lv.heal_all()
	lv.set_state("boss", {"fails": 0, "stones": ONE, "up": [0, 1, 0, 0], "fade": N4, "broken": Z4})
	c.teleport(Vector3(57.0, 46.05, -23.0))
	o.teleport(sun)
	light.call(1)
	b._cool = 0.0
	await t.until(func(): return b.state.mode == "lift", 2.0)
	await t.wait(0.2)
	t.check("he crouches, and a red line runs to Orange, not to Coral in round one", b.state.hand == "" and b._lanes[0].visible and b._lanes[0].has(o.global_position) and not b._lanes[1].visible, "%s %s %s %s, he at %s, marks %s, lane at %s %s" % [b.state.hand, b._lanes[0].visible, b._lanes[0].has(o.global_position), b._lanes[1].visible, o.global_position.snappedf(0.1), b.state.marks, b._lanes[0].position, b._lanes[0].size])
	await t.until(func(): return b.state.mode == "stand", 4.0)
	t.check("whoever stays on the line loses a heart", lv.hearts.orange == 2 and lv.hearts.coral == 3 and not o.tool_on, str(lv.hearts))
	o.teleport(sun)
	o.hurt_left = 0.0
	b._cool = 0.0
	await t.until(func(): return b.state.mode == "lift", 2.0)
	o.teleport(sun + Vector3(1.5, 0, 0))
	light.call(1)
	await t.until(func(): return b.state.mode == "stand", 4.0)
	t.check("one step aside inside the sun is enough, and he may light again at once", lv.hearts.orange == 2 and o.tool_on and b.state.lit == 1, str(lv.hearts))
	# the fist
	lv.heal_all()
	c.teleport(b.top_of(1) + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	await t.until(func(): return b.state.mode == "lift", 3.0)
	await t.wait(0.2)
	t.check("beside him he soon lifts his fist, and her stone turns red", b.state.hand == "r" and b.state.at == 1 and b._spot_.visible and absf(b._spot_.position.y - b.top_of(1).y) < 0.1)
	await t.until(func(): return b.state.mode == "stand", 4.0)
	t.check("who stays there is hit, and the stone is smashed into the floor", lv.hearts.coral == 2 and b.top_of(1).y < 46.1 and b.state.why == "fist", "%s %s" % [lv.hearts, b.state.why])
	b._cool = 99.0
	o.teleport(sun + Vector3(1.5, 0, 0))
	c.teleport(Vector3(57.0, 46.05, -23.0))
	light.call(1)
	await t.wait(1.0)
	t.check("for a while even light does not lift it", b.state.lit == 1 and b.state.up[1] == 0)
	await t.wait(1.6)
	t.check("then it rises again", b.is_up(1))
	c.hurt_left = 0.0
	c.teleport(b.top_of(1) + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	b._cool = 0.0
	await t.until(func(): return b.state.mode == "lift", 3.0)
	await t.wait(0.4)
	lv.keep_tool("coral", true)
	await t.wait(0.9)
	t.check("the disc gives way before the fist falls: round one is won", b.state.hp == 2 and b.state.mode == "hit" and lv.hearts.coral == 2, "%s %s" % [b.state.mode, b.state.hp])
	await t.wait(1.6)
	t.check("the stones sink and set her down", c.global_position.y < 46.3, str(c.global_position.snappedf(0.1)))
	await t.until(func(): return b.state.mode == "stand", 8.0)
	t.check("round two: he stands one metre higher, and there are new stones", absf(b.spot.y - 47.0) < 0.05 and b.state.stones == b.sets[1] and b.state.up == Z5, "%.2f" % b.spot.y)
	# onto his rock
	b._cool = 99.0
	c.teleport(Vector3(64.0, 46.05, -27.6))
	for i in 90:
		c.move = Vector2(0, -1)
		c.jump_held = true
		if c.is_on_floor():
			c.press_jump()
		await lv.get_tree().physics_frame
	c.move = Vector2.ZERO
	t.check("nobody gets onto his rock", c.global_position.z > Grum.HOME.z + 2.0 and c.global_position.y < 46.6, str(c.global_position.snappedf(0.1)))
	o.teleport(sun)
	c.teleport(Vector3(66.0, 46.05, -24.0))
	b._cool = 0.0
	await t.until(func(): return b.state.mode == "lift", 2.0)
	await t.wait(0.1)
	t.check("from now on a second crack runs to Coral when she stands on the floor", b._lanes[1].visible and b._lanes[1].has(c.global_position))
	# the last round
	lv.set_state("boss", {"mode": "stand", "since": lv.clock, "hp": 1, "stones": THREE, "up": [0, 0, 0, 1, 0, 0, 0, 0], "fade": N8, "broken": Z8, "hand": "", "at": -1, "marks": []})
	b._cool = 99.0
	b._time = 0.0
	light.call(0)
	await t.wait(1.6)
	lv.heal_all()
	o.teleport(sun)
	light.call(-1)
	await t.wait(0.7)
	c.teleport(b.top_of(3) + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	t.check("round three: he covers the disc, so there is no HOOK", b.on_stone("coral") == 3 and b.pose() == "shield" and b.tool_word("coral") == "", "%d %s" % [b.on_stone("coral"), b.pose()])
	b._cool = 0.0
	await t.until(func(): return b.state.mode == "lift", 2.0)
	t.check("until he lifts his fist", b.tool_word("coral") == "HOOK" and b.state.hand == "l")
	light.call(0)
