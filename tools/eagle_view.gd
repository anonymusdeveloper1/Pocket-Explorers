extends Node3D
## The storm eagle alone on a floor, to look at how it moves.
## godot --path . --write-movie out.avi --fixed-fps 30 res://tools/eagle_view.tscn -- <pose>:<seconds>:<rate>[:quick][:ground] ...

func _ready() -> void:
	Atmosphere.add(self, Vector3(-42, -28, 0), "alpine")
	var floor_ := Vox.node([[Vector3(0, -0.25, 0), Vector3(40, 0.5, 24), Color(0.86, 0.90, 0.96)]], 0.0)
	add_child(floor_)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 45
	var a := OS.get_cmdline_user_args()
	cam.position = Vector3(3.5, 5.2, 11.5)
	cam.look_at(Vector3(0, 3.0, 0))
	var r := EagleRig.new()
	add_child(r)
	r.place(Vector3(0, 2.6, 0), 0.0)
	var t := 0.0
	var at := Vector3(0, 2.6, 0)
	for step: String in a:
		var q := step.split(":")
		var left := float(q[1])
		var ground := q.size() > 4 and q[4] == "ground"
		if ground and at.y > 0.5:
			r.thump()
		if q[0] == "recoil":
			r.hit()
		if q[0] == "struggle":
			r.yank(1)
		while left > 0.0:
			var dt := get_process_delta_time()
			var to := Vector3(sin(t * 0.8) * 2.6, 0.0 if ground else 2.6 + sin(t * 1.3) * 0.3, 0)
			at = at.lerp(to, 1.0 - exp(-(16.0 if ground or q[0] == "stoop" else 3.0) * dt)) if not ground else Vector3(at.x, move_toward(at.y, 0.0, dt * 16.0), at.z)
			r.gaze = cam.position + Vector3(-6, -4, 0)
			r.step(dt, at, 0.0, q[0], float(q[2]) if q.size() > 2 else 1.2, float(q[3]) if q.size() > 3 and q[3] != "" else 1.0, ground)
			t += dt
			left -= dt
			await get_tree().process_frame
	get_tree().quit()
