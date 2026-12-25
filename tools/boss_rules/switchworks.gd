extends RefCounted
## Switchclaw: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "show" ## a mode in which the controls can be used
const MODES := ["still", "enter", "show", "live", "laugh", "hit", "home", "asleep"] ## all it has; also possible: LONG, seconds of a whole fight, and ROUND, of one round
## name: [state of the boss (numbers after "+" count from now), Orange, Coral, who holds what, seconds, who is you]
## The picture in the challenge book (tools/photos.sh).
const PHOTO := {"scene": "enter", "eye": Vector3(99.5, 2.5, 6.4), "at": Vector3(99.5, 3.7, -5.5), "orange": Vector3(97.9, 1, 1.3), "coral": Vector3(101.1, 1, 1.3), "fov": 47.0, "hide": ["sc1"]}
const SCENES := {

	"enter": [{"mode": "enter"}, Vector3(94, 1, 0.9), Vector3(93.6, 1, 2.2), {}, 1.5, "orange"],
	"show": [{"mode": "show", "chain": [2, 0, 1, 3]}, Vector3(97, 1, 2.4), Vector3(101, 1, 1.8), {}, 0.75, "orange"],
	"live": [{"mode": "live", "chain": [2, 1, 0, 2, 3], "k": 2, "hp": 2, "spark": "+4"}, Vector3(97.2, 1, 3.0), Vector3(99.5, 1, 4.45), {"sc1": "coral"}, 0.6, "orange"],
	"spark": [{"mode": "live", "chain": [2, 1, 0, 2, 3], "k": 2, "hp": 2, "spark": "+1.5"}, Vector3(99.5, 1, 4.45), Vector3(95.6, 1, 3.4), {"sc1": "orange"}, 0.85, "orange"],
	"small": [{"mode": "live", "chain": [2, 1, 0, 2, 3], "k": 1, "hp": 2, "spark": "+1.5"}, Vector3(104.1, 1, 4.45), Vector3(97.6, 1, 2.0), {"sc2": "orange"}, 0.85, "orange"],
	"laugh": [{"mode": "laugh", "why": "early"}, Vector3(99.5, 1, 4.45), Vector3(95.6, 1, 3.4), {}, 0.8, "orange"],
	"out": [{"mode": "out", "chain": [0, 1, 2, 0, 1, 0, 3], "k": 6, "hp": 1, "spark": "+5"}, Vector3(94.9, 1, 4.45), Vector3(99.3, 1, -0.8), {"sc0": "orange"}, 1.5, "coral"],
	"asleep": [{"mode": "asleep", "hp": 0}, Vector3(105, 1, 1.4), Vector3(103.2, 1, 0.8), {}, 1.6, "orange"],
}


static func rules(t: Node) -> void:
	var lv: Level = t.lv
	var b: Boss = t.b
	var c := b as Switchclaw
	await t.until(func(): return b.state.mode == "live", 8.0)
	var ch: Array = b.state.chain
	t.check("round one: three levers, then gold", ch.size() == 4 and ch[3] == Switchclaw.GOLD)
	await t.hold("coral", "sc%d" % ch[1])
	t.check("the wrong lever first does nothing", b.state.mode == "live" and b.state.k == 0)
	await t.hold("orange", "sc%d" % ch[0])
	await t.wait(0.1)
	t.check("the first lever lights the first lamp", b.state.k == 1 and c.current() == ch[0])
	await t.wait(0.7)
	t.check("the friend already holds the next one: it jumps", b.state.k == 2 and c.current() == ch[1])
	lv._use("orange", "sc%d" % ch[0], false, t.p("orange").global_position)
	await t.wait(0.2)
	t.check("then the first may let go", b.state.mode == "live" and b.state.k == 2)
	lv._use("coral", "sc%d" % ch[1], false, t.p("coral").global_position)
	await t.wait(0.1)
	t.check("let go too early: the current dies, and he laughs", b.state.mode == "laugh" and b.state.why == "early")
	t.check("a wrong try costs no heart", lv.hearts.orange == 3 and lv.hearts.coral == 3)
	await t.until(func(): return b.state.mode == "live", 8.0)
	t.check("the same chain comes again", b.state.chain == ch and b.state.k == 0 and b.state.fails == 1)
	await t.hold("orange", "sc%d" % ch[0])
	var since := lv.clock
	await t.until(func(): return b.state.mode != "live", 9.0)
	t.check("held too long: the red spark takes a heart and opens the hand", lv.hearts.orange == 2 and t.p("orange").holding == "" and b.state.why == "spark", "after %.1f s, %s" % [lv.clock - since, lv.hearts])
	lv._use("orange", "sc%d" % ch[0], true, t.p("orange").global_position)
	await t.wait(0.05)
	t.check("while he laughs no lever can be taken", t.p("orange").holding == "")
	# somebody who sits on the floor
	await t.until(func(): return b.state.mode == "live", 8.0)
	t.p("orange").hurt_left = 0.0
	lv.hearts.orange = 1
	await t.hold("orange", "sc%d" % ch[0])
	lv.hurt("orange", t.p("orange").global_position + Vector3(1, 0, 0))
	await t.wait(0.1)
	t.check("whoever is down holds nothing", t.p("orange").down and t.p("orange").holding == "" and c.by(ch[0]) == "")
	lv._use("orange", "sc%d" % ch[0], true, t.p("orange").global_position)
	await t.wait(0.05)
	t.check("and can take nothing", c.by(ch[0]) == "" and lv.usable("orange") == null)
	lv.help_up("orange")
	await t.wait(0.1)
	# the golden switch
	await t.until(func(): return b.state.mode == "live", 9.0)
	await t.hold("orange", "sc%d" % ch[0])
	await t.hold("coral", "sc%d" % ch[1])
	await t.until(func(): return b.state.k == 2, 2.0)
	lv._use("orange", "sc%d" % ch[0], false, t.p("orange").global_position)
	await t.wait(0.1)
	await t.hold("orange", "sc%d" % ch[2])
	await t.until(func(): return b.state.mode == "out", 2.0)
	t.check("the whole chain burns: he falls over", b.state.mode == "out" and b.helpless())
	await t.wait(1.4)
	t.check("who holds the last lever can't throw the switch", lv.parts.boss_gold.prompt("orange") == "" and lv.parts.boss_gold.prompt("coral") == "FLIP")
	t.check("the switch is within reach, in front of the rail", (lv.parts.boss_gold as Node3D).global_position.z > Switchclaw.FENCE + 0.3 and c.rig.gold_at().y < 3.8 and c.rig.gold_at().z > Switchclaw.FENCE - 1.0, "hangs at %s" % c.rig.gold_at().snappedf(0.1))
	lv._use("coral", "sc%d" % ch[1], false, t.p("coral").global_position)
	await t.wait(0.1)
	t.p("coral").teleport((lv.parts.boss_gold as Node3D).global_position + Vector3(0, 0.05, 0.6))
	await t.wait(0.1)
	t.check("the button says so", lv.use_label("coral") == "FLIP", lv.use_label("coral"))
	lv._use("coral", "boss_gold", true, t.p("coral").global_position)
	await t.wait(0.1)
	t.check("round one is won", b.state.mode == "hit" and b.state.hp == 2)
	await t.until(func(): return b.state.mode == "live", 9.0)
	t.check("round two: a longer chain that ends where it began", b.state.chain.size() == 5 and b.state.chain[0] == b.state.chain[3] and b.state.fails == 0)
	# The links go to and fro between the two. So whoever stands still can never have all of his.
	var r := RandomNumberGenerator.new()
	var ok := 0
	var seen := {}
	for sd in 300:
		r.seed = sd
		for whole: Array in Switchclaw.draw_chains(r):
			for fails: int in [0, 3, 6, 9, 30]:
				var chain := Switchclaw.shorter(whole, fails)
				var two := [{}, {}]
				for i in chain.size():
					two[i % 2][chain[i]] = true
				seen[str(chain)] = true
				ok += 1 if chain.size() >= 4 and chain[-1] == Switchclaw.GOLD and two[0].size() > 1 and two[1].size() > 1 and range(1, chain.size()).all(func(i): return chain[i] != chain[i - 1]) else 0
	t.check("300 seeds, also shortened: in every chain each of the two needs at least two places", ok == 4500, "%d of 4500, %d different chains" % [ok, seen.size()])
