extends Node
## Dev tool: a sheet of animation poses with the gear in hand.
## godot --path . res://tools/poses.tscn -- <orange|coral> out.png <back|front> clip:time:tool ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var n := Node3D.new()
	add_child(n)
	Atmosphere.add(n, Vector3(-42, 28 if a[2] == "front" else 152, 0))
	var list := a.slice(3)
	var cols := 8
	for i in list.size():
		var q := list[i].split(":")
		var v := Avatar.create(a[0])
		v.position = Vector3((i % cols - (cols - 1) * 0.5) * 1.75, -(i / cols) * 2.35, 0)
		n.add_child(v)
		if a[2] == "back":
			v.rotation.y = PI - 0.5
		else:
			v.rotation.y = 0.5
		if q.size() > 2:
			v.set_gear(q[2])
			v.hold_gear(q[3] != "back" if q.size() > 3 else true)
		v.play(q[0], 0.0)
		v.anim.seek(float(q[1]), true)
		v.anim.speed_scale = 0.0
		var l := Glyphs.label(list[i], 0.22)
		l.position = v.position + Vector3(0, -0.2, 0.5)
		n.add_child(l)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 2.35 * ceilf(float(list.size()) / cols) + 0.3
	n.add_child(c)
	c.position = Vector3(0, 1.9 - c.size * 0.5 + 0.1, 12)
	c.make_current()
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()
