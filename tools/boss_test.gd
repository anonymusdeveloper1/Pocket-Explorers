extends Node
## A boss fight rule by rule: when it begins, every wrong try, being hit, starting again, joining in
## the middle, and the end. Then one explorer plays while the other just stands or holds on somewhere:
## that may never be enough.
## godot --headless --fixed-fps 60 --path . res://tools/boss_test.tscn -- <world> [rules|parked|win]
## Without a last word it does all three. "parked:orange:3" does only the part in which Orange plays
## and the boss has three hearts left, so the parts can run side by side.

## What one boss has of its own stands in tools/boss_rules/<world>.gd.
static func world_(n: String) -> Level:
	return {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant}[n].new()

var lv: Level
var b: Boss
var k: Pack
var bad := 0
var said := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var world: String = a[0] if a.size() > 0 else "switchworks"
	_world = world
	var part: String = a[1] if a.size() > 1 else ""
	if part in ["", "rules"]:
		await begin(world, 5)
		await rules()
		await (load("res://tools/boss_rules/%s.gd" % world) as GDScript).rules(self)
		await again()
	if part == "" or part.begins_with("parked"):
		await parked(world, part.split(":"))
	if part in ["", "win"]:
		for sd: int in own("SEEDS", [1, 2, 3, 4]): # fewer for a long fight
			await win(world, sd)
	if part in ["", "solid"]:
		await solid(world)
	if part.begins_with("clumsy"): # "clumsy:5": two who make many mistakes, seed 5
		await win(world, int(part.get_slice(":", 1)), 0.35)
	print("BOSS-TEST %s %s" % [world, "ok" if bad == 0 else "%d BAD" % bad])
	get_tree().quit(1 if bad else 0)


func begin(world: String, sd: int) -> void:
	if lv:
		remove_child(lv)
		lv.queue_free()
	_world = world
	lv = world_(world)
	lv.world_seed = sd
	lv.offline = true
	add_child(lv)
	lv.toast.connect(func(t: String): said = t)
	await wait(0.3)
	b = lv.parts.boss
	b.set_meta("test", true)
	k = lv.parts.pack_boss
	lv.stage = 2


func p(who: String) -> Player: return lv.players[who]
func door() -> float: return (lv.parts.gate_boss as Node3D).global_position.x
func hall() -> bool: return lv.parts.has("gate_boss") ## else he comes to the room of the puzzle, or waits on the summit
func own(n: String, or_: Variant) -> Variant: return (load("res://tools/boss_rules/%s.gd" % _world) as GDScript).get_script_constant_map().get(n, or_)
func inside(who: String) -> Vector3:
	return Vector3(door() + 3.0, 1.05, (lv.parts.gate_boss as Node3D).global_position.z + (0.9 if who == "orange" else -0.9)) if hall() else k.start_at[0 if who == "orange" else 1]


var _world := ""


## Both go in, and the fight begins.
func enter() -> void:
	lv.skip_to_boss()
	await wait(0.1)
	for who: String in ["orange", "coral"]:
		p(who).teleport(inside(who))
	await until(func(): return k.state.on, 5.0)
	await wait(0.05)


func rules() -> void:
	check("nobody is flung away when the level starts", ["orange", "coral"].all(func(w): return p(w).global_position.distance_to(lv.spawn(0, w)) < 0.6), "%s %s" % [p("orange").global_position.snappedf(0.1), p("coral").global_position.snappedf(0.1)])
	for who: String in ["orange", "coral"]:
		p(who).teleport(inside(who))
	await wait(0.6)
	check("no fight while the puzzle is not solved", not k.state.on and b.state.mode == "still" and not lv.fighting())
	check("it stands there asleep, and can be seen", b.visible and not b.fighting())
	var far := lv.spawn(1, "coral")
	if hall():
		lv.skip_to_boss()
		await wait(0.2)
		check("the door opens when the puzzle is solved", lv.parts.gate_boss.state.open)
	else:
		p("coral").teleport(far)
		lv.skip_to_boss()
		p("coral").teleport(far)
	check("the last gate stays shut", not lv.solved(2) and lv.parts.h1.state.locked)
	p("orange").teleport(inside("orange"))
	await wait(0.4 if hall() else 3.0)
	check("one alone inside: nothing happens yet", not k.state.on and (not hall() or lv.parts.gate_boss.state.open))
	p("coral").teleport(inside("coral"))
	await until(func(): return k.state.on, 5.0)
	await wait(0.05)
	check("both inside: the fight begins", k.state.on and b.state.mode == "enter" and (not hall() or not lv.parts.gate_boss.state.open))
	check("the task is that of the boss", lv.objective("orange") == b.task("orange") and lv.objective("orange") != "")
	check("nobody can use the golden thing yet", lv.parts.values().all(func(q): return not q is GoldGrip or q.prompt("orange") == "" and q.prompt("coral") == ""))
	camera()


## The camera of the boss: never inside something, never something big in front of an explorer, and
## no lever or button of the fight under a thumb.
func camera() -> void:
	var space := lv.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = Level.SOLID
	var spots := 0
	var inside := 0
	var hidden := []
	for x in range(int(k.area.position.x) + 1, int(k.area.end.x)):
		for z in range(int(k.area.position.y) + 1, int(k.area.end.y)):
			var y := lv.walk_height(x, z)
			if is_nan(y):
				continue
			var at := Vector3(x, y, z)
			var eye: Vector3 = lv.camera_for(p("orange"), at)[0]
			spots += 1
			q.transform.origin = eye
			inside += 0 if space.intersect_shape(q, 1).is_empty() else 1
			var ray := PhysicsRayQueryParameters3D.create(eye, at + Vector3(0, 1.1, 0), Level.SOLID)
			if not space.intersect_ray(ray).is_empty():
				hidden.append([x, z])
	check("the camera stands free at every place", inside == 0, "%d of %d places" % [inside, spots])
	check("hardly a place where an explorer is hidden", hidden.size() * 25 <= spots, "%d of %d: %s" % [hidden.size(), spots, hidden.slice(0, 8)])
	var under := []
	var places := b.stands().map(func(q): return ["place", q, q])
	var thumbs := [[Vector2(142, 582), 100.0], [Vector2(1010, 614), 66.0], [Vector2(1162, 562), 84.0]] # on a screen of 1280 x 720: stick, jump, hand
	for id: String in k.props:
		var part: Part = lv.parts[id]
		if not (part is Lever or part is Knob):
			continue
		places.append([id, part.global_position + Vector3(0, 0, 1.05), part.global_position])
	if lv is Ascent: # and the tool
		thumbs.append([Vector2(1012, 464), 66.0])
	for q_: Array in places:
		var stand: Vector3 = q_[1]
		var v := lv.camera_for(p("orange"), stand)
		var t := Transform3D(Basis(), v[0]).looking_at(v[1])
		var id: String = q_[0]
		for at: Vector3 in [stand + Vector3(0, 0.9, 0), (q_[2] as Vector3) + Vector3(0, 0.7, 0)]:
			var see := t.affine_inverse() * at
			var scr := Vector2(640, 360) + Vector2(see.x, -see.y) / -see.z * 360.0 / tan(deg_to_rad(22.5))
			for th: Array in thumbs:
				if scr.distance_to(th[0]) < th[1] or not Rect2(30, 110, 1220, 600).has_point(scr):
					under.append([id, scr.round()])
	check("no control under a thumb or outside the picture", under.is_empty(), str(under))


## Holds a lever the way a player does.
func hold(who: String, id: String) -> void:
	var at := (lv.parts[id] as Node3D).global_position
	p(who).teleport(at + Vector3(0, 0.05, 1.05))
	await wait(0.05)
	lv._use(who, id, true, p(who).global_position)
	await wait(0.05)


## Starting again in the middle, joining in the middle, both on the floor.
func again() -> void:
	var solved: bool = lv.puzzle_done(2)
	lv._restart()
	await wait(0.2)
	check("he is back where he slept", b.spot.distance_to(own("SLEEPS", b.get_meta("home"))) < 0.6, str(b.spot.snappedf(0.1)))
	check("RESTART STAGE in the fight: the puzzle stays solved, he begins anew", solved and lv.puzzle_done(2) and b.state.hp == 3 and lv.hearts.orange == 3)
	check("both stand where the fight is, and the door stays shut", ["orange", "coral"].all(func(w): return k.area.has_point(Vector2(p(w).global_position.x, p(w).global_position.z))) and (not hall() or not lv.parts.gate_boss.state.open))
	await until(func(): return k.state.on and b.state.mode == "enter", 3.0)
	check("and he wakes up again", b.state.mode == "enter")
	await until(func(): return not b.state.mode in ["still", "enter"], 8.0)
	for who: String in ["orange", "coral"]:
		p(who).hurt_left = 0.0
		lv.hearts[who] = 1
		lv.hurt(who, p(who).global_position + Vector3(1, 0, 0))
	check("both are down", p("orange").down and p("coral").down)
	await wait(2.6)
	check("then the fight starts from the beginning, with all hearts", not p("orange").down and lv.hearts.coral == 3 and b.state.hp == 3 and k.state.on, b.state.mode)
	var modes := 0
	var all: Array = own("MODES", ["still", "enter", "hit", "home", "asleep"])
	for mode: String in all: # whoever joins right now sees this
		b.state.merge({"mode": mode, "since": lv.clock - 0.4}, true)
		b.apply({}, true)
		await wait(0.12)
		modes += 1 if b.visible and is_instance_valid(b.rig) and b.rig.global_position.distance_to(b.get_meta("home")) < float(own("NEAR", 6.0)) else 0
	check("joining in every mode shows him where he is", modes == all.size(), "%d of %d" % [modes, all.size()])
	b.state.merge({"mode": "home", "hp": 0, "since": lv.clock - 0.5}, true)
	b.apply({}, true)
	await wait(0.1)
	b._enter("asleep")
	await wait(0.1)
	check("who joins while he walks home still sees the golden thing in its new place", is_instance_valid(b._prize))


## One plays as well as it can, the other stands or holds on somewhere for two minutes.
func parked(world: String, only: PackedStringArray) -> void:
	for active: String in ["orange", "coral"]:
		for hp: int in [3, 2, 1]:
			if only.size() > 2 and (only[1] != active or only[2] != str(hp)):
				continue
			await begin(world, 7)
			await enter()
			var list := b.parking().filter(func(q): return q[0] != "hold" or lv.parts[q[1]].get("who") in [null, lv.other(active)]) + [["play"]] # the last one is the proof that this test can fail
			var won := 0
			var fair := false
			var tries := 0
			for spot: Array in list:
				lv.set_state("boss", b.get_meta("first").duplicate(true))
				await until(func(): return b.state.mode in ["still", "enter"], 1.0)
				b.wake()
				lv.set_state("boss", {"hp": hp})
				var one := BossPlay.new(b, active, use_for(active))
				one.lead = true
				var idle: Player = p(lv.other(active))
				var two := BossPlay.new(b, idle.who, use_for(idle.who))
				var t := 0.0
				while t < float(own("ROUND", 40.0)):
					one.step(1.0 / 60.0)
					idle.hurt_left = 0.0 # it never gives up
					lv.heal_all() if idle.down or p(active).down else null
					if spot[0] == "hold" and idle.holding != spot[1]:
						idle.teleport((lv.parts[spot[1]] as Node3D).global_position + Vector3(0, 0.05, 1.05))
						lv._use(idle.who, spot[1], true, idle.global_position)
						if spot.size() > 2 and idle.holding == spot[1]: # a post, always turned to this angle
							(lv.parts[spot[1]] as TurnPost).angle = spot[2]
							lv.set_state(spot[1], {"angle": spot[2]})
					elif spot[0] in ["go", "keep"] and idle.global_position.distance_to(spot[1]) > 0.5:
						idle.teleport(spot[1])
					elif spot[0] == "keep" and lv.boss() and lv.boss().tool_mode(idle.who) == "hold": # the tool up all the time
						lv.keep_tool(idle.who, true)
						if spot.size() > 2:
							lv._keep_dir(idle.who, spot[2])
					elif spot[0] == "play":
						two.step(1.0 / 60.0)
						if OS.get_cmdline_user_args().has("--trace"):
							_trace()
					await get_tree().physics_frame
					t += 1.0 / 60.0
					if b.state.hp < hp or b.state.mode in ["home", "asleep"]:
						if spot[0] == "play":
							fair = true
						else:
							won += 1
						break
				tries += int(b.state.fails)
				one.stop()
				two.stop()
			check("%s plays, the friend only stands or holds: round %d is never won" % [active, 4 - hp], won == 0, "%d places, %d failed tries, %d won" % [list.size() - 1, tries, won])
			check("control: with a friend who plays the same round is won", fair)


## Two play a whole fight, and all the time some hundred points of the body of the boss are
## compared with the walls, the rail and the floor: nothing goes through anything.
func solid(world: String) -> void:
	await begin(world, 3)
	await enter()
	var mesh: MeshInstance3D = b.rig.find_children("*", "MeshInstance3D", true, false)[0]
	var sk := b.rig.bones
	var arr: Array = mesh.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	var pick: Array[int] = []
	for i in range(0, v.size(), maxi(v.size() / 700, 1)):
		pick.append(i)
	var both := ["orange", "coral"].map(func(q): return BossPlay.new(b, q, use_for(q)))
	both[0].lead = true
	for q: BossPlay in both:
		q.slow = 0.3
	var space := lv.get_world_3d().direct_space_state
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = Level.BUMP
	var floor_: float = own("FLOOR", b.get_meta("home").y) # where he sleeps may lie deeper
	var under: Array = own("UNDER", []) # modes in which he may be in the floor, because he digs
	var found := {} # mode/pose -> [samples, most points in something, deepest in the floor, points in the floor, in what]
	var t := lv.clock
	var n := 0
	while not b.over() and lv.clock - t < float(own("LONG", 150.0)) or n % 12:
		for one: BossPlay in both:
			one.step(1.0 / 60.0)
		await get_tree().physics_frame
		n += 1
		if n % 12:
			continue
		var by: Array[Transform3D] = []
		for i in mesh.skin.get_bind_count():
			var bone := mesh.skin.get_bind_bone(i)
			by.append(sk.global_transform * sk.get_bone_global_pose(bone if bone >= 0 else sk.find_bone(mesh.skin.get_bind_name(i))) * mesh.skin.get_bind_pose(i))
		var key := "%s %s" % [b.state.mode, b.pose()]
		var f: Array = found.get_or_add(key, [0, 0, 0.0, 0, {}])
		f[0] += 1
		var in_ := 0
		var low := 0
		for i in pick:
			var at := Vector3.ZERO
			for j in per:
				if w[i * per + j] > 0.0:
					at += by[bones[i * per + j]] * v[i] * w[i * per + j]
			if at.y < floor_ - 0.12:
				if b.state.mode in under:
					continue
				low += 1
				f[2] = maxf(f[2], floor_ - at.y)
				continue
			q.position = at
			for h: Dictionary in space.intersect_point(q, 1):
				in_ += 1
				var o: Node = h.collider
				while o.get_parent() != lv and o.get_parent():
					o = o.get_parent()
				if o == lv._walls or o is Boss and at.y > floor_ + float(own("TOP", 99.0)) or o is Fence and at.y > floor_ + 0.95 or not o is Fence and at.y < floor_ + 0.12: # unseen walls for explorers, over the rail, or just standing
					in_ -= 1
					continue
				f[4][str(o.name) if not o is Part else (o as Part).id] = at.snappedf(0.1)
		f[1] = maxi(f[1], in_)
		f[3] = maxi(f[3], low)
	for one: BossPlay in both:
		one.stop()
	var worst := 0
	var deep := 0
	for key: String in found:
		var f: Array = found[key]
		worst = maxi(worst, f[1])
		deep = maxi(deep, f[3])
		if f[1] > 0 or f[3] > pick.size() / 100:
			print("       %-22s %d samples, of %d points up to %d in %s, %d below the floor (%.2f m)" % [key, f[0], pick.size(), f[1], f[4], f[3], f[2]])
	check("its body goes through no wall and no rail", worst <= 1, "%d points at most" % worst)
	check("and does not sink into the floor", deep <= pick.size() / 50, "%d of %d points at most" % [deep, pick.size()])


func use_for(who: String) -> Callable:
	return func(id: String, down: bool): lv._use(who, id, down, p(who).global_position)


## Both play: it must be possible, in a sensible time, and the end must be right.
func win(world: String, sd: int, clumsy := 0.0) -> void:
	await begin(world, sd)
	await enter()
	var t := lv.clock
	var both := ["orange", "coral"].map(func(w): return BossPlay.new(b, w, use_for(w)))
	both[sd % 2].lead = true
	both[0].slow = 0.30 # like a person
	both[1].slow = 0.35
	for q: BossPlay in both:
		q.clumsy = clumsy
		q.dice.seed = sd * 2 + both.find(q)
	var most := 0
	var hits := 0
	var again := 0
	var before := 6
	var held := "" # an explorer who presses the aim button at the very end and lets go after it
	var asked := false
	var said_ := []
	while not k.state.done and lv.clock - t < (float(own("LONG", 150.0)) if clumsy == 0.0 else 600.0):
		for q: BossPlay in both:
			q.step(1.0 / 60.0)
		if OS.get_cmdline_user_args().has("--trace"):
			_trace()
		if b.state.mode == "home" and not asked: # something changes on his way home: the golden thing stays where it is
			asked = true
			lv.set_state("boss", {"why": ""})
		if b.state.mode == "asleep" and held == "":
			for w: String in ["orange", "coral"]:
				if lv is Ascent and b.tool_mode(w) == "aim":
					held = w
					lv.active = w
					lv.press_gear(true)
		most = maxi(most, int(b.state.fails))
		if own("CHECK", false): # what has to be true in every step of this fight
			var wrong: String = (load("res://tools/boss_rules/%s.gd" % world) as GDScript).wrong(b)
			if wrong != "" and not wrong in said_:
				said_.append(wrong)
				check("seed %d: %s" % [sd, wrong], false)
		var h: int = lv.hearts.orange + lv.hearts.coral
		hits += maxi(before - h, 0)
		again += int(before == 0)
		before = h
		await get_tree().physics_frame
	for q: BossPlay in both:
		q.stop()
	check("seed %d: both together win" % sd, k.state.done and b.state.mode == "asleep", "%.0f s, hearts %s, %d failed tries in a row at most, hit %d times, both down %d times" % [lv.clock - t, lv.hearts, most, hits, again])
	if held != "":
		lv.press_gear(false)
		check("seed %d: who lets go of the aim after the fight can walk again" % sd, not p(held).aim_on)
	await wait(1.6)
	var rail: bool = lv.parts.has("boss_fence") and lv.parts.boss_fence.state.up
	check("seed %d: he sleeps or is gone, the rail is down, the handles are free" % sd, b.over() and not rail and lv.solved(2) and not lv.parts.h1.state.locked and is_instance_valid(b._prize), "%s, rail %s, solved %s, handles locked %s, prize %s" % [b.state.mode, rail, lv.solved(2), lv.parts.h1.state.locked, is_instance_valid(b._prize)])
	lv._restart()
	await wait(0.2)
	check("seed %d: starting the stage again puts everything back" % sd, b.state.mode in ["still", "away"] and not is_instance_valid(b._prize) and (not lv.parts.has("boss_fence") or lv.parts.boss_fence.state.up) and not lv.puzzle_done(2) and not k.state.done)


var _last := []


func _trace() -> void:
	var now := [b.state.mode, b.state.hp, b.state.get("k", 0), b.plan("orange", true), b.plan("coral", false), b.danger("orange").size(), b.danger("coral").size()]
	if now != _last:
		_last = now
		var s: Dictionary = b.state.duplicate()
		for q: String in ["mode", "hp", "hits", "since", "hero", "why"]:
			s.erase(q)
		print("  %6.2f %s %s | orange %s coral %s, boss %s" % [lv.clock, now, s, p("orange").global_position.snappedf(0.1), p("coral").global_position.snappedf(0.1), b.spot.snappedf(0.1)])


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func until(f: Callable, limit: float) -> void:
	var t := 0.0
	while not f.call() and t < limit:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func check(what: String, ok: bool, note := "") -> void:
	print("  %-4s %s %s" % ["ok" if ok else "BAD", what, note])
	bad += 0 if ok else 1
