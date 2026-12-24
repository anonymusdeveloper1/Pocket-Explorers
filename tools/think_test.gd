extends Node
## How long the companion thinks, and whether it still finds a way, after a player
## has made random moves. godot --headless --path . res://tools/think_test.tscn -- [walks per layout]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var walks := int(a[0]) if a.size() > 0 else 6
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var kinds := {
		"slide": Puzzles.Slide, "stacks": Puzzles.Stacks, "gears": Puzzles.Gears, "mirrors": Puzzles.Mirrors, "jugs": Puzzles.Jugs,
		"canals": Puzzles.Canals, "tiles": Puzzles.Tiles, "carts": Puzzles.Carts}
	var list := []
	for k: String in kinds:
		for i in 3:
			list.append([k, (kinds[k] as Script).new().make(Bank.SEEDS[k][i * 7])])
	for w: String in ["mine", "observatory", "grove", "cliff", "falls", "clockwork", "tree", "giant"]:
		var lv: Level = {"mine": Mine, "observatory": Observatory, "grove": Grove, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant}[w].new()
		lv.world_seed = 3
		lv.offline = true
		add_child(lv)
		for p: Part in lv.parts.values():
			if p is Machine and not p is Machines2.StoneField:
				for r in p.rounds.size():
					list.append(["%s %s %d" % [w, p.id, r + 1], p.rounds[r]])
	for e: Array in list:
		var l: Logic = e[1]
		var worst := 0.0
		var dead := 0
		var n := 0
		for k in walks:
			var s := l.start()
			for step in rng.randi_range(2, 14):
				var can := range(l.moves()).filter(func(m): return not l.step(s, m).is_empty() and l.who(m) != "")
				if can.is_empty() or l.won(s):
					break
				s = l.step(s, can[rng.randi() % can.size()])
			if l.won(s):
				continue
			var t := Time.get_ticks_usec()
			var way := l.solve(s)
			worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
			n += 1
			dead += 1 if way == [-1] else 0
		print("THINK %-26s worst %7.1f ms, no way from %d of %d" % [e[0], worst, dead, n])
	get_tree().quit()
