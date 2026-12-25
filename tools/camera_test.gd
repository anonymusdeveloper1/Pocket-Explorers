extends Node
## Puts an explorer on every place of every challenge where one can stand and looks what pulls the camera
## in there. That may only be something you can see: walls that only hold explorers belong on Level.THIN.
## Then it comes to a second machine and to a second climbing wall, at 60 and at 30 pictures a second: the
## camera has to go there on the short way, not past the last one.
## godot --headless --path . res://tools/camera_test.tscn [-- world ... --list]

const NEAR := 0.8 ## closer than this part of the usual distance is worth a look
var ALL := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant}

var bad := 0


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	for w: String in ALL:
		if a.any(func(q): return ALL.has(q)) and not w in a:
			continue
		var lv: Level = ALL[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		for i in 10:
			await get_tree().physics_frame
		_look(w, lv, a.has("--list"))
		for rate: float in [60.0, 30.0]:
			_swing(w, lv, rate)
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("CAMERA-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func _look(w: String, lv: Level, list: bool) -> void:
	var tool: Node = load("res://tools/through_test.gd").new()
	var seen: Dictionary = tool._bins(lv)
	tool.free()
	var space := lv.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.30
	body.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = Level.BUMP | Level.BEAST
	var p: Player = lv.players.orange
	lv.active = "orange"
	lv.cam_yaw = 0.0
	var machines: Array = lv.parts.values().filter(func(m): return m is Machine)
	var spots := 0
	var close := 0
	var by := {} ## what is in the way -> [how often, the smallest part of the way, where the explorer stands, where it is hit]
	var area := lv.walk_area()
	var x := float(area.position.x)
	while x < area.end.x:
		var z := float(area.position.y)
		while z < area.end.y:
			var y := lv.walk_height(x, z)
			z += 0.75
			if is_nan(y):
				continue
			var at := Vector3(x, y + 0.02, z - 0.75)
			q.transform = Transform3D(Basis(), at + Vector3(0, 0.78, 0))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			p.teleport(at)
			p.velocity = Vector3.ZERO
			for m: Machine in machines:
				if m.view_area.has_point(Vector2(at.x, at.z)):
					lv.stage = m.get_meta("stage")
			if not lv.camera_for(p, at).is_empty(): # a boss has a camera of its own
				continue
			spots += 1
			for i in 12:
				lv._place_camera(1.0)
			if lv._near > NEAR:
				continue
			close += 1
			var head := p.get_global_transform_interpolated().origin + Vector3(0, 1.1, 0)
			var eye := head + (lv.cam.global_position - head) / lv._near
			var r := PhysicsRayQueryParameters3D.create(head, eye, Level.SOLID)
			var h := space.intersect_ray(r)
			if h.is_empty(): # the ball of the camera touches something beside the line
				var ball := SphereShape3D.new()
				ball.radius = 0.3
				var b := PhysicsShapeQueryParameters3D.new()
				b.shape = ball
				b.collision_mask = Level.SOLID
				b.transform.origin = head.lerp(eye, minf(lv._near + 0.03, 1.0))
				var got := space.intersect_shape(b, 1)
				if got.is_empty():
					continue
				h = {"collider": got[0].collider, "position": b.transform.origin}
			var what: Node = h.collider
			if what == lv.terrain or lv.terrain.is_ancestor_of(what):
				continue
			if _seen(seen, h.position):
				continue
			var n := _name(lv, what)
			var e: Array = by.get(n, [0, 1.0, at, h.position])
			e[0] += 1
			if lv._near < e[1]:
				e[1] = lv._near
				e[2] = at
				e[3] = h.position
			by[n] = e
		x += 0.75
	bad += by.size()
	print("  %-4s %-12s %4d places, the camera is closer at %d, because of something unseen at %d" % ["ok" if by.is_empty() else "BAD", w, spots, close, by.values().reduce(func(s, e): return s + e[0], 0)])
	for n: String in by:
		print("         %4d times, down to %.0f %%, e.g. from %s, hit at %s: %s" % [by[n][0], by[n][1] * 100.0, (by[n][2] as Vector3).snappedf(0.1), (by[n][3] as Vector3).snappedf(0.1), n])
	if list:
		print("         machines: ", machines.map(func(m): return m.id))


func _swing(w: String, lv: Level, rate: float) -> void:
	var p: Player = lv.players.orange
	var k := 1.0 - exp(-6.5 / rate)
	var machines: Array = lv.parts.values().filter(func(m): return m is Machine and not m is Crag and m.view_area.size.x > 0.0)
	var worst := 0.0
	var where := ""
	var ways := 0
	for i in range(1, machines.size()):
		var m: Machine = machines[i]
		var at := Vector3(m.view_area.get_center().x, m.global_position.y, m.view_area.get_center().y)
		_rest_at(lv, machines[i - 1], Vector3(machines[i - 1].view_area.get_center().x, machines[i - 1].global_position.y, machines[i - 1].view_area.get_center().y))
		lv.stage = m.get_meta("stage")
		lv._zoom = 0.0 # some way without any machine in between
		lv._zoom_v = 0.0
		p.teleport(at)
		lv._focus = at + Vector3(0, 0.95, 0)
		ways += int(lv.machine_near() == m)
		var far := _track(lv, k, rate)
		if far > worst:
			worst = far
			where = m.id
	var walls: Array = lv.parts.values().filter(func(m): return m is Crag)
	if walls.size() > 1 and lv is Ascent and not lv is Cliff:
		p.mount = walls[0]
		for i in 40:
			lv._place_camera(1.0)
		p.mount = null
		lv._climb = 0.0
		var foot: Vector3 = walls[1].global_position + Vector3(0, 0.1, 1.5)
		p.teleport(foot)
		lv._focus = foot
		lv._zoom = 0.0
		lv._place_camera(0.2)
		p.mount = walls[1]
		ways += 1
		var far := _track(lv, k, rate)
		p.mount = null
		if far > worst:
			worst = far
			where = walls[1].id
	var ok := worst < 1.5
	bad += 0 if ok else 1
	print("  %-4s %-12s at %.0f pictures a second the camera strays %.1f m on %d ways %s" % ["ok" if ok else "BAD", w, rate, worst, ways, where])


## The camera rests at this machine for a while.
func _rest_at(lv: Level, m: Machine, at: Vector3) -> void:
	lv.stage = m.get_meta("stage")
	(lv.players.orange as Player).teleport(at)
	for i in 30:
		lv._place_camera(1.0)


## Two seconds of camera: how far it goes to the side beyond where it comes from and where it ends.
func _track(lv: Level, k: float, rate: float) -> float:
	lv._place_camera(k)
	var xs := [lv.cam.global_position.x]
	for i in int(rate * 2.0):
		lv._place_camera(k)
		xs.append(lv.cam.global_position.x)
	return maxf(maxf(xs[0], xs[-1]) * -1.0 + xs.max(), minf(xs[0], xs[-1]) - xs.min())


## Is there anything to see within half a metre?
func _seen(bins: Dictionary, at: Vector3) -> bool:
	var c := Vector3i(floori(at.x / 0.25), floori(at.y / 0.25), floori(at.z / 0.25))
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			for dz in range(-2, 3):
				if bins.has(c + Vector3i(dx, dy, dz)):
					return true
	return false


func _name(lv: Level, n: Node) -> String:
	var p := n
	while p and p != lv:
		if p is Part:
			return "part %s, body %s" % [p.id, n.name]
		p = p.get_parent()
	return "%s %s at %s" % [n.get_class(), n.name, (n as Node3D).global_position.snappedf(0.1)]
