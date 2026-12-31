extends Node
## Walks an explorer through every gate of every challenge, and to and fro right behind it, and watches the camera: it
## goes over the wall without a jolt, does not come close, and you see the explorer all the time, because the wall gets a
## window while it is in between. In a window with --write-movie you can watch it.
## godot --headless --fixed-fps 60 --path . res://tools/gate_test.tscn [-- world ... --yaw 0.8 --list --blind]
## --blind is the control run: no window ever opens, and the test must notice that the explorer is hidden.

var ALL := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore, "tutorial": Tutorial}

var bad := 0
var lv: Level
var p: Player
var was := Vector3.INF
var speed := Vector3.INF
var push := 0.0 ## the greatest change of its speed from one picture to the next
var close := 9.0
var unseen := 0.0 ## the longest time in which the explorer was hidden
var _hid := 0.0
var window := 0.0
var most := [0.0, 9.0, 0.0, 0]
var _x := Vector3.ZERO
var _calm := 0.0


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var yaws := [str(a[a.find("--yaw") + 1]).to_float()] if a.has("--yaw") else [0.0, -0.9, 0.9]
	for w: String in ALL:
		if a.any(func(q): return ALL.has(q)) and not w in a:
			continue
		lv = ALL[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		await get_tree().create_timer(0.3).timeout
		if a.has("--blind"):
			lv.eye.window.blind = true
		p = lv.players.orange
		lv.active = "orange"
		for g: Part in lv.parts.values():
			if g is Gate:
				if lv is Meadow and g.id == "gate_2": # nobody gets there before the bridges are crossed: it would put them back on their island
					for q: String in ["beam1", "beam2"]:
						lv.solve_now(q)
				for yaw: float in yaws:
					await _through(w, g, yaw)
		print("       %-12s %d ways through gates: greatest push %.1f m/s, closest %.0f %%, hidden for %.2f s at most" % [w, most[3], most[0], most[1] * 100.0, most[2]])
		most = [0.0, 9.0, 0.0, 0]
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("GATE-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func _begin(at: Vector3, yaw: float) -> void:
	p.teleport(at)
	lv.cam_yaw = yaw
	for i in 12:
		await get_tree().physics_frame
	lv.eye.snap()
	for i in 20:
		await get_tree().process_frame
	was = Vector3.INF
	speed = Vector3.INF


func _watch() -> void:
	await get_tree().process_frame
	var dt := get_process_delta_time()
	var c := lv.cam.global_position
	var x := p.get_global_transform_interpolated().origin
	if was != Vector3.INF:
		var v := (c - was) / dt
		if speed != Vector3.INF:
			push = maxf(push, (v - speed).length())
			if (v - speed).length() > 5.0 and OS.get_cmdline_user_args().has("--trace"):
				print("       push %.1f: %s for %.2f s, explorer %s, camera %s, swing %.2f, finger %s, far %.1f" % [(v - speed).length(), lv.eye.kind, lv.eye._since, x.snappedf(0.1), c.snappedf(0.1), lv.eye._swing, lv.eye._finger.snappedf(0.01), lv.eye._far])
		speed = v
	was = c
	var part := c.distance_to(x + Vector3(0, 0.95, 0)) / lv.camera_back(p.global_position).length()
	_calm = 0.9 if _x.distance_to(x) > 2.0 else _calm - dt # fell into the water and was brought back: the camera follows softly
	_x = x
	if part < close and _calm <= 0.0:
		close = part
		if part < 0.7 and OS.get_cmdline_user_args().has("--trace"):
			print("       %.0f %%: %s for %.2f s, explorer %s, camera %s, looks at %s" % [part * 100.0, lv.eye.kind, lv.eye._since, x.snappedf(0.1), c.snappedf(0.1), lv.eye._at.snappedf(0.1)])
	var open := 0.0
	for k: float in lv.eye.window._open.values():
		open = maxf(open, k)
	window = maxf(window, open)
	var hidden := open < 0.6 and _behind(c, x + Vector3(0, 1.0, 0)) and _behind(c, x + Vector3(0, 1.5, 0))
	_hid = _hid + dt if hidden else 0.0
	unseen = maxf(unseen, _hid)


## Is there a wall you can see between the two? Gate posts are solid far above what you see of them.
func _behind(eye: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(eye, to + (eye - to).normalized() * 0.6, Level.SOLID)
	var h := lv.get_world_3d().direct_space_state.intersect_ray(q)
	return not h.is_empty() and (h.collider.name == "GroundBody" or h.position.y < p.global_position.y + 3.4)


func _through(w: String, g: Part, yaw: float) -> void:
	var at := g.global_position
	lv.stage = 1 if g.id == "gate_boss" else maxi(["gate_0", "gate_1", "gate_2", "gate_a", "gate_b", "gate_c"].find(g.id) % 3, 0)
	lv.set_state(g.id, {"open": true})
	var from := Vector3.INF
	for f: Vector2 in [Vector2(-4.6, 0.1), Vector2(-4.2, 0.6), Vector2(-4.2, -0.6), Vector2(-3.4, 0.1), Vector2(-2.6, 0.1), Vector2(-1.8, 0.1)]: # where nothing stands in the way
		from = Vector3(at.x + f.x, at.y + 0.06, at.z + f.y)
		if not p.test_move(Transform3D(Basis(), from), Vector3(1.2, 0, 0)):
			break
	push = 0.0
	close = 9.0
	unseen = 0.0
	_hid = 0.0
	window = 0.0
	await _begin(from, yaw)
	p.move = Vector2(1, 0)
	var t := 0.0
	while t < 2.6 and p.global_position.x < at.x + (4.6 if g.id in ["gate_2", "gate_c"] else 7.0): # behind the last gate the game is over
		await _watch()
		t += get_process_delta_time()
	p.move = Vector2.ZERO
	var past := p.global_position.x - at.x
	for i in 30:
		await _watch()
	for x: float in [1.6, 2.4, 3.2]: # to and fro right behind the wall
		var stand := Vector3(at.x + x, at.y + 0.06, at.z + 1.4)
		if p.test_move(Transform3D(Basis(), stand), Vector3(0, 0, -2.8)):
			continue
		await _begin(stand, yaw)
		for way: float in [-1.0, 1.0]:
			p.move = Vector2(0, way)
			for i in 34:
				await _watch()
		p.move = Vector2.ZERO
	var ok := push < 5.0 and close > 0.72 and unseen < 0.3 and past > 2.0
	bad += 0 if ok else 1
	most = [maxf(most[0], push), minf(most[1], close), maxf(most[2], unseen), most[3] + 1]
	if ok and not OS.get_cmdline_user_args().has("--list"):
		return
	print("  %-4s %-12s %-9s turned %+.1f: greatest push %.1f m/s, closest %.0f %%, hidden for %.2f s at most, window %.1f, came %.1f m past it" % ["ok" if ok else "BAD", w, g.id, yaw, push, close * 100.0, unseen, window, past])
