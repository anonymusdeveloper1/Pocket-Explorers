extends Node
## Pictures of Midnight Meadow: every round, wrong and right, riding on shoulders, gliding, and the sunrise.
## godot --path . --position 3000,3000 --resolution 1280x720 res://tools/meadow_view.tscn -- <folder> [garden shadows beams end]

var lv: Meadow
var out := ""
var only: PackedStringArray = []
var n := 0


func _ready() -> void:
	Settings.keep = false
	var a := OS.get_cmdline_user_args()
	out = a[0]
	only = a.slice(1)
	lv = Meadow.new()
	lv.world_seed = 7
	lv.offline = true
	add_child(lv)
	await wait(1.0)
	for part: String in ["garden", "shadows", "beams", "end"]:
		if only.is_empty() or part in only:
			await call(part)
	get_tree().quit()


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func snap(what: String) -> void:
	n += 1
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, what])


func begin(k: int) -> void:
	lv.stage = k
	for w: String in lv.crew():
		lv.players[w].teleport(lv.spawn(k, w))
	lv.night.want = Meadow.DARK[k]
	lv.night.jump()
	lv.eye.snap()
	await wait(0.7)


## Everybody goes where the answer wants them, one after the other.
func field(m: SpotField, name_: String) -> void:
	while not m.solved():
		var r: int = m.state.round
		await wait(1.4)
		snap("%s_%d" % [name_, r + 1])
		for mv: int in m.logic().solve(m.state.s):
			var who: String = m.logic().who(mv)
			var to: int = mv % m.l().span()
			if to < m.l().many():
				lv.players[who].teleport(m.global_position + m.at(to) + Vector3(0, 0.05, 0))
				await wait(0.7)
			else:
				m.press(who, mv)
				await wait(0.4)
				snap("%s_%d_up" % [name_, r + 1])
				await wait(0.7)
			snap("%s_%d_%s" % [name_, r + 1, who])
		await wait(0.9)
		snap("%s_%d_right" % [name_, r + 1])
		while not m.solved() and m.state.round == r:
			await get_tree().physics_frame
		await wait(0.4)
	await wait(0.8)
	snap(name_ + "_over")


func garden() -> void:
	await begin(0)
	snap("garden_start")
	await field(lv.parts.garden, "garden")


func shadows() -> void:
	await begin(1)
	await field(lv.parts.shadows, "shadows")


func beams() -> void:
	await begin(2)
	for id: String in ["beam1", "beam2"]:
		var m: BeamField = lv.parts[id]
		for w: String in lv.crew():
			lv.players[w].teleport(m.home(w))
		await wait(1.6)
		snap(id)
		var i := 0
		for mv: int in m.logic().solve(m.state.s):
			var who: String = m.logic().who(mv)
			lv.active = who if i < 2 else lv.active
			var p := m.part_for(mv)
			lv.players[who].teleport(p.global_position)
			await wait(0.35)
			lv._use(who, p.id, true, p.global_position)
			await wait(0.75)
			i += 1
			if i < 6:
				snap("%s_glide%d" % [id, i])
			await wait(1.1)
			if i < 6 or i % 4 == 0:
				snap("%s_there%d" % [id, i])
		await wait(1.0)
		snap(id + "_over")


func end() -> void:
	lv.stage = 2
	for w: String in lv.crew():
		lv.players[w].teleport(Vector3(122.4, 1.1, lv.crew().find(w) - 1.5))
	lv.night.want = 1.0
	lv.night.jump()
	lv.eye.snap()
	await wait(0.6)
	lv.finish()
	for i in 6:
		await wait(0.8)
		snap("end%d" % i)
