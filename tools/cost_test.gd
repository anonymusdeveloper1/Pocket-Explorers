extends Node
## How heavy is a fight? Two bots play it. In a window it prints draw calls and triangles. With --headless
## it prints how long the game's own scripts take for one picture, and with --why which scripts that is
## (each kind is switched off for a moment, and the difference counts). A phone is three to five times
## slower than this PC, so the middle should stay below 3 ms.
## godot --path . --resolution 1280x720 res://tools/cost_test.tscn -- <world> ... [--why] [--calm]
## --calm: the same place without a fight, to compare. --long 60: watch for a minute, to find hiccups.

class First extends Node:
	var t := 0
	var t2 := 0
	func _process(_d: float) -> void: t = Time.get_ticks_usec()
	func _physics_process(_d: float) -> void: t2 = Time.get_ticks_usec()


class Last extends Node:
	var first: First
	var pics: Array[float] = []
	var steps: Array[float] = []
	var boss: Boss
	var slow := []
	func _process(_d: float) -> void:
		pics.append((Time.get_ticks_usec() - first.t) / 1000.0)
		_note(pics[-1], "picture")
	func _physics_process(_d: float) -> void:
		steps.append((Time.get_ticks_usec() - first.t2) / 1000.0)
		_note(steps[-1], "step")
	func _note(ms: float, what: String) -> void: # a hiccup: what was he doing?
		if ms > 12.0 and is_instance_valid(boss):
			slow.append("%s %d ms at %s %.2f s" % [what, ms, boss.state.mode, boss._t])


var last: Last


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var why := a.has("--why")
	var calm := a.has("--calm")
	var head := DisplayServer.get_name() == "headless"
	var f := First.new()
	f.process_priority = -100000
	f.process_physics_priority = -100000
	add_child(f)
	last = Last.new()
	last.first = f
	last.process_priority = 100000
	last.process_physics_priority = 100000
	add_child(last)
	for w: String in a:
		if w.begins_with("--") or w.is_valid_float():
			continue
		var lv: Level = Cliff.new() if w == "cliff" else preload("res://tools/boss_test.gd").world_(w)
		lv.world_seed = 7
		lv.offline = true
		add_child(lv)
		var layer := CanvasLayer.new()
		add_child(layer)
		var hud := Hud.new(lv)
		layer.add_child(hud)
		await get_tree().create_timer(0.8).timeout
		var before := "%d / %dk" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0]
		if not calm:
			lv.skip_to_boss()
			lv.set_state("pack_boss", {"on": true, "wave": 0})
			var b: Boss = lv.parts.boss
			var pk: Pack = lv.parts.pack_boss
			bots.clear()
			for who: String in ["orange", "coral"]:
				if pk.start_at.size() == 2:
					lv.players[who].teleport(pk.start_at[0 if who == "orange" else 1])
				var q := BossPlay.new(b, who, func(id: String, down: bool): lv._use(who, id, down, lv.players[who].global_position))
				q.lead = true
				bots.append(q)
			last.boss = b
			last.slow.clear()
			b.wake()
		await get_tree().create_timer(1.5).timeout
		last.pics.clear()
		last.steps.clear()
		await get_tree().create_timer(4.0 if calm else (a[a.find("--long") + 1].to_float() if a.has("--long") else 10.0)).timeout
		var line := "COST %-12s picture %s, step %s" % [w, _of(last.pics), _of(last.steps)] if head else "COST %-12s draw calls / triangles %d / %dk, at the start %s, nodes %d" % [w, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, before, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]
		print(line)
		if head and not last.slow.is_empty():
			print("   hiccups: ", ", ".join(last.slow.slice(0, 12)))
		last.boss = null
		if why:
			await _why(lv)
		bots.clear()
		hud.queue_free()
		layer.queue_free()
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	get_tree().quit()


var bots := []


func _physics_process(delta: float) -> void:
	for q: BossPlay in bots:
		q.step(delta)


func _of(l: Array[float]) -> String:
	var s := l.duplicate()
	s.sort()
	return "%.2f ms (worst of 100: %.1f, worst: %.1f)" % [s[s.size() / 2], s[s.size() * 99 / 100], s[-1]] if not s.is_empty() else "-"


func _mid(l: Array[float]) -> float:
	var s := l.duplicate()
	s.sort()
	return s[s.size() / 2] if not s.is_empty() else 0.0


func _why(lv: Node) -> void:
	var kinds := {}
	for n: Node in lv.find_children("*", "", true, false) + [lv]:
		if n.is_processing() or n.is_physics_processing() or n.is_processing_internal() or n is AnimationPlayer or n is AnimationTree or n is Skeleton3D or n is SkeletonModifier3D:
			var s: Script = n.get_script()
			var k: String = s.resource_path.get_file() if s and s.resource_path != "" else n.get_class()
			if not kinds.has(k):
				kinds[k] = []
			kinds[k].append(n)
	var out := []
	for k: String in kinds:
		var d := [0.0, 0.0]
		for r in 3:
			var v := []
			for on: bool in [true, false]:
				for n: Node in kinds[k]:
					if is_instance_valid(n):
						n.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
				last.pics.clear()
				last.steps.clear()
				await get_tree().create_timer(0.35).timeout
				v.append([_mid(last.pics), _mid(last.steps)])
			d[0] += (v[0][0] - v[1][0]) / 3.0
			d[1] += (v[0][1] - v[1][1]) / 3.0
			for n: Node in kinds[k]:
				if is_instance_valid(n):
					n.process_mode = PROCESS_MODE_INHERIT
		out.append([d[0] + d[1], "   %-26s x%-4d picture %+.2f  step %+.2f" % [k, kinds[k].size(), d[0], d[1]]])
	out.sort_custom(func(x, y): return x[0] > y[0])
	for o: Array in out.slice(0, 12):
		print(o[1])
