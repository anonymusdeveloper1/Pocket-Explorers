extends Node
## Looks for things that stand inside each other: parts, signs, lanterns, crates, plants. Also for faces that lie in the same
## plane and flicker, for things that hover over the ground, and for signs in the air that are hidden inside something.
## godot --headless --path . res://tools/overlap_test.tscn -- <world> [seed] [--shots <folder>]   (pictures need a window)

const DEEP := 0.10 ## so many metres two things may stick in each other
const WORLDS := ["creek", "switchworks", "lighthouse", "floodworks", "skyrail", "grove", "mine", "observatory", "cliff", "falls", "clockwork", "tree", "giant", "tutorial", "ruins", "lagoon", "meadow", "penguins", "seasons"]
var lv: Level
var all: Array = [] ## one entry for every box: {o: whose, n: node, t: place, s: size, a: aabb, c: colour}
var found: Array = [] ## [kind, what, where, how much]


func _ready() -> void:
	Settings.keep = false
	var a := OS.get_cmdline_user_args()
	var w: String = a[0]
	lv = [Creek, Switchworks, Lighthouse, Floodworks, Skyrail, Grove, Mine, Observatory, Cliff, Falls, Clockwork, ElderTree, Giant, Tutorial, Ruins, Lagoon, Meadow, PenguinPass, SeasonShore][WORLDS.find(w)].new()
	lv.world_seed = int(a[1]) if a.size() > 1 and a[1].is_valid_int() else 7
	lv.offline = true
	add_child(lv)
	while not lv.settled:
		await get_tree().physics_frame
	await get_tree().create_timer(0.6).timeout
	_collect()
	_pairs()
	_hover()
	_labels()
	found.sort_custom(func(p, q): return p[0] < q[0] or p[0] == q[0] and p[3] > q[3])
	print("OVERLAP-TEST %s %d: %d boxes, %d findings" % [w, lv.world_seed, all.size(), found.size()])
	for f: Array in found:
		print("  %-7s %5.2f  %s  at %s" % [f[0], f[3], f[1], (f[2] as Vector3).snappedf(0.1)])
	if "--shots" in a:
		await _shots(a[a.find("--shots") + 1], w)
	get_tree().quit()


func _owner(n: Node) -> String:
	var q := n
	while q and q != lv:
		if q is Part:
			return "%s(%s)" % [q.id, (q.get_script() as GDScript).get_global_name() if (q.get_script() as GDScript).get_global_name() else "part"]
		q = q.get_parent()
	q = n
	while q.get_parent() != lv and q.get_parent() != null:
		q = q.get_parent()
	return "%s#%d" % [q.name if not str(q.name).begins_with("@") else "decor", q.get_index()]


func _near(at: Vector3) -> bool: return lv.near_way(at, 3)


func _collect() -> void:
	for n: Node in lv.find_children("*", "GeometryInstance3D", true, false):
		if n is Label3D or n is Sprite3D or not (n as Node3D).is_visible_in_tree() or lv.terrain.is_ancestor_of(n) or n.has_meta("soft"):
			continue
		if n.get_parent() is Avatar or lv.players.orange.is_ancestor_of(n) or lv.players.coral.is_ancestor_of(n):
			continue
		var m: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		if m == null or not m.has_meta("boxes"):
			continue
		var g := (n as Node3D).global_transform
		var places: Array = [Transform3D()] if n is MeshInstance3D else n.get_meta("places", [])
		for i in places.size():
			var t: Transform3D = g * places[i]
			if not _near(t * m.get_aabb().get_center()):
				continue
			var o := _owner(n) + ("" if n is MeshInstance3D else ":%d" % i)
			var nr := -1
			for b: Array in m.get_meta("boxes"):
				nr += 1
				var bt := t * Transform3D(Basis(), b[0])
				var s: Vector3 = b[1] + Vector3.ONE * Vox.EVEN * (nr % 11)
				all.append({"o": o, "n": n, "t": bt.orthonormalized(), "s": s * bt.basis.get_scale(), "a": t * AABB(b[0] - s * 0.5, s), "c": b[2], "part": o.ends_with(")")})


## How deep two boxes stick in each other, 0 when they do not touch.
static func deep(p: Dictionary, q: Dictionary) -> float:
	var axes := [p.t.basis.x, p.t.basis.y, p.t.basis.z, q.t.basis.x, q.t.basis.y, q.t.basis.z]
	for i in 3:
		for j in 3:
			var x: Vector3 = p.t.basis[i].cross(q.t.basis[j])
			if x.length() > 0.02:
				axes.append(x.normalized())
	var least := INF
	var d: Vector3 = q.t.origin - p.t.origin
	for x: Vector3 in axes:
		var r := 0.0
		for i in 3:
			r += absf(p.t.basis[i].dot(x)) * p.s[i] * 0.5 + absf(q.t.basis[i].dot(x)) * q.s[i] * 0.5
		least = minf(least, r - absf(d.dot(x)))
		if least <= 0.0:
			return 0.0
	return least


func _pairs() -> void:
	var own := OS.get_cmdline_user_args().has("--own") # also faces that flicker inside of one and the same thing
	var grid := {}
	for i in all.size():
		var a: AABB = all[i].a
		for x in range(floori(a.position.x / 2.0), floori(a.end.x / 2.0) + 1):
			for z in range(floori(a.position.z / 2.0), floori(a.end.z / 2.0) + 1):
				var k := Vector2i(x, z)
				if not grid.has(k):
					grid[k] = []
				grid[k].append(i)
	var worst := {}
	var flat := {}
	var seen := {}
	for k: Vector2i in grid:
		var c: Array = grid[k]
		for i in c.size():
			var p: Dictionary = all[c[i]]
			for j in range(i + 1, c.size()):
				var q: Dictionary = all[c[j]]
				if not (p.a as AABB).grow(0.003).intersects(q.a) or p.o == q.o and not own:
					continue
				var id := Vector2i(mini(c[i], c[j]), maxi(c[i], c[j]))
				if seen.has(id):
					continue
				seen[id] = true
				var name_: String = "%s | %s" % ([p.o, q.o] if p.o < q.o else [q.o, p.o])
				var in_: float = deep(p, q) if p.o != q.o else 0.0
				if in_ > DEEP and (not worst.has(name_) or worst[name_][0] < in_):
					worst[name_] = [in_, (p.a as AABB).intersection(q.a).get_center()]
				var fl := _flicker(p, q)
				if fl > 0.03 and (not flat.has(name_) or flat[name_][0] < fl):
					flat[name_] = [fl, (p.a as AABB).intersection((q.a as AABB).grow(0.01)).get_center()]
	for n: String in worst:
		found.append(["INSIDE", n, worst[n][1], worst[n][0]])
	for n: String in flat:
		found.append(["FLICKER", n, flat[n][1], flat[n][0]])


## Square metres on which two upright boxes of different colours show their faces in the same plane.
func _flicker(p: Dictionary, q: Dictionary) -> float:
	if p.t.basis.y.y < 0.999 or q.t.basis.y.y < 0.999 or (p.c as Color).is_equal_approx(q.c) or absf(fmod(absf(p.t.basis.x.x), 1.0)) > 0.001 and absf(p.t.basis.x.x) < 0.999 or absf(q.t.basis.x.x) > 0.001 and absf(q.t.basis.x.x) < 0.999:
		return 0.0
	var a: AABB = p.a
	var b: AABB = q.a
	var lo := a.position.max(b.position)
	var hi := a.end.min(b.end)
	var d := hi - lo
	var best := 0.0
	if d.x > 0.02 and d.z > 0.02 and absf(a.end.y - b.end.y) < 0.0004:
		best = d.x * d.z
	if d.y > 0.02 and d.z > 0.02 and (absf(a.end.x - b.end.x) < 0.0004 or absf(a.position.x - b.position.x) < 0.0004):
		best = maxf(best, d.y * d.z)
	if d.y > 0.02 and d.x > 0.02 and absf(a.end.z - b.end.z) < 0.0004:
		best = maxf(best, d.y * d.x)
	return best


## Decorations whose lowest box has neither ground nor another thing below it, and parts that sink into the ground.
func _hover() -> void:
	var whole := {}
	for b: Dictionary in all:
		whole[b.o] = b.a if not whole.has(b.o) else (whole[b.o] as AABB).merge(b.a)
	for o: String in whole:
		var a: AABB = whole[o]
		if a.size.x > 9.0 or a.size.z > 9.0:
			continue
		var ground := -99.0
		for x in 5:
			for z in 5:
				var h := lv.terrain.height(lerpf(a.position.x + 0.03, a.end.x - 0.03, x / 4.0), lerpf(a.position.z + 0.03, a.end.z - 0.03, z / 4.0))
				ground = maxf(ground, h)
		var gap := a.position.y - ground
		if ground < lv.terrain.water_y and a.position.y < lv.terrain.water_y + 0.06: # it swims, or stands in the water
			continue
		if gap > 0.06 and not o.ends_with("(Weight)") and not o.ends_with("(Mover)") and not o.ends_with("(Pal)"): # these float and ride
			var held := false
			for b: Dictionary in all:
				if b.o != o and (b.a as AABB).grow(0.06).intersects(a):
					held = true
					break
			if not held:
				found.append(["HOVERS", o, a.get_center(), gap])
		var mid := a.get_center()
		var under := lv.terrain.height(mid.x, mid.z)
		if under > a.position.y + 0.3 and not o.begins_with("gate"): # its foot is below the ground
			found.append(["SUNK", o, mid, under - a.position.y])


## A caption or picture in the air that sticks in a box of something else.
func _labels() -> void:
	for n: Node in lv.find_children("*", "SpriteBase3D", true, false) + lv.find_children("*", "Label3D", true, false):
		var at := (n as Node3D).global_position
		if not (n as Node3D).is_visible_in_tree() or not _near(at) or n is Label3D and n.text == "":
			continue
		var o := _owner(n)
		for b: Dictionary in all:
			if b.o != o and (b.a as AABB).grow(-0.02).abs().has_point(at):
				found.append(["LABEL", "%s \"%s\" in %s" % [o, n.text if n is Label3D else "picture", b.o], at, 0.0])
				break


## A close picture of every finding, eight on a sheet.
func _shots(folder: String, w: String) -> void:
	var c := Camera3D.new()
	add_child(c)
	c.fov = 45.0
	c.make_current()
	lv.set_process(false)
	for i in found.size():
		var at: Vector3 = found[i][2]
		c.global_position = at + Vector3(1.6, 2.6, 4.2)
		c.look_at(at)
		c.make_current()
		for k in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [folder, w, i])
