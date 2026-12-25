extends RefCounted
## King Nutkin: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "throw"
const MODES := ["still", "enter", "throw", "laugh", "hop", "wind", "burst", "dizzy", "hit", "home", "asleep"]
const LONG := 220
const ROUND := 40
## name: [state of the boss (numbers after "+" count from now), Orange, Coral, who holds what, seconds, who is you]
## The picture in the challenge book (tools/photos.sh).
const PHOTO := {"scene": "throw", "eye": Vector3(61.5, 47.5, -18.4), "at": Vector3(57.7, 49.4, -29.7), "orange": Vector3(58.4, 46, -23.6), "coral": Vector3(61.6, 46, -23.9)}
const SCENES := {
	"still": [{"mode": "still"}, Vector3(62, 46, -23.6), Vector3(66, 46, -23.6), {}, 0.4, "orange"],
	"enter": [{"mode": "enter"}, Vector3(62, 46, -23.6), Vector3(66, 46, -23.6), {}, 1.4, "orange"],
	"throw": [{"mode": "throw", "seat": 0, "hp": 3}, Vector3(61, 46, -23.6), Vector3(66, 46, -23.6), {}, 0.5, "coral"],
	"nuts": [{"mode": "throw", "seat": 1, "hp": 2, "_air": [[1, 61.0, -24.0, -0.8, 0.7], [0, 66.5, -25.4, -0.8, 0.7]]}, Vector3(61.4, 46, -23.6), Vector3(65, 46, -24.2), {}, 0.3, "coral"],
	"wind": [{"mode": "wind", "seat": 2, "hp": 3, "has": true}, Vector3(61, 46, -23.6), Vector3(66, 46, -23.6), {}, 1.2, "orange"],
	"leaf": [{"mode": "wind", "seat": 1, "hp": 2, "has": true}, Vector3(61, 46, -23.6), Vector3(66, 46, -23.6), {}, 1.2, "orange"],
	"burst": [{"mode": "burst", "seat": 1, "hp": 2, "open": "+9", "_air": [[1, 61.0, -24.0, -0.8, 0.7], [1, 66.0, -23.6, -0.8, 0.7], [1, 63.6, -25.6, -0.8, 0.7]]}, Vector3(61.4, 46, -23.6), Vector3(65, 46, -24.2), {}, 0.45, "orange"],
	"dizzy": [{"mode": "dizzy", "seat": 1, "hp": 2, "has": true, "open": "+9"}, Vector3(61, 46, -23.6), Vector3(66, 46, -23.6), {}, 1.3, "coral"],
	"hit": [{"mode": "hit", "seat": 1, "hp": 1, "open": "+9"}, Vector3(61, 46, -23.6), Vector3(66, 46, -23.6), {}, 0.6, "coral"],
	"asleep": [{"mode": "asleep", "hp": 0}, Vector3(62, 46, -24.4), Vector3(64.4, 46, -25.4), {}, 2.4, "orange"],
}


static func rules(t: Node) -> void:
	var lv: Level = t.lv
	var b: KingNutkin = t.b
	var o: Player = t.p("orange")
	var c: Player = t.p("coral")
	var hit := func(who: String, m: int): lv.struck("boss@%d" % m, who, lv.players[who].gear)
	var ids := func(who: String): return b.aim_spots(who).map(func(q): return q[0])
	await t.until(func(): return b.state.mode == "throw", 8.0)
	t.check("round one: he throws one round nut, no prickly one", b.state.air.size() == 1 and b.state.air[0][0] == KingNutkin.ROUND, str(b.state.air))
	t.check("a round nut never comes to where Coral stands", Vector2(b.state.air[0][1] - c.global_position.x, b.state.air[0][2] - c.global_position.z).length() > 1.4)
	t.check("without a nut Coral has nothing to bat", b.tool_mode("coral") == "" and b.aim_spots("coral").is_empty())
	c.teleport(Vector3(b.state.air[0][1] + 4.0 if b.state.air[0][1] < 63.0 else b.state.air[0][1] - 4.0, 46.05, -24.0))
	await t.until(func(): return b.state.mode != "throw", 4.0)
	t.check("missed: he laughs, nobody loses a heart", b.state.mode == "laugh" and not b.state.has and lv.hearts.coral == 3)
	await t.until(func(): return b.state.mode == "throw", 6.0)
	o.teleport(Vector3(b.state.air[0][1], 46.05, b.state.air[0][2]))
	c.teleport(Vector3(60.0 if b.state.air[0][1] > 64 else 68.0, 46.05, -24.0))
	await t.until(func(): return b.state.mode != "throw", 4.0)
	t.check("Orange in the blue square catches nothing", not b.state.has)
	await t.until(func(): return b.state.mode == "throw", 6.0)
	o.teleport(Vector3(60.6, 46.05, -23.6))
	c.teleport(Vector3(b.state.air[0][1] + 0.6, 46.05, b.state.air[0][2] - 0.5))
	await t.until(func(): return b.state.mode != "throw", 4.0)
	t.check("Coral in the square catches it", b.state.has)
	t.check("now her button says BAT", b.tool_mode("coral") == "aim" and b.tool_word("coral") == "BAT")
	await t.until(func(): return b.state.mode == "wind", 4.0)
	await t.wait(0.5)
	t.check("the giant nut is a target for Orange only", ids.call("orange") == ["boss@1"] and not "boss@1" in ids.call("coral"), str([ids.call("orange"), ids.call("coral")]))
	hit.call("coral", 1)
	await t.wait(0.05)
	t.check("Coral can't knock it down", b.state.mode == "wind")
	hit.call("coral", 4)
	await t.wait(0.05)
	t.check("a nut batted at him while he is awake comes back", not b.state.has and b.state.air.size() == 1 and b.state.air[0][0] == KingNutkin.ROUND)
	c.teleport(Vector3(b.state.air[0][1], 46.05, b.state.air[0][2]))
	await t.until(func(): return b.state.has or b.state.mode != "wind", 4.0)
	t.check("and she can catch it again", b.state.has)
	await t.until(func(): return b.state.mode == "burst", 6.0)
	t.check("nobody shot it: it bursts into three prickly nuts", b.state.mode == "burst" and b.state.air.size() == 3 and b.state.fails == 1)
	o.teleport(Vector3(b.state.air[0][1], 46.05, b.state.air[0][2]))
	c.teleport(Vector3(b.state.air[0][1] + (3.6 if b.state.air[0][1] < 64 else -3.6), 46.05, b.state.air[0][2]))
	var clear: bool = b.state.air.all(func(n): return Vector2(n[1] - c.global_position.x, n[2] - c.global_position.z).length() > 1.6)
	await t.until(func(): return b.state.mode != "burst", 4.0)
	t.check("who stays in a red ring loses a heart, who leaves it does not", lv.hearts.orange == 2 and (lv.hearts.coral == 3 or not clear), str(lv.hearts))
	await t.until(func(): return b.state.mode == "wind", 9.0)
	await t.wait(0.5)
	hit.call("orange", 1)
	await t.wait(0.05)
	t.check("shot in time: he is dizzy", b.state.mode == "dizzy")
	await t.wait(0.5)
	t.check("now the crown is Coral's only target", ids.call("coral") == ["boss@0"] and b.helpless(), "crown at %s" % b.gold_spot().snappedf(0.1))
	hit.call("orange", 0)
	await t.wait(0.05)
	t.check("an arrow at the crown does nothing", b.state.hp == 3)
	hit.call("coral", 0)
	await t.wait(0.05)
	t.check("her nut hits it: round one is won", b.state.hp == 2 and not b.state.has)
	# round two: the leaf
	await t.until(func(): return b.state.mode == "throw", 9.0)
	await t.wait(0.1)
	t.check("round two: a round nut and a prickly one at once, apart from each other", b.state.air.size() == 2 and Vector2(b.state.air[0][1] - b.state.air[1][1], b.state.air[0][2] - b.state.air[1][2]).length() > 3.0, str(b.state.air))
	t.check("the leaf hides him", b.hidden())
	lv.set_state("boss", {"has": true, "air": []})
	await t.until(func(): return b.state.mode == "wind", 9.0)
	await t.wait(0.5)
	t.check("behind the leaf only the flower can be shot, or the leaf", "boss@2" in ids.call("orange") and not "boss@1" in ids.call("orange"), str(ids.call("orange")))
	hit.call("orange", 1)
	await t.wait(0.05)
	t.check("an arrow through the leaf does not count", b.state.mode == "wind")
	hit.call("orange", 3)
	await t.wait(0.05)
	t.check("it sticks in the leaf", b.state.tock > 0 and b._stuck > 0.0)
	hit.call("orange", 2)
	await t.wait(0.05)
	t.check("the flower folds the leaf", not b.hidden() and "boss@1" in ids.call("orange"))
	hit.call("orange", 1)
	await t.wait(0.6)
	t.check("then the giant nut falls", b.state.mode == "dizzy")
	lv.set_state("boss", {"open": lv.clock - 0.1})
	await t.wait(0.05)
	hit.call("coral", 0)
	await t.wait(0.05)
	t.check("the leaf is up again: the crown is safe", b.state.hp == 2 and b.hidden())
	hit.call("orange", 2)
	await t.wait(0.05)
	hit.call("coral", 0)
	await t.wait(0.05)
	t.check("folded once more: round two is won", b.state.hp == 1)
	# round three: he bats back
	lv.set_state("boss", {"has": true, "air": []})
	await t.until(func(): return b.state.mode in ["wind", "throw"], 9.0)
	lv.set_state("boss", {"has": true, "air": []})
	await t.until(func(): return b.state.mode == "wind", 9.0)
	await t.wait(0.5)
	hit.call("orange", 2)
	await t.wait(0.05)
	hit.call("orange", 1)
	await t.wait(0.6)
	hit.call("coral", 0)
	await t.wait(0.05)
	t.check("round three: dizzy as he is, he bats it back", b.state.hp == 1 and b.state.rally == 1 and not b.state.has and b.state.air.size() == 1)
	c.teleport(Vector3(b.state.air[0][1], 46.05, b.state.air[0][2]))
	await t.until(func(): return b.state.has, 3.0)
	t.check("she catches it a second time", b.state.has and b.state.mode == "dizzy")
	hit.call("orange", 2)
	await t.wait(0.05)
	hit.call("coral", 0)
	await t.wait(0.05)
	t.check("and the second one hits", b.state.hp == 0 and b.state.mode == "hit")
	await t.until(func(): return b.state.mode == "home", 4.0)
	await t.wait(2.0)
	t.check("the crown sits on Coral's head", is_instance_valid(b._prize) and b._prize.visible and b._prize.global_position.distance_to(c.global_position + Vector3(0, 1.6, 0)) < 0.7, str(b._prize.global_position - c.global_position))
	lv.set_state("boss", {"mode": "throw", "hp": 1, "fails": 3, "since": lv.clock})
	t.check("after three failed tries he doesn't bat back any more", not b.rally_on())
