class_name Floodworks
extends Trail
## Challenge 4, a reservoir. Pour between tanks, cross canals whose basins rise
## and fall together, then balance a lift with weights and shared water. In the lock
## behind it lives Valvejaw, the crocodile with the valve wheel on his back.

var tanks: Array = []
var canals: Puzzles.Canals
var balance: Puzzles.Scales


## One shared pool of water split over two scales.
class Shift extends Logic:
	static func from(s: Puzzles.Scales) -> Shift:
		var x := Shift.new()
		x.cfg = s.cfg
		return x
	func start() -> Array: return [cfg.w0]
	func moves() -> int: return 2
	func who(m: int) -> String: return "orange" if m == 0 else "coral"
	func step(s: Array, m: int) -> Array:
		var w: int = s[0] + (1 if m == 0 else -1)
		return [w] if w >= 0 and w <= cfg.water else []
	func won(_s: Array) -> bool: return false # the scales decide


class ShiftTank extends Machine:
	var _bars: Array[MeshInstance3D] = []
	var _tags: Array[Label3D] = []
	const UNIT := 0.62
	func _ready() -> void:
		for k in 2:
			var x := -4.6 if k == 0 else 4.6
			add_child(Vox.node([[Vector3(x, 1.4, -0.62), Vector3(1.3, 2.8, 0.2), Props.GREY_D], [Vector3(x - 0.6, 1.4, 0), Vector3(0.14, 2.8, 1.2), Props.GOLD], [Vector3(x + 0.6, 1.4, 0), Vector3(0.14, 2.8, 1.2), Props.GOLD], [Vector3(x, 0.1, 0), Vector3(1.4, 0.2, 1.3), Props.GREY]], 0.03))
			var w := MeshInstance3D.new()
			var m := BoxMesh.new()
			m.size = Vector3(1.04, 1, 1.0)
			w.mesh = m
			w.material_override = Vox.glow(Color(0.10, 0.58, 0.92), 0.4)
			add_child(w)
			_bars.append(w)
			var marks := []
			for q in logic().cfg.water: # one notch for every unit, and how many there are
				marks.append([Vector3(x - 0.36, 0.2 + (q + 1) * UNIT, 0.54), Vector3(0.36, 0.06, 0.08), Props.CREAM])
			add_child(Vox.node(marks, 0.0))
			var l := Glyphs.label("", 0.8, Color(0.75, 0.93, 1.0))
			l.position = Vector3(x, 3.35, 0.3)
			add_child(l)
			_tags.append(l)
			body(Vector3(1.4, 2.8, 1.3), Vector3(x, 1.4, 0))
		add_child(Vox.node([[Vector3(0, 0.35, -0.3), Vector3(8.0, 0.3, 0.3), Props.TEAL]], 0.03))
	func _show(_old: Array, _instant: bool) -> void:
		for k in 2:
			var v: int = state.s[0] if k == 0 else logic().cfg.water - state.s[0]
			var h := maxf(v * UNIT, 0.05)
			_tags[k].text = str(v)
			_bars[k].scale.y = h
			_bars[k].position = Vector3(-4.6 if k == 0 else 4.6, 0.2 + h * 0.5, 0)
	func move_time() -> float: return 0.3
	func refusal() -> String: return "That side already holds all the water"


func title() -> String: return "Floodworks"


func _build() -> void:
	rooms = [[0, 26, 0], [27, 72, 0], [73, 138, 0]]
	terrain.min_safe = 0.9
	tanks = [Puzzles.Jugs.new().make(fresh("jugs")), Puzzles.Jugs.new().make(fresh("jugs"))]
	canals = Puzzles.Canals.new().make(fresh("canals"))
	balance = Puzzles.Scales.new()
	balance.water = 4
	balance.make(fresh("balance"))
	Atmosphere.add(self, Vector3(-52, -34, 0))
	Atmosphere.clouds(self, Vector3(68, 0, 0), 88.0, 11)
	floor_room(0, -8, 7)
	floor_room(2, -8, 7)
	terrain.fill(27, -8, 32, 7, 1, "path") # joins the first two islands
	terrain.fill(66, -8, 72, 7, 1, "path")
	Machines.Canal.ground(terrain, 31, canals)
	for n in 8: # the islands between the canals
		var c := Machines.Canal.island(n)
		way(31 + int(c.x - 2.5), int(c.y - 2.5), 31 + int(c.x + 2.5), int(c.y + 2.5))
	for e: Array in canals.cfg.edges: # stone paths, open when their basin is low
		if e[2] >= 0 and e[3] == 0:
			var r := Machines.Canal.rect(e)
			way(31 + int(r.position.x), int(r.position.y), 31 + int(r.end.x), int(r.end.y))
	for k in 3:
		close_room(k, -8, 7)
	_first_room()
	_second_room()
	_third_room()
	_lock()
	_valley()


func _first_room() -> void:
	_building = 0
	var m := Machines.Tanks.new()
	m.begin(tanks)
	m.view_area = rect(0)
	m.view_scale = 1.85
	m.view_pull = 0.75
	add_part(m, "tanks", Vector3(13.0, 1, -0.6))
	for i in 6:
		var p: Array = Puzzles.Jugs.PIPES[i]
		add_knob(m, "tanks_%d" % i, Vector3(5.6 + i * 2.6, 1, 1.0), i, "%s to %s" % ["ABC"[p[0]], "ABC"[p[1]]], "orange" if i % 2 == 0 else "coral", "POUR")
	add_knob(m, "tanks_r", Vector3(21.6, 1, 1.0), -1, "START OVER", "")
	add_board("b0", Vector3(3.2, 1, -3.2), "Three tanks", "", [["Fill every tank exactly to its green line."], ["Water pours until one tank is empty"], ["or the other one is full. It never stops halfway."], ["Orange and Coral open different pipes."], ["Two rounds in all."]])


func _second_room() -> void:
	_building = 1
	var m := Machines.Canal.new()
	m.begin([canals])
	m.view_area = Rect2()
	add_part(m, "canal", Vector3(31, 0, 0))
	add_board("b1", Vector3(28.4, 1, -4.6), "Canals", "", [["Basins A, B, C and D rise and fall."], ["Rafts carry you when their basin is HIGH."], ["Stone paths are open when their basin is LOW."], ["A wheel changes every basin written on it."], ["Help each other across to the far bank."]])


func _third_room() -> void:
	_building = 2
	var m := ShiftTank.new()
	m.begin([Shift.from(balance)])
	m.view_area = Rect2(72.5, -9, 28, 18)
	m.view_at = Vector3(86, 1, -2.0)
	m.view_scale = 1.8
	m.view_pull = 0.65
	add_part(m, "shift", Vector3(86, 1, -6.0))
	for i in 2:
		add_knob(m, "shift_%d" % i, Vector3(84.6 + i * 2.8, 1, -4.2), i, ["water LEFT", "water RIGHT"][i], "orange" if i == 0 else "coral", "SHIFT")
		var s := Machines.Scale.new()
		s.target = balance.cfg.targets[i]
		s.extra = (func(): return m.state.s[0]) if i == 0 else (func(): return balance.cfg.water - m.state.s[0])
		add_part(s, "pan%d" % i, Vector3(81.4 + i * 9.2, 1, -1.8))
	for i in 6:
		add_weight("w%d" % i, "p%d" % balance.cfg.pips[i], Vector3(77.6 + i * 3.1, 1, 4.6))
	add_board("b2", Vector3(76.2, 1, -3.4), "Balance", "", [["Both platforms need exactly the same total."], ["Use ALL six weights."], ["The water in each tank counts too, one per unit."], ["Water moved to one side leaves the other."]])


## The boss: a canal behind the last puzzle, with a lever at each door of the lock.
func _lock() -> void:
	ValveLock.dig(terrain)
	var b := Valvejaw.new()
	var k := boss_hall(b, 101, 0, -8, 7, Valvejaw.HOME, Valvejaw.first())
	for i in 2:
		var l := Valvejaw.Pull.new()
		l.boss = b
		l.index = i
		add_part(l, "vj%d" % i, Vector3(Valvejaw.LEVERS[i], 1, Valvejaw.LEVER_Z), {"by": "", "only": ["orange", "coral"][i]})
	for i in 2:
		var g := Valvejaw.Turn.new()
		g.boss = b
		g.index = i
		add_part(g, "vw%d" % i, Vector3(ValveLock.MID + (i * 2 - 1) * Valvejaw.GRIP, 1, Valvejaw.GRIP_Z), {"by": "", "only": ["orange", "coral"][i]})
	var f := Fence.new() # nobody runs out of the picture; it sinks when he sleeps
	f.from = Vector3(131.4, 1, ValveLock.EDGE + 0.6)
	f.to = Vector3(131.4, 1, 6.95)
	f.col = Props.GREY
	add_part(f, "boss_fence", f.from, {"up": true})
	k.props = ["vj0", "vj1", "vw0", "vw1", "boss_fence"]
	k.call_ = "Those pipes in the water are alive!"
	k.won_ = "He falls asleep, and the falls stand still. Well done!"
	add_board("b3", Vector3(97.6, 1, 3.4), "The crocodile in the lock", "", [["Arches of light: now he is wholly in the lock."], ["Then pull both levers at the same time."], ["The levers become pumps: pump in turns."], ["White lines show how far he can bite."]])
	barrier(ValveLock.WEST - 0.2, ValveLock.EDGE + 0.28, ValveLock.EAST + 0.2, ValveLock.EDGE + 0.42) # nobody falls into the canal
	barrier(ValveLock.WEST - 0.42, ValveLock.LOCK_Z, ValveLock.WEST - 0.28, ValveLock.EDGE + 0.42)
	barrier(ValveLock.EAST + 0.28, ValveLock.LOCK_Z, ValveLock.EAST + 0.42, ValveLock.EDGE + 0.42)
	barrier(101, 6.25, 138, 6.45) # nor into the river
	var b_ := []
	for x: int in range(102, 138).filter(func(q): return q != 131): # a kerb along the river, open where the rail ends
		b_.append([Vector3(x + 0.5, 1.13, 6.62), Vector3(0.97, 0.26, 0.52), Props.CREAM.darkened(0.06 + 0.05 * (x * 7 % 3))])
	add_child(Vox.node(b_, 0.03))
	for c: Array in [[102.9, 5.4, 1.0], [103.8, 5.7, 0.7], [132.5, 5.6, 1.0], [133.4, 5.8, 0.7], [133.6, -6.9, 1.0], [136.6, -6.8, 0.8]]:
		var n := Props.crate(c[2])
		n.position = Vector3(c[0], 1, c[1])
		add_child(n)


## The islands of the canals are small enough as they are, and the hall of the boss stays empty.
func plant_fits(x: float, _z: float) -> bool: return x < 27.0 or x > 72.0 and x < 101.0 or x > 139.0


func fall_y(p: Vector3) -> float:
	var c: Variant = ValveLock.fall_line(p)
	if c == null:
		c = (parts.canal as Machines.Canal).fall_line(p)
	return super(p) if c == null else float(c)


## Everything before the boss is done: all weights lie where they belong, and the water is shared.
func skip_to_boss() -> void:
	for i in 6:
		set_state("w%d" % i, {"at": "scale", "on": "pan%d" % balance.cfg.side[i], "by": ""})
	set_state("shift", {"s": [balance.cfg.w]})
	for k in 2:
		set_state("gate_%d" % k, {"open": true})
	stage = 2
	notes.clear()
	for who: String in players:
		players[who].teleport(Vector3(98.0, 1.05, 0.9 if who == "orange" else -0.9))
	objective_changed.emit()


## In the fight a finger that stays on the button does nothing more: let go, then pull again.
func use_label(who: String) -> String:
	return "LET GO" if fighting() and players[who].holding != "" else super(who)


func puzzle_done(s: int) -> bool:
	match s:
		0: return parts.tanks.solved()
		1: return players.orange.global_position.x > 66.0 and players.coral.global_position.x > 66.0
	var used := 0
	for i in 6:
		used += 1 if parts["w%d" % i].state.at == "scale" else 0
	return used == 6 and parts.pan0.right() and parts.pan1.right()


func task(s: int, who: String) -> String:
	if s == 1:
		return "Get both of you across the canals" if players[who].global_position.x < 66.0 else "Help your friend across"
	return ["Fill each tank to its green line", "", "Balance both platforms with all weights"][s]


func hint(who: String) -> String:
	if fighting():
		return parts.boss.hint(who)
	return ["Which amounts can you make? Filling the small tank and pouring it on twice measures something new.", "Do not move both at once. One waits at a wheel, the other walks. Say which basins your next step needs.", "Add up all the dots and the four units of water. Half of that is what each platform must show."][mini(stage, 2)]


func _valley() -> void:
	var t := terrain
	finish_ground(-8, 7)
	var r := RandomNumberGenerator.new()
	r.seed = 27
	for x in range(-10, 150):
		for z in range(-15, -8):
			var h := 4 + int((-8 - z) * 0.9) + r.randi_range(0, 1)
			var fall := x % 24 >= 9 and x % 24 < 13 and x < ValveLock.WEST
			var grass := fall or r.randf() > 0.15
			if x >= ValveLock.WEST and x < ValveLock.EAST: # the canal is cut into the hill
				if z >= ValveLock.POOL_Z:
					continue
				fall = ValveLock.FALLS.any(func(q): return absf(x + 0.5 - q) < 2.1)
			t.put(x, z, 6 if fall else h, "dark" if fall else ("grass" if grass else "stone"))
	for x in range(-8, 0):
		for z in range(-8, 8):
			t.put(x, z, 1 if x >= -1 else 3 + mini(-2 - x, 3) + r.randi_range(0, 1), "path" if x >= -1 else "grass")
	for i in 40:
		t.put(r.randi_range(-6, 110), r.randi_range(9, 16), r.randi_range(0, 1), "stone")
	t.bare.append(Rect2(ValveLock.WEST - 0.5, ValveLock.POOL_Z, ValveLock.EAST - ValveLock.WEST + 1.0, -1.5 - ValveLock.POOL_Z)) # the lock has edges of its own
	t.build()
	ValveLock.river(t, Rect2(-40, -30, 220, 70), Vector3(0.7, 0, 0.1))
	Horizon.add(self, t, "green", 3)
	for k in range(0, 4): # two more fall into the canal
		var w := Props.waterfall(3.9, 6.5)
		w.position = Vector3(k * 24 + 11, 2.9, -7.94)
		if terrain.height(w.position.x, -7.5) < 0.5:
			add_child(w)
			var m := Fx.mist(4.0)
			m.position = Vector3(w.position.x, -0.2, -7.5)
			add_child(m)
		else: # over solid floor the water runs behind a grate instead
			w.scale.y = 0.62
			w.position.y = 4.1
			add_child(w)
		var top := Props.waterfall(3.9, 7.1) # the brook that comes down there
		top.rotation.x = -PI / 2
		top.position = Vector3(w.position.x, 6.05, -11.5)
		add_child(top)
	lanterns([Vector3(1.2, 1, -6.8), Vector3(24.4, 1, 5.6), Vector3(24.4, 1, -6.6), Vector3(28.4, 1, 5.8), Vector3(70.4, 1, -6.6), Vector3(70.4, 1, 5.6), Vector3(74.6, 1, -6.8), Vector3(99.6, 1, -6.8), Vector3(102.7, 1, 2.9), Vector3(136.8, 1, 5.4)])
	trees([[5.0, -9.8], [18.4, -10.2, 1.1], [31.0, -9.8], [45.0, -10.2, 1.2], [56.0, -10.0], [66.0, -9.8], [80.0, -10.0], [93.0, -10.2], [142.0, -4.6], [146.4, -4.8]]) # none in front of the last picture
	Camp.decorate(self, t, Rect2(-8, -14, 156, 21), 0.3, 52, busy)
	for x: float in [12.0, 48.0, 86.0, 118.0]:
		var m := Fx.motes(Vector3(15, 2.4, 6), 26)
		m.position = Vector3(x, 3.4, 0)
		add_child(m)
