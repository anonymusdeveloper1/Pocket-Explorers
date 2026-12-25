class_name Skyrail
extends Trail
## Challenge 5, a railway in the clouds. Turn track tiles, deliver parcels in a
## deduced order through linked switches, then steer two carts with one set of
## controls. On the last pier Captain Puff sleeps, who has stolen the parcels.

var tracks: Array = []
var switches: Puzzles.Switches
var order: Clues
var carts: Puzzles.Carts
const CART_X := 63
const DOOR := 101 ## the wall between the twin carts and the pier of the boss
const DOOR_Z := 2
const EAST := 121 ## the wall with the last gate


func title() -> String: return "Skyrail"


func _build() -> void:
	rooms = [[0, 27, 0], [28, 59, 5], [60, EAST, DOOR_Z]]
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
	terrain.fill(CART_X, -8, DOOR, -5, 1, "path")
	terrain.fill(CART_X + 30, -8, DOOR, 6, 1, "grass")
	close_room(0, -8, 7)
	close_room(1, -9, 9)
	_first_room()
	_second_room()
	_third_room()
	_puff()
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


## The pier of Captain Puff: the station of the mail railway, open sky in front of it, and at the
## far end the last gate.
func _puff() -> void:
	var t := terrain
	t.fill(DOOR + 1, -1, EAST, 6, 1, "grass")
	t.fill(108, -3, 115, 2, 1, "wood") # the pier under the ramps
	t.fill(110, 2, 113, 6, 1, "wood") # and the station
	t.fill(118, -3, EAST, -1, 1, "grass") # here stands the bell frame
	t.fill(102, -3, 106, -1, 1, "grass") # and here the post office
	barrier(rooms[2][0] - 1, -8.3, DOOR + 1, -8.05) # hills behind the twin carts
	barrier(DOOR + 0.3, -8.3, DOOR + 0.7, -5.0)
	barrier(DOOR, MailRail.FENCE - 0.10, EAST + 1, MailRail.FENCE + 0.10) # nobody gets to the ramps or over the edge
	barrier(DOOR, 5.55, EAST + 1, 5.85)
	var b := CaptainPuff.new()
	var k := boss_hall(b, DOOR, DOOR_Z, -1, 6, CaptainPuff.HOME, CaptainPuff.first())
	var r := MailRail.new()
	r.boss = b
	add_part(r, "pf_rail", MailRail.STOP, MailRail.first())
	var p := Parcel.new()
	p.boss = b
	add_part(p, "pf_parcel", MailRail.STOP, Parcel.first())
	var w := CaptainPuff.Wheel.new()
	w.boss = b
	add_part(w, "pf_wheel", Vector3(114.3, 1, 3.0), {"by": "", "only": "coral", "angle": 0.0})
	var s := CaptainPuff.Sender.new()
	s.boss = b
	s.only = "orange"
	s.label = "SEND"
	s.caption = "SEND"
	add_part(s, "pf_send", Vector3(108.7, 1, 3.0))
	k.props = ["pf_rail", "pf_parcel", "pf_wheel", "pf_send"]
	k.call_ = "Captain Puff has the parcels, and your bell!"
	k.won_ = "The bell is home, and so are the parcels. Well done!"
	add_board("b3", Vector3(98.2, 1, -1.4), "Captain Puff", "", [["He has stolen the parcels and the station bell."], ["Put the parcel he throws into the cart."], ["Coral sets the rails, Orange sends the cart."], ["Where the dots end, his bell has to hang. Ring it!"]])
	# the last gate
	_cross_wall(EAST, DOOR_Z, -1, 6, 5)
	add_part(Gate.new(), "gate_2", Vector3(EAST + 0.5, 1, DOOR_Z), {"open": false})
	for i in 2:
		add_part(Lever.new(), "h%d" % (i + 1), Vector3(EAST - 2.4, 1, 0.6 if i == 0 else 3.9), {"by": "", "locked": true})
	# a low fence toward the sky, open where the rails go through
	var wood := Color(0.72, 0.46, 0.30)
	var q := []
	for side: Array in [[DOOR + 1.3, MailRail.MID - 3.2], [MailRail.MID + 3.2, EAST - 0.3]]:
		var long: float = side[1] - side[0]
		for i in 5:
			var x: float = side[0] + long * i / 4.0
			q.append([Vector3(x, 1.42, MailRail.FENCE), Vector3(0.22, 0.84, 0.22), Props.WOOD_D])
			q.append([Vector3(x, 1.88, MailRail.FENCE), Vector3(0.30, 0.12, 0.30), Props.GOLD])
			if i < 4:
				for y: float in [1.34, 1.66]:
					q.append([Vector3(x + long / 8.0, y, MailRail.FENCE), Vector3(long / 4.0 - 0.18, 0.13, 0.12), wood])
	add_child(Vox.node(q, 0.025))
	_post_office()


## A small post office behind the fence.
func _post_office() -> void:
	var blue := Color(0.20, 0.46, 0.80)
	var b := [[Vector3(0, 0.12, 0), Vector3(2.2, 0.24, 1.2), Props.GREY_D], [Vector3(0, 0.62, 0), Vector3(2.0, 0.80, 1.0), Props.WOOD], [Vector3(0, 1.08, 0.12), Vector3(2.2, 0.12, 1.2), Props.WOOD_D], [Vector3(0, 1.45, -0.40), Vector3(2.0, 0.70, 0.18), Props.WOOD_D.darkened(0.15)]]
	for x: float in [-0.92, 0.92]:
		b.append([Vector3(x, 1.45, 0.05), Vector3(0.18, 0.70, 0.90), Props.WOOD])
	for i in 7: # an awning in blue and white
		b.append([Vector3(-0.99 + i * 0.33, 1.92, 0.10), Vector3(0.33, 0.20, 1.30), Color(0.96, 0.97, 1.0) if i % 2 else blue])
		b.append([Vector3(-0.99 + i * 0.33, 1.74, 0.72), Vector3(0.33, 0.24, 0.10), Color(0.96, 0.97, 1.0) if i % 2 else blue])
	for s: Array in [[-0.55, 0.34], [-0.12, 0.26], [0.50, 0.38]]: # letters and small parcels
		b.append([Vector3(s[0], 1.14 + s[1] * 0.4, 0.0), Vector3(s[1], s[1] * 0.8, s[1]), Parcel.PAPER])
		b.append([Vector3(s[0], 1.14 + s[1] * 0.4, 0.0), Vector3(s[1] * 0.25, s[1] * 0.84, s[1] * 1.04), Parcel.BAND])
	b.append([Vector3(0, 0.64, 0.52), Vector3(0.62, 0.42, 0.04), Color(0.96, 0.94, 0.88)]) # a letter as its sign
	b.append([Vector3(0, 0.70, 0.55), Vector3(0.10, 0.10, 0.03), Color(0.20, 0.42, 0.86)])
	for x: float in [-0.20, 0.20]:
		b.append([Vector3(x, 0.77, 0.545), Vector3(0.20, 0.06, 0.02), Color(0.55, 0.50, 0.46)])
	var n := Vox.node(b, 0.025)
	n.position = Vector3(104.0, 1, -1.95)
	add_child(n)


func skip_to_boss() -> void:
	solve_now("carts")
	for k in 2:
		set_state("gate_%d" % k, {"open": true})
	stage = 2
	notes.clear()
	for who: String in players:
		players[who].teleport(Vector3(98.0, 1.05, DOOR_Z + (0.9 if who == "orange" else -0.9)))
	objective_changed.emit()


func puzzle_done(s: int) -> bool:
	return parts[["track", "rail", "carts"][s]].solved()


## For the victory picture they stand a few steps behind the last gate: right in it, the camera would
## swing through the gate post.
func victory_spot(mid: Vector3) -> Vector3: return Vector3(maxf(mid.x, EAST + 5.0), mid.y, DOOR_Z)


func task(s: int, _who: String) -> String:
	if s == 1:
		return "Deliver parcel %d of 5" % (mini(parts.rail.state.s[3], 4) + 1)
	return ["Join the track from START to END", "", "Bring both carts to green together"][s]


func hint(who: String) -> String:
	if fighting():
		return parts.boss.hint(who)
	return ["Start from both ends at once. Edge tiles have fewest choices. The line may wind a lot before it reaches the end.", "Work out the full order first. Then ask: which switches differ from the ones you need? Pressing a button twice undoes it.", "Use the crystal blocks! Push one cart against a block so only the other one moves."][mini(stage, 2)]


func _sky() -> void:
	var t := terrain
	finish_ground(-4, 9)
	var r := RandomNumberGenerator.new()
	r.seed = 63
	for k in 3: # hedges of rock along the back
		var x1: int = [rooms[0][1], rooms[1][1], DOOR][k]
		for x in range(rooms[k][0], x1):
			for z in range(-11, -9 if k == 1 else -8):
				if r.randf() < 0.8:
					var h := 2 + r.randi_range(0, 2) + (-9 - z)
					var kind := "grass" if r.randf() > 0.2 else "stone"
					if x < DOOR - 5: # then the sky begins that belongs to the boss
						t.put(x, z, h, kind)
	t.fill(-4, -5, 0, 5, 1)
	for i in 16: # small islands drifting around
		var cx := r.randi_range(-12, 112)
		var cz: int = r.randi_range(16, 24) if i % 3 == 0 else r.randi_range(-34, -18)
		var s := r.randi_range(1, 3)
		for x in range(cx - s, cx + s):
			for z in range(cz - s, cz + s):
				var h := r.randi_range(0, 2) + (2 if cz < 0 else -1)
				if cx + s < DOOR: # behind the boss is nothing but sky
					t.put(x, z, h)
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
	lanterns([Vector3(1.4, 1, -6.6), Vector3(25.4, 1, 5.6), Vector3(25.4, 1, -6.6), Vector3(29.4, 1, -7.6), Vector3(57.4, 1, 7.6), Vector3(99.4, 1, -7.2), Vector3(102.8, 1, 5.2), Vector3(116.8, 1, 5.2)])
	trees([[2.0, 5.4], [23.4, 5.6], [22.6, -6.8], [56.8, -7.6], [126.0, -2.4], [130.0, 2.4]])
	Camp.decorate(self, t, Rect2(-6, -11, 140, 21), 0.28, 71, func(x, z): return busy(x, z) or (x > 5.4 and x < 21.0 and z > -6 and z < 5) or (x > 31 and x < 55 and absf(z) < 8.6) or (x > DOOR and x < EAST) or (x > EAST + 3 and x < EAST + 8 and absf(z - DOOR_Z) < 2.0))
	for x: float in [12.0, 44.0, 80.0, 111.0]:
		var m := Fx.motes(Vector3(15, 2.4, 6), 30)
		m.position = Vector3(x, 3.4, 0)
		add_child(m)
