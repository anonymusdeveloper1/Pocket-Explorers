extends RefCounted
## Shroomshell: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "awake" ## a mode in which the controls can be used
const SLEEPS := Vector3(89.6, 1.0, -6.0) ## her den, not the place where the fight is
const MODES := ["still", "enter", "awake", "swell", "slam", "yawn", "tip", "down", "up", "hit", "home", "asleep"]
## name: [state of the boss (numbers after "+" count from now), Orange, Coral, who holds what, seconds, who is you]
## The picture in the challenge book (tools/photos.sh).
const PHOTO := {"scene": "stare", "eye": Vector3(80.9, 2.7, 11.0), "at": Vector3(80.9, 3.7, -3.0), "orange": Vector3(79.2, 1, 5.6), "coral": Vector3(82.6, 1, 5.6)}
const SCENES := {
	"still": [{"mode": "still"}, Vector3(79.0, 1, 5.5), Vector3(84.4, 1, 5.5), {}, 0.6, "orange"],
	"enter": [{"mode": "enter"}, Vector3(78.0, 1, 5.7), Vector3(83.0, 1, 5.7), {}, 2.4, "orange"],
	"round1": [{"mode": "awake", "next": "+20"}, Vector3(79.0, 1, 5.5), Vector3(82.0, 1, 5.5), {}, 1.4, "orange"],
	"stare": [{"mode": "awake", "hp": 2, "eye": "orange", "next": "+20", "at": "+0"}, Vector3(76.6, 1, 5.5), Vector3(84.4, 1, 5.5), {}, 1.4, "orange"],
	"stare_coral": [{"mode": "awake", "hp": 2, "eye": "coral", "next": "+20", "at": "+0"}, Vector3(79.0, 1, 5.5), Vector3(82.0, 1, 5.5), {}, 1.4, "orange"],
	"hop": [{"mode": "awake", "hp": 2, "eye": "coral", "next": "+20", "at": "+0"}, Vector3(79.0, 1, 5.5), Vector3(82.0, 1, 5.5), {}, 3.9, "orange"],
	"half": [{"mode": "awake", "hp": 2, "eye": "coral", "next": "+20", "at": "+0"}, Vector3(79.0, 1, 5.5), Vector3(84.4, 1, 5.5), {}, 1.8, "coral"],
	"swell": [{"mode": "swell", "hp": 2, "eye": "coral", "at": "+0"}, Vector3(79.0, 1, 5.5), Vector3(82.0, 1, 5.5), {}, 1.0, "orange"],
	"wave": [{"mode": "slam", "hp": 2, "eye": "coral", "at": "+0", "wave": "+0.3"}, Vector3(79.0, 1, 5.5), Vector3(82.0, 1, 5.5), {}, 1.6, "orange"],
	"yawn": [{"mode": "yawn", "hp": 2, "eye": "coral"}, Vector3(79.0, 1, 5.5), Vector3(82.0, 1, 5.5), {}, 0.8, "orange"],
	"down": [{"mode": "down", "hp": 2}, Vector3(79.8, 1, 4.2), Vector3(82.2, 1, 4.0), {}, 0.9, "orange"],
	"hit": [{"mode": "hit", "hp": 1, "hits": 2, "hero": "coral"}, Vector3(79.8, 1, 4.0), Vector3(82.2, 1, 3.6), {}, 0.30, "orange"],
	"weary": [{"mode": "awake", "hp": 1, "eye": "orange", "next": "+20", "at": "+0"}, Vector3(76.6, 1, 5.5), Vector3(82.0, 1, 5.5), {}, 1.3, "orange"],
	"pressed": [{"mode": "down", "hp": 1, "bop": ["orange"], "pressed": "+0"}, Vector3(79.8, 1, 3.4), Vector3(82.4, 1, 4.6), {}, 0.6, "coral"],
	"up": [{"mode": "up", "hp": 2, "fails": 1}, Vector3(79.8, 1, 3.4), Vector3(82.4, 1, 3.4), {}, 0.45, "orange"],
	"asleep": [{"mode": "asleep", "hp": 0}, Vector3(84.0, 1, 4.4), Vector3(85.6, 1, 4.8), {}, 1.6, "orange"],
}


## For the pictures: what the rings and the kerb look like in these moments.
static func prepare(lv: Level, name: String) -> void:
	var b: Shroomshell = lv.parts.boss
	if name == "asleep": # as whoever joins at the end sees it
		b.apply({}, true)
	if name in ["still", "asleep"]:
		return
	lv.set_state("hedge", {"up": true, "open": name in ["down", "pressed", "up", "hit"]})
	var r := b.round_()
	b.rings().deal(r, 0)
	if name == "half":
		lv.set_state("puffs", {"s": [0, 3], "m": -1})
	if name == "hop":
		lv.set_state("puffs", {"s": [0, 7], "m": -1})
	if name == "yawn":
		lv.set_state("puffs", {"s": [0, 6], "m": -1})
	if name == "weary": # her look wears off
		lv.set_state("boss", {"at": lv.clock - 3.0})
	b.rings()._grown = 1.0


## Stands at a button and presses it.
static func turn(t: Node, who: String, m: int) -> void:
	var at := (t.lv.parts["rings_%d" % m] as Node3D).global_position
	t.p(who).teleport(at + Vector3(0, 0.05, 1.05))
	await t.wait(0.05)
	t.lv._use(who, "rings_%d" % m, true, t.p(who).global_position)
	await t.wait(PuffRings.TIME + 0.12)


static func hop(t: Node, who: String) -> void:
	t.p(who).jump_held = true
	t.p(who).press_jump()
	await t.wait(0.12)


## Both do the turns of the shortest way; hops where they are needed.
static func solve(t: Node) -> void:
	var c: Shroomshell = t.b
	var r := c.rings()
	for i in 12:
		if not c.turning() or r.right():
			break
		var m: int = r.logic().solve(r.state.s)[0]
		var who := r.logic().who(m)
		if c.stuck(who):
			await t.until(func(): return c._w > 3.0 or c._w < -1.0, 5.0)
			await hop(t, t.lv.other(who))
			await t.wait(0.7)
		await turn(t, who, m)
	await t.until(func(): return c.state.mode == "yawn", 1.0)


static func bop(t: Node, who: String) -> void:
	var g := (t.lv.parts.boss_gold as Node3D).global_position
	t.p(who).teleport(g + Vector3(-0.9 if who == "orange" else 0.9, 0.05, 1.25))
	await t.wait(0.05)
	t.lv._use(who, "boss_gold", true, t.p(who).global_position)
	await t.wait(0.1)


## Points of her skin as it is now, one of so many.
static func skin(rig: BossRig, every: int) -> PackedVector3Array:
	var mesh: MeshInstance3D = rig.find_children("*", "MeshInstance3D", true, false)[0]
	var arr: Array = mesh.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	var by: Array[Transform3D] = []
	for k in mesh.skin.get_bind_count():
		var b := mesh.skin.get_bind_bone(k)
		by.append(rig.bones.global_transform * rig.bones.get_bone_global_pose(b if b >= 0 else rig.bones.find_bone(mesh.skin.get_bind_name(k))) * mesh.skin.get_bind_pose(k))
	var out := PackedVector3Array()
	for n in range(0, v.size(), every):
		var at := Vector3.ZERO
		for j in per:
			if w[n * per + j] > 0.0:
				at += by[bones[n * per + j]] * v[n] * w[n * per + j]
		out.append(at)
	return out


## An explorer walks against her as long as it can. How close does what you see come to its middle?
static func push(t: Node, from: Vector3, way: Vector2) -> Array:
	var p: Player = t.p("orange")
	p.teleport(from)
	for i in 70:
		p.move = way
		await t.get_tree().physics_frame
	p.move = Vector2.ZERO
	await t.get_tree().physics_frame
	var least := 99.0
	for at in skin((t.b as Boss).rig, 3):
		if at.y > p.global_position.y + 0.1 and at.y < p.global_position.y + 1.5:
			least = minf(least, Vector2(at.x - p.global_position.x, at.z - p.global_position.z).length())
	return [snappedf(least, 0.01), p.global_position.snappedf(0.1)]


## How far her body stays away from the way of the flowers, in every pose in which the rings turn.
## The widest flower reaches PuffRings.WIDE from its middle.
static func room(c: Shroomshell) -> Array:
	var rig := c.rig
	var least := [99.0, "", Vector3.ZERO]
	for pose: String in ["rest", "nod", "limp", "tuck", "jump", "slam", "yawn"]:
		rig.place(Shroomshell.BED, Shroomshell.SIDE_ON, pose)
		for i in 70:
			rig.step(1.0 / 60.0, Shroomshell.BED, Shroomshell.SIDE_ON, pose)
			if i % 23 != 22:
				continue
			for at in skin(rig, 7):
				if at.y > 1.0 + PuffRings.TALL:
					continue
				for hub: Vector3 in PuffRings.HUBS:
					var d := absf(Vector2(at.x - Shroomshell.RINGS.x - hub.x, at.z - Shroomshell.RINGS.z).length() - PuffRings.R)
					if d < least[0]:
						least = [d, pose, at]
	return least


static func rules(t: Node) -> void:
	var lv: Level = t.lv
	var c: Shroomshell = t.b
	var r := c.rings()
	# the layouts of many seeds
	var rng := RandomNumberGenerator.new()
	var good := 0
	var all := 0
	var seen := [{}, {}, {}]
	var ms := 0
	for sd in 300:
		rng.seed = sd
		for i in 3:
			var from := Time.get_ticks_usec()
			var l := Puffs.new().deal(rng, Shroomshell.TURNS[i], i == 0)
			ms += Time.get_ticks_usec() - from
			seen[i][str(l.start())] = true
			for fails: int in [0, 3, 6, 9, 30]:
				var s := l.begin_at(fails)
				var way := l.solve(s)
				var owners := way.map(func(m): return l.who(m))
				all += 1
				good += 1 if l.won(l.walk(s, way)) and way.size() == l.solve(s, 60000, [99]).size() and (fails > 0 or way.size() == Shroomshell.TURNS[i]) and way.size() > 1 and not l.alone(s) and owners.has("orange") and owners.has("coral") else 0
	t.check("300 seeds, also after failed tries: always solvable, always with both rings, the shortest way is right", good == all, "%d of %d, %s different starts, %.2f ms for the three rounds" % [good, all, seen.map(func(q): return q.size()), ms / 1000.0 / 300.0])
	var free := room(c)
	t.check("the flowers travel past her and not through her", free[0] > PuffRings.WIDE, "%.2f m from their way, they need %.2f, closest in %s at %s" % [free[0], PuffRings.WIDE, free[1], (free[2] as Vector3).snappedf(0.1)])
	await t.until(func(): return c.state.mode == "awake", 8.0)
	lv.set_state("boss", {"next": lv.clock + 60.0})
	# round one
	t.check("round one: two blossoms that are alike, three turns away", r.puffs().alike and r.logic().solve(r.state.s).size() == 3)
	t.check("everybody has the two buttons of their own ring", lv.parts.rings_0.prompt("orange") == "TURN" and lv.parts.rings_1.prompt("orange") == "TURN" and lv.parts.rings_2.prompt("coral") == "TURN" and lv.parts.rings_0.prompt("coral") == "" and lv.parts.rings_3.prompt("orange") == "")
	var s0: Array = r.state.s.duplicate()
	var m0: int = r.puffs().best(s0)[0]
	await turn(t, r.logic().who(m0), m0)
	t.check("a turn moves the ring as in the puzzle", r.state.s == r.logic().step(s0, m0) and r.state.s != s0 and r.state.n == 1, "%s to %s" % [s0, r.state.s])
	await turn(t, lv.other(r.logic().who(m0)), m0)
	t.check("the friend's button does nothing", r.state.n == 1)
	await hop(t, "coral")
	await t.wait(0.7)
	t.check("in round one she does not stare", c.state.eye == "" and not c.stuck("coral") and not c.stuck("orange"))
	r.deal(0, 0)
	var alone := 0
	for m: int in [0, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 2]:
		await turn(t, "orange" if m == 0 else "coral", m)
		alone += 1 if c.state.mode != "awake" else 0
	t.check("each ring turned all the way round alone: she stays awake", alone == 0 and r.state.n == 12)
	# the wave
	lv.set_state("boss", {"next": lv.clock})
	await t.until(func(): return c.state.mode == "slam", 3.0)
	t.p("orange").teleport(Vector3(79.0, 1.02, 5.6))
	t.p("coral").teleport(Vector3(82.0, 1.02, 5.6))
	await t.until(func(): return c._left(t.p("coral")) < 0.30, 4.0)
	await hop(t, "coral")
	await t.until(func(): return c._left(t.p("orange")) < -0.3, 2.0)
	await t.wait(0.1)
	t.check("the wave: who stands still loses a heart, who jumps does not", lv.hearts.orange == 2 and lv.hearts.coral == 3, str(lv.hearts))
	t.p("orange").hurt_left = 0.0
	await t.until(func(): return c.state.mode == "awake" and c._w > 3.0, 4.0)
	lv.set_state("boss", {"next": lv.clock})
	await t.until(func(): return c.state.mode == "slam", 3.0)
	t.p("orange").teleport(Vector3(79.0, 2.05, 4.5)) # on top of a button
	t.p("coral").teleport(Vector3(82.0, 1.02, 5.6))
	await t.until(func(): return c._left(t.p("coral")) < 0.30, 4.0)
	await hop(t, "coral")
	await t.wait(0.5)
	t.check("standing on a button does not help", lv.hearts.orange == 1 and lv.hearts.coral == 3, str(lv.hearts))
	t.p("orange").hurt_left = 0.0
	lv.heal_all()
	# nobody bops
	await t.until(func(): return c.state.mode == "awake", 3.0)
	lv.set_state("boss", {"next": lv.clock + 60.0})
	r.deal(0, 0)
	await solve(t)
	t.check("a blossom at each end: she yawns", c.state.mode == "yawn" and c.end(0) == 1 and c.end(1) == 1)
	t.check("now the rings can't be turned any more", lv.parts.rings_0.prompt("orange") == "" and lv.parts.rings_2.prompt("coral") == "")
	await t.until(func(): return c.state.mode == "down", 5.0)
	await t.wait(0.7)
	t.p("orange").teleport((lv.parts.boss_gold as Node3D).global_position + Vector3(-0.9, 0.05, 1.25))
	await t.wait(0.2)
	var g := c.rig.gold_at()
	t.check("she tips over, and the golden mushroom hangs within reach", c.helpless() and g.y < 3.4 and g.z > 1.6 and g.z < Shroomshell.KERB, "at %s" % g.snappedf(0.01))
	t.check("the button says so", lv.use_label("orange") == "BOP", lv.use_label("orange"))
	var close := []
	for x: float in [77.5, 78.6, 79.5, 80.2, 80.9, 81.7, 82.5, 83.5]:
		lv.set_state("boss", {"mode": "down", "since": lv.clock}) # she does not get up meanwhile
		c._time = 0.0
		close.append([x] + await push(t, Vector3(x, 1.02, 3.9), Vector2(0, -1)))
	t.check("nobody can walk into her while she lies there", close.all(func(q): return q[1] >= 0.27), "from the middle of the explorer to her: %s m" % [close.map(func(q): return q[1])])
	t.p("orange").teleport((lv.parts.boss_gold as Node3D).global_position + Vector3(-0.9, 0.05, 1.25))
	t.check("from the buttons it is out of reach", (lv.parts.boss_gold as Node3D).global_position.distance_to(Vector3(76.6, 1, 5.5)) > 3.0)
	await t.until(func(): return c.state.mode == "up", 9.0)
	t.check("nobody bops: she rolls back, that was a failed try, no heart is lost", c.state.mode == "up" and c.state.fails == 1 and lv.hearts.coral == 3)
	await t.until(func(): return c.state.mode == "awake", 4.0)
	t.check("the blossoms are back at the start, and the kerb has closed", r.state.s == r.logic().start() and not lv.parts.hedge.state.open)
	lv.set_state("boss", {"next": lv.clock + 60.0})
	# one bop is not enough
	await solve(t)
	await t.until(func(): return c.state.mode == "down", 5.0)
	await t.wait(0.6)
	await bop(t, "orange")
	t.check("one bop only presses it down", c.state.mode == "down" and c.state.bop == ["orange"] and c.state.hp == 3 and lv.parts.boss_gold.prompt("orange") == "" and lv.parts.boss_gold.prompt("coral") == "BOP")
	await bop(t, "orange")
	t.check("the same one can't bop twice", c.state.mode == "down" and c.state.hp == 3)
	await bop(t, "coral")
	t.check("both: round one is won", c.state.mode == "hit" and c.state.hp == 2 and c.state.hero == "coral")
	await t.until(func(): return c.state.mode == "awake", 5.0)
	await t.wait(0.2)
	t.check("the mushroom has thrown both out of the rings", t.p("orange").global_position.z > 3.7 and t.p("coral").global_position.z > 3.7, "%s %s" % [t.p("orange").global_position.snappedf(0.1), t.p("coral").global_position.snappedf(0.1)])
	t.p("orange").teleport(Vector3(80.4, 1.02, Shroomshell.KERB + 0.33)) # right at the kerb
	lv.set_state("boss", {"next": lv.clock, "eye": "coral"})
	await t.until(func(): return c.state.mode == "slam", 3.0)
	await t.until(func(): return c.state.mode == "awake", 3.0)
	await t.wait(0.4)
	t.check("whoever stands at the kerb is not pushed about later on", t.p("orange").is_on_floor() and c.state.eye == "coral" and t.p("orange").global_position.z < Shroomshell.KERB + 0.6, "%s, she looks at %s" % [t.p("orange").global_position.snappedf(0.01), c.state.eye])
	await t.until(func(): return c._w > 3.8, 5.0)
	lv.heal_all()
	t.p("orange").hurt_left = 0.0
	t.p("coral").hurt_left = 0.0
	# round two: she stares
	lv.set_state("boss", {"next": lv.clock + 60.0})
	t.check("round two: two colours, four turns", not r.puffs().alike and r.logic().solve(r.state.s).size() == 4)
	t.check("she stares at who bopped last, and those buttons are stuck", c.stuck("coral") and not c.stuck("orange") and lv.parts.rings_2.prompt("coral") == "STUCK" and lv.parts.rings_0.prompt("orange") == "TURN")
	var n: int = r.state.n
	await turn(t, "coral", 2)
	t.check("pulling does not help, but it shows", r.state.n == n and lv.parts.rings_2.state.get("tug", 0) == 1)
	await t.wait(3.0)
	await turn(t, "coral", 2)
	t.check("and tells the friend what to do", lv.objective("orange") == "Hop! She must look at you" and lv.objective("coral").begins_with("She stares"), "%s | %s" % [lv.objective("orange"), lv.objective("coral")])
	await hop(t, "orange")
	t.check("the friend hops: she looks at the friend", c.stuck("orange") and not c.stuck("coral") and lv.parts.rings_2.prompt("coral") == "TURN" and lv.parts.rings_1.prompt("orange") == "STUCK")
	await t.wait(0.8)
	lv.set_state("puffs", {"s": [6, 0], "m": -1})
	await t.wait(0.8)
	t.check("the colours swapped: she sneezes and stays awake", c.state.mode == "awake" and c.end(0) == 2 and c.end(1) == 2)
	lv.set_state("boss", {"next": lv.clock})
	await t.until(func(): return c.state.mode == "slam", 3.0)
	await t.until(func(): return c._left(t.p("coral")) < 0.32, 4.0)
	var hearts: int = lv.hearts.coral
	await hop(t, "coral")
	await t.wait(0.7)
	t.check("a jump over the wave does not change her look", c.state.eye == "orange" and lv.hearts.coral == hearts)
	r.deal(1, 0)
	await t.until(func(): return c.state.mode == "awake" and c._w > 3.0, 4.0)
	lv.set_state("boss", {"next": lv.clock + 60.0})
	await solve(t)
	await t.until(func(): return c.state.mode == "down", 6.0)
	await t.wait(0.6)
	await bop(t, "coral")
	await t.wait(Shroomshell.SPRING[1] + 0.3)
	t.check("too slow: the mushroom comes up again and wants both once more", c.state.mode == "down" and c.state.bop.is_empty() and lv.parts.boss_gold.prompt("coral") == "BOP")
	await bop(t, "coral")
	await bop(t, "orange")
	t.check("round two is won", c.state.mode == "hit" and c.state.hp == 1)
	await t.until(func(): return c.state.mode == "awake", 5.0)
	lv.set_state("boss", {"next": lv.clock + 60.0})
	t.check("round three: five turns", r.logic().solve(r.state.s).size() == 5 and c.stuck("orange"))
	var since := lv.clock
	await t.until(func(): return c.state.eye == "coral", 8.0)
	t.check("without a hop she looks at the other one after five seconds", c.stuck("coral") and absf(lv.clock - since - Shroomshell.LOOK) < 0.6, "%.1f s" % (lv.clock - since))
	await t.wait(3.0)
	await hop(t, "coral")
	await t.wait(3.0)
	t.check("who hops again keeps her look", c.state.eye == "coral")
	# somebody who sits on the floor
	t.p("orange").hurt_left = 0.0
	lv.hearts.orange = 1
	lv.hurt("orange", t.p("orange").global_position + Vector3(1, 0, 0))
	await t.wait(0.1)
	await turn(t, "orange", 0)
	t.check("whoever is down turns nothing", t.p("orange").down and r.state.n == 0 and lv.usable("orange") == null)
	lv.help_up("orange")
	await t.wait(0.1)
	# beaten: she sleeps behind the rings, and one can walk round her
	lv.started = false # the rules rest meanwhile, or this would count as won
	lv.set_state("hedge", {"up": false, "open": false})
	lv.set_state("boss", {"mode": "asleep", "hp": 0})
	await t.wait(1.5)
	close = []
	for q: Array in [[Vector3(74.2, 1.02, -7.3), Vector2(1, 0)], [Vector3(74.2, 1.02, -6.0), Vector2(1, 0)], [Vector3(74.2, 1.02, -5.0), Vector2(1, 0)], [Vector3(74.2, 1.02, -4.4), Vector2(1, 0)], [Vector3(88.0, 1.02, -7.0), Vector2(-1, 0)], [Vector3(88.0, 1.02, -6.0), Vector2(-1, 0)], [Vector3(88.0, 1.02, -5.0), Vector2(-1, 0)]]:
		close.append(await push(t, q[0], q[1]))
	t.check("nobody can walk into her when she has been beaten", close.all(func(q): return q[0] >= 0.27), str(close))
	# starting again: back in her den from the first moment
	lv.set_state("boss", c.get_meta("first").duplicate(true))
	t.check("starting again: she is back where she slept", c.spot == Shroomshell.DEN and c.rig.global_position.distance_to(Shroomshell.DEN) < 0.1, "%s" % c.spot)
	await t.wait(1.2)
	close = []
	for q: Array in [[Vector3(84.0, 1.02, -7.0), Vector2(1, 0)], [Vector3(84.0, 1.02, -5.6), Vector2(1, 0)], [Vector3(86.4, 1.02, -2.0), Vector2(0, -1)], [Vector3(87.6, 1.02, -2.0), Vector2(0, -1)], [Vector3(89.0, 1.02, -2.0), Vector2(0, -1)], [Vector3(90.4, 1.02, -2.0), Vector2(0, -1)], [Vector3(93.0, 1.02, -2.0), Vector2(0, -1)]]:
		close.append(await push(t, q[0], q[1]))
	t.check("nobody can walk into her while she sleeps in her den", close.all(func(q): return q[0] >= 0.27), str(close))
	lv.started = true
	for who: String in ["orange", "coral"]:
		t.p(who).teleport(t.inside(who))
	c.wake()
	await t.wait(0.3)
