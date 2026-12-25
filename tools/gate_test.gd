extends Node
## Walks an explorer through every gate of every challenge and watches the camera: it may not jump, not
## come close, and never be inside something solid. The wall between gets a hole (Terrain.peep). In a window with --write-movie you can watch it.
## godot --headless --fixed-fps 60 --path . res://tools/gate_test.tscn [-- world ... --yaw 0.8 --old]
## --old: with the camera as it was before, to prove that this test can fail.

var bad := 0


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var yaw: float = str(a[a.find("--yaw") + 1]).to_float() if a.has("--yaw") else 0.0
	var all := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant}
	for w: String in all:
		if a.any(func(q): return all.has(q)) and not w in a:
			continue
		var lv: Level = all[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		await get_tree().create_timer(0.3).timeout
		if a.has("--old"):
			lv._gates = [[-999.0, 0.0, [0.0, 0.0], 0.0, 0.0]]
		for g: Part in lv.parts.values():
			if g is Gate:
				await _through(lv, w, g, yaw)
				await _along(lv, w, g)
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("GATE-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func _through(lv: Level, w: String, g: Part, yaw: float) -> void:
	var at := g.global_position
	var p: Player = lv.players.orange
	lv.stage = 1 if g.id == "gate_boss" else maxi(["gate_0", "gate_1", "gate_2", "gate_a", "gate_b", "gate_c"].find(g.id) % 3, 0)
	lv.active = "orange"
	lv.set_state(g.id, {"open": true})
	var from := Vector3(at.x - 4.6, at.y + 0.05, at.z + 0.1)
	for f: Vector2 in [Vector2(-4.6, 0.1), Vector2(-4.2, 0.6), Vector2(-4.2, -0.6), Vector2(-3.4, 0.1), Vector2(-2.6, 0.1), Vector2(-1.8, 0.1)]: # where nothing stands in the way
		from = Vector3(at.x + f.x, at.y + 0.06, at.z + f.y)
		if not p.test_move(Transform3D(Basis(), from), Vector3(1.2, 0, 0)):
			break
	p.teleport(from)
	lv.cam_yaw = yaw
	await get_tree().create_timer(0.1).timeout
	lv._focus = p.global_position
	for i in 80: # the camera is there at once
		lv._place_camera(0.2)
	p.move = Vector2(1, 0)
	await get_tree().create_timer(0.3).timeout
	var ball := SphereShape3D.new()
	ball.radius = 0.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = Level.SOLID
	var jump := 0.0
	var near := 99.0
	var inside := 0
	var hole := 0.0
	var was := Vector3.INF
	var step := Vector3.INF ## how far the camera went in the picture before
	var t := 0.0
	while t < 2.5 and p.global_position.x < at.x + (4.6 if g.id in ["gate_2", "gate_c"] else 7.0): # behind the last gate the game is over
		await get_tree().process_frame
		t += get_process_delta_time()
		var c := lv.cam.global_position
		var x := p.get_global_transform_interpolated().origin
		var sudden := 0.0
		if was != Vector3.INF:
			sudden = (c - was - step).length() if step != Vector3.INF else 0.0 # a fast camera is fine as long as it gets fast softly
			step = c - was
			jump = maxf(jump, sudden)
		if OS.get_cmdline_user_args().has("--trace") and sudden > 0.4:
			print("       %.2f s at x %+.2f: camera %s to %s, near %.2f, hole %s, zoom %.2f, first hit %s" % [t, x.x - at.x, (was - at).snappedf(0.1), (c - at).snappedf(0.1), lv._near, lv._hole, lv._zoom, _first(lv, x + Vector3(0, 1.1, 0), x + Vector3(0, 1.1, 0) + (c - x - Vector3(0, 1.1, 0)) / lv._near)])
		was = c
		near = minf(near, c.distance_to(x))
		hole = maxf(hole, lv._peep)
		q.transform.origin = c
		inside += int(not lv.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty())
	p.move = Vector2.ZERO
	var far := p.global_position.x - at.x
	if far < 0.0 and OS.get_cmdline_user_args().has("--trace"):
		print("       stuck at ", p.global_position, " frozen ", p.frozen, " floor ", p.is_on_floor(), " active ", lv.active, " down ", p.down, " stage ", lv.stage, " pack ", lv.pack())
	var cut: bool = w == "clockwork" and g.id == "gate_2" # its wall is 14 metres high: there the camera changes the side at once
	var ok := jump < (5.0 if cut else 0.7) and near > 5.0 and inside == 0 and far > 2.0
	bad += 0 if ok else 1
	print("  %-4s %-12s %-9s sudden move %.1f m, closest %.1f m, inside something %d times, hole %.1f, came %.1f m past it" % ["ok" if ok else "BAD", w, g.id, jump, near, inside, hole, far])


## A few steps to and fro right behind the wall: there the camera may not jump either.
func _along(lv: Level, w: String, g: Part) -> void:
	var at := g.global_position
	var p: Player = lv.players.orange
	var ways := 0
	var worst := 0.0
	for x: float in [1.6, 2.4, 3.2]:
		var from := Vector3(at.x + x, at.y + 0.06, at.z + 1.4)
		if p.test_move(Transform3D(Basis(), from), Vector3(0, 0, -2.8)):
			continue
		ways += 1
		p.teleport(from)
		await get_tree().create_timer(0.1).timeout
		lv._focus = p.global_position
		for i in 80:
			lv._place_camera(0.2)
		var was := Vector3.INF
		var step := Vector3.INF
		for way: float in [-1.0, 1.0]:
			p.move = Vector2(0, way).rotated(lv.cam_yaw - lerpf(0.22, 0.0, lv._zoom)) # the stick follows the camera
			var t := 0.0
			while t < 0.55:
				await get_tree().process_frame
				t += get_process_delta_time()
				var c := lv.cam.global_position
				if was != Vector3.INF:
					var sudden := (c - was - step).length() if step != Vector3.INF else 0.0
					step = c - was
					worst = maxf(worst, sudden)
					if OS.get_cmdline_user_args().has("--trace") and sudden > 0.4:
						print("       along at x %+.2f z %+.2f: camera now %s" % [p.global_position.x - at.x, p.global_position.z - at.z, (c - at).snappedf(0.1)])
				was = c
		p.move = Vector2.ZERO
	var ok := worst < 1.6 # something you can see may still pull it in a little
	bad += 0 if ok else 1
	if ways > 0:
		print("  %-4s %-12s %-9s to and fro behind it on %d ways: sudden move %.1f m" % ["ok" if ok else "BAD", w, g.id, ways, worst])


## What the way from the explorer to the camera hits first.
func _first(lv: Level, from: Vector3, to: Vector3) -> String:
	var r := PhysicsRayQueryParameters3D.create(from, to, Level.SOLID)
	var h := lv.get_world_3d().direct_space_state.intersect_ray(r)
	return "nothing" if h.is_empty() else "%s %s at %s" % [h.collider.get_parent().name, h.collider.name, (h.position as Vector3).snappedf(0.1)]
