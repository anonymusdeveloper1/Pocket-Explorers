class_name Observatory
extends Trail
## Challenge 8, Star Observatory. Easy: draw a constellation in one line.
## Medium: move the planet discs. Hard: a star grid where each explorer sees
## only half of the fixed symbols. Behind the grid Ursa, the star bear, sleeps in
## her den. When it is solved it makes room for her and for her star pictures.

var maps: Array = []
var stumps: Array = []
var grids: Array = []
var sky := {} ## what grows brighter when the moon is back: "sun", "air", "lights" (northern lights)


func title() -> String: return "Star Observatory"


func _build() -> void:
	rooms = [[0, 29, 0], [30, 58, 0], [59, 87, 0]]
	wall_kind = "ice"
	maps = [Puzzles2.OneLine.sized(8).make(fresh("line1")), Puzzles2.OneLine.sized(11).make(fresh("line2")), Puzzles2.OneLine.sized(14).make(fresh("line3"))]
	stumps = [Puzzles2.Stumps.sized(3).make(fresh("stumps1")), Puzzles2.Stumps.sized(4).make(fresh("stumps2"))]
	grids = [Puzzles2.Grid.sized(4, true, 7).make(fresh("grid1")), Puzzles2.Grid.sized(4, true, 5).make(fresh("grid2")), Puzzles2.Grid.sized(5, false, 8).make(fresh("grid3"))]
	Atmosphere.add(self, Vector3(-42, -34, 0), "night")
	for k in 3:
		floor_room(k, -8, 7, "path" if k == 1 else "snow")
		close_room(k, -8, 7)
	_building = 0
	var m := Machines2.StarMap.new()
	m.begin(maps)
	m.view_area = rect(0)
	m.view_scale = 1.7
	m.view_pull = 0.7
	m.view_at = Vector3(15, 1, -1.2)
	add_part(m, "stars", Vector3(15, 1, -0.8))
	add_board("b0", Vector3(3.6, 1, -4.2), "Constellations", "", [["Draw the whole picture in ONE line."], ["Every link must be used exactly once."], ["Stand on a star to start, then go star by star."], ["Orange draws to orange stars, Coral to coral ones."], ["Three star pictures, each with more links."]])
	add_knob(m, "stars_r", Vector3(26.0, 1, 4.6), -1, "START OVER", "")
	_building = 1
	var d := Machines2.DiscStumps.new()
	d.begin(stumps)
	d.view_area = rect(1)
	d.view_scale = 1.6
	d.view_pull = 0.72
	add_part(d, "discs", Vector3(44, 1, -0.6))
	for i in 6:
		var w: Array = Puzzles2.Stumps.WAYS[i]
		add_knob(d, "discs_%d" % i, Vector3(37.2 + i * 2.6, 1, 1.6), i, "%s to %s" % ["ABC"[w[0]], "ABC"[w[1]]], "orange" if i % 2 == 0 else "coral", "MOVE")
	add_knob(d, "discs_r", Vector3(53.2, 1, 1.6), -1, "START OVER", "")
	add_board("b1", Vector3(33.4, 1, -3.0), "Planet discs", "", [["Bring every disc to stand C."], ["Only the top disc of a stand can move."], ["A larger disc never lies on a smaller one."], ["Orange and Coral know different moves."], ["First three discs, then four."]])
	_building = 2
	var g := Machines2.StarGrid.new()
	g.cell = 2.1
	g.begin(grids)
	g.view_area = rect(2)
	g.view_scale = 1.6
	g.view_pull = 0.7
	g.view_at = Vector3(72, 1, -1.4)
	add_part(g, "grid", Vector3(72, 1, -1.0))
	var n := func(): return ["Every symbol once in each row and column"] if not (g.logic() as Puzzles2.Grid).blocks else ["Every symbol once in each row, column and gold block."]
	add_board("b2", Vector3(62.6, 1, -4.0), "Star grid", "", [], func(): return [n.call(), ["Framed symbols are fixed. Each of you sees only"], ["the ones in your own colour. The other shows '?'."], ["Read your fixed symbols to each other."], ["Orange changes orange tiles, Coral coral ones."]])
	add_board("b2o", Vector3(62.6, 1, 3.8), "Orange's fixed symbols", "orange", [], func(): return Machines2.StarGrid.lines(g.logic(), "orange"))
	add_board("b2c", Vector3(82.0, 1, 3.8), "Coral's fixed symbols", "coral", [], func(): return Machines2.StarGrid.lines(g.logic(), "coral"))
	_ursa()
	_heights()


## Ursa: the third puzzle sinks into the floor and eight stars come up there.
func _ursa() -> void:
	var b := Ursa.new()
	b.pics = Ursa.draw_pictures(rng)
	add_board("b3", Vector3(65.8, 1, -7.2), "The star bear", "", [["Draw her picture with TWO lines at once."], ["Walk from star to star, each link only once."], ["Begin at stars with an odd number of points."], ["Off the red line! She gallops along it."]])
	var g := GoldGrip.new()
	g.boss = b
	add_part(g, "boss_gold", Ursa.MID + Vector3(0, 0, 3.6))
	var k := boss_room(b, Rect2(59.6, -7.9, 27.2, 14.8), 1.0, Ursa.MID, Ursa.first(b.pics[0]), ["grid", "b2", "b2o", "b2c", "b3"], [Vector3(62.4, 1.05, 0.9), Vector3(62.4, 1.05, -0.9)])
	k.call_ = "The star bear comes down from her den!"
	k.won_ = "She curls up, and the moon is back in the sky!"


## The hill behind the third room is open at her den, or she would leap through an unseen wall. The
## step up to it is higher than anybody can jump.
func barrier(x0: float, z0: float, x1: float, z1: float, y0 := -3.0) -> void:
	if x0 == rooms[2][0] - 1 and z1 < -8.0:
		super(x0, z0, Ursa.DEN.x - 5.2, z1, y0)
		super(Ursa.DEN.x + 5.8, z0, x1, z1, y0)
		return
	super(x0, z0, x1, z1, y0)


func skip_to_boss() -> void:
	solve_now("grid")
	for k in 2:
		set_state("gate_%d" % k, {"open": true})
	stage = 2
	notes.clear()
	for who: String in players:
		players[who].teleport(parts.pack_boss.start_at[0 if who == "orange" else 1])
	objective_changed.emit()


## After the fight the moon stays in the picture until they walk off to the gate.
func camera_for(p: Player, x: Vector3) -> Array:
	if stage == 2 and x.x < 59.0: # back through the open gate: the usual camera again
		return []
	if stage == 2 and parts.pack_boss.state.done and x.x < 79.5 and not parts.h1.held() and not parts.h2.held() and p.holding == "":
		return Ursa.night_view(x)
	return super(p, x)


## With that picture before you the stick points along it, however the camera was turned before.
func steer(v: Vector2) -> Vector2: return v if _spot > 0.5 and pack() == null else super(v)


func puzzle_done(s: int) -> bool: return parts[["stars", "discs", "grid"][s]].solved()


func task(s: int, _who: String) -> String:
	return ["Draw the stars in one line", "Bring all discs to stand C", "Fill the star grid"][s]


func hint(who: String) -> String:
	if fighting():
		return parts.boss.hint(who)
	return ["Count the links at every star. Exactly two stars have an odd number: start at one of them and you will end at the other.", "To move the largest disc, all smaller ones must wait on the third stand. First solve that smaller job.", "Look for the row, column or block with the fewest empty tiles. If only one symbol fits somewhere, it must go there."][mini(stage, 2)]


## A hollow in the hill behind the third room, in which Ursa sleeps.
func _den() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var mid := int(Ursa.DEN.x)
	for x in range(mid - 6, mid + 6):
		for z in range(-15, -8):
			var rim := x < mid - 5 or x > mid + 4 or z < -14
			terrain.put(x, z, 7 + int((-8 - z) * 0.45) + r.randi_range(0, 1) if rim else int(Ursa.DEN.y), "ice" if rim and r.randf() < 0.3 else "snow")


func _heights() -> void:
	var t := terrain
	finish_ground(-8, 7, "snow")
	var r := RandomNumberGenerator.new()
	r.seed = 121
	for x in range(-10, 100):
		for z in range(-15, -8):
			t.put(x, z, 3 + int((-8 - z) * 0.9) + r.randi_range(0, 1), "snow" if r.randf() > 0.14 else "ice")
	_den()
	for x in range(-8, 0):
		for z in range(-8, 7):
			t.put(x, z, 1 if x >= -2 else 2 + mini(-3 - x, 3) + r.randi_range(0, 1), "snow")
	for i in 40:
		t.put(r.randi_range(-6, 98), r.randi_range(9, 17), r.randi_range(0, 1), "ice")
	t.build()
	var w := t.add_water(Rect2(-40, -30, 180, 70), Vector3(0.05, 0, 0.05))
	var wm := w.material_override as ShaderMaterial
	wm.set_shader_parameter("deep", Color(0.10, 0.22, 0.46))
	wm.set_shader_parameter("mid", Color(0.26, 0.46, 0.74))
	wm.set_shader_parameter("light", Color(0.80, 0.94, 1.0))
	# the observatory dome with its telescope
	var b := []
	for i in 6:
		var s := [8.0, 8.0, 7.4, 6.2, 4.6, 2.6][i] as float
		b.append([Vector3(0, 1.0 + i * 1.25, 0), Vector3(s, 1.3, s), Color(0.86, 0.88, 0.96) if i < 2 else Color(0.36, 0.44, 0.72).lightened(i * 0.04)])
	b.append([Vector3(0, 5.6, 2.2), Vector3(1.4, 4.0, 2.6), Color(0.08, 0.10, 0.22)])
	for i in 5:
		b.append([Vector3(0, 5.4 + i * 0.75, 2.4 + i * 0.75), Vector3(1.0 - i * 0.06, 1.0, 1.0), Props.GOLD if i % 2 else Color(0.80, 0.82, 0.90)])
	b.append([Vector3(0, 9.3, 6.3), Vector3(0.7, 0.7, 0.3), Color(0.55, 0.85, 1.0), true])
	var dome := Vox.node(b, 0.08)
	dome.position = Vector3(44, 4.0, -14.5)
	add_child(dome)
	var stars := [] # a sky full of small cubes
	for i in 260:
		stars.append(Transform3D(Basis().scaled(Vector3.ONE * r.randf_range(0.10, 0.34)), Vector3(r.randf_range(-60, 150), r.randf_range(14, 60), r.randf_range(-78, -44))))
	Props.scatter(self, Vox.mesh([[Vector3.ZERO, Vector3.ONE, Color(0.95, 0.96, 1.0), true]], 0.0), stars, false)
	var lights := []
	for i in 5: # northern lights
		var ray := Props.sun_ray(Vector2(26, 30), 0.30, [Color(0.25, 1.0, 0.65), Color(0.35, 0.80, 1.0), Color(0.75, 0.45, 1.0)][i % 3])
		ray.position = Vector3(-8 + i * 26, 26 + (i % 2) * 5, -50)
		ray.rotation_degrees = Vector3(0, -8 + i * 4, 176 + i * 3)
		add_child(ray)
		lights.append(ray)
	sky = {"sun": find_children("Sun", "DirectionalLight3D", true, false)[0], "air": find_children("*", "WorldEnvironment", true, false)[0], "lights": lights}
	lanterns([Vector3(1.4, 1, -6.6), Vector3(27.2, 1, 5.6), Vector3(27.2, 1, -6.6), Vector3(31.6, 1, -6.8), Vector3(56.4, 1, 5.6), Vector3(60.6, 1, -6.8), Vector3(85.2, 1, -6.8)])
	for i in 9: # snowy pines
		var x: float = [6.0, 21.0, 30.0, 35.0, 54.0, 62.0, 81.0, 92.0, 95.0][i]
		var z: float = -9.6 if i < 7 else [-4.4, 3.6][i - 7]
		var n := Vox.node([[Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.5), Props.WOOD_D], [Vector3(0, 1.5, 0), Vector3(2.4, 0.9, 2.4), Color(0.20, 0.42, 0.40)], [Vector3(0, 1.98, 0), Vector3(2.0, 0.16, 2.0), Color(0.95, 0.97, 1.0)], [Vector3(0, 2.4, 0), Vector3(1.7, 0.8, 1.7), Color(0.22, 0.46, 0.43)], [Vector3(0, 2.84, 0), Vector3(1.35, 0.16, 1.35), Color(0.95, 0.97, 1.0)], [Vector3(0, 3.2, 0), Vector3(0.9, 0.7, 0.9), Color(0.24, 0.50, 0.46)], [Vector3(0, 3.6, 0), Vector3(0.6, 0.2, 0.6), Color(0.95, 0.97, 1.0)]], 0.05)
		n.position = Vector3(x, t.height(x, z), z)
		add_child(n)
	for x: float in [14.0, 44.0, 74.0]: # snowfall
		var p := Fx.emitter({"size": 0.09, "once": false, "amount": 90, "life": 6.0, "speed": 0.8, "spread": 25.0, "dir": Vector3(0.4, -1, 0), "gravity": -0.25, "box": Vector3(16, 0.5, 9), "colors": [Color.WHITE, Color(0.85, 0.92, 1.0)], "shape": [Vector2(0, 1), Vector2(0.9, 1), Vector2(1, 0)]})
		Fx.shy(p)
		p.preprocess = 6.0
		p.position = Vector3(x, 8.0, -1)
		add_child(p)
