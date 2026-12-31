extends Node
## Puts an explorer on every place of every challenge where one can stand, with the camera straight and turned to
## both sides, and looks whether you can see it: the camera keeps its distance, and whatever stands between is a thing
## that gets a window (SeeThrough). The camera itself never stands inside the ground, and in the picture of a puzzle you
## are always in the picture as well.
## godot --headless --path . res://tools/camera_test.tscn [-- world ... --list --long]      --long: the screen of a long phone

var ALL := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore, "tutorial": Tutorial}

var bad := 0


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED # without a window the picture would be a square
	get_tree().root.size = Vector2i(1560, 720) if a.has("--long") else Vector2i(1280, 720)
	print("  the picture is ", get_viewport().get_visible_rect().size)
	for w: String in ALL:
		if a.any(func(q): return ALL.has(q)) and not w in a:
			continue
		var lv: Level = ALL[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		for i in 12:
			await get_tree().physics_frame
		_look(w, lv, a.has("--list"))
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("CAMERA-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func _look(w: String, lv: Level, list: bool) -> void:
	var space := lv.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.30
	body.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = Level.BUMP | Level.BEAST
	var p: Player = lv.players.orange
	lv.active = "orange"
	lv.set_process(false)
	var tool: Node = load("res://tools/through_test.gd").new() # posts of gates are solid far above what you see of them
	var seen: Dictionary = tool._bins(lv)
	tool.free()
	var screen := lv.get_viewport().get_visible_rect().size # the same places as in TouchControls
	lv.eye.thumbs = [[Vector2(142, screen.y - 138), 98.0], [Vector2(screen.x - 118, screen.y - 158), 82.0], [Vector2(screen.x - 270, screen.y - 104), 60.0], [Vector2(screen.x - 268, screen.y - 256), 60.0]]
	var spots := 0
	var buried := 0
	var lost := {} ## machine -> [how often you are not in its picture, where, where on the screen]
	var windows := 0
	var closest := 9.0
	var hidden := {} ## what hides somebody without a window -> [how often, where]
	var area := lv.walk_area()
	var x := float(area.position.x)
	while x < area.end.x:
		var z := float(area.position.y)
		while z < area.end.y:
			var y := lv.walk_height(x, z)
			z += 1.0
			if is_nan(y):
				continue
			var at := Vector3(x, y + 0.02, z - 1.0)
			q.transform = Transform3D(Basis(), at + Vector3(0, 0.78, 0))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			p.teleport(at)
			if not lv.camera_for(p, at).is_empty(): # a boss has a camera of its own
				continue
			for yaw: float in [0.0, -Level.TURN, Level.TURN]:
				lv.cam_yaw = yaw
				lv.eye.snap()
				for i in 3:
					lv.eye.window.look(at, lv.eye.global_position, lv.eye.kind, 0.2)
				spots += 1
				var c := lv.eye.global_position
				if lv.terrain.height(c.x, c.z) > c.y - 0.1:
					buried += 1
					if list:
						print("       in the ground at %s, seen from %s, turned %.1f (%s)" % [c.snappedf(0.1), at.snappedf(0.1), yaw, lv.eye.kind])
				if lv.eye.kind.begins_with("machine"):
					var view := lv.get_viewport().get_visible_rect().size
					for h: float in [0.1, 1.6]:
						var s := lv.eye.unproject_position(at + Vector3(0, h, 0)) / view
						if s.x < 0.06 or s.x > 0.94 or s.y < 0.03 or s.y > 0.94:
							var e: Array = lost.get_or_add(lv.eye.kind, [0, at, s])
							e[0] += 1
							break
						if lv.eye.thumbs.any(func(t): return (s * view).distance_to(t[0]) < t[1] + 12.0):
							var e: Array = lost.get_or_add(lv.eye.kind + " behind a button", [0, at, s])
							e[0] += 1
							break
				var back := lv.camera_back(at).length()
				closest = minf(closest, lv.eye.global_position.distance_to(at + Vector3(0, 0.95, 0)) / back)
				var open: Dictionary = lv.eye.window._open
				windows += int(not open.is_empty())
				for h: float in [0.95, 1.5]:
					var to := at + Vector3(0, h, 0)
					var from := lv.eye.global_position
					var r := PhysicsRayQueryParameters3D.create(from, to + (from - to).normalized() * 0.6, Level.SOLID)
					var hit := space.intersect_ray(r)
					if hit.is_empty():
						continue
					var what: Node = hit.collider
					var n := _name(lv, what)
					if what.name == "GroundBody":
						if not lv.terrain.grounds().any(func(g): return open.has(g)):
							_note(hidden, "the ground", at, hit.position)
					elif open.is_empty() and _seen(seen, hit.position):
						_note(hidden, n, at, hit.position)
		x += 1.0
	lv.cam_yaw = 0.0
	var some: int = hidden.values().reduce(func(s, e): return s + e[0], 0)
	var away: int = lost.values().reduce(func(s, e): return s + e[0], 0)
	var ok := some <= spots / 200 and closest > 0.73 and buried <= spots / 500 and away == 0
	bad += 0 if ok else 1
	print("  %-4s %-12s %5d looks, a window at %4d, closest %3.0f %% of the usual distance, hidden behind something without a window %d, camera in the ground %d, not in the picture %d" % ["ok" if ok else "BAD", w, spots, windows, closest * 100.0, some, buried, away])
	if list or not ok:
		for k: String in lost:
			print("         %4d times not in the picture of %s, e.g. at %s: %s" % [lost[k][0], k, (lost[k][1] as Vector3).snappedf(0.1), (lost[k][2] as Vector2).snappedf(0.01)])
		for n: String in hidden:
			print("         %4d times, e.g. from %s, hit at %s: %s" % [hidden[n][0], (hidden[n][1] as Vector3).snappedf(0.1), (hidden[n][2] as Vector3).snappedf(0.1), n])


## Is there anything to see within half a metre?
func _seen(bins: Dictionary, at: Vector3) -> bool:
	var c := Vector3i(floori(at.x / 0.25), floori(at.y / 0.25), floori(at.z / 0.25))
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			for dz in range(-2, 3):
				if bins.has(c + Vector3i(dx, dy, dz)):
					return true
	return false


func _note(by: Dictionary, n: String, at: Vector3, hit: Vector3) -> void:
	if not by.has(n):
		by[n] = [0, at, hit]
	by[n][0] += 1


func _name(lv: Level, n: Node) -> String:
	var p := n
	while p and p != lv:
		if p is Part:
			return "part %s, body %s" % [p.id, n.name]
		p = p.get_parent()
	return "%s %s at %s" % [n.get_class(), n.name, (n as Node3D).global_position.snappedf(0.1)]
