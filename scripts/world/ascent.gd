class_name Ascent
extends Trail
## Shared frame of the climbing challenges. The world really goes up: a wall of
## two pitches leads to a terrace, a gate opens to a puzzle room at that height,
## and behind it a wall of three pitches leads to the summit.
##
## A challenge fills in `rule`, `tools`, `look`, `_puzzle` and `_scenery`.

const X := [[0, 24], [25, 51], [52, 78]] ## first and last column of each room
const MID := [14.5, 38.5, 66.5] ## middle of the wall or puzzle
const PLANE := [-5, 0, -17] ## wall plane of room 0 and room 2
const GATE := [-12, -12, -26]
const END := 90
const SUMMIT := Rect2(53.6, -30.3, 20.4, 8.6) ## where bosses are fought

var rule := "cliff"
var tools := {"orange": "hammer", "coral": "bow"}
var look := {"floor": ["grass", "grass", "snow"], "cliff": "crag", "hill": "crag", "ledge": "grass", "top": "snow", "edge": "crag"}
var walls: Array[Crag] = []
var back := -31 ## how far the summit goes to the north
var high := [1, 16, 16, 46] ## floor height of the rooms and of the summit


func _enter_tree() -> void:
	end_yaw = 0.12


func crag(_name: String, kinds: Array) -> Crag:
	var rows := kinds.map(func(k): return pick(k))
	var c := Crag.make(rule, rows)
	walls.append(c)
	return c


## One of the stored layouts of this kind.
func pick(kind: String) -> Dictionary:
	var b: Array = Walls.DATA[kind]
	return b[rng.randi_range(0, b.size() - 1)]


func _build() -> void:
	way(-3, -7, 24, -5) # the ledges between the pitches of both walls
	way(52, -21, 78, -17)
	for k in 3:
		rooms.append([X[k][0], X[k][1], GATE[k], high[k]])
	var low: Crag = null
	var tall: Crag = null
	if not free_aim():
		low = crag("low", [rule + "1", rule + "2"])
		tall = crag("tall", [rule + "3", rule + "4", rule + "5"])
	_ground()
	_building = 0
	for i in 2:
		var s := GearStand.new()
		s.only = ["orange", "coral"][i]
		s.kind = tools[s.only]
		add_part(s, "tool_" + s.only, Vector3(3.9, 1, -1.8 + i * 4.4), {"taken": false}) # clear of the sign behind it, or its name runs into the ?
	if low:
		add_part(low, "wall_a", Vector3(MID[0], high[0], PLANE[0]))
	else:
		_cliffs(0)
	_signs_low()
	_gate(0)
	_building = 1
	_puzzle(Vector3(MID[1], high[1], -12))
	_gate(1)
	_building = 2
	if tall:
		add_part(tall, "wall_b", Vector3(MID[2], high[2], PLANE[2]))
	else:
		_cliffs(2)
	_signs_tall()
	_gate(2)
	_scenery()
	for w: Node3D in parts.values().filter(func(p): return p is Crag or p is FreeWall): # there a light stone means "hold on"
		terrain.bare.append(Rect2(w.position.x - 6.7, w.position.z - 4.5, 13.4, 5.0))
	terrain.build()
	_after_ground()


# --- To fill in ---------------------------------------------------------------------

func _puzzle(_at: Vector3) -> void: pass
func _cliffs(_room: int) -> void: pass ## walls for free climbing, where a world has them
func _signs_low() -> void: pass
func _signs_tall() -> void: pass
func _scenery() -> void: pass ## may still change the ground
func _after_ground() -> void: pass


# --- Ground -------------------------------------------------------------------------

func _ground() -> void:
	var t := terrain
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var f: Array = look.floor
	var y1: int = high[1]
	var y2: int = high[3]
	# room 0 with its two ledges and the terrace above
	t.fill(-3, -5, 24, 8, 1, f[0])
	t.fill(-3, -7, 24, -5, 7, look.ledge)
	t.fill(-3, -16, 24, -7, y1, f[1])
	# room 1
	t.fill(25, -20, 51, -4, y1, f[1])
	# room 2, three ledges and the summit
	t.fill(52, -17, 78, -4, y1, f[2])
	t.fill(52, -19, 78, -17, y1 + 9, look.ledge)
	t.fill(52, -21, 78, -19, y1 + 18, look.ledge)
	t.fill(52, -31, END, -21, y2, look.top)
	if back < -31:
		t.fill(53, back, 74, -31, y2, look.top)
	# hills behind and beside
	for x in range(-9, END + 6):
		for z in range(-38, -4):
			if t.cols.has(Vector2i(x, z)):
				continue
			var h := 0
			if x < 25:
				h = y1 + 3 + int((-16 - z) * 0.8) if z < -16 else int(lerpf(4, y1, clampf((-z - 3) / 12.0, 0, 1)))
			elif x < 52:
				h = y1 + 4 + int((-20 - z) * 1.1) + int(maxf(0, x - 42) * 1.8)
			else:
				h = y2 + 3 + int((-31 - z) * 1.0) if z < -31 else y1
			t.put(x, z, h + r.randi_range(0, 1), look.hill)
	for z in range(-5, 9): # left end of room 0
		for x in range(-9, -3):
			t.put(x, z, 3 + mini(-4 - x, 4) + r.randi_range(0, 1), look.hill)
	for x in range(25, END + 4): # the slope that carries the upper rooms
		for z in range(-4, 5):
			var h: int = y1 + 1 if z == -4 and x < 79 else y1 - 3 - (z + 4) * 2 - r.randi_range(0, 1)
			t.put(x, z, maxi(h if x < 79 or z < -3 else h - 4, -1), look.edge)
	for x in range(-3, 24): # low edge in front, so nobody walks off
		t.put(x, 8, 2, look.edge)
	for x in range(79, END + 4):
		for z in range(-21, -4):
			t.put(x, z, y2 + 1 if z == -21 and x < END else maxi(y2 - 4 - (z + 21) * 2, -1), look.edge)
	for z in range(-21, -3): # the flank that ends the last room
		t.put(78, z, maxi(y1 + 6 + absi(z * 5) % 2, y2 - 2 - (z + 21) * 2), look.edge)
	barrier(77.85, -21, 78.2, -3, y1 - 1)
	for z in range(-31, -20):
		for x in range(END, END + 6):
			t.put(x, z, y2 + 2 + (x - END) + r.randi_range(0, 1), look.hill)
	# invisible walls: ledges, terraces and edges
	barrier(-3, 7.95, 25, 8.2)
	barrier(-3.2, -6, -3.0, 9)
	barrier(25, -4.05, 79, -3.8, y1 - 3)
	barrier(25, -20.2, 52, -20.0, y1 - 1)
	for k: int in [0, 2]:
		var z: float = PLANE[k] - (2.0 if k == 0 else 4.0)
		if free_aim(): # here explorers pull themselves over that edge
			continue
		barrier(X[k][0] - 4, z - 0.45, X[k][1] + 1, z - 0.1, high[k + 1])
	barrier(-3.2, -17, -3.0, -6, y1 - 1)
	barrier(-3, -16.2, 25, -16.0, y1 - 1)
	barrier(51.8, -32, 52.0, -20.6, y2 - 1)
	barrier(52, back - 0.2, END + 1, back, y2 - 1)
	barrier(78, -21.05, END + 1, -20.8, y2 - 1)
	barrier(END - 0.2, -32, END, -20, y2 - 1)


## A boss on the summit. A low fence keeps explorers from the gate as long as it is there.
func boss_summit(b: Boss, at: Vector3, first: Dictionary, starts: Array, east := 74.3) -> Pack:
	var y: float = high[3]
	add_part(b, "boss", at, first)
	var f := Fence.new()
	f.from = Vector3(east, y, back)
	f.to = Vector3(east, y, -21.2)
	add_part(f, "boss_fence", f.from, {"up": true})
	var k := Pack.new()
	k.area = SUMMIT
	k.area.end.x = east - 0.3
	k.area.position.y += back + 31
	k.area.size.y -= back + 31
	k.waves = [["boss"]]
	k.may_start = func(): return puzzle_done(2)
	k.start_at = starts
	k.props = ["boss_fence"]
	return add_part(k, "pack_boss", Vector3(SUMMIT.get_center().x, y, SUMMIT.get_center().y), {"on": false, "wave": 0, "done": false})


func skip_to_boss() -> void:
	for who: String in players:
		set_state("tool_" + who, {"taken": true})
	for id: String in ["wall_a", "puzzle", "wall_b"]:
		solve_now(id)
	for k in 2:
		set_state("gate_%d" % k, {"open": true})
	stage = 2
	notes.clear()
	for who: String in players:
		players[who].teleport(parts.pack_boss.start_at[0 if who == "orange" else 1])
	objective_changed.emit()


## Wall with a gate at the right end of room k.
func _gate(k: int) -> void:
	var x: int = X[k][1]
	var gz: int = GATE[k]
	var y: int = high[1] if k < 2 else high[3]
	var z0: int = -20 if k < 2 else -31
	var z1: int = -4 if k < 2 else -21
	for z in range(z0, z1):
		var gap := z >= gz - 2 and z < gz + 2
		terrain.put(x, z, y if gap else y + 5 + absi(z * 7 + x) % 2, "path" if gap else look.edge)
	if k == 0:
		for z in range(-4, 9):
			terrain.put(x, z, 7 + (z * 5 + 40) % 3, look.edge)
		barrier(x - 0.1, -5, x + 0.3, 10)
	barrier(x + 0.3, z0 - 2, x + 0.7, gz - 2, y - 2)
	barrier(x + 0.3, gz + 2, x + 0.7, z1 + 2, y - 2)
	barrier(x + 0.3, gz - 2, x + 0.7, gz + 2, y + 4.2) # above the arch
	_building = k
	add_part(Gate.new(), "gate_%d" % k, Vector3(x + 0.5, y, gz), {"open": false})
	if k == 2:
		for i in 2:
			var l := Lever.new()
			add_part(l, "h%d" % (i + 1), Vector3(x - 3.0, y, gz + (-3.0 if i == 0 else 3.0)), {"by": "", "locked": true})


func walk_height(x: float, z: float) -> float:
	var h := terrain.height(x, z)
	var k := 0 if x < 25 else (1 if x < 52 else 2)
	if x >= 78 and z < -20 or k == 2 and z < -21:
		return h if h == high[3] else NAN
	return h if h == high[k] or k == 0 and h == high[1] and z < -7 or x >= 24 and x < 25 and h == high[1] else NAN


func walk_area() -> Rect2i:
	return Rect2i(-3, -32, END + 4, 41)


## High up the camera looks across, so the summit and what is behind it show.
func camera_back(at: Vector3) -> Vector3:
	if done:
		return Vector3(0, 1.5, 8.6)
	return Vector3(0, 3.7, 8.2) if at.y > high[3] - 1.0 else super(at)


## Away from the wall with the gate, or it would fill half the picture.
func victory_spot(mid: Vector3) -> Vector3: return Vector3(maxf(mid.x, 82.6), mid.y, -25.0)


func _lift(at: Vector3) -> float:
	return 2.2 if done else (1.2 if at.y > high[3] - 1.0 else 0.0)


func fall_y(p: Vector3) -> float:
	if p.x < 24.5:
		return high[1] - 2.0 if p.z < -7.5 else -1.0
	return high[3] - 2.0 if p.z < -21.0 and p.x > 52 else high[1] - 2.0


func spawn(s: int, who: String) -> Vector3:
	var side := 0.9 if who == "orange" else -0.9
	if s <= 0:
		return Vector3(1.6, high[0], 0.6 + side)
	return Vector3(X[mini(s, 2)][0] + 1.6, high[1], GATE[0] + side)


# --- Play ---------------------------------------------------------------------------

func puzzle_done(s: int) -> bool:
	return parts[["wall_a", "puzzle", "wall_b"][s]].solved()


func task(s: int, who: String) -> String:
	if s == 0 and players[who].gear == "":
		return "Take your tool from the stand"
	if s == 0 and players[other(who)].gear == "":
		return "Your friend still needs a tool"
	if s != 1:
		var w: Crag = parts["wall_a" if s == 0 else "wall_b"]
		if not w.on(who):
			return "Climb the wall together"
		if not w.on(other(who)):
			return "Your friend has to climb too"
		var up := w.cell(who) >= w.pitch().n - Crag.W
		return "Help your friend up" if up else climb_task(who)
	return puzzle_task()


func climb_task(_who: String) -> String: return "Bring each other to the ledge"
func puzzle_task() -> String: return ""


## Spots of flat ground where nothing stands, for scattering decoration.
func free_spot(x: float, z: float, far := 1.7) -> bool:
	if is_nan(walk_height(x, z)) or far >= 2.0 and x > 74 and z < -20:
		return false
	var y := terrain.height(x, z)
	for p: Part in parts.values():
		if absf(p.global_position.y - y) < 3.0 and Vector2(p.global_position.x - x, p.global_position.z - z).length() < far:
			return false
	for k: int in [0, 2]: # keep the foot of the walls clear
		if absf(x - MID[k]) < 6.2 and z > PLANE[k] - 1.0 and z < PLANE[k] + (3.4 if far < 2.0 else 30.0) and y == high[k]:
			return false
	if absf(z - GATE[0]) < 2.6 and y == high[1] and (absf(x - 24.5) < 4 or absf(x - 51.5) < 4) or absf(z - GATE[2]) < 2.6 and y == high[3]:
		return false
	return not (absf(x - MID[1]) < 8.4 and y == high[1])
