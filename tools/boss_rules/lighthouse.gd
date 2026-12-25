extends RefCounted
## Lanterna: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "sit" ## a mode in which the cranks can be used
const MODES := ["sit", "aim", "spit", "hop", "boil", "flash", "home", "asleep"] ## before that she is far away in the sea
const SLEEPS := Vector3(71.5, 1.0, -20.0) ## there she waits before the fight
const LONG := 170.0
const ROUND := 50.0
const UNDER := ["still", "enter"] ## she comes out of the sea
const TOP := 0.9 ## her arms may hang over the stones, where only an unseen wall is
const CHECK := true ## see wrong()
const O := Vector3(64.6, 1, 3.45)
const C := Vector3(73.4, 1, 3.45)

## For the challenge book: both at their cranks, the ring of light is closed.
const PHOTO := {"scene": "photo", "eye": Vector3(69.2, 7.3, 11.4), "at": Vector3(69.2, 2.75, -2.2)}
## name: [state of the boss (numbers after "+" count from now), Orange, Coral, who holds what, seconds, who is you]
const SCENES := {
	"still": [{"mode": "still"}, Vector3(65.4, 1, 4.6), Vector3(72.6, 1, 4.6), {}, 0.6, "orange"],
	"enter1": [{"mode": "enter"}, Vector3(65.4, 1, 4.6), Vector3(72.6, 1, 4.6), {}, 1.55, "orange"],
	"enter2": [{"mode": "enter"}, Vector3(65.4, 1, 4.6), Vector3(72.6, 1, 4.6), {}, 3.2, "orange"],
	"enter3": [{"mode": "enter"}, Vector3(65.4, 1, 4.6), Vector3(72.6, 1, 4.6), {}, 4.15, "orange"],
	"enter4": [{"mode": "enter"}, Vector3(65.4, 1, 4.6), Vector3(72.6, 1, 4.6), {}, 5.0, "orange"],
	"begin": [{"mode": "sit", "due": "+20", "lit": "+0"}, Vector3(65.4, 1, 4.6), Vector3(72.6, 1, 4.6), {}, 1.4, "orange"],
	"half": [{"mode": "sit", "due": "+20", "lit": "+0"}, O, C, {"light_orange": "orange", "light_coral": "coral"}, 1.0, "orange"],
	"coral": [{"mode": "sit", "due": "+20", "lit": "+0"}, O, C, {"light_orange": "orange", "light_coral": "coral"}, 1.3, "coral"],
	"ring": [{"mode": "sit", "due": "+20", "lit": "+0", "part": 1, "light": 0.34}, O, C, {"light_orange": "orange", "light_coral": "coral"}, 0.8, "orange"],
	"aim": [{"mode": "aim", "aim": "orange", "at": O, "lit": "+0", "part": 1, "light": 0.34}, O, C, {"light_orange": "orange", "light_coral": "coral"}, 1.1, "orange"],
	"aim_glass": [{"mode": "aim", "hp": 2, "aim": "light_coral", "at": Vector3(73.4, 3.85, 1.3), "lit": "+0", "part": 1, "light": 0.34}, O, C, {"light_orange": "orange", "light_coral": "coral"}, 1.0, "coral"],
	"black": [{"mode": "sit", "hp": 2, "due": "+20", "lit": "+0", "part": 1, "light": 0.40}, O, Vector3(66.0, 1, 3.45), {}, 0.42, "coral"],
	"aim_both": [{"mode": "aim", "hp": 1, "aim": "light_both", "at": Vector3(69, 4, 1.3), "lit": "+0", "part": 2, "light": 0.70}, O, C, {"light_orange": "orange", "light_coral": "coral"}, 0.95, "orange"],
	"wet": [{"mode": "sit", "hp": 2, "due": "+20", "lit": "+0", "part": 2, "light": 0.70, "wet_orange": "+0"}, O, C, {"light_coral": "coral"}, 1.6, "orange"],
	"boil": [{"mode": "boil", "hp": 3, "part": 3, "light": 1.0}, O, C, {}, 0.6, "orange"],
	"flash": [{"mode": "flash", "hp": 2, "hits": 1, "part": 3, "light": 1.0}, O, C, {}, 0.32, "orange"],
	"giddy": [{"mode": "flash", "hp": 2, "hits": 1, "part": 3, "light": 1.0}, O, C, {}, 1.8, "orange"],
	"home": [{"mode": "home", "hp": 0}, O, C, {}, 2.2, "orange"],
	"photo": [{"mode": "sit", "hp": 2, "due": "+20", "lit": "+0", "part": 1, "light": 0.62, "flow": 1}, O, C, {"light_orange": "orange", "light_coral": "coral"}, 2.2, "orange"],
	"asleep": [{"mode": "asleep", "hp": 0}, Vector3(70.4, 1, 2.4), Vector3(71.6, 1, 2.0), {}, 1.6, "orange"],
}


## For the pictures: what the posts look like in these moments.
static func prepare(lv: Level, name: String) -> void:
	var b: Lanterna = lv.parts.boss
	if name in ["still", "enter1", "enter2", "enter3", "enter4"]:
		b._t = 0.0
		return
	b.apply({}, true)
	if name == "asleep":
		return
	for who: String in ["orange", "coral"]:
		var p := b.post(who)
		p.up = 1.0
		b.rag(who).up = 1.0
		var right := Lanterna.right(who, b.spot.x)
		if name in ["ring", "flash", "photo"] or name == "half" and who == "orange" or name in ["aim", "aim_glass"] and who == "coral":
			p.angle = right + 1.0
		elif name in ["half", "wet"]:
			p.angle = right - (12.0 if who == "orange" else -12.0)
		p.state.angle = p.angle
	if name == "photo": # the rules rest, so she sits still
		lv.started = false
	if name == "black":
		lv.set_state("light_orange", {"black": true, "by": ""})
		lv.set_state("rag_orange", {"by": "coral"})


# --- Helpers ---------------------------------------------------------------------------------------

## Both mirrors clean and turned to these angles, nobody at a crank.
static func set_(t: Node, orange: float, coral: float) -> void:
	for who: String in ["orange", "coral"]:
		var to := orange if who == "orange" else coral
		t.lv.set_state("light_" + who, {"by": "", "black": false, "angle": to})
		t.b.post(who).angle = to


## The angle that is right for where she sits now, `off` degrees beside it.
static func ok(t: Node, who: String, off := 0.0) -> float: return Lanterna.right(who, t.b.spot.x) + off


## Goes to a crank or a bucket and holds the button.
static func hold(t: Node, who: String, id: String) -> void:
	t.p(who).teleport((t.lv.parts[id] as Node3D).global_position + Vector3(0, 0.05, 1.05))
	await t.wait(0.05)
	t.lv._use(who, id, true, t.p(who).global_position)
	await t.wait(0.05)


static func let_go(t: Node, who: String) -> void:
	if t.p(who).holding != "":
		t.lv._use(who, t.p(who).holding, false, t.p(who).global_position)
	await t.wait(0.05)


## This round from its beginning, she sits in the middle and throws nothing for a while.
static func round_(t: Node, hp: int, part := 0) -> void:
	var b: Lanterna = t.b
	set_(t, 40.0, -40.0)
	for who: String in ["orange", "coral"]:
		t.p(who).hurt_left = 0.0
		t.p(who).teleport(Vector3(68.0 if who == "orange" else 70.0, 1.05, 5.8))
	t.lv.heal_all()
	b._opens = ""
	b._on = {"orange": false, "coral": false}
	b._slow = 0.0
	b._full = false
	b.spot = Lanterna.HOME
	b._was = b.spot
	b._goal = b.spot
	t.lv.set_state("boss", {"mode": "sit", "hp": hp, "fails": 0, "part": part, "light": part / 3.0, "lit": t.lv.clock, "flow": 0, "x": Lanterna.HOME.x, "from": Lanterna.HOME.x, "due": t.lv.clock + 60.0, "aim": "", "wet_orange": -99.0, "wet_coral": -99.0})
	b._time = 0.0
	b.spot = Lanterna.HOME
	await t.wait(0.1)


## She throws right now at this target.
static func throw(t: Node, goal: String, at: Vector3) -> void:
	t.lv.set_state("boss", {"mode": "aim", "aim": goal, "at": at, "since": t.lv.clock})
	t.b._time = 0.0
	await t.wait(0.05)


static func rules(t: Node) -> void:
	var lv: Level = t.lv
	var b: Lanterna = t.b
	var o: Player = t.p("orange")
	var c: Player = t.p("coral")
	_angles(t)
	_texts(t)
	# her entrance
	t.check("before she comes the lighthouse has its lamp, and there is no water", b.tower.visible and b.rays.visible and b.dusk.power < 0.1 and b.pool.full == 0.0 and not b.post("orange")._all.visible)
	o.teleport(Vector3(60.9, 1.05, 3.4)) # the phone of a guest is a little ahead of what the host knows: this one is out already
	c.teleport(Vector3(70.0, 1.05, 6.8))
	await t.wait(0.5)
	t.check("whoever was just running out when the rails came up is inside again", o.global_position.x > TidePool.WEST + 0.4 and c.global_position.z < TidePool.QUAY and c.global_position.z > 4.0, "%s %s" % [o.global_position.snappedf(0.1), c.global_position.snappedf(0.1)])
	c.teleport(Vector3(62.4, 1.05, -1.0))
	for i in 60: # nobody runs away to the side while the stones are not up yet
		c.move = Vector2(-1, 0)
		await t.get_tree().physics_frame
	c.move = Vector2.ZERO
	t.check("nobody gets out of the fight any more", c.global_position.x > TidePool.WEST, "%s" % c.global_position.snappedf(0.1))
	o.teleport(Vector3(69.0, 1.05, -1.6)) # right where she will come down
	c.teleport(Vector3(63.0, 1.05, -1.0))
	await t.until(func(): return b._t > Lanterna.DARK + 0.2, 3.0)
	t.check("ink puts out the lighthouse, and evening falls", not b.rays.visible and b.dusk.want == 1.0)
	await t.until(func(): return b._t > Lanterna.DOWN + 0.05, 5.0)
	t.check("she comes down in the water, and her wave has carried both out of it, unhurt", b.pool.stones > 0.9 and o.global_position.z > TidePool.KERB and c.global_position.z > TidePool.KERB and lv.hearts.orange == 3 and lv.hearts.coral == 3, "%s %s" % [o.global_position.snappedf(0.1), c.global_position.snappedf(0.1)])
	t.check("the lamp room is on her head and no longer on the tower", not b.tower.visible and not b.rig.gold_off)
	await t.until(func(): return b._t > Lanterna.POSTS - 0.8, 3.0)
	o.teleport(Vector3(64.7, 1.05, 2.0)) # in the way of a post and of a bucket
	c.teleport(Vector3(72.1, 1.05, 2.4))
	await t.until(func(): return b.state.mode == "sit", 5.0)
	t.check("whoever stands where something comes out of the floor is pushed aside, unhurt", o.global_position.z > 3.2 and o.global_position.z < 4.6 and c.global_position.z > 3.0 and c.global_position.z < 4.6 and absf(o.global_position.y - 1.0) < 0.1 and absf(c.global_position.y - 1.0) < 0.1 and lv.hearts.orange == 3, "%s %s" % [o.global_position.snappedf(0.1), c.global_position.snappedf(0.1)])
	t.check("the light code is gone, the mirrors and the rails are up", not lv.parts.cipher.visible and b.post("orange").up == 1.0 and b.rag("coral").up == 1.0 and lv.parts.boss_rail_w.state.up)
	t.check("each crank answers to its own colour, a clean mirror needs no cloth", lv.parts.light_orange.prompt("orange") == "HOLD" and lv.parts.light_orange.prompt("coral") == "" and lv.parts.light_coral.prompt("coral") == "HOLD" and ["orange", "coral"].all(func(w): return lv.parts.rag_orange.prompt(w) == "" and lv.parts.rag_coral.prompt(w) == ""))
	b._hold.orange = false
	t.check("with the AI you begin, and only if you wait for four seconds it turns its mirror first", b.plan("coral", false) == ["near", "light_coral"] and b.plan("orange", true)[0] == "turn")
	# nobody gets into her pool
	o.teleport(Vector3(69.0, 1.05, 2.2))
	for i in 70:
		o.move = Vector2(0, -1)
		o.jump_held = true
		o.press_jump()
		await t.get_tree().physics_frame
	o.jump_held = false
	var shoved := 0.0
	for i in 90: # and pushes on against the stones
		await t.get_tree().physics_frame
		shoved = maxf(shoved, o.global_position.z) if i > 45 else 0.0
	o.move = Vector2.ZERO
	t.check("nobody walks or jumps into the pool, and nobody is shoved about who stands at its edge", o.global_position.z > TidePool.KERB and shoved < 1.4, "%s" % o.global_position.snappedf(0.01))
	var shake := [] # who pushes on against the edge of the quay or a rail stands still there
	for q: Array in [[Vector3(69.0, 1.05, 5.4), Vector2(0, 1)], [Vector3(62.6, 1.05, 4.4), Vector2(-1, 0)], [Vector3(75.4, 1.05, 4.4), Vector2(1, 0)], [Vector3(62.6, 1.05, 5.4), Vector2(-1, 1)]]:
		o.teleport(q[0])
		var low := Vector3.INF
		var high := -Vector3.INF
		for i in 90:
			o.move = (q[1] as Vector2).normalized()
			await t.get_tree().physics_frame
			if i > 45:
				low = low.min(o.global_position)
				high = high.max(o.global_position)
		o.move = Vector2.ZERO
		shake.append([low.snappedf(0.01), (high - low).length()])
	t.check("nobody trembles who pushes against the edge of the quay or a rail", shake.all(func(s): return s[1] < 0.03), str(shake))
	_corners(t)
	# one light alone
	await round_(t, 3)
	set_(t, ok(t, "orange"), -40.0)
	await t.wait(2.0)
	t.check("one light at the friend's mirror is not enough", b._on.orange and not b._on.coral and b.light() == 0.0 and b.state.flow < 0)
	set_(t, ok(t, "orange"), Lanterna.bearing(Lanterna.mirror("coral"), Lanterna.lamp_over(b.spot.x)))
	await t.wait(1.0)
	t.check("a mirror that throws the light straight back at her is not enough either", not b._on.coral and b.light() == 0.0)
	await t.wait(0.8)
	t.check("she keeps such a light off with an arm, on the side it comes from", b.pose() == "shade_8", b.pose())
	# the stick
	set_(t, 40.0, -40.0)
	await hold(t, "orange", "light_orange")
	var p := b.post("orange")
	var was := absf(Lanterna.beside("orange", p.angle, b.spot.x))
	var worst := 0.0
	for i in 40: # push to where the light shall go
		var spot := (b._ends.orange as Vector3) - Lanterna.mirror("orange")
		var way := (Lanterna.mirror("coral") - Lanterna.mirror("orange")) - spot
		o.move = Vector2(way.x, way.z).normalized()
		var before := p.out
		await t.get_tree().physics_frame
		worst = minf(worst, p.out - before)
	o.move = Vector2.ZERO
	var now := absf(Lanterna.beside("orange", p.angle, b.spot.x))
	t.check("the light goes where the stick points", now < was - 2.0 and worst > -0.6, "%.1f m beside the mirror, then %.1f m" % [was, now])
	await let_go(t, "orange")
	t.check("a mirror stays as it is when nobody holds it", absf(p.state.angle - p.angle) < 0.3 and p.state.by == "")
	# the ring
	await round_(t, 3)
	set_(t, ok(t, "orange", 1.0), ok(t, "coral", -1.0))
	await t.wait(0.5)
	t.check("both lights at the friend's mirror: the ring is closed and her lamp fills", b.state.flow == 1 and b.light() > 0.1 and b.light() < 0.3 and b.octo().strain > 0.5, "%.2f" % b.light())
	set_(t, 40.0, ok(t, "coral"))
	await t.wait(0.1)
	var full := b.light()
	await t.wait(1.0)
	t.check("the ring opens: the light sinks, but slowly", b.state.flow < 0 and b.light() < full - 0.04 and b.light() > full - 0.1, "%.2f, %.2f" % [full, b.light()])
	set_(t, ok(t, "orange"), ok(t, "coral"))
	await t.until(func(): return b.state.mode == "hop", 3.0)
	t.check("a third is full: she leaps to another seat, that costs nobody anything", b.state.mode == "hop" and b.state.part == 1 and absf(b.light() - 1.0 / 3.0) < 0.001 and lv.hearts.orange == 3 and absf(float(b.state.x) - Lanterna.HOME.x) > 2.0)
	await t.until(func(): return b.state.mode == "sit", 3.0)
	await t.wait(0.1)
	t.check("now both have to turn again", not b._on.orange and not b._on.coral and b.state.flow < 0)
	await t.wait(1.0)
	t.check("a finished third never sinks", b.light() >= 1.0 / 3.0 - 0.001)
	# ink on the floor
	await round_(t, 3)
	await hold(t, "orange", "light_orange")
	set_(t, ok(t, "orange"), ok(t, "coral", 20.0))
	await hold(t, "orange", "light_orange")
	c.teleport(Vector3(75.8, 1.05, 5.8))
	await throw(t, "orange", Vector3(o.global_position.x, 1.0, o.global_position.z))
	t.check("the red ring lies under the explorer", b._red.visible and b._red.has(o.global_position) and not b._red.has(c.global_position))
	t.check("the companion would leave it", b.danger("orange").size() == 2 and b.danger("coral").is_empty() and not b._red.has(b.danger("orange")[1], 0.3) and b.fits(b.danger("orange")[1]))
	await t.until(func(): return b.state.mode == "spit" and b._time > Lanterna.FLY + 0.1, 4.0)
	t.check("who stays loses one heart and the crank, the friend nothing", lv.hearts.orange == 2 and lv.hearts.coral == 3 and o.holding == "" and b.state.fails == 1, str(lv.hearts))
	t.check("the mirror itself has not moved", absf(b.post("orange").angle - ok(t, "orange")) < 0.5 and not b.post("orange").state.black)
	lv.active = "orange"
	await t.wait(0.4)
	var wet := b._ink.visible
	var free := _ink_free(b)
	lv.active = "coral"
	await t.wait(0.1)
	t.check("ink runs down the screen of the one who was hit, not down the friend's", wet and not b._ink.visible)
	t.check("it lies under all buttons and texts and leaves the middle free", b._ink.layer < 1 and free, "layer %d" % b._ink.layer)
	lv.active = "orange"
	await t.wait(Lanterna.WET)
	t.check("after a few seconds it has run off", not b._ink.visible)
	await round_(t, 3)
	await hold(t, "orange", "light_orange")
	set_(t, ok(t, "orange"), ok(t, "coral", 20.0))
	await throw(t, "orange", Vector3(o.global_position.x, 1.0, o.global_position.z))
	o.teleport(Vector3(68.0, 1.05, 5.0))
	await t.until(func(): return b.state.mode == "spit" and b._time > Lanterna.FLY + 0.1, 4.0)
	t.check("who has stepped out in time is not hit, and the light stays where it was", lv.hearts.orange == 3 and b._on.orange)
	# ink on a mirror
	await round_(t, 2)
	await hold(t, "coral", "light_coral")
	set_(t, ok(t, "orange"), ok(t, "coral"))
	await hold(t, "coral", "light_coral")
	o.teleport(Vector3(64.6, 1.05, 5.4))
	await throw(t, "light_coral", Lanterna.mirror("coral"))
	await t.wait(0.3)
	t.check("the mirror that will be hit is marked, and there is no red ring", b.post("coral").warned > 0.5 and b.post("orange").warned < 0.1 and not b._red.visible)
	var angle := b.post("coral").angle
	await t.until(func(): return b.post("coral").state.black, 4.0)
	await t.wait(0.1)
	t.check("it is black and knocked aside, the hand is open, nobody is hurt", b.post("coral").state.black and absf(b.post("coral").state.angle - angle) > 15.0 and c.holding == "" and lv.hearts.coral == 3, "from %.0f to %.0f" % [angle, b.post("coral").state.angle])
	b.post("coral").angle = ok(t, "coral")
	lv.set_state("light_coral", {"angle": ok(t, "coral")})
	b._full = false # the third was full before the ink came; here she shall stay
	lv.set_state("boss", {"light": 0.1, "lit": lv.clock})
	await t.until(func(): return b.state.mode == "sit", 3.0)
	lv.set_state("boss", {"due": lv.clock + 60.0})
	await t.wait(0.4)
	t.check("a black mirror throws no light, wherever it points", not b._on.coral and b._on.orange and b.state.flow < 0)
	t.check("its own explorer can turn it back but not wipe it, the friend can", lv.parts.light_coral.prompt("coral") == "HOLD" and lv.parts.light_coral.prompt("orange") == "" and lv.parts.rag_coral.prompt("coral") == "" and lv.parts.rag_coral.prompt("orange") == "WIPE" and lv.parts.rag_orange.prompt("coral") == "")
	var done: String = b.task("coral")
	b.post("coral").state.angle -= 20.0
	t.check("the task says so to each of them, and whether it is turned back already", b.task("orange") == "Wipe Coral's mirror, quick!" and b.task("coral") == "Ink! Turn it back, Orange wipes it" and done == "Good! Now Orange has to wipe it", "%s | %s | %s" % [b.task("orange"), b.task("coral"), done])
	b.post("coral").state.angle += 20.0
	t.check("and the companion runs and wipes, or turns it back", b.plan("orange", false) == ["hold", "rag_coral"] and b.plan("coral", false)[0] == "turn")
	await hold(t, "orange", "rag_coral")
	await t.wait(0.25)
	await let_go(t, "orange")
	var early: bool = b.post("coral").state.black
	await hold(t, "orange", "rag_coral")
	await t.wait(LightPost.Rag.TIME + 0.05)
	t.check("rubbing for a moment is not enough, 0.6 seconds are", early and not b.post("coral").state.black and o.holding == "")
	await t.wait(0.3)
	t.check("clean again: the ring closes", b.state.flow == 1)
	# a third is never finished while she aims or throws
	await round_(t, 2)
	set_(t, ok(t, "orange"), ok(t, "coral"))
	lv.set_state("boss", {"light": 0.30, "lit": lv.clock})
	await throw(t, "coral", Vector3(76.0, 1.0, 5.0))
	await t.wait(1.0)
	t.check("while she aims a full third has to wait", b.state.mode == "aim" and b.state.part == 0 and absf(b.light() - 1.0 / 3.0) < 0.001)
	await t.until(func(): return b.state.mode in ["sit", "hop"], 3.0)
	await t.wait(0.1)
	t.check("then she leaps", b.state.mode == "hop" and b.state.part == 1)
	# both mirrors
	await round_(t, 1, 2)
	set_(t, ok(t, "orange"), ok(t, "coral"))
	b._opens = "both"
	lv.set_state("boss", {"due": lv.clock})
	await t.until(func(): return b.post("coral").state.black, 5.0)
	t.check("in the end she blinds both mirrors at once", b.state.aim == "light_both" and b.post("orange").state.black and b.post("coral").state.black)
	t.check("then both run across", b.plan("orange", true) == ["hold", "rag_coral"] and b.plan("coral", false) == ["hold", "rag_orange"])
	# round three: she creeps
	await round_(t, 1)
	var from := b.spot.x
	await t.wait(1.0)
	t.check("in round three she never sits still", absf(b.spot.x - from) > 0.5 and absf(b.spot.x - from) < 1.1, "%.2f m in a second" % absf(b.spot.x - from))
	# it gets easier
	await round_(t, 2)
	var usual := b.need()
	lv.set_state("boss", {"fails": 3})
	t.check("after three failed tries less light is enough, and there is more time", b.need() < usual * 0.7 and b.ease_() > 1.29)
	b._slow = 23.9
	lv.set_state("boss", {"fails": 0})
	await t.wait(0.3)
	t.check("a long time without a third counts as a failed try too", b.state.fails == 1)
	# the flash
	await round_(t, 3, 2)
	set_(t, ok(t, "orange"), ok(t, "coral"))
	await t.until(func(): return b.state.mode == "boil", 4.0)
	set_(t, 40.0, -40.0)
	t.check("the last third is full: she swells, and nothing can stop it any more", b.state.mode == "boil" and b.state.hp == 3 and b.light() == 1.0)
	await t.until(func(): return b.state.mode == "flash", 2.0)
	t.check("too bright for her: round one is won", b.state.mode == "flash" and b.state.hp == 2 and b.state.fails == 0)
	await t.wait(1.2)
	t.check("she is giddy", b.helpless() and b.pose() == "giddy")
	await t.until(func(): return b.state.mode == "sit", 6.0)
	t.check("the next round begins without any light, on another seat", b.state.part == 0 and b.light() < 0.01 and absf(b.spot.x - Lanterna.HOME.x) > 2.0)
	# whoever sits on the floor
	await round_(t, 2)
	lv.hearts.orange = 1
	await hold(t, "orange", "light_orange")
	lv.hurt("orange", o.global_position + Vector3(1, 0, 0))
	await t.wait(0.1)
	lv._use("orange", "light_orange", true, o.global_position)
	await t.wait(0.05)
	t.check("whoever is down holds nothing", o.down and o.holding == "" and lv.usable("orange") == null)
	b._next.man = 0
	b._opens = "man"
	b._aim()
	t.check("and is not thrown at", b.state.aim == "coral")
	lv.help_up("orange")
	# joining in the middle
	await round_(t, 2, 1)
	lv.set_state("light_orange", {"black": true, "angle": 48.0})
	for id: String in ["light_orange", "light_coral", "rag_orange", "boss_rail_w", "boss"]:
		lv.parts[id].apply({}, true)
	await t.wait(0.1)
	t.check("whoever joins sees the pool, the mirrors, the ink and the evening at once", b.pool.full == 1.0 and b.post("orange").up == 1.0 and b.post("orange")._ink.visible and b.dusk.power == 1.0 and not b.tower.visible and absf(b._lit - 1.0 / 3.0) < 0.02)
	await _breaks(t)
	# starting again
	await round_(t, 2, 1)
	lv._restart()
	await t.get_tree().physics_frame
	t.check("starting again: the lamp is on its tower, day, no pool, clean mirrors under the floor", b.state.mode == "still" and b.tower.visible and b.tower.global_position.distance_to(Lighthouse.TOP) < 0.01 and b.dusk.power == 0.0 and not b.pool._water.visible and not b.post("orange").state.black and b.post("orange").up == 0.0)
	await t.until(func(): return b.state.mode == "sit", 12.0)
	await _reviewed(t)



## At the ends of the area nobody walks out of the picture or under the stick.
static func _corners(t: Node) -> void:
	var out := []
	for x: float in [TidePool.WEST + 0.47, 64.6, 69.0, 73.4, TidePool.EAST - 0.47]:
		for z: float in [1.25, 3.4, 5.0, TidePool.QUAY - 0.32]:
			var at := Vector3(x, 1.0, z)
			var v: Array = t.lv.camera_for(t.p("orange"), at)
			var see := Transform3D(Basis(), v[0]).looking_at(v[1]).affine_inverse()
			var q := see * (at + Vector3(0, 0.9, 0))
			var s := Vector2(640, 360) + Vector2(q.x, -q.y) / -q.z * 360.0 / tan(deg_to_rad(22.5))
			if not Rect2(60, 130, 1160, 560).has_point(s) or s.distance_to(Vector2(142, 582)) < 100.0 or s.distance_to(Vector2(1010, 614)) < 66.0 or s.distance_to(Vector2(1162, 562)) < 84.0:
				out.append([at.snappedf(0.1), s.round()])
	t.check("wherever an explorer walks, one sees it, and not under a thumb", out.is_empty(), str(out))


## In every mode, in the middle of holding and wiping: the friend drops out and the AI goes on, and the
## fight starts again.
static func _breaks(t: Node) -> void:
	var lv: Level = t.lv
	var b: Lanterna = t.b
	var bad := []
	for mode: String in ["sit", "aim", "spit", "hop", "boil", "flash"]:
		for what: String in ["light_coral", "rag_orange"]:
			await round_(t, 2)
			if what == "rag_orange":
				lv.set_state("light_orange", {"black": true})
			await hold(t, "coral", what)
			var more := {"mode": mode, "since": lv.clock, "x": Lanterna.HOME.x}
			if mode in ["aim", "spit"]:
				more.merge({"aim": "orange", "at": Vector3(70.0, 1.0, 5.0)})
			b._thrown = false
			b._opens = "man"
			lv.set_state("boss", more)
			b._time = 0.0
			await t.wait(0.1)
			var held: bool = t.p("coral").holding == what
			lv.friend_gone()
			await t.wait(0.05)
			var free: bool = t.p("coral").holding == "" and lv.parts[what].state.by == ""
			lv.set_ai("coral")
			var acts := false
			for i in 60 * 14: # it does its part: wipes, and turns its own mirror
				await t.get_tree().physics_frame
				t.p("orange").hurt_left = 1.0
				if b.shining() and not b.post("orange").state.black and b.reaches("coral", false):
					acts = true
					break
			lv.set_ai("")
			lv.players.coral.local = true
			if not held or not free or not acts:
				bad.append([mode, what, held, free, acts])
			await round_(t, 2)
			if what == "rag_orange":
				lv.set_state("light_orange", {"black": true})
			await hold(t, "coral", what)
			await hold(t, "orange", "light_orange")
			lv.set_state("boss", more)
			lv._restart()
			for i in 3:
				await t.get_tree().physics_frame
			if t.p("coral").holding != "" or t.p("orange").holding != "" or lv.parts[what].state.by != "" or b.post("orange").state.black or b._wipes.orange > 0.0:
				bad.append(["again", mode, what])
			await t.until(func(): return b.state.mode == "enter" and b._t > 0.3, 2.0)
			await round_(t, 2) # and both go down in the middle of it
			if what == "rag_orange":
				lv.set_state("light_orange", {"black": true})
			await hold(t, "coral", what)
			await hold(t, "orange", "light_orange")
			lv.set_state("boss", more)
			for who: String in ["orange", "coral"]:
				lv.hearts[who] = 1
				t.p(who).hurt_left = 0.0
				lv.hurt(who, t.p(who).global_position + Vector3(0, 0, -0.3))
			var fell: bool = t.p("orange").down and t.p("coral").down
			await t.until(func(): return b.state.mode in ["still", "enter"], 4.0)
			await t.wait(0.4)
			if not fell or not b.state.mode in ["still", "enter"] or t.p("orange").down or lv.hearts.coral != 3 or t.p("coral").holding != "" or lv.parts[what].state.by != "" or b.post("orange").state.black or b._wipes.orange > 0.0 or b.post("orange").up > 0.0 or b._ink.visible:
				bad.append(["both down", mode, what, fell, b.state.mode])
			await t.until(func(): return b.state.mode == "enter" and b._t > 0.3, 2.0)
	t.check("the friend drops out in every mode, holding or wiping: the hand is free, the AI goes on; starting again and both down leave nothing behind", bad.is_empty(), str(bad))


## In every step of the fights that the bots play: her arms never reach over the stones to where
## explorers stand, and nobody is in her pool or outside of the rails.
static func wrong(b: Lanterna) -> String:
	if b.state.mode == "still" or b.state.mode == "enter" and b._t < Lanterna.DOWN + 0.7:
		return ""
	for n: CollisionShape3D in b._bulk.get_children():
		if not n.disabled and n.shape is SphereShape3D and n.global_position.z + (n.shape as SphereShape3D).radius > TidePool.KERB + 0.1:
			return "her %s reaches over the stones (%s, %s)" % [n.get_meta("bone", "body"), b.state.mode, b.pose()]
	for p: Player in b.level.players.values():
		var at := p.global_position
		if at.z < TidePool.KERB or at.z > TidePool.QUAY or at.x < TidePool.WEST or at.x > TidePool.EAST:
			return "%s is outside (%s)" % [p.who, b.state.mode]
	return ""


## The ink on the screen: none of it in the middle, none of it in the lower middle where the explorers are.
static func _ink_free(b: Lanterna) -> bool:
	var ink := InkScreen.new()
	var most := 0.0
	var good := true
	for k in 45: # the whole time, on a wide and on a narrow screen
		ink.show_ink(k * 0.1, Lanterna.WET)
		for s: Vector2 in [Vector2(1280, 720), Vector2(1600, 720), Vector2(1024, 768)]:
			var middle := Rect2(s * Vector2(0.18, 0.20), s * Vector2(0.64, 0.80))
			var all := 0.0
			for q: Array in ink.blocks(s):
				good = good and not (q[0] as Rect2).intersects(middle)
				all += (q[0] as Rect2).get_area() / s.x / s.y
			most = maxf(most, all)
	ink.free()
	return good and most > 0.10 and b._ink._page.mouse_filter == Control.MOUSE_FILTER_IGNORE


## The way of the light, worked out for many places and angles.
static func _angles(t: Node) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var bad := 0
	var far := 0.0
	for i in 600:
		var x := Lanterna.HOME.x + r.randf_range(-Lanterna.SEAT, Lanterna.SEAT)
		for who: String in ["orange", "coral"]:
			var mate := Lanterna.mate_of(who)
			var a := Lanterna.right(who, x)
			var z := Lanterna.right(mate, x)
			var s := 1.0 if who == "orange" else -1.0
			# at the right angle the light meets the middle of the friend's mirror
			bad += 0 if absf(Lanterna.beside(who, a, x)) < 0.001 else 1
			# and what comes from there leaves this mirror toward her lamp: the ring closes from both sides
			var back := wrapf(2.0 * a - Lanterna.bearing(Lanterna.mirror(who), Lanterna.mirror(mate)) - Lanterna.bearing(Lanterna.mirror(who), Lanterna.lamp_over(x)), -180.0, 180.0)
			bad += 0 if absf(back) < 0.001 else 1
			# the crank gets there, with some way to both sides
			bad += 0 if a * s > Lanterna.ENDS[0] + 8.0 and a * s < Lanterna.ENDS[1] - 6.0 and z * -s > Lanterna.ENDS[0] else 1
			far = maxf(far, absf(a))
	t.check("600 places of her lamp: at the right angles the light runs round and back into it", bad == 0, "%d wrong, cranks between %.0f and %.0f degrees" % [bad, Lanterna.right("orange", Lanterna.HOME.x - Lanterna.SEAT), Lanterna.right("orange", Lanterna.HOME.x + Lanterna.SEAT)])
	# a mirror that is left as it is can't serve all three seats
	var most := 0
	for who: String in ["orange", "coral"]:
		var s := 1.0 if who == "orange" else -1.0
		var a: float = Lanterna.ENDS[0]
		while a <= Lanterna.ENDS[1]:
			var n := 0
			for seat: float in [-Lanterna.SEAT, 0.0, Lanterna.SEAT]:
				n += 1 if absf(Lanterna.beside(who, a * s, Lanterna.HOME.x + seat)) < Lanterna.CATCH[0] * Lanterna.HANG else 0
			most = maxi(most, n)
			a += 0.1
	t.check("no angle of a crank is right for all three seats", most == 2, "%d at most" % most)


## No line of text is longer than there is room, whatever happens.
static func _texts(t: Node) -> void:
	var b: Lanterna = t.b
	var keep: Dictionary = b.state.duplicate()
	var posts := {}
	for who: String in ["orange", "coral"]:
		posts[who] = b.post(who).state.duplicate()
	var long := []
	var seen := {}
	for mode: String in ["still", "enter", "sit", "aim", "spit", "hop", "boil", "flash", "home", "asleep"]:
		for hp in [3, 2, 1]:
			for blind in 4:
				for reach in 4:
					for aim: String in ["", "orange", "light_coral"]:
						b.state.merge({"mode": mode, "hp": hp, "aim": aim}, true)
						b.post("orange").state.black = blind & 1 == 1
						b.post("coral").state.black = blind & 2 == 2
						b._hold = {"orange": reach & 1 == 1, "coral": reach & 2 == 2}
						for who: String in ["orange", "coral"]:
							for news: float in [-99.0, t.lv.clock]:
								b._news = news
								var s := b.task(who)
								seen[s] = true
								if s == "" or s.length() > 36:
									long.append(s)
	b.state = keep
	b._news = -99.0
	b._hold = {"orange": false, "coral": false}
	for who: String in posts:
		b.post(who).state = posts[who]
	t.check("every task fits into its line", long.is_empty(), "%d different ones, too long: %s" % [seen.size(), long.slice(0, 3)])


## What reviewers found.
static func _reviewed(t: Node) -> void:
	var lv: Level = t.lv
	var b: Lanterna = t.b
	t.check("in the fight the cranks can be used and tapped", not b.post("orange").has_meta("gone") and not b.rag("coral").has_meta("gone"))
	# round three: two mirrors that nobody turns any more
	for x0: float in [0.0, 0.7, 1.4, -1.4, -2.2]:
		await round_(t, 1)
		b._way = 1.0
		var most := 0
		var s := 0.0
		for who: String in ["orange", "coral"]:
			lv.set_state("light_" + who, {"angle": Lanterna.right(who, Lanterna.HOME.x + x0)})
		while s < 40.0 and b.state.mode in ["sit", "aim", "spit", "hop"]:
			for who: String in ["orange", "coral"]: # wiped at once, turned back to the very same angle, and left alone
				if b.post(who).state.black:
					lv.set_state("light_" + who, {"black": false, "angle": Lanterna.right(who, Lanterna.HOME.x + x0)})
			lv.heal_all()
			await t.get_tree().physics_frame
			s += 1.0 / 60.0
			most = maxi(most, int(b.state.part))
		t.check("round three: mirrors that are set once and left alone never beat her (%.1f)" % x0, most <= 1 and b.state.mode != "boil", "%d thirds in %.0f s" % [most, s])
	# the same with both hands on the cranks
	await round_(t, 1)
	b._way = 1.0
	b._opens = "man"
	set_(t, Lanterna.right("orange", Lanterna.HOME.x), Lanterna.right("coral", Lanterna.HOME.x))
	for who: String in ["orange", "coral"]:
		await hold(t, who, "light_" + who)
	await t.wait(16.0)
	t.check("nor when both hold them still", int(b.state.part) <= 1 and b.state.mode != "boil", "%d thirds in 16 s" % b.state.part)
	for who: String in ["orange", "coral"]:
		await let_go(t, who)
	# she turns back before the light, and says so
	await round_(t, 1)
	lv.set_state("boss", {"shy": -99.0})
	b._news = -99.0
	b.spot.x = Lanterna.HOME.x - 1.2
	b._way = 1.0
	set_(t, Lanterna.right("orange", Lanterna.HOME.x + 1.4), Lanterna.right("coral", Lanterna.HOME.x + 1.4))
	await t.until(func(): return b._way < 0.0, 3.0)
	await t.wait(0.1)
	var cards := [b.task("orange"), b.task("coral")]
	t.check("she turns back before light that waits for her, and the card says so to whoever has lost her", b._way < 0.0 and b.spot.x < Lanterna.HOME.x + 0.2 and cards.has("She turned back! Follow her with it"), "%.2f, %s" % [b.spot.x - Lanterna.HOME.x, cards])
	# and light that follows her finds her, from both sides
	for side: float in [-1.0, 1.0]:
		await round_(t, 1)
		b._way = 1.0
		var at := b.spot.x + 2.4 * side # so far away the light begins, and it is a bit faster than she is
		var s := 0.0
		while s < 9.0 and int(b.state.part) == 0:
			at = move_toward(at, b.spot.x, 1.5 / 60.0)
			set_(t, Lanterna.right("orange", at), Lanterna.right("coral", at))
			await t.get_tree().physics_frame
			s += 1.0 / 60.0
		t.check("light that follows her finds her (from %s)" % ("behind" if side < 0.0 else "ahead"), int(b.state.part) == 1, "%.1f s" % s)
	# a full third is not lost when ink blinds a mirror
	await round_(t, 2)
	set_(t, ok(t, "orange"), ok(t, "coral"))
	await t.wait(0.3)
	await throw(t, "light_coral", Lanterna.mirror("coral"))
	lv.set_state("boss", {"light": 0.30, "lit": lv.clock})
	await t.until(func(): return b.post("coral").state.black, 4.0)
	t.check("a mirror is black, but the third was full before", b.light() > 0.32 and b._full, "%.2f" % b.light())
	await t.until(func(): return b.state.mode == "hop", 2.5)
	t.check("so she leaps all the same", b.state.mode == "hop" and int(b.state.part) == 1, "%s, %d" % [b.state.mode, b.state.part])
	# only the last third needs both lights at the end: her last ink has to be answered
	await round_(t, 1, 2)
	b._way = 0.0
	set_(t, ok(t, "orange"), ok(t, "coral"))
	lv.set_state("boss", {"light": 0.99, "lit": lv.clock})
	b._opens = "both"
	lv.set_state("boss", {"due": lv.clock})
	await t.until(func(): return b.post("coral").state.black, 5.0)
	await t.until(func(): return b.state.mode == "sit", 3.0)
	await t.wait(0.6)
	t.check("the last third is full, but both mirrors are black: she does not burst", b.state.mode == "sit" and b._full, "%s, full %s" % [b.state.mode, b._full])
	for who: String in ["orange", "coral"]:
		lv.set_state("light_" + who, {"black": false})
	set_(t, ok(t, "orange"), ok(t, "coral"))
	await t.until(func(): return b.state.mode == "boil", 1.0)
	t.check("wiped and turned back: now she does", b.state.mode == "boil", b.state.mode)
	await t.until(func(): return b.state.mode == "flash", 3.0)
	# the arm stays the same while she creeps past
	await round_(t, 1)
	b._way = 1.0
	await throw(t, "orange", Vector3(Lanterna.HOME.x + 0.2, 1.0, 4.4))
	lv.set_state("boss", {"arm": 8})
	var arms := {}
	while b.state.mode in ["aim", "spit"] and arms.size() < 3:
		arms[b.arm()] = true
		await t.get_tree().physics_frame
	t.check("she throws with one arm, also when she creeps past", arms.size() == 1, str(arms.keys()))
	# short presses on WIPE
	await round_(t, 2)
	lv.set_state("light_coral", {"black": true, "by": ""})
	for i in 5:
		await hold(t, "orange", "rag_coral")
		await t.wait(0.12)
		await let_go(t, "orange")
	t.check("several short presses on WIPE add up", not b.post("coral").state.black)
	# nobody climbs onto a mirror
	var q := PhysicsRayQueryParameters3D.create(Lanterna.RAG.orange + Vector3(0, 6, 0), Lanterna.RAG.orange, Level.THIN)
	var h := lv.get_world_3d().direct_space_state.intersect_ray(q)
	t.check("the bucket is no step onto the mirror", not h.is_empty() and h.position.y > 1.0 + 1.6, str(h.get("position", "")))
	await round_(t, 3)
