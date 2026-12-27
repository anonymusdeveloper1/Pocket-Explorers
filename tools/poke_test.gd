extends Node
## Does the ground poke through a thing that stands at a wall? Stones, clumps of grass and hanging moss that stick out of
## walls are only there for looks (terrain.gd), so nothing else knows about them. On a climbing wall a light stone even
## means "you can hold on here". Soft ones are only counted. In front of falling water nothing at all may stick out.
## godot --headless --path . res://tools/poke_test.tscn -- [world ...] [--list]

const ALL := ["creek", "switchworks", "lighthouse", "floodworks", "skyrail", "grove", "mine", "observatory", "cliff", "falls", "clockwork", "tree", "giant"]
const SOFT := ["grass", "leaf", "moss", "snow", "sand"]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var worlds := Array(a).filter(func(w): return ALL.has(w))
	var bad := 0
	for w: String in (worlds if not worlds.is_empty() else ALL):
		var lv: Level = {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "tutorial": Tutorial}[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		for i in 8:
			await get_tree().physics_frame
		bad += _check(w, lv, a.has("--list"))
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("POKE-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit()


func _check(w: String, lv: Level, list: bool) -> int:
	var pieces := _pieces(lv)
	var by := {} # metre -> the pieces there
	for i in pieces.size():
		var box: AABB = AABB(pieces[i].at, Vector3.ZERO).expand(pieces[i].at + pieces[i].r + pieces[i].u).expand(pieces[i].at - pieces[i].way * pieces[i].out).grow(0.01)
		for c in _metres(box):
			by.get_or_add(c, []).append(i)
	for n: Node in lv.find_children("*", "GeometryInstance3D", true, false):
		if not (n is MeshInstance3D or n is MultiMeshInstance3D) or not (n as Node3D).is_visible_in_tree():
			continue
		if lv.terrain.is_ancestor_of(n) or lv.players.values().any(func(p): return p.is_ancestor_of(n)):
			continue
		var m: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n.multimesh else null)
		if m == null or not m.has_meta("boxes"):
			continue
		for at: Transform3D in ([Transform3D()] if n is MeshInstance3D else n.get_meta("places", [])):
			var t: Transform3D = n.global_transform * at
			var back := t.affine_inverse()
			for b: Array in m.get_meta("boxes"):
				var half: Vector3 = b[1] * 0.5
				for c in _metres(t * AABB(b[0] - half, b[1])):
					for i: int in by.get(c, []):
						_meet(pieces[i], back, b[0], half, n)
	var hard := 0
	var soft := 0
	var names := {}
	for p: Dictionary in pieces:
		for s: int in p.seen:
			if p.seen[s] is Node: # in front of it, and not hidden in anything else
				var who := _name(lv, p.seen[s])
				names[who] = names.get(who, 0) + (0 if p.soft else 1)
				hard += int(not p.soft)
				soft += int(p.soft)
				if list and not p.soft:
					print("      stone at %s, %.2f out, through %s: %s" % [p.at.snappedf(0.01), p.out, who, p.box])
				break
	var wet := 0
	for q: Node in lv.find_children("*", "MeshInstance3D", true, false): # water has no boxes
		if not (q.mesh is QuadMesh and q.material_override is ShaderMaterial and q.material_override.shader == Terrain.WATERFALL) or not (q as Node3D).is_visible_in_tree():
			continue
		var back: Transform3D = q.global_transform.affine_inverse()
		var half: Vector2 = q.mesh.size * 0.5
		for p: Dictionary in pieces:
			if p.way.dot(q.global_basis.z.normalized()) < 0.9: # stones on its banks are fine
				continue
			var mid: Vector3 = back * (p.at + p.r * 0.5 + p.u * 0.5)
			if mid.z > 0.001 and mid.z < 0.4 and absf(mid.x) < half.x + p.r.length() * 0.5 - 0.02 and absf(mid.y) < half.y + p.u.length() * 0.5 - 0.02:
				wet += 1
				if list:
					print("      ground at %s, %.2f in front of the water at %s" % [p.at.snappedf(0.01), mid.z, q.global_position.snappedf(0.1)])
	print("POKE %-12s %5d pieces, through something: %3d stones, %3d soft ones, in front of water: %3d" % [w, pieces.size(), hard, soft, wet])
	hard += wet
	for n: String in names:
		if names[n] > 0:
			print("    %3d  %s" % [names[n], n])
	return hard


## What of this piece is inside the box, and what of its front has come out again?
func _meet(p: Dictionary, back: Transform3D, middle: Vector3, half: Vector3, n: Node) -> void:
	for s in 25:
		if p.seen.get(s) is bool:
			continue
		var at: Vector3 = p.at + p.r * (0.06 + 0.22 * (s % 5)) + p.u * (0.06 + 0.22 * (s / 5))
		var d := (back * at - middle).abs()
		if d.x <= half.x and d.y <= half.y and d.z <= half.z:
			p.seen[s] = true
			continue
		for k in range(1, 26):
			if k * 0.01 > p.out:
				break
			d = (back * (at - p.way * k * 0.01) - middle).abs()
			if d.x <= half.x and d.y <= half.y and d.z <= half.z:
				p.seen[s] = n
				p.box = "%s, a box of %s" % [(back.affine_inverse() * middle).snappedf(0.01), (half * 2.0).snappedf(0.01)]
				break


## The front of everything that sticks out of a wall: at, r, u its corner and sides, way where it faces, out how far.
func _pieces(lv: Level) -> Array:
	var out := []
	for g: MeshInstance3D in lv.terrain.grounds():
		var arr: Array = g.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var k: PackedByteArray = arr[Mesh.ARRAY_CUSTOM0]
		for i in range(0, v.size(), 4):
			var wall := k[i * 4] >> 5
			if wall == 0:
				continue
			var way: Vector3 = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][wall - 1]
			if n[i].dot(way) > 0.9:
				var far := v[i].dot(way)
				out.append({"at": v[i], "r": v[i + 1] - v[i], "u": v[i + 3] - v[i], "way": way, "out": far - floorf(far + 0.001), "soft": SOFT.has(Vox.LAYER.find_key(k[i * 4] & 31)), "seen": {}})
	return out


func _metres(box: AABB) -> Array:
	var out := []
	var a := Vector3i(box.position.floor())
	var b := Vector3i(box.end.floor())
	if (b - a).x * (b - a).z > 4000:
		return out
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			for z in range(a.z, b.z + 1):
				out.append(Vector3i(x, y, z))
	return out


func _name(lv: Level, n: Node) -> String:
	var p := n
	while p and p != lv:
		if p is Part:
			return "part %s %s" % [(p.get_script() as Script).get_global_name(), p.id]
		p = p.get_parent()
	return "%s at %s, %d boxes" % [n.name if not str(n.name).begins_with("@") else n.get_class(), (n as Node3D).global_position.snappedf(0.1), (n.mesh if n is MeshInstance3D else n.multimesh.mesh).get_meta("boxes").size()]
