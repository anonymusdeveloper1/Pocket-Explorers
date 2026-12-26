extends Node
## Looks whether somebody who hangs on a climbing wall hangs in front of what carries them, and not inside of it:
## holds, frozen water, knobs of the wheels, open leaves and light stones, on every block of every wall.
## godot --headless --path . res://tools/cling_test.tscn -- <world> ... [--list]      with a window: --shots <folder>

var WORLDS := {"falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant}
const WIDE := 0.20
const CHEST := [0.36, 0.90, 0.15] ## from and to above the feet, and how far in front of everything it has to be
const NECK := [0.90, 1.25, -0.03] ## the hands hold on to something up here, so it may touch it, but nothing goes through

var _bad := 0
var _list := false
var _shots := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_list = a.has("--list")
	if a.has("--shots"):
		_shots = a[a.find("--shots") + 1]
	var worlds := Array(a).filter(func(w): return WORLDS.has(w))
	for w: String in (worlds if not worlds.is_empty() else WORLDS.keys()):
		var lv: Level = WORLDS[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		for i in 4:
			await get_tree().process_frame
		for id: String in ["wall_a", "wall_b"]:
			await _wall(w, lv, lv.parts[id])
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("CLING-TEST ", "ok" if _bad == 0 else "FAILED: %d places" % _bad)
	get_tree().quit(1 if _bad else 0)


func _wall(w: String, lv: Level, m: Crag) -> void:
	var worst := {} # kind of block -> [how far in front, where]
	for r in m.rounds.size():
		var l := m.pitch(r)
		for turn in 4 if m.kind == "clock" else 1:
			_open(m, r, turn)
			var tris := _triangles(m, r)
			for i in range(Climb.W, l.n - Climb.W):
				var what := _what(l, i, turn)
				if what == "":
					continue
				var p := m.spot(r, i)
				var neck := p.z - _front(tris, p, NECK) - NECK[2]
				var gap := minf(p.z - _front(tris, p, CHEST) - CHEST[2], neck)
				if not worst.has(what) or gap < worst[what][0]:
					worst[what] = [gap, "%s round %d block %d" % [m.id, r, i]]
				if gap < 0.0:
					_bad += 1
					if _list:
						print("  ", w, " ", m.id, " round ", r, " block ", i, " (", what, "): ", snappedf(-gap, 0.01), " m too close, ", "neck" if gap == neck else "chest")
				if _shots != "" and not worst[what].has("shot") and gap <= worst[what][0]:
					await _shot(lv, m, r, i, turn, "%s/%s_%s_%s.png" % [_shots, w, m.id, what])
	for what: String in worst:
		print("%-10s %-7s %-6s %.2f m to spare, least at %s" % [w, m.id, what, worst[what][0], worst[what][1]])


## All ice frozen, all leaves and stones out, and the wheels turned so many quarters.
func _open(m: Crag, r: int, turn: int) -> void:
	var d: Dictionary = m._nodes[r]
	for w: Node3D in d.get("wheels", []):
		w.rotation.z = -PI / 2 * turn
	for q in d.get("ice", {}):
		(d.ice[q] as Node3D).visible = true
		(d.ice[q] as Node3D).scale = Vector3.ONE
	for q: Array in d.get("leaves", []):
		(q[0].get_child(0) as Node3D).rotation = Vector3.ZERO
		(q[0].get_child(0) as Node3D).scale = Vector3.ONE
	for q: Array in d.get("stones", []):
		(q[0] as Node3D).position.z = -Crag.BACK * r + 0.28


## What carries somebody on this block, or "" if nothing ever does.
func _what(l: Climb, i: int, turn: int) -> String:
	var c := l.g[i]
	match c:
		"o": return "hold"
		"r": return "ring"
		"w": return "ice"
		"s", "t": return "stone"
	if l.rule == 3 and l.num[i] in range(0, 6):
		return "leaf"
	var j: int = l.wheel_of[i]
	if l.rule == 2 and j >= 0 and l.slot_of[i] >= 0 and l.wh[j][2] >> ((l.slot_of[i] - 2 * turn + 16) % 8) & 1 == 1:
		return "knob"
	return ""


## Everything of a wall that one can see, as triangles in its own space.
func _triangles(m: Crag, r: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var low := m._bottom[r] - 0.5
	var high := m._bottom[r + 1] + 0.5
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if not n.is_visible_in_tree() or n.mesh == null or n.mesh is QuadMesh or n.mesh is TextMesh:
			continue
		if m._beam and m._beam.is_ancestor_of(n) or m._marks.any(func(k): return k == n or k.is_ancestor_of(n)) or m._hail.any(func(k): return k[0] == n or k[0].is_ancestor_of(n)):
			continue
		var t := m.global_transform.affine_inverse() * n.global_transform
		var f := n.mesh.get_faces()
		for k in f.size():
			f[k] = t * f[k]
		for k in range(0, f.size(), 3):
			var y := (f[k].y + f[k + 1].y + f[k + 2].y) / 3.0
			if y > low and y < high:
				out.append_array([f[k], f[k + 1], f[k + 2]])
	return out


## How far the nearest thing comes out towards that part of somebody hanging at p.
func _front(tris: PackedVector3Array, p: Vector3, part: Array) -> float:
	var near := PackedVector3Array()
	for k in range(0, tris.size(), 3):
		var a := tris[k]
		var b := tris[k + 1]
		var c := tris[k + 2]
		if maxf(a.x, maxf(b.x, c.x)) > p.x - WIDE and minf(a.x, minf(b.x, c.x)) < p.x + WIDE and maxf(a.y, maxf(b.y, c.y)) > p.y + part[0] and minf(a.y, minf(b.y, c.y)) < p.y + part[1] and maxf(a.z, maxf(b.z, c.z)) < p.z + 1.0:
			near.append_array([a, b, c])
	var best := -INF
	for ix in 5:
		for iy in 9:
			var from := Vector3(p.x + (ix - 2) * WIDE * 0.5, p.y + lerpf(part[0], part[1], iy / 8.0), p.z + 1.0)
			for k in range(0, near.size(), 3):
				var hit: Variant = Geometry3D.ray_intersects_triangle(from, Vector3(0, 0, -1), near[k], near[k + 1], near[k + 2])
				if hit != null and (hit as Vector3).z > best:
					best = (hit as Vector3).z
	return best


func _shot(lv: Level, m: Crag, r: int, i: int, turn: int, file: String) -> void:
	var p := lv.players.coral as Player
	m.state = {"on": [false, true], "round": r, "s": [0, i, 0], "won": 0, "m": -1, "c": 0}
	m.apply({}, true)
	lv.active = "coral"
	p.teleport(m.to_global(m.spot(r, i)))
	var c := Camera3D.new()
	add_child(c)
	var at := m.to_global(m.spot(r, i)) + Vector3(0, 0.7, 0)
	c.fov = 40
	c.global_position = at + Vector3(3.0, 0.9, 1.4)
	c.look_at(at)
	c.make_current()
	for k in 40:
		await get_tree().process_frame
		_open(m, r, turn)
		c.make_current()
	get_viewport().get_texture().get_image().save_png(file)
	c.queue_free()
