extends Node3D
## Dev tool: all kinds of ground, plants and things side by side, from where you see them in the game and from 3 metres.
## godot --path . --resolution 1280x720 res://tools/blocks_view.tscn -- <folder> [plants] [things] [ground] [mood]
## It also prints how many triangles each one has.

const KINDS := [["grass", "path", "stone", "slate", "dark", "crag", "ruin"], ["moss", "snow", "frost", "ice", "sand", "rock", "mossy"], ["wood", "plank", "brass", "iron", "bark", "leaf", "grass"]]

var cam := Camera3D.new()
var out := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	add_child(cam)
	cam.fov = 45
	var mood := "day"
	for m: String in ["dusk", "cave", "clock", "night", "alpine", "ice", "forest", "sunset"]:
		if a.has(m):
			mood = m
	Atmosphere.add(self, Vector3(-50, -36, 0), mood)
	for what: String in ["ground", "plants", "things"]:
		if a.size() < 2 or a.has(what):
			var n := Node3D.new()
			add_child(n)
			await call("_" + what, n)
			remove_child(n)
			n.queue_free()
	get_tree().quit()


func _shot(file: String, at: Vector3, from: Vector3) -> void:
	cam.position = at + from
	cam.look_at(at)
	cam.make_current()
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, file])
	print("VIEW ", file, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _ground(n: Node3D) -> void:
	var t := Terrain.new()
	n.add_child(t)
	for row in 3:
		for i in 7:
			var k: String = KINDS[row][i]
			t.fill(i * 6, row * 9, i * 6 + 5, row * 9 + 4, 1, k)
			t.fill(i * 6, row * 9 - 3, i * 6 + 5, row * 9, 4, k)
	t.fill(20, 40, 34, 50, 1, "grass")
	t.fill(20, 36, 34, 40, 4, "grass")
	t.fill(24, 40, 27, 50, 1, "path")
	t.fill(27, 44, 34, 46, 1, "path")
	t.build()
	for row in 3:
		for half in 2:
			await _shot("ground_%d%s" % [row + 1, "ab"[half]], Vector3(9.5 + half * 22.0, 1.4, row * 9 + 1.0), Vector3(0, 6.2, 9.4))
	await _shot("ground_near", Vector3(26.0, 1.0, 45.0), Vector3(0.6, 1.6, 2.5)) # 3 metres
	await _shot("ground_edge", Vector3(26.0, 1.0, 49.5), Vector3(0.6, 1.7, 2.6))
	await _shot("ground_wall", Vector3(29.0, 2.6, 40.0), Vector3(0.4, 1.0, 2.8))


func _count(m: Mesh) -> int:
	var k := 0
	for s in m.get_surface_count():
		k += m.surface_get_array_index_len(s) / 3 if m is ArrayMesh else 0
	return k


func _put(n: Node3D, m: Variant, at: Vector3, name_: String, s := 1.0) -> void:
	var g: Node3D = m if m is Node3D else null
	if g == null:
		g = MeshInstance3D.new()
		g.mesh = m
	var k := 0
	for q: Node in [g] + g.find_children("*", "MeshInstance3D", true, false):
		if q is MeshInstance3D and q.mesh:
			k += _count(q.mesh)
	print("TRIANGLES %-14s %d" % [name_, k])
	g.position = at
	g.scale *= s
	n.add_child(g)


func _plants(n: Node3D) -> void:
	var t := Terrain.new()
	n.add_child(t)
	t.fill(-14, -6, 14, 8, 1)
	t.build()
	for i in 3:
		_put(n, Props.tree_mesh(i), Vector3(-8 + i * 4.4, 1, -3), "tree %d" % i)
		_put(n, Props.tree_mesh(i, true), Vector3(5.2 + i * 3.4, 1, -4), "far tree %d" % i)
	_put(n, Props.bush_mesh(), Vector3(-5.5, 1, 1.5), "bush")
	_put(n, Props.bush_mesh(), Vector3(-3.8, 1, 0.6), "bush", 1.3)
	for i in 5:
		_put(n, Props.tuft_mesh(), Vector3(-2.4 + i * 0.9, 1, 1.0 + (i % 2) * 0.7), "tuft", 0.8 + i * 0.12)
	for i in 3:
		var c: Array = [[Color(0.70, 0.45, 0.95), Color(0.85, 0.65, 1.0)], [Color(1, 0.98, 0.94), Color(1.0, 0.75, 0.15)], [Color(1.0, 0.80, 0.12), Color(1.0, 0.60, 0.1)]][i]
		_put(n, Props.flower_mesh(c[0], c[1]), Vector3(-1.2 + i * 1.2, 1, 3.2), "flower %d" % i)
		_put(n, Props.flower_mesh(c[0], c[1]), Vector3(2.6 + i * 1.1, 1, 1.6), "flower %d" % i, 1.2)
	_put(n, Props.rock_mesh(0), Vector3(3.8, 1, 3.4), "rock 0")
	_put(n, Props.rock_mesh(1), Vector3(5.4, 1, 3.0), "rock 1")
	_put(n, Props.fence_mesh(), Vector3(-4.6, 1, 3.6), "fence")
	_put(n, Props.fence_mesh(), Vector3(-6.8, 1, 3.6), "fence")
	_put(n, Props.cloud_mesh(0), Vector3(-6, 9, -26), "cloud")
	await _shot("plants", Vector3(0, 2.2, 0), Vector3(0, 6.0, 11.5))
	await _shot("plants_near", Vector3(0, 1.3, 2.4), Vector3(0.4, 1.4, 3.0))
	await _shot("trees_near", Vector3(-5.6, 3.6, -3), Vector3(1.0, 1.5, 7.0))


func _things(n: Node3D) -> void:
	var t := Terrain.new()
	n.add_child(t)
	t.fill(-14, -6, 14, 8, 1, "path")
	t.build()
	var l: Array = [["crate", Props.crate()], ["small crate", Props.crate(0.7)], ["lantern", Props.lantern()], ["bench", Props.bench()], ["campfire", Props.campfire()], ["weight cube", Props.weight("cube")], ["weight pips", Props.weight("p4")], ["weight sign", Props.weight("g3")], ["socket", Props.socket("cube")], ["pad", Props.pad(Props.TEAL)], ["pedestal", Props.pedestal(Props.GOLD)]]
	for i in l.size():
		_put(n, l[i][1], Vector3(-7.5 + (i % 6) * 2.6, 1, 0.4 + (i / 6) * 2.4), l[i][0])
	_put(n, Props.arch(), Vector3(-5, 1, -3.4), "arch")
	var d := Props.gate_doors()
	for i in 2:
		_put(n, d[i], Vector3(-6.2 if i == 1 else -3.8, 1, -3.4), "door")
	_put(n, Props.tent(), Vector3(5, 1, -3.2), "tent")
	_put(n, Props.fence_mesh(), Vector3(0.2, 1, -3.2), "fence")
	await _shot("things", Vector3(-0.6, 1.6, 0), Vector3(0, 5.6, 9.6))
	await _shot("things_near", Vector3(-5.4, 1.4, 0.6), Vector3(0.6, 1.4, 3.0))
	await _shot("things_far", Vector3(-4.8, 2.6, -3.4), Vector3(1.0, 1.0, 6.0))
