extends Node
## Looks for places where things go through each other. On every spot an explorer
## can stand on, it checks two things:
##   BODY    visible geometry inside the explorer that is not solid
##   CAMERA  something solid between the explorer and the camera
## godot --headless --path . res://tools/through_test.tscn -- <world> ... [--list]

const CELL := 0.25
const ALL := ["creek", "switchworks", "lighthouse", "floodworks", "skyrail", "grove", "mine", "observatory", "cliff", "falls", "clockwork", "tree", "giant", "tutorial", "ruins", "lagoon", "meadow", "penguins", "seasons"]


func _make(w: String) -> Level:
	return {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore, "tutorial": Tutorial}[w].new()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var worlds := Array(a).filter(func(w): return ALL.has(w))
	for w: String in (worlds if not worlds.is_empty() else ALL):
		var lv := _make(w)
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		for i in 8:
			await get_tree().physics_frame
		_check(w, lv, a.has("--list"))
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _check(w: String, lv: Level, list: bool) -> void:
	var solid := _bins(lv)
	var space := lv.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.30
	shape.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = Level.BUMP | Level.BEAST
	var area := lv.walk_area()
	var spots := 0
	var body := 0
	var cam := 0
	var by := {}
	var tall := {} ## name -> highest place inside an explorer, above the floor
	var x := float(area.position.x)
	while x < area.end.x:
		var z := float(area.position.y)
		while z < area.end.y:
			var y := lv.walk_height(x, z)
			if not is_nan(y):
				q.transform = Transform3D(Basis(), Vector3(x, y + 0.80, z))
				if space.intersect_shape(q, 1).is_empty():
					spots += 1
					var hit := ""
					for dx in [-0.2, 0.0, 0.2]:
						for dz in [-0.2, 0.0, 0.2]:
							for h in [0.45, 0.7, 0.95, 1.2]:
								var k := Vector3i(floori((x + dx) / CELL), floori((y + h) / CELL), floori((z + dz) / CELL))
								if solid.has(k):
									hit = solid[k] if hit == "" else hit
									tall[solid[k]] = maxf(tall.get(solid[k], 0.0), h)
					if hit != "":
						body += 1
						by[hit] = by.get(hit, 0) + 1
					var head := Vector3(x, y + 1.2, z)
					var eye := Vector3(x, y + 0.95, z) + lv.camera_back(Vector3(x, y, z)).rotated(Vector3.UP, -0.22)
					var r := PhysicsRayQueryParameters3D.create(head, eye, 1)
					if not space.intersect_ray(r).is_empty():
						cam += 1
			z += 0.5
		x += 0.5
	print("THROUGH %-12s %5d spots, BODY in something %4d, CAMERA behind something %4d" % [w, spots, body, cam])
	if list:
		if lv.parts.has("boss"):
			_map(lv, solid)
		var names := by.keys()
		names.sort_custom(func(p, r): return by[p] > by[r])
		for n: String in names.slice(0, 14):
			print("    %4d  up to %.2f m  %s" % [by[n], tall.get(n, 0.0), n])


## Small boxes that visible triangles pass through, with the name of their thing.
func _bins(lv: Level) -> Dictionary:
	var out := {}
	for n: Node in lv.find_children("*", "GeometryInstance3D", true, false):
		if n is GPUParticles3D or n is CPUParticles3D or n is Label3D or not (n as Node3D).is_visible_in_tree():
			continue
		if n.has_meta("soft") or lv.terrain.is_ancestor_of(n) or lv.players.values().any(func(p): return p.is_ancestor_of(n)):
			continue
		var what := _name(lv, n)
		if n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			var f: PackedVector3Array = n.multimesh.mesh.get_faces()
			for at: Transform3D in n.get_meta("places", []):
				_add(out, f, n.global_transform * at, what)
		elif n is MeshInstance3D and n.mesh and n.skin: # as it stands there now, not as it was made
			var sk := n.get_node(n.skeleton) as Skeleton3D
			_add(out, _posed(n, sk), sk.global_transform, what)
		elif n is MeshInstance3D and n.mesh:
			_add(out, n.mesh.get_faces(), n.global_transform, what)
	return out


## The boss from above, at the height of an explorer. #: you see something there and could walk
## into it, +: it is solid, o: solid although you see nothing.
func _map(lv: Level, seen: Dictionary) -> void:
	var b: Boss = lv.parts.boss
	var space := lv.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.12
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = Level.BUMP | Level.BEAST
	print("    from above, ahead is down, one letter is %.2f m, the middle is %s" % [CELL, b.spot])
	for dz in range(-14, 19):
		var row := ""
		for dx in range(-17, 18):
			var there := false
			var hard := false
			for h in [0.45, 0.8, 1.15]:
				var at := b.spot + Vector3(dx * CELL, h, dz * CELL)
				var c := Vector3i(floori(at.x / CELL), floori(at.y / CELL), floori(at.z / CELL))
				there = there or str(seen.get(c, "")).ends_with(" boss")
				q.transform.origin = at
				hard = hard or not space.intersect_shape(q, 1).is_empty()
			row += "+" if there and hard else ("#" if there else ("o" if hard else "."))
		print("    ", row)


## The triangles of a body with bones in the pose it has now.
func _posed(n: MeshInstance3D, sk: Skeleton3D) -> PackedVector3Array:
	var by: Array[Transform3D] = []
	for i in n.skin.get_bind_count():
		var b := n.skin.get_bind_bone(i)
		by.append(sk.get_bone_global_pose(b if b >= 0 else sk.find_bone(n.skin.get_bind_name(i))) * n.skin.get_bind_pose(i))
	var out := PackedVector3Array()
	for s in n.mesh.get_surface_count():
		var arr: Array = n.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / v.size()
		var at := PackedVector3Array()
		for i in v.size():
			var p := Vector3.ZERO
			for k in per:
				if w[i * per + k] > 0.0:
					p += by[bones[i * per + k]] * v[i] * w[i * per + k]
			at.append(p)
		for i: int in arr[Mesh.ARRAY_INDEX]:
			out.append(at[i])
	return out


func _name(lv: Level, n: Node) -> String:
	var p := n
	while p and p != lv:
		if p is Part:
			return "part %s %s" % [(p.get_script() as Script).get_global_name(), p.id]
		p = p.get_parent()
	var g := n as GeometryInstance3D
	var at := g.global_position.snappedf(0.1)
	return "%s %s at %s size %s" % [n.get_class(), n.name if not str(n.name).begins_with("@") else "", at, g.get_aabb().size.snappedf(0.1)]


func _add(out: Dictionary, f: PackedVector3Array, t: Transform3D, what: String) -> void:
	for i in range(0, f.size(), 3):
		var a := t * f[i]
		var b := t * f[i + 1]
		var c := t * f[i + 2]
		var n := ceili(maxf(maxf(a.distance_to(b), b.distance_to(c)), c.distance_to(a)) / (CELL * 0.8))
		if n > 90: # skies, water planes
			continue
		for u in n + 1:
			for v in n + 1 - u:
				var p := a + (b - a) * (float(u) / maxi(n, 1)) + (c - a) * (float(v) / maxi(n, 1))
				out[Vector3i(floori(p.x / CELL), floori(p.y / CELL), floori(p.z / CELL))] = what
