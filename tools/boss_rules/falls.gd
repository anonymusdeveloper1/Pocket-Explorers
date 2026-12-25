extends RefCounted
## Tundro: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "wait"
const MODES := ["still", "enter", "wait", "warn", "run", "bonk", "skid", "down", "hit", "up", "trot", "suck", "blow", "home", "asleep"]
const LONG := 200
const ROUND := 45
const E := Vector3(71.2, 46, -28.1) ## the mark of the row at the back
const F := Vector3(71.2, 46, -23.9) ## and of the row in front
## name: [state of the boss (numbers after "+" count from now), Orange, Coral, who holds what, seconds, who is you]
## The picture in the challenge book (tools/photos.sh).
const PHOTO := {"scene": "enter", "eye": Vector3(70.2, 47.8, -23.6), "at": Vector3(56.8, 49.3, -26.2), "orange": Vector3(64.9, 46, -26.3), "coral": Vector3(64.4, 46, -23.0)}
const SCENES := {
	"still": [{"mode": "still"}, Vector3(70, 46, -25), Vector3(70, 46, -27), {}, 0.4, "orange"],
	"enter": [{"mode": "enter"}, Vector3(70, 46, -25), Vector3(70, 46, -27), {}, 1.35, "orange"],
	"wait": [{"mode": "wait", "ice": [4], "hp": 3}, Vector3(70.0, 46, -25.6), Vector3(67, 46, -26.2), {}, 1.2, "coral"],
	"warn": [{"mode": "warn", "row": 1, "ice": [3, 4], "hp": 2}, F, Vector3(69.6, 46, -27.0), {"orange": "keep"}, 1.2, "orange"],
	"slip": [{"mode": "run", "row": 1, "ice": [5, 4], "slips": 0, "hp": 2, "_spot": Vector3(58.4, 46, -23.9)}, F, Vector3(69.6, 46, -27.0), {"orange": "keep"}, 1.15, "orange"],
	"down": [{"mode": "down", "row": 1, "hp": 2, "glue": "+0", "_spot": Vector3(66.8, 46, -23.9)}, F, Vector3(66, 46, -28.2), {}, 1.2, "orange"],
	"scrabble": [{"mode": "down", "row": 1, "hp": 2, "glue": -1.0, "_spot": Vector3(66.8, 46, -23.9)}, F, Vector3(64.4, 46, -28.4), {}, 1.5, "coral"],
	"suck": [{"mode": "suck", "hp": 2}, Vector3(66.5, 46, -25.0), Vector3(67.9, 46, -24.9), {"orange": "keep"}, 1.3, "coral"],
	"blow": [{"mode": "blow", "hp": 2}, Vector3(66.5, 46, -25.0), Vector3(67.9, 46, -24.9), {"orange": "keep"}, 0.45, "coral"],
	"asleep": [{"mode": "asleep", "hp": 0}, Vector3(64.0, 46, -24.4), Vector3(66, 46, -26), {}, 1.6, "orange"],
}


static func rules(t: Node) -> void:
	var lv: Level = t.lv
	var b: Tundro = t.b
	var o: Player = t.p("orange")
	var c: Player = t.p("coral")
	await _storm(t, lv, b, o, c)
	var shoot := func(i: int): lv.struck("boss@%d" % i, "coral", "staff")
	await t.until(func(): return b.state.mode == "wait", 8.0)
	t.check("round one: he has to slip once", b.need() == 1)
	t.check("Coral aims, Orange holds the shield", b.tool_mode("coral") == "aim" and b.tool_mode("orange") == "hold")
	t.check("six puddles to aim at, for Coral only", b.aim_spots("coral").size() == 6 and b.aim_spots("orange").is_empty())
	shoot.call(0)
	shoot.call(4)
	await t.wait(0.05)
	t.check("two puddles are ice", b.state.ice == [0, 4], str(b.state.ice))
	shoot.call(1)
	await t.wait(0.05)
	t.check("a third one melts the oldest", b.state.ice == [4, 1], str(b.state.ice))
	lv.struck("boss@2", "orange", "shield")
	await t.wait(0.05)
	t.check("the shield makes no ice", b.state.ice == [4, 1])
	# called from the wrong place
	o.teleport(Vector3(68, 46.05, -26))
	c.teleport(Vector3(69.6, 46.05, -26))
	lv.keep_tool("orange", true)
	await t.wait(1.0)
	t.check("the shield away from a mark calls nobody", b.state.mode == "wait" and o.tool_on)
	lv.keep_tool("orange", false)
	# not enough ice
	lv.set_state("boss", {"ice": []})
	o.teleport(E + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	lv.keep_tool("orange", true)
	await t.until(func(): return b.state.mode == "warn", 1.0)
	t.check("the shield on a mark calls him into this row", b.state.mode == "warn" and b.state.row == 0)
	t.check("the lane is red", b._lane.visible and b._lane.has(Vector3(64, 46, -28.1)) and not b._lane.has(Vector3(64, 46, -25.9)))
	await t.until(func(): return b.state.mode in ["bonk", "skid", "down"], 6.0)
	t.check("no ice: the shield stops him, nobody is hurt", b.state.mode == "bonk" and lv.hearts.orange == 3 and b.state.fails == 1, "%s %s" % [b.state.mode, lv.hearts])
	await t.until(func(): return b.state.mode == "wait", 12.0)
	t.check("he trots back to his place", b.spot.distance_to(Tundro.HOME) < 1.0, str(b.spot.snappedf(0.1)))
	# in his way without a shield
	lv.keep_tool("orange", false)
	o.teleport(E + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	lv.keep_tool("orange", true)
	await t.until(func(): return b.state.mode == "run", 4.0)
	lv.keep_tool("orange", false)
	o.teleport(Vector3(66, 46.05, -28.1))
	await t.until(func(): return b.state.mode in ["bonk", "skid", "down"], 6.0)
	t.check("whoever stands in his lane without a shield loses a heart", lv.hearts.orange == 2 and b.state.mode == "skid", "%s %s" % [b.state.mode, lv.hearts])
	# ice in his way
	await t.until(func(): return b.state.mode == "wait", 14.0)
	o.hurt_left = 0.0
	lv.set_state("boss", {"ice": [1]})
	o.teleport(E + Vector3(0, 0.05, 0))
	c.teleport(Vector3(69.6, 46.05, -24.5))
	await t.wait(0.1)
	lv.keep_tool("orange", true)
	await t.until(func(): return b.state.slide, 6.0)
	t.check("on ice he slips, and the ice breaks", b.state.slips == 1 and b.state.ice == [])
	await t.until(func(): return b.state.mode in ["bonk", "skid", "down"], 6.0)
	t.check("he slides up to the shield and lies there", b.state.mode == "down" and b.helpless())
	await t.wait(0.4)
	t.check("the bell is in reach of Orange, not of Coral", b.tool_word("orange") == "BASH" and b.tool_mode("orange") == "tap" and b.tool_mode("coral") == "aim", "bell at %s" % b.rig.gold_at().snappedf(0.1))
	t.check("the bell hangs low enough for a hop", b.rig.gold_at().y < 46 + 3.6)
	lv.tap_tool("coral")
	await t.wait(0.1)
	t.check("Coral can't ring it", b.state.hp == 3)
	lv.keep_tool("orange", false)
	lv.tap_tool("orange")
	await t.wait(0.1)
	t.check("Orange rings it: round one is won", b.state.hp == 2 and b.state.mode == "hit")
	# the snow storm
	await t.until(func(): return b.state.mode == "suck", 14.0)
	t.check("round two: he has to slip twice", b.need() == 2)
	o.teleport(Vector3(66, 46.05, -26.0))
	c.teleport(Vector3(67.4, 46.05, -26.0))
	await t.wait(0.1)
	t.check("without the shield nobody is safe", not b.covered("orange") and not b.covered("coral") and b._storm.has(c.global_position))
	lv.keep_tool("orange", true)
	await t.wait(0.1)
	t.check("behind the raised shield both are safe", b.covered("orange") and b.covered("coral"))
	c.teleport(Vector3(65.5, 46.05, -23.6))
	await t.wait(0.1)
	t.check("beside it nobody is", not b.covered("coral") and b._storm.has(c.global_position))
	var h: int = lv.hearts.coral
	await t.until(func(): return b.state.mode == "wait", 6.0)
	t.check("the storm takes a heart from Coral, none from Orange", lv.hearts.coral == h - 1 and lv.hearts.orange == 2, str(lv.hearts))
	# down, but not yet still
	lv.keep_tool("orange", false)
	lv.set_state("boss", {"ice": [3, 5]})
	o.teleport(F + Vector3(0, 0.05, 0))
	c.teleport(Vector3(69.6, 46.05, -28.0))
	await t.wait(0.1)
	lv.keep_tool("orange", true)
	await t.until(func(): return b.state.mode == "down", 9.0)
	t.check("two patches with water between them count too", b.state.mode == "down" and b.state.slips == 2)
	t.check("now he scrabbles: no bell yet", not b.helpless() and b.tool_mode("orange") == "hold")
	t.check("Coral can aim at his feet", b.aim_spots("coral").size() == 1 and b.aim_spots("coral")[0][0] == "boss@9")
	shoot.call(9)
	await t.wait(0.2)
	t.check("with frozen feet he holds still", b.helpless() and b.tool_word("orange") == "BASH")
	lv.keep_tool("orange", false)
	lv.tap_tool("orange")
	await t.wait(0.1)
	t.check("round two is won", b.state.hp == 1)
	# round three: three slips, two patches
	await t.until(func(): return b.state.mode == "wait", 20.0)
	t.check("round three: he has to slip three times", b.need() == 3)
	for order: Array in [[0, 1, 2], [2, 1, 0]]:
		lv.set_state("boss", {"ice": []})
		for i: int in order:
			shoot.call(i)
		await t.wait(0.05)
		t.check("all three before he comes: one has melted again", b.state.ice.size() == 2, str(b.state.ice))
	lv.set_state("boss", {"ice": [0, 1], "fails": 0})
	o.hurt_left = 0.0
	lv.heal_all()
	o.teleport(E + Vector3(0, 0.05, 0))
	c.teleport(Vector3(69.6, 46.05, -24.5))
	await t.wait(0.1)
	lv.keep_tool("orange", true)
	await t.until(func(): return b.state.slips == 1, 9.0)
	var since := lv.clock
	await t.wait(1.3)
	shoot.call(2)
	await t.until(func(): return b.state.mode in ["bonk", "skid", "down"], 6.0)
	t.check("the third one frozen 1.3 s after the first slip is in time", b.state.mode == "down" and b.state.slips == 3, "%s, %d slips, %.1f s" % [b.state.mode, b.state.slips, lv.clock - since])
	lv.set_state("boss", {"fails": 3})
	t.check("after three failed tries one slip less", b.need() == 2)


## Jumping does not help against the storm; the shield does.
static func _storm(t: Node, lv: Level, b: Tundro, o: Player, c: Player) -> void:
	for up: bool in [false, true]:
		lv.heal_all()
		for q: Player in [o, c]:
			q.hurt_left = 0.0
		o.teleport(Vector3(66.5, 46.05, -25.0))
		c.teleport(Vector3(64.0, 46.05, -27.0) if not up else Vector3(67.9, 46.05, -24.9))
		lv.set_state("boss", {"mode": "suck", "hp": 2, "since": lv.clock})
		b._time = 0.0
		b._sent = false
		await t.wait(0.1)
		if up:
			lv.keep_tool("orange", true)
		await t.until(func(): return b.state.mode == "blow" or b.state.mode == "suck" and b._time > 1.8 * b.ease_() - 0.14, 4.0)
		c.jump_held = true
		c.press_jump()
		if not up:
			o.jump_held = true
			o.press_jump()
		await t.wait(1.0)
		c.jump_held = false
		o.jump_held = false
		if up:
			t.check("behind the raised shield the storm does nothing", lv.hearts.orange == 3 and lv.hearts.coral == 3, str(lv.hearts))
		else:
			t.check("nobody can jump over the storm", lv.hearts.orange == 2 and lv.hearts.coral == 2, str(lv.hearts))
		lv.keep_tool("orange", false)
	lv.heal_all()
	lv.set_state("boss", {"mode": "wait", "hp": 3, "since": lv.clock, "fails": 0})
	b._time = 0.0
	await t.wait(1.8)
