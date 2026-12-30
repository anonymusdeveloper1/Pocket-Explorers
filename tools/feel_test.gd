extends Node
## How the controls feel under a thumb, in numbers. A finger that is as good as a person's, no better, does what a person does:
## turns the camera, changes direction on the stick, aims at a target. Used to compare before and after a change.
## godot --headless --fixed-fps 60 --path . res://tools/feel_test.tscn -- [look] [stick] [aim] [climb]

class Disc extends Part: ## a practice target
	var r := 0.6
	func aim_spots(_who: String) -> Array: return [[id, global_position, r]]


var lv: Level
var hud: Hud
var c: TouchControls
var bad := 0


func _ready() -> void:
	Settings.keep = false
	Settings.lessons = ["use", "walk", "look", "jump", "gear", "help"]
	var a := OS.get_cmdline_user_args()
	for f: String in ["look", "stick", "aim", "climb"]:
		if a.is_empty() or f in a:
			await call("_" + f)
	print("FEEL-TEST %s" % ("ok" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(1 if bad else 0)


func begin(l: Level) -> void:
	if lv:
		remove_child(lv)
		lv.queue_free()
		hud.get_parent().queue_free()
	lv = l
	lv.world_seed = 7
	lv.offline = true
	add_child(lv)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Hud.new(lv)
	ui.add_child(hud)
	c = hud.controls
	while not lv.settled:
		await get_tree().physics_frame
	await wait(0.6)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func frame() -> void: await get_tree().physics_frame


func check(what: String, ok: bool, more := "") -> void:
	bad += 0 if ok else 1
	print("  %s  %-58s %s" % ["ok " if ok else "BAD", what, more])


func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	c._input(e)


func slide(i: int, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = to
	e.relative = to - from
	c._input(e)


## A finger that moves across the free side: how far does the camera turn, how far behind is it, does it stop when the finger stops?
func _look() -> void:
	await begin(Switchworks.new())
	var s := c.size
	lv.players.orange.teleport(Vector3(12.0, 1.05, 4.5))
	await wait(1.2)
	var p := s * Vector2(0.72, 0.45)
	var y0 := lv.eye.heading()
	touch(3, p, true)
	var moved := 0
	var half := -1
	var whole := 220.0
	for i in 60: # a swipe of 220 pixels in a fifth of a second, then the finger rests
		if i < 12:
			var q := p - Vector2(whole / 12.0, 0)
			slide(3, p, q)
			p = q
		await frame()
		moved = i
		if half < 0 and absf(lv.eye.heading() - y0) > absf(lv.cam_yaw) * 0.9:
			half = i
	touch(3, p, false)
	check("the camera is where the finger wants it soon after it rests", half >= 0 and half <= 18, "%.0f ms after the end of the swipe" % ((half - 11) * 1000.0 / 60.0))
	print("       220 pixels turn %.0f degrees" % rad_to_deg(absf(lv.eye.heading() - y0)))
	lv.cam_yaw = 0.0
	await wait(1.0)
	var even := []
	p = s * Vector2(0.95, 0.45)
	touch(3, p, true)
	for i in 5: # five equal swipes, without letting go in between: does each one count?
		var was := lv.cam_yaw
		for k in 5:
			slide(3, p, p - Vector2(20, 0))
			p.x -= 20
			await frame()
		even.append(rad_to_deg(absf(lv.cam_yaw - was)))
	touch(3, p, false)
	check("every part of a long swipe turns it, not only the first", even[3] > even[0] * 0.75, "degrees for every 100 pixels: %s" % str(even.map(func(v): return roundi(v))))
	lv.cam_yaw = 0.0
	await wait(0.8)
	var j := c._jump_center() # the thumb is on the jump button and looks round from there
	touch(3, j, true)
	for k in 10:
		slide(3, j, j - Vector2(16, 0))
		j.x -= 16
		await frame()
	touch(3, j, false)
	check("a drag that begins on the jump button turns it too", absf(lv.cam_yaw) > 0.3, "%.0f degrees" % rad_to_deg(absf(lv.cam_yaw)))


## The thumb is far out and turns back: how long until the explorer does?
func _stick() -> void:
	await begin(Switchworks.new())
	var s := c.size
	lv.players.orange.teleport(Vector3(12.0, 1.05, 4.5))
	await wait(1.0)
	var p := s * Vector2(0.2, 0.6)
	touch(1, p, true)
	for i in 14:
		slide(1, p, p + Vector2(14, 0))
		p.x += 14
		await frame()
	for i in 20:
		await frame()
	var right: float = c._stick_vector().x if c.has_method("_stick_vector") else lv.me().move.length()
	var n := 0
	while n < 60 and (lv.me().move.rotated(lv.eye.heading())).x > -0.5: # the thumb goes back 12 pixels a picture
		slide(1, p, p - Vector2(12, 0))
		p.x -= 12
		await frame()
		n += 1
	touch(1, p, false)
	check("turning round on the stick", n <= 13, "%d pixels of the thumb, %.0f ms" % [n * 12, n * 1000.0 / 60.0])
	await wait(0.4)
	p = s * Vector2(0.2, 0.6)
	touch(1, p, true)
	slide(1, p, p + Vector2(24, 0))
	await frame()
	await frame()
	var slow := lv.me().move.length()
	slide(1, p, p + Vector2(74, 0))
	await frame()
	await frame()
	check("a little push walks slowly, a full one runs", slow > 0.12 and slow < 0.45 and lv.me().move.length() > 0.95, "%.2f and %.2f" % [slow, lv.me().move.length()])
	touch(1, p, false)


## A thumb aims: it sees the target, moves toward it with a delay of 0.18 s, never quite exactly, and lets go when the mark is lit.
func _aim() -> void:
	await begin(Cliff.new())
	for w: String in ["orange", "coral"]:
		lv.set_state("tool_" + w, {"taken": true})
	lv.stage = 0
	lv._building = -1
	lv.add_part(Disc.new(), "disc", Vector3(0, -50, 0))
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for who: String in ["coral", "orange"]:
		lv.active = who
		var p: Player = lv.players[who]
		var best := [-1, 0, 9.0, 9.0]
		for habit: float in [0.025, 0.04]:
			dice.seed = 11
			var r := await _aim_round(who, p, dice, habit)
			print("       %s, habit %.3f: %d of %d, mostly in %.1f s, at most %.1f s" % ([Gear.KINDS[p.gear].name, habit] + r))
			if r[0] > best[0] or r[0] == best[0] and r[2] < best[2]:
				best = r
		check("%s hits what a normal thumb aims at" % Gear.KINDS[p.gear].name, best[1] > 0 and best[0] >= best[1] * 0.85 and best[2] < 1.9, "%d of %d, mostly in %.1f s, at most %.1f s" % best)


func _aim_round(who: String, p: Player, dice: RandomNumberGenerator, habit: float) -> Array:
	var old := OS.get_cmdline_user_args().has("--old")
	if true:
		var times := []
		var hits := 0
		var tries := 0
		for round_ in 14:
			dice.seed = 100 + round_ # the same targets for everybody
			p.teleport(Vector3(9.0 + dice.randf() * 8.0, 1.05, 2.5 + dice.randf() * 1.5))
			lv.players[lv.other(who)].teleport(Vector3(0.5, 1.05, 1.0))
			var way := PI + dice.randf_range(-1.1, 1.1)
			var disc: Disc = lv.parts.disc
			disc.r = dice.randf_range(0.45, 0.8)
			disc.global_position = p.global_position + Vector3(sin(way), 0, cos(way)) * dice.randf_range(6.0, 10.0) + Vector3(0, dice.randf_range(1.0, 9.0), 0)
			disc.global_position.z = maxf(disc.global_position.z, -4.0)
			p.facing = PI + dice.randf_range(-0.8, 0.8)
			lv.eye.snap()
			await wait(0.3)
			var t: Array = ["disc", lv.parts.disc.global_position]
			if not await _possible(t):
				continue
			p.facing = PI + dice.randf_range(-0.8, 0.8)
			tries += 1
			var g := c._gear_center()
			touch(5, g, true)
			var lag := []
			var time := 0.0
			var good := 0.0
			var off := Vector2(dice.randf_range(-1, 1), dice.randf_range(-1, 1)) * 14.0 # where the thumb thinks the middle is
			while time < 4.0:
				await frame()
				time += 1.0 / 60.0
				if fmod(time, 0.5) < 1.0 / 60.0:
					off = Vector2(dice.randf_range(-1, 1), dice.randf_range(-1, 1)) * 14.0
				if not lv.cam.is_position_behind(t[1]):
					lag.append(lv.cam.unproject_position(t[1]) - c.size * 0.5 + off)
				if lag.size() > 11: # what it saw 0.18 seconds ago
					var d: Vector2 = lag[-11]
					var step := (d * habit).limit_length(26.0)
					if step.length() > 0.6: # a thumb moves in small jerks
						step += Vector2(dice.randf_range(-1, 1), dice.randf_range(-1, 1)) * 1.6
						if old:
							lv.aim_by(step)
						else:
							slide(5, g, g + step)
						g += step
				good = good + 1.0 / 60.0 if lv.locked == t[0] else 0.0
				if good > 0.20 and p.draw > 0.5:
					break
			var hit: bool = lv.locked == t[0]
			if (not hit or time >= 4.0) and OS.get_cmdline_user_args().has("--list"):
				var e := lv.cam.unproject_position(t[1]) - c.size * 0.5
				print("         missed %d: %s pixels off, lit %s, %.1f m away, thumb off by %s, drawn %.1f, aiming %s" % [round_, e.round(), lv.locked, lv.cam.global_position.distance_to(t[1]), off.round(), p.draw, p.aim_on])
			touch(5, g, false)
			hits += 1 if hit else 0
			times.append(time)
			await wait(0.5)
		times.sort()
		return [hits, tries, times[times.size() / 2], times[-1]] if tries else [0, 0, 9.0, 9.0]
	return []


## Can it be hit from here at all? Somebody with a perfect hand tries it first.
func _possible(t: Array) -> bool:
	lv.press_gear(true)
	var ok := false
	for i in 80:
		await frame()
		if not lv.me().aim_on:
			break
		var to: Vector3 = (t[1] - lv.cam.global_position).normalized()
		var dir := -lv.cam.global_basis.z
		lv.aim_by(Vector2(-angle_difference(atan2(dir.x, dir.z), atan2(to.x, to.z)) / 0.0042, -(asin(to.y) - asin(dir.y)) / 0.0036) * 0.2)
		ok = i > 50 and lv.locked == t[0]
	lv._raise.rpc(lv.active, false, false)
	await wait(0.5)
	return ok


## Quick pushes on a climbing wall: does every one of them count?
func _climb() -> void:
	await begin(Falls.new())
	for w: String in ["orange", "coral"]:
		lv.set_state("tool_" + w, {"taken": true})
	var w: Crag = lv.parts.wall_a
	lv.players.orange.teleport(Vector3(Ascent.MID[0], 1.05, Ascent.PLANE[0] + 1.2))
	lv.players.coral.teleport(Vector3(Ascent.MID[0] + 1.5, 1.05, Ascent.PLANE[0] + 1.2))
	await wait(0.4)
	lv.press_use(true)
	lv.press_use(false)
	await wait(1.2)
	if lv.me().mount == null:
		check("on the wall", false, lv.use_label("orange"))
		return
	var asked := []
	var from: int = w.state.s[0]
	var right: bool = w.can_step("orange", 0)
	var dirs := [0, 1] if right else [1, 0]
	var home := c.size * Vector2(0.2, 0.6)
	var done_ := 0
	for i in 8: # to and fro, each push 0.12 seconds long and one every 0.3 seconds: faster than the climber
		var was: int = w.state.s[0]
		var d := Vector2(70, 0) * (1.0 if dirs[i % 2] == 0 else -1.0)
		touch(1, home, true)
		slide(1, home, home + d)
		for k in 7:
			await frame()
		touch(1, home + d, false)
		for k in 11:
			await frame()
		asked.append(w.state.s[0])
	await wait(0.8)
	var steps := 0
	var last := from
	for v: int in asked + [w.state.s[0]]:
		steps += 1 if v != last else 0
		last = v
	check("quick pushes on a wall are not lost", steps >= 7, "%d of 8" % steps)
	var flips := 0
	var before := -2
	touch(1, home, true)
	for i in 60: # a thumb that pushes up and to the side at once and trembles
		slide(1, home, home + Vector2(52 + 7 * sin(i * 1.9), -52 + 7 * cos(i * 2.7)))
		await frame()
		var now := lv.me().stick_dir()
		flips += 1 if before != -2 and now != before else 0
		before = now
	touch(1, home, false)
	check("a trembling thumb between two directions keeps one", flips <= 3, "%d changes in a second" % flips)
