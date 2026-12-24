extends Node
## Climbs every stored wall section for real, from the ground over the top, with
## the solver's plan: the rings and bolts are hit for the climber at once.
## godot --headless --fixed-fps 60 --path . res://tools/rock_test.tscn -- <kind> [part/parts] [--broken]
## --broken is the control run: ropes and planks never move, so all must fail.

class Quarry extends Level: # flat ground and one wall
	var wall: FreeWall
	func _build() -> void:
		terrain.fill(-14, -6, 14, 12, 1, "grass")
		terrain.build()
	func spawn(_s: int, who: String) -> Vector3: return Vector3(-9 if who == "coral" else -11, 1, 9)
	func free_aim() -> bool: return true
	func free_walls() -> Array: return [wall] if wall else []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var rows: Array = Clings.DATA[a[0]]
	var part := [int(a[1].get_slice("/", 0)), int(a[1].get_slice("/", 1))] if a.size() > 1 and "/" in a[1] else [0, 1]
	var who: String = "orange" if rows[0].kind == "bow" else "coral"
	var bad := 0
	var n := 0
	var slowest := 0.0
	for i in range(part[0], rows.size(), part[1]):
		var lv := Quarry.new()
		lv.offline = true
		add_child(lv)
		await get_tree().physics_frame
		var w := FreeWall.new()
		w.begin([Cling.from(rows[i], who)])
		lv.add_part(w, "wall", Vector3(0, 1, -5))
		w.apply({}, true)
		for x in range(-14, 14): # the ledge on top
			for z in range(-9, -5):
				lv.terrain.put(x, z, 1 + w.cl().h, "stone")
		lv.terrain.build()
		lv.wall = w
		var p: Player = lv.players[who]
		p.teleport(Vector3(0, 1.05, -1))
		var clock := [0.0]
		var alive := func(): clock[0] += 1.0 / 60.0; return clock[0] < 90.0
		var plan: Array = w.cl().solve(w.cl().start())
		var log_ := ""
		var ok := true
		for m: int in plan:
			var k := w.cl().marks.length()
			var l := w.cl().levers.length()
			var t0: float = clock[0]
			if m < k:
				if not a.has("--broken"):
					w.struck_by(w.cl().helper(), "", m)
				await get_tree().create_timer(0.1).timeout
			elif m == w.cl().moves() - 1:
				var top := w.cl().area(w.now()).keys().filter(func(c): return c >= (w.cl().h - 1) * FreeWall.W)
				ok = not top.is_empty() and await RockWalk.to_cell(p, w, top[0], alive) and await RockWalk.over_top(p, w, alive)
			elif m >= k + l:
				ok = await RockWalk.to_cell(p, w, w.cl().stands[m - k - l], alive)
			elif await RockWalk.to_cell(p, w, w.cl().spot_of(w.cl().levers[m - k]), alive):
				w.host_use(who, true)
			else:
				ok = false
			log_ += " %d:%.0fs" % [m, clock[0] - t0]
			if not ok:
				break
		n += 1
		slowest = maxf(slowest, clock[0])
		if not ok or clock[0] > 40.0:
			bad += 1
			print("  %s #%d %s after %.0f s, plan %s, moves%s, at %s grip %s, state %s" % [a[0], i, "slow" if ok else "FAILED", clock[0], plan, log_, p.global_position.snappedf(0.1), p.grip.snappedf(0.1), w.now()])
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("ROCK %-6s %s: %d walls climbed, %d bad, slowest %.0f s" % [a[0], a[1] if a.size() > 1 else "", n, bad, slowest])
	get_tree().quit(1 if bad else 0)
