extends RefCounted
## Valvejaw: the rules for tools/boss_test.gd and the moments for tools/boss_look.gd.

const READY := "swim" ## a mode in which the controls can be used
const MODES := ["still", "enter", "swim", "lurk", "snap", "bump", "shut", "flood", "ashore", "hit", "back", "home", "asleep"]
const NEAR := 12.0 ## he swims through the whole canal
const LONG := 200
const PHOTO := {"scene": "wave", "wait": 1.3, "eye": Vector3(118.1, 2.8, 10.3), "at": Vector3(117.9, 3.05, -2.0), "orange": Vector3(115.3, 1, 4.9), "coral": Vector3(120.8, 1, 4.9)}
const CHECK := true ## see `wrong`
const UNDER := ["still", "enter", "swim", "lurk", "snap", "bump", "shut", "back", "home", "asleep"] ## the canal is deeper than where he floats
const ROUND := 60
const W := Vector3(110.4, 1, -0.05) ## at the lever in the west
const E := Vector3(125.6, 1, -0.05)
## name: [state of the boss, Orange, Coral, who holds what, seconds, who is you]
const SCENES := {
	"still": [{"mode": "still"}, Vector3(105.0, 1, 0.9), Vector3(104.6, 1, -0.6), {}, 0.6, "orange"],
	"enter": [{"mode": "enter"}, Vector3(107.0, 1, 0.9), Vector3(109.6, 1, 1.4), {}, 1.95, "orange"],
	"swim": [{"mode": "swim"}, W, E, {}, 1.0, "orange"],
	"inside": [{"mode": "swim"}, W, E, {}, 0.8, "orange"],
	"lurk": [{"mode": "lurk", "at": 0, "in": -9.0, "out": -9.0}, W, E, {}, 0.8, "orange"],
	"snap": [{"mode": "snap", "at": 0, "in": -9.0, "out": -9.0}, Vector3(111.0, 1, 1.4), E, {}, 0.36, "orange"],
	"tail": [{"mode": "swim"}, W, E, {}, 0.8, "orange"],
	"shut": [{"mode": "shut", "dir": -1, "k": 3, "n": 6, "next": "coral", "lead": "orange"}, W, E, {"vj0": "orange"}, 1.0, "coral"],
	"slap": [{"mode": "shut", "dir": -1, "hp": 2, "k": 5, "n": 8, "next": "coral", "lead": "orange", "slap": 0, "slap_at": "+1.2"}, W, E, {}, 0.95, "orange"],
	"flood": [{"mode": "flood", "dir": -1, "k": 6, "n": 6}, W, E, {}, 1.25, "orange"],
	"wave": [{"mode": "flood", "dir": -1, "k": 6, "n": 6}, W, E, {}, 1.6, "orange"],
	"ashore": [{"mode": "ashore", "dir": -1, "hp": 2, "q": 1, "need": 4, "next": "coral"}, Vector3(117.0, 1, 3.4), Vector3(119.4, 1, 3.4), {}, 1.6, "coral"],
	"hit": [{"mode": "hit", "dir": -1, "hp": 1, "hits": 2, "hero": "orange"}, Vector3(117.0, 1, 3.4), Vector3(119.4, 1, 3.4), {}, 0.35, "orange"],
	"late": [{"mode": "ashore", "dir": -1, "hp": 1, "q": 3, "need": 6, "next": "orange"}, Vector3(117.0, 1, 3.4), Vector3(119.4, 1, 3.4), {}, 7.7, "coral"],
	"back": [{"mode": "back", "dir": -1, "hp": 1, "why": "late"}, Vector3(117.0, 1, 3.4), Vector3(119.4, 1, 3.4), {}, 0.85, "coral"],
	"yawn": [{"mode": "home", "dir": -1, "hp": 0}, Vector3(117.0, 1, 3.4), Vector3(119.4, 1, 3.4), {}, 2.3, "coral"],
	"asleep": [{"mode": "asleep", "hp": 0}, Vector3(116.0, 1, 2.4), Vector3(118.6, 1, 2.8), {}, 1.6, "orange"],
}


## For the pictures: brings him to where he is in these moments.
static func prepare(lv: Level, name: String) -> void:
	var b: Valvejaw = lv.parts.boss
	b._time = 0.0
	b._pace = 2.4
	var there := func(at: Vector3, yaw: float):
		b.spot = at
		b._was = at
		b._goal = at
		b._to_yaw = yaw
		b.rig.place(at, yaw, b.pose())
	match name:
		"swim":
			there.call(Vector3(108.4, Valvejaw.LOW, -4.9), Valvejaw.EAST)
			b._cross(0)
		"inside", "tail":
			there.call(Vector3(115.2, Valvejaw.LOW, -4.7), Valvejaw.EAST)
			b._cross(0)
			if name == "tail":
				b.pulled(0, "orange")
		"lurk":
			there.call(Vector3(Valvejaw.LURK[0].x, Valvejaw.LOW, Valvejaw.LURK[0].y), 0.0)
		"snap":
			there.call(Vector3(Valvejaw.LURK[0].x, Valvejaw.LOW, Valvejaw.LURK[0].y), 0.0)
		"shut", "slap", "flood", "wave":
			var full := float(b.state.k) / float(b.state.n)
			there.call(Vector3(116.93, lerpf(ValveLock.WATER, ValveLock.FULL, full) - Valvejaw.DRAFT, -5.1), Valvejaw.WEST)
			b._high = b.spot.y + Valvejaw.DRAFT
			lv.set_state("boss", {"pull": [lv.clock - 1.0, lv.clock - 1.0], "moved": lv.clock})
		"ashore", "hit", "late", "back", "yawn":
			there.call(Vector3(116.93, 1.0, Valvejaw.SHORE), Valvejaw.WEST)
		"asleep":
			b.apply({}, true)


## Lets go of whatever a hand holds, like a finger that is lifted.
static func free_(t: Node, who: String) -> void:
	if t.p(who).holding != "":
		t.lv._use(who, t.p(who).holding, false, t.p(who).global_position)
	await t.wait(0.04)


## Stands at the own lever, or at the wheel.
static func at_(t: Node, who: String, what := "vj") -> void:
	var id: String = "%s%d" % [what, (t.b as Valvejaw).mine(who)]
	if what == "vw" or t.p(who).global_position.distance_to((t.lv.parts[id] as Node3D).global_position) > 1.6:
		t.p(who).teleport((t.lv.parts[id] as Node3D).global_position + Vector3(0, 0.05, 1.05))
		await t.wait(0.04)


## One short press there, whether it is this one's turn or not.
static func press(t: Node, who: String, what := "vj") -> void:
	await at_(t, who, what)
	await free_(t, who)
	t.lv._use(who, "%s%d" % [what, (t.b as Valvejaw).mine(who)], true, t.p(who).global_position)
	await t.wait(0.04)


## The same, but as soon as the lamp says so.
static func turn(t: Node, what := "vj") -> void:
	var b: Valvejaw = t.b
	var who: String = b.state.next
	await at_(t, who, what)
	await t.until(func(): return b.due(who), 2.0)
	await press(t, who, what)
	await free_(t, who)


## Both behind the white line, and no wounds.
static func back(t: Node) -> void:
	for who: String in ["orange", "coral"]:
		await free_(t, who)
		t.p(who).hurt_left = 0.0
		t.lv.hearts[who] = 3
		t.p(who).teleport(Vector3(Valvejaw.LEVERS[(t.b as Valvejaw).mine(who)], 1.05, 1.9))


## Waits until the arches of light come.
static func light(t: Node) -> bool:
	await t.until(func(): return (t.b as Valvejaw).inside(), 40.0)
	return (t.b as Valvejaw).inside()


## Catches him: both pull as soon as the light comes.
static func catch_(t: Node, one: String) -> void:
	await light(t)
	await press(t, one)
	await press(t, t.lv.other(one))
	for who: String in ["orange", "coral"]:
		await free_(t, who)


## Pumps in turns until so many strokes are done.
static func pump(t: Node, to: int) -> void:
	var b: Valvejaw = t.b
	while b.state.mode == "shut" and b.state.k < to:
		await turn(t)


## Brings the fight right into a mode, as if it had come there by itself.
static func into(t: Node, mode: String, hp := 2) -> void:
	var b: Valvejaw = t.b
	var lv: Level = t.lv
	await back(t)
	for i in 2:
		var who: String = ["orange", "coral"][(i + 3 - hp) % 2]
		lv.set_state("vj%d" % i, {"only": who, "by": ""})
		lv.set_state("vw%d" % i, {"only": who, "by": ""})
	var place := func(at: Vector3, yaw: float):
		b.spot = at
		b._was = at
		b._goal = at
		b._to_yaw = yaw
	b._pace = 0.0
	b._doing = ""
	b._feint = 0
	b._far.clear()
	b._landed = [true, true]
	var first_: Dictionary = Valvejaw.first()
	first_.erase("mode")
	first_.merge({"hp": hp, "hits": 3 - hp, "dir": -1, "lead": b.whose(0), "next": b.whose(0)}, true)
	match mode:
		"enter", "still":
			place.call(Valvejaw.HOME, Valvejaw.WEST)
			b._enter(mode, first_)
		"swim":
			place.call(Vector3(108.6, Valvejaw.LOW, -6.4), 0.0)
			b._enter("swim", first_)
			b._cross(0)
			await t.wait(0.2)
		"lurk", "snap":
			place.call(Vector3(Valvejaw.LURK[0].x, Valvejaw.LOW, Valvejaw.LURK[0].y), 0.0)
			b._enter(mode, first_)
			await t.wait(0.6)
		"bump":
			place.call(Vector3(114.0, Valvejaw.LOW, Valvejaw.LANE[1]), Valvejaw.EAST)
			b._enter("swim", first_)
			b._cross(0)
			b._startle("tail", {})
			await t.wait(0.3)
		"shut":
			place.call(Vector3(116.93, Valvejaw.LOW, -5.1), Valvejaw.WEST)
			first_.merge({"pull": [lv.clock, lv.clock], "n": b.strokes(), "moved": lv.clock}, true)
			b._enter("shut", first_)
			await t.wait(0.5)
			await pump(t, 2)
		"flood", "burst":
			place.call(Vector3(116.93, ValveLock.FULL - Valvejaw.DRAFT, -4.95), Valvejaw.WEST)
			first_.merge({"pull": [lv.clock - 5.0, lv.clock - 5.0], "k": 8, "n": 8}, true)
			b._enter("flood", first_)
			await t.wait(0.5 if mode == "flood" else 1.2)
		"ashore", "hit", "back", "home", "dry":
			place.call(Vector3(116.93, 1.0, Valvejaw.SHORE), Valvejaw.WEST)
			first_.merge({"need": 4, "q": 1 if mode == "ashore" else 4, "hits": 4 - hp, "moved": lv.clock}, true)
			first_.next = b.whose(1) if mode == "ashore" else b.whose(0)
			b._enter("home" if mode == "dry" else mode, first_)
			await t.wait({"ashore": 1.6, "dry": 2.3}.get(mode, 1.0)) # dry: the falls are just running dry


## Every floor cell of his hall where an explorer fits.
static func room(t: Node) -> int:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.32
	s.height = 1.2
	q.shape = s
	q.collision_mask = Level.BUMP | Level.BEAST
	var n := 0
	for x in range(204, 264):
		for z in range(-3, 13):
			q.transform.origin = Vector3(x * 0.5 + 0.25, 1.75, z * 0.5 + 0.25)
			n += 1 if t.lv.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() else 0
	return n


## The points of his skin as it is now, one of so many.
static func skin(rig: BossRig, every: int) -> PackedVector3Array:
	var mesh: MeshInstance3D = rig.find_children("*", "MeshInstance3D", true, false)[0]
	var arr: Array = mesh.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	var by: Array[Transform3D] = []
	for k in mesh.skin.get_bind_count():
		var b := mesh.skin.get_bind_bone(k)
		by.append(rig.bones.global_transform * rig.bones.get_bone_global_pose(b if b >= 0 else rig.bones.find_bone(mesh.skin.get_bind_name(k))) * mesh.skin.get_bind_pose(k))
	var out := PackedVector3Array()
	for n in range(0, v.size(), every):
		var at := Vector3.ZERO
		for j in per:
			if w[n * per + j] > 0.0:
				at += by[bones[n * per + j]] * v[n] * w[n * per + j]
		out.append(at)
	return out


## On how many places could an explorer stand inside of him, although nothing stops them?
static func holes(t: Node) -> Array:
	var bins := {}
	for q: Vector3 in skin(t.b.rig, 5):
		if q.y > 1.35 and q.y < 2.4:
			bins[Vector2i(floori(q.x * 4.0), floori(q.z * 4.0))] = true
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.32
	s.height = 1.3
	q.shape = s
	q.collision_mask = Level.BUMP | Level.BEAST
	var out := []
	for x in range(108 * 4, 128 * 4):
		for z in range(-6, 24):
			var at := Vector2(x * 0.25 + 0.125, z * 0.25 + 0.125)
			q.transform.origin = Vector3(at.x, 1.75, at.y)
			if bins.has(Vector2i(x, z)) and t.lv.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				out.append(at)
	return out


## What has to be true in every step of a fight.
static func wrong(b: Boss) -> String:
	var c := b as Valvejaw
	if c.state.mode == "shut" and c.state.next != c.turn_of(int(c.state.k)) or c.state.mode == "ashore" and c.state.next != c.turn_of(int(c.state.q)):
		return "the lamp that comes next belongs to the other explorer"
	for i in 2:
		if c._down[i] > 0.7 and c._under(i) != "" and c.level.clock - float(c.state.pull[i]) > 0.5:
			return "a closed door goes through his %s in %s" % [c._under(i), c.state.mode]
	for who: String in ["orange", "coral"]:
		var p: Player = c.level.players[who]
		if c.task(who).length() > 36:
			return "too long: %s" % c.task(who)
		if p.global_position.z < ValveLock.EDGE + 0.3 or p.global_position.y < 0.9 or p.global_position.x > 131.3 and c.fighting():
			return "%s is outside of the arena at %s" % [who, p.global_position.snappedf(0.1)]
		if not in_picture(c, p, p.global_position):
			return "%s is out of the own picture at %s" % [who, p.global_position.snappedf(0.1)]
	return ""


## Does this explorer see themselves when they stand here?
static func in_picture(b: Valvejaw, p: Player, at: Vector3) -> bool:
	var v := b.level.camera_for(p, at)
	if v.is_empty():
		return true
	var see := Transform3D(Basis(), v[0]).looking_at(v[1]).affine_inverse() * (at + Vector3(0, 0.9, 0))
	var scr := Vector2(640, 360) + Vector2(see.x, -see.y) / -see.z * 360.0 / tan(deg_to_rad(22.5))
	return Rect2(10, 90, 1260, 620).has_point(scr)


static var _good := 0


## Only what is wrong gets a line of its own.
static func _sure(t: Node, what: String, ok: bool, note := "") -> void:
	if ok:
		_good += 1
	else:
		t.check(what, false, note)


static func _all_right(t: Node, group: String) -> void:
	t.check("%s: %d rules" % [group, _good], _good > 0)
	_good = 0


static func rules(t: Node) -> void:
	var lv: Level = t.lv
	var b: Valvejaw = t.b
	var o: Player = t.p("orange")
	var c: Player = t.p("coral")
	var more := OS.get_cmdline_user_args()
	if more.has("tricks") or more.has("moments") or more.has("review") or more.has("hammer"): # tools/boss_lab.sh test floodworks "rules tricks" "rules hammer" "rules moments" "rules review"
		await t.until(func(): return b.state.mode == "swim", 20.0)
		if more.has("review"):
			await _reviewed(t)
		elif more.has("hammer"):
			await _hammer(t)
		elif more.has("tricks"):
			await _tricks(t)
		else:
			await _any_moment(t)
		return
	# he comes out of the lock and bites over the edge
	await t.until(func(): return b.state.mode == "swim", 20.0)
	_sure(t, "he is in the lock when he wakes up, but nobody can catch him there right away", b.state.leg == "out" and lv.parts.vj0.prompt("orange") == "" and lv.parts.vj1.prompt("coral") == "")
	await t.until(func(): return b.state.mode == "lurk", 20.0)
	await back(t)
	_sure(t, "he comes to the western lever first, and the half circle shows it", b.state.at == 0 and b._bite.visible)
	o.teleport(Vector3(Valvejaw.LEVERS[0], 1.05, -0.1))
	c.teleport(Vector3(Valvejaw.LEVERS[0], 1.05, 1.0))
	await t.wait(0.1)
	_sure(t, "the text says who is in danger, not whose lever it is", b.task("orange").begins_with("Get back") and not b.task("coral").begins_with("Get back"), "%s / %s" % [b.task("orange"), b.task("coral")])
	_sure(t, "right under his jaws there is no button", lv.parts.vj0.prompt("orange") == "")
	await t.until(func(): return b.state.mode == "snap", 4.0)
	await t.wait(0.3)
	_sure(t, "whoever stays at the lever is bitten, behind the white line nobody is", lv.hearts.orange == 2 and lv.hearts.coral == 3, str(lv.hearts))
	await t.until(func(): return b.state.mode == "swim", 4.0)
	_sure(t, "the levers of the other colour are of no use", lv.parts.vj1.prompt("orange") == "" and lv.parts.vj0.prompt("coral") == "" and lv.parts.vj0.prompt("orange") == "PULL" and lv.parts.vj1.prompt("coral") == "PULL")
	_all_right(t, "he wakes up and bites")
	var unseen := []
	for x in range(204, 263):
		for z in range(-3, 13):
			var at := Vector3(x * 0.5, 1.0, z * 0.5)
			if not in_picture(b, o, at):
				unseen.append(at)
	_sure(t, "at every place of the hall one sees the own explorer", unseen.is_empty(), "%d places, %s" % [unseen.size(), unseen.slice(0, 5)])
	# nobody falls into the canal
	var wet := 0
	for x: float in [103.5, 106.0, 109.0, 112.0, 115.0, 118.0, 121.0, 124.0, 127.0, 130.0]:
		o.teleport(Vector3(x, 1.05, -0.6))
		for i in 50:
			o.move = Vector2(sin(i * 0.4) * 0.4, -1).normalized()
			if i % 12 == 0:
				o.press_jump()
			o.jump_held = true
			await t.get_tree().physics_frame
		wet += 1 if o.global_position.z < ValveLock.EDGE or o.global_position.y < 0.9 else 0
	o.move = Vector2.ZERO
	_sure(t, "nobody gets into the canal from the land", wet == 0, "%d of 10 places" % wet)
	o.teleport(Vector3(106.0, 1.05, 2.0))
	await t.wait(0.5)
	o.teleport(Vector3(106.0, 1.5, -5.0), false)
	await t.wait(1.2)
	_sure(t, "whoever is in the water all the same comes back to the land", o.global_position.z > 0.0 and o.global_position.y > 0.9, str(o.global_position.snappedf(0.1)))
	await back(t)
	# a door that nobody helps
	b.state.fails = 0
	await t.until(func(): return b.state.mode == "swim" and b.state.leg != "out" and b.spot.x < 109.0 and b.spot.z < -5.5, 60.0)
	await press(t, "coral")
	await t.wait(0.45)
	_sure(t, "a lever lets its door fall", b._down[1] > 0.9 and b._down[0] < 0.1, str(b._down))
	await t.wait(1.3)
	_sure(t, "nobody helps: it springs open again, and the hand with it", b._down[1] < 0.1 and c.holding == "" and b.state.fails == 0, "%s '%s' %d" % [b._down, c.holding, b.state.fails])
	await back(t)
	_all_right(t, "levers, doors, and nobody in the water")
	# every wrong moment
	await into(t, "swim", 3)
	await t.until(func(): return b._ends().y > 113.6, 20.0)
	await press(t, "orange")
	await t.wait(0.5)
	_sure(t, "only his head is in: the door falls on his neck and jumps up again", b.state.mode == "bump" and b.state.why == "head" and b.state.fails == 1 and b._down[0] < 0.5, "%s %s" % [b.state.mode, b.state.why])
	_sure(t, "a wrong try costs no heart", lv.hearts.orange == 3 and lv.hearts.coral == 3)
	_sure(t, "meanwhile no lever can be used", lv.parts.vj0.prompt("orange") == "" and o.holding == "" and c.holding == "")
	await back(t)
	_sure(t, "then he comes in after all", await light(t))
	await into(t, "swim", 3)
	await t.until(func(): return b.spot.x > 114.6, 20.0)
	await press(t, "orange")
	await press(t, "coral")
	await t.wait(0.4)
	_sure(t, "a moment too early: his tail was still outside", b.state.mode == "bump" and b.state.why == "tail", "%s %s" % [b.state.mode, b.state.why])
	await t.wait(1.6)
	_sure(t, "the reason stays long enough to read it", b.state.mode == "swim" and b.task("orange") == Valvejaw.WHY.tail)
	await into(t, "swim", 3)
	await light(t)
	await press(t, "orange")
	await t.wait(0.1)
	_sure(t, "one has pulled: the texts say who has to do it now", b.task("orange").begins_with("Your friend") and b.task("coral").begins_with("NOW"))
	await t.until(func(): return b.state.mode == "bump", 2.0)
	_sure(t, "only one door: he is startled and swims on", b.state.why == "one", b.state.why)
	await into(t, "swim", 3)
	await light(t)
	await press(t, "orange")
	await free_(t, "orange")
	await t.wait(b.together() + 0.05)
	await press(t, "coral")
	await t.wait(0.1)
	_sure(t, "the second door too late: he is not caught", b.state.mode != "shut", b.state.mode)
	await into(t, "swim", 3)
	await t.until(func(): return b._ends().y > 109.2, 20.0)
	await press(t, "orange")
	await t.until(func(): return b.state.mode == "bump", 1.5)
	_sure(t, "a door right in front of him: he bumps his nose", b.state.why == "early" and b._ends().y < 112.0, "%s, nose at %.1f" % [b.state.why, b._ends().y])
	await into(t, "swim", 3)
	await t.until(func(): return b._ends().y > 124.6, 20.0)
	await press(t, "coral")
	await t.wait(0.5)
	_sure(t, "too late: he was on his way out", b.state.why == "left", "%s %s" % [b.state.mode, b.state.why])
	_all_right(t, "every wrong moment to pull")
	# caught
	await into(t, "swim", 3)
	await light(t)
	await press(t, "coral")
	await t.wait(b.together() - 0.3)
	await press(t, "orange")
	_sure(t, "both within a second while he is inside: caught", b.state.mode == "shut" and b.state.next == "coral" and o.holding == "" and c.holding == "", b.state.mode)
	await t.wait(0.9)
	_sure(t, "the doors stay shut and the glass comes up", b._down[0] > 0.9 and b._down[1] > 0.9 and b._glass > 0.5)
	_sure(t, "whoever pulled first pumps first, the other one has to wait", lv.parts["vj%d" % b.mine("coral")].prompt("coral") == "PUMP" and lv.parts["vj%d" % b.mine("orange")].prompt("orange") == "WAIT")
	await press(t, "orange")
	_sure(t, "not your turn: the first time there is nothing to lose", b.state.k == 0 and b.state.clunk[0] == 0 and b.task("orange").begins_with("Not your turn"))
	await free_(t, "orange")
	await t.wait(0.4)
	await turn(t)
	_sure(t, "the first stroke", b.state.k == 1 and b.state.next == "orange")
	await t.wait(0.1) # an answer, not a press at the same moment
	await press(t, "orange")
	_sure(t, "before her stroke is over it does not count yet", b.state.k == 1 and b.state.next == "orange")
	await t.until(func(): return b.state.k == 2, 1.0)
	_sure(t, "but then: the second one by the other hand", b.state.k == 2 and b.state.next == "coral")
	await press(t, "orange")
	_sure(t, "two quick taps by mistake are forgiven", b.state.k == 2, str(b.state.k))
	await t.wait(0.25)
	await press(t, "orange")
	_sure(t, "twice in a row: the last stroke is undone, and his lamp has gone out again", b.state.k == 1 and b.state.next == "orange")
	await free_(t, "orange")
	await turn(t)
	await t.until(func(): return b.due("coral"), 2.0)
	await press(t, "coral")
	await t.wait(1.0)
	_sure(t, "a hand that only holds on does not pump again", b.state.k == 3 and c.holding == "vj1")
	_sure(t, "the water lifts him", b.spot.y > Valvejaw.LOW + 0.6, "%.2f" % b.spot.y)
	await free_(t, "coral")
	await t.until(func(): return b.state.k == 2, 8.0)
	await press(t, "orange") # until now it was his turn
	_sure(t, "a moment too late: the water has sunk, but it costs no second stroke", b.state.k == 2 and b.state.next == "coral", "%d %s" % [b.state.k, b.state.next])
	await free_(t, "orange")
	await t.until(func(): return b.state.k == 0, 8.0)
	_sure(t, "nobody pumps: it sinks again", b.state.k == 0 and b.state.mode == "shut")
	await t.until(func(): return b.state.mode != "shut", 6.0)
	_sure(t, "empty: the doors spring open, he is free", b.state.mode == "bump" and b.state.why == "sunk")
	_all_right(t, "pumping in turns")
	await into(t, "shut", 3)
	b._time = b.strong() - 5.0
	b._t = b._time
	b.state.moved = lv.clock
	await t.wait(0.05)
	_sure(t, "towards the end the text says that he forces the doors", b.task(b.state.next).begins_with("Quick"), b.task(b.state.next))
	while b.state.mode == "shut" and b._time < 60.0: # they pump, but always take the stroke back again
		b.state.k = 2
		b.state.next = b.turn_of(2)
		b.state.moved = lv.clock
		await t.get_tree().physics_frame
	_sure(t, "too slow for too long: he forces the doors", b.state.mode == "bump" and b.state.why == "strong" and b._time < 1.0, "%s %s" % [b.state.mode, b.state.why])
	# full
	await into(t, "swim", 3)
	b.state.fails = 0
	await catch_(t, "orange")
	await pump(t, 5)
	o.teleport(Vector3(118.0, 1.05, -1.2)) # right at the glass
	c.teleport(Vector3(125.6, 1.05, 0.4))
	await t.until(func(): return b.due("coral"), 2.0)
	lv._use("coral", "vj1", true, c.global_position)
	await t.wait(0.05)
	_sure(t, "the last stroke: full, and the striped field turns red", b.state.mode == "flood" and b._field.visible, "%s, %d of %d" % [b.state.mode, b.state.k, b.state.n])
	_sure(t, "only whoever stands on it is told to run", b.task("orange").begins_with("Off") and not b.task("coral").begins_with("Off"))
	await t.until(func(): return b.state.mode == "ashore", 3.0)
	_sure(t, "the wave throws him on land and hits whoever stands on the field, nobody else", b.spot.y == 1.0 and lv.hearts.orange == 2 and lv.hearts.coral == 3, str(lv.hearts))
	_sure(t, "it washes that one to the front, not under him", o.global_position.z > Valvejaw.SHORE + 2.4, str(o.global_position.snappedf(0.1)))
	o.hurt_left = 0.0
	await t.wait(1.2)
	var g := b.rig.gold_at()
	_sure(t, "the wheel is turned to you, as high as your hands", g.y > 1.9 and g.y < 3.0 and g.z > Valvejaw.SHORE + 1.2, str(g.snappedf(0.1)))
	_sure(t, "nobody can walk into him", holes(t).size() == 0, str(holes(t).slice(0, 6)))
	var first_: String = b.state.next
	var then_ := lv.other(first_)
	await press(t, then_, "vw")
	_sure(t, "the other hand first", b.state.q == 0)
	await free_(t, then_)
	await turn(t, "vw")
	_sure(t, "a quarter turn", b.state.q == 1 and b.state.next == then_)
	await t.wait(0.4)
	await press(t, first_, "vw")
	_sure(t, "twice in a row: it slips back", b.state.q == 0 and b.state.next == first_)
	_sure(t, "nobody stands inside of him", ["orange", "coral"].all(func(w): return t.p(w).global_position.z > Valvejaw.SHORE + 1.4))
	await t.until(func(): return b.state.mode != "ashore", 14.0)
	_sure(t, "too slow: he gets back on his feet and into the water", b.state.mode == "back" and b.state.why == "late" and b.state.hp == 3 and lv.parts.vj0.state.only == "orange")
	_all_right(t, "the wave and the wheel")
	# nobody is flung about while he lies, is hit, and jumps away
	await into(t, "ashore", 2)
	for who: String in ["orange", "coral"]:
		await at_(t, who, "vw")
	await t.wait(0.2)
	var stood := [o.global_position, c.global_position]
	b.state.q = 3
	b.state.next = b.turn_of(3)
	await turn(t, "vw")
	_sure(t, "round two is won", b.state.mode == "hit" and b.state.hp == 1, "%s %d" % [b.state.mode, b.state.hp])
	var far := 0.0
	var e := 0.0
	while e < 3.4: # hit, and back into the water
		await t.get_tree().physics_frame
		e += 1.0 / 60.0
		for i in 2:
			var d: Vector3 = [o, c][i].global_position - stood[i]
			far = maxf(far, Vector2(d.x, d.z).length())
	_sure(t, "whoever stands at the wheel is not pushed about", far < 0.5, "%.2f m at most" % far)
	_sure(t, "the levers have changed hands", lv.parts.vj0.state.only == "orange" and lv.parts.vj1.state.only == "coral" and lv.parts.vw0.state.only == "orange")
	await into(t, "home", 1)
	_sure(t, "nor can anybody walk into him while he yawns", holes(t).size() == 0, str(holes(t).slice(0, 6)))
	# his tail and the jet of water
	await into(t, "swim", 2)
	await catch_(t, "orange")
	_sure(t, "round two: more strokes, and the levers are the other way round", b.state.n == 8 and b.mine("orange") == 1)
	await pump(t, 3)
	_sure(t, "after the third stroke he aims at the lever that has just pumped", b.state.slap == b.mine("orange") and b._splash.visible, "%s" % b.state.slap)
	_sure(t, "that one is told to step aside", b.task("orange").begins_with("Water") and not b.task("coral").begins_with("Water"))
	await t.until(func(): return b.state.slap < 0, 3.0)
	_sure(t, "whoever stays there is hit, and the hand opens", lv.hearts.orange == 2 and lv.hearts.coral == 3 and o.holding == "", str(lv.hearts))
	o.hurt_left = 0.0
	await t.wait(0.4)
	await press(t, "orange")
	await free_(t, "orange")
	await pump(t, 4)
	_sure(t, "nobody is hit twice for the same stroke", b.state.slap < 0 and b.state.k == 4, "%s %s" % [b.state.slap, b.state.k])
	_all_right(t, "round two")
	# round three
	await into(t, "swim", 1)
	b._feint = 1
	await t.until(func(): return b.state.leg == "grin", 40.0)
	_sure(t, "round three: he only puts his head in", b.state.leg == "grin" and b._ends().y > 112.6 and b._ends().x < 111.0 and not b.inside(), str(b._ends().snappedf(0.1)))
	await press(t, "coral" if b.mine("coral") == 0 else "orange")
	await t.wait(0.5)
	_sure(t, "whoever falls for it hits his neck", b.state.mode == "bump" and b.state.why == "head", "%s %s" % [b.state.mode, b.state.why])
	await back(t)
	_sure(t, "then he comes in earnest", await light(t))
	# how far things are apart
	var quick: float = (Valvejaw.LEVERS[1] - Valvejaw.LEVERS[0]) / Player.SPEED
	_sure(t, "nobody can pull both levers alone, even without colours", quick > (Valvejaw.TOGETHER + 0.45) * 1.8, "%.1f s to run, %.2f s allowed at most" % [quick, Valvejaw.TOGETHER + 0.45])
	var ok := 0
	for r in 3:
		for fails in 12:
			var n := Valvejaw.strokes_of(r, fails)
			ok += 1 if n / 2 > 1 + Valvejaw.slaps_of(r, fails).size() and n % 2 == 0 and Valvejaw.TURNS[r] % 2 == 0 else 0 # a friend who only holds on pumps once, and once more after each blow
	_sure(t, "a friend who only holds on can never fill the lock, in no round and after any number of tries", ok == 36, "%d of 36" % ok)
	_all_right(t, "round three, and what can never happen")
	await into(t, "swim", 3)


## Two who hammer their buttons, and two who always do the same.
static func _tricks(t: Node) -> void:
	var b: Valvejaw = t.b
	var lv: Level = t.lv
	for hp: int in [3, 1]:
		for how: String in ["both hammer their levers all the time", "both press at the same moments", "both press at the same moments, 4 times a second", "both press at the same moments, 2.5 times a second", "both press at the same moments, twice a second", "one plays well, the other one hammers"]:
			await into(t, "swim", hp)
			b.state.fails = 0
			var good := BossPlay.new(b, "orange", t.use_for("orange"))
			good.lead = true
			var e := 0.0
			var got := 0
			var full := 0
			var last := ""
			while e < 50.0:
				await t.get_tree().physics_frame
				e += 1.0 / 60.0
				var n := int(e * 60.0)
				for who: String in ["orange", "coral"]:
					var p: Player = t.p(who)
					p.hurt_left = 0.0
					lv.hearts[who] = 3
					if who == "orange" and how.begins_with("one"):
						good.step(1.0 / 60.0)
						continue
					var id: String = ("vw%d" if b.state.mode == "ashore" else "vj%d") % b.mine(who)
					var to := (lv.parts[id] as Node3D).global_position + Vector3(0, 0.05, 1.05)
					if p.global_position.distance_to(to) > 0.8:
						p.teleport(to)
					var beat := 15 if how.contains("4 times") else 24 if how.contains("2.5") else 30 if how.contains("twice") else 9 if how.contains("same") else (7 if who == "orange" else 8) # frames from one press to the next
					if n % beat == 0:
						lv._use(who, id, true, p.global_position)
					elif n % beat == 4 and p.holding != "":
						lv._use(who, p.holding, false, p.global_position)
				if b.state.mode != last:
					last = b.state.mode
					got += 1 if last == "shut" else 0
					full += 1 if last == "flood" else 0
				if last in ["flood", "hit"]:
					break
			good.stop()
			t.check("round %d, %s: that leads nowhere" % [4 - hp, how], full == 0, "caught %d times, full %d times, %d wrong tries" % [got, full, b.state.fails])


## He is locked in, or lies on land, and both tap their buttons without looking, each in a rhythm of its own.
static func _hammer(t: Node) -> void:
	var b: Valvejaw = t.b
	var lv: Level = t.lv
	for mode: String in ["shut", "ashore"]:
		for hp: int in [3, 1] if mode == "shut" else [2, 1]: # in round one the wheel only takes one hand of each
			var done := []
			for pair: Array in [[15, 15, 0], [17, 15, 3], [20, 20, 0], [24, 24, 0], [24, 26, 5], [30, 30, 0], [30, 26, 7], [12, 30, 0], [45, 45, 0], [60, 60, 0], [90, 90, 0], [60, 60, 3]]: # frames from one tap to the next, and by how much the second one is late
				await into(t, mode, hp)
				if mode == "shut":
					lv.set_state("boss", {"k": 0, "next": b.whose(0), "lead": b.whose(0), "moved": lv.clock + 0.45})
				else:
					lv.set_state("boss", {"q": 0, "need": b.quarters(), "next": b.whose(0), "lead": b.whose(0), "moved": lv.clock + 0.2})
				for who: String in ["orange", "coral"]:
					await at_(t, who, "vw" if mode == "ashore" else "vj")
				var n := 0
				while b.state.mode == mode and n < 60 * 30:
					await t.get_tree().physics_frame
					n += 1
					for i in 2:
						var who: String = ["orange", "coral"][i]
						var p: Player = t.p(who)
						var id: String = ("vw%d" if mode == "ashore" else "vj%d") % b.mine(who)
						p.hurt_left = 0.0
						lv.hearts[who] = 3
						if n % int(pair[i]) == int(pair[2]) * i:
							lv._use(who, id, true, p.global_position)
						elif n % int(pair[i]) == (int(pair[2]) * i + 6) % int(pair[i]) and p.holding != "":
							lv._use(who, p.holding, false, p.global_position)
				if b.state.mode == ("flood" if mode == "shut" else "hit"):
					done.append("%s after %.1f s" % [pair, n / 60.0])
			t.check("round %d, %s: tapping without looking does not work, or once by luck" % [4 - hp, "at the pumps" if mode == "shut" else "at the wheel"], done.size() <= 1, ", ".join(done))


## The fight starts again, both are down, or the friend is replaced by the AI, at any moment.
static func _any_moment(t: Node) -> void:
	var b: Valvejaw = t.b
	var lv: Level = t.lv
	var k: Pack = lv.parts.pack_boss
	var all := ["enter", "swim", "lurk", "snap", "bump", "shut", "flood", "burst", "ashore", "hit", "back", "home", "dry"]
	await into(t, "swim", 3)
	var free := room(t)
	var bad := []
	for mode: String in all:
		await into(t, mode, 1 if mode in ["home", "dry"] else 2)
		for who: String in ["orange", "coral"]: # with a hand at something, if there is anything
			var what := "vw" if mode == "ashore" else "vj"
			if (lv.parts["%s%d" % [what, b.mine(who)]] as Part).prompt(who) != "":
				await press(t, who, what)
		lv._restart()
		await t.wait(0.12)
		var fine: bool = b.state.hp == 3 and b.state.k == 0 and b.spot.distance_to(Valvejaw.HOME) < 0.3 and b.state.mode in ["still", "enter"] and not is_instance_valid(b._prize) and not b.rig.gold_off
		fine = fine and lv.parts.vj0.state.only == "orange" and lv.parts.vj0.state.by == "" and lv.parts.vw0.state.by == "" and t.p("orange").holding == "" and t.p("coral").holding == ""
		await t.wait(2.6)
		var now_ := room(t)
		fine = fine and b._down[0] < 0.05 and b._down[1] < 0.05 and b._glass < 0.05 and absf(b._high - ValveLock.WATER) < 0.05 and b.lock._falls[0].visible and b.lock._falls[0].scale.x > 0.95 and now_ == free and not lv.players.orange.down
		if not fine:
			bad.append("%s (%s hp %d, room %d of %d, doors %s, falls %.2f)" % [mode, b.state.mode, b.state.hp, now_, free, b._down, b.lock._falls[0].scale.x])
	t.check("starting again at any moment: everything is as in the beginning", bad.is_empty(), ", ".join(bad) if bad.size() else "%d moments" % all.size())
	bad = []
	for mode: String in ["shut", "burst", "ashore", "back"]:
		await into(t, mode, 2)
		for who: String in ["orange", "coral"]:
			t.p(who).hurt_left = 0.0
			lv.hearts[who] = 1
			lv.hurt(who, t.p(who).global_position + Vector3(0, 0, -1))
		await t.wait(2.6)
		if not (b.state.hp == 3 and k.state.on and not t.p("orange").down and not t.p("coral").down):
			bad.append(mode)
	t.check("both down at any moment: the fight begins again", bad.is_empty(), str(bad))
	bad = []
	for mode: String in ["swim", "lurk", "shut", "burst", "ashore", "back"]:
		await into(t, mode, 2)
		if mode == "shut":
			await press(t, b.state.next)
		lv.friend_gone() # Coral's phone is lost, and the companion plays her
		lv.set_ai("coral")
		var me := BossPlay.new(b, "orange", t.use_for("orange"))
		me.lead = true
		me.slow = 0.3
		var e := 0.0
		while b.state.hp > 1 and e < 70.0:
			me.step(1.0 / 60.0)
			await t.get_tree().physics_frame
			e += 1.0 / 60.0
		me.stop()
		if b.state.hp > 1:
			bad.append(mode)
		lv.set_ai("")
		lv.players.coral.local = true
	t.check("the AI takes over at any moment, and the two win the round", bad.is_empty(), str(bad))
	await into(t, "swim", 3)


## What reviewers found.
static func _reviewed(t: Node) -> void:
	var b: Valvejaw = t.b
	var lv: Level = t.lv
	var use := func(who: String): lv._use(who, "vj%d" % b.mine(who), true, t.p(who).global_position)
	# only one pulls: afterwards the levers rest until he is out, then he can be caught again
	for hp: int in [3, 2]:
		await into(t, "swim", hp)
		await light(t)
		await press(t, b.whose(0))
		await t.until(func(): return b.state.mode == "bump", 3.0)
		t.check("one alone startles him", b.state.mode == "bump" and b.state.why == "one", str(b.state.why))
		await free_(t, "orange")
		await free_(t, "coral")
		await t.until(func(): return b.state.mode == "swim", 3.0)
		var shown := 0
		var fails: int = b.state.fails
		var s := 0.0
		while s < 12.0 and b.state.leg == "out":
			await t.get_tree().physics_frame
			s += 1.0 / 60.0
			shown += int(b.state.leg == "out" and (lv.parts.vj0.prompt(b.whose(0)) != "" or lv.parts.vj1.prompt(b.whose(1)) != ""))
		var e := b._ends()
		t.check("until he has left the lock no lever says PULL", shown == 0 and b.state.leg == "" and int(b.state.fails) == fails and (e.y < 114.0 or e.x > 121.0), "%.1f s, %s, shown %d, leg %s, fails %d of %d" % [s, e.snappedf(0.1), shown, b.state.leg, b.state.fails, fails])
		await back(t)
		await catch_(t, b.whose(1))
		t.check("the next time he can be caught as usual", b.state.mode == "shut", b.state.mode)
	# both a moment quicker than the light
	for early: float in [0.05, 0.15, 0.25]:
		for turns in 2:
			await into(t, "swim", 3)
			if turns == 1:
				await t.until(func(): return b.state.dir < 0, 30.0)
				await back(t)
			for who: String in ["orange", "coral"]:
				await at_(t, who)
			var due := 0.0
			while not b.inside(): # when will he be wholly in?
				var a := b._ends()
				due = (a.x - Valvejaw.INNER[0]) if b.state.dir > 0 else (Valvejaw.INNER[1] - a.y)
				if b._chance and due < 0.0 and due > -maxf(b._pace, 0.1) * early and b.state.mode == "swim":
					break
				await t.get_tree().physics_frame
			var ahead: bool = not b.inside()
			use.call("orange")
			use.call("coral")
			await t.until(func(): return b.state.mode in ["shut", "bump"], 3.0)
			t.check("both pull %.2f s before the light (%s): he is caught" % [early, "eastward" if b.state.dir > 0 else "westward"], ahead and b.state.mode == "shut", "%s %s, %s" % [b.state.mode, b.state.why, ahead])
	# the lever in front of him is pulled long before the light
	await into(t, "swim", 3)
	for who: String in ["orange", "coral"]:
		await at_(t, who)
	await t.until(func(): return b.state.dir > 0 and b._chance and b._ends().x > Valvejaw.INNER[0] - 0.8 * Valvejaw.PACE[0], 30.0)
	use.call(b.whose(1))
	await t.until(func(): return b.state.mode == "bump", 4.0)
	t.check("pulled 0.8 s before the light: the card says that it was too early", b.state.why == "soon" and b.task("orange") == "Too early: wait for the light", "%s, %s" % [b.state.why, b.task("orange")])
	for who: String in ["orange", "coral"]:
		await free_(t, who)
	# somebody stays at the lever while he comes out of the lock
	for side in 2:
		await into(t, "swim", 3)
		await t.until(func(): return b._doing == "cross" and b.state.dir == (-1 if side == 0 else 1), 30.0)
		await t.until(func(): return b.spot.x < 111.5 if side == 0 else b.spot.x > 125.5, 30.0)
		t.p(b.whose(side)).teleport(Vector3(Valvejaw.LEVERS[side], 1.05, -0.05))
		await t.until(func(): return b._doing == "bite", 6.0)
		var s := 0.0
		var most := 0.0
		var in_ := 0.0
		var yaw := b._to_yaw
		while b.state.mode == "swim" and s < 9.0:
			await t.get_tree().physics_frame
			s += 1.0 / 60.0
			most = maxf(most, absf(rad_to_deg(angle_difference(yaw, b._to_yaw))) * 60.0)
			yaw = b._to_yaw
			in_ = maxf(in_, b.spot.x - 109.9 if side == 0 else 126.6 - b.spot.x)
		t.check("to whoever stays at the %s lever he comes on the short way" % ["western", "eastern"][side], b.state.mode == "lurk" and b.state.at == side and in_ < 0.3 and most < 320.0 and s < 5.0, "%.1f s, %.0f degrees a second at most, %.1f m back" % [s, most, in_])
		await back(t)
	# presses that come a moment too early
	await into(t, "swim", 3)
	await catch_(t, b.whose(0))
	var one: String = b.state.next
	await press(t, one)
	t.check("a press right after the catch is not lost", b.state.k == 0 and not b.due(one))
	await free_(t, one)
	await t.wait(0.9)
	t.check("it counts as soon as the pump is ready", b.state.k == 1 and b.state.next == lv.other(one), "%d strokes" % b.state.k)
	await at_(t, one)
	await at_(t, lv.other(one))
	await t.until(func(): return b.due(b.state.next), 2.0)
	use.call(b.state.next)
	await t.wait(0.2)
	use.call(b.state.next) # 0.2 seconds after the first one
	await t.wait(0.05)
	t.check("nor one that comes 0.2 s after the friend's stroke", b.state.k == 2, "%d" % b.state.k)
	await t.wait(0.4)
	t.check("that one counts a moment later", b.state.k == 3, "%d" % b.state.k)
	for who: String in ["orange", "coral"]:
		await free_(t, who)
	# an early press is forgotten when the turn goes back to the friend
	await into(t, "swim", 3)
	await catch_(t, b.whose(0))
	await t.until(func(): return b.due(b.state.next), 2.0)
	var a: String = b.state.next
	var c := lv.other(a)
	for who: String in [a, c]:
		await at_(t, who)
	await t.wait(0.5)
	use.call(a)
	await t.wait(0.17)
	use.call(c) # too early
	await free_(t, a)
	await t.wait(0.05)
	var kept: bool = not b._soon.is_empty()
	use.call(a) # and once more by mistake
	t.check("whoever pulls twice loses the stroke, and it is his turn again", kept and b.state.k == 0 and b.state.next == a, "%s %d %s" % [kept, b.state.k, b.state.next])
	for who: String in [a, c]:
		await free_(t, who)
	await t.wait(0.7)
	use.call(a)
	await t.wait(0.7)
	t.check("the friend's early press from before does not count any more", b.state.k == 1 and b.state.next == c, "%d %s" % [b.state.k, b.state.next])
	await free_(t, a)
	# one blow after the other
	await into(t, "swim", 1)
	b._pass = 2
	b._feint = 0
	await catch_(t, b.whose(0))
	await pump(t, 2)
	var most := -1
	var changes := 0
	var last: int = b.state.slap
	while b.state.mode == "shut" and b.state.k < 8:
		var next_: String = b.state.next
		await at_(t, next_)
		await t.until(func(): return b.due(next_), 1.0)
		use.call(next_)
		await t.get_tree().physics_frame
		await free_(t, next_)
		if b.state.slap != last:
			changes += int(last >= 0 and b.state.slap >= 0)
			last = b.state.slap
			most = maxi(most, last)
	t.check("in round three no blow replaces one that is still coming", changes == 0 and most >= 0, "%d replaced" % changes)
	for who: String in ["orange", "coral"]:
		await free_(t, who)
	# he turns round in the pool: as long as his tail is in the door, its lever rests
	await into(t, "swim", 3)
	var bad := 0
	var ways := 0
	var s3 := 0.0
	while s3 < 45.0:
		await t.get_tree().physics_frame
		s3 += 1.0 / 60.0
		for i in 2:
			var tail_in: bool = b._under(i) == "tail" and (b._ends().y > 125.0 if i == 1 else b._ends().x < 111.0) and b.state.leg != "back" and b.state.mode == "swim" and not b.inside(Valvejaw.LATE)
			var leaving: bool = tail_in and (b.state.dir > 0) == (i == 0) and b._s < 2.5 and b._doing == "cross" # already on his way back, but not yet out
			ways += int(leaving)
			bad += int(leaving and lv.parts["vj%d" % i].prompt(b.whose(i)) == "PULL")
	t.check("no lever says PULL while his tail is still in its door", bad == 0, "%d of %d pictures" % [bad, ways])
	# he forces the doors: they shake, but nothing splashes and the camera is still
	await into(t, "swim", 3)
	await catch_(t, b.whose(0))
	await t.wait(1.5)
	b._time = b.strong() - 5.0
	b._t = b._time
	lv.set_state("boss", {"since": lv.clock - b._time, "moved": lv.clock + 2.0})
	await t.wait(0.3)
	var seen := [0, 0.0]
	var count := func(_n: Node): seen[0] += 1
	lv.child_entered_tree.connect(count)
	var s2 := 0.0
	while s2 < 2.0 and b.state.mode == "shut":
		await t.get_tree().physics_frame
		s2 += 1.0 / 60.0
		seen[1] = maxf(seen[1], 1.0 - b._down[0])
	lv.child_entered_tree.disconnect(count)
	t.check("while he forces the doors they shake, but do not splash all the time", b.state.mode == "shut" and seen[1] > 0.03 and seen[0] < 30, "%s, shaken by %.2f, %d new things in 2 s" % [b.state.mode, seen[1], seen[0]])
	await into(t, "enter", 3)
	await at_(t, b.whose(0))
	t.check("the card names the light, for he lies in the lock already", b.task(b.whose(0)) == "Wait for the arches of light", b.task(b.whose(0)))
