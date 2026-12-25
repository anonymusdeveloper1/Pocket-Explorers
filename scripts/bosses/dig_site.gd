class_name DigSite
extends Node3D
## Where Digmore digs: a field of tiles, lamps in the floor with letters (for Orange) and numbers (for
## Coral), a board for the clue, the light of the lamps, heaps of earth and crystal spikes.
## It only shows things. The rules stand in `Digmore`, which calls `tick` in every picture.

const T := 2.2 ## one tile
const COLS := [66.1, 68.3, 70.5, 72.7, 74.9] ## A to E
const ROWS := [-5.6, -3.4, -1.2, 1.0] ## 1 to 4, from the back to the front
const FLOOR := 1.0
const TOP := 1.075 ## of the tiles
const TILE_DEEP := 0.5 ## so far they lie under the floor before the fight
const PLATE_Z := 3.4 ## where Orange stands
const PLATE_X := 63.7 ## where Coral stands
const FRONT := 2.33 ## the glass of Orange's lamps
const WEST := 64.77 ## the glass of Coral's lamps
const FAR := Vector2(76.0, -6.7) ## where the light of the lamps ends: to the right, to the back
const BOARD := Vector3(70.5, 1.0, -7.78)
const HOOK := Vector3(70.5, 5.02, -7.18) ## where his lamp hangs in the end
const NEST := Vector3(81.3, 1.0, -4.7) ## where he sleeps under the floor before the fight
const NAMES := ["ABCDE", "1234"]
const WARM := Color(1.0, 0.74, 0.28) ## Orange's light
const ROSE := Color(1.0, 0.66, 0.70) ## Coral's light: pale, because red means danger
const EARTH := [Color(0.42, 0.30, 0.24), Color(0.52, 0.38, 0.29), Color(0.34, 0.25, 0.22), Color(0.46, 0.43, 0.52)]
const VIOLET := Color(0.72, 0.42, 1.0)
const FONT := {
	"A": "01110100011000111111100011000110001", "B": "11110100011000111110100011000111110", "C": "01111100001000010000100001000001111",
	"D": "11110100011000110001100011000111110", "E": "11111100001000011110100001000011111", "1": "00100011000010000100001000010001110",
	"2": "11110000010000101110100001000011111", "3": "11110000010000101110000010000111110", "4": "10001100011000111111000010000100001",
	"?": "01110100010000100110001000000000100"}

var level: Level
var shiver := 0.0 ## how much the field trembles, 0 to 1
var _things: Array = [] ## [node, home, only in the wide field, when it comes, how far up, how deep, seconds since it was told, is it a tile]
var _tiles: Array = [] ## [column][row] -> node
var _glow: Array = [] ## the same for their materials
var _lit: Array = [] ## the same: how bright they are
var _lamps: Array = [[], []] ## [dark one, burning one] for each of Orange's and Coral's lamps
var _rays: Array[Node3D] = []
var _arrows: Array[Node3D] = [] ## one in the colour of each explorer
var _windows: Array = [{}, {}] ## sign -> node, for both windows of the board
var _clock: Array = [] ## the crystals on the board that count down
var _stars: Array = []
var _cross: Node3D
var _cross_light: OmniLight3D
var _way: Node3D ## a white arrow: there he stumbles next
var _spikes: MultiMeshInstance3D
var _spots: Array = [] ## of the spikes: [place, distance from him, turn, size]
var _hall: Array = [] ## lamps along the wall that only burn in the end
var _light: OmniLight3D
var _board: Node3D
var _dust: Array[CPUParticles3D] = [] ## over the narrow and over the wide field
var _soil: Array[CPUParticles3D] = [] ## three small fountains that take turns
var _seams: Array[MeshInstance3D] = [] ## what glows in the cracks between the tiles, narrow and wide
var _seam: StandardMaterial3D
var _seam_glow := 0.0
var _t := 0.0


static func tile(c: int, r: int) -> Vector3: return Vector3(COLS[c], FLOOR, ROWS[r])
static func lamp(who: String, i: int) -> Vector3: return Vector3(COLS[i], FLOOR, PLATE_Z) if who == "orange" else Vector3(PLATE_X, FLOOR, ROWS[i])
## The n-th place where earth crumbles while he digs: anywhere in the field, it says nothing about him.
static func somewhere(n: int, wide: bool) -> Vector3:
	var a := fposmod(sin(n * 12.9898) * 43758.5453, 1.0)
	var b := fposmod(sin(n * 78.233) * 24634.6345, 1.0)
	return Vector3(lerpf(65.0, 76.0, a), TOP, lerpf(-6.7, 2.1, b)) if wide else Vector3(lerpf(67.2, 73.8, a), TOP, lerpf(-6.7, -0.1, b))


## Springs up a bit too far and settles.
static func pop(k: float) -> float:
	if k <= 0.0 or k >= 1.0:
		return clampf(k, 0.0, 1.0)
	return 1.0 + 2.7 * pow(k - 1.0, 3.0) + 1.7 * pow(k - 1.0, 2.0)


## Boxes for a letter or number: standing it faces +Z, flat it lies on the floor and is read from +Z.
static func sign_boxes(ch: String, at: Vector3, high: float, thick: float, col: Color, flat := false, glow := false) -> Array:
	var out := []
	var u := high / 7.0
	var bits: String = FONT[ch]
	for y in 7:
		var x := 0
		while x < 5:
			if bits[y * 5 + x] == "1":
				var n := 1
				while x + n < 5 and bits[y * 5 + x + n] == "1":
					n += 1
				var px := (x + n * 0.5 - 2.5) * u
				var py := (3.0 - y) * u
				out.append([at + (Vector3(px, 0, -py) if flat else Vector3(px, py, 0)), Vector3(u * n, thick, u) if flat else Vector3(u * n, u, thick), col, glow])
				x += n
			else:
				x += 1
	return out


## A heap of earth, with a few crystals in it. Its middle is left low, there he comes out.
static func heap(sd: int, reach: float, lumps: int, gems: int, high := 0.55) -> MeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var b := []
	for i in lumps:
		var a := TAU * i / lumps + r.randf_range(-0.2, 0.2)
		var d := reach * sqrt(r.randf_range(0.12, 1.0))
		var s := lerpf(0.62, 0.30, d / reach) * r.randf_range(0.8, 1.25)
		var y := high * (1.0 - pow(d / reach, 2.2)) * r.randf_range(0.7, 1.1)
		b.append([Vector3(cos(a) * d, y * 0.5, sin(a) * d), Vector3(s, maxf(y, 0.16), s * r.randf_range(0.8, 1.2)), EARTH[r.randi() % EARTH.size()]])
	for i in gems:
		var a := TAU * r.randf()
		var d := reach * r.randf_range(0.55, 0.95)
		b.append([Vector3(cos(a) * d, 0.22, sin(a) * d), Vector3(0.16, 0.42, 0.16), VIOLET, true])
	return Vox.node(b, 0.03)


# --- Building ------------------------------------------------------------------------------------

func build(l: Level) -> void:
	level = l
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for c in 5:
		_tiles.append([])
		_glow.append([])
		_lit.append([])
		for r in 4:
			var k := (c + r) % 2
			var col := Color(0.50, 0.52, 0.66) if k else Color(0.42, 0.43, 0.57)
			var n := Vox.node([[Vector3(0, -0.10, 0), Vector3(T - 0.08, 0.26, T - 0.08), col.darkened(0.28)], [Vector3(0, 0.025, 0), Vector3(T - 0.34, 0.10, T - 0.34), col], [Vector3(-0.62, 0.05, -0.62), Vector3(0.30, 0.06, 0.30), col.lightened(0.07)], [Vector3(0.62, 0.05, 0.62), Vector3(0.30, 0.06, 0.30), col.lightened(0.07)]], 0.03)
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.roughness = 0.8
			m.metallic_specular = 0.3
			m.emission_enabled = true
			m.emission_energy_multiplier = 0.0
			n.material_override = m
			var wide: bool = c in [0, 4] or r == 3
			var at := tile(c, r)
			_thing(n, at, wide, 0.05 + 0.07 * Vector2(at.x - 70.5, at.z + 3.4).length() if not wide else 0.10 * r + 0.06 * absf(c - 2), TILE_DEEP)
			_tiles[c].append(n)
			_glow[c].append(m)
			_lit[c].append(0.0)
	_seam = StormFx._light(Color.BLACK)
	for k in 2:
		var s := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(T * 3, T * 3) if k == 0 else Vector2(T * 5, T * 4)
		s.mesh = plane
		s.material_override = _seam
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.position = Vector3(70.5, FLOOR + 0.012, -3.4 if k == 0 else -2.3)
		s.visible = false
		add_child(s)
		_seams.append(s)
	for i in 5:
		_lamp_plate(0, i, i in [0, 4])
	for i in 4:
		_lamp_plate(1, i, i == 3)
	for k in 2:
		_rays.append(_ray(WARM if k == 0 else ROSE))
		_arrows.append(_arrow(Props.ORANGE if k == 0 else Props.CORAL))
	_build_board()
	_cross = Node3D.new()
	for k in 2:
		var s := Props.sun_ray(Vector2(1.9, 5.4), 0.62, Color(1.0, 0.97, 0.88))
		s.position.y = 2.5
		s.rotation = Vector3(0, PI * 0.5 * k, PI)
		_cross.add_child(s)
	_cross_light = Props.light(Vector3(0, 1.3, 0), Color(1.0, 0.94, 0.82), 2.4, 6.0)
	_cross.add_child(_cross_light)
	_cross.visible = false
	add_child(_cross)
	var white := Color(0.86, 0.95, 1.0)
	var ink := Color(0.13, 0.17, 0.30)
	var w := []
	for q: Array in [[-0.42, 0.36, 0.84], [0.12, 1.32, 0.26], [0.36, 0.92, 0.26], [0.60, 0.50, 0.26]]: # a flat arrow with a dark edge
		w.append([Vector3(0, 0, q[0]), Vector3(q[1] + 0.20, 0.05, q[2] + 0.20), ink])
		w.append([Vector3(0, 0.04, q[0]), Vector3(q[1], 0.06, q[2]), white, true])
	_way = Vox.node(w, 0.0)
	_way.visible = false
	add_child(_way)
	_build_spikes()
	_build_wall()
	for k in 2: # dust from every crack of the field alike, so it says nothing about him
		var d := Fx.emitter({"size": 0.16, "once": false, "amount": 26 if k == 0 else 48, "life": 0.7, "speed": 1.9, "spread": 40.0, "gravity": -1.5, "damp": 1.5, "box": Vector3(3.2, 0.02, 3.2) if k == 0 else Vector3(5.4, 0.02, 4.3), "colors": EARTH + [Color(0.78, 0.72, 0.70)]})
		d.position = Vector3(70.5, TOP, -3.4 if k == 0 else -2.3)
		d.emitting = false
		add_child(d)
		_dust.append(d)
	var grit := Fx.emitter({"size": 0.13, "once": false, "amount": 14, "life": 1.15, "speed": 0.4, "spread": 180.0, "gravity": -9.0, "box": Vector3(6.4, 0.1, 5.0), "colors": EARTH, "shape": [Vector2(0, 1), Vector2(1, 1)]})
	grit.position = Vector3(70.5, 7.0, -2.0) # small stones fall from the ceiling
	grit.emitting = false
	add_child(grit)
	_dust.append(grit)
	for k in 3:
		var s := Fx.emitter({"size": 0.24, "amount": 7, "life": 0.8, "speed": 5.0, "spread": 34.0, "gravity": -17.0, "box": Vector3(0.4, 0.02, 0.4), "colors": EARTH})
		s.emitting = false
		add_child(s)
		_soil.append(s)


## Something that comes out of the floor when the fight begins (or, `wide`, with round two).
func _thing(n: Node3D, home: Vector3, wide: bool, late: float, deep: float) -> void:
	n.position = home - Vector3(0, deep, 0)
	n.visible = false
	add_child(n)
	_things.append([n, home, wide, late, 0.0, deep, 0.0, deep == TILE_DEEP])


## A plate to stand on, with a glass in the floor in front of it. Dark: a dim letter on a dark plate.
## Burning: the plate shines and the letter is dark.
func _lamp_plate(who: int, i: int, wide: bool) -> void:
	var col := Props.ORANGE if who == 0 else Props.CORAL
	var hot := Color(1.0, 0.60, 0.12) if who == 0 else Color(1.0, 0.84, 0.80)
	var ch: String = NAMES[who][i]
	var glass := Vector3(0, 0.04, FRONT - PLATE_Z) if who == 0 else Vector3(WEST - PLATE_X, 0.04, 0)
	var g := Vector3(1.30, 0.14, 0.34) if who == 0 else Vector3(0.34, 0.14, 1.30)
	var frame := [[Vector3(0, 0.02, 0), Vector3(1.78, 0.12, 1.78), Props.GREY_D], [Vector3(0, 0.045, 0), Vector3(1.66, 0.12, 1.66), col], [glass, g + Vector3(0.18, 0, 0.18), Props.GOLD.darkened(0.12)]]
	var n := Node3D.new()
	var pair := []
	for on: bool in [false, true]:
		var b := frame.duplicate()
		b.append([Vector3(0, 0.06, 0), Vector3(1.40, 0.13, 1.40), hot if on else Color(0.17, 0.15, 0.23), on])
		b.append_array(sign_boxes(ch, Vector3(0, 0.13, 0), 1.16, 0.04, Color(0.16, 0.10, 0.14) if on else col.lightened(0.42), true))
		b.append([glass + Vector3(0, 0.05, 0), g, hot.lightened(0.3) if on else Color(0.30, 0.34, 0.42), on])
		var m := Vox.node(b, 0.02)
		m.visible = not on
		n.add_child(m)
		pair.append(m)
	_lamps[who].append(pair)
	_thing(n, lamp("orange" if who == 0 else "coral", i), wide, 0.10 + i * 0.09, 0.4)


## Light from a lamp in the floor: a thin bright core, a band on the floor and a low curtain above it.
func _ray(col: Color) -> Node3D:
	var n := Node3D.new()
	var core := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.09, 0.05, 1.0)
	core.mesh = box
	core.material_override = StormFx._light(Color(col.r * 1.6, col.g * 1.6, col.b * 1.6))
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.position = Vector3(0, 0.22, -0.5)
	n.add_child(core)
	for k in 3: # lying, and two that stand crosswise
		var q := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		mesh.size = Vector2(1.9 if k == 0 else 1.15, 1.0)
		q.mesh = mesh
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/beam.gdshader")
		m.set_shader_parameter("tint", col)
		m.set_shader_parameter("power", (0.50 if k == 0 else 0.32) * (1.0 if col == WARM else 0.74))
		m.set_shader_parameter("wide", mesh.size.x)
		m.set_shader_parameter("low", 0.0 if k == 0 else 1.0)
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k == 0:
			q.basis = Basis(Vector3.RIGHT, Vector3(0, 0, 1), Vector3.DOWN) # V from the lamp to the end
			q.position = Vector3(0, 0.09, -0.5)
		else: # U up: it fades away upward
			q.basis = Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))
			q.position = Vector3(-0.10 if k == 1 else 0.10, 0.62, -0.5)
		n.add_child(q)
	n.visible = false
	add_child(n)
	return n


## A bouncing arrow in the colour of the explorer who has to go there, with a white heart.
func _arrow(col: Color) -> Node3D:
	var b := []
	for q: Array in [[0.66, 0.36, 0.52], [0.30, 1.06, 0.24], [0.08, 0.70, 0.24], [-0.14, 0.32, 0.24]]:
		b.append([Vector3(0, q[0], -0.05), Vector3(q[1] + 0.20, q[2] + 0.18, 0.18), Color(1.0, 0.99, 0.95)])
		b.append([Vector3(0, q[0], 0.02), Vector3(q[1], q[2], 0.22), col.lightened(0.08)])
	var n := Vox.node(b, 0.0)
	n.visible = false
	add_child(n)
	return n


func _build_board() -> void:
	_board = Node3D.new()
	var b := [[Vector3(0, 1.28, -0.06), Vector3(6.0, 2.36, 0.20), Color(0.17, 0.15, 0.21)]]
	for y: float in [0.10, 2.46]:
		b.append([Vector3(0, y, 0), Vector3(6.4, 0.24, 0.34), Props.WOOD_D])
	for x: float in [-3.1, 3.1]:
		b.append([Vector3(x, 1.28, 0), Vector3(0.28, 2.60, 0.36), Props.WOOD])
	for k in 2: # a frame in the colour of who needs it
		var x := -1.72 if k == 0 else 1.72
		var col := Props.ORANGE if k == 0 else Props.CORAL
		for s: float in [-1.0, 1.0]:
			b.append([Vector3(x + s * 0.98, 1.24, 0.08), Vector3(0.16, 2.02, 0.16), col])
			b.append([Vector3(x, 1.24 + s * 0.93, 0.08), Vector3(2.12, 0.16, 0.16), col])
	_board.add_child(Vox.node(b, 0.02))
	for k in 2:
		for ch: String in "?" + NAMES[k]:
			var on := ch != "?"
			var hot := Color(1.0, 0.60, 0.12) if k == 0 else Color(1.0, 0.84, 0.80)
			var w := [[Vector3(0, 0, 0), Vector3(1.78, 1.70, 0.08), hot if on else Color(0.25, 0.23, 0.31), on]]
			w.append_array(sign_boxes(ch, Vector3(0, 0, 0.06), 1.36, 0.08, Color(0.15, 0.10, 0.15) if on else Color(0.52, 0.50, 0.64)))
			var n := Vox.node(w, 0.0)
			n.position = Vector3(-1.72 if k == 0 else 1.72, 1.24, 0.05)
			n.visible = not on
			_board.add_child(n)
			_windows[k][ch] = n
	for i in 8: # they go out one by one while he digs
		var pair := []
		for on: bool in [false, true]:
			var c := Color(0.35, 0.92, 1.0) if on else Color(0.24, 0.27, 0.38)
			var n := Vox.node([[Vector3(0, 0.02, 0), Vector3(0.26, 0.30, 0.22), c, on], [Vector3(0, 0.24, 0), Vector3(0.14, 0.18, 0.13), c, on]], 0.0)
			n.position = Vector3(-2.45 + i * 0.70, 2.62, 0.02)
			n.visible = not on
			_board.add_child(n)
			pair.append(n)
		_clock.append(pair)
	for i in 2: # round three: he needs the light twice
		var pair := []
		for on: bool in [false, true]:
			var c := Color(1.0, 0.84, 0.30) if on else Color(0.28, 0.26, 0.34)
			var n := Vox.node([[Vector3.ZERO, Vector3(0.66, 0.20, 0.10), c, on], [Vector3.ZERO, Vector3(0.20, 0.66, 0.10), c, on], [Vector3.ZERO, Vector3(0.42, 0.42, 0.10), c, on]], 0.0)
			n.position = Vector3(0, 1.72 - i * 0.92, 0.12)
			n.visible = false
			_board.add_child(n)
			pair.append(n)
		_stars.append(pair)
	_thing(_board, BOARD, false, 0.30, 3.4)


## Crystals along his row and his column, up to four arms from where he strikes.
func _build_spikes() -> void:
	var b := []
	for q: Array in [[0.0, 0.0, 1.0, 0.40], [0.30, 0.14, 0.62, 0.28], [-0.28, 0.10, 0.70, 0.30], [0.06, -0.28, 0.55, 0.26]]:
		var c := Color(0.62, 0.30, 0.96) if q[3] > 0.3 else Color(0.50, 0.24, 0.86)
		b.append([Vector3(q[0], q[2] * 0.38, q[1]), Vector3(q[3], q[2] * 0.76, q[3]), c])
		b.append([Vector3(q[0], q[2] * 0.86, q[1]), Vector3(q[3] * 0.62, q[2] * 0.28, q[3] * 0.62), c.lightened(0.24)])
		b.append([Vector3(q[0], q[2] * 1.04, q[1]), Vector3(q[3] * 0.30, q[2] * 0.16, q[3] * 0.30), Color(0.96, 0.86, 1.0)])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var shine_ := StandardMaterial3D.new() # like his claws: it glows a little and keeps its colour
	shine_.vertex_color_use_as_albedo = true
	shine_.vertex_color_is_srgb = true
	shine_.roughness = 0.35
	shine_.emission_enabled = true
	shine_.emission = Color(0.42, 0.16, 0.85)
	shine_.emission_energy_multiplier = 0.55
	mm.mesh = Vox.mesh(b, 0.03, shine_)
	mm.instance_count = 48
	_spikes = MultiMeshInstance3D.new()
	_spikes.multimesh = mm
	_spikes.custom_aabb = AABB(Vector3(60, -1, -9), Vector3(20, 6, 16))
	_spikes.visible = false
	add_child(_spikes)


## Lamps along the timber that show the way out once his own hangs in the middle.
func _build_wall() -> void:
	var iron := Color(0.36, 0.34, 0.42)
	add_child(Vox.node([[HOOK + Vector3(0, 0.62, 0.05), Vector3(0.12, 0.50, 0.12), iron], [HOOK + Vector3(0, 0.40, 0.05), Vector3(0.44, 0.10, 0.12), iron], [HOOK + Vector3(0.18, 0.30, 0.05), Vector3(0.10, 0.18, 0.12), iron], [HOOK + Vector3(0, 0.88, -0.10), Vector3(0.70, 0.14, 0.50), Props.WOOD_D]], 0.01))
	for x: float in [61.5, 64.4, 76.6, 79.5, 82.0, 84.7]:
		var pair := []
		var frame := [[Vector3(0, 0.36, 0), Vector3(0.52, 0.12, 0.46), iron], [Vector3(0, -0.32, 0), Vector3(0.44, 0.10, 0.40), iron], [Vector3(0, 0.52, 0), Vector3(0.10, 0.24, 0.10), iron]]
		for on: bool in [false, true]:
			var n := Vox.node(frame + [[Vector3.ZERO, Vector3(0.36, 0.54, 0.34), Color(1.0, 0.86, 0.52) if on else Color(0.30, 0.29, 0.38), on]], 0.01)
			n.position = Vector3(x, 5.0, -7.25)
			n.visible = not on
			add_child(n)
			pair.append(n)
		_hall.append(pair)
	_light = Props.light(HOOK + Vector3(0, -0.4, 1.6), Color(1.0, 0.86, 0.56), 0.0, 13.0)
	_light.visible = false
	add_child(_light)


# --- What it shows -------------------------------------------------------------------------------

## tiles: the field is there. gear: the lamps and the board. wide: with all columns and rows.
func stand(tiles: bool, gear: bool, wide: bool, delta: float) -> void:
	var now := int(tiles) + int(gear) * 2 + int(wide) * 4
	if delta >= 0.0 and now == _asked and _settled:
		return
	_asked = now
	_settled = true
	for t: Array in _things:
		var up: bool = (tiles if t[7] else gear) and (wide or not t[2])
		if delta < 0.0: # at once
			t[4] = 1.0 if up else 0.0
			t[6] = 9.0 if up else 0.0
		else:
			t[6] = float(t[6]) + delta if up else 0.0
			t[4] = move_toward(t[4], 1.0 if up and t[6] > t[3] else 0.0, delta / 0.42)
			_settled = _settled and t[4] == (1.0 if up else 0.0)
		(t[0] as Node3D).visible = t[4] > 0.0
		(t[0] as Node3D).position = (t[1] as Vector3) - Vector3(0, float(t[5]) * (1.0 - pop(t[4])), 0)


## True when everything of the narrow field is up.
func ready_() -> bool: return _things.all(func(t): return t[2] or t[4] >= 1.0)


var _asked := -1 ## what `stand` was told last
var _settled := false ## and whether everything has arrived there
var _shaken := false


func _tick_tiles(delta: float, lit_c: int, lit_r: int, ends: Vector2) -> void:
	_t += delta
	var shake := shiver > 0.0 or _shaken
	_shaken = shiver > 0.0
	for c in 5:
		for r in 4:
			if c != lit_c and r != lit_r and _lit[c][r] == 0.0 and not shake:
				continue
			var warm: bool = c == lit_c and ROWS[r] > ends.y - 0.6
			var rose: bool = r == lit_r and COLS[c] < ends.x + 0.6
			var to := (1.55 if warm and rose else (0.46 if warm else (0.34 if rose else 0.0)))
			if to > 0.0 or _lit[c][r] > 0.0:
				_lit[c][r] = move_toward(_lit[c][r], to, delta * (7.0 if to > _lit[c][r] else 4.0))
				var m: StandardMaterial3D = _glow[c][r]
				if to > 0.0:
					m.emission = Color(1.0, 0.96, 0.88) if warm and rose else (WARM if warm else ROSE)
				m.emission_energy_multiplier = _lit[c][r]
			if shake and _settled:
				var n: Node3D = _tiles[c][r]
				if not n.visible:
					continue
				var w := _t * 31.0 + c * 2.1 + r * 3.7
				var up := (absf(sin(w)) + absf(sin(w * 1.71 + 1.0))) * 0.022 * shiver # they only hop, never sink into the glow
				n.transform = Transform3D(Basis.from_euler(Vector3(sin(w * 0.83 + 2.0), 0, sin(w * 1.13)) * 0.007 * shiver), Vector3(COLS[c], FLOOR + up, ROWS[r]))


## He digs somewhere below: dust from all cracks, and now and then a bit of earth jumps up. `n` counts
## on, where it jumps depends on nothing else.
func crumble(on: bool, wide: bool, delta: float) -> void:
	for k in 2:
		_dust[k].emitting = on and (k == 1) == wide
	_dust[2].emitting = on
	# his lamp shines through all cracks at once, uneasy like his digging
	_seam_glow = move_toward(_seam_glow, 1.0 if on else 0.0, delta * 2.5)
	var beat := 0.55 + 0.45 * sin(_t * 8.5) * sin(_t * 3.1 + 1.0)
	_seam.albedo_color = Color(2.0, 1.15, 0.35) * (_seam_glow * beat * (0.5 + 0.5 * minf(shiver, 2.0)))
	for k in 2:
		_seams[k].visible = _seam_glow > 0.01 and (k == 1) == wide


func spurt(n: int, wide: bool) -> void:
	var s := _soil[n % 3]
	s.position = somewhere(n, wide)
	s.restart()
	s.emitting = true


## The light of both lamps; -1 for none. ends: where he stands in its way, else FAR.
func light(delta: float, lit_c: int, lit_r: int, ends: Vector2) -> void:
	_tick_tiles(delta, lit_c, lit_r, ends)
	var now := [lit_c, lit_r, ends]
	if now != _shone:
		if _shone.is_empty() or _shone[0] != lit_c or _shone[1] != lit_r:
			for i in 5:
				_burn(_lamps[0][i], i == lit_c)
			for i in 4:
				_burn(_lamps[1][i], i == lit_r)
		_shone = now
		_aim_light(lit_c, lit_r, ends)
	if _cross.visible:
		_cross.scale = Vector3(1, 1, 1) * (0.96 + 0.06 * sin(_t * 7.0))


var _shone := []


func _aim_light(lit_c: int, lit_r: int, ends: Vector2) -> void:
	_beam(_rays[0], lit_c >= 0, Vector3(COLS[maxi(lit_c, 0)], FLOOR, FRONT - 0.1), 0.0, FRONT - 0.1 - ends.y)
	_beam(_rays[1], lit_r >= 0, Vector3(WEST + 0.1, FLOOR, ROWS[maxi(lit_r, 0)]), -PI * 0.5, ends.x - WEST - 0.1)
	_cross.visible = lit_c >= 0 and lit_r >= 0 and COLS[lit_c] < ends.x + 1.2 and ROWS[lit_r] > ends.y - 1.2
	if _cross.visible:
		_cross.position = tile(lit_c, lit_r)


func _burn(pair: Array, on: bool) -> void:
	(pair[0] as Node3D).visible = not on
	(pair[1] as Node3D).visible = on


func _beam(n: Node3D, on: bool, at: Vector3, yaw: float, long: float) -> void:
	n.visible = on and long > 0.3
	if not n.visible:
		return
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3(1, 1, long)
	for q in 3:
		((n.get_child(q + 1) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("long", long)


## The two windows of the board: a sign, "" for the question mark.
func board(col: String, row: String) -> void:
	if col + "," + row == _written:
		return
	_written = col + "," + row
	for k in 2:
		var ch: String = [col, row][k]
		for w: String in _windows[k]:
			var n: Node3D = _windows[k][w]
			var on := w == (ch if ch != "" else "?")
			if not on:
				n.scale = Vector3.ONE
			elif not n.visible and w != "?" and is_inside_tree(): # a new sign jumps, so nobody misses it
				n.scale = Vector3.ONE * 1.45
				n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			n.visible = on


var _written := "" ## on the board


## How much time is left, 1 to 0, below 0 all dark.
func countdown(left: float) -> void:
	var n := clampi(ceili(left * _clock.size()), 0, _clock.size())
	if n > 0 and left < 0.36 and fmod(_t, 0.24) >= 0.15: # the last ones flicker
		n -= 1
	if n == _burning:
		return
	_burning = n
	for i in _clock.size():
		_burn(_clock[i], i < n)


var _burning := -1


## Round three: how many stars there are, and how many of them shine.
func stars(all: int, on: int) -> void:
	for i in 2:
		(_stars[i][0] as Node3D).visible = i < all and i >= on
		(_stars[i][1] as Node3D).visible = i < all and i < on


## An arrow at a lamp: this one is for `who`. -1 for none. At Orange's lamps it comes from above, at
## Coral's from the side: from above it would seem to lie in the row behind.
func point(who: String, i: int) -> void:
	var n := _arrows[0 if who == "orange" else 1]
	n.visible = i >= 0
	if i < 0:
		return
	var hop := absf(sin(_t * 4.2)) * 0.34
	if who == "orange":
		n.position = lamp(who, i) + Vector3(0, 2.1 + hop, 0)
		n.rotation = Vector3(-0.35, 0, 0)
	else:
		n.position = lamp(who, i) + Vector3(-1.15 - hop, 0.40, 0)
		n.rotation = Vector3(-0.55, 0, PI * 0.5)


## A white arrow on the floor: to this tile he stumbles next; INF for none. It lies in the light that
## holds him, where its lamp has to follow: before him in a column, beside him in a row.
func way(from: Vector3, to: Vector3) -> void:
	_way.visible = to != Vector3.INF
	if not _way.visible:
		return
	var d := ((to - from) * Vector3(1, 0, 1)).normalized()
	var side := Vector3(0, 0, 1.75) if absf(d.x) > 0.5 else Vector3(-2.1 if from.x > 67.0 else 2.1, 0, 0)
	_way.position = Vector3(from.x, TOP + 0.09, from.z) + side + d * (absf(sin(_t * 6.0)) * 0.5 - 0.1)
	_way.rotation.y = atan2(d.x, d.z)


## Chooses the places for the crystals: four arms from `from` to the ends of the strips.
func aim_spikes(from: Vector3, ends: Array) -> void:
	_spots.clear()
	for e: Vector3 in ends:
		var way_ := (e - from) * Vector3(1, 0, 1)
		var long := way_.length()
		var side := way_.normalized().cross(Vector3.UP)
		var d := 1.5
		while d < long and _spots.size() < 48:
			var k := _spots.size()
			var off := (fposmod(sin(k * 91.7) * 331.7, 1.0) - 0.5) * 0.9
			_spots.append([from + way_.normalized() * d + side * off, d, k * 2.4, 0.9 + 0.45 * fposmod(sin(k * 17.3) * 77.7, 1.0)])
			d += 0.78


## Seconds since he struck: they shoot up one after the other away from him, stand, and break off. Below 0: none.
func spikes(t: float) -> void:
	_spikes.visible = t >= 0.0 and t < 1.6
	if not _spikes.visible:
		return
	var mm := _spikes.multimesh
	for i in mm.instance_count:
		if i >= _spots.size():
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(70, -5, 0)))
			continue
		var s: Array = _spots[i]
		var late := t - float(s[1]) * 0.030
		var up := pop(late / 0.16) if late < 0.16 else 1.0 - smoothstep(0.55, 0.80, late)
		var tall: float = s[3]
		var b := Basis(Vector3.UP, s[2]) * Basis(Vector3.RIGHT, sin(float(s[2]) * 3.0) * 0.20)
		mm.set_instance_transform(i, Transform3D(b.scaled_local(Vector3(tall * 0.92, maxf(tall * 1.5 * up, 0.001), tall * 0.92)), (s[0] as Vector3) + Vector3(0, 0.02 - 0.35 * (1.0 - up), 0)))


## His lamp hangs on the hook: one lamp after the other goes on, toward the gate.
func shine(on: bool, instant: bool) -> void:
	_light.visible = on
	if not on:
		_light.light_energy = 0.0
		for p: Array in _hall:
			_burn(p, false)
		return
	if instant:
		_light.light_energy = 2.0
		for p: Array in _hall:
			_burn(p, true)
		return
	_light.create_tween().tween_property(_light, "light_energy", 2.0, 0.8)
	var order := _hall.duplicate()
	order.sort_custom(func(a, b): return absf(a[0].position.x - HOOK.x) < absf(b[0].position.x - HOOK.x))
	for i in order.size():
		var t := create_tween()
		t.tween_interval(0.25 + i * 0.24)
		t.tween_callback(func():
			_burn(order[i], true)
			var at: Vector3 = (order[i][0] as Node3D).global_position
			StormFx.glare(level, at + Vector3(0, 0, 0.8), Color(1.0, 0.86, 0.5), 2.4, 6.0, 0.7)
			Sfx.play("light_on", 0.9 + i * 0.06, -4.0, at))


## His lamp as a thing of its own.
static func lantern() -> Array:
	var g := Color(1.0, 0.76, 0.22)
	return [[Vector3(0, 0, 0), Vector3(0.62, 0.62, 0.26), g], [Vector3(0, 0, 0.10), Vector3(0.40, 0.40, 0.20), Color(1.0, 0.96, 0.72), true], [Vector3(0, 0.36, 0), Vector3(0.44, 0.12, 0.30), g.darkened(0.15)], [Vector3(0, -0.36, 0), Vector3(0.44, 0.12, 0.30), g.darkened(0.15)], [Vector3(0, 0.46, 0), Vector3(0.16, 0.14, 0.16), g.darkened(0.3)]]
