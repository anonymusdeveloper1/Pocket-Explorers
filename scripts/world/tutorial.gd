class_name Tutorial
extends Trail
## The tutorial: a small training ground that one really plays in, together with the AI. Ten lessons, one thing at a
## time: walk, look around, jump, hold something for your friend, show them what only you can read, ask the compass,
## carry, get out of the red, help your friend up, and hold both handles of a gate at once. What the fingers do is in
## scripts/ui/coach.gd, the part of the AI in Companion._tutorial.
## It needs no room and no network: `offline` is on, and whoever plays is Orange.

signal learned(n: int) ## this lesson is done

## Name, stage, its picture, and the button that comes with it. The others are not on the screen yet.
const LESSONS := [
	["walk", 0, "run", ""], ["look", 0, "look", ""], ["jump", 0, "jump", "jump"],
	["hold", 1, "lever/hold", "use"], ["sign", 1, "sign_orange/point", ""],
	["help", 2, "compass", ""], ["carry", 2, "weight_cube/carry", "ask"], ["red", 2, "red_ring", "pin"], ["rescue", 2, "heart", ""], ["gate", 2, "handles/hold", ""],
]
const GOAL := Vector3(4.7, 1, 1.9) ## the first way leads there, to Coral
const BROOKS := [[10, 12], [15, 17], [33, 39], [61, 67]] ## water across the way, from here to there
const EDGE := 0.35 ## whoever stands on the very edge of a bank is so far over the water
const MEADOW := Rect2(73.0, -3.4, 9.6, 8.4) ## where the apples fall
const TREE := Vector3(78.6, 1, -5.6)
const SLOW := [3.4, 2.6] ## seconds until the first and the second apple land

var lesson := 0
var since := 0.0 ## seconds since it began
var signs := [] ## what stands on Coral's three buttons
var answer := 0 ## the button that is on your sign
var pointed := "" ## the button you have tapped, until Coral has pressed it
var wrong := 0 ## how often that was not the right one
var asked := false ## you have pressed SHOW ME
var dodged := 0 ## apples that missed you
var _read := 0.0 ## seconds you have been at your sign
var _turned := 0.0 ## how far you have turned the camera
var _wait := 0.0
var _struck := false ## the big apple has hit Coral...
var _helped := false ## ...and you have helped her up
var _rained := false ## the first red ring has been there
var _wrong_for := 0.0 ## seconds you have been carrying a weight that does not belong on the plate
var _lamps: Array = [] ## one on each picture sign beside the way: green when you can do it


func title() -> String: return "Tutorial"
func playful() -> bool: return false # one thing at a time
func now() -> String: return LESSONS[lesson][0] if lesson < LESSONS.size() else ""
## Is the lesson that comes now in this room? Between two rooms there is only the gate.
func here() -> bool: return lesson < LESSONS.size() and LESSONS[lesson][1] == stage
func puzzle_done(s: int) -> bool: return lesson >= [3, 5, 9][s]
func has_read() -> bool: return _read > 0.9


func spawn(s: int, who: String) -> Vector3:
	for q: Array in [[1, "bridge_a", 40.8], [2, "bridge_b", 70.0]]: # as soon as the bridge stays down, one begins behind it
		if s == q[0] and parts.has(q[1]) and parts[q[1]].state.latched:
			return Vector3(q[2], 1.0, 0.9 if who == "orange" else -0.9)
	if s > 0:
		return super(s, who)
	return Vector3(1.3, 1.0, 0.7) if who == "orange" else GOAL + Vector3(0.8, 0, -1.3) # she is there already and waves, low enough to be seen under what she says, and near enough for the narrow picture of a tablet


# --- What is built -------------------------------------------------------------------------------

func _build() -> void:
	rooms = [[-4, 22, 0], [23, 53, 0], [54, 88, 0]]
	wall_kind = "grass"
	Atmosphere.add(self, Vector3(-48, -40, 0))
	Atmosphere.clouds(self, Vector3(44, 3, 0), 62.0, 9)
	_ground()
	for k in 3:
		close_room(k, -7, 6, 4)
	_building = 1
	add_part(Lever.new(), "lever_a", Vector3(30.4, 1, 2.6), {"by": "", "only": "orange"})
	add_part(Bridge.new(), "bridge_a", Vector3(BROOKS[2][0], 1, 0), {"down": false, "latched": false})
	add_weight("w_latch", "tower", Vector3(41.8, 1, 3.9))
	add_socket("latch", "tower", Vector3(41.0, 1, -2.9))
	signs = [1, 3, 4, 5] # without the square, which looks like an empty sign, and the trio, which is on a weight close by
	for i in range(3, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: int = signs[i]
		signs[i] = signs[j]
		signs[j] = tmp
	signs = signs.slice(0, 3)
	answer = rng.randi_range(0, 2)
	add_board("clue", Vector3(44.2, 1, -4.4), "Your sign", "orange", [["This is the right one:", signs[answer]]]).set_meta("large", true)
	var pick := Pick.new()
	pick.cfg = {"answer": answer}
	var lock := SignLock.new()
	lock.signs = signs
	lock.begin([pick])
	lock.view_at = Vector3(48.2, 1, -4.0)
	lock.view_area = Rect2(39.5, -7.0, 13.4, 13.0) # there the camera takes in all three signs, clear of the keys
	lock.view_scale = 1.4
	lock.view_pull = 0.55
	add_part(lock, "lock", lock.view_at)
	for i in 3:
		add_knob(lock, "k%d" % i, lock.view_at + Vector3((i - 1) * SignLock.APART, 0, 0), i, "", "coral")
	_building = 2
	add_part(Lever.new(), "lever_b", Vector3(58.4, 1, -2.9), {"by": "", "only": "coral"})
	add_part(Bridge.new(), "bridge_b", Vector3(BROOKS[3][0], 1, 0), {"down": false, "latched": false})
	add_socket("plate", "cube", Vector3(69.2, 1, -2.7))
	var shapes := ["cube", "cross", "tower"]
	var first := rng.randi_range(0, 2)
	for i in 3:
		add_weight("w_" + shapes[(first + i) % 3], shapes[(first + i) % 3], Vector3(69.0 + i * 2.0, 1, 3.9 + (0.5 if i == 1 else 0.0)))
	add_part(Apples.new(), "apples", TREE)
	_shut_behind(44.2, -4.4, 2.0)
	_shut_behind(lock.view_at.x, lock.view_at.z - 0.42, 5.2)
	terrain.build()
	terrain.add_water(Rect2(-24, -20, 140, 60), Vector3(0, 0, 0.8))
	Horizon.add(self, terrain, "green", 4)
	_dress()


func _wet(x: int) -> bool: return BROOKS.any(func(b): return x >= b[0] and x < b[1])


func _ground() -> void:
	var t := terrain
	var r := RandomNumberGenerator.new()
	r.seed = 52
	for x in range(-19, 111):
		if _wet(x): # the rock from which the water comes down
			for z in range(-18, -9):
				t.put(x, z, 5, "dark")
			continue
		for z in range(-18, -7):
			t.put(x, z, 3 + int((-7 - z) * 0.75) + r.randi_range(0, 1), "grass" if r.randf() > 0.08 else "stone")
		if x >= -8 and x < 100:
			t.fill(x, -7, x + 1, 6, 1)
		else: # hills at both ends
			for z in range(-7, 7):
				t.put(x, z, 2 + mini(maxi(-9 - x, x - 100), 4) + r.randi_range(0, 1))
	t.paint(-3, -1, 10, 1, "path")
	t.paint(12, -1, 15, 1, "path")
	t.paint(17, -1, 33, 1, "path")
	t.paint(29, 1, 32, 4, "path")
	t.paint(39, -1, 61, 1, "path")
	t.paint(40, -4, 43, 5, "path")
	t.paint(46, -4, 52, -1, "path")
	t.paint(57, -4, 60, -1, "path")
	t.paint(67, -1, 74, 1, "path")
	t.paint(68, -4, 71, 5, "path")
	t.paint(82, -1, 97, 1, "path")
	t.paint(84, -4, 87, 5, "path")
	way(12, -7, 15, 6) # the bank between the two brooks


func _dress() -> void:
	for b: Array in BROOKS:
		var wide: float = b[1] - b[0]
		var mid: float = (b[0] + b[1]) * 0.5
		var w := Props.waterfall(wide - 0.2, 5.4)
		w.position = Vector3(mid, 2.35, -8.9)
		add_child(w)
		var top := Props.waterfall(wide - 0.2, 9.0)
		top.rotation.x = -PI / 2
		top.position = Vector3(mid, 5.06, -13.4)
		add_child(top)
		var m := Fx.mist(wide)
		m.position = Vector3(mid, -0.2, -8.3)
		add_child(m)
	# the camp in which it begins
	var tent := Props.tent()
	tent.position = Vector3(-4.4, 1, -4.2)
	tent.rotation.y = 0.5
	add_child(tent)
	var fire := Props.campfire()
	fire.position = Vector3(-1.0, 1, -4.4)
	fire.scale = Vector3.ONE * 0.8
	add_child(fire)
	var bench := Props.bench()
	bench.position = Vector3(1.0, 1, -4.9)
	bench.rotation.y = -0.3
	add_child(bench)
	for c: Array in [[Vector3(-6.4, 1, 1.6), 1.0, 0.3], [Vector3(-6.3, 2, 1.7), 0.6, 0.8], [Vector3(-6.6, 1, 3.2), 0.8, -0.2]]:
		var cr := Props.crate(c[1])
		cr.position = c[0]
		cr.rotation.y = c[2]
		add_child(cr)
	lanterns([Vector3(9.2, 1, -3.6), Vector3(17.9, 1, 3.6), Vector3(24.4, 1, 4.6), Vector3(32.2, 1, -3.4), Vector3(40.5, 1, 5.5), Vector3(51.8, 1, 4.6), Vector3(55.4, 1, 4.6), Vector3(60.2, 1, 3.4), Vector3(67.8, 1, -5.2), Vector3(86.8, 1, -5.4), Vector3(86.8, 1, 5.6)])
	_shut_behind(9.1, -3.9, 1.9) # narrow corners between a lantern and the water, and behind the bench and the fire
	_shut_behind(67.8, -4.9, 1.8)
	_shut_behind(-0.1, -4.6, 7.1)
	var rails := []
	for x: float in [2.6, 4.8, 7.0, 19.4, 26.0, 46.0, 48.2, 72.0, 74.2, 76.4, 78.6, 80.8, 91.0, 93.2]:
		rails.append(Transform3D(Basis(), Vector3(x, 1, 5.86))) # at the very edge: whoever jumps over it lands in the water and comes back
	Props.scatter(self, Props.fence_mesh(), rails)
	trees([[-6.6, -2.0, 0.9], [6.6, -6.0], [19.6, -5.4, 0.85], [25.2, -5.2], [58.2, -6.0], [91.6, -5.4], [95.4, -4.6, 0.85], [97.2, 3.6]])
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var near := [[], [], []]
	var far := [[], [], []]
	for x in range(-16, 109, 3):
		if range(x - 1, x + 2).any(_wet):
			continue
		for row in 2:
			var px := x + r.randf_range(-0.8, 0.8)
			var pz := -10.6 - row * 3.6 + r.randf_range(-0.9, 0.9)
			(near if row == 0 else far)[r.randi() % 3].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.35)), Vector3(px, terrain.height(px, pz), pz)))
	for i in 3:
		Props.scatter(self, Props.tree_mesh(i), near[i])
		Props.scatter(self, Props.tree_mesh(i, true), far[i], false)
	_apple_tree()
	_shut_behind(78.4, -4.3, 6.6)
	for q: Array in [[0, 2.6], [1, 7.4], [2, 13.5], [3, 27.6], [5, 55.8], [6, 71.2], [7, 74.4], [9, 84.6]]:
		_picture_sign(q[0], Vector3(q[1], 1, -5.0 if q[0] != 2 else -4.4))
	Camp.decorate(self, terrain, Rect2(-19, -18, 130, 25), 0.30, 23, _busy)
	for x: float in [4.0, 28.0, 48.0, 72.0, 90.0]:
		var m := Fx.motes(Vector3(12, 2.5, 6), 26)
		m.position = Vector3(x, 3.5, 0)
		add_child(m)
		var lv := Fx.leaves(Vector3(11, 1, 5))
		lv.position = Vector3(x, 7.0, -4)
		add_child(lv)


## No bushes and flowers on the way, before a sign and where the apples fall.
func _busy(x: float, z: float) -> bool:
	return absf(z) < 1.6 or busy(x, z) or z < -3.0 and z > -7.0 and _lamps.any(func(l): return absf(l.get_parent().position.x - x) < 1.4) or MEADOW.grow(0.4).has_point(Vector2(x, z)) or Vector2(x - TREE.x, z - TREE.z).length() < 2.0 or z > -7.0 and x < 2.4 and z < -2.2


func plant_fits(_x: float, z: float) -> bool: return absf(z) > 2.4


## A wooden sign beside the way with the picture of a lesson, and a lamp that turns green when you can do it.
func _picture_sign(n: int, at: Vector3) -> void:
	var s := Vox.node([
		[Vector3(-0.62, 0.62, 0), Vector3(0.16, 1.24, 0.16), Props.WOOD_D], [Vector3(0.62, 0.62, 0), Vector3(0.16, 1.24, 0.16), Props.WOOD_D],
		[Vector3(0, 1.52, 0), Vector3(1.62, 1.50, 0.16), Props.WOOD], [Vector3(0, 1.52, 0.07), Vector3(1.36, 1.24, 0.08), Color(1.0, 0.93, 0.78), false, "plain"],
		[Vector3(0, 2.32, 0), Vector3(1.80, 0.16, 0.28), Props.WOOD_D], [Vector3(0, 2.44, 0), Vector3(0.36, 0.10, 0.24), Props.GREY_D]], 0.03)
	s.position = at
	add_child(s)
	_shut_behind(at.x, at.z, 1.7)
	var p := Sprite3D.new()
	p.texture = Icons.tex({"hold": "hold", "help": "bulb", "carry": "carry", "red": "warning", "gate": "together"}.get(LESSONS[n][0], LESSONS[n][2]))
	if p.texture:
		p.pixel_size = 1.02 / maxf(p.texture.get_width(), p.texture.get_height())
	p.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.position = Vector3(0, 1.52, 0.125)
	s.add_child(p)
	var lamp := Vox.node([[Vector3.ZERO, Vector3(0.24, 0.24, 0.24), Color.WHITE]], 0.03)
	lamp.position = Vector3(0, 2.58, 0)
	lamp.material_override = Vox.glow(Color(0.30, 0.28, 0.34), 0.3)
	lamp.set_meta("lesson", n)
	s.add_child(lamp)
	_lamps.append(lamp)


## Behind a sign there is nothing to do, and from the front nobody sees you there: no way in.
func _shut_behind(x: float, z: float, wide: float) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = UNSEEN
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(wide, 5.0, z + 7.0)
	c.shape = box
	b.add_child(c)
	b.position = Vector3(x, 3.5, (z - 7.0) * 0.5)
	add_child(b)


## The big tree over the meadow, full of apples.
func _apple_tree() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var bark := Props.TRUNK
	var b := [
		[Vector3(0, 1.5, 0), Vector3(1.15, 3.0, 1.10), bark, false, "bark", 0.62, Vox.BELOW], [Vector3(0.06, 3.9, 0), Vector3(0.94, 2.2, 0.92), bark.darkened(0.08), false, "bark", 1.0, Vox.BELOW],
		[Vector3(0.78, 0.22, 0.1), Vector3(0.62, 0.44, 0.60), bark.darkened(0.12), false, "bark", 0.6, Vox.BELOW], [Vector3(-0.76, 0.18, 0.2), Vector3(0.60, 0.36, 0.66), bark.darkened(0.12), false, "bark", 0.6, Vox.BELOW], [Vector3(0.1, 0.20, 0.76), Vector3(0.64, 0.40, 0.56), bark.darkened(0.14), false, "bark", 0.6, Vox.BELOW],
		[Vector3(1.3, 3.9, 0.1), Vector3(1.9, 0.44, 0.46), bark.darkened(0.14), false, "wood"], [Vector3(-1.3, 3.6, 0.1), Vector3(1.9, 0.44, 0.46), bark.darkened(0.14), false, "wood"]]
	b.append_array([[Vector3(-0.9, 2.7, 0.7), Vector3(1.3, 0.30, 0.32), bark.darkened(0.14), false, "wood"], [Vector3(1.0, 2.9, 0.6), Vector3(1.4, 0.30, 0.32), bark.darkened(0.14), false, "wood"]])
	for q: Array in [[Vector3(0, 6.2, -0.2), Vector3(5.8, 3.0, 4.8)], [Vector3(-2.7, 5.1, 0.4), Vector3(3.6, 2.1, 3.4)], [Vector3(2.8, 5.3, 0.3), Vector3(3.6, 2.1, 3.4)], [Vector3(-1.9, 3.1, 0.8), Vector3(1.7, 0.95, 1.4)], [Vector3(2.0, 3.35, 0.7), Vector3(1.7, 0.95, 1.4)]]:
		b.append_array(Props.heap(r, q[0], q[1], 9, 24 if q[1].x > 2.0 else 12))
	var tree := MeshInstance3D.new()
	tree.mesh = Vox.mesh(b, 0.04, Props.foliage(0.012, 1.8))
	tree.position = TREE
	add_child(tree)
	var red := []
	for q: Vector3 in [Vector3(-3.4, 4.5, 2.0), Vector3(-2.2, 4.1, 2.0), Vector3(-1.0, 4.9, 2.2), Vector3(0.3, 4.5, 2.3), Vector3(1.6, 4.4, 2.1), Vector3(2.8, 4.7, 2.0), Vector3(3.9, 4.9, 1.7), Vector3(-1.9, 6.0, 2.1), Vector3(0.0, 6.3, 2.5), Vector3(1.9, 6.2, 2.1), Vector3(-0.8, 7.4, 1.8), Vector3(1.0, 7.5, 1.7), Vector3(-4.3, 5.3, 1.2),
			Vector3(-2.4, 2.55, 1.35), Vector3(-1.5, 2.60, 1.45), Vector3(1.6, 2.80, 1.3), Vector3(2.5, 2.85, 1.25)]: # the last ones hang low, where one sees them
		red.append_array(Apples.boxes(q, 0.62))
	for q: Array in [[-1.9, 1.1, 0.52], [-1.2, 1.5, 0.46], [1.3, 1.2, 0.52], [2.1, 0.7, 0.46], [2.9, 1.3, 0.50], [-3.1, 0.8, 0.48]]: # and some lie in the grass: those are solid
		var one := Vox.node(Apples.boxes(Vector3(0, q[2] * 0.42, 0), q[2]), 0.03)
		one.position = TREE + Vector3(q[0], 0, q[1])
		add_child(one)
	var fruit := Vox.node(red, 0.03)
	fruit.position = TREE
	fruit.set_meta("optional", true)
	add_child(fruit)


# --- Lessons ---------------------------------------------------------------------------------------

func _rules(delta: float) -> void:
	_bridge("bridge_a", "lever_a", "latch")
	_bridge("bridge_b", "lever_b", "plate")
	since += delta
	_wrong_for = _wrong_for + delta if players.orange.carrying in ["w_cross", "w_tower"] else 0.0
	if not here(): # the time begins when you are in the room
		since = 0.0
	elif _over(delta):
		lesson += 1
		since = 0.0
		_wait = 0.0
		for l: MeshInstance3D in _lamps:
			if l.get_meta("lesson") < lesson:
				l.material_override = Vox.glow(Color(0.35, 1.0, 0.55), 2.0)
		if now() == "red": # nobody needs the weights any more, and with full hands one can't help anybody up
			for id: String in ["w_cube", "w_cross", "w_tower"]:
				parts[id].set_meta("gone", true)
		asked = false # whoever has pressed it before does it once more in its own lesson
		learned.emit(lesson - 1)
		objective_changed.emit()
	super(delta)


## Down as long as its lever is held, and for good when the right weight lies on its plate.
func _bridge(b: String, by: String, plate: String) -> void:
	var on: Dictionary = parts[b].state
	if parts[plate].state.filled != "":
		if not on.latched:
			set_state(b, {"latched": true, "down": true})
	elif on.down != parts[by].held():
		set_state(b, {"down": parts[by].held()})


## Is this lesson done? The red rings are dealt out here, too.
func _over(delta: float) -> bool:
	var p: Player = players.orange
	var x := p.global_position.x
	match now():
		"walk":
			return Vector2(x - GOAL.x, p.global_position.z - GOAL.z).length() < 1.3 or x > GOAL.x + 1.0
		"look":
			return _turned > 0.7
		"jump":
			return x > BROOKS[1][1] - EDGE and p.is_on_floor()
		"hold":
			return x > BROOKS[2][1] + 0.6 and p.is_on_floor()
		"sign":
			var b := board_near()
			if b and b.id == "clue":
				_read += delta
			return parts.lock.solved()
		"help":
			return asked
		"carry":
			return parts.bridge_b.state.latched
		"red":
			_drop(delta)
			return dodged >= SLOW.size()
		"rescue":
			return _ouch(delta)
		"gate":
			return parts.gate_2.state.open
	return false


func on_meadow() -> bool: return MEADOW.has_point(Vector2(players.orange.global_position.x, players.orange.global_position.z))


## Before one of the two brooks the way on is a jump, also for somebody who has jumped back later.
func at_the_brooks() -> bool: return lesson >= 2 and players.orange.global_position.x < BROOKS[1][1] - EDGE


## How far you are from the next water you have to jump over.
func to_the_water() -> float:
	var x: float = players.orange.global_position.x
	return maxf((BROOKS[0][0] if x < BROOKS[0][1] - EDGE else BROOKS[1][0]) - x, 0.0)


## When the right weight is in reach, too, the hand takes that one and not a wrong one you have just put down before it.
func usable(who: String) -> Part:
	var got := super(who)
	var right: Part = parts.w_cube
	var d: Vector3 = right.global_position - players[who].global_position
	if got and got.id in ["w_cross", "w_tower"] and players[who].carrying == "" and right.prompt(who) != "" and absf(d.y) < 1.1 and Vector2(d.x, d.z).length() < right.reach:
		return right
	return got


## An apple for whoever stands on the meadow, always right over their head.
func _drop(delta: float) -> void:
	var p: Player = players.orange
	var at := p.global_position
	var a: Apples = parts.apples
	if a.busy() or p.down or p.hurt_left > 0.4 or not MEADOW.has_point(Vector2(at.x, at.z)):
		return
	_wait += delta
	if _wait > 0.9:
		_wait = 0.0
		_rained = true
		a.drop(Vector3(at.x, 1, at.z), SLOW[dodged], false)


## The big one hits Coral, who has not seen it. It is over when you have helped her up.
func _ouch(delta: float) -> bool:
	var c: Player = players.coral
	if c.down:
		_struck = true
		_helped = false
		return false
	if _helped:
		return true
	_struck = false # she is up again by herself, because both of you were down: once more
	_wait += delta
	if _wait > 0.7 and not (parts.apples as Apples).busy() and MEADOW.has_point(Vector2(c.global_position.x, c.global_position.z)):
		(parts.apples as Apples).drop(Vector3(c.global_position.x, 1, c.global_position.z), 1.9, true)
	return false


func help_up(who: String) -> void:
	_helped = who == "coral"
	super(who)


## An apple has come down.
func landed(ring: Warn, big: bool) -> void:
	var at := ring.position
	for who: String in players:
		var p: Player = players[who]
		if not ring.has(p.global_position, 0.1) or p.down:
			continue
		if big and who == "coral": # all her hearts at once
			_hurt.rpc(who, 0, at + Vector3(0.3, 0, -0.3), true)
		else:
			hurt(who, at)
	if not big and not ring.has(players.orange.global_position, 0.1):
		dodged += 1
		if dodged >= SLOW.size():
			heal_all()


## The camera is being turned: that is what the second lesson waits for.
func turn_camera(by: Vector2) -> void:
	var was := Vector2(cam_yaw, cam_tilt)
	super(by)
	if now() == "look" and here():
		_turned += maxf((Vector2(cam_yaw, cam_tilt) - was).length(), by.length() * 0.0025) # also when it can't turn any farther that way


## The big signs over the three buttons can be tapped as well, not only the buttons.
func ping_at(screen: Vector2) -> void:
	var best := ""
	var near := 92.0
	for i in 3 if stage == 1 and not parts.lock.solved() else 0:
		var k: Part = parts["k%d" % i]
		for y: float in [0.5, 1.2, 2.0]:
			var at := k.global_position + Vector3(0, y, 0)
			var d := cam.unproject_position(at).distance_to(screen)
			if d < near and not cam.is_position_behind(at):
				near = d
				best = k.id
	if best == "":
		super(screen)
	else:
		_ping.rpc(active, parts[best].global_position, best)


## You have pointed at something, or at the ground before it. Coral only minds it when she has asked.
func point_at(id: String, at: Vector3) -> void:
	for i in 3 if id == "" else 0:
		var d: Vector3 = parts["k%d" % i].global_position - at
		if Vector2(d.x, d.z).length() < 1.2 and (id == "" or d.length() < parts[id].global_position.distance_to(at)):
			id = "k%d" % i
	if now() == "sign" and here() and id in ["k0", "k1", "k2"] and not parts.lock.logic().won(parts.lock.state.s):
		pointed = id # always the newest one
		objective_changed.emit()


# --- What is said -----------------------------------------------------------------------------------

func task(_s: int, _who: String) -> String:
	var p: Player = players.orange
	if p.down:
		return "Your friend has to help you up"
	match now():
		"walk":
			return "Walk to Coral"
		"look":
			return "Look around"
		"jump":
			return "Jump over the water"
		"hold":
			if parts.bridge_a.state.latched:
				return "It stays down. Let go!" if p.holding != "" else "Now you cross the bridge"
			return "Keep holding for Coral" if p.holding != "" else "Hold the lever for Coral"
		"sign":
			if pointed != "" or parts.lock.state.s[0] >= 0:
				return "Coral presses it for you"
			return "Tap the button with that sign" if has_read() else "Only you can read this sign"
		"help":
			return "Stuck? Tap the compass"
		"carry":
			if p.global_position.x < BROOKS[3][1]:
				return "Coral holds the bridge. Cross it!"
			return "Put it on the plate" if p.carrying == "w_cube" or parts.plate.state.filled != "" else "Grab the weight with this sign"
		"red":
			return "Get out of the red ring!" if _rained and (parts.apples.busy() or on_meadow()) else "Follow Coral"
		"rescue":
			return "Help Coral up!" if players.coral.down or _struck else "Look out, Coral!"
	return "Hold both gate handles at once"


func hint(who: String) -> String:
	match now():
		"sign":
			return "Your friend can't read your sign. Tap the button that has the same sign, then Coral presses it."
		"help", "carry":
			return "Coral holds the bridge for you. Fetch the weight that has the same sign as the plate."
	return objective(who)


## Where you have to go now. The light of the task is there when it names no other place, and the hand leads there.
## Vector3.INF: nowhere.
func goal() -> Vector3:
	var x := me().global_position.x
	if at_the_brooks():
		return Vector3(BROOKS[0][1] + 1.4, 1, 0) if x < BROOKS[0][1] - EDGE else Vector3(BROOKS[1][1] + 1.6, 1, 0)
	if not here(): # first right through the gate
		var g: Part = parts["gate_%d" % stage]
		return Vector3(g.global_position.x + 3.0, 1, 0) if g.state.open else Vector3.INF
	match now():
		"walk":
			return GOAL
		"hold":
			return Vector3(BROOKS[2][1] + 2.4, 1, 0) if parts.bridge_a.state.latched else parts.lever_a.global_position # so far that the lesson is over before one is there
		"sign":
			if not has_read():
				return parts.clue.global_position + Vector3(0, 0, 0.9)
			return Vector3(47.4, 1, -0.4) if parts.lock.state.s[0] < 0 and pointed == "" else Vector3.INF # there one sees all three
		"carry":
			if x < BROOKS[3][1]:
				return Vector3(BROOKS[3][1] + 2.4, 1, 0)
			if parts.plate.state.filled != "" or me().carrying in ["w_cross", "w_tower"]:
				return Vector3.INF
			return parts.plate.global_position if me().carrying == "w_cube" else parts.w_cube.global_position
		"red":
			return players.coral.global_position if not on_meadow() else Vector3.INF
		"rescue":
			return players.coral.global_position if players.coral.down else Vector3.INF
		"gate": # the handle that Coral leaves for you: she takes the one that is farther from you
			var near := me().global_position.distance_to(parts.h1.global_position) < me().global_position.distance_to(parts.h2.global_position)
			return parts.h1.global_position if parts.h2.state.by == "coral" or parts.h1.state.by != "coral" and near else parts.h2.global_position
	return Vector3.INF


## What the hand on the screen shows now, see Coach. "" as long as there is nothing to do with a finger.
func gesture() -> String:
	if done or not started or me().down:
		return ""
	var p := me()
	var x := p.global_position.x
	if at_the_brooks():
		return "jump" if x > BROOKS[0][0] - 4.5 and x < BROOKS[0][0] + 0.4 or x > BROOKS[0][1] - EDGE and x < BROOKS[1][0] + 0.4 else ""
	if not here():
		return ""
	var word := use_label(active)
	match now():
		"walk", "look":
			return now()
		"hold", "gate":
			return "hold" if word == "HOLD" and p.holding == "" and not parts.bridge_a.state.latched or now() == "gate" and word == "HOLD" and p.holding == "" else ""
		"sign":
			return "tap" if has_read() and pointed == "" and parts.lock.state.s[0] < 0 else ""
		"help":
			return "compass"
		"carry":
			var u := usable(active)
			if p.carrying in ["w_cross", "w_tower"]: # not this one: it has to go before you can take the right one
				return "use" if _wrong_for > 1.6 else ""
			return "use" if word == "GRAB" and u.id == "w_cube" or word == "PLACE" and p.carrying == "w_cube" else ""
		"rescue":
			return "use" if word == "HELP UP" else ""
		"red":
			var a: Apples = parts.apples
			return "walk" if a.busy() and a.ring.has(p.global_position) else ""
	return ""


# --- Parts that only the tutorial has ---------------------------------------------------------------

## Three buttons, one of them is right. Only Orange's sign says which one, and only Coral can press them.
class Pick extends Logic:
	func start() -> Array: return [-1]
	func moves() -> int: return 3
	func step(s: Array, m: int) -> Array: return [m] if s[0] < 0 else []
	func won(s: Array) -> bool: return s[0] == cfg.answer
	func who(_m: int) -> String: return "coral"


## The big signs over these buttons. A wrong one turns red for a moment, then Coral can try again.
class SignLock extends Machine:
	const APART := 1.75
	const RED := Color(1.0, 0.26, 0.20)
	const GREEN := Color(0.35, 1.0, 0.55)
	var signs := []
	var _bars: Array = []
	var _red := 0.0

	func _ready() -> void:
		for i in 3:
			var n := Vox.node([
				[Vector3(-0.60, 0.85, -0.42), Vector3(0.16, 1.7, 0.16), Props.WOOD_D], [Vector3(0.60, 0.85, -0.42), Vector3(0.16, 1.7, 0.16), Props.WOOD_D],
				[Vector3(0, 2.02, -0.42), Vector3(1.56, 1.40, 0.18), Props.WOOD], [Vector3(0, 2.02, -0.34), Vector3(1.28, 1.12, 0.10), Color(0.13, 0.19, 0.27), false, "plain"]], 0.03)
			n.position.x = (i - 1) * APART
			add_child(n)
			var g := Glyphs.node(signs[i], 0.86, 0.08)
			g.position = Vector3(0, 2.02, -0.24)
			n.add_child(g)
			var bar := Vox.node([[Vector3.ZERO, Vector3(1.60, 0.14, 0.26), Color.WHITE]], 0.03)
			bar.position = Vector3(0, 2.80, -0.42)
			n.add_child(bar)
			_bars.append(bar)
		_paint()

	func host_tick(delta: float) -> void:
		super(delta)
		_red = _red + delta if state.s[0] >= 0 and not logic().won(state.s) else 0.0
		if _red > 1.7:
			_red = 0.0
			level.set_state(id, {"s": logic().start()})

	func _show(old: Array, _instant: bool) -> void:
		_paint()
		if state.s[0] >= 0 and old != state.s and not logic().won(state.s):
			var at := to_global(Vector3((state.s[0] - 1) * APART, 1.6, 0))
			Sfx.play("wrong", 1.0, 0.0, at)
			Fx.sparkle(level, at, RED, 20)
			level.shake(0.1)

	func _paint() -> void:
		for i in _bars.size():
			var on: bool = state.s[0] == i
			_bars[i].material_override = Vox.glow(Props.CORAL if not on else (GREEN if logic().won(state.s) else RED), 0.7 if not on else 2.4)


## Apples that fall from the tree. First a red ring says where: so does all danger in this game.
class Apples extends Part:
	const FALL := 0.95 ## seconds an apple is in the air
	var ring := Warn.ring(1.5)
	var _apple: Node3D
	var _t := -1.0 ## seconds since the ring is there, below 0 nothing falls
	var _need := 3.0
	var _big := false

	func _ready() -> void:
		level.add_child(ring)
		_apple = Node3D.new()
		_apple.add_child(Vox.node(boxes(Vector3.ZERO, 0.95), 0.05))
		_apple.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_apple.visible = false
		add_child(_apple)

	static func boxes(at: Vector3, s: float) -> Array:
		var red := Color(0.90, 0.16, 0.12)
		return [[at, Vector3(1.0, 0.72, 0.72) * s, red, false, "plain"], [at, Vector3(0.72, 0.72, 1.0) * s, red.darkened(0.05), false, "plain"], [at, Vector3(0.78, 0.92, 0.78) * s, red.lightened(0.05), false, "plain"],
			[at + Vector3(0.02, 0.58, 0) * s, Vector3(0.14, 0.34, 0.14) * s, Props.WOOD_D, false, "wood"], [at + Vector3(0.24, 0.62, 0.04) * s, Vector3(0.36, 0.10, 0.22) * s, Props.LEAF, false, "plain"], [at + Vector3(-0.26, 0.22, 0.51) * s, Vector3(0.16, 0.20, 0.03) * s, Color(1.0, 0.75, 0.68), false, "plain"]]

	func busy() -> bool: return _t >= 0.0

	func drop(at: Vector3, seconds: float, big: bool) -> void:
		_t = 0.0
		_need = seconds
		_big = big
		ring.put(at)
		ring.fill(0.0)
		_apple.scale = Vector3.ONE * (1.7 if big else 1.0)
		Sfx.play("cloth", 0.7, 2.0, at + Vector3(0, 4.0, 0)) # it rustles up there

	func _physics_process(delta: float) -> void:
		if _t < 0.0:
			return
		var was := _t
		_t += delta
		if _big: # it goes along with Coral, whoever pushes her: this one always hits
			var c: Vector3 = level.players.coral.global_position
			ring.put(Vector3(c.x, 1, c.z))
		ring.fill(minf(_t / _need, 1.0))
		var k := (_t - _need + FALL) / FALL
		_apple.visible = k > 0.0
		_apple.global_position = ring.position + Vector3(0, lerpf(8.0, 0.4 * _apple.scale.y, pow(maxf(k, 0.0), 1.5)), 0)
		_apple.rotation = Vector3(0.5, _t * 5.0, 0.3)
		if k > 0.0 and was <= _need - FALL:
			Sfx.play("whoosh", 1.25, -4.0, ring.position)
		if _t < _need:
			return
		_t = -1.0
		_apple.visible = false
		var at := ring.position + Vector3(0, 0.35, 0)
		Sfx.play("bonk", 0.85 if _big else 1.05, 2.0, at)
		Sfx.play("ink_splat", 1.35, -5.0, at)
		Fx.burst(level, at, {"size": 0.24, "amount": 46 if _big else 28, "life": 0.9, "speed": 7.0, "spread": 70.0, "gravity": -15.0, "colors": [Color(0.90, 0.16, 0.12), Color(1.0, 0.93, 0.74), Color(0.96, 0.36, 0.24)]})
		Fx.dust(level, ring.position, 14)
		level.shake(0.22 if _big else 0.12)
		(level as Tutorial).landed(ring, _big)
		ring.fill(-1.0)

	func apply(_old: Dictionary, _instant: bool) -> void: # it is not a thing of the puzzle, only what falls
		if ring:
			ring.fill(-1.0)
			_t = -1.0
