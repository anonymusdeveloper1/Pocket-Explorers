extends RefCounted
## Ursa: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "live" ## a mode in which the controls can be used
const SLEEPS := Vector3(72, 3.1, -11.2) ## her den, the fight is in the middle of the room
## All modes in which she is in the middle of the stars, for joining in the middle; the den has a check of its own.
const MODES := ["show", "live", "hunt", "back", "laugh", "caught", "sit", "free", "hit", "home", "asleep"]
const ROUND := 27.0 ## enough: that one line can never do it is proven for every picture in `rules`
## name: [state of the boss (numbers after "+" count from now), Orange, Coral, who holds what, seconds, who is you]
## The picture for the challenge book, see tools/boss_look.gd.
const PHOTO := {"scene": "sit", "eye": Vector3(72.0, 4.2, 12.6), "at": Vector3(72.0, 2.45, 0.0), "orange": Vector3(69.8, 1, 5.6), "coral": Vector3(74.4, 1, 5.4), "fov": 36.0}
const SCENES := {
	"still": [{"mode": "still"}, Vector3(69, 1, 0), Vector3(74, 1, 2), {}, 0.6, "orange"],
	"roar": [{"mode": "enter"}, Vector3(64, 1, 1), Vector3(65, 1, -1), {}, 1.75, "orange"],
	"land": [{"mode": "enter"}, Vector3(64, 1, 1), Vector3(65, 1, -1), {}, 3.2, "orange"],
	"show": [{"mode": "show", "pic": ["AB", "GH"]}, Vector3(65, 1, 0), Vector3(77, 1, 1), {}, 1.6, "orange"],
	"live": [{"mode": "live", "pic": ["AB", "GH"], "lines": [[0, 1, 2], [4, 5]]}, Vector3(76.6, 1, -3.2), Vector3(75.8, 1, 4.2), {}, 0.6, "orange"],
	"round3": [{"mode": "live", "hp": 1, "pic": ["AB AH GH", "AB AG GH"], "lines": [[1, 0, 7], [4, 5, 6]]}, Vector3(64.5, 1, 1.9), Vector3(69.0, 1, 0.2), {}, 0.6, "coral"],
	"rear": [{"mode": "hunt", "hp": 2, "pic": ["AB AH", "GH BH"], "lines": [[7, 0, 1, 2], [4, 2, 5]], "prey": "orange", "way": [7, 0, 1, 2], "last": "orange"}, Vector3(75.5, 1, -5.7), Vector3(75.8, 1, 4.2), {}, 0.5, "orange"],
	"warn": [{"mode": "hunt", "hp": 2, "pic": ["AB AH", "GH BH"], "lines": [[7, 0, 1, 2], [4, 2, 5]], "prey": "orange", "way": [7, 0, 1, 2], "last": "orange"}, Vector3(75.5, 1, -5.7), Vector3(75.8, 1, 4.2), {}, 1.6, "orange"],
	"run": [{"mode": "hunt", "hp": 2, "pic": ["AB AH", "GH BH"], "lines": [[7, 0, 1, 2], [4, 2, 5]], "prey": "orange", "way": [7, 0, 1, 2], "last": "orange"}, Vector3(79.2, 1, -2.6), Vector3(75.8, 1, 4.2), {}, 3.1, "orange"],
	"laugh": [{"mode": "laugh", "why": "left", "pic": ["AB", "GH"], "lines": [[6, 5, 2, 1, 0], [4, 5]], "fails": 1}, Vector3(64.8, 1, -4.1), Vector3(75.5, 1, 3.9), {}, 0.75, "orange"],
	"haha": [{"mode": "laugh", "why": "left", "pic": ["AB", "GH"], "lines": [[6, 5, 2, 1, 0], [4, 5]], "fails": 1}, Vector3(64.8, 1, -4.1), Vector3(75.5, 1, 3.9), {}, 2.1, "orange"],
	"caught": [{"mode": "caught", "pic": ["AB", "GH"], "lines": [[0, 1, 2, 5], [4, 5, 6, 1]]}, Vector3(75.8, 1, 4.2), Vector3(68.3, 1, -5.9), {}, 0.62, "orange"],
	"sit": [{"mode": "sit", "pic": ["AB", "GH"], "lines": [[0, 1, 2, 5], [4, 5, 6, 1]], "got": "coral"}, Vector3(74.6, 1, 4.6), Vector3(70.6, 1, 3.6), {}, 1.0, "orange"],
	"hit": [{"mode": "hit", "hp": 2, "hits": 1, "hero": "orange", "pic": ["AB", "GH"], "lines": [[0, 1, 2, 5], [4, 5, 6, 1]]}, Vector3(73.0, 1, 3.6), Vector3(70.6, 1, 3.6), {}, 0.25, "orange"],
	"home": [{"mode": "home", "hp": 0, "pic": ["AB AH GH", "AB AG GH"], "lines": [[6, 7, 0, 1, 2, 5, 3], [4, 5, 6, 1]]}, Vector3(73.4, 1, 4.4), Vector3(70.6, 1, 4.2), {}, 3.2, "orange"],
	"moon": [{"mode": "home", "hp": 0, "pic": ["AB AH GH", "AB AG GH"], "lines": [[6, 7, 0, 1, 2, 5, 3], [4, 5, 6, 1]]}, Vector3(73.4, 1, 4.4), Vector3(70.6, 1, 4.2), {}, 5.4, "orange"],
}


static func rules(t: Node) -> void:
	_logic(t)
	var lv: Level = t.lv
	var b: Boss = t.b
	var u := b as Ursa
	# the entrance
	t.check("she sleeps in her den", u.spot.distance_to(Ursa.DEN) < 0.5 or u._t > Ursa.JUMP, str(u.spot))
	t.p("orange").teleport(Ursa.MID + Vector3(0.4, 0.05, 0.3))
	t.p("coral").teleport(Ursa.MID + Vector3(-1.0, 0.05, -1.4))
	await t.until(func(): return u._t > Ursa.LAND - 0.1, 4.0)
	t.check("a wind has carried both out of the middle before she lands", ["orange", "coral"].all(func(w): return _far(t.p(w)) > 3.6), "%.1f and %.1f m away" % [_far(t.p("orange")), _far(t.p("coral"))])
	await t.until(func(): return b.state.mode == "show", 4.0)
	t.check("she comes to the middle", b.spot.distance_to(Ursa.MID) < 0.3 and lv.hearts.orange == 3 and lv.hearts.coral == 3)
	t.check("the star grid has made room", not lv.parts.grid.visible and lv.board_near() == null)
	# round one: box with a wing of one link on both sides
	lv.set_state("boss", {"pic": ["AB", "GH"]}) # A-B, B-C, C-F, F-G, B-G and E-F
	await _step(t, "orange", 0)
	t.check("in the picture book nothing can be drawn yet", b.state.lines == [[], []])
	await t.until(func(): return b.state.mode == "live", 4.0)
	t.check("four golden stars to begin at", u.marked() and u._good == [0, 1, 4, 5], str(u._good))
	await t.wait(0.8)
	t.check("who waited on a star already begins there", b.state.lines == [[0], []], str(b.state.lines))
	lv.set_state("boss", {"pic": ["AB AH", "BH AH"], "lines": [[4, 3], [1]]}) # a player who has begun at a wrong star
	u._mind = {}
	t.check("then the companion does not stand still, but draws what it can", b.plan("coral", false)[0] != "wait", str(b.plan("coral", false)))
	lv.set_state("boss", {"pic": ["AB", "GH"], "lines": [[], []], "due": -1.0})
	u._mind = {}
	await _step(t, "orange", 3)
	t.check("a star that is not in the picture does nothing", b.state.lines == [[], []] and not u.used(3))
	await _cross(t, "orange", 0)
	t.check("running across a star does not begin a line", b.state.lines == [[], []])
	await _step(t, "orange", 6)
	t.check("staying on it does", b.state.lines == [[6], []])
	await _step(t, "orange", 0)
	t.check("nothing is drawn yet, so another star is another beginning", b.state.lines == [[0], []])
	await _step(t, "orange", 5)
	t.check("without a link nothing happens", b.state.lines == [[5], []] or b.state.lines == [[0], []])
	await _step(t, "orange", 0)
	await _step(t, "orange", 1)
	t.check("along a link the first one is drawn", b.state.lines == [[0, 1], []] and u.now[2] == 1 << u.rules.link(0, 0, 1))
	t.check("and now she will come", b.state.due > lv.clock)
	await _step(t, "orange", 4)
	t.check("a star without a link from the last one: refused", b.state.lines == [[0, 1], []] and b.state.no[1] == 4)
	await _step(t, "orange", 0)
	t.check("no link can be drawn twice", b.state.lines == [[0, 1], []])
	await _step(t, "coral", 1)
	await _step(t, "coral", 0)
	t.check("not by the friend either", b.state.lines[0] == [0, 1] and b.state.lines[1].size() < 2)
	# she gallops along the line
	b.state.due = lv.clock
	await t.until(func(): return b.state.mode == "hunt", 1.0)
	t.check("the line of Orange turns red", b.state.prey == "orange" and b.state.way == [0, 1])
	t.p("orange").teleport(u.star(1) + Vector3(0, 0.05, 0.3))
	t.p("coral").teleport(u.star(0).lerp(u.star(1), 0.5) + Vector3(0, 0.05, 0))
	await t.until(func(): return u._t > u.start() - 0.1, 5.0)
	t.check("nobody is hurt while it is only a warning", lv.hearts.orange == 3 and lv.hearts.coral == 3)
	await t.until(func(): return b.state.mode == "back", 6.0)
	t.check("whoever stays on the red line is hit, the friend too, once each", lv.hearts.orange == 2 and lv.hearts.coral == 2, str(lv.hearts))
	t.check("the drawing stays", b.state.lines[0] == [0, 1])
	await t.until(func(): return b.state.mode == "live", 3.0)
	await _step(t, "orange", 2)
	b.state.due = lv.clock
	b.state.last = "coral"
	await t.until(func(): return b.state.mode == "hunt", 1.0)
	await _step(t, "orange", 5)
	t.check("one can draw on while she runs, and what is new is not red", b.state.lines[0] == [0, 1, 2, 5] and b.state.way == [0, 1, 2], str(b.state.lines))
	t.p("orange").hurt_left = 0.0
	t.p("coral").teleport(Vector3(82, 1.05, 5.5))
	t.p("orange").teleport(Vector3(62, 1.05, 5.5))
	await t.until(func(): return b.state.mode == "back", 8.0)
	t.check("beside the red line nothing happens", lv.hearts.orange == 2 and lv.hearts.coral == 2, str(lv.hearts))
	await t.until(func(): return b.state.mode == "live", 3.0)
	# a dead end
	b.state.due = -1.0
	b.state.lines = [[0, 1, 2, 5], []] # Orange goes on to E and is stuck there; Coral begins at C, where nothing is left
	b.changed({}, true)
	await _step(t, "orange", 4)
	t.check("the line of Orange ends: no link leads on", u.rules.ended(u.now, "orange") and b.state.mode == "live", b.task("orange"))
	await _step(t, "coral", 5)
	await _step(t, "coral", 6)
	t.check("the friend can still go on", b.state.mode == "live" and b.state.lines[1] == [5, 6])
	await _step(t, "coral", 1)
	await t.wait(0.1)
	t.check("the last link: she is caught", b.state.mode == "caught" and u.rules.won(u.now), "%s %s" % [b.state.mode, b.state.lines])
	# too slow at the moon
	await t.until(func(): return b.state.mode == "sit", 5.0)
	await t.wait(0.5)
	var at: Vector3 = (lv.parts.boss_gold as Node3D).global_position
	t.check("the moon hangs low, in front of her", u.rig.gold_at().y < 3.4 and at.z > 2.0 and b.helpless(), "%s, hand at %s" % [u.rig.gold_at().snappedf(0.1), at.snappedf(0.1)])
	t.p("orange").teleport(at + Vector3(-0.9, 0.05, 0.7))
	await t.wait(0.1)
	t.check("the button says so", lv.use_label("orange") == "TOUCH", lv.use_label("orange"))
	lv._use("orange", "boss_gold", true, t.p("orange").global_position)
	await t.wait(0.1)
	lv._use("orange", "boss_gold", true, t.p("orange").global_position)
	await t.wait(0.1)
	t.check("one of them alone is not enough, also with two touches", b.state.mode == "sit" and b.state.hp == 3 and b.state.got == "orange" and lv.parts.boss_gold.prompt("orange") == "" and lv.parts.boss_gold.prompt("coral") == "TOUCH")
	await t.until(func(): return b.state.mode != "sit", 12.0)
	t.check("too slow: she shakes it off, a failed try, no heart lost", b.state.mode == "free" and b.state.hp == 3 and b.state.fails == 1 and lv.hearts.orange == 2)
	await t.until(func(): return b.state.mode == "live", 8.0)
	t.check("the same picture comes again, empty", b.state.pic == u.pics[0] and b.state.lines == [[], []])
	# two lines that can't work out
	u.pics[0] = ["AB", "GH"]
	lv.set_state("boss", {"pic": ["AB", "GH"], "due": -1.0})
	for v: int in [2, 1, 6, 5, 4]: # Orange begins where the links are even
		await _step(t, "orange", v)
		b.state.due = -1.0
	t.check("a bad beginning is only seen at the end", b.state.mode == "live" and u.rules.ended(u.now, "orange") and not u.rules.can_win(u.now))
	await _step(t, "coral", 0)
	b.state.due = -1.0
	await _step(t, "coral", 1)
	await t.wait(0.1)
	t.check("neither can go on, and a link is left: stuck", b.state.mode == "laugh" and b.state.why == "left" and b.state.fails == 2, b.task("orange"))
	t.check("a wrong try costs no heart", lv.hearts.orange == 2 and lv.hearts.coral == 2)
	t.p("orange").teleport(Ursa.MID + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	t.p("orange").teleport(u.star(0) + Vector3(0, 0.05, 0)) # she comes to a star while the bear still laughs
	await t.until(func(): return b.state.mode == "live", 8.0)
	t.check("then it begins anew", b.state.lines[1] == [])
	await t.wait(0.8)
	t.check("whoever already stands on a star when the drawing begins has begun", b.state.lines == [[0], []], str(b.state.lines))
	# round one is won
	lv.set_state("boss", {"pic": ["AB", "GH"], "due": -1.0})
	for q: Array in [["orange", 0], ["coral", 4], ["orange", 1], ["coral", 5], ["orange", 2], ["coral", 6], ["orange", 5], ["coral", 1]]:
		await _step(t, q[0], q[1])
		b.state.due = -1.0
	await t.until(func(): return b.state.mode == "sit" and u._t > 0.4, 6.0)
	for w: String in ["coral", "orange"]:
		t.p(w).teleport((lv.parts.boss_gold as Node3D).global_position + Vector3(0.9 if w == "coral" else -0.9, 0.05, 0.7))
		await t.wait(0.05)
		lv._use(w, "boss_gold", true, t.p(w).global_position)
		await t.wait(0.1)
	t.check("both touch the moon: round one is won", b.state.mode == "hit" and b.state.hp == 2 and b.state.fails == 0)
	await t.until(func(): return b.state.mode == "live", 8.0)
	t.check("round two: eight links, and no golden stars", u.rules.cfg.links.size() == 8 and not u.marked())
	lv.set_state("boss", {"fails": 2})
	t.check("after two failed tries they are golden again", u.marked())
	var pace := u.start()
	lv.set_state("boss", {"fails": 3})
	t.check("and with every one she gets slower", u.start() > pace and u.ease_() > 1.2)
	b.host_step(0.0)
	u._show()
	await t.wait(0.1)
	t.check("after three the picture gets smaller", u.rules.cfg.links.size() == 6)
	await _ways(t)


static func _far(p: Player) -> float: return Vector2(p.global_position.x - Ursa.MID.x, p.global_position.z - Ursa.MID.z).length()


## Comes from outside onto a star and stays there for a moment.
static func _step(t: Node, who: String, v: int) -> void:
	var at: Vector3 = (t.b as Ursa).star(v)
	t.p(who).hurt_left = 0.0
	t.p(who).teleport(at + (Ursa.MID - at).normalized() * 1.5 + Vector3(0, 0.05, 0))
	await t.wait(0.1)
	t.p(who).teleport(at + Vector3(0, 0.05, 0))
	await t.wait(0.72)


## Runs straight over it at full speed.
static func _cross(t: Node, who: String, v: int) -> void:
	var at: Vector3 = (t.b as Ursa).star(v)
	t.p(who).teleport(at + Vector3(-2.0, 0.05, 0))
	t.p(who).move = Vector2(1, 0)
	await t.wait(0.9)
	t.p(who).move = Vector2.ZERO
	await t.wait(0.2)


## Every picture there is: four stars with an odd number, no way for one line, a way for two.
static func _logic(t: Node) -> void:
	var n := 0
	var odd := 0
	var alone := 0
	var both := 0
	var even := 0
	var clear := 0
	for k in 3:
		for l: String in TwoLines.WINGS[k]:
			for r: String in TwoLines.WINGS[k]:
				var p := TwoLines.of(l, r)
				n += 1
				odd += 1 if range(8).filter(func(v): return p.open(0, v) % 2 == 1).size() == 4 and p.cfg.links.size() == 4 + 2 * (k + 1) else 0
				alone += 1 if p.solve(p.start(), 60000, range(8, 16)) == [-1] and p.solve(p.start(), 60000, range(8)) == [-1] else 0
				both += 1 if p.won(p.walk(p.start(), p.solve(p.start()))) else 0
				var best := 99
				for a in 8:
					for b in 8:
						if a != b and p.open(0, a) > 0 and p.open(0, b) > 0:
							var w := p.share([a, b, 0, 0])
							if not w.is_empty():
								best = mini(best, absi(w[0].size() - w[1].size()))
				even += 1 if best <= 2 else 0
				clear += 1 if p.cfg.links.all(func(e): return Geometry2D.get_closest_point_to_segment(Vector2.ZERO, TwoLines.AT[e[0]], TwoLines.AT[e[1]]).length() > 3.3 and range(8).all(func(v): return v in e or (TwoLines.AT[v] as Vector2).distance_to(Geometry2D.get_closest_point_to_segment(TwoLines.AT[v], TwoLines.AT[e[0]], TwoLines.AT[e[1]])) > 1.6)) else 0
	t.check("all %d pictures: four odd stars" % n, odd == n)
	t.check("in none of them one line alone is enough, whoever draws it", alone == n)
	t.check("two lines can draw every one", both == n)
	t.check("and both have about the same to do", even == n)
	t.check("no link comes close to her or to another star", clear == n)
	var g := RandomNumberGenerator.new()
	g.seed = 3
	var same := 0
	for i in 60: # the quick answer against trying everything
		var p: TwoLines = TwoLines.sized(g.randi_range(1, 2)).make(g.randi())
		var s := p.start()
		for j in g.randi_range(1, 7):
			var o := range(16).filter(func(m): return not p.step(s, m).is_empty())
			if not o.is_empty():
				s = p.step(s, o[g.randi_range(0, o.size() - 1)])
		same += 1 if p.won(s) or p.can_win(s) == (p.solve(s, 60000, [99]) != [-1]) else 0
	t.check("the quick look whether it can still work out is right", same == 60, "%d of 60" % same)


## Runs along two links after each other, for all there are: her body stays in the room and close to
## the red line.
static func _ways(t: Node) -> void:
	var u := t.b as Ursa
	var all := []
	for w: String in ["AB", "BC", "CD", "DE", "EF", "FG", "GH", "AH", "BG", "CF", "AG", "BH", "DF", "CE"]:
		all.append([w.unicode_at(0) - 65, w.unicode_at(1) - 65])
	var out := 0
	var far := 0.0
	var worst := ""
	var n := 0
	var quick := 0.0
	var long := 0.0
	for e: Array in all:
		for f: Array in all:
			for way: Array in [[e[0], e[1], f[1]] if e[1] == f[0] else [], [e[0], e[1], f[0]] if e[1] == f[1] else [], [e[1], e[0], f[1]] if e[0] == f[0] else [], [e[1], e[0], f[0]] if e[0] == f[1] else []]:
				if way.is_empty() or way[0] == way[2]:
					continue
				n += 1
				u._lay_way(way)
				var dir := u._way_at(1.0)
				u._to_yaw = atan2(dir.x, dir.y)
				var was := Ursa.MID
				for i in int(u.run_time() * 60.0) + 12:
					u._gallop(i / 60.0, 1.0 / 60.0)
					quick = maxf(quick, u.spot.distance_to(was) * 60.0)
					was = u.spot
					for q: Vector2 in Ursa.EDGE:
						var at := Vector2(u.spot.x, u.spot.z) + (q * Ursa.SIZE).rotated(-u._to_yaw)
						if at.y < -7.9 or at.y > 7.0 or at.x < 59.6 or at.x > 83.3:
							out += 1
							worst = str(way) + str(at.snappedf(0.1))
					var off := 99.0
					var from := Vector2.ZERO
					for v: int in way:
						off = minf(off, Vector2(u.spot.x - Ursa.MID.x, u.spot.z - Ursa.MID.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(u.spot.x - Ursa.MID.x, u.spot.z - Ursa.MID.z), from, TwoLines.AT[v])))
						from = TwoLines.AT[v]
					far = maxf(far, off)
				long = maxf(long, u.run_time())
	t.check("%d ways along two links: she stays in the room" % n, out == 0, "%d times outside, %s" % [out, worst])
	t.check("and her middle stays on the red line", far < Ursa.HALF, "%.2f m from its middle at most" % far)
	t.check("without a jump, and not for too long", quick < Ursa.SPEED[2] * 1.4 and long < 5.5, "%.1f m/s at most, %.1f s at most" % [quick, long])
	u.state.way = []
	u.spot = Ursa.MID
	await _round_her(t)


## When she sleeps in the middle, the companion walks round her and not into her.
static func _round_her(t: Node) -> void:
	var lv: Level = t.lv
	lv.set_ai("coral")
	await t.until(func(): return lv.companion._ready_to_walk, 20.0)
	var least := []
	for mode: String in ["asleep", "still"]:
		lv.set_state("pack_boss", {"on": true, "done": mode == "asleep"})
		lv.set_state("boss", {"mode": mode, "hp": 0 if mode == "asleep" else 3})
		await t.wait(0.4)
		var c := lv.companion
		var near := 99.0
		for q: Vector2 in c.nav.get_point_path(c._cell(61.0, -0.8), c._cell(83.0, -0.8)):
			near = minf(near, q.distance_to(Vector2(Ursa.MID.x, Ursa.MID.z)))
		least.append(near)
	t.check("the companion knows the way round the sleeping bear, and straight on when she is gone", least[0] > 2.2 and least[1] < 1.0, "%.1f m and %.1f m from the middle" % least)
	lv.set_ai("")
