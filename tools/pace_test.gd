extends Node
## Does the game draw coarser when the pictures come too slowly, and only then?
## godot --headless --path . res://tools/pace_test.tscn

func _ready() -> void:
	var bad := 0
	for slow: bool in [false, true]:
		Pace.step = 0
		get_viewport().scaling_3d_scale = 1.0
		var p := Pace.new()
		p.always = true
		p._rest = 0.0
		add_child(p)
		p.set_process(false)
		for i in 600: # ten seconds of pictures at 60, or at 33 a second
			p._process(0.0303 if slow else 0.0167)
		var s: float = get_viewport().scaling_3d_scale
		var ok := is_equal_approx(s, 0.6) if slow else is_equal_approx(s, 1.0)
		bad += 0 if ok else 1
		print("  %-4s %s pictures: the world is drawn at %.0f %%" % ["ok" if ok else "BAD", "slow" if slow else "fast", s * 100.0])
		p.queue_free()
	Pace.step = 0
	print("PACE-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)
