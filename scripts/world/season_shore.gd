class_name SeasonShore
extends Team
## Season Shore, the fifth challenge for four: a lake whose paths are there in one season only, and each of the four brings one
## season with the bells. Easy: who rings, and who goes ahead? Medium: a beanstalk that needs its seasons one after the other. Hard:
## cracked paths that carry only one. At the end stands a tree with all four seasons in it.

const WATER := 0.5
const LAKE := 8 ## metres from the beginning of a room to its lake
const IDS := ["year1", "year2", "year3"]

var year: Year
const TREE := Vector3(111.2, 1, -1.9) ## behind where they stand for the last picture
var _roll := -1.0 ## at the end the seasons go round


func title() -> String: return "Season Shore"


func seed_of(kind: String) -> int:
	var b: Array = YearLogic.SEEDS[kind]
	return b[rng.randi_range(0, b.size() - 1)]


func _build() -> void:
	rooms = [[0, 34, 0], [35, 69, 0], [70, 104, 0]]
	end_yaw = -0.12
	terrain.water_y = WATER
	terrain.shader = preload("res://shaders/terrain_year.gdshader")
	Atmosphere.add(self, Vector3(-50, -40, 0))
	year = Year.new(self)
	add_child(year)
	for k in 3:
		floor_room(k, -8, 8, "grass")
		close_room(k, -8, 8)
	_lake(0, [YearLogic.sized(6, 1).make(seed_of("year1")), YearLogic.sized(7, 2).make(seed_of("year2"))])
	add_board("b0", Vector3(4.2, 1, -5.4), "Season by season", "", [["A bell brings the season of whoever rings it."], ["Coral spring, Violet summer, Orange autumn, Cobalt winter."], ["Every path over the water is there in one season only."], ["Everybody has to get to the island with their flag."]])
	_lake(1, [YearLogic.sized(8, 2, 2).make(seed_of("year3")), YearLogic.sized(9, 2, 3).make(seed_of("year4"))])
	add_board("b1", Vector3(39.2, 1, -5.4), "The beanstalk", "", [["The beanstalk needs its seasons one after the other."], ["Somebody has to stay on an island beside it."], ["When it is grown, it is a path for every season."], ["Stuck? With the lifebuoy you swim back to the shore."]])
	_lake(2, [YearLogic.sized(8, 2, 0, 3).make(seed_of("year5")), YearLogic.sized(9, 2, 2, 3).make(seed_of("year6"))])
	add_board("b2", Vector3(74.2, 1, -5.4), "Cracks", "", [["A cracked path carries only one of you."], ["When a bell rings, all cracks are gone again."], ["Think of the last one: who rings for them?"]])
	_land()


func _lake(k: int, rounds: Array) -> void:
	_building = k
	var x: int = rooms[k][0] + LAKE
	terrain.clear(x, int(YearField.BACK), x + int(YearField.WIDE), int(YearField.FRONT))
	for i in range(1, YearLogic.NODES):
		var q := YearField.isle(i) + Vector3(x, 0, 0)
		terrain.fill(int(q.x) - 2, int(q.z) - 2, int(q.x) + 2, int(q.z) + 2, 1, "grass")
	for g in YearLogic.GATES.size(): # here one can walk, although there is no ground
		var e := YearField.ends(g)
		var mid: Vector3 = (e[0] + e[1]) * 0.5 + Vector3(x, 0, 0)
		for dx in range(-1, 1):
			for dz in range(-1, 1):
				terrain.decks[Vector2i(roundi(mid.x) + dx, roundi(mid.z) + dz)] = 1
	var m := YearField.new()
	m.begin(rounds)
	m.view_area = rect(k)
	m.view_at = Vector3(x + YearField.WIDE * 0.5 - 0.7, 1, -0.3)
	m.view_scale = 2.22
	m.view_pull = 0.90
	add_part(m, IDS[k], Vector3(x, 1, 0))


func victory_spot(mid: Vector3) -> Vector3: return Vector3(111.0, mid.y, 0.5)
func field(k := -1) -> YearField: return parts[IDS[mini(stage if k < 0 else k, 2)]]
func puzzle_done(s: int) -> bool: return parts[IDS[s]].solved()
func task(s: int, _who: String) -> String: return ["Everybody to the island with their flag, season by season", "Let the beanstalk grow, and get to your flags", "Everybody to their flag, over the cracked paths too"][s]
func hint(_who: String) -> String: return ["Look at the last path to your flag: who has to ring for it?", "Who can stay beside the beanstalk while the others ring?", "Send only one over a cracked path, and then ring again."][mini(stage, 2)]


func _ready() -> void:
	super()
	year.dress()
	year.turn(field().state.s[4], Vector3.ZERO, true)


func _process(delta: float) -> void:
	super(delta)
	if done:
		if _roll >= 0.0:
			_roll += delta
			var k: int = [1, 3, 0, 2][int(_roll / 2.0) % 4]
			if k != year.season:
				year.turn(k, TREE)
		return
	var f := field()
	if f.state.s[4] != year.season and not f.solved():
		year.turn(f.state.s[4], f.global_position + f._from)


## All four seasons pass over the tree of the year, one after the other.
func finish_look() -> void:
	_roll = 1.2
	Sfx.play("moon_rise", 1.3, -4.0)


## A large tree, and every quarter of its crown is in another season.
static func year_tree() -> MeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var b := [[Vector3(0, 0.9, 0), Vector3(1.05, 1.8, 1.05), Props.TRUNK, false, "bark"], [Vector3(0.04, 2.5, 0), Vector3(0.86, 1.6, 0.86), Props.TRUNK.darkened(0.06), false, "bark"]]
	for d: Vector3 in [Vector3(0.75, 0.16, 0.1), Vector3(-0.72, 0.15, 0.16), Vector3(0.1, 0.14, 0.76), Vector3(-0.1, 0.12, -0.7)]:
		b.append([d, Vector3(0.56, 0.32, 0.56), Props.TRUNK.darkened(0.12), false, "bark"])
	for s: float in [-1.0, 1.0]:
		b.append([Vector3(0.95 * s, 2.7, 0), Vector3(1.3, 0.36, 0.40), Props.TRUNK.darkened(0.12), false, "wood"])
	var of := [[Vector3(-1.45, 3.7, 0.55), [Color(0.86, 0.38, 0.52), Color(1.0, 0.60, 0.74), Color(1.0, 0.82, 0.88)]], [Vector3(-0.55, 5.0, -0.5), [Color(0.16, 0.42, 0.12), Color(0.32, 0.62, 0.14), Color(0.60, 0.80, 0.22)]], [Vector3(1.0, 4.7, 0.2), [Color(0.72, 0.22, 0.06), Color(0.96, 0.46, 0.08), Color(1.0, 0.74, 0.20)]], [Vector3(1.85, 3.4, 0.6), [Color(0.62, 0.74, 0.92), Color(0.86, 0.93, 1.0), Color(1.0, 1.0, 1.0)]]]
	for q: Array in of:
		b.append_array(Props.heap(r, q[0], Vector3(2.5, 1.9, 2.3), 7, 17, Array(q[1], TYPE_COLOR, "", null)))
	var n := Vox.node(b, 0.04, Props.foliage(0.010, 2.4))
	n.set_meta("all_year", true)
	return n


func _plant_tree() -> void:
	var n := year_tree()
	n.position = TREE
	n.scale = Vector3.ONE * 0.56
	add_child(n)
	var trunk := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s_ := BoxShape3D.new()
	s_.size = Vector3(0.7, 2.6, 0.7)
	c.shape = s_
	c.position = TREE + Vector3(0, 1.3, 0)
	trunk.add_child(c)
	add_child(trunk)


func _land() -> void:
	var t := terrain
	finish_ground(-8, 8, "grass")
	var r := RandomNumberGenerator.new()
	r.seed = 1412
	for x in range(-8, 116):
		for z in range(-15, -8):
			t.put(x, z, 2 + int((-8 - z) * 0.7) + r.randi_range(0, 1) + (1 if (x / 6) % 3 == 0 else 0), "grass")
	for x in range(-8, 0):
		for z in range(-8, 8):
			t.put(x, z, 1 if x >= -2 else 3 + mini(-3 - x, 3) + r.randi_range(0, 1), "grass")
	for x in range(-2, 105):
		t.put(x, 8, 2, "stone")
	barrier(-3, 7.95, 116, 8.2)
	t.build()
	year.learn(t._plain)
	year.water = t.add_water(Rect2(-40, -30, 208, 70), Vector3(0.10, 0, 0.05)).material_override
	lanterns([Vector3(1.4, 1, -6.6), Vector3(31.6, 1, 6.8), Vector3(37.0, 1, 6.8), Vector3(66.6, 1, -6.6), Vector3(72.0, 1, 6.8), Vector3(101.6, 1, -7.0)])
	trees([[3.0, -10.4, 1.1], [11.0, -10.2], [19.0, -10.5, 1.15], [27.0, -10.2], [36.0, -10.4, 1.1], [45.0, -10.2], [53.0, -10.5, 1.2], [62.0, -10.2], [71.0, -10.4, 1.1], [80.0, -10.2, 1.15], [89.0, -10.4], [98.0, -10.2, 1.1]])
	_plant_tree()
	Camp.decorate(self, t, Rect2(0, -8, 115, 16), 0.28, 73, func(x: float, z: float):
		if busy(x, z) or z > 7.0 or x > 103.0 and absf(z) < 3.6 or Vector2(x - TREE.x, z - TREE.z).length() < 2.0:
			return true
		for q: Array in rooms:
			var d: float = x - q[0]
			if d >= LAKE - 0.5 and d < LAKE + YearField.WIDE + 0.5 and z < YearField.FRONT + 0.5: # on the islands everybody needs room
				return true
			if d > 0.0 and d < 34.0 and (absf(z) < 3.4 and (d < LAKE + 0.5 or d > 28.0) or z > 5.0 and z < 7.5 and d > 3.0 and d < 31.0):
				return true
		return false)
