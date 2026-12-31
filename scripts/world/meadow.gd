class_name Meadow
extends Team
## Midnight Meadow, the third challenge for four, and the first at night: everybody carries a lantern. Easy: light every
## moonflower and wake no animal. Medium: the four shadows have to fill the towers on a cloth, and one can climb on somebody's
## shoulders. Hard: bridges of light that carry everybody but the one who makes them. When all four are through, the sun rises.

const WATER := 0.5
const DARK := [0.80, 0.92, 1.0] ## how dark it is in every stage
const FIRST := 66 ## where the water of the first bridges begins

var night: Dusk


func title() -> String: return "Midnight Meadow"


func seed_of(kind: String) -> int:
	var b: Array = MeadowLogic.SEEDS[kind]
	return b[rng.randi_range(0, b.size() - 1)]


func _build() -> void:
	rooms = [[0, 30, 0], [31, 61, 0], [62, 115, 0]]
	wall_kind = "stone"
	end_yaw = -0.12
	terrain.water_y = WATER
	leaves = [Color(0.12, 0.30, 0.24), Color(0.22, 0.46, 0.30), Color(0.44, 0.62, 0.36)]
	Atmosphere.add(self, Vector3(-40, -52, 0), "sunset")
	night = Dusk.new(self)
	night.quick = 0.25
	night.tint = Color(0.34, 0.48, 1.0)
	night.low = 0.34
	night.moon = 0.26
	add_child(night)
	for k in 3:
		floor_room(k, -8, 8, "grass")
		close_room(k, -8, 8)
	_building = 0
	var g := GardenField.new()
	g.begin([MeadowLogic.Garden.sized(6, 4, 4, 4, 3, 0, 8).make(seed_of("garden1")), MeadowLogic.Garden.sized(7, 4, 5, 5, 3, 1, 4).make(seed_of("garden2")), MeadowLogic.Garden.sized(7, 5, 6, 7, 4, 2, 2).make(seed_of("garden3"))])
	_view(g, 0, Vector3(15.5, 1, 0.2), 1.80, 0.86)
	add_part(g, "garden", Vector3(15.5, 1, 0))
	add_board("b0", Vector3(4.2, 1, -5.4), "The sleepy garden", "", [["Light every moonflower. Wake nobody who sleeps!"], ["Orange shines left and right, Coral ahead and back,"], ["Cobalt a short way to all sides, Violet all around her."], ["A bush stops the light. The big flower wants two lanterns."]])
	_building = 1
	var s := ShadowField.new()
	s.begin([MeadowLogic.Shadows.sized(4, 3, 3).make(seed_of("shadow1")), MeadowLogic.Shadows.sized(5, 3, 3, 1).make(seed_of("shadow2")), MeadowLogic.Shadows.sized(5, 3, 4, 2).make(seed_of("shadow3"))])
	_view(s, 1, Vector3(44.9, 3.5, -0.6), 1.98, 0.90) # left of it and above it there has to be room for the card with the task
	for who: String in ["orange", "coral", "cobalt"]: # nobody is lighter than Violet
		var b := Shoulders.new()
		b.machine = s
		b.carrier = who
		s.mounts[who] = b
	add_part(s, "shadows", Vector3(46.0, 1, 1.0))
	for who: String in s.mounts:
		add_part(s.mounts[who], "up_" + who, Vector3(46.0, 1, 1.0))
	add_board("b1", Vector3(35.0, 1, -5.6), "The shadow wall", "", [["Fill every tower with a shadow, exactly to its top."], ["Violet is 1 high, Coral 2, Orange 3, Cobalt 4."], ["Every row closer to the lamps makes a shadow 1 higher."], ["A lighter one can climb onto your shoulders: then both count."]])
	_building = 2
	var one := _beams("beam1", FIRST, MeadowLogic.Beams.sized(1, 2, 5).make(seed_of("beams1")))
	var two := _beams("beam2", FIRST + 13 + 6, MeadowLogic.Beams.sized(2, 2, 8).make(seed_of("beams2")))
	two.before = one
	two.set_meta("optional", true)
	add_board("b2", Vector3(63.8, 1, -5.8), "Bridges of light", "", [["A bridge shines while its colour stands at one end."], ["It carries everybody, but not its own colour."], ["So light the way for each other."], ["All four have to get across."]])
	_land()


func _view(m: Machine, k: int, at: Vector3, scale_: float, pull: float) -> void:
	m.view_area = rect(k)
	m.view_at = at
	m.view_scale = scale_
	m.view_pull = pull


## Water with its islands. Nobody gets in or over: every shore is closed.
func _beams(id: String, x: int, l: Logic) -> BeamField:
	var m := BeamField.new()
	m.begin([l])
	var wide := m.wide()
	terrain.clear(x, -8, x + wide, 8)
	barrier(x, -9, x + 0.3, 9, 0.0)
	barrier(x + wide - 0.3, -9, x + wide, 9, 0.0)
	for i in range(1, m.b().goal()):
		var c := m.middle(i) + Vector3(x, 0, 0)
		var r := BeamField.ISLE * 0.5
		terrain.fill(int(c.x - r), int(c.z - r), int(c.x + r), int(c.z + r), 1, "grass")
		for q: Array in [[-r - 0.3, -r - 0.3, r + 0.3, -r], [-r - 0.3, r, r + 0.3, r + 0.3], [-r - 0.3, -r, -r, r], [r, -r, r + 0.3, r]]:
			barrier(c.x + q[0], c.z + q[1], c.x + q[2], c.z + q[3], 0.0)
	m.view_area = Rect2(x - 5.0, -9, wide + 8.0, 18)
	m.view_at = Vector3(x + wide * 0.5, 1, 0.4)
	m.view_scale = 1.85 if wide < 16 else 2.25
	m.view_pull = 0.88
	return add_part(m, id, Vector3(x, 0, 0)) as BeamField


func puzzle_done(s: int) -> bool:
	return parts.garden.solved() if s == 0 else parts.shadows.solved() if s == 1 else parts.beam1.solved() and parts.beam2.solved()


func task(s: int, _who: String) -> String:
	return ["Light every moonflower, but wake nobody", "Fill the towers with your shadows", "Light the bridges for each other, and get all four across"][s]


func hint(_who: String) -> String: return ["Look at the animals first: where may you not stand?", "Start with the tower that only one of you can fill.", "Who goes ahead has to be able to light the way for the next one."][mini(stage, 2)]


## Among the islands nobody is put anywhere but where the rules see them.
func _put_back(who: String, at: Vector3) -> void:
	if stage == 2 and not puzzle_done(2):
		at = (parts.beam1 if not parts.beam1.solved() else parts.beam2).home(who)
	super(who, at)


func _ready() -> void:
	super()
	for p: Player in players.values():
		NightLamp.give(p)
	night.want = DARK[mini(stage, 2)]
	night.jump()


func _process(delta: float) -> void:
	super(delta)
	var c := get_viewport().get_camera_3d()
	if c:
		night.global_position = Vector3(c.global_position.x, -2.0, 4.0)
	if not done:
		night.want = DARK[mini(stage, 2)]


## The sun rises, and all moonflowers in the last meadow open.
func finish_look() -> void:
	night.quick = 0.34
	night.want = 0.0
	night.warm = 1.0
	Sfx.play("moon_rise", 1.2, -4.0)
	for i in _last.size():
		var f: Array = _last[i]
		var t := create_tween().set_parallel()
		t.tween_property(f[1], "scale", Vector3.ONE * 0.001, 0.3).set_delay(0.6 + i * 0.12)
		t.tween_property(f[2], "scale", Vector3.ONE, 0.6).set_delay(0.6 + i * 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


var _last: Array = [] ## the flowers behind the last gate


func _land() -> void:
	var t := terrain
	finish_ground(-8, 8, "grass")
	var r := RandomNumberGenerator.new()
	r.seed = 911
	for x in range(-8, 127):
		for z in range(-15, -8):
			t.put(x, z, 2 + int((-8 - z) * 0.7) + r.randi_range(0, 1) + (1 if (x / 6) % 3 == 0 else 0), "moss" if (x / 5 + z) % 3 == 0 else "grass")
	for x in range(-8, 0):
		for z in range(-8, 8):
			t.put(x, z, 1 if x >= -2 else 3 + mini(-3 - x, 3) + r.randi_range(0, 1), "grass")
	for x in range(-2, 116):
		t.put(x, 8, 2, "stone")
	barrier(-3, 7.95, 127, 8.2)
	t.build()
	night.water = [t.add_water(Rect2(-40, -30, 219, 70), Vector3(0.10, 0, 0.05)).material_override]
	lanterns([Vector3(1.4, 1, -6.6), Vector3(27.6, 1, 6.6), Vector3(33.0, 1, 6.6), Vector3(58.6, 1, -6.6), Vector3(63.6, 1, 6.6), Vector3(82.0, 1, -6.6), Vector3(113.4, 1, -6.8)])
	trees([[4.0, -10.4, 1.1], [16.0, -10.2], [27.0, -10.4, 1.2], [38.0, -10.1], [53.0, -10.4, 1.15], [66.0, -10.3], [79.0, -10.2, 1.2], [92.0, -10.4], [104.0, -10.2, 1.1], [118.0, -10.3]])
	for i in 9: # behind where they stand for the last picture
		var f := GardenField.flower(i % 3 == 0)
		for p: Node in f[3]:
			p.queue_free()
		(f[2] as Node3D).scale = Vector3.ONE * 0.001
		(f[0] as Node3D).position = Vector3(118.0 + (i * 5 % 9) * 0.95, 1, -3.0 - (i * 4 % 9) * 0.36)
		(f[2] as Node3D).set_meta("optional", true) # the buds are solid
		add_child(f[0])
		_last.append(f)
	Camp.decorate(self, t, Rect2(0, -8, 126, 16), 0.30, 47, func(x: float, z: float): return absf(z) < 3.6 or busy(x, z) or absf(z) < 6.4 and x > 6.6 and x < 25.0 or absf(z) < 7.0 and x > 38.0 and x < 54.0 or x > 62.0 and x < 116.0)
	var m := Fx.motes(Vector3(56, 2.4, 7), 130)
	m.position = Vector3(56, 2.6, 0)
	add_child(m)
