extends Node
## Pictures of Season Shore: every round solved move by move, and the end.
## godot --path . --position 3000,3000 --resolution 1280x720 res://tools/year_view.tscn -- <folder> [1 2 3 end] [--seed 7] [--few]

var lv: SeasonShore
var out := ""
var n := 0
var few := false


func _ready() -> void:
	Settings.keep = false
	var a := OS.get_cmdline_user_args()
	out = a[0]
	few = a.has("--few")
	lv = SeasonShore.new()
	lv.world_seed = int(a[a.find("--seed") + 1]) if a.has("--seed") else 7
	lv.offline = true
	add_child(lv)
	await wait(1.0)
	for part: String in ["1", "2", "3", "end"]:
		if a.size() > 1 and not part in a.slice(1):
			continue
		if part == "end":
			await end()
		else:
			await lake(int(part) - 1)
	get_tree().quit()


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func snap(what: String) -> void:
	n += 1
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, what])


func lake(k: int) -> void:
	lv.stage = k
	for w: String in lv.crew():
		lv.players[w].teleport(lv.spawn(k, w))
	lv.year.turn(lv.field(k).state.s[4], Vector3.ZERO, true)
	lv.eye.snap()
	await wait(0.8)
	var m := lv.field(k)
	while not m.solved():
		var r: int = m.state.round
		for w in 4:
			lv.players[lv.crew()[w]].teleport(m.global_position + YearField.corner(0, w) + Vector3(0, 0.05, 0))
		await wait(1.4)
		snap("%d_%d" % [k + 1, r + 1])
		var step := 0
		for mv: int in m.y().solve(m.state.s):
			var who: String = m.y().who(mv)
			step += 1
			var was: Array = m.state.s.duplicate()
			if mv >= 8:
				lv.players[who].teleport(m.part_for(mv).global_position + Vector3(0, 0.05, 0))
				await wait(0.35)
			else:
				var q := m.part_for(mv) as Knob
				var near: Vector3 = q.global_position - lv.players[who].global_position # close enough to reach it
				if near.length() > q.reach - 0.2:
					lv.players[who].teleport(lv.players[who].global_position + near.normalized() * (near.length() - q.reach + 0.3))
					await wait(0.2)
				lv._use(who, q.id, true, lv.players[who].global_position)
				await wait(0.55)
				if not few or step < 6:
					snap("%d_%d_ring%d" % [k + 1, r + 1, step])
				await wait(1.3)
				if not few or step < 6:
					snap("%d_%d_there%d" % [k + 1, r + 1, step])
			if m.state.s == was:
				print("NOTHING HAPPENED round %d step %d move %d by %s: %s prompt '%s'" % [r + 1, step, mv, who, m.state, (m.part_for(mv) as Knob).prompt(who)])
		await wait(1.2)
		snap("%d_%d_home" % [k + 1, r + 1])
		while not m.solved() and m.state.round == r:
			await get_tree().physics_frame
	await wait(0.6)
	snap("%d_solved" % [k + 1])


func end() -> void:
	lv.stage = 2
	lv.solve_now("year3")
	for w: String in lv.crew():
		lv.players[w].teleport(Vector3(108.4, 1.1, lv.crew().find(w) - 1.5))
	lv.eye.snap()
	await wait(0.6)
	lv.finish()
	for i in 9:
		await wait(0.9)
		snap("end%d" % i)
