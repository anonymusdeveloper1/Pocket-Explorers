class_name ValveLock
extends Node3D
## The canal where Valvejaw lives: a pool on each side and a lock between them. The lock has two doors
## that fall like an axe, a front of glass towards the land, and a big pipe whose valve wheel is
## missing. It stands at fixed places of the world and only shows what it is told: `door`, `front`,
## `water`, `swimmer`, `row` ... Valvejaw decides what happens.

const WATER := 0.45 ## how high it stands in the pools; the land is at 1
const FULL := 2.45 ## and in the lock, when it bursts
const WEST := 103
const EAST := 133
const DOORS := [112.0, 124.0]
const MID := 118.0
const POOL_Z := -11 ## the pools reach back to here
const LOCK_Z := -8 ## and the lock to here
const EDGE := -2.0 ## where the land begins
const RISE := 2.75 ## so far a door goes up
const SILL := 1.36 ## top of the wall below the glass
const VALVE := Vector3(118.0, 3.75, -7.35) ## the axle without a wheel
const FALLS := [107.4, 128.6]
const COPPER := Color(0.82, 0.45, 0.28)
const COPPER_D := Color(0.56, 0.29, 0.19)
const TILE := Color(0.90, 0.93, 0.95)
const STEEL := Color(0.30, 0.38, 0.47)
const MARK := {"orange": 0, "coral": 3} ## a square and a diamond: colour alone is not enough
const BURN := {"orange": Color(0.80, 0.33, 0.0), "coral": Color(0.76, 0.21, 0.20)} ## the same colours as light
const DARK := Color(0.13, 0.10, 0.17)

var level: Level
var surge: Surge
var _doors: Array[Node3D] = []
var _bodies: Array[CollisionShape3D] = [] ## of both doors and the glass
var _chains: Array[Node3D] = []
var _front: Node3D
var _cracks: Array[Node3D] = []
var _waters: Array[MeshInstance3D] = [] ## west pool, lock, east pool
var _face: MeshInstance3D ## the water behind the glass
var _crest: MeshInstance3D
var _jets: Array[CPUParticles3D] = []
var _spout: MeshInstance3D
var _spout_left := 0.0
var _falls: Array[Node3D] = []
var _mists: Array[CPUParticles3D] = []
var _signs := {} ## [door, who, lit] -> node
var _lamps: Array = [] ## the row in the wall: [dark, lit]
var _row := [] ## what it was built for
var _joy: Array[Node3D] = []
var _hoops: Array[Node3D] = []
var _bubbles: CPUParticles3D


# --- The ground ------------------------------------------------------------------------------------

## Is this part of the canal?
static func has(x: float, z: float) -> bool:
	return x >= WEST and x < EAST and z < EDGE and z >= (LOCK_Z if x >= DOORS[0] and x < DOORS[1] else POOL_Z)


## Digs the canal into the ground; below the water lie pale tiles.
static func dig(t: Terrain) -> void:
	for x in range(WEST, EAST):
		for z in range(POOL_Z, int(EDGE)):
			if has(x, z):
				t.put(x, z, -2, "frost")
			else: # the block behind the lock
				t.put(x, z, 4, "stone")


## One who fell in comes back before the water closes over the head.
static func fall_line(p: Vector3) -> Variant: return WATER - 0.62 if has(p.x, p.z) else null


## The river all around leaves a hole for the canal, which has water of its own.
static func river(t: Terrain, all: Rect2, flow: Vector3) -> void:
	var hole := Rect2(WEST, POOL_Z, EAST - WEST, EDGE - POOL_Z)
	t.add_water(Rect2(all.position, Vector2(hole.position.x - all.position.x, all.size.y)), flow)
	t.add_water(Rect2(hole.end.x, all.position.y, all.end.x - hole.end.x, all.size.y), flow)
	t.add_water(Rect2(hole.position.x, hole.end.y, hole.size.x, all.end.y - hole.end.y), flow)
	t.add_water(Rect2(hole.position.x, all.position.y, hole.size.x, hole.position.y - all.position.y), flow)


# --- What it shows ---------------------------------------------------------------------------------

## u: 0 the door is up, 1 it is down
func door(i: int, u: float) -> void:
	_doors[i].position.y = RISE * (1.0 - u)
	var long := maxf(RISE * u, 0.05)
	_chains[i].scale.y = long
	_chains[i].visible = u > 0.02


## u: 1 the glass stands, 0 it has sunk into the wall
func front(u: float) -> void:
	_front.position.y = -1.75 * (1.0 - u)
	_front.visible = u > 0.02


## How high the water stands in the lock, how wild it is, and how full (0 to 1).
func water(high: float, rough: float, full: float) -> void:
	_waters[1].position.y = high
	var m: ShaderMaterial = _waters[1].material_override
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("full", full)
	var tall := high - 1.0
	_face.visible = tall > 0.05 and _front.visible
	_crest.visible = _face.visible
	if _face.visible:
		_face.scale.y = tall
		_face.position.y = 1.0 + tall * 0.5
		_crest.position.y = high - 0.03 + sin(Time.get_ticks_msec() * 0.011) * 0.03 * rough
	for i in _cracks.size():
		_cracks[i].visible = i < creaks(full)
	for i in _jets.size():
		_jets[i].emitting = _front.visible and full > 0.50 + i * 0.14
		_jets[i].position.y = lerpf(SILL + 0.1, high - 0.2, 0.3 + 0.2 * i)


## So many cracks are in the glass when it is so full.
func creaks(full: float) -> int: return int(full > 0.55) + int(full > 0.71) + int(full > 0.87)


## He swims in it: points from the nose to the tip of the tail as x, z, half width.
func swimmer(points: PackedVector3Array, seen: float, haste: float) -> void:
	for w in _waters:
		var m: ShaderMaterial = w.material_override
		m.set_shader_parameter("body", points)
		m.set_shader_parameter("seen", seen)
		m.set_shader_parameter("haste", haste)


## A stroke of a pump: water shoots out of the big pipe into the lock.
func gush() -> void:
	_spout_left = 0.55
	Fx.burst(level, Vector3(MID, _waters[1].position.y + 0.1, -7.0), {"size": 0.24, "amount": 24, "life": 0.7, "speed": 4.6, "spread": 55.0, "gravity": -12.0, "box": Vector3(0.7, 0.05, 0.2), "colors": [Color(0.92, 1.0, 1.0), Color(0.40, 0.85, 0.97)]})


## The sign at a door says whose it is.
func owner_(i: int, who: String, lit: bool) -> void:
	for q: Array in _signs:
		if q[0] == i:
			(_signs[q] as Node3D).visible = q[1] == who and q[2] == lit


## The row of lamps in the wall: one for every stroke, each on the side and in the colour of whoever
## pumps it. They burn from both ends towards the middle.
func row(n: int, west: String, first: String) -> void:
	if _row == [n, west, first]:
		return
	_row = [n, west, first]
	for l: Array in _lamps:
		for q: Node3D in l:
			q.queue_free()
	_lamps.clear()
	var half := ceili(n / 2.0)
	var w := minf(5.2 / half, 1.35)
	for j in n:
		var who := first if j % 2 == 0 else ("coral" if first == "orange" else "orange")
		var side := -1.0 if who == west else 1.0
		var pair := []
		for lit: bool in [false, true]:
			var q := Vox.node(plate(who, lit, w - 0.16, 0.44), 0.0)
			q.position = Vector3(MID + side * (5.45 - (j / 2 + 0.5) * w), 1.27, -1.60)
			q.rotation.x = -0.72
			q.visible = not lit
			add_child(q)
			pair.append(q)
		_lamps.append(pair)


## k: so many burn. The next one blinks when `t` says so (seconds, below 0: nobody pumps now).
func burn(k: int, t: float) -> void:
	for j in _lamps.size():
		var on := j < k or j == k and t >= 0.0 and fmod(t, 0.46) < 0.25
		(_lamps[j][0] as Node3D).visible = not on
		(_lamps[j][1] as Node3D).visible = on


## Two arches of light slide from the doors to him: as long as they move, he is wholly inside.
## u: 0 to 1, below 0 there are none; from, to: his tail and his nose
func hoops(u: float, from: float, to: float, t: float) -> void:
	for i in 2:
		var h := _hoops[i]
		h.visible = u >= 0.0
		if h.visible:
			h.position.x = lerpf(DOORS[i] + (0.62 if i == 0 else -0.62), minf(from, to) - 0.35 if i == 0 else maxf(from, to) + 0.35, u)
			h.scale = Vector3(1, 1.0 + 0.03 * sin(t * 24.0), 1)


## u: 1 the falls run, 0 the valve is shut and they have stopped
func falls(u: float) -> void:
	for i in 2:
		_falls[i].visible = u > 0.02
		_falls[i].scale.x = maxf(u, 0.02)
		_mists[i].emitting = u > 0.5


## All lamps along the canal burn.
func joy(on: bool, instant := false) -> void:
	for n in _joy:
		(n.get_child(0) as Node3D).visible = not on
		(n.get_child(1) as Node3D).visible = on
		if on and not instant:
			StormFx.glare(level, n.global_position + Vector3(0, 0, 0.6), Color(1.0, 0.86, 0.5), 2.0, 5.0, 0.6)


func bubbles(at: Vector3, on: bool) -> void:
	_bubbles.emitting = on
	_bubbles.global_position = at


## The glass bursts: splinters, spray, and the wave runs over the land.
func burst() -> void:
	var cols := [Color(0.90, 1.0, 1.0), Color(0.62, 0.92, 1.0), Color(0.30, 0.75, 0.95)]
	var way := range(80).map(func(_i): return [Vector3(randf_range(-5.4, 5.4), randf_range(-0.4, 0.8), 0), Vector3(randf_range(-2.4, 2.4), randf_range(2.0, 6.5), randf_range(4.0, 10.0)), randf_range(-9.0, 9.0)])
	StormFx.swarm(level, Vector3(MID, 1.8, -2.1), 80, 0.30, cols, 1.15, func(i: int, t: float) -> Transform3D:
		var q: Array = way[i]
		var s := t * 1.15
		var at: Vector3 = q[0] + q[1] * s - Vector3(0, 9.0 * s * s, 0)
		at.y = maxf(at.y, -0.72)
		return Transform3D(Basis(Vector3(1, 0.4, 0.2).normalized(), q[2] * s).scaled(Vector3(1.0, 1.0, 0.35) * (1.0 - t * t)), at))
	for i in 5:
		Fx.burst(level, Vector3(MID - 4.4 + i * 2.2, 1.6, -2.0), {"size": 0.30, "amount": 26, "life": 1.1, "speed": 9.0, "spread": 34.0, "dir": Vector3(0, 0.75, 0.9), "gravity": -14.0, "box": Vector3(1.0, 0.6, 0.1), "colors": [Color(0.95, 1.0, 1.0), Color(0.45, 0.85, 0.98)]})
	surge.go()


func _process(delta: float) -> void:
	_spout_left = maxf(_spout_left - delta, 0.0)
	_spout.visible = _spout_left > 0.0
	if _spout.visible:
		var high := _waters[1].position.y
		var tall := 3.05 - high
		_spout.scale = Vector3(0.75 + 0.35 * sin(minf(_spout_left / 0.55, 1.0) * PI), tall / 3.0, 1)
		_spout.position.y = high + tall * 0.5


## The doors and the glass are solid, for whoever wants to know what goes through what.
func _physics_process(_delta: float) -> void:
	for i in 2:
		_bodies[i].position.y = _doors[i].position.y + 1.1
	_bodies[2].position.y = _front.position.y + 2.05
	_bodies[2].disabled = _front.position.y < -1.2


# --- Building ------------------------------------------------------------------------------------------

## A small plate in the colour of an explorer with its sign: dark, or burning.
static func plate(who: String, lit: bool, wide: float, tall: float) -> Array:
	var b := [[Vector3.ZERO, Vector3(wide, tall, 0.12), BURN[who] if lit else Color(0.25, 0.27, 0.33), lit]]
	var s := minf(wide, tall) * 0.74
	var ink: Color = DARK if lit else (Props.who_color(who) as Color).darkened(0.35)
	if who == "coral" and lit: # her colour is close to red, so hers have a white middle
		b.append([Vector3(0, 0, 0.05), Vector3(minf(wide * 0.8, s * 1.35), tall * 0.86, 0.06), Color(1.0, 0.96, 0.94)])
		ink = BURN.coral
	for q: Array in Glyphs.boxes(MARK[who], Vector3(0, 0, 0.10), s if who == "coral" else s * 0.72, 0.06, false):
		b.append([q[0], q[1], ink])
	return b


## A big arrow that points down.
static func arrow(who: String) -> Node3D:
	var c: Color = BURN[who]
	var b := [[Vector3(0, 0.62, 0), Vector3(0.34, 0.60, 0.26), c, true]]
	for i in 4:
		b.append([Vector3(0, 0.30 - i * 0.16, 0), Vector3(1.04 - i * 0.28, 0.17, 0.26), c, true])
	if who == "coral":
		b.append([Vector3(0, 0.62, 0.08), Vector3(0.16, 0.60, 0.16), Color(1, 1, 1), true])
		b.append([Vector3(0, 0.26, 0.08), Vector3(0.46, 0.16, 0.16), Color(1, 1, 1), true])
		b.append([Vector3(0, 0.10, 0.08), Vector3(0.22, 0.16, 0.16), Color(1, 1, 1), true])
	return Vox.node(b, 0.0)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_walls()
	for i in 2:
		_portal(i)
	_glass()
	_pipe()
	_water()
	surge = Surge.new()
	add_child(surge)
	for i in 2:
		var h := Node3D.new()
		var c := Color(0.55, 0.95, 1.0)
		h.add_child(Vox.node([[Vector3(0, 1.75, -2.45), Vector3(0.16, 2.6, 0.16), c, true], [Vector3(0, 1.75, -7.7), Vector3(0.16, 2.6, 0.16), c, true], [Vector3(0, 3.05, -5.07), Vector3(0.16, 0.16, 5.4), c, true], [Vector3(0, 0.50, -5.07), Vector3(0.22, 0.10, 5.4), c, true]], 0.0))
		var r := Props.sun_ray(Vector2(5.2, 2.6), 0.55, c)
		r.rotation = Vector3(0, PI * 0.5, 0)
		r.position = Vector3(0, 1.75, -5.07)
		h.add_child(r)
		h.visible = false
		add_child(h)
		_hoops.append(h)
	_bubbles = Fx.emitter({"size": 0.20, "once": false, "amount": 26, "life": 0.7, "speed": 1.4, "spread": 40.0, "gravity": 1.2, "box": Vector3(0.7, 0.02, 0.7), "colors": [Color(0.95, 1.0, 1.0), Color(0.60, 0.92, 1.0)]})
	_bubbles.emitting = false
	add_child(_bubbles)
	falls(1.0)
	joy(false, true)


func _walls() -> void:
	var b := []
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for x in range(WEST, EAST): # the edge of the land, in pale stone
		b.append([Vector3(x + 0.5, 1.03, EDGE + 0.27), Vector3(0.98, 0.12, 0.60), Props.CREAM.darkened(0.04 + r.randf() * 0.10)])
	for z in range(POOL_Z, int(EDGE)):
		for x: float in [WEST - 0.27, EAST + 0.27]:
			if z >= -8:
				b.append([Vector3(x, 1.03, z + 0.5), Vector3(0.60, 0.12, 0.98), Props.CREAM.darkened(0.04 + r.randf() * 0.10)])
	for x in range(int(DOORS[0]), int(DOORS[1])): # tiles on the wall behind the lock
		for y in 6:
			var c := TILE.darkened(r.randf() * 0.06)
			if y == 4:
				c = Color(0.36, 0.72, 0.86).darkened(r.randf() * 0.08)
			b.append([Vector3(x + 0.5, y - 1.5, LOCK_Z + 0.06), Vector3(0.96, 0.96, 0.12), c])
	b.append([Vector3(MID, 4.08, LOCK_Z + 0.05), Vector3(12.0, 0.20, 0.36), Props.CREAM])
	b.append([Vector3(MID, (1.0 + SILL) * 0.5, -1.84), Vector3(11.3, SILL - 1.0, 0.42), STEEL.darkened(0.25)]) # the sill with the lamps
	b.append([Vector3(MID, SILL + 0.02, -2.02), Vector3(11.4, 0.10, 0.20), Props.GOLD])
	b.append([Vector3(MID, 1.06, -1.40), Vector3(11.4, 0.10, 0.10), Props.GOLD])
	add_child(Vox.node(b, 0.0))
	var solid := StaticBody3D.new()
	solid.collision_layer = Level.THIN
	add_child(solid)
	for q: Array in [[Vector3(MID, 1.18, -1.75), Vector3(11.3, 0.36, 0.60)], [Vector3(DOORS[0], 3.4, -1.62), Vector3(0.9, 5.0, 0.66)], [Vector3(DOORS[1], 3.4, -1.62), Vector3(0.9, 5.0, 0.66)], [Vector3(DOORS[0], 2.3, -8.35), Vector3(0.9, 7.0, 0.66)], [Vector3(DOORS[1], 2.3, -8.35), Vector3(0.9, 7.0, 0.66)]]:
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = q[1]
		c.shape = s
		c.position = q[0]
		solid.add_child(c)
	for x: float in [104.2, 107.2, 114.9, 121.1, 128.8, 131.8]: # lamps on the edge that only burn when all is well again
		var n := Node3D.new()
		n.position = Vector3(x, 1.0, -1.72) if x < 112.0 or x > 124.0 else Vector3(x, 4.10, LOCK_Z + 0.05)
		var foot := [[Vector3(0, 0.13, 0), Vector3(0.36, 0.10, 0.36), Props.GOLD], [Vector3(0, 0.66, 0), Vector3(0.40, 0.10, 0.40), Props.GOLD]]
		n.add_child(Vox.node(foot + [[Vector3(0, 0.40, 0), Vector3(0.28, 0.44, 0.28), Color(0.30, 0.36, 0.42)]], 0.02))
		n.add_child(Vox.node(foot + [[Vector3(0, 0.40, 0), Vector3(0.28, 0.44, 0.28), Color(1.0, 0.84, 0.45), true]], 0.02))
		add_child(n)
		_joy.append(n)


## A gate over the canal, and in it the door that falls.
func _portal(i: int) -> void:
	var x: float = DOORS[i]
	var s := Color(0.62, 0.60, 0.68)
	var b := []
	for z: float in [-1.62, -8.35]:
		for k in 6:
			b.append([Vector3(x, 1.42 + k * 0.80 if z > -3.0 else -0.6 + k * 1.14, z), Vector3(0.92, 0.78 if z > -3.0 else 1.12, 0.70), s.darkened(0.05 * (k % 2) + 0.02)])
	b.append([Vector3(x, 5.86, -5.0), Vector3(1.10, 0.46, 7.7), Props.GOLD.darkened(0.12)])
	b.append([Vector3(x, 5.56, -5.0), Vector3(0.70, 0.16, 5.9), Props.GREY_D])
	for z: float in [-3.2, -6.8]:
		b.append([Vector3(x, 6.16, z), Vector3(0.80, 0.24, 0.62), STEEL])
	add_child(Vox.node(b, 0.03))
	var d := Node3D.new()
	d.position.x = x
	var c := []
	for k in 5: # heavy planks with bolts
		var y := -0.14 + k * 0.62
		c.append([Vector3(0, y, -5.0), Vector3(0.46, 0.58, 5.75), [Color(0.24, 0.55, 0.62), Color(0.28, 0.62, 0.68)][k % 2]])
		for z: float in [-2.6, -4.2, -5.8, -7.4]:
			c.append([Vector3(0, y, z), Vector3(0.58, 0.20, 0.20), Props.GOLD])
	c.append([Vector3(0, -0.50, -5.0), Vector3(0.52, 0.16, 5.75), Props.GREY_D])
	c.append([Vector3(0, 2.62, -5.0), Vector3(0.56, 0.18, 5.75), Props.GOLD])
	d.add_child(Vox.node(c, 0.02))
	add_child(d)
	_doors.append(d)
	var chain := Node3D.new()
	chain.position = Vector3(x, 5.46, 0)
	var q := []
	for z: float in [-3.2, -6.8]:
		q.append([Vector3(0, -0.5, z), Vector3(0.12, 1.0, 0.12), Props.GREY])
	chain.add_child(Vox.node(q, 0.0))
	add_child(chain)
	_chains.append(chain)
	var body := StaticBody3D.new()
	body.collision_layer = Level.THIN
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.40, 3.1, 5.6)
	shape.shape = box
	shape.position = Vector3(x, RISE + 1.1, -5.0)
	body.add_child(shape)
	add_child(body)
	_bodies.append(shape)
	for who: String in ["orange", "coral"]: # whose door it is
		for lit: bool in [false, true]:
			var n := Vox.node(plate(who, lit, 0.98, 0.98), 0.0)
			n.position = Vector3(x, 3.35, -1.20)
			n.visible = false
			add_child(n)
			_signs[[i, who, lit]] = n


func _glass() -> void:
	_front = Node3D.new()
	add_child(_front)
	var b := []
	for i in 6:
		b.append([Vector3(112.6 + i * 2.16, 2.05, -2.14), Vector3(0.12, 1.36, 0.14), Props.GOLD])
	b.append([Vector3(MID, 2.75, -2.14), Vector3(10.9, 0.06, 0.12), Color(0.80, 0.95, 1.0)])
	_front.add_child(Vox.node(b, 0.0))
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.70, 0.95, 1.0, 0.13)
	m.roughness = 0.1
	m.metallic_specular = 0.8
	_front.add_child(Vox.node([[Vector3(MID, 2.05, -2.14), Vector3(10.8, 1.36, 0.05), Color.WHITE]], 0.0, m))
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.albedo_color = Color(1, 1, 1, 0.22)
	var g := []
	for i in 5:
		for k in 4: # a streak of light on every pane
			g.append([Vector3(113.2 + i * 2.16 + k * 0.12, 1.78 + k * 0.22, -2.10), Vector3(0.12, 0.22, 0.02), Color.WHITE])
	_front.add_child(Vox.node(g, 0.0, shine))
	for q: Array in [[116.0, 1.9, 1.0], [120.4, 2.15, -1.0], [113.9, 2.2, 1.0]]: # cracks, one after the other
		var c := []
		var x := 0.0
		var y := 0.0
		for k in 7:
			c.append([Vector3(x, y, 0), Vector3(0.24, 0.06, 0.03) if k % 2 else Vector3(0.06, 0.22, 0.03), Color(1, 1, 1), true])
			x += 0.12 * q[2]
			y += 0.09 if k % 3 else -0.16
		var n := Vox.node(c, 0.0)
		n.position = Vector3(q[0], q[1], -2.08)
		n.visible = false
		_front.add_child(n)
		_cracks.append(n)
	var body := StaticBody3D.new()
	body.collision_layer = Level.THIN
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10.9, 1.4, 0.12)
	shape.shape = box
	shape.position = Vector3(MID, 2.05, -2.14)
	body.add_child(shape)
	add_child(body)
	_bodies.append(shape)
	for i in 3: # it leaks before it bursts
		var j := Fx.emitter({"size": 0.13, "once": false, "amount": 20, "life": 0.55, "speed": 5.0, "spread": 7.0, "dir": Vector3(0.1, 0.25, 1), "gravity": -11.0, "colors": [Color(0.95, 1.0, 1.0), Color(0.50, 0.88, 1.0)]})
		j.position = Vector3([116.2, 120.5, 114.1][i], 1.9, -2.0)
		j.emitting = false
		add_child(j)
		_jets.append(j)


## The main pipe on the wall. Its valve has lost the wheel, so it can't be shut.
func _pipe() -> void:
	var b := []
	b.append([Vector3(MID, VALVE.y, -7.72), Vector3(9.4, 0.66, 0.46), COPPER])
	b.append([Vector3(MID, VALVE.y, -7.72), Vector3(9.4, 0.42, 0.62), COPPER.lightened(0.08)])
	for x: float in [113.6, 115.5, 120.5, 122.4]:
		b.append([Vector3(x, VALVE.y, -7.70), Vector3(0.26, 0.92, 0.78), COPPER_D])
	b.append([VALVE - Vector3(0, 0, 0.22), Vector3(1.30, 1.30, 0.50), COPPER_D]) # the valve
	b.append([VALVE - Vector3(0, 0, 0.02), Vector3(0.96, 0.96, 0.22), COPPER])
	b.append([VALVE + Vector3(0, 0, 0.14), Vector3(0.26, 0.26, 0.40), Props.GREY]) # its axle, bare
	for k in 10: # where the wheel belongs: only its trace is left
		var a := TAU * k / 10.0
		b.append([VALVE + Vector3(cos(a) * 0.78, sin(a) * 0.78, 0.06), Vector3(0.14, 0.14, 0.05), Color(1.0, 0.86, 0.45).darkened(0.25)])
	b.append([Vector3(MID, 2.92, -7.62), Vector3(1.60, 0.52, 0.66), COPPER_D]) # the mouth over the lock
	b.append([Vector3(MID, 2.72, -7.50), Vector3(1.20, 0.30, 0.60), Color(0.10, 0.12, 0.18)])
	for x: float in FALLS: # the two broken ends over the pools
		b.append([Vector3(x, 4.05, POOL_Z + 0.35), Vector3(3.3, 1.30, 0.9), COPPER_D])
		b.append([Vector3(x, 4.05, POOL_Z + 0.70), Vector3(2.9, 0.96, 0.9), COPPER])
		b.append([Vector3(x, 3.92, POOL_Z + 1.06), Vector3(2.5, 0.60, 0.24), Color(0.10, 0.12, 0.18)])
		for k: float in [-1.7, 1.7]:
			b.append([Vector3(x + k, 4.05, POOL_Z + 0.5), Vector3(0.24, 1.7, 1.2), COPPER_D.darkened(0.15)])
	add_child(Vox.node(b, 0.03))
	for x: float in FALLS:
		var w := Props.waterfall(2.4, 3.7)
		w.position = Vector3(x, 2.15, POOL_Z + 1.24)
		add_child(w)
		_falls.append(w)
		var m := Fx.mist(2.4)
		m.position = Vector3(x, 0.55, POOL_Z + 1.5)
		add_child(m)
		_mists.append(m)
	_spout = Props.waterfall(1.15, 3.0)
	_spout.position = Vector3(MID, 1.5, -7.28)
	_spout.visible = false
	add_child(_spout)


func _water() -> void:
	for q: Array in [[WEST, DOORS[0], POOL_Z], [DOORS[0], DOORS[1], LOCK_Z], [DOORS[1], EAST, POOL_Z]]:
		var size := Vector2(q[1] - q[0], EDGE - q[2])
		var p := PlaneMesh.new()
		p.size = size
		p.subdivide_width = int(size.x * 2.0)
		p.subdivide_depth = int(size.y * 2.0)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/canal.gdshader")
		m.set_shader_parameter("pool", Vector4(q[0] - (9.0 if q[0] in DOORS else 0.0), q[2], q[1] + (9.0 if q[1] in DOORS else 0.0), EDGE)) # no foam where it goes on under a door
		var n := MeshInstance3D.new()
		n.mesh = p
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.position = Vector3((q[0] + q[1]) * 0.5, WATER, (q[2] + EDGE) * 0.5)
		n.set_meta("soft", true)
		add_child(n)
		_waters.append(n)
	var quad := QuadMesh.new()
	quad.size = Vector2(11.2, 1.0)
	var f := StandardMaterial3D.new()
	f.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	f.albedo_color = Color(0.08, 0.60, 0.84, 0.46)
	f.emission_enabled = true
	f.emission = Color(0.05, 0.40, 0.62)
	f.emission_energy_multiplier = 0.45
	f.roughness = 0.2
	_face = MeshInstance3D.new()
	_face.mesh = quad
	_face.material_override = f
	_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_face.position = Vector3(MID, 1.0, -2.22)
	add_child(_face)
	_crest = Vox.node([[Vector3.ZERO, Vector3(11.2, 0.10, 0.06), Color(0.92, 1.0, 1.0), true]], 0.0)
	_crest.position = Vector3(MID, 1.0, -2.20)
	add_child(_crest)


## The wave that runs from the burst glass over the land, a carpet of blocks: first the crest, then a
## film of water that dries up.
class Surge extends Node3D:
	const U := 0.56
	const COLS := 27
	const ROWS := 16
	const TIME := 3.4
	var _mm := MultiMesh.new()
	var _t := 99.0
	var _rnd := PackedFloat32Array()

	func _init() -> void:
		var box := BoxMesh.new()
		box.size = Vector3(U * 0.98, 1.0, U * 0.98)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/surge.gdshader")
		box.material = mat
		_mm.transform_format = MultiMesh.TRANSFORM_3D
		_mm.use_colors = true
		_mm.mesh = box
		_mm.instance_count = COLS * ROWS
		_mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = _mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(MID - 9, 0, -3), Vector3(18, 4, 12))
		n.set_meta("soft", true)
		add_child(n)
		for i in COLS * ROWS:
			_rnd.append(randf())
		visible = false

	func go() -> void:
		_t = 0.0
		visible = true

	func stop() -> void:
		_t = 99.0
		visible = false

	func _process(delta: float) -> void:
		if not visible:
			return
		_t += delta
		if _t > TIME:
			visible = false
			return
		var front := 9.6 * (1.0 - pow(1.0 - minf(_t / 1.45, 1.0), 1.7)) # how far it has come
		var high := 2.3 * pow(1.0 - minf(_t / 1.50, 1.0), 0.7)
		var n := 0
		for r in ROWS:
			var z := (r + 0.5) * U
			if z > front:
				break
			var wide := 0.80 + 0.20 * clampf(z / 3.0, 0.0, 1.0)
			for c in COLS:
				var side := absf(c - (COLS - 1) * 0.5) / (COLS * 0.5)
				var q := _rnd[r * COLS + c]
				if side > wide - q * 0.10:
					continue
				var behind := front - z - side * side * 1.6 - q * 0.35
				if behind < 0.0:
					continue
				var crest := exp(-behind * 0.95) * high * (0.75 + q * 0.5)
				var film := 0.11 * clampf(2.0 - _t * 0.62 - q * 0.9 - side * 0.3, 0.0, 1.0)
				var tall := maxf(crest, film)
				if tall < 0.015:
					continue
				var foam := clampf(crest * 0.42 + (0.22 if behind < 0.6 else 0.0), 0.0, 1.0) # so much of it is white, from the top
				_mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(1.0, tall, 1.0)), Vector3(MID + (c - (COLS - 1) * 0.5) * U, 1.0 + tall * 0.5, EDGE + 0.6 + z)))
				_mm.set_instance_color(n, Color(Color(0.06, 0.50, 0.86).lerp(Color(0.45, 0.88, 0.98), clampf(q * 0.55 + crest * 0.2, 0.0, 1.0)), foam))
				n += 1
		_mm.visible_instance_count = n
