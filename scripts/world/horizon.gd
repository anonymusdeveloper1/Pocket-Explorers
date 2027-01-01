class_name Horizon
extends Node3D
## What lies around a world, so that nobody sees where the water ends: the sea runs on and fades into the sky, and
## islands stand on it that fit the world. Under a world in the sky lies a layer of clouds instead. It is only to be
## looked at: nothing here is solid, nobody gets there, and chance is its own, so puzzles stay as they are.
## It hangs below the terrain, where nothing that looks for scenery (Level._solidify, SeeThrough) finds it.

const SIGHT := 320.0 ## so far the camera sees
const DOME := 250.0 ## radius of the skies that bosses bring along: behind the islands, and still in sight
const SEA := 480.0 ## so far the sea goes beyond the world
const NEAR := 24.0 ## metres between the world and the first island...
const FRONT := 36.0 ## ...on the side where the camera stands
const FAR := 118.0
const APART := 5.0 ## between two islands: where they ran through each other, their blocks would flicker
const BLUE := Color(0.46, 0.75, 0.97) ## the horizon of a world in the sky

## what it is made of (top, body), the colours of both, what grows on it, and the foam around it
const LOOKS := {
	"green": ["grass", "wall", Color(0.59, 0.72, 0.20), Color(0.55, 0.50, 0.60), "tree", Color(0.86, 0.96, 1.0)],
	"harbour": ["grass", "wall", Color(0.59, 0.72, 0.20), Color(0.55, 0.50, 0.60), "house", Color(0.86, 0.96, 1.0)],
	"forest": ["grass", "wall", Color(0.36, 0.60, 0.20), Color(0.46, 0.36, 0.28), "giant_tree", Color(0.88, 0.98, 0.94)],
	"alpine": ["grass", "rock", Color(0.52, 0.66, 0.24), Color(0.55, 0.49, 0.56), "pine", Color(0.88, 0.96, 1.0)],
	"snow": ["snow", "rock", Color(0.92, 0.96, 1.0), Color(0.50, 0.56, 0.74), "pine", Color(0.84, 0.92, 1.0)],
	"glow": ["moss", "wall", Color(0.16, 0.44, 0.42), Color(0.36, 0.24, 0.52), "mushroom", Color(0.56, 0.60, 0.86)],
	"ruin": ["moss", "ruin", Color(0.50, 0.54, 0.24), Color(0.56, 0.50, 0.46), "ruin", Color(1.0, 0.88, 0.80)],
	"none": []}
## half the width in blocks, size of a block, height; the first three stand in front, the last two are mountains
const SIZES := [[2, 2.0, 3.0], [3, 2.0, 5.0], [4, 2.0, 8.0], [5, 2.0, 12.0], [5, 3.0, 24.0], [6, 3.0, 32.0]]

var _mats: Array[ShaderMaterial] = []
var _env: Environment
var _haze: Color
var _boats: Array[Node3D] = []
var _t := 0.0


## The sea and its islands. look: one of LOOKS. Call it after the water is made and has its colours.
static func add(to: Node3D, terrain: Terrain, look: String, seed_ := 1) -> Horizon:
	var h := Horizon.new()
	h.name = "Horizon"
	h._env = to.find_children("*", "WorldEnvironment", true, false)[0].environment
	terrain.add_child(h)
	h._meet_the_sky()
	h._sea(terrain)
	if look != "none":
		h._isles(terrain, LOOKS[look], seed_)
	if look == "harbour":
		h._fleet(terrain, seed_)
	h._tell(h._haze)
	return h


## For a world in the sky: a closed layer of clouds at this height. The sky is a deeper blue there, or whatever is golden
## would be lost in front of so much white.
static func add_clouds(to: Node3D, terrain: Terrain, y: float) -> Horizon:
	var h := Horizon.new()
	h.name = "Horizon"
	h._env = to.find_children("*", "WorldEnvironment", true, false)[0].environment
	terrain.add_child(h)
	(h._env.sky.sky_material as ProceduralSkyMaterial).sky_horizon_color = BLUE
	h._env.fog_light_color = BLUE
	h._meet_the_sky()
	h._clouds(_bounds(terrain, -99.0), y)
	h._tell(h._haze)
	return h


## A boss brings a sky of its own along: then the far haze takes its colour. k: how much of it is there.
static func mood(level: Level, colour: Color, k: float) -> void:
	var h := level.terrain.get_node_or_null("Horizon") as Horizon if level and level.terrain else null
	if h:
		h._tell(h._haze.lerp(colour, k))


## Below the horizon the sky has one colour only, the one in which the sea ends.
func _meet_the_sky() -> void:
	var sky := _env.sky.sky_material as ProceduralSkyMaterial
	_haze = sky.sky_horizon_color
	sky.ground_horizon_color = _haze
	sky.ground_bottom_color = _haze


func _tell(haze: Color) -> void:
	for m in _mats:
		m.set_shader_parameter("haze", haze)
		m.set_shader_parameter("mist", _env.fog_light_color)


func _mat(shader: Shader, veil: Vector3) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	_use(m, veil)
	return m


func _use(m: ShaderMaterial, veil: Vector3) -> void:
	m.set_shader_parameter("mist_range", Vector3(_env.fog_depth_begin, _env.fog_depth_end, _env.fog_density))
	m.set_shader_parameter("veil", veil)
	_mats.append(m)


## The ground of the world from above, without what lies under water.
static func _bounds(t: Terrain, above: float) -> Rect2:
	var r := Rect2()
	for k: Vector2i in t.cols:
		if t.cols[k][0] > above:
			r = Rect2(Vector2(k), Vector2.ONE) if r.size == Vector2.ZERO else r.merge(Rect2(Vector2(k), Vector2.ONE))
	return r


# --- The sea ---------------------------------------------------------------------------------

func _sea(t: Terrain) -> void:
	var like := t.sheets[0]
	var y := like.position.y
	var has := Rect2()
	for s in t.sheets:
		var size: Vector2 = (s.mesh as PlaneMesh).size
		var r := Rect2(Vector2(s.position.x, s.position.z) - size * 0.5, size)
		has = r if s == like else has.merge(r)
		s.material_override.shader = Terrain.SEA # keeps its colours
		_use(s.material_override, Vector3(45.0, 190.0, 1.0))
	var m := like.material_override.duplicate() as ShaderMaterial
	m.set_shader_parameter("shore", null)
	_mats.append(m)
	for r in _around(has, has.grow(SEA)):
		var p := PlaneMesh.new()
		p.size = r.size
		var n := MeshInstance3D.new()
		n.mesh = p
		n.material_override = m
		n.position = Vector3(r.get_center().x, y, r.get_center().y)
		_put(n)


## Four pieces that leave the middle free.
static func _around(hole: Rect2, all: Rect2) -> Array[Rect2]:
	return [
		Rect2(all.position, Vector2(hole.position.x - all.position.x, all.size.y)),
		Rect2(hole.end.x, all.position.y, all.end.x - hole.end.x, all.size.y),
		Rect2(hole.position.x, all.position.y, hole.size.x, hole.position.y - all.position.y),
		Rect2(hole.position.x, hole.end.y, hole.size.x, all.end.y - hole.end.y)]


func _put(n: GeometryInstance3D) -> void:
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.set_meta("soft", true)
	add_child(n)


# --- Islands ---------------------------------------------------------------------------------

func _isles(t: Terrain, look: Array, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var made: Array[Mesh] = []
	for s: Array in SIZES:
		made.append(Vox.mesh(_isle(r, s[0], s[1], s[2], look), 0.0))
	r.seed = 900 + seed_
	var paint := _mat(preload("res://shaders/voxel_far.gdshader"), Vector3(110.0, 310.0, 0.9))
	paint.set_shader_parameter("mist_range", Vector3(_env.fog_depth_begin, _env.fog_depth_end + 35.0, _env.fog_density * 0.82)) # a little clearer than the world itself
	paint.set_shader_parameter("blocks", Vox.BLOCKS)
	var y := t.sheets[0].position.y
	var world := _bounds(t, y)
	var field := world.grow(FAR)
	var at: Array[Vector3] = [] # the islands so far: x, z, half the width
	for i in 1500:
		var p := Vector2(r.randf_range(field.position.x, field.end.x), r.randf_range(field.position.y, field.end.y))
		var off := p.distance_to(p.clamp(world.position, world.end))
		var k := r.randi_range(0, 1) if off < 46.0 else r.randi_range(1, 3) if off < 76.0 else r.randi_range(3, 5)
		var s: Array = SIZES[k]
		var wide: float = (s[0] + 1.0) * s[1]
		if off < (FRONT if p.y > world.end.y else NEAR) + wide or off > FAR or at.any(func(o): return Vector2(o.x, o.y).distance_to(p) < o.z + wide + APART):
			continue
		at.append(Vector3(p.x, p.y, wide))
		var n := MeshInstance3D.new()
		n.mesh = made[k]
		n.material_override = paint
		n.position = Vector3(p.x, y, p.y)
		n.rotation.y = r.randi_range(0, 3) * PI * 0.5
		n.set_meta("isle", wide)
		_put(n)


## One island: columns of blocks with a cap. Sides that a neighbour hides are left out.
static func _isle(r: RandomNumberGenerator, wide: int, cell: float, high: float, look: Array) -> Array:
	var tall := {}
	for x in range(-wide, wide + 1):
		for z in range(-wide, wide + 1):
			var d := Vector2(x, z * 1.15).length() / (wide + 0.5)
			if d <= 1.0:
				tall[Vector2i(x, z)] = maxf(1.0, roundf((1.0 - pow(d, 1.5)) * high * r.randf_range(0.72, 1.0)))
	var b := []
	var snowy: bool = look[4] == "pine" and high > 10.0
	for c: Vector2i in tall:
		var h: float = tall[c]
		var at := Vector3(c.x * cell, 0, c.y * cell)
		var hid := Vox.BELOW
		for e: Array in [[Vector2i.LEFT, 1], [Vector2i.RIGHT, 2], [Vector2i.UP, 4], [Vector2i.DOWN, 8]]:
			if tall.get(c + e[0], 0.0) >= h:
				hid |= e[1]
		if hid & 15 < 15: # else all around is higher, one sees only the top
			b.append([at + Vector3(0, (h - 0.9 - 1.5) * 0.5, 0), Vector3(cell, h - 0.9 + 1.5, cell), (look[3] as Color).darkened(r.randf() * 0.10), false, look[1], 1.0, hid | 32])
		var white := snowy and h > high * 0.55
		b.append([at + Vector3(0, h - 0.45, 0), Vector3(cell, 0.9, cell), Color(0.94, 0.97, 1.0) if white else (look[2] as Color).lightened(r.randf() * 0.08), false, "snow" if white else look[0], 1.0, hid])
		if not [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].all(func(e): return tall.has(c + e)):
			b.append([at + Vector3(0, 0.04, 0), Vector3(cell + 1.0, 0.1, cell + 1.0), look[5], false, "plain", 1.0, Vox.BELOW])
	var spots := tall.keys().filter(func(c): return tall[c] > 1.0) if high < 20.0 else []
	var free: Array[Vector3] = []
	for i in [3, 4, 5, 6, 0, 0][SIZES.find([wide, cell, high])]:
		if spots.is_empty():
			break
		var c: Vector2i = spots.pop_at(r.randi_range(0, spots.size() - 1))
		var p := Vector3(c.x * cell, tall[c], c.y * cell)
		if free.all(func(q): return Vector2(q.x - p.x, q.z - p.z).length() > 3.4):
			free.append(p)
			b.append_array(_growth(r, p, look[4]))
	return b


## Something that stands on an island, chunky enough to be known from afar.
static func _growth(r: RandomNumberGenerator, p: Vector3, what: String) -> Array:
	var s := r.randf_range(0.85, 1.25)
	var b := []
	match what:
		"tree", "giant_tree":
			var big := 1.0 if what == "tree" else 1.7
			var h := 3.2 * s * big
			b.append([p + Vector3(0, h * 0.5, 0), Vector3(0.8 * big, h, 0.8 * big), Props.TRUNK, false, "bark", 1.0, Vox.BELOW])
			for q: Array in [[Vector3(0, 0.7, 0), Vector3(4.2, 1.5, 3.9), 1], [Vector3(0.3, 1.8, -0.2), Vector3(3.0, 1.3, 2.8), 2], [Vector3(-1.5, 0.2, 0.9), Vector3(1.9, 1.3, 1.8), 0], [Vector3(1.6, 0.5, -0.8), Vector3(1.8, 1.4, 2.0), 1]]:
				b.append([p + Vector3(0, h, 0) + q[0] * s * big, q[1] * s * big, Props.LEAVES[q[2]], false, "leaf"])
		"pine":
			b.append([p + Vector3(0, 0.7, 0) * s, Vector3(0.7, 1.4, 0.7) * s, Props.TRUNK, false, "bark", 1.0, Vox.BELOW])
			for i in 4:
				var w := 3.2 - i * 0.75
				b.append([p + Vector3(0, 1.9 + i * 1.25, 0) * s, Vector3(w, 1.25, w) * s, Color(0.15, 0.40, 0.27).lightened(i * 0.04), false, "leaf"])
				b.append([p + Vector3(0, 2.6 + i * 1.25, 0) * s, Vector3(w * 0.8, 0.2, w * 0.8) * s, Color(0.94, 0.97, 1.0), false, "snow", 1.0, Vox.BELOW])
		"mushroom":
			var c: Color = [Color(0.95, 0.42, 0.88), Color(0.25, 0.85, 0.92), Color(0.62, 0.40, 1.0)][r.randi_range(0, 2)]
			var h := r.randf_range(3.0, 6.0)
			b.append([p + Vector3(0, h * 0.5, 0), Vector3(0.9, h, 0.9), Color(0.74, 0.68, 0.90), false, "cloth", 1.0, Vox.BELOW])
			b.append([p + Vector3(0, h + 0.35, 0), Vector3(4.0, 0.8, 4.0) * s, c, true])
			b.append([p + Vector3(0, h + 0.35 + 0.7 * s, 0), Vector3(2.5, 0.8, 2.5) * s, c.lightened(0.15), true])
		"ruin":
			var h := r.randf_range(3.0, 5.0)
			var stone := Color(0.72, 0.66, 0.60)
			b.append([p + Vector3(-1.3, h * 0.5, 0), Vector3(0.9, h, 0.9), stone, false, "ruin", 1.0, Vox.BELOW])
			var half := h if r.randf() < 0.55 else h * 0.5
			b.append([p + Vector3(1.3, half * 0.5, 0), Vector3(0.9, half, 0.9), stone.darkened(0.05), false, "ruin", 1.0, Vox.BELOW])
			if half == h: # an arch that still stands
				b.append([p + Vector3(0, h + 0.4, 0), Vector3(4.0, 0.8, 1.2), stone.lightened(0.05), false, "ruin"])
		"house":
			if r.randf() < 0.3: # a crane
				b.append([p + Vector3(0, 3.0, 0), Vector3(0.7, 6.0, 0.7), Props.WOOD, false, "wood", 1.0, Vox.BELOW])
				b.append([p + Vector3(1.4, 6.0, 0), Vector3(5.4, 0.5, 0.5), Props.WOOD_D, false, "wood"])
				b.append([p + Vector3(-1.5, 5.5, 0), Vector3(1.1, 1.1, 1.1), Props.GREY_D, false, "metal"])
				b.append([p + Vector3(3.6, 4.7, 0), Vector3(0.14, 2.2, 0.14), Props.GREY_D])
				b.append([p + Vector3(3.6, 3.5, 0), Vector3(1.0, 1.0, 1.0), Props.GOLD, false, "wood"])
			else:
				var roof: Color = [Color(0.86, 0.34, 0.26), Color(0.16, 0.56, 0.60), Color(0.90, 0.62, 0.20)][r.randi_range(0, 2)]
				b.append([p + Vector3(0, 1.3, 0), Vector3(2.8, 2.6, 2.6), Props.CREAM, false, "wall", 1.0, Vox.BELOW])
				b.append([p + Vector3(0, 2.9, 0), Vector3(3.5, 0.7, 3.3), roof, false, "wood"])
				b.append([p + Vector3(0, 3.55, 0), Vector3(2.4, 0.7, 3.3), roof.lightened(0.05), false, "wood"])
				b.append([p + Vector3(0, 4.15, 0), Vector3(1.2, 0.6, 3.3), roof.lightened(0.10), false, "wood"])
				b.append([p + Vector3(0, 1.4, 1.33), Vector3(0.9, 0.9, 0.12), Props.GLOW, true])
	return b


# --- Boats -----------------------------------------------------------------------------------

func _fleet(t: Terrain, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 40 + seed_
	var world := _bounds(t, t.sheets[0].position.y)
	var paint := get_child(get_child_count() - 1).material_override as ShaderMaterial
	for i in 6:
		var sail: Color = [Color(1.0, 0.36, 0.26), Color(1.0, 0.66, 0.16), Color(0.10, 0.74, 0.74)][i % 3]
		var b := [
			[Vector3(0, 0.25, 0), Vector3(4.6, 0.9, 1.7), Props.WOOD, false, "wood"],
			[Vector3(2.6, 0.55, 0), Vector3(1.0, 0.7, 1.1), Props.WOOD, false, "wood"],
			[Vector3(0, 0.76, 0), Vector3(4.9, 0.2, 2.0), Props.WOOD_D, false, "wood"],
			[Vector3(0.2, 3.2, 0), Vector3(0.24, 5.0, 0.24), Props.WOOD_D, false, "wood"],
			[Vector3(-1.15, 2.0, 0), Vector3(2.4, 1.3, 0.5), sail, false, "cloth"],
			[Vector3(-0.9, 3.3, 0), Vector3(1.9, 1.3, 0.5), sail.lightened(0.45), false, "cloth"],
			[Vector3(-0.55, 4.6, 0), Vector3(1.2, 1.3, 0.5), sail, false, "cloth"],
			[Vector3(0.5, 5.9, 0), Vector3(0.9, 0.45, 0.2), Props.CORAL, false, "cloth"]]
		var n := MeshInstance3D.new()
		n.mesh = Vox.mesh(b, 0.0)
		n.material_override = paint
		var side := i % 3 # in front, at the back, in front
		n.position = Vector3(lerpf(world.position.x, world.end.x, (i + r.randf_range(0.2, 0.8)) / 6.0), t.sheets[0].position.y, world.position.y - r.randf_range(10, 17) if side == 1 else world.end.y + r.randf_range(9, 20))
		n.rotation.y = PI * 0.5 + r.randf_range(-0.7, 0.7) # the broad side to where one stands and looks along the rail
		_put(n)
		_boats.append(n)


func _ready() -> void: set_process(not _boats.is_empty())


func _process(delta: float) -> void:
	_t += delta
	for i in _boats.size():
		_boats[i].rotation.z = sin(_t * 0.9 + i * 1.7) * 0.045
		_boats[i].rotation.x = sin(_t * 0.7 + i * 2.3) * 0.05


# --- Clouds ----------------------------------------------------------------------------------

func _clouds(world: Rect2, y: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var paint := _mat(preload("res://shaders/cloud_far.gdshader"), Vector3(50.0, 230.0, 1.0))
	var floor_ := PlaneMesh.new() # what shows between them
	floor_.size = Vector2(world.size.x + SEA * 2.0, world.size.y + SEA * 2.0)
	var under := MeshInstance3D.new()
	under.mesh = floor_
	under.material_override = _mat(paint.shader, Vector3(50.0, 230.0, 1.0))
	under.material_override.set_shader_parameter("tint", Color(0.22, 0.54, 0.90))
	under.position = Vector3(world.get_center().x, y - 2.6, world.get_center().y)
	_put(under)
	var puffs := [[], []]
	for ring: Array in [[15.0, 1.15, 0.0, 62.0], [34.0, 2.9, 62.0, 190.0]]: # how far apart, how large, from, to
		var all := world.grow(ring[3])
		for i in ceili(all.size.x / ring[0]):
			for j in ceili(all.size.y / ring[0]):
				var p: Vector2 = all.position + (Vector2(i, j) + Vector2(r.randf(), r.randf()) * 0.8) * ring[0]
				var off: float = p.distance_to(p.clamp(world.position, world.end))
				if off < ring[2] or off > ring[3]:
					continue
				var s: float = ring[1] * r.randf_range(0.8, 1.3)
				puffs[(i + j) % 2].append(Transform3D(Basis(Vector3.UP, r.randi_range(0, 1) * PI).scaled(Vector3(s * 1.25, s * 0.8, s * 1.25)), Vector3(p.x, y - r.randf_range(0.6, 2.2), p.y)))
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _puff(k)
		mm.instance_count = puffs[k].size()
		for i in puffs[k].size():
			mm.set_instance_transform(i, puffs[k][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = paint
		_put(n)


## A flat cloud of few blocks, without the sides below.
static func _puff(k: int) -> Mesh:
	var r := RandomNumberGenerator.new()
	r.seed = 30 + k
	var b := []
	for i in 7:
		var u := i / 3.0 - 1.0 if i < 7 else 0.0
		var q := lerpf(4.6, 2.6, absf(u - 0.0) * 0.5) * r.randf_range(0.85, 1.1)
		var up := r.randf_range(0.0, 1.5) * (1.1 - absf(u) * 0.5)
		b.append([Vector3(u * 5.0, up, r.randf_range(-2.6, 2.6)), Vector3(q * 1.5, q * 0.6, q * 1.1), Color(0.80, 0.86, 0.98).lerp(Color.WHITE, clampf(0.4 + up * 0.4, 0.0, 1.0))])
	return Vox.mesh(b, 0.0, StandardMaterial3D.new())
