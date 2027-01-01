class_name Grove
extends Trail
## Challenge 6, Glow Grove. Easy: light the mushrooms. Medium: work out which
## stepping stones hold. Hard: turn two flower rings that share two blossoms.
## That wakes Shroomshell, the snail that sleeps beside them.

var lights: Array = []
var fields: Array = []
var rings: Array = []


func title() -> String: return "Glow Grove"


func _build() -> void:
	rooms = [[0, 27, 0], [28, 67, 0], [68, 95, 0]]
	wall_kind = "moss"
	lights = [Puzzles2.Lights.sized(3, 3).make(fresh("lights1")), Puzzles2.Lights.sized(4, 3).make(fresh("lights2")), Puzzles2.Lights.sized(4, 4).make(fresh("lights3"))]
	fields = [Puzzles2.Stones.sized(6, 4).make(fresh("stones1")), Puzzles2.Stones.sized(8, 5).make(fresh("stones2"))]
	rings = [Puzzles2.Rings.sized(5, 6).make(fresh("rings1")), Puzzles2.Rings.sized(8, 9).make(fresh("rings2")), Puzzles2.Rings.sized(10, 11).make(fresh("rings3"))]
	Atmosphere.add(self, Vector3(-38, -46, 0), "dusk")
	floor_room(0, -8, 7, "moss")
	floor_room(2, -8, 7, "moss")
	terrain.fill(28, -8, 31, 7, 1, "moss")
	terrain.fill(43, -8, 46, 7, 1, "moss")
	way(43, -8, 46, 7) # the bank between the two ponds
	terrain.fill(62, -8, 67, 7, 1, "moss")
	for k in 3:
		close_room(k, -8, 7)
	_building = 0
	var a := Machines2.LightField.new()
	a.begin(lights)
	a.view_area = rect(0)
	a.view_at = Vector3(14, 1, -1.4)
	a.view_scale = 1.45
	a.view_pull = 0.6
	add_part(a, "lights", Vector3(14, 1, -1.6))
	add_board("b0", Vector3(4.6, 1, -3.4), "Light caps", "", [["Make every mushroom cap glow."], ["Touching one flips it and the caps right next to it."], ["Orange touches orange tiles, Coral coral ones."], ["Three patches, each a bit larger."]])
	add_knob(a, "lights_r", Vector3(22.6, 1, 4.6), -1, "START OVER", "")
	_building = 1
	for i in 2:
		var s := Machines2.StoneField.new()
		s.begin([fields[i]])
		add_part(s, "stones_%s" % "ab"[i], Vector3(31 if i == 0 else 46, 1, -4 if i == 0 else -5))
	add_board("b1", Vector3(29.3, 1, -5.4), "Loose stones", "", [["Some stones are loose and drop you in the water."], ["A stone you stand on shows a number:"], ["how many of the 8 stones around it are loose."], ["Orange reads orange stones, Coral coral ones."], ["Tell each other the numbers. You never have to guess!"]])
	_building = 2
	var r := Machines2.FlowerRings.new()
	r.begin(rings)
	r.view_area = rect(2)
	r.view_scale = 1.6
	r.view_pull = 0.72
	add_part(r, "rings", Vector3(80.5, 1, -0.6))
	for i in 4: # they turn the rings of the snail as well
		var k := PuffRings.TurnKnob.new()
		k.rings = r
		k.machine = r
		k.index = i
		k.caption = ["clockwise", "back", "clockwise", "back"][i]
		k.only = "orange" if i < 2 else "coral"
		k.label = "TURN"
		add_part(k, "rings_%d" % i, Vector3([76.6, 79.0, 82.0, 84.4][i], 1, 4.5))
	add_knob(r, "rings_r", Vector3(89.0, 1, 4.5), -1, "START OVER", "")
	add_board("b2", Vector3(71.4, 1, -3.0), "Flower rings", "", [["Make the rings look like the picture at the back."], ["Orange turns the left ring, Coral the right one."], ["The two blossoms where the rings cross"], ["belong to both and travel with either ring."], ["Three rounds, each more tangled."]])
	_wood()
	_snail()
	_glow_moss()


## The boss: she sleeps on the right, and lies down behind the rings when they are solved.
func _snail() -> void:
	_building = 2
	var b := Shroomshell.new()
	var p := PuffRings.new()
	p.boss = b
	p.begin(range(3).map(func(i): return Puffs.new().deal(rng, Shroomshell.TURNS[i], i == 0)))
	add_part(p, "puffs", Shroomshell.RINGS)
	for i in 4:
		(parts["rings_%d" % i] as PuffRings.TurnKnob).puffs = p
	var k := boss_room(b, Rect2(68.9, 3.6, 25.8, 3.3), 1.0, Shroomshell.HOME, Shroomshell.first(), ["rings", "rings_r", "b2"], [Vector3(78.0, 1.05, 5.7), Vector3(83.0, 1.05, 5.7)])
	var g := GoldGrip.new()
	g.boss = b
	add_part(g, "boss_gold", Shroomshell.HOME)
	g.reach = 2.3
	add_part(Shroomshell.Hedge.new(), "hedge", Vector3(Shroomshell.RINGS.x, 1, Shroomshell.KERB), {"up": false, "open": false})
	k.props = ["puffs", "hedge"]
	k.call_ = "The snail wakes up!"
	k.won_ = "She sleeps, and the golden mushroom grows. Well done!"
	add_board("b3", Vector3(73.4, 1, 2.6), "The sleeping snail", "", [["She wakes up when the rings are done."], ["Bring the sleepy blossoms to her head and tail."], ["Whoever hopped last is stared at, and stuck."], ["Jump over the wave in the floor!"]])


## The room of the snail glows a little more than the others: shining dust in the moss, and
## mushrooms in the corners.
func _glow_moss() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var cols := [Color(0.24, 0.82, 0.78), Color(0.62, 0.40, 1.0), Color(0.36, 0.60, 1.0), Color(1.0, 0.50, 0.76)]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/puff.gdshader")
	m.set_shader_parameter("glow", 0.75)
	var b := []
	for i in 46:
		var at := Vector3(r.randf_range(69.4, 94.4), 1.012, r.randf_range(-7.7, 6.7))
		var c: Color = cols[r.randi() % 3]
		for k in r.randi_range(2, 5): # a few grains side by side
			var q := r.randf_range(0.06, 0.16)
			b.append([at + Vector3(r.randf_range(-0.5, 0.5), 0, r.randf_range(-0.4, 0.4)), Vector3(q, 0.03, q), c.darkened(r.randf() * 0.4)])
	var dust := Vox.node(b, 0.0, m)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.set_meta("soft", true)
	add_child(dust)
	for p: Vector3 in [Vector3(69.4, 1, -6.9), Vector3(70.9, 1, -7.4), Vector3(73.0, 1, -7.2), Vector3(75.0, 1, -7.4), Vector3(94.3, 1, -4.9), Vector3(94.3, 1, 3.3), Vector3(94.2, 1, 5.7)]:
		var g := []
		for i in r.randi_range(4, 6):
			var s := r.randf_range(0.45, 1.25) if i else 1.5
			var o := Vector3(r.randf_range(-0.55, 0.55), 0, r.randf_range(-0.30, 0.30)) if i else Vector3.ZERO
			var c: Color = cols[r.randi() % 4]
			g.append_array([[o + Vector3(0, 0.26, 0) * s, Vector3(0.14, 0.52, 0.14) * s, Color(0.72, 0.68, 0.86)], [o + Vector3(0, 0.52, 0) * s, Vector3(0.56, 0.13, 0.56) * s, c.darkened(0.24)], [o + Vector3(0, 0.63, 0) * s, Vector3(0.40, 0.11, 0.40) * s, c], [o + Vector3(0, 0.71, 0) * s, Vector3(0.20, 0.07, 0.20) * s, c.lightened(0.2)]])
		var n := Vox.node(g, 0.02, m)
		n.position = p
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


func skip_to_boss() -> void:
	solve_now("rings")
	for k in 2:
		set_state("gate_%d" % k, {"open": true})
	stage = 2
	notes.clear()
	for who: String in players:
		players[who].teleport(parts.pack_boss.start_at[0 if who == "orange" else 1])
	objective_changed.emit()


func puzzle_done(s: int) -> bool:
	if s == 1:
		return players.orange.global_position.x > 62.2 and players.coral.global_position.x > 62.2
	return parts[["lights", "", "rings"][s]].solved()


func task(s: int, who: String) -> String:
	if s == 1:
		var x: float = players[who].global_position.x
		return "Cross on the stones that hold" if x < 62.2 else "Guide your friend across"
	return ["Make every cap glow", "", "Copy the picture with both rings"][s]


func objective(who: String) -> String:
	if stage == 2 and puzzle_done(2) and not parts.pack_boss.state.on and not parts.pack_boss.state.done and not parts.pack_boss._inside(players[who]):
		return "She wakes up! Back to the buttons"
	return super(who)


func hint(who: String) -> String:
	if fighting():
		return parts.boss.hint(who)
	return ["Work from the top row down. If a cap is dark, the one straight below it can fix it without touching the rows above.", "If a stone shows 1 and you know one loose neighbour, all its other neighbours hold. Compare two stones that share neighbours.", "Park a blossom in a crossing, turn the other ring, then bring it back. That swaps what each ring carries."][mini(stage, 2)]


const CAPS: Array[Color] = [Color(0.30, 0.92, 0.85), Color(0.78, 0.45, 1.0), Color(1.0, 0.55, 0.75)]


## A mushroom one metre high: a cap in steps with glowing dots, pale gills below it.
func _mushroom(c: Color) -> Mesh:
	var pale := Color(0.80, 0.76, 0.88)
	return Vox.mesh([[Vector3(0, 0.12, 0), Vector3(0.36, 0.24, 0.36), pale.darkened(0.12), false, "plain", 0.6], [Vector3(0, 0.55, 0), Vector3(0.26, 0.86, 0.26), pale, false, "plain", 0.75],
		[Vector3(0, 0.95, 0), Vector3(1.0, 0.08, 1.0), pale.lerp(c, 0.45), false, "plain"], [Vector3(0, 1.07, 0), Vector3(1.26, 0.20, 0.96), c.darkened(0.28), false, "plain", 0.75], [Vector3(0, 1.075, 0), Vector3(0.96, 0.20, 1.26), c.darkened(0.25), false, "plain", 0.75],
		[Vector3(0, 1.22, 0), Vector3(0.90, 0.18, 0.90), c.darkened(0.12), false, "plain"], [Vector3(0.02, 1.34, -0.02), Vector3(0.50, 0.12, 0.50), c.darkened(0.02), false, "plain"],
		[Vector3(0.27, 1.32, 0.22), Vector3(0.18, 0.06, 0.18), c, true], [Vector3(-0.30, 1.32, 0.12), Vector3(0.12, 0.05, 0.12), c, true], [Vector3(-0.22, 1.10, 0.62), Vector3(0.20, 0.10, 0.06), c, true], [Vector3(0.62, 1.09, -0.12), Vector3(0.06, 0.10, 0.18), c, true]], 0.035)


func _wood() -> void:
	var t := terrain
	leaves = [Color(0.08, 0.24, 0.36), Color(0.13, 0.46, 0.52), Color(0.42, 0.82, 0.76)]
	finish_ground(-8, 7, "moss")
	var r := RandomNumberGenerator.new()
	r.seed = 88
	for x in range(-10, 107):
		for z in range(-16, -8):
			if (x >= 31 and x < 43 or x >= 46 and x < 62) and z > -11:
				continue
			t.put(x, z, 3 + int((-8 - z) * 0.7) + r.randi_range(0, 1), "moss")
	for x in range(-8, 0):
		for z in range(-8, 7):
			t.put(x, z, 1 if x >= -2 else 3 + mini(-3 - x, 3) + r.randi_range(0, 1), "moss")
	for i in 30:
		t.put(r.randi_range(-6, 104), r.randi_range(9, 16), r.randi_range(0, 1), "dark")
	t.build()
	var w := t.add_water(Rect2(-40, -30, 190, 70), Vector3(0.15, 0, 0.1))
	var wm := w.material_override as ShaderMaterial
	wm.set_shader_parameter("deep", Color(0.05, 0.12, 0.34))
	wm.set_shader_parameter("mid", Color(0.10, 0.26, 0.52))
	wm.set_shader_parameter("light", Color(0.30, 0.80, 0.88))
	Horizon.add(self, t, "glow", 9)
	var caps := [[], [], []]
	for i in 110: # giant and small mushrooms
		var x := r.randf_range(-6, 104)
		var big := i % 3 == 0
		var z := r.randf_range(-13, -9) if big else r.randf_range(-7.6, 6.4)
		if not big and (busy(x, z) or t.height(x, z) != 1.0 or absf(z) < 5.6):
			continue
		var hue: int = i % 3 if not big else r.randi() % 3
		var s := r.randf_range(2.6, 4.4) if big else r.randf_range(0.5, 0.9)
		if not big and x > 69.0 and (z > 5.0 or x > 75.0) and x < 96.0: # room for the snail, and for running along in front of her
			continue
		var at := Vector3(x, t.height(x, z), z)
		caps[hue].append(Transform3D(Basis(Vector3.UP, x * 7.0).scaled(Vector3.ONE * s), at))
		if big and i % 6 == 0:
			add_child(Props.light(at + Vector3(0, 3.0, 2.0), CAPS[hue], 1.8, 9.0))
	for q: Array in [[97.4, -6.6, 1.7, 0], [98.6, -7.2, 0.9, 1], [104.6, -6.4, 2.1, 1], [103.2, -7.1, 1.0, 2], [105.0, 5.4, 1.5, 2], [103.8, 6.2, 0.8, 0]]: # and some behind the last gate
		caps[q[3]].append(Transform3D(Basis(Vector3.UP, q[0]).scaled(Vector3.ONE * float(q[2])), Vector3(q[0], 1, q[1])))
	for i in 3:
		Props.scatter(self, _mushroom(CAPS[i]), caps[i])
	lanterns([Vector3(1.4, 1, -6.6), Vector3(25.2, 1, 5.6), Vector3(29.4, 1, 5.6), Vector3(44.4, 1, -6.8), Vector3(65.4, 1, -6.6), Vector3(69.6, 1, 5.6), Vector3(93.2, 1, -6.8)])
	trees([[8.0, -10.0, 1.2], [20.0, -10.2], [44.6, -10.0], [64.0, -10.4, 1.2], [76.0, -10.0], [90.0, -10.2], [99.0, -4.0]])
	for x: float in [12.0, 38.0, 58.0, 82.0]:
		var m := Fx.motes(Vector3(12, 2.2, 7), 46)
		m.position = Vector3(x, 3.0, 0)
		add_child(m)
