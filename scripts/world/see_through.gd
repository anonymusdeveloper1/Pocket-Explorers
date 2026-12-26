class_name SeeThrough
extends RefCounted
## Nothing hides your explorer: whatever stands between it and the camera, or right in front of the camera, gets a
## soft window (shaders/see_through.gdshaderinc) for as long as it is in the way. Everything built with `Vox` knows
## its boxes, so it is exactly known what covers what. The materials with a window are only put on where one is open.

const EVERY := 0.07 ## seconds between two looks
const WIDE := 1.4 ## the window, in metres round the middle of the explorer
const CELL := 4.0
const NEAR := 0.9 ## closer than this to the camera things open too...
const LEAVES := 4.8 ## ...and the crowns of trees from here on

var level: Level
var _still := {} ## cell -> things that never move: [node, where it is, from there to the world and back, its boxes]
var _parts: Array = [] ## things of the puzzles: [node, its size, its boxes, which part, a material of its own]
var _grass: Array = []
var _tops := {} ## node -> the whole thing it belongs to...
var _many := {} ## ...and that thing -> all its nodes
var _signs := {} ## node -> letters and pictures over that thing, while its window is open
var _faded := {} ## letters that are faint because they lie in the window
var _new: Array[Node] = [] ## built in the middle of the game, like the next round of a puzzle
var _ready := false
var _wait := 0.0
var _want := {} ## what is in the way now
var _open := {} ## node -> how far its window is open
var width := WIDE ## how wide the window is now: over the shoulder there is none
var _cellars := {} ## height of a floor -> the dark ground inside the hills around it
var blind := false ## for a control run of the tests


func _init(l: Level) -> void:
	level = l


## Everything that can hide somebody, once the plants have found their places.
func _gather() -> void:
	_ready = true
	for n: Node in level.find_children("*", "GeometryInstance3D", true, false):
		_learn(n, false)
	var floors := {} # height -> how many square metres of the way lie there
	for c: Vector2i in level._way:
		var y := roundf(level.terrain.height(c.x + 0.5, c.y + 0.5))
		floors[y] = floors.get(y, 0) + 1
	for y: float in floors:
		if floors[y] >= 12:
			_cellar(y)
	_warm_up()
	level.get_tree().node_added.connect(_added)


func _added(n: Node) -> void:
	if n is MeshInstance3D or n is MultiMeshInstance3D:
		_new.append(n)


func _forget() -> void:
	_parts = _parts.filter(func(e): return is_instance_valid(e[0]))
	for n: Variant in _tops.keys():
		if not is_instance_valid(n):
			_tops.erase(n)
	for top: Variant in _many.keys():
		if is_instance_valid(top):
			_many[top] = _many[top].filter(func(n): return is_instance_valid(n))
		else:
			_many.erase(top)


## later: it was built in the middle of the game. Then only things of the puzzles count, everything else is an effect.
## Says if it can have a window.
func _learn(n: Node, later: bool) -> bool:
	if level.terrain.is_ancestor_of(n) or not (n is MeshInstance3D or n is MultiMeshInstance3D):
		return false
	var m: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n.multimesh else null)
	var own: Material = n.material_override # like the water in a tank
	if m == null or not (m.has_meta("boxes") or own and m is BoxMesh) or (Vox.twin(own) == null if own else not _has_twin(m)):
		return false
	var up := n.get_parent()
	var top: Node = n # the whole thing it belongs to
	while up and up != level and not up is Part and not up is Player:
		top = up
		up = up.get_parent()
	if up == null or up is Player or up is Creature or later and not up is Part:
		return false
	if n.has_meta("soft"): # grass and flowers go with the ground they stand on; a tall flower can hide somebody as well
		_grass.append(n)
	var boxes: Array = m.get_meta("boxes").map(func(b): return AABB(b[0] - b[1] * 0.5, b[1])) if m.has_meta("boxes") else [m.get_aabb()]
	top = up if up is Part else top
	_tops[n] = top
	_many.get_or_add(top, []).append(n)
	if up is Part:
		_parts.append([n, m.get_aabb(), boxes, up, own])
		return true
	for t: Transform3D in (n.get_meta("places", []) if n is MultiMeshInstance3D else [Transform3D()]):
		var g: Transform3D = (n as Node3D).global_transform * t
		var a: AABB = g * m.get_aabb()
		if a.size.y < 0.5 or a.size.x > 90.0:
			continue
		var e := [n, a, g.affine_inverse(), boxes, LEAVES if _leaves(m) else (3.0 if n.has_meta("soft") else NEAR)]
		for x in range(floori(a.position.x / CELL), floori(a.end.x / CELL) + 1):
			for z in range(floori(a.position.z / CELL), floori(a.end.z / CELL) + 1):
				var c := Vector2i(x, z)
				if not _still.has(c):
					_still[c] = []
				_still[c].append(e)
	return true


## All nodes that open together with this one: the whole thing, when it is a small one. The pieces of a puzzle stand for
## themselves.
func _kin(n: Node) -> Array:
	var top: Variant = _tops.get(n)
	if not is_instance_valid(top) or top is Machine or _many[top].size() >= 14:
		return []
	return _many[top]


## The graphics card gets to know every material with a window while the picture is still dark, or the first window
## of a game would make it stutter.
func _warm_up() -> void:
	var known := {}
	var some: Array[Node3D] = []
	for n: Node in level.find_children("*", "GeometryInstance3D", true, false):
		var many := n is MultiMeshInstance3D
		if not many and not n is MeshInstance3D:
			continue
		var m: Mesh = (n.multimesh.mesh if n.multimesh else null) if many else n.mesh
		for i in m.get_surface_count() if m else 0:
			var t := Vox.twin(n.material_override if n.material_override else m.surface_get_material(i)) as ShaderMaterial
			if t == null or many and i > 0:
				continue
			var key := [t.shader, m.surface_get_format(i) if m is ArrayMesh else -1, many]
			if known.has(key):
				continue
			known[key] = true
			var c: GeometryInstance3D
			if many:
				c = MultiMeshInstance3D.new()
				c.multimesh = MultiMesh.new()
				c.multimesh.transform_format = MultiMesh.TRANSFORM_3D
				c.multimesh.mesh = m
				c.multimesh.instance_count = 1
				c.multimesh.set_instance_transform(0, Transform3D())
				c.material_override = t
			else:
				c = MeshInstance3D.new()
				c.mesh = m
				c.set_surface_override_material(i, t)
			c.scale = Vector3.ONE * 0.0003
			c.position = Vector3(0, 0, -1.5)
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.set_meta("soft", true)
			some.append(c)
	for c in some:
		level.eye.add_child(c)
	level.get_tree().create_timer(0.7).timeout.connect(func():
		for c in some:
			if is_instance_valid(c):
				c.queue_free())


static func _leaves(m: Mesh) -> bool:
	var s := m.surface_get_material(0) as ShaderMaterial
	return s != null and s.shader.resource_path.ends_with("foliage.gdshader") and m.get_aabb().size.y > 1.6


static func _has_twin(m: Mesh) -> bool:
	return range(m.get_surface_count()).any(func(i): return Vox.twin(m.surface_get_material(i)) != null)


## Every picture. feet: where the explorer stands, ground: the height it stood on last.
func look(feet: Vector3, eye: Vector3, kind: String, delta: float, ground := feet.y) -> void:
	if not _ready:
		if not level.settled:
			return
		_gather()
	var mid := feet + Vector3(0, 0.92, 0)
	width = WIDE * (smoothstep(3.2, 4.4, eye.distance_to(mid)) if kind == "aim" else 1.0)
	RenderingServer.global_shader_parameter_set("see_at", Vector4(mid.x, mid.y, mid.z, maxf(width, 0.001)))
	RenderingServer.global_shader_parameter_set("see_from", Vector4(eye.x, eye.y, eye.z, feet.y))
	if blind:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		if not _new.is_empty():
			var some := false
			for n: Variant in _new:
				some = is_instance_valid(n) and n.is_inside_tree() and _learn(n, true) or some
			_new.clear()
			if some: # then others have gone
				_forget()
		_want.clear()
		_find(feet, eye, kind, ground)
		for n: Variant in _want.keys():
			for k: Variant in _kin(n):
				if is_instance_valid(k):
					_want[k] = true
	for n: Variant in _want: # something may have gone since the last look
		if is_instance_valid(n) and not _open.has(n):
			_open[n] = 0.0
			_put_on(n, true)
			var top: Variant = _tops.get(n)
			if is_instance_valid(top) and (top is Part or _many[top].size() < 14):
				_signs[n] = top.find_children("*", "Label3D", true, false) + top.find_children("*", "Sprite3D", true, false)
	var fade := {}
	for n: Variant in _open.keys():
		if not is_instance_valid(n):
			_open.erase(n)
			_signs.erase(n)
			continue
		var k: float = move_toward(_open[n], 1.0 if _want.has(n) else 0.0, delta / (0.16 if _want.has(n) else 0.32))
		_open[n] = k
		n.set_instance_shader_parameter("see", smoothstep(0.0, 1.0, k))
		for s: Variant in _signs.get(n, []):
			if is_instance_valid(s):
				fade[s] = maxf(fade.get(s, 0.0), k * _in_window(s.global_position, mid, eye))
		if k <= 0.0:
			_open.erase(n)
			_signs.erase(n)
			_put_on(n, false)
	for s: Variant in _faded:
		if is_instance_valid(s) and not fade.has(s):
			fade[s] = 0.0
	_faded.clear()
	for s: Node3D in fade: # letters stay readable
		s.modulate.a = 1.0 - 0.5 * fade[s]
		if s is Label3D:
			s.outline_modulate.a = 1.0 - 0.5 * fade[s]
		if fade[s] > 0.0:
			_faded[s] = true


## Does a sign hang in the window? 0 to 1.
func _in_window(at: Vector3, mid: Vector3, eye: Vector3) -> float:
	var way := mid - eye
	var far := maxf(way.length(), 0.01)
	var along := (at - eye).dot(way / far)
	return 0.0 if along < 0.0 or along > far - 0.3 else smoothstep(1.5, 0.8, at.distance_to(eye + way / far * along))


func _put_on(n: Node3D, on: bool) -> void:
	if on and n.material_override: # it has a material of its own, like the water in a tank
		n.set_meta("own_look", n.material_override)
		n.material_override = Vox.twin(n.material_override)
		return
	if n.has_meta("own_look"): # and gets it back, unless somebody has painted it anew in the meantime
		if n.material_override == Vox.twin(n.get_meta("own_look")):
			n.material_override = n.get_meta("own_look")
		n.remove_meta("own_look")
		return
	if n is MultiMeshInstance3D or level.terrain.is_ancestor_of(n):
		var m: Mesh = n.mesh if n is MeshInstance3D else n.multimesh.mesh
		n.material_override = Vox.twin(m.surface_get_material(0)) if on else null
		return
	for i in n.mesh.get_surface_count():
		n.set_surface_override_material(i, Vox.twin(n.mesh.surface_get_material(i)) if on else null)


# --- What is in the way ------------------------------------------------------------------------------

func _find(feet: Vector3, eye: Vector3, kind: String, ground: float) -> void:
	var lines := [] # from the camera to feet, body and head, but not quite: what you touch is not in the way
	if _helps(kind, eye.distance_to(feet)):
		for h: float in [0.35, 0.95, 1.5]:
			var to := feet + Vector3(0, h, 0)
			lines.append([eye, to + (eye - to).normalized() * 0.55])
	var in_hill := _behind_ground(lines, eye)
	if in_hill:
		_show_cellar(ground)
		for g: MeshInstance3D in level.terrain.grounds():
			var a := g.get_aabb().grow(WIDE)
			if a.has_point(eye) or lines.any(func(l): return a.intersects_segment(l[0], l[1])):
				_want[g] = true
		for g: Node in _grass:
			_want[g] = true
	var a := Vector2i(floori(minf(eye.x, feet.x) / CELL), floori(minf(eye.z, feet.z) / CELL))
	var b := Vector2i(floori(maxf(eye.x, feet.x) / CELL), floori(maxf(eye.z, feet.z) / CELL))
	for x in range(a.x - 1, b.x + 2):
		for z in range(a.y - 1, b.y + 2):
			for e: Array in _still.get(Vector2i(x, z), []):
				if not _want.has(e[0]) and _covers(e[1], e[2], e[3], lines, eye, _open.has(e[0]), e[4]):
					_want[e[0]] = true
	var mid := (eye + feet) * 0.5
	var reach := eye.distance_to(feet) * 0.5 + 3.0
	var me := level.me()
	for e: Array in _parts:
		if not is_instance_valid(e[0]):
			continue
		var n: Node3D = e[0]
		var g := n.global_transform
		if g.origin.distance_to(mid) > reach + (e[1] as AABB).size.length() * 0.5 or not n.is_visible_in_tree() or n.material_override != e[4] and not _open.has(n):
			continue
		if e[3].id != "" and e[3].id in [me.carrying, me.holding]: # what you hold in your hands stays whole
			continue
		var whole: AABB = g * (e[1] as AABB)
		if whole.position.y > feet.y + 1.0 and Vector2(whole.get_center().x - feet.x, whole.get_center().z - feet.z).length() < 0.8: # it hovers right over you
			continue
		if _covers(whole, g.affine_inverse(), e[2], lines, eye, _open.has(n), NEAR):
			_want[n] = true


## Not in a picture that is made for a boss or for the basket of the balloon, and not over the shoulder.
func _helps(kind: String, far: float) -> bool:
	match kind:
		"walk", "end", "wall": return true
		"aim": return far > 3.4
		"fight": return level.boss() == null
		"own": return level.me().cling != null
	return kind.begins_with("machine")


## Only the one at your feet: a floor higher up would lie across the window like a dark bar.
func _show_cellar(ground: float) -> void:
	var best := -INF
	for y: float in _cellars:
		if y <= ground + 0.6:
			best = maxf(best, y)
	for y: float in _cellars:
		_cellars[y].visible = y == best


## Hills are hollow. So that nobody looks into the empty sky through a window in one, there is a dark floor inside, at the
## height on which the explorer stands: one for every height of the way, made while the picture is still dark.
func _cellar(y: float) -> void:
	var left := {}
	for c: Vector2i in level.terrain.cols:
		if level.terrain.cols[c][0] > y + 0.5:
			left[c] = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var keys := left.keys()
	keys.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for c: Vector2i in keys:
		if not left.has(c):
			continue
		var w := 1
		while left.has(c + Vector2i(w, 0)):
			w += 1
		var d := 1
		while range(w).all(func(k): return left.has(c + Vector2i(k, d))):
			d += 1
		for a in w:
			for b in d:
				left.erase(c + Vector2i(a, b))
		for q: Vector2 in [Vector2(0, 0), Vector2(w, 0), Vector2(w, d), Vector2(0, 0), Vector2(w, d), Vector2(0, d)]:
			st.add_vertex(Vector3(c.x + q.x, y, c.y + q.y))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.21, 0.155, 0.165)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	var n := MeshInstance3D.new()
	n.name = "Cellar"
	n.mesh = st.commit()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	level.add_child(n)
	_cellars[y] = n


## What is open already has to be a bit further away to shut again, so nothing flickers at the edge.
func _covers(whole: AABB, back: Transform3D, boxes: Array, lines: Array, eye: Vector3, open: bool, near: float) -> bool:
	var more := 0.16 if open else 0.0
	var close := whole.grow(near + more).has_point(eye)
	if close and near > NEAR:
		return true
	var some := lines.filter(func(l): return whole.grow(more).intersects_segment(l[0], l[1]))
	if some.is_empty() and not close:
		return false
	var e := back * eye
	some = some.map(func(l): return [e, back * (l[1] as Vector3)])
	for b: AABB in boxes:
		var c := b.grow(more) if open else b
		if close and b.grow(near + more).has_point(e):
			return true
		for l: Array in some:
			if c.intersects_segment(l[0], l[1]):
				return true
	return false


func _behind_ground(lines: Array, eye: Vector3) -> bool:
	var t := level.terrain
	for l: Array in lines:
		var n := ceili((l[0] as Vector3).distance_to(l[1]) / 0.35)
		for i in n:
			var p: Vector3 = (l[1] as Vector3).lerp(l[0], float(i) / n)
			if t.height(p.x, p.z) > p.y + 0.03:
				return true
	for d: Vector2 in [Vector2.ZERO, Vector2(0.9, 0), Vector2(-0.9, 0), Vector2(0, 0.9), Vector2(0, -0.9)]:
		if t.height(eye.x + d.x, eye.z + d.y) > eye.y - 0.5:
			return true
	return false
