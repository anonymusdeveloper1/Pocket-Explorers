extends RefCounted
## Digmore: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "dig" ## a mode in which the lamps burn
const MODES := ["still", "enter", "dive", "dig", "burst", "claws", "flinch", "dazzled", "point", "walk", "down", "hit", "home", "asleep"]
const UNDER := ["still", "enter", "dive", "dig", "burst"] ## here he may be in the floor: he digs
const LONG := 170.0
const ROUND := 34.0
const SEEDS := [1, 2, 4]
const TOP := -9.0 ## his own nest is no wall

## name: [state of the boss (numbers after "+" count from now), Orange, Coral, who holds what, seconds, who is you]
## The picture in the challenge book (tools/photos.sh).
const PHOTO := {"scene": "claws", "eye": Vector3(72.5, 2.9, 10.2), "at": Vector3(72.6, 3.7, -4.0), "orange": Vector3(71.0, 1, 4.2), "coral": Vector3(74.2, 1, 4.5)}
const SCENES := {
	"enter1": [{"mode": "enter", "hp": 3, "at": Vector3(70.5, 1, -2.3)}, Vector3(69.6, 1, 5.2), Vector3(62.4, 1, 1.9), {}, 2.25, "orange"],
	"enter2": [{"mode": "enter", "hp": 3, "at": Vector3(70.5, 1, -2.3)}, Vector3(69.6, 1, 5.2), Vector3(62.4, 1, 1.9), {}, 3.7, "orange"],
	"dig_o": [{"mode": "dig", "hp": 3, "col": 3, "row": 1, "at": Vector3(70.5, 1, -2.3), "told": "+0", "due": "+7", "full": "+7"}, Vector3(71.6, 1, 5.0), Vector3(63.7, 1, -5.6), {}, 3.1, "orange"],
	"dig_c": [{"mode": "dig", "hp": 2, "col": 3, "row": 1, "at": Vector3(70.5, 1, -2.3), "told": "+0", "due": "+7", "full": "+7", "n": 3}, Vector3(72.7, 1, 3.4), Vector3(63.7, 1, -3.4), {}, 0.9, "coral"],
	"burst": [{"mode": "burst", "hp": 2, "col": 3, "row": 1, "at": Vector3(72.7, 1, -3.25), "lit": true}, Vector3(72.7, 1, 3.4), Vector3(63.7, 1, -3.4), {}, 0.74, "orange"],
	"claws": [{"mode": "claws", "hp": 2, "col": 3, "row": 1, "at": Vector3(72.7, 1, -3.25), "why": "missed"}, Vector3(70.5, 1, 3.4), Vector3(63.7, 1, -3.4), {}, 0.95, "orange"],
	"spikes": [{"mode": "claws", "hp": 2, "col": 1, "row": 2, "at": Vector3(68.3, 1, -1.05), "why": "missed"}, Vector3(71.2, 1, 3.4), Vector3(63.7, 1, -3.4), {}, 1.62, "orange"],
	"dazzled": [{"mode": "dazzled", "hp": 2, "col": 3, "row": 2, "at": Vector3(72.7, 1, -1.05), "walks": 1, "lit_at": "+0"}, Vector3(72.7, 1, 3.4), Vector3(63.7, 1, -1.2), {}, 0.9, "orange"],
	"point": [{"mode": "point", "hp": 2, "col": 2, "row": 2, "to_c": 3, "to_r": 2, "at": Vector3(70.5, 1, -1.05), "lit_at": "+0"}, Vector3(70.5, 1, 3.4), Vector3(67.2, 1, 1.4), {}, 0.6, "orange"],
	"down": [{"mode": "down", "hp": 2, "col": 2, "row": 1, "at": Vector3(70.5, 1, -4.7), "lit_at": "+0"}, Vector3(70.5, 1, 3.4), Vector3(71.9, 1, 0.4), {}, 1.7, "coral"],
	"hit": [{"mode": "hit", "hp": 1, "col": 2, "row": 1, "at": Vector3(70.5, 1, -4.7)}, Vector3(70.5, 1, 3.4), Vector3(71.9, 1, 0.4), {}, 1.0, "coral"],
	"home": [{"mode": "home", "hp": 0, "col": 2, "row": 1, "at": Vector3(70.5, 1, -4.7)}, Vector3(70.5, 1, 3.4), Vector3(71.9, 1, 0.4), {}, 2.5, "coral"],
}


static func rules(t: Node) -> void:
	var lv: Level = t.lv
	var b: Digmore = t.b
	var o: Player = t.p("orange")
	var c: Player = t.p("coral")
	await t.until(func(): return b.state.mode == "enter" and b._t > 5.4, 8.0)
	t.check("he has come up in the middle, and the field with six lamps is there", b._body.visible and b.site.ready_() and b.rig.global_position.distance_to(Digmore.HOME) < 0.3)
	t.check("the slabs are gone, the rails are up", not lv.parts.yard.visible and lv.parts.boss_rail_w.state.up and lv.parts.boss_rail_e.state.up)
	# the cut between him and the floor is always hidden by a heap of earth
	var bare := 0
	var cut := 0
	while b.state.mode != "dig":
		await t.get_tree().physics_frame
		var m := b.mole()
		if b._body.visible and m.lift < -0.5 and m.lift > -4.4:
			cut += 1
			bare += 0 if b._hole.visible and b._hole_up > 0.35 else 1
	t.check("he dives into a heap of earth, the cut is never bare", cut > 5 and bare == 0, "%d of %d steps bare" % [bare, cut])
	t.check("under the floor nothing of him can be seen or touched", not b._body.visible and b._bulk.get_children().all(func(n): return n.disabled))
	t.check("round one: only the nine tiles in the middle", b.state.col in [1, 2, 3] and b.state.row in [0, 1, 2] and b.state.turns == 0)
	_halves(t)
	# lamps answer only to their own colour
	o.teleport(DigSite.lamp("coral", 1) + Vector3(0, 0.05, 0))
	c.teleport(DigSite.lamp("orange", 2) + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	var wrong: bool = b.state.lit_c == -1 and b.state.lit_r == -1
	c.teleport(DigSite.lamp("coral", 1) + Vector3(0, 0.05, 0))
	o.teleport(DigSite.lamp("orange", 2) + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	var own: bool = b.state.lit_c == 2 and b.state.lit_r == 1 and b.site._rays[0].visible and b.site._rays[1].visible and b.site._cross.visible
	o.teleport(DigSite.lamp("orange", 0) + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	t.check("lamps burn only for their own colour, and only if they are there already", wrong and own and b.state.lit_c == -1, "%s %s" % [wrong, own])
	# the light lures him up, right or wrong
	await _again(t, 3)
	await _dig(t, 2, 1)
	o.teleport(DigSite.lamp("orange", 1) + Vector3(0, 0.05, 0))
	c.teleport(DigSite.lamp("coral", 2) + Vector3(0, 0.05, 0))
	await t.wait(0.7)
	var calm := not b.hurried() and b.left() > 5.0
	await t.wait(0.5)
	t.check("both stay on new lamps for a second: he comes up soon, also when both are wrong", calm and b.hurried() and b.left() < Digmore.HASTE + 0.05 and not b.light_of("orange") and not b.light_of("coral"), "in %.1f s" % b.left())
	o.teleport(DigSite.lamp("orange", 2) + Vector3(0, 0.05, 0))
	await t.wait(0.15)
	t.check("one goes to another lamp: he has all his time again", not b.hurried() and b.left() > 5.0, "in %.1f s" % b.left())
	_now(b)
	await t.until(func(): return b.state.mode == "dive", 9.0)
	await t.until(func(): return b.state.mode == "dig", 5.0)
	await t.wait(1.6)
	t.check("who stays on the lamp that burned before does not hurry him", not b.hurried() and b.state.col != 2 and b.state.row != 2)
	await _again(t, 3)
	# nobody on a lamp
	o.teleport(Vector3(77.5, 1.05, 5.4))
	c.teleport(Vector3(78.0, 1.05, 5.4))
	await _until_up(t)
	t.check("nobody at the lamps: he comes up and strikes", b.state.mode == "claws" and b.state.why == "missed" and b.state.fails == 1 and not b.state.lit)
	var both := b.knows("orange") == b.knows("coral") and b.knows("orange") == [b.state.col, b.state.row]
	await t.until(func(): return b.state.mode == "dive", 5.0)
	t.check("then both phones see where he was, and a wrong try alone costs no heart", both and lv.hearts.orange == 3 and lv.hearts.coral == 3)
	# one right, one wrong; and both stay where they are
	await _dig(t, 2, 1)
	o.teleport(DigSite.lamp("orange", 2) + Vector3(0, 0.05, 0))
	c.teleport(DigSite.lamp("coral", 2) + Vector3(0, 0.05, 0))
	await _until_up(t)
	t.check("only one lamp right: missed", b.state.mode == "claws" and b.state.fails == 2)
	t.check("the red strips run over the lamps where they should have stood", b._in_red(DigSite.lamp("orange", 2), 0.0) and b._in_red(DigSite.lamp("coral", 1), 0.0) and not b._in_red(DigSite.lamp("orange", 1), 0.3) and not b._in_red(DigSite.lamp("coral", 2), 0.3))
	await t.until(func(): return b.state.mode == "dive", 5.0)
	t.check("who stays in the red loses one heart, the other none", lv.hearts.orange == 2 and lv.hearts.coral == 3, str(lv.hearts))
	t.check("and each failed try gives them more time", b.ease_() > 1.19 and is_equal_approx(b.dig_time(), Digmore.DIG[0] * 1.2))
	# he comes up under an explorer
	await _dig(t, 1, 1)
	o.hurt_left = 0.0
	o.teleport(DigSite.tile(1, 1) + Vector3(0.1, 0.05, 0.2))
	c.teleport(DigSite.lamp("coral", 2) + Vector3(0, 0.05, 0))
	_now(b)
	await t.until(func(): return b.state.mode == "burst" and b._t > Digmore.OUT + 0.12, 4.0)
	var gap := Vector2(o.global_position.x - b.spot.x, o.global_position.z - b.spot.z).length()
	t.check("whoever stands on his tile is pushed aside before he comes out", gap > 1.7 and lv.hearts.orange == 2, "%.1f m away" % gap)
	o.teleport(Vector3(77.5, 1.05, 5.4))
	c.teleport(Vector3(78.0, 1.05, 5.4))
	# both right, and then both go away
	await _dig(t, 2, 0)
	await _cross(t)
	t.check("both lights cross on him: he is blinded", b.state.mode == "dazzled" and b.state.lit)
	var high: bool = lv.parts.boss_gold.prompt("orange") == "" and lv.parts.boss_gold.prompt("coral") == ""
	o.teleport(Vector3(77.5, 1.05, 5.4))
	c.teleport(Vector3(78.0, 1.05, 5.4))
	await t.until(func(): return b.state.mode == "claws", 4.0)
	t.check("nobody reaches his lamp while he stands, and without any light he wakes up after a moment", high and b.state.mode == "claws" and b.state.why == "dark" and b.state.fails == 4)
	# both right, and nobody puts out his lamp
	await _dig(t, 2, 2)
	await _cross(t)
	await t.until(func(): return b.state.mode == "down" and b._t > 1.0, 5.0)
	var g := lv.parts.boss_gold as Node3D
	t.check("round one: he falls on his face where he is, and nobody is pushed off a lamp by that", b.state.col == 2 and b.state.row == 2 and b.rig.gold_at().y < 3.4 and b.light_of("orange") and b.light_of("coral"), "his lamp hangs at %s" % b.rig.gold_at().snappedf(0.1))
	t.check("his lamp is in reach, and somebody can stand there", not is_nan(lv.walk_height(g.global_position.x, g.global_position.z + 1.0)) and lv.parts.pack_boss.area.has_point(Vector2(g.global_position.x, g.global_position.z + 1.0)))
	t.check("both lights on him: both could do it", g.prompt("orange") == "OFF" and g.prompt("coral") == "OFF")
	var lit := float(b.state.lit_at)
	b.state.lit_at = lv.clock - 1.5
	var early := b.plan("coral", false)
	b.state.lit_at = lv.clock - 3.2
	t.check("the AI leaves him to you, and goes itself only if you stay in the light for three seconds", early == ["go", DigSite.lamp("coral", 2), 0.25] and b.plan("coral", false) == ["press", "boss_gold"] and b.plan("orange", true) == ["press", "boss_gold"], str(early))
	b.state.lit_at = lit
	c.teleport(Vector3(78.0, 1.05, 5.4))
	await t.wait(0.1)
	var alone: bool = g.prompt("orange") == "" and g.prompt("coral") == "OFF"
	lv._use("orange", "boss_gold", true, g.global_position)
	await t.wait(0.05)
	t.check("who keeps the light on him alone can't put out his lamp, not even right beside it", alone and b.state.mode == "down" and b.state.hp == 3)
	await t.until(func(): return b.state.mode == "claws", 14.0)
	t.check("too slow: he wakes up", b.state.mode == "claws" and b.state.why == "late")
	# round one is won
	await _dig(t, 1, 1)
	await _cross(t)
	await t.until(func(): return b.state.mode == "down" and b._t > 1.0, 5.0)
	c.teleport(g.global_position + Vector3(0, 0.05, 1.0))
	await t.wait(0.1)
	var word := lv.use_label("coral")
	lv._use("coral", "boss_gold", true, c.global_position)
	await t.wait(0.1)
	t.check("OFF: round one is won", word == "OFF" and b.state.mode == "hit" and b.state.hp == 2 and b.state.fails == 0 and b.state.stars == 0)
	# round two: the whole field, he turns once and stumbles once
	await t.until(func(): return b.state.mode == "dig", 6.0)
	await t.wait(1.2)
	t.check("round two: now all lamps are there", b.site._things.all(func(q): return q[4] >= 1.0) and b.state.turns == 1)
	var was := [b.state.col, b.state.row]
	b.state.due = lv.clock + b.dig_time() * (1.0 - Digmore.TURN) - 0.05
	await t.wait(0.05)
	var now := [b.state.col, b.state.row]
	t.check("halfway he turns: exactly one of the two signs is another", (was[0] != now[0]) != (was[1] != now[1]) and b.state.turns == 0, "%s, then %s" % [was, now])
	await _again(t, 2)
	await t.until(func(): return b.state.mode == "dig" and b._t > 0.1, 5.0)
	o.teleport(DigSite.lamp("orange", b.state.col) + Vector3(0, 0.05, 0))
	c.teleport(DigSite.lamp("coral", b.state.row) + Vector3(0, 0.05, 0))
	await t.wait(1.2)
	var quick: bool = b.state.mode == "dig" and b.state.turns == 0 and not b.hurried() and b._t < 2.0
	await t.wait(1.5)
	t.check("both are quick: he turns at once instead of coming up, and they get time to talk again", quick and b.state.mode == "dig" and not b.hurried() and b.left() > 3.0, "%.1f s" % b.left())
	o.teleport(Vector3(77.5, 1.05, 5.4))
	c.teleport(Vector3(78.0, 1.05, 5.4))
	await _again(t, 2)
	await t.until(func(): return b.state.mode == "dig", 5.0)
	lv.set_state("boss", {"col": 2, "row": 1})
	await _cross(t)
	await t.until(func(): return b.state.mode == "point", 4.0)
	t.check("he will stumble one tile further, and an arrow shows where", absi(b.state.to_c - 2) + absi(b.state.to_r - 1) == 1 and b.site._way.visible)
	await t.until(func(): return b.state.mode in ["down", "claws"], 6.0)
	t.check("with both lights one of them loses him, the other keeps him", b.state.mode == "down" and [b.state.col, b.state.row] == [b.state.to_c, b.state.to_r])
	# the same, but only one keeps the light and does not follow
	await _again(t, 2)
	await _dig(t, 2, 1)
	await _cross(t)
	c.teleport(Vector3(78.0, 1.05, 5.4))
	await t.until(func(): return b.state.mode == "point", 4.0)
	t.check("only Orange's light on him: he leaves the column", b.state.to_c != 2 and b.state.to_r == 1)
	await t.until(func(): return b.state.mode in ["down", "claws"], 6.0)
	t.check("who does not follow him loses him, he does not fall", b.state.mode == "claws" and b.state.why == "dark")
	await _again(t, 2)
	await _dig(t, 2, 1)
	await _cross(t)
	o.teleport(Vector3(78.0, 1.05, 5.4))
	await t.until(func(): return b.state.mode == "point", 4.0)
	t.check("only Coral's light on him: he leaves the row", b.state.to_c == 2 and b.state.to_r != 1)
	await t.until(func(): return b.state.mode == "walk", 4.0)
	await t.wait(0.3)
	c.teleport(DigSite.lamp("coral", b.state.to_r) + Vector3(0, 0.05, 0))
	await t.until(func(): return b.state.mode in ["down", "claws"], 6.0)
	t.check("who follows him keeps him", b.state.mode == "down")
	# round three: twice in a row
	await _again(t, 1)
	await _dig(t, 0, 3)
	await _cross(t)
	t.check("round three: the first time he only flinches, and a star burns", b.state.mode == "flinch" and b.state.stars == 1 and b.need() == 2)
	await t.until(func(): return b.state.mode == "dig", 5.0)
	t.check("then he is in another row and another column", b.state.col != 0 and b.state.row != 3 and b.state.stars == 1)
	o.teleport(Vector3(77.5, 1.05, 5.4))
	c.teleport(Vector3(78.0, 1.05, 5.4))
	await _until_up(t)
	t.check("missed after the first star: both are gone", b.state.mode == "claws" and b.state.stars == 0)
	# in the front row he comes up and falls right before Orange's lamps
	for e: Vector2 in [Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(0, -0.85), Vector2(-0.8, 0.8)]: # at the very edge of the lamp
		await _again(t, 2)
		await _dig(t, 0, 3)
		lv.set_state("boss", {"turns": 0})
		o.teleport(DigSite.lamp("orange", 0) + Vector3(e.x, 0.05, e.y))
		c.teleport(DigSite.lamp("coral", 3) + Vector3(-e.y, 0.05, e.x))
		await t.wait(0.1)
		await _until_up(t)
		t.check("%s: at the edge of a lamp nobody is pushed off it" % e, b.lamp_of("orange") == 0 and b.lamp_of("coral") == 3 and b.state.mode in ["dazzled", "flinch"], "%s, orange %s, coral %s" % [b.state.mode, (o.global_position - DigSite.lamp("orange", 0)).snappedf(0.01), (c.global_position - DigSite.lamp("coral", 3)).snappedf(0.01)])
	await _again(t, 2)
	lv.set_state("boss", {"fails": 3})
	await _dig(t, 0, 3)
	await _cross(t)
	await t.until(func(): return b.state.mode == "down" and b._t > 1.2, 5.0)
	t.check("also in the front row next to both rows of lamps nobody is pushed off or touched", b.state.mode == "down" and b.light_of("orange") and b.light_of("coral") and lv.hearts.orange == 3 and absf(o.global_position.z - DigSite.PLATE_Z) < 0.5, "Orange at %s" % o.global_position.snappedf(0.1))
	# whoever runs to him too early stands where he falls
	await _again(t, 2)
	lv.set_state("boss", {"fails": 3})
	await _dig(t, 2, 2)
	await _cross(t)
	o.hurt_left = 0.0
	o.teleport(b.spot + Vector3(0.3, 0.05, 1.7))
	await t.until(func(): return b.state.mode == "down" and b._t > 0.75, 5.0)
	var beside := o.global_position - b.spot
	t.check("whoever stands where he falls is pushed aside, unhurt", b.state.mode == "down" and (absf(beside.x) > 2.3 or beside.z > 3.1) and beside.length() < 6.0 and lv.hearts.orange == 3, "%s from him" % beside.snappedf(0.1))
	o.teleport(Vector3(70.4, 1.05, -0.4))
	c.teleport(DigSite.lamp("coral", 3) + Vector3(0, 0.05, 0))
	# after three failed tries it gets easier
	for hp: int in [2, 1]:
		await _again(t, hp)
		lv.set_state("boss", {"fails": 3})
		await t.until(func(): return b.state.mode == "dig", 5.0)
		t.check("round %d after three failed tries: %s" % [4 - hp, "he does not turn or stumble" if hp == 2 else "one star is enough, and he stumbles once"], b.state.turns == 0 and b.need() == 1 and b.stumbles() == 2 - hp)
	_dice(t)
	# starting again while he is somewhere else
	await _dig(t, 4, 3)
	await _until_up(t)
	var far := b.spot.distance_to(Digmore.HOME)
	lv._restart()
	await t.get_tree().physics_frame
	t.check("starting again in the fight: he is back at his place at once", far > 3.0 and b.spot.distance_to(Digmore.HOME) < 0.01 and b._goal.distance_to(Digmore.HOME) < 0.01 and b.state.hp == 3 and b.state.stars == 0, "he was %.1f m away" % far)
	await t.until(func(): return b.state.mode == "dig", 9.0)


## Every place in the whole scene, every sign that is lit, every text and the camera, for a phone.
static func _picture(lv: Level, b: Digmore, phone: String) -> String:
	b._t = 2.0
	b._count = 0.6
	b.site._t = 5.0
	b.shows(0.0)
	var out := [b.task(phone), b.hint(phone), lv.objective(phone), lv.camera_for(lv.players[phone], lv.players[phone].global_position)]
	for n: Node in lv.find_children("*", "Node3D", true, false):
		out.append([str(lv.get_path_to(n)), (n as Node3D).is_visible_in_tree(), (n as Node3D).global_transform])
		if n is Label3D:
			out.append(n.text)
	for col: Array in b.site._glow:
		for m: StandardMaterial3D in col:
			out.append([m.emission, m.emission_energy_multiplier])
	return str(out)


## One phone alone never shows both halves: everything that Orange's phone shows, hears or writes is
## the same for all columns, and on Coral's for all rows. The other half has to change it.
static func _halves(t: Node) -> void:
	var lv: Level = t.lv
	var b: Digmore = t.b
	var keep := b.state.duplicate()
	var at := [t.p("orange").global_position, t.p("coral").global_position]
	b.set_process(false)
	b._near_ = 0.0
	b.site.stand(true, true, true, -1.0)
	b.state.hp = 2 # the whole field
	for phone: String in ["orange", "coral"]:
		lv.active = phone
		var pictures := {} # what is shown -> which halves of the clue it belongs to
		for c in 5:
			for r in 4:
				b.state.col = c
				b.state.row = r
				b.state.told = lv.clock - 3.0
				var p := _picture(lv, b, phone)
				pictures.get_or_add(p, {})[r if phone == "orange" else c] = true
		var n := 4 if phone == "orange" else 5
		t.check("%s's phone: 20 places, but only %d different pictures, one for each %s" % [phone.capitalize(), n, "row" if phone == "orange" else "column"], pictures.size() == n and pictures.values().all(func(q): return q.size() == 1), "%d pictures" % pictures.size())
		t.check("       it writes down only the friend's lamp", b.task(phone) == "Tell %s: lamp %s!" % [lv.other(phone).capitalize(), b.name_(lv.other(phone))] and b.task(phone).length() <= 36, b.task(phone))
	# with the AI as friend its half comes from the AI, half a second later
	lv.active = "orange"
	lv.ai = "coral"
	b.state.col = 3
	b.state.row = 2
	b.state.told = lv.clock - 0.2
	b.state.moved = 0
	var before := _picture(lv, b, "orange")
	b.state.col = 1
	t.check("the AI needs a moment to tell", before == _picture(lv, b, "orange") and b.words("coral").is_empty() and not b.site._arrows[0].visible)
	b.state.told = lv.clock - 0.7
	var w := b.words("coral")
	_picture(lv, b, "orange")
	t.check("then it says so once and marks your lamp", not w.is_empty() and w == ["You take lamp B!", "dig%.1f" % float(b.state.told)] and b.site._arrows[0].visible and absf(b.site._arrows[0].position.x - DigSite.COLS[1]) < 0.01, str(w))
	b.state.moved = 1
	var turned := b.words("coral")
	b.state.moved = 2
	t.check("when he turns it tells you your new lamp, but only when yours has changed", turned[0] == "He turned! Now lamp B!" and b.words("coral").is_empty(), str(turned))
	t.check("your own window keeps its question mark", b.site._windows[0]["?"].visible and b.site._windows[1]["3"].visible)
	lv.ai = ""
	_views(t)
	b.state = keep
	b.set_process(true)
	b._near_ = 0.0
	b.spot = Digmore.HOME
	b.site.stand(true, true, false, -1.0)
	t.p("orange").teleport(at[0])
	t.p("coral").teleport(at[1])


## The camera that moves in while he is up: on every tile, from both phones, as the one who holds him
## in the light and as the one who runs to him. Always in the picture, and never under a thumb or a
## text: my explorer, the lamps beside mine, his body, and his lamp once he lies there.
static func _views(t: Node) -> void:
	var lv: Level = t.lv
	var b: Digmore = t.b
	var bad := []
	var n := 0
	var small := 1.0
	var sizes := 0.0
	b._near_ = 1.0
	b._t = 2.0
	for mode: String in ["dazzled", "down", "claws"]:
		for c in 5:
			for r in 4:
				b.state.merge({"mode": mode, "col": c, "row": r, "lit_c": c, "lit_r": r}, true)
				b.spot = Digmore.fallen(c, r) if mode == "down" else (Digmore.upright(c, r) if mode == "dazzled" else Digmore.swinging(c, r))
				for who: String in ["orange", "coral"]:
					var i: int = c if who == "orange" else r
					var stand := DigSite.lamp(who, i)
					var places := [stand]
					if mode != "claws":
						places.append(Vector3(b.spot.x + 0.6, 1.0, minf(b.spot.z + 4.2, 3.6))) # the one who runs
					for me: Vector3 in places:
						lv.players[who].teleport(me + Vector3(0, 0.05, 0))
						var v := lv.camera_for(lv.players[who], me)
						var see := Transform3D(Basis(), v[0]).looking_at(v[1]).affine_inverse()
						var on := func(p: Vector3) -> Vector2:
							var q := see * p
							return Vector2(640, 360) + Vector2(q.x, -q.y) / -q.z * 360.0 / tan(deg_to_rad(22.5))
						n += 1
						var must := {"me": me + Vector3(0, 0.9, 0), "him": b.spot + Vector3(0, 1.8, 0.4 if mode != "down" else 1.5)}
						if me == stand and mode == "dazzled":
							for k: int in [i - 1, i + 1]:
								if k >= 0 and k < (5 if who == "orange" else 4):
									must["lamp %d" % k] = DigSite.lamp(who, k)
						if mode == "down" and me != stand:
							must["his lamp"] = b.spot + Vector3(0, 1.8, 3.3)
						for what: String in must:
							var s: Vector2 = on.call(must[what])
							if not Rect2(40, 62, 1200, 610).has_point(s) or s.distance_to(Vector2(142, 582)) < 80.0 or s.distance_to(Vector2(1010, 614)) < 56.0 or s.distance_to(Vector2(1162, 562)) < 74.0:
								bad.append("%s %s%d %s: %s at %s" % [mode, "ABCDE"[c], r + 1, who, what, s.round()])
						var wide: float = ((on.call(b.spot + Vector3(2.4, 2.6, 0)) as Vector2).x - (on.call(b.spot + Vector3(-2.4, 2.6, 0)) as Vector2).x) / 1280.0
						small = minf(small, wide)
						sizes += wide
	t.check("%d views while he is up: he, my explorer, the lamps beside mine and his lamp are always free to see" % n, bad.is_empty(), "%d bad %s, he is %d %% of the picture wide, %d %% at least" % [bad.size(), bad.slice(0, 6), sizes / n * 100.0, small * 100.0])


## Skips to the moment in which he digs at this tile.
static func _dig(t: Node, c: int, r: int) -> void:
	var b: Digmore = t.b
	await t.until(func(): return b.state.mode == "dig", 9.0)
	t.lv.set_state("boss", {"col": c, "row": r, "turns": 0})


## Both stand on the right lamps, and he comes up.
static func _cross(t: Node) -> void:
	var b: Digmore = t.b
	t.lv.set_state("boss", {"turns": 0})
	for who: String in ["orange", "coral"]:
		t.p(who).teleport(DigSite.lamp(who, b.state.col if who == "orange" else b.state.row) + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	await _until_up(t)


## His time is over, he comes up at once.
static func _now(b: Digmore) -> void:
	b.state.merge({"due": b.level.clock, "full": b.level.clock}, true)


static func _until_up(t: Node) -> void:
	var b: Digmore = t.b
	await t.until(func(): return b.state.mode == "dig", 5.0)
	_now(b)
	await t.until(func(): return not b.state.mode in ["dig", "burst"], 4.0)


## The same round from its beginning.
static func _again(t: Node, hp: int) -> void:
	t.lv.heal_all()
	t.p("orange").teleport(Vector3(77.5, 1.05, 5.4))
	t.p("coral").teleport(Vector3(78.0, 1.05, 5.4))
	await t.wait(0.05)
	t.lv.set_state("boss", {"hp": hp, "fails": 0, "stars": 0, "walks": 0})
	t.b._enter("dive")
	await t.wait(0.05)


## The dice, many thousand times: he never comes up where a light burns, so whoever stays on a lamp
## can never win, also not when he turns or stumbles.
static func _dice(t: Node) -> void:
	var d := RandomNumberGenerator.new()
	var bad := {"lit": 0, "again": 0, "out": 0, "change": 0, "parked": 0, "stumble": 0}
	var seen := [{}, {}, {}]
	for sd in 6000:
		d.seed = sd
		var n := sd % 3
		var lit := Vector2i(d.randi_range(-1, 4), d.randi_range(-1, 3))
		var was := Vector2i(d.randi_range(0, 4), d.randi_range(0, 3))
		var a := Digmore.choose(d, n, lit, was)
		seen[n][a] = true
		bad.lit += int(a.x == lit.x or a.y == lit.y)
		bad.again += int(n > 0 and (a.x == was.x or a.y == was.y))
		bad.out += int(a.x < 0 or a.x > 4 or a.y < 0 or a.y > 3 or n == 0 and (a.x < 1 or a.x > 3 or a.y > 2))
		var e := Digmore.change(d, lit, a)
		bad.change += int((e.x != a.x) == (e.y != a.y))
		bad.parked += int(e.x == lit.x or e.y == lit.y)
		var by_col := d.randi() % 2 == 0
		var s := Digmore.stumble(d, a, by_col, not by_col, [Vector3(70, 1, 3)])
		bad.stumble += int(absi(s.x - a.x) + absi(s.y - a.y) != 1 or by_col and s.x == a.x or not by_col and s.y == a.y or s.x < 0 or s.x > 4 or s.y < 0 or s.y > 3)
	t.check("6000 seeds: he never comes up or turns to where a light burns, and always stumbles out of the light", bad.values().all(func(q): return q == 0), str(bad))
	t.check("and in the end he comes up everywhere: 9 tiles, then 20", seen[0].size() == 9 and seen[1].size() == 20 and seen[2].size() == 20, "%d, %d, %d" % [seen[0].size(), seen[1].size(), seen[2].size()])
