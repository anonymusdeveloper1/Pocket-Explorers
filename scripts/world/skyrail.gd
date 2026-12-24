class_name Skyrail
extends Trail
## Challenge 5, a railway in the clouds. Turn track tiles, deliver parcels in a
## deduced order through linked switches, then steer two carts with one set of
## controls.

var tracks: Array = []
var switches: Puzzles.Switches
var order: Clues
var carts: Puzzles.Carts
const CART_X := 63


func title() -> String: return "Skyrail"


func _build() -> void:
	rooms = [[0, 27, 0], [28, 59, 5], [60, 101, -3]]
	terrain.floating = true
	terrain.water_y = -5.0
	tracks = [Puzzles.Tiles.new().make(fresh("tiles")), Puzzles.Tiles.new().make(fresh("tiles"))]
	switches = Puzzles.Switches.new().make(fresh("switches"))
	order = Clues.create(5, fresh("clues5"))
	carts = Puzzles.Carts.new().make(fresh("carts"))
	Atmosphere.add(self, Vector3(-50, -38, 0))
	floor_room(0, -8, 7, "grass")
	floor_room(1, -9, 9, "grass")
	# last room: a south bank to board from, a north bank to leave by
	terrain.fill(60, 2, 63, 10, 1, "path")
	terrain.fill(63, 7, CART_X + 28, 10, 1, "path")
	terrain.fill(CART_X, -8, 101, -5, 1, "path")
	terrain.fill(CART_X + 30, -8, 101, 1, 1, "grass")
	close_room(0, -8, 7)
	close_room(1, -9, 9)
	close_room(2, -8, 1)
	_first_room()
	_second_room()
	_third_room()
	_sky()


func _first_room() -> void:
	_building = 0
	var m := Machines.Track.new()
	m.begin(tracks)
	m.view_area = Rect2(6, -6.5, 15, 12.5)
	m.view_scale = 1.55
	add_part(m, "track", Vector3(8.0, 1, -5.4))
	add_board("b0", Vector3(3.4, 1, -3.6), "Broken track", "", [["Join START to END with one line of track."], ["It must pass both lamp tiles."], ["Stand on a tile and turn it."], ["Orange turns orange tiles, Coral turns coral ones."], ["Rails glow as far as they are joined. Two tracks."]])


func _second_room() -> void:
	_building = 1
	var m := Machines.Railway.new()
	m.begin([Machines.Railway.Rules.from(switches, order.cfg.answer)])
	m.view_area = rect(1, -10, 10)
	m.view_scale = 2.35
	m.view_pull = 0.86
	add_part(m, "rail", Vector3(33.0, 1, 0))
	add_knob(m, "rail_3", Vector3(33.0, 1, 2.4), 3, "SEND", "orange", "SEND")
	for i in 3:
		var names: Array = switches.cfg.sets[i].map(func(v): return Glyphs.NAMES[v])
		add_knob(m, "rail_%d" % i, Vector3(33.2 + i * 2.3, 1, 6.6), i, ["one", "two", "three"][i], "coral", "SWITCH")
	add_board("b1", Vector3(30.2, 1, -4.4), "Parcel run", "", [["Deliver five parcels, one to each symbol."], ["The order is hidden in your clues."], ["Orange sends the cart. Coral sets the switches."], ["A wrong stop also returns the last parcel."]])
	add_board("b1o", Vector3(30.2, 1, 2.6), "Orange's clues", "orange", OrderLock.lines(order, "orange", true))
	add_board("b1c", Vector3(41.4, 1, 7.4), "Coral's clues", "coral", OrderLock.lines(order, "coral", true))
	add_board("b1s", Vector3(30.4, 1, 6.8), "Switch links", "", range(3).map(func(i): return ["Button %s flips the" % ["one", "two", "three"][i]] + switches.cfg.sets[i] + ["switches"]))


func _third_room() -> void:
	_building = 2
	var m := Machines.TwinCarts.new()
	m.begin([carts])
	m.land = Vector3(95, 1, -6.4)
	m.view_area = Rect2(60, -5.5, 34, 16)
	m.view_scale = 1.6
	add_part(m, "carts", Vector3(CART_X, 1, -5))
	add_board("b2", Vector3(61.4, 1, 8.4), "Twin carts", "", [["Each explorer rides one cart."], ["Orange moves BOTH carts east and west."], ["Coral moves BOTH carts north and south."], ["Coral's cart goes the other way east and west!"], ["Both must stand on green at the same time."]])


func solved(s: int) -> bool:
	return parts[["track", "rail", "carts"][s]].solved()


func task(s: int, _who: String) -> String:
	if s == 1:
		return "Deliver parcel %d of 5" % (mini(parts.rail.state.s[3], 4) + 1)
	return ["Join the track from START to END", "", "Bring both carts to green together"][s]


func hint(_who: String) -> String:
	return ["Start from both ends at once. Edge tiles have fewest choices. The line may wind a lot before it reaches the end.", "Work out the full order first. Then ask: which switches differ from the ones you need? Pressing a button twice undoes it.", "Use the crystal blocks! Push one cart against a block so only the other one moves."][mini(stage, 2)]


func _sky() -> void:
	var t := terrain
	finish_ground(-8, 1)
	var r := RandomNumberGenerator.new()
	r.seed = 63
	for k in 3: # hedges of rock along the back
		var x1: int = rooms[k][1]
		for x in range(rooms[k][0], x1):
			for z in range(-11, -9 if k == 1 else -8):
				if r.randf() < 0.8:
					t.put(x, z, 2 + r.randi_range(0, 2) + (-9 - z), "grass" if r.randf() > 0.2 else "stone")
	t.fill(-4, -5, 0, 5, 1)
	for i in 16: # small islands drifting around
		var cx := r.randi_range(-12, 112)
		var cz: int = r.randi_range(16, 24) if i % 3 == 0 else r.randi_range(-34, -18)
		var s := r.randi_range(1, 3)
		for x in range(cx - s, cx + s):
			for z in range(cz - s, cz + s):
				t.put(x, z, r.randi_range(0, 2) + (2 if cz < 0 else -1))
	t.build()
	for i in 46: # a sea of clouds below
		var c := MeshInstance3D.new()
		c.mesh = Props.cloud_mesh(i % 3)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.position = Vector3(r.randf_range(-40, 140), r.randf_range(-13, -7.5), r.randf_range(-60, 26))
		c.scale = Vector3(r.randf_range(1.2, 2.4), 1.0, r.randf_range(1.4, 2.6))
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(c)
	Atmosphere.clouds(self, Vector3(50, 0, 0), 70.0, 8)
	lanterns([Vector3(1.4, 1, -6.6), Vector3(25.4, 1, 5.6), Vector3(25.4, 1, -6.6), Vector3(29.4, 1, -7.6), Vector3(57.4, 1, 7.6), Vector3(99.4, 1, -7.2)])
	trees([[2.0, 5.4], [23.4, 5.6], [22.6, -6.8], [56.8, -7.6], [96.0, -0.4], [106.0, -5.4], [110.0, -1.6]])
	Camp.decorate(self, t, Rect2(-6, -11, 120, 21), 0.28, 71, func(x, z): return busy(x, z) or (x > 5.4 and x < 21.0 and z > -6 and z < 5) or (x > 31 and x < 55 and absf(z) < 8.6))
	for x: float in [12.0, 44.0, 80.0]:
		var m := Fx.motes(Vector3(15, 2.4, 6), 30)
		m.position = Vector3(x, 3.4, 0)
		add_child(m)
