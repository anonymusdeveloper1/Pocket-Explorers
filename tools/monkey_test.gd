extends Node
## Somebody who presses everything: random fingers on the glass for minutes, in every stage of a world, with the AI as friend.
## It must never get stuck, stand where nobody may be, keep hold of something it has let go of, or drop out of the picture.
## godot --headless --fixed-fps 60 --path . res://tools/monkey_test.tscn -- <world> [seed] [--seconds 90]
## --control breaks things on purpose, and it has to notice.

var lv: Level
var hud: Hud
var c: TouchControls
var dice := RandomNumberGenerator.new()
var fingers := {} ## finger -> [where, where to, seconds left, seconds till it lets go]
var bad := {}
var last := []


func _ready() -> void:
	Settings.keep = false
	Settings.lessons = ["use", "walk", "look", "jump", "gear", "help"]
	var a := OS.get_cmdline_user_args()
	var w: String = a[0]
	var sd := int(a[1]) if a.size() > 1 and a[1].is_valid_int() else 3
	var secs := float(a[a.find("--seconds") + 1]) if a.has("--seconds") else 90.0
	dice.seed = sd * 77 + 5
	lv = {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore}[w].new()
	lv.world_seed = sd
	lv.offline = true
	add_child(lv)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Hud.new(lv)
	ui.add_child(hud)
	c = hud.controls
	while not lv.settled:
		await get_tree().physics_frame
	lv.set_ai("coral")
	await get_tree().create_timer(0.5).timeout
	for k in 3:
		if k > 0:
			for id: String in lv.parts:
				if lv.parts[id] is Gate and lv.parts[id].get_meta("stage") < k:
					lv.set_state(id, {"open": true})
			lv._stage(k)
			for who: String in ["orange", "coral"]:
				lv.players[who].teleport(lv.spawn(k, who))
			lv._think_anew()
			lv.eye.snap()
		await _play(secs, k)
		_all_up()
	for b: String in bad:
		print("  BAD  %3d x  %s   first: %s" % [bad[b][0], b, bad[b][1]])
	print("MONKEY-TEST %s %d: %s" % [w, sd, "ok" if bad.is_empty() else "%d BAD" % bad.size()])
	get_tree().quit(0 if bad.is_empty() else 1)


## On a bridge, a stone in a pond, a ledge of a wall: something of a puzzle that is there to be stood on.
func _carried_by(p: Player) -> bool:
	for i in p.get_slide_collision_count():
		var hit := p.get_slide_collision(i)
		var n := hit.get_collider() as Node
		if hit.get_normal().y > 0.7 and not n.has_meta("slip"):
			while n and n != lv:
				if n is Part:
					return true
				n = n.get_parent()
	return false


func _wrong(what: String, k: int) -> void:
	var p := lv.me()
	var at := "stage %d at %s, %.0f s, holding '%s' carrying '%s' on '%s', before: %s" % [k + 1, p.global_position.snappedf(0.1), lv.clock, p.holding, p.carrying, p.platform_id, " ".join(last.slice(-5))]
	if bad.has(what):
		bad[what][0] += 1
	else:
		bad[what] = [1, at]


func _down(i: int, p: Vector2, to: Vector2, move: float, stay: float, what: String) -> void:
	if fingers.has(i):
		return
	fingers[i] = [p, to, move, stay]
	last.append(what)
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = true
	c._input(e)


func _up(i: int) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = fingers[i][0]
	e.pressed = false
	fingers.erase(i)
	c._input(e)


func _all_up() -> void:
	for i: int in fingers.keys():
		_up(i)


func _play(secs: float, k: int) -> void:
	var t := 0.0
	var dt := 1.0 / 60.0
	var stuck := 0.0
	var off := 0.0
	var lost := 0.0
	var kept := 0.0
	var was := lv.me().global_position
	var control := OS.get_cmdline_user_args().has("--control")
	while t < secs and not lv.done:
		await get_tree().physics_frame
		t += dt
		if control and fmod(t, 8.0) < dt: # out on the hills, or a lever that sticks to the hand
			if fmod(t, 16.0) < 8.0:
				for cell: Vector2i in lv.terrain.cols:
					if not lv.near_way(Vector3(cell.x, 0, cell.y), 2) and lv.terrain.cols[cell][0] > 3:
						lv.me().teleport(Vector3(cell.x + 0.5, lv.terrain.cols[cell][0] + 0.1, cell.y + 0.5))
						lv._walls.collision_layer = 0
						break
			else:
				lv.me().holding = lv.parts.keys().filter(func(q): return lv.parts[q] is Lever)[0]
		var s := c.size
		for i: int in fingers.keys(): # every finger goes on its way
			var f: Array = fingers[i]
			f[2] -= dt
			f[3] -= dt
			if f[2] > 0.0:
				var q: Vector2 = (f[0] as Vector2).lerp(f[1], minf(dt / maxf(f[2], dt), 1.0))
				var e := InputEventScreenDrag.new()
				e.index = i
				e.position = q
				e.relative = q - f[0]
				f[0] = q
				c._input(e)
			if f[3] <= 0.0:
				_up(i)
		if not fingers.has(0) and dice.randf() < 0.06: # the left thumb nearly always steers
			var p := s * Vector2(dice.randf_range(0.10, 0.30), dice.randf_range(0.45, 0.85))
			_down(0, p, p + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(40, 110), 0.12, dice.randf_range(0.3, 2.4), "walk")
		if not fingers.has(1) and dice.randf() < 0.035:
			var r := dice.randf()
			if r < 0.35:
				_down(1, c._jump_center(), c._jump_center() + Vector2(dice.randf_range(-120, 40), 0) * float(dice.randf() < 0.3), 0.2, dice.randf_range(0.05, 0.5), "jump")
			elif r < 0.72:
				_down(1, c._use_center(), c._use_center() + Vector2(dice.randf_range(-90, 30), 0) * float(dice.randf() < 0.2), 0.2, dice.randf_range(0.05, 0.3) if dice.randf() < 0.6 else dice.randf_range(0.6, 3.0), "use:" + lv.use_label("orange"))
			elif r < 0.84:
				var p := s * Vector2(dice.randf_range(0.5, 0.75), dice.randf_range(0.2, 0.6))
				_down(1, p, p + Vector2(dice.randf_range(-260, 260), dice.randf_range(-80, 80)), 0.3, 0.4, "look")
			elif r < 0.92 and lv.me().gear != "":
				_down(1, c._gear_center(), c._gear_center() + Vector2(dice.randf_range(-120, 60), dice.randf_range(-90, 60)), 0.6, dice.randf_range(0.1, 1.4), "tool")
			else:
				var p := s * Vector2(dice.randf_range(0.3, 0.7), dice.randf_range(0.25, 0.7))
				_down(1, p, p, 0.0, 0.1, "tap")
		var p := lv.me()
		var now := p.global_position
		# pushed all the time, and yet not a step in two seconds
		var tries: bool = p.move.length() > 0.5 and p.holding == "" and not p.frozen and not p.down and p.mount == null and p.cling == null and not p.aim_on and not p.tool_on and p.hurt_left <= 0.0
		stuck = stuck + dt if tries and now.distance_to(was) < 0.002 and p.wedged() else 0.0
		was = now
		if stuck > 1.6:
			_wrong("stuck, no way out", k)
			stuck = 0.0
			lv.bring_back()
		if is_nan(now.x) or now.y < -12.0 or now.y > 70.0:
			_wrong("fell out of the world", k)
			p.teleport(lv.spawn(k, "orange"))
		off = off + dt if p.is_on_floor() and p.platform_id == "" and p.mount == null and p.cling == null and not lv.on_way(now) and not lv.near_way(now, 1) and not _carried_by(p) else 0.0
		if off > 1.4:
			_wrong("stands where nobody may be", k)
			off = 0.0
			lv.bring_back()
		if p.is_on_floor() and p._slid == Vector3.ZERO and p._firm <= 0.0 and p.platform_id == "" and p.mount == null and lv.over_floor(now):
			for i in p.get_slide_collision_count():
				var hit := p.get_slide_collision(i)
				if hit.get_normal().y > 0.7 and (hit.get_collider() as Node).has_meta("slip") and lv.over_floor(now - Vector3(0, 0.15, 0)):
					_wrong("stands on " + str((hit.get_collider() as Node).get_parent().name), k)
					break
		var gone: bool = c._use_id < 0 and not c._keys_use and p.holding != ""
		kept = kept + dt if gone else 0.0
		if kept > 0.6:
			_wrong("still holds what the finger has let go", k)
			kept = 0.0
		var head := now + Vector3(0, 1.0, 0)
		var seen := not lv.cam.is_position_behind(head) and Rect2(Vector2.ZERO, lv.get_viewport().get_visible_rect().size).grow(20).has_point(lv.cam.unproject_position(head))
		lost = 0.0 if seen or p.aim_on else lost + dt
		if lost > 0.8:
			_wrong("out of the picture (%s)" % lv.eye.kind.get_slice(":", 0), k)
			lost = 0.0
		if lv.fighting() or lv.parts.has("pack_boss") and lv.parts.pack_boss.state.on: # the fights have their own test
			break
