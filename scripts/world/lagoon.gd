class_name Lagoon
extends Team
## Lily Lagoon, the second challenge for four. Here everybody sits down. Easy: across a pond on the back of a giant frog, which
## each of them can steer in one way only. Medium: a leaf on a ball that has to be level. Hard: the frog again, with logs that its
## tongue pulls closer, and a pike that swims one cell with every move.

const WATER := 0.5

var _fan: FrogRig ## the frog celebrates with them at the end
var _fan_t := 0.0


func title() -> String: return "Lily Lagoon"


func seed_of(kind: String) -> int:
	var b: Array = LagoonLogic.SEEDS[kind]
	return b[rng.randi_range(0, b.size() - 1)]


func _build() -> void:
	rooms = [[0, 30, 0], [31, 60, 0], [61, 91, 0]]
	wall_kind = "stone"
	end_yaw = -0.12
	terrain.water_y = WATER
	Atmosphere.add(self, Vector3(-38, -46, 0))
	Atmosphere.clouds(self, Vector3(45, 7, 0))
	for k in 3:
		floor_room(k, -8, 8, "grass")
		close_room(k, -8, 8)
	_water(7, 23)
	_water(68, 84)
	for x in range(39, 52): # a round basin for the leaf
		for z in range(-8, 8):
			if Vector2(x + 0.5 - 45.5, z + 0.5).length() < LeafFloor.WIDE + 0.55:
				terrain.clear(x, z, x + 1, z + 1)
				if Vector2(x + 0.5 - 45.5, z + 0.5).length() > LeafFloor.WIDE - 0.9:
					barrier(x, z, x + 1, z + 1, 0.0)
	_building = 0
	_pond("frog", 15.0, [LagoonLogic.Frog.sized(6, 4, 9, 1, 1).make(seed_of("frog1")), LagoonLogic.Frog.sized(6, 5, 10, 2, 2).make(seed_of("frog2"))], 0)
	add_board("b0", Vector3(3.4, 1, -5.4), "The giant frog", "", [["All four sit on the frog. Catch every firefly, then onto the flower."], ["Orange hops one ahead, Coral leaps two ahead,"], ["Cobalt turns right, and Violet shoots the tongue."], ["It lands only on lily pads."]])
	_building = 1
	var f := LeafFloor.new()
	f.begin([LagoonLogic.Leaf.shaped("line", 1, 3).make(seed_of("leaf1")), LagoonLogic.Leaf.shaped("cross", 2, 2).make(seed_of("leaf2")), LagoonLogic.Leaf.shaped("ring", 3, 2).make(seed_of("leaf3"))])
	f.view_area = rect(1)
	f.view_at = Vector3(45.5, 1, -0.3)
	f.view_scale = 1.5
	f.view_pull = 0.80
	add_part(f, "leaf", Vector3(45.5, 0, 0))
	for i in 12:
		var s := Stool.new()
		s.machine = f
		s.slot = i
		f.stools.append(s)
		add_part(s, "leaf_%d" % i, Vector3(45.5, -60, 0))
	add_board("b1", Vector3(34.2, 1, -5.4), "The wobbling leaf", "", [["All four sit on the leaf, and it has to be level."], ["Violet weighs 1, Coral 2, Orange 3, Cobalt 4."], ["The further out, the more it counts."], ["The stick leads to the next cushion, jump gets you off."]])
	_building = 2
	_pond("pike", 76.0, [LagoonLogic.Frog.sized(6, 5, 7, 2, 1, 1).make(seed_of("frog3")), LagoonLogic.Frog.sized(6, 5, 9, 2, 2, 0, true).make(seed_of("frog4")), LagoonLogic.Frog.sized(6, 5, 7, 1, 1, 1, true).make(seed_of("frog5"))], 2)
	add_board("b2", Vector3(64.4, 1, -5.4), "Logs and a pike", "", [["The tongue also pulls a log closer. The frog can land on it."], ["The pike swims one step after every move."], ["The red ring shows where it comes up next."], ["Never be there, or the frog leaps back to the start!"]])
	_land()


## A pond from wall to wall. Only the frog gets anybody across.
func _water(x0: int, x1: int) -> void:
	terrain.clear(x0, -8, x1, 8)
	barrier(x0, -9, x0 + 0.3, 9, 0.0)
	barrier(x1 - 0.3, -9, x1, 9, 0.0)


func _pond(id: String, x: float, rounds: Array, k: int) -> void:
	var m := FrogPond.new()
	m.begin(rounds)
	m.view_area = rect(k)
	m.view_at = Vector3(x + 0.8, 1, 2.0) # high enough on the screen, so that no thumb lies on it
	m.view_scale = 1.90
	m.view_pull = 0.94
	add_part(m, id, Vector3(x, 0, 0))
	for i in 4:
		var s := Saddle.new()
		s.machine = m
		s.index = i
		s.only = crew()[i]
		m.saddles.append(s)
		add_part(s, "%s_%d" % [id, i], Vector3(x - 9.6, 1, [-1.0, 1.0, -2.9, 2.9][i]), {"by": ""})
		_whose(s, crew()[i], 0.75)


func puzzle_done(s: int) -> bool: return parts[["frog", "leaf", "pike"][s]].solved()


func task(s: int, who: String) -> String:
	if s == 1:
		return "All four on the leaf, and make it level"
	var m: FrogPond = parts["frog" if s == 0 else "pike"]
	if not m.aboard():
		return "Get on the frog" if not players[who].seated() else "Wait until all four sit on the frog"
	return "Catch the fireflies, then onto the flower"


func hint(_who: String) -> String: return ["Look which way the frog has to face to catch a firefly, and where it can land after that.", "Far out a light one is as strong as a heavy one close to the middle.", "Turning takes a move as well: with that you can let the pike swim by."][mini(stage, 2)]


## The frog comes hopping after them.
func finish_look() -> void:
	if _fan:
		return
	_fan = FrogRig.new()
	add_child(_fan)
	_fan.place(Vector3(92.0, 1, -6.0), 0.9, "sit")


func _process(delta: float) -> void:
	super(delta)
	if _fan == null:
		return
	_fan_t += delta
	var mid: Vector3 = players.values().reduce(func(sum, p): return sum + p.global_position, Vector3.ZERO) / 4.0
	var side := Vector3(sin(end_yaw), 0, cos(end_yaw)) # toward the camera
	var goal := Vector3(mid.x, 1, mid.z) - side * 3.1
	var k := clampf(_fan_t / 1.8, 0.0, 1.0)
	var hop := fmod(_fan_t, 0.6) / 0.6
	if hop < delta / 0.6:
		_fan.thump(0.6)
		Sfx.play("frog_croak" if _fan_t > 2.0 and randf() < 0.4 else "frog_hup", randf_range(0.9, 1.1), -3.0, _fan.global_position)
	var at := Vector3(goal.x + 1.0, 1, goal.z - 7.0).lerp(goal, k)
	_fan.step(delta, at + Vector3(0, sin(hop * PI) * (0.9 if k < 1.0 else 0.55), 0), end_yaw + (0.0 if k < 1.0 else 0.22 * sin(_fan_t * 2.4)), "up" if hop < 0.5 and k < 1.0 else "sit", 2.0)


func _land() -> void:
	var t := terrain
	finish_ground(-8, 8, "grass")
	var r := RandomNumberGenerator.new()
	r.seed = 733
	for x in range(-8, 103):
		for z in range(-15, -8):
			t.put(x, z, 2 + int((-8 - z) * 0.7) + r.randi_range(0, 1) + (1 if (x / 6) % 3 == 0 else 0), "moss" if (x / 5 + z) % 3 == 0 else "grass")
	for x in range(-8, 0):
		for z in range(-8, 8):
			t.put(x, z, 1 if x >= -2 else 3 + mini(-3 - x, 3) + r.randi_range(0, 1), "grass")
	for x in range(-2, 92):
		t.put(x, 8, 2, "stone")
	barrier(-3, 7.95, 103, 8.2)
	t.build()
	t.add_water(Rect2(-40, -30, 195, 70), Vector3(0.12, 0, 0.06))
	lanterns([Vector3(1.4, 1, -6.6), Vector3(5.6, 1, 6.6), Vector3(24.6, 1, 6.6), Vector3(28.6, 1, -6.6), Vector3(33.0, 1, 6.6), Vector3(57.4, 1, -6.6), Vector3(63.0, 1, 6.6), Vector3(66.6, 1, -6.8), Vector3(85.6, 1, 6.6)])
	trees([[4.0, -10.4, 1.1], [16.0, -10.2], [27.0, -10.4, 1.2], [38.0, -10.1], [53.0, -10.4, 1.15], [66.0, -10.3], [79.0, -10.2, 1.2], [89.0, -10.4]])
	var b := []
	for q: Array in [[25.4, -6.8, 2], [36.0, 6.4, 5], [55.4, 6.2, 8], [56.2, -4.6, 4], [86.4, -6.7, 9], [2.4, 6.4, 6]]: # reeds on the banks
		for box: Array in FrogPond.reed_boxes(q[2]):
			b.append([box[0] + Vector3(q[0], 1.05, q[1])] + box.slice(1))
	var reeds := Vox.node(b, 0.02)
	reeds.set_meta("optional", true)
	add_child(reeds)
	Camp.decorate(self, t, Rect2(0, -8, 102, 16), 0.30, 31, func(x: float, z: float): return absf(z) < 3.6 or busy(x, z) or absf(z) < 6.2 and (x > 30.0 and x < 60.0 or x < 6.9 or x > 61.0 and x < 67.9))
	var m := Fx.motes(Vector3(46, 2.4, 7), 110)
	m.position = Vector3(46, 2.6, 0)
	add_child(m)
