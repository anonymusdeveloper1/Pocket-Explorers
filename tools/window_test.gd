extends Node
## The windows of the camera open where something hides you, and only there: what you hold in your hands stays whole, letters
## stay readable, a hop leaves no dark bar behind. The next round of a puzzle has windows as well, and so have a fight
## with wolves, and you while you raise the tool behind a wall. Afterwards everything has its usual material again.
## godot --headless --fixed-fps 60 --path . res://tools/window_test.tscn [-- hands hop nut rounds aim wolves tanks after]

var bad := 0
var lv: Level


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for t: String in ["hands", "hop", "nut", "rounds", "aim", "wolves", "tanks", "after"]:
		if a.is_empty() or t in a:
			await call("_" + t)
	print("WINDOW-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func check(what: String, ok: bool, more: Variant = "") -> void:
	bad += 0 if ok else 1
	print("  %-4s %s %s" % ["ok" if ok else "BAD", what, "" if ok else more])


func make(l: Level) -> void:
	lv = l
	lv.world_seed = 5
	lv.offline = true
	add_child(lv)
	await nap(0.4)
	lv.active = "orange"


func gone() -> void:
	remove_child(lv)
	lv.queue_free()
	await get_tree().process_frame


func nap(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func put(who: String, at: Vector3, yaw := 0.0) -> void:
	lv.players[who].teleport(at)
	lv.cam_yaw = yaw
	await nap(0.3)
	lv.eye.snap()
	await nap(0.5)


## How many nodes of this thing have a window now?
func open(id: String) -> int:
	return lv.eye.window._open.keys().filter(func(n): return is_instance_valid(n) and lv.parts[id].is_ancestor_of(n)).size()


func _hands() -> void:
	await make(Creek.new())
	var w: Weight = null
	for p: Part in lv.parts.values():
		if w == null and p is Weight:
			w = p
	await put("orange", Vector3(3.0, 1.05, 0.0))
	lv.set_state(w.id, {"at": "held", "by": "orange"})
	lv.players.orange.facing = 0.0 # toward the camera, so it is in front of you
	await nap(0.8)
	check("a weight in your hands stays whole", lv.players.orange.carrying == w.id and open(w.id) == 0, open(w.id))
	lv.set_state(w.id, {"at": "pad", "by": ""})
	var l: Part = lv.parts.lever_a
	await put("orange", l.global_position + Vector3(0.1, 0.05, -0.75))
	var free := open("lever_a")
	lv._use("orange", "lever_a", true, lv.players.orange.global_position)
	await nap(0.6)
	check("a lever that you hold stays whole", lv.players.orange.holding == "lever_a" and free > 0 and open("lever_a") == 0, [free, open("lever_a"), lv.players.orange.holding])
	await gone()


func _hop() -> void:
	for l: Level in [Creek.new(), Cliff.new()]:
		await make(l)
		var h := lv.players.orange as Player
		await put("orange", Vector3(2.0, 1.05, 0.0), 1.1)
		for i in 3:
			h.press_jump()
			h.jump_held = true
			await nap(0.7)
		h.jump_held = false
		lv.eye.window._show_cellar(lv.eye._ground)
		var c: Dictionary = lv.eye.window._cellars
		var seen := c.keys().filter(func(y): return c[y].visible)
		check("%s: after a hop there is one dark floor, at your feet" % lv.title(), seen == [1.0], [seen, c.keys()])
		await gone()


## The nut hovers over Coral's shield while she looks for the right trunk: she needs all the numbers then.
func _nut() -> void:
	await make(ElderTree.new())
	for who: String in ["orange", "coral"]:
		lv.set_state("tool_" + who, {"taken": true})
	lv.stage = 1
	lv.active = "coral"
	var m: Machine = lv.parts.puzzle
	await put("coral", Vector3(34.0, 16.05, -9.0))
	for i in 6: # real moves: the nut that hangs there now was in a trunk before
		if m.state.s[-2] >= 0:
			break
		var mv: int = m.logic().solve(m.state.s)[0]
		m.press(m.logic().who(mv), mv)
		await nap(2.6)
		m.busy = 0.0
	check("Elder Tree: a nut hangs over the shield", m.state.s[-2] >= 0, m.state.s)
	var letters := lv.find_children("*", "Label3D", true, false).filter(func(l): return m.is_ancestor_of(l))
	for p: Part in lv.parts.values():
		if p.id.begins_with("puzzle_"):
			letters += p.find_children("*", "Label3D", true, false)
	var worst := 1.0
	var where := Vector3.ZERO
	var looks := 0
	for x in range(27, 48, 4):
		for z: float in [-14.0, -10.5, -7.0]:
			if not lv.on_way(Vector3(x, 16, z)):
				continue
			await put("coral", Vector3(x, 16.05, z))
			looks += 1
			var faint := letters.filter(func(l): return is_instance_valid(l) and l.modulate.a < 0.95).size()
			if 1.0 - float(faint) / letters.size() < worst:
				worst = 1.0 - float(faint) / letters.size()
				where = Vector3(x, 16, z)
	check("Elder Tree: with the nut on the shield nearly all %d numbers stay clear, at %d places" % [letters.size(), looks], letters.size() > 4 and looks > 8 and worst > 0.7, [letters.size(), looks, worst, where])
	await gone()


## Behind the pieces of the second round you are seen as well as behind those of the first.
func _rounds() -> void:
	for q: Array in [[ElderTree.new(), "puzzle"], [Mine.new(), "golem"], [Clockwork.new(), "puzzle"], [Giant.new(), "puzzle"]]:
		await make(q[0])
		var m: Machine = lv.parts[q[1]]
		lv.stage = m.get_meta("stage", 1)
		for r in 2:
			lv.set_state(m.id, {"round": r, "s": m.rounds[r].start(), "won": r})
			await nap(0.6)
			var all := lv.find_children("*", "MeshInstance3D", true, false).filter(func(n): return m.is_ancestor_of(n) and n.mesh and n.mesh.has_meta("boxes") and n.material_override == null and SeeThrough._has_twin(n.mesh))
			var known := {}
			for e: Array in lv.eye.window._parts:
				known[e[0]] = true
			var new := all.filter(func(n): return not known.has(n))
			check("%s: all %d pieces of round %d can have a window" % [lv.title(), all.size(), r + 1], not all.is_empty() and new.is_empty(), new.size())
		await gone()


func _aim() -> void:
	await make(Cliff.new())
	for who: String in ["orange", "coral"]:
		lv.set_state("tool_" + who, {"taken": true})
	lv.stage = 1
	await put("orange", Vector3(52.5, 16.05, -9.0), -1.1)
	var hill := not lv.eye.window._open.is_empty()
	var shut := 0
	lv.press_gear(true)
	for i in 60:
		await get_tree().process_frame
		if lv.eye.global_position.distance_to(lv.players.orange.global_position + Vector3(0, 0.92, 0)) > 4.6 and (lv.eye.window._open.is_empty() or lv.eye.window.width < 1.0):
			shut += 1
	check("raising the tool behind a wall: the window stays until the camera has come round", hill and lv.players.orange.aim_on and shut == 0, [hill, lv.players.orange.aim_on, shut])
	check("over the shoulder everything is whole", lv.eye.window._open.is_empty(), lv.eye.window._open.size())
	lv.press_gear(false)
	await gone()


## With the wolves around, the sign at the entrance must not hide you.
func _wolves() -> void:
	await make(Cliff.new())
	for who: String in ["orange", "coral"]:
		lv.set_state("tool_" + who, {"taken": true})
	lv.stage = 1
	lv.players.orange.teleport(Vector3(37, 16.05, -7.6))
	lv.players.coral.teleport(Vector3(40, 16.05, -7.0))
	await nap(1.0)
	lv.players.orange.teleport(Vector3(29.4, 16.05, -14.2))
	await nap(0.2)
	lv.eye.snap()
	await nap(0.3)
	check("Eagle Cliff: behind the sign you are seen in a fight as well", lv.eye.kind == "fight" and not lv.eye.window._open.is_empty(), [lv.eye.kind, lv.eye.window._open.size()])
	await gone()


## The shaders with a window are slower, so nothing keeps them on. And the second time there is a window as well.
func _after() -> void:
	await make(Cliff.new())
	for i in 3:
		await put("orange", Vector3(52.5, 16.05, -9.0), -1.1)
		var hills := lv.eye.window._open.keys().filter(func(n): return n is MultiMeshInstance3D or lv.terrain.is_ancestor_of(n))
		var glassy := hills.filter(func(n): return n.material_override is ShaderMaterial and n.material_override.shader.resource_path.ends_with("_open.gdshader"))
		check("Eagle Cliff, time %d behind the hill: all %d pieces of it have a window" % [i + 1, hills.size()], hills.size() > 1 and glassy.size() == hills.size(), glassy.size())
		await put("orange", Vector3(2.0, 1.05, 0.0), 0.0)
		await nap(0.8)
	await gone()
	for l: Level in [Creek.new(), Mine.new(), Falls.new()]:
		await make(l)
		var all := lv.find_children("*", "GeometryInstance3D", true, false).filter(func(n): return n is MeshInstance3D or n is MultiMeshInstance3D)
		var look := func(n): return [n.material_override, range(n.mesh.get_surface_count()).map(func(i): return n.get_surface_override_material(i)) if n is MeshInstance3D and n.mesh else []]
		var was := {}
		for n: Node in all:
			was[n] = look.call(n)
		var opened := {}
		var r := RandomNumberGenerator.new()
		r.seed = 4
		var cells: Array = lv._way.keys()
		for i in 60: # everywhere, with the camera turned
			var c: Vector2i = cells[r.randi() % cells.size()]
			lv.players.orange.teleport(Vector3(c.x + 0.5, lv.terrain.height(c.x + 0.5, c.y + 0.5) + 0.05, c.y + 0.5))
			lv.cam_yaw = r.randf_range(-1.2, 1.2)
			lv.eye.snap()
			await nap(0.2)
			for n: Variant in lv.eye.window._open:
				opened[n] = true
		lv.eye.window._want.clear()
		for i in 80:
			lv.eye.window._wait = 9.0 # nothing is in the way any more
			await get_tree().physics_frame
		var left := opened.keys().filter(func(n): return is_instance_valid(n) and was.has(n) and look.call(n) != was[n])
		check("%s: %d things had a window, all have their usual material again" % [lv.title(), opened.size()], opened.size() > 5 and left.is_empty() and lv.eye.window._open.is_empty(), [left.size(), lv.eye.window._open.size()])
		await gone()


func _tanks() -> void:
	await make(Floodworks.new())
	var m: Machine = lv.parts.tanks
	lv.set_state("tanks", {"s": [0, 0, 9]})
	await nap(1.0)
	var t := m.to_global(m.spot(2))
	await put("orange", t + Vector3(0, 0.05, -2.2))
	var water: MeshInstance3D = m._water[2]
	check("Floodworks: you are seen through the water of a full tank", lv.eye.window._open.has(water), [lv.eye.kind, lv.players.orange.global_position, open("tanks")])
	await put("orange", t + Vector3(0, 0.05, 4.0))
	await nap(0.5)
	check("and it is whole again afterwards", not lv.eye.window._open.has(water) and water.material_override is StandardMaterial3D, water.material_override)
	await gone()
