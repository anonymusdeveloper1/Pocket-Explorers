extends SceneTree
## Looks for good layouts of the puzzles for four and prints them for TeamLogic.SEEDS, LagoonLogic.SEEDS, MeadowLogic.SEEDS, TossLogic.SEEDS and YearLogic.SEEDS.
## godot --headless --path . -s tools/make_team.gd [-- names...]     e.g. frog1 leaf3. Several can run at the same time.

func _init() -> void:
	var kinds := {
		"lamps1": [func(): return TeamLogic.Lamps.sized(3, 3, 4), 4, 4], "lamps2": [func(): return TeamLogic.Lamps.sized(4, 3, 6), 6, 6], "lamps3": [func(): return TeamLogic.Lamps.sized(4, 4, 8), 8, 8],
		"roll1": [func(): return TeamLogic.Stones.sized(6, 5, 5), 4, 5], "roll2": [func(): return TeamLogic.Stones.sized(7, 6, 7, 1), 6, 8], "roll3": [func(): return TeamLogic.Stones.sized(8, 6, 8, 2), 8, 12],
		"twin1": [func(): return TeamLogic.Stones.sized(6, 6, 6, 0, 2), 5, 7], "twin2": [func(): return TeamLogic.Stones.sized(7, 6, 7, 0, 2), 8, 11],
		"frog1": [func(): return LagoonLogic.Frog.sized(6, 4, 9, 1, 1), 7, 9], "frog2": [func(): return LagoonLogic.Frog.sized(6, 5, 10, 2, 2), 10, 12],
		"frog3": [func(): return LagoonLogic.Frog.sized(6, 5, 7, 2, 1, 1), 10, 15], "frog4": [func(): return LagoonLogic.Frog.sized(6, 5, 9, 2, 2, 0, true), 11, 17], "frog5": [func(): return LagoonLogic.Frog.sized(6, 5, 7, 1, 1, 1, true), 12, 18],
		"leaf1": [func(): return LagoonLogic.Leaf.shaped("line", 1, 3), 4, 4], "leaf2": [func(): return LagoonLogic.Leaf.shaped("cross", 2, 2), 4, 4], "leaf3": [func(): return LagoonLogic.Leaf.shaped("ring", 3, 2), 4, 4],
		"garden1": [func(): return MeadowLogic.Garden.sized(6, 4, 4, 4, 3, 0, 8), 4, 4], "garden2": [func(): return MeadowLogic.Garden.sized(7, 4, 5, 5, 3, 1, 4), 4, 4], "garden3": [func(): return MeadowLogic.Garden.sized(7, 5, 6, 7, 4, 2, 2), 4, 4],
		"shadow1": [func(): return MeadowLogic.Shadows.sized(4, 3, 3), 4, 4], "shadow2": [func(): return MeadowLogic.Shadows.sized(5, 3, 3, 1), 4, 4], "shadow3": [func(): return MeadowLogic.Shadows.sized(5, 3, 4, 2), 4, 4],
		"toss1": [func(): return TossLogic.sized(6, 4, 1, 0, 2, 5, 3), 8, 40], "toss2": [func(): return TossLogic.sized(7, 5, 1, 0, 3, 8, 2), 25, 90],
		"toss3": [func(): return TossLogic.sized(7, 5, 1, 1, 3, 8, 2), 30, 100], "toss4": [func(): return TossLogic.sized(7, 5, 1, 2, 3, 9, 2), 45, 140],
		"toss5": [func(): return TossLogic.sized(7, 5, 1, 2, 3, 8, 2, true), 30, 140], "toss6": [func(): return TossLogic.sized(7, 5, 2, 2, 3, 8, 6, true), 200, 4000],
		"year1": [func(): return YearLogic.sized(6, 1), 4, 4], "year2": [func(): return YearLogic.sized(7, 2), 5, 6], "year3": [func(): return YearLogic.sized(8, 2, 2), 5, 7],
		"year4": [func(): return YearLogic.sized(9, 2, 3), 7, 9], "year5": [func(): return YearLogic.sized(8, 2, 0, 3), 5, 7], "year6": [func(): return YearLogic.sized(9, 2, 2, 3), 6, 10],
		"beams1": [func(): return MeadowLogic.Beams.sized(1, 2, 5), 5, 12], "beams2": [func(): return MeadowLogic.Beams.sized(2, 2, 8), 10, 18],
	}
	var only := OS.get_cmdline_user_args()
	var first := 0 # names... --from 5000: begins there, so several can look for the same kind
	if only.has("--from"):
		first = int(only[only.find("--from") + 1])
		only = only.slice(0, only.find("--from"))
	for k: String in kinds:
		if not only.is_empty() and not k in only:
			continue
		var out := []
		var lengths := {}
		var s := first
		var t := Time.get_ticks_msec()
		while out.size() < 40 and Time.get_ticks_msec() - t < (9000 if only.is_empty() else 55000):
			s += 1
			var l: Logic = (kinds[k][0].call() as Logic).make(s)
			var n := l.grade()
			if n >= kinds[k][1] and n <= kinds[k][2] and TeamLogic.needs_all(l):
				out.append(s)
				lengths[n] = lengths.get(n, 0) + 1
		print("	\"%s\": %s," % [k, out], "   ## tried ", s, " pushes ", lengths)
	quit()
