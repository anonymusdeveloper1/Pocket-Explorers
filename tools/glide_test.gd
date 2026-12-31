extends Node
## How the camera feels, in numbers. An explorer runs, turns, jumps and stops at chance places of every challenge
## with all gates open, and the camera is watched in every picture: a push is a sudden change of its speed, which the
## eye takes for a jolt; "close" is the smallest part of its usual distance it ever came to the explorer. Then the big
## changes one after the other: a puzzle, aiming, the finger that turns it, the end.
## godot --headless --fixed-fps 60 --path . res://tools/glide_test.tscn [-- world ... --runs 30 --list]

const PUSH := 5.0 ## metres a second from one picture to the next: more than this is a jolt
const CLOSE := 0.72
var ALL := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore, "tutorial": Tutorial}

var lv: Level
var p: Player
var was := Vector3.INF
var speed := Vector3.INF
var look_was := Vector3.ZERO
var turn := Vector3.INF
var jolts := 0
var worst := 0.0
var spin := 0.0
var close := 9.0
var near_time := 0
var frames := 0
var rest := 0.0
var bad := 0
var where := ""
var areas := {} ## machine -> where it takes the camera


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var runs: int = int(a[a.find("--runs") + 1]) if a.has("--runs") else 30
	for w: String in ALL:
		if a.any(func(q): return ALL.has(q)) and not w in a:
			continue
		lv = ALL[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		for i in 15:
			await get_tree().physics_frame
		for g: Part in lv.parts.values():
			if g is Gate:
				lv.set_state(g.id, {"open": true})
		areas = {}
		for m: Part in lv.parts.values(): # no machine takes the camera while running about
			if m is Machine and m.view_area.size.x > 0.0:
				areas[m] = m.view_area
				m.view_area = Rect2()
		p = lv.players.orange
		lv.active = "orange"
		lv.players.coral.collision_layer = 0
		await _wander(w, runs)
		await _changes(w)
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	print("GLIDE-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func fresh() -> void:
	was = Vector3.INF
	speed = Vector3.INF
	turn = Vector3.INF


func clear() -> void:
	fresh()
	jolts = 0
	worst = 0.0
	spin = 0.0
	close = 9.0
	near_time = 0
	frames = 0


## One picture. usual: the distance the camera has when nothing is in its way.
func watch(usual: float, note := "") -> void:
	await get_tree().process_frame
	var dt := get_process_delta_time()
	var c := lv.cam.global_position
	var x := p.get_global_transform_interpolated().origin
	var d := -lv.cam.global_basis.z
	if was != Vector3.INF:
		var v := (c - was) / dt
		var t := (d - look_was) / dt
		if speed != Vector3.INF:
			var push := (v - speed).length()
			if push > PUSH:
				jolts += 1
			if push > worst:
				worst = push
				where = "%s at %s, camera %s, picture %d%s" % [note, x.snappedf(0.1), c.snappedf(0.1), frames, " " + lv.eye.kind if "eye" in lv and lv.eye else ""]
			spin = maxf(spin, (t - turn).length())
		speed = v
		turn = t
	was = c
	look_was = d
	frames += 1
	if usual > 0.0:
		var part := c.distance_to(x + Vector3(0, 0.95, 0)) / usual
		close = minf(close, part)
		near_time += int(part < CLOSE)


func usual() -> float: return lv.camera_back(p.global_position).length()


func _wander(w: String, runs: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var spots := []
	for k in 3:
		for q: Part in lv.parts.values():
			if q.get_meta("stage", -1) == k and (q is Board or q is Lever or q is Weight or q is Slot or q is Knob or q is GearStand or q is Gate):
				spots.append([k, q.global_position])
	clear()
	for i in runs:
		var s: Array = spots[r.randi() % spots.size()]
		var at := Vector3.INF
		for n in 40:
			var q := (s[1] as Vector3) + Vector3(r.randf_range(-2.6, 2.6), 0, r.randf_range(-2.6, 2.6))
			var y := lv.walk_height(q.x, q.z)
			if not is_nan(y) and not p.test_move(Transform3D(Basis(), Vector3(q.x, y + 0.06, q.z)), Vector3(0, 0.05, 0)):
				at = Vector3(q.x, y + 0.06, q.z)
				break
		if at == Vector3.INF:
			continue
		p.teleport(at)
		for n in 45:
			await get_tree().process_frame
		fresh()
		var to := s[1] as Vector3 - at # round the thing, so it comes between
		var dir := Vector2(to.x, to.z).normalized()
		for t in 150:
			if t % 50 == 49:
				dir = dir.rotated(r.randf_range(1.2, 3.6))
			p.move = Vector2.ZERO if t > 125 else dir
			if t in [30, 95]:
				p.press_jump()
				p.jump_held = true
			var back := usual()
			await watch(back)
			if p.global_position.distance_to(at) > 14.0 or p.global_position.y < lv.fall_y(p.global_position) + 1.0:
				break
		p.move = Vector2.ZERO
		p.jump_held = false
	var ok := jolts == 0 and close > CLOSE
	bad += 0 if ok else 1
	print("  %-4s %-12s running about: %4d jolts in %d pictures, worst push %.1f m/s (%s), closest %3.0f %%, too close %4.1f %% of the time" % ["ok" if ok else "BAD", w, jolts, frames, worst, where, close * 100.0, 100.0 * near_time / maxf(frames, 1)])


## The big changes. Each may take the camera far, but it has to set off and arrive softly.
func _changes(w: String) -> void:
	var out := []
	for m: Machine in areas:
		var a: Rect2 = areas[m]
		var stand := Vector3.INF
		for i in 60:
			var q := Vector2(a.position.x + a.size.x * ((i * 7) % 60 + 0.5) / 60.0, a.position.y + a.size.y * ((i * 23) % 60 + 0.5) / 60.0)
			var y := lv.walk_height(q.x, q.y)
			if not is_nan(y) and not p.test_move(Transform3D(Basis(), Vector3(q.x, y + 0.06, q.y)), Vector3(0, 0.05, 0)):
				stand = Vector3(q.x, y + 0.06, q.y)
				break
		if stand == Vector3.INF:
			continue
		p.teleport(stand)
		for i in 60:
			await get_tree().process_frame
		clear()
		m.view_area = a
		for i in 90:
			await watch(0.0, "to " + m.id)
		m.view_area = Rect2()
		for i in 90:
			await watch(0.0, "away from " + m.id)
		out.append([m.id, jolts, worst, where])
	p.teleport(lv.spawn(0, "orange"))
	for i in 60:
		await get_tree().process_frame
	clear()
	for i in 90: # the finger turns it, lets go, turns it back
		lv.cam_yaw = clampf(lv.cam_yaw + (0.045 if i < 20 else (-0.06 if i > 50 and i < 66 else 0.0)), -1.1, 1.1)
		await watch(usual(), "finger")
	out.append(["finger", jolts, worst, where])
	clear()
	lv.eye.glance(p.global_position + Vector3(16, 0, -3), 1.4)
	for i in 110:
		await watch(0.0, "glance")
	lv.eye.glance(p.global_position + Vector3(12, 0, 2), 3.0)
	for i in 90: # and moves on in the middle of it
		p.move = Vector2(0, 1) if i in range(40, 60) else Vector2.ZERO
		await watch(0.0, "glance cut short")
	p.move = Vector2.ZERO
	out.append(["glance", jolts, worst, where])
	if lv.cam.global_position.distance_to(p.global_position) > 13.0:
		bad += 1
		print("  BAD  the camera has not come back from its glance")
	if lv is Ascent:
		for who: String in lv.players:
			lv.set_state("tool_" + who, {"taken": true})
	if lv.free_aim():
		await get_tree().process_frame
		clear()
		lv.press_gear(true)
		for i in 70:
			await watch(0.0, "aim")
		lv._raise.rpc(lv.active, false, false)
		lv._gear_down = false
		for i in 70:
			await watch(0.0, "after aiming")
		out.append(["aim", jolts, worst, where])
	var j: int = out.reduce(func(s, e): return s + e[1], 0)
	bad += 0 if j == 0 else 1
	if OS.get_cmdline_user_args().has("--list"):
		print("       ", out.map(func(e): return "%s: %s" % [e[0], e[3]]))
	print("  %-4s %-12s changes: %s" % ["ok" if j == 0 else "BAD", w, ", ".join(out.map(func(e): return "%s %d jolts (%.1f)" % [e[0], e[1], e[2]]))])
