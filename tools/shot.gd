extends Node
## Dev tool: res://tools/shot.tscn -- camp <home|lobby> out.png [seconds]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var n: Node3D
	if a[0] == "camp":
		n = Camp.new()
		add_child(n)
		n.show_view(a[1])
	if a[0] == "icon":
		n = Node3D.new()
		add_child(n)
		Atmosphere.add(n, Vector3(-32, 28, 0))
		for who in ["orange", "coral"]:
			var v := Avatar.create(who)
			v.position = Vector3(-0.44 if who == "orange" else 0.40, 0, 0.0 if who == "orange" else 0.35)
			v.rotation.y = 0.22 if who == "orange" else -0.25
			n.add_child(v)
			v.play("wave", 0.0)
			v.anim.seek(0.0 if who == "coral" else 0.25)
		var c := Camera3D.new()
		c.fov = 24
		n.add_child(c)
		c.look_at_from_position(Vector3(0, 1.35, 5.0), Vector3(0.0, 1.12, 0))
		c.make_current()
	await get_tree().create_timer(float(a[3]) if a.size() > 3 else 2.5).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(a[2])
	print("SHOT ", a[2], " fps=", Engine.get_frames_per_second(), " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
