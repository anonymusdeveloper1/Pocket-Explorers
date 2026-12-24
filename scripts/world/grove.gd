class_name Grove
extends Trail
## Challenge 6, Glow Grove. Easy: light the mushrooms. Medium: work out which
## stepping stones hold. Hard: turn two flower rings that share two blossoms.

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
	for i in 4:
		add_knob(r, "rings_%d" % i, Vector3([76.6, 79.0, 82.0, 84.4][i], 1, 4.5), i, ["clockwise", "back", "clockwise", "back"][i], "orange" if i < 2 else "coral", "TURN")
	add_knob(r, "rings_r", Vector3(89.0, 1, 4.5), -1, "START OVER", "")
	add_board("b2", Vector3(71.4, 1, -3.0), "Flower rings", "", [["Make the rings look like the picture at the back."], ["Orange turns the left ring, Coral the right one."], ["The two blossoms where the rings cross"], ["belong to both and travel with either ring."], ["Three rounds, each more tangled."]])
	_wood()


func solved(s: int) -> bool:
	if s == 1:
		return players.orange.global_position.x > 62.2 and players.coral.global_position.x > 62.2
	return parts[["lights", "", "rings"][s]].solved()


func task(s: int, who: String) -> String:
	if s == 1:
		var x: float = players[who].global_position.x
		return "Cross on the stones that hold" if x < 62.2 else "Guide your friend across"
	return ["Make every cap glow", "", "Copy the picture with both rings"][s]


func hint(_who: String) -> String:
	return ["Work from the top row down. If a cap is dark, the one straight below it can fix it without touching the rows above.", "If a stone shows 1 and you know one loose neighbour, all its other neighbours hold. Compare two stones that share neighbours.", "Park a blossom in a crossing, turn the other ring, then bring it back. That swaps what each ring carries."][mini(stage, 2)]


func _wood() -> void:
	var t := terrain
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
			t.put(x, z, 1 if x >= -2 else 2 + mini(-3 - x, 3) + r.randi_range(0, 1), "moss")
	for i in 30:
		t.put(r.randi_range(-6, 104), r.randi_range(9, 16), r.randi_range(0, 1), "dark")
	t.build()
	var w := t.add_water(Rect2(-40, -30, 190, 70), Vector3(0.15, 0, 0.1))
	var wm := w.material_override as ShaderMaterial
	wm.set_shader_parameter("deep", Color(0.05, 0.12, 0.34))
	wm.set_shader_parameter("mid", Color(0.10, 0.26, 0.52))
	wm.set_shader_parameter("light", Color(0.30, 0.80, 0.88))
	for i in 110: # giant and small mushrooms
		var x := r.randf_range(-6, 104)
		var big := i % 3 == 0
		var z := r.randf_range(-13, -9) if big else r.randf_range(-7.6, 6.4)
		if not big and (busy(x, z) or t.height(x, z) != 1.0 or absf(z) < 5.6):
			continue
		var c: Color = [Color(0.30, 0.92, 0.85), Color(0.78, 0.45, 1.0), Color(1.0, 0.55, 0.75)][i % 3 if not big else r.randi() % 3]
		var s := r.randf_range(2.6, 4.4) if big else r.randf_range(0.5, 0.9)
		var n := Vox.node([[Vector3(0, 0.5, 0), Vector3(0.28, 1.0, 0.28), Color(0.80, 0.76, 0.88)], [Vector3(0, 1.05, 0), Vector3(1.2, 0.24, 1.2), c.darkened(0.25)], [Vector3(0, 1.22, 0), Vector3(0.86, 0.2, 0.86), c.darkened(0.1)], [Vector3(0.25, 1.30, 0.2), Vector3(0.2, 0.12, 0.2), c, true], [Vector3(-0.28, 1.20, 0.34), Vector3(0.2, 0.12, 0.2), c, true]], 0.03)
		n.position = Vector3(x, t.height(x, z), z)
		n.scale = Vector3.ONE * s
		add_child(n)
		if big and i % 6 == 0:
			add_child(Props.light(n.position + Vector3(0, 3.0, 2.0), c, 1.8, 9.0))
	lanterns([Vector3(1.4, 1, -6.6), Vector3(25.2, 1, 5.6), Vector3(29.4, 1, 5.6), Vector3(44.4, 1, -6.8), Vector3(65.4, 1, -6.6), Vector3(69.6, 1, 5.6), Vector3(93.2, 1, -6.8)])
	trees([[8.0, -10.0, 1.2], [20.0, -10.2], [44.6, -10.0], [64.0, -10.4, 1.2], [76.0, -10.0], [90.0, -10.2], [99.0, -4.0]])
	for x: float in [12.0, 38.0, 58.0, 82.0]:
		var m := Fx.motes(Vector3(12, 2.2, 7), 46)
		m.position = Vector3(x, 3.0, 0)
		add_child(m)
