extends SceneTree
## Looks for good layouts of the puzzles for four and prints them for TeamLogic.SEEDS.
## godot --headless --path . -s tools/make_team.gd

func _init() -> void:
	var kinds := {
		"lamps1": [func(): return TeamLogic.Lamps.sized(3, 3, 4), 4, 4], "lamps2": [func(): return TeamLogic.Lamps.sized(4, 3, 6), 6, 6], "lamps3": [func(): return TeamLogic.Lamps.sized(4, 4, 8), 8, 8],
		"roll1": [func(): return TeamLogic.Stones.sized(6, 5, 5), 4, 5], "roll2": [func(): return TeamLogic.Stones.sized(7, 6, 7, 1), 6, 8], "roll3": [func(): return TeamLogic.Stones.sized(8, 6, 8, 2), 8, 12],
		"twin1": [func(): return TeamLogic.Stones.sized(6, 6, 6, 0, 2), 5, 7], "twin2": [func(): return TeamLogic.Stones.sized(7, 6, 7, 0, 2), 8, 11],
	}
	for k: String in kinds:
		var out := []
		var lengths := {}
		var s := 0
		var t := Time.get_ticks_msec()
		while out.size() < 40 and Time.get_ticks_msec() - t < 9000:
			s += 1
			var l: Logic = (kinds[k][0].call() as Logic).make(s)
			var n := l.grade()
			if n >= kinds[k][1] and n <= kinds[k][2] and TeamLogic.needs_all(l):
				out.append(s)
				lengths[n] = lengths.get(n, 0) + 1
		print("	\"%s\": %s," % [k, out], "   ## tried ", s, " pushes ", lengths)
	quit()
