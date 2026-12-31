class_name Year
extends Node3D
## The seasons over Season Shore. `turn` lets a new one run over the land from where the bell was rung: the ground, the trees and
## the flowers change where the ring gets to (shaders/year.gdshaderinc), and with it the light, the water and what is in the air.

const LIGHT := [ # ambient colour and strength, sun colour and strength, haze
	[Color(0.84, 0.80, 0.92), 0.48, Color(1.0, 0.86, 0.66), 0.98, Color(0.95, 0.80, 0.66)],
	[Color(0.78, 0.82, 1.0), 0.49, Color(1.0, 0.94, 0.84), 0.94, Color(0.78, 0.88, 0.98)],
	[Color(0.74, 0.84, 1.0), 0.50, Color(0.88, 0.94, 1.0), 0.78, Color(0.84, 0.92, 1.0)],
	[Color(0.80, 0.82, 0.96), 0.50, Color(1.0, 0.90, 0.66), 1.06, Color(0.64, 0.87, 0.98)]]
const WATER := [ # deep, mid, light
	[Color(0.05, 0.27, 0.40), Color(0.12, 0.46, 0.58), Color(0.56, 0.80, 0.78)],
	[Color(0.0, 0.40, 0.62), Color(0.06, 0.62, 0.78), Color(0.50, 0.92, 0.95)],
	[Color(0.16, 0.40, 0.64), Color(0.36, 0.64, 0.86), Color(0.84, 0.95, 1.0)],
	[Color(0.0, 0.42, 0.58), Color(0.0, 0.66, 0.74), Color(0.42, 0.95, 0.86)]]

var level: Level
var season := -1
var skins: Array[ShaderMaterial] = [] ## every material that knows the seasons
var water: ShaderMaterial
var _was := 1
var _run := 999.0 ## how far the ring has got
var _k := 1.0 ## how much of the new light is there
var _env: Environment
var _sun: DirectionalLight3D
var _air: Array[CPUParticles3D] = []


func _init(of: Level) -> void:
	level = of
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var w := level.find_children("*", "WorldEnvironment", true, false)
	_env = w[0].environment if not w.is_empty() else null
	_sun = level.find_child("Sun", true, false)
	var box := Vector3(15, 0.6, 9)
	var falls := [Vector2(0, 0), Vector2(0.08, 1), Vector2(0.92, 1), Vector2(1, 0)]
	for o: Dictionary in [
		{"size": 0.17, "amount": 46, "life": 6.0, "speed": 1.5, "spread": 40.0, "dir": Vector3(0.4, -1.0, 0.1), "gravity": -0.18, "colors": [Color(1.0, 0.56, 0.12), Color(0.90, 0.28, 0.08), Color(1.0, 0.78, 0.24)]},
		{"size": 0.13, "amount": 54, "life": 7.0, "speed": 1.2, "spread": 45.0, "dir": Vector3(0.5, -1.0, 0.1), "gravity": -0.12, "colors": [Color(1.0, 0.66, 0.78), Color(1.0, 0.82, 0.88), Color(1.0, 0.54, 0.70)]},
		{"size": 0.10, "amount": 150, "life": 5.0, "speed": 2.2, "spread": 22.0, "dir": Vector3(0.18, -1.0, 0.05), "gravity": -0.2, "colors": [Color(1, 1, 1), Color(0.86, 0.93, 1.0)]},
		{"size": 0.07, "amount": 60, "life": 6.0, "speed": 0.4, "spread": 180.0, "gravity": 0.05, "glow": true, "colors": [Color(1.0, 0.92, 0.50), Color(1.0, 0.80, 0.36)]}]:
		o.merge({"once": false, "box": box, "shape": falls})
		var p := Fx.emitter(o)
		if _air.size() == 3: # it doesn't fall, it hangs in the air
			p.emission_box_extents = Vector3(15, 2.2, 8)
		p.emitting = false
		add_child(p)
		_air.append(p)


## Everything that grows here gets a material that knows the seasons. Before the camera learns what can hide somebody.
func dress() -> void:
	var known := {}
	for n: Node in level.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var m: Mesh = g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else (g.mesh if g is MeshInstance3D else null)
		if m == null or m.get_surface_count() == 0 or g.material_override or g.has_meta("all_year"):
			continue
		var had := m.surface_get_material(0) as ShaderMaterial
		if had == null or had.shader != Vox.FOLIAGE:
			continue
		if not known.has(had):
			var own := had.duplicate() as ShaderMaterial
			own.shader = preload("res://shaders/foliage_year.gdshader")
			known[had] = own
			learn(own)
		g.material_override = known[had]


func learn(m: ShaderMaterial) -> void:
	skins.append(m)
	var t := Vox.twin(m) as ShaderMaterial
	if t:
		skins.append(t)


## A new season comes from here. at_once: for whoever joins or begins again.
func turn(k: int, from: Vector3, at_once := false) -> void:
	if k == season and not at_once:
		return
	_was = k if season < 0 or at_once else season
	season = k
	_run = 999.0 if at_once else 0.0
	_k = 1.0 if at_once else 0.0
	for m in skins:
		m.set_shader_parameter("was", _was)
		m.set_shader_parameter("now", k)
		m.set_shader_parameter("front", Vector4(from.x, from.z, _run, 0))
	for i in _air.size():
		_air[i].emitting = i == k
	set_meta("from", from)
	_shine()


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		for i in _air.size():
			_air[i].global_position = Vector3(cam.global_position.x, 3.2 if i == 3 else 9.0, -0.5)
	if season < 0 or _run > 900.0:
		return
	_run += delta * YearField.WAVE
	if _run > 60.0:
		_run = 999.0
	var from: Vector3 = get_meta("from")
	for m in skins:
		m.set_shader_parameter("front", Vector4(from.x, from.z, _run, 0))
	if _k < 1.0:
		_k = minf(_k + delta * 1.1, 1.0)
		_shine()


func _shine() -> void:
	var a: Array = LIGHT[_was]
	var b: Array = LIGHT[season]
	var k := smoothstep(0.0, 1.0, _k)
	if _env:
		_env.ambient_light_color = (a[0] as Color).lerp(b[0], k)
		_env.ambient_light_energy = lerpf(a[1], b[1], k)
		_env.fog_light_color = (a[4] as Color).lerp(b[4], k)
	if _sun:
		_sun.light_color = (a[2] as Color).lerp(b[2], k)
		_sun.light_energy = lerpf(a[3], b[3], k)
	if water:
		for i in 3:
			water.set_shader_parameter(["deep", "mid", "light"][i], (WATER[_was][i] as Color).lerp(WATER[season][i], k))
