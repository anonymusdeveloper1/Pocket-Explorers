extends Node
## Pictures of Penguin Pass: every round thrown home, wrong ways too, and the end.
## godot --path . --position 3000,3000 --resolution 1280x720 res://tools/toss_view.tscn -- <folder> [1 2 3 end]

var lv: PenguinPass
var out := ""
var n := 0


func _ready() -> void:
	Settings.keep = false
	var a := OS.get_cmdline_user_args()
	out = a[0]
	lv = PenguinPass.new()
	lv.world_seed = 7
	lv.offline = true
	add_child(lv)
	await wait(1.0)
	for part: String in ["1", "2", "3", "end"]:
		if a.size() > 1 and not part in a.slice(1):
			continue
		if part == "end":
			await end()
		else:
			await field(int(part) - 1)
	get_tree().quit()


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func snap(what: String) -> void:
	n += 1
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, what])


func field(k: int) -> void:
	lv.stage = k
	for w: String in lv.crew():
		lv.players[w].teleport(lv.spawn(k, w))
	lv.night.want = PenguinPass.DARK[k]
	lv.night.jump()
	lv.eye.snap()
	await wait(0.8)
	var m: TossField = lv.parts[PenguinPass.IDS[k]]
	while not m.solved():
		var r: int = m.state.round
		await wait(1.0)
		snap("%d_%d" % [k + 1, r + 1])
		var step := 0
		for mv: int in m.logic().solve(m.state.s):
			var who: String = m.logic().who(mv)
			step += 1
			if mv < 4:
				lv.players[who].teleport(m.mound.global_position + Vector3(0, 0.05, 1.2))
				await wait(0.3)
				lv._use(who, m.mound.id, true, lv.players[who].global_position)
				await wait(0.9)
				snap("%d_%d_grab" % [k + 1, r + 1])
				continue
			var d: int = (mv - 8) / 4 % 4
			if r == 0 and step == 2: # first a wrong way
				lv._change(who, m.id, TossField.TURN + (d + 2) % 4)
				await wait(0.5)
				snap("%d_%d_wrong" % [k + 1, r + 1])
			lv._change(who, m.id, TossField.TURN + d)
			await wait(0.4)
			var c := m.ring()
			if step == 2:
				snap("%d_%d_ring" % [k + 1, r + 1])
			if c != m.t().cfg.nest:
				lv.players[lv.crew()[(mv - 8) % 4]].teleport(m.stand_at(c) + Vector3(0, 0.05, 0))
				for w: String in lv.crew(): # nobody else may stand there
					if w != lv.crew()[(mv - 8) % 4] and not lv.players[w].seated() and m.cell_of(lv.players[w].global_position) == c:
						lv.players[w].teleport(m.asides[lv.crew().find(w)].global_position + Vector3(0, 0.05, 0))
			await wait(0.3)
			snap("%d_%d_ready%d" % [k + 1, r + 1, step])
			var at: int = m.state.s[0]
			lv._use(who, m.grips[lv.crew().find(who)].id, true, lv.players[who].global_position)
			await wait(0.32)
			snap("%d_%d_fly%d" % [k + 1, r + 1, step])
			while m.busy > 0.0 and not m.t().won(m.state.s):
				await get_tree().physics_frame
			if at == m.state.s[0]:
				print("NOT THROWN round %d step %d move %d by %s dir %d: %s state %s live %s ring %d busy %.2f" % [r + 1, step, mv, who, d, m.refusal(), m.state, m.live, c, m.busy])
		await wait(1.0)
		snap("%d_%d_home" % [k + 1, r + 1])
		while not m.solved() and m.state.round == r:
			await get_tree().physics_frame


func end() -> void:
	lv.stage = 2
	lv.solve_now("toss3")
	for w: String in lv.crew():
		lv.players[w].teleport(Vector3(100.4, 1.1, lv.crew().find(w) - 1.5))
	lv.night.want = PenguinPass.DARK[2]
	lv.night.jump()
	lv.eye.snap()
	await wait(0.6)
	lv.finish()
	for i in 6:
		await wait(0.8)
		snap("end%d" % i)
