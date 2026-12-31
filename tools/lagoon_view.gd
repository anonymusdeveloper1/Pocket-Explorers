extends Node
## Pictures of Lily Lagoon: getting on, every move of the frog, the leaf, and the pike that bites.
## godot --path . --position 3000,3000 --resolution 1280x720 res://tools/lagoon_view.tscn -- <folder> [names...]

var lv: Lagoon
var out := ""
var only: PackedStringArray = []
var n := 0


func _ready() -> void:
	Settings.keep = false
	var a := OS.get_cmdline_user_args()
	out = a[0]
	only = a.slice(1)
	lv = Lagoon.new()
	lv.world_seed = 7
	lv.offline = true
	add_child(lv)
	await wait(1.0)
	for part: String in ["frog", "leaf", "pike"]: # only the parts that are asked for
		if only.is_empty() or Array(only).any(func(w): return w.begins_with(part)):
			if part == "leaf":
				await leaf()
			else:
				await ponds(part, 0 if part == "frog" else 2)
	get_tree().quit()


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func snap(what: String) -> void:
	n += 1
	if only.is_empty() or Array(only).any(func(w): return what.begins_with(w)):
		get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, what])


func ponds(id: String, k: int) -> void:
	lv.stage = k
	for w: String in lv.crew():
		lv.players[w].teleport(lv.spawn(k, w))
	lv.eye.snap()
	await wait(0.6)
	snap(id + "_shore")
	var m: FrogPond = lv.parts[id]
	for i in 4:
		lv.players[lv.crew()[i]].teleport(m.saddles[i].global_position)
	await wait(0.8)
	snap(id + "_stones")
	for s in m.saddles:
		lv._use(s.only, s.id, true, s.global_position)
	await wait(0.25)
	snap(id + "_getting_on")
	await wait(1.4)
	snap(id + "_riding")
	var seen := {}
	while not m.solved():
		if not seen.has("round%d" % m.state.round):
			seen["round%d" % m.state.round] = true
			await wait(1.4)
			snap("%s_round%d" % [id, m.state.round + 1])
			if m.l().pike and not seen.has("bite"):
				seen.bite = true
				for mv: int in _into_its_mouth(m.l()):
					m.press(lv.crew()[mv], mv)
					for z in 7:
						await wait(0.36)
						snap(id + "_bite")
					while m.busy > 0.0:
						await get_tree().physics_frame
		var way := m.logic().solve(m.state.s)
		var mv: int = way[0]
		var what: String = Saddle.WORDS[mv].to_lower() + ("_log" if mv == 3 and m.l().lick(m.state.s)[0] == "log" else "")
		m.press(lv.crew()[mv], mv)
		if not seen.has(what):
			seen[what] = true
			for q: float in [0.22, 0.22, 0.24]:
				await wait(q)
				snap("%s_%s" % [id, what])
		while m.busy > 0.0:
			await get_tree().physics_frame
		await wait(0.35)
	await wait(1.0)
	snap(id + "_far_shore")
	await wait(1.6)
	snap(id + "_off")


## The shortest way to be bitten.
func _into_its_mouth(l: LagoonLogic.Frog) -> Array:
	var ways := {l.start(): []}
	var queue := [l.start()]
	while not queue.is_empty():
		var s: Array = queue.pop_front()
		for m in 4:
			var t := l.tried(s, m)
			if l.bitten(t):
				return ways[s] + [m]
			if not t.is_empty() and not ways.has(t) and not l.won(t):
				ways[t] = ways[s] + [m]
				queue.append(t)
	return []


func leaf() -> void:
	lv.stage = 1
	var m: LeafFloor = lv.parts.leaf
	for i in 4:
		lv.players[lv.crew()[i]].teleport(m.global_position + Vector3(-6.7, 1.05, -1.8 + i * 1.2))
	lv.eye.snap()
	await wait(1.0)
	snap("leaf")
	while not m.solved():
		var r: int = m.state.round
		var way := m.logic().solve(m.state.s)
		for q in way.size():
			m.press(m.logic().who(way[q]), way[q])
			await wait(0.9)
			snap("leaf_%d_%d" % [r + 1, q + 1])
		await wait(0.6)
		snap("leaf_%d_level" % (r + 1))
		while not m.solved() and m.state.round == r:
			await get_tree().physics_frame
		await wait(0.5)
		snap("leaf_%d_off" % (r + 1))
		await wait(0.6)
