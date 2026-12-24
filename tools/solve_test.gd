extends SceneTree
## Checks every stored wall and ground puzzle in the game's own rules: it can be
## solved in the length the generator found, and never without either tool.
## godot --headless -s tools/solve_test.gd -- <part 0..3 | all> [--broken]
## --broken is the control run: it damages the layouts, so most must fail.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var part := -1 if a[0] == "all" else int(a[0])
	var broken := a.has("--broken")
	var bad := 0
	var n := 0
	var k := 0
	for kind: String in Walls.DATA:
		k += 1
		if part >= 0 and k % 4 != part:
			continue
		var name := kind.left(-1)
		var most := 0
		var slow := 0.0
		var lens := []
		for row: Dictionary in Walls.DATA[kind]:
			n += 1
			var t := Time.get_ticks_usec()
			var why := ""
			if name in Climb.RULES:
				why = _wall(name, row.duplicate(true), broken)
				lens.append(int(row.n))
			else:
				why = _ground(name, row.duplicate(true), broken)
				lens.append(int(row.L))
			slow = maxf(slow, (Time.get_ticks_usec() - t) / 1e6)
			if why != "":
				bad += 1
				if bad <= 4 and not broken:
					print("BAD ", kind, " ", row, ": ", why)
		lens.sort()
		print("SOLVED %-8s %2d layouts, %d to %d moves, slowest %.2fs" % [kind, lens.size(), lens[0], lens[-1], slow])
	print("SOLVE-TEST part %s: %d layouts, %d bad" % [a[0], n, bad])
	quit()


func _wall(rule: String, row: Dictionary, broken: bool) -> String:
	if broken: # take the lowest row of holds away
		row.r = ".......".repeat(1) + (row.r as String).substr(7)
	var c := Climb.from(rule, row)
	var p := c.solve(c.start())
	if p.size() != int(row.n) or p == [-1]:
		return "needs %s moves, not %s" % [p.size() if p != [-1] else -1, row.n]
	var s := c.start()
	for m: int in p:
		s = c.step(s, m)
		if s.is_empty():
			return "the way up breaks"
	if not c.won(s):
		return "does not end on the ledge"
	for w in 2: # without the tool of one explorer
		if _reaches(c, range(8 + w * 4, 12 + w * 4)):
			return "can be done without the tool of " + ["orange", "coral"][w]
	return ""


func _reaches(c: Climb, banned: Array) -> bool:
	var seen := {Climb.pack(c.start()): true}
	var queue := [Climb.pack(c.start())]
	while not queue.is_empty():
		var s: int = queue.pop_back()
		if c.won(Climb.unpack(s)):
			return true
		for m in 18:
			if not banned.has(m):
				var r := c.move(s, m)
				if r >= 0 and not seen.has(r):
					seen[r] = true
					queue.append(r)
	return false


func _ground(name: String, row: Dictionary, broken: bool) -> String:
	var g: Logic = {"run": Gearplay.Run, "heavy": Gearplay.Heavy, "totem": Gearplay.Totem, "nuts": Gearplay.Nuts, "frost": Gearplay.Frost}[name].from(row)
	if broken:
		match name:
			"run": g.cfg.o = 0; g.cfg.c = 0
			"heavy": g.cfg.goal = g.cfg.posts[0]
			"totem": g.cfg.first[0] = 9
			"nuts": g.cfg.t[0][0] = 9
			"frost": g.cfg.goal[0] = 5
	var p := g.solve(g.start())
	if p == [-1]:
		return "no way"
	if name != "frost" and p.size() != int(row.L):
		return "needs %d moves, not %s" % [p.size(), row.L]
	var s := g.start()
	for m: int in p:
		s = g.step(s, m)
		if s.is_empty():
			return "the plan breaks"
	if not g.won(s):
		return "the plan does not win"
	var t := g.turns(p)
	if mini(t.x, t.y) < 1:
		return "one explorer does everything"
	if name == "frost": # freezing alone gives only whole lines of ice
		var own := {}
		for l in int(row.w) + int(row.h):
			var line: Array = g.cells(l)
			if line.all(func(c): return g.cfg.goal[c] == 1):
				for c: int in line:
					own[c] = true
		if range(g.cfg.goal.size()).all(func(c): return g.cfg.goal[c] == 0 or own.has(c)):
			return "can be done without orange"
	if name in ["run", "heavy", "totem", "nuts"]:
		for who: String in ["orange", "coral"]:
			if g.solve(g.start(), 60000, range(g.moves()).filter(func(m): return g.who(m) == who)) != [-1]:
				return "can be done without " + who
	return ""
