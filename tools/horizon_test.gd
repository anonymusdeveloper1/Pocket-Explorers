extends Node
## Nobody may see where a world ends. For every outdoor world: the sea (or the layer of clouds) lies without a gap and
## without two sheets on top of each other as far as the camera sees, from everywhere on the way; islands and boats keep
## their distance from the way and from each other, stay inside the sky that a boss brings along, and nothing is solid.
## godot --headless --path . res://tools/horizon_test.tscn [-- world ...] [--broken]
## --broken is the control run: one piece of sea is missing and one island stands in the way. It must be noticed.

const WORLDS := {"creek": "Creek", "switchworks": "Switchworks", "lighthouse": "Lighthouse", "floodworks": "Floodworks", "skyrail": "Skyrail", "grove": "Grove", "observatory": "Observatory", "cliff": "Cliff", "falls": "Falls", "tree": "ElderTree", "giant": "Giant", "tutorial": "Tutorial"}


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var broken := a.has("--broken")
	var bad := 0
	for w: String in WORLDS:
		if a.any(func(s): return not s.begins_with("--")) and not a.has(w):
			continue
		var lv: Level = {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "tree": ElderTree, "giant": Giant, "tutorial": Tutorial}[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var faults := _look(lv, broken)
		bad += faults.size()
		for f: String in faults:
			print("  BAD  %s: %s" % [w, f])
		lv.queue_free()
		await get_tree().process_frame
	print("HORIZON-TEST %s" % ("ok" if bad == 0 else "%d faults" % bad))
	get_tree().quit(0 if bad == 0 else 1)


func _look(lv: Level, broken: bool) -> Array[String]:
	var out: Array[String] = []
	var h := lv.terrain.get_node_or_null("Horizon") as Horizon
	if h == null:
		return ["there is no horizon"]
	var sheets: Array[Rect2] = []
	var isles: Array[Vector3] = []
	for n: Node in h.get_children() + lv.terrain.sheets:
		if n is MeshInstance3D and n.mesh is PlaneMesh:
			var size: Vector2 = n.mesh.size
			sheets.append(Rect2(Vector2(n.position.x, n.position.z) - size * 0.5, size))
		elif n.has_meta("isle"):
			isles.append(Vector3(n.position.x, n.position.z, n.get_meta("isle")))
	if broken:
		sheets.remove_at(1)
		if not isles.is_empty():
			isles[0] = Vector3(lv.spawn(1, "orange").x, 0, isles[0].z)
	var way: Array[Vector2] = []
	for c: Vector2i in lv._way:
		if c.x % 6 == 0 and c.y % 6 == 0:
			way.append(Vector2(c) + Vector2(0.5, 0.5))
	# the sea, looked at from above in steps that never fall on an edge
	var lock := Rect2(ValveLock.WEST, ValveLock.POOL_Z, ValveLock.EAST - ValveLock.WEST, ValveLock.EDGE - ValveLock.POOL_Z) if lv is Floodworks else Rect2()
	var gaps := 0
	var twice := 0
	var field := Rect2(way[0], Vector2.ZERO)
	for p in way:
		field = field.expand(p)
	field = field.grow(Horizon.SIGHT)
	var x := field.position.x + 0.137
	while x < field.end.x:
		var z := field.position.y + 0.171
		while z < field.end.y:
			var p := Vector2(x, z)
			var n := 0
			for r in sheets:
				n += int(r.has_point(p))
			if n == 0 and not lock.has_point(p):
				gaps += 1
			elif n > 1:
				twice += 1
			z += 3.713
		x += 3.719
	if gaps > 0:
		out.append("%d places within sight have no sea and no clouds" % gaps)
	if twice > 0:
		out.append("%d places have two sheets on top of each other, they will flicker" % twice)
	var dome: Node3D = lv.parts.boss.dusk if lv is Lighthouse else lv.parts.storm.sky if lv is Cliff else null # the only two fights with a sky of their own
	var close := INF
	for i in isles.size():
		var q := Vector2(isles[i].x, isles[i].y)
		for p in way:
			close = minf(close, p.distance_to(q) - isles[i].z)
		if dome and q.distance_to(Vector2(dome.global_position.x, dome.global_position.z)) + isles[i].z > Horizon.DOME:
			out.append("an island at %s is behind the sky of the boss" % q)
		for j in i:
			if q.distance_to(Vector2(isles[j].x, isles[j].y)) < isles[i].z + isles[j].z:
				out.append("two islands run through each other at %s" % q)
	if close < 18.0:
		out.append("an island is only %.1f metres from the way" % close)
	if isles.size() < 20 and not lv is Skyrail:
		out.append("only %d islands" % isles.size())
	for n: Node in h.find_children("*", "", true, false):
		if n is CollisionObject3D:
			out.append("%s is solid" % n.name)
	print("  %-12s %d sheets, %d islands, the next one %.0f metres from the way" % [lv.get_script().get_global_name(), sheets.size(), isles.size(), close])
	return out
