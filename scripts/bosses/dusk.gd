class_name Dusk
extends Node3D
## Evening falls over a world, in blue, so that every light in it shines. `want` says how dark it
## shall be, 0 the usual day, 1 all of it. Made like StormSky, but calm.

const FOG := Color(0.16, 0.24, 0.46)

const WATER := [["deep", Color(0.0, 0.37, 0.60), Color(0.02, 0.09, 0.28)], ["mid", Color(0.02, 0.59, 0.78), Color(0.04, 0.17, 0.42)], ["light", Color(0.36, 0.89, 0.95), Color(0.22, 0.44, 0.72)]] ## by day and by night

var level: Level
var want := 0.0
var power := 0.0
var quick := 0.9 ## how much darker it gets in a second
var tint := Color(0.56, 0.66, 1.0) ## the light from everywhere, when it is dark
var low := 0.40 ## and how much of it is left
var moon := 0.34 ## how strong the light is that throws shadows
var water: Array[ShaderMaterial] = [] ## it gets dark as well, if it is named here
var warm := 0.0 ## a golden light over everything, for the end
var glow := 0.0 ## how much of it is there
var _env: Environment
var _sun: DirectionalLight3D
var _day := {}
var _dome := MeshInstance3D.new()
var _skin := StandardMaterial3D.new()
var _stars := MultiMeshInstance3D.new()
var _shine := StandardMaterial3D.new()


func _init(of: Level) -> void:
	level = of
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var w := level.find_children("*", "WorldEnvironment", true, false)
	_env = w[0].environment if not w.is_empty() else null
	_sun = level.find_child("Sun", true, false)
	if _env and _sun:
		_day = {"amb": _env.ambient_light_energy, "tint": _env.ambient_light_color, "fog": _env.fog_light_color, "sun": _sun.light_energy, "sun_c": _sun.light_color, "glow": _env.glow_intensity}
	var s := SphereMesh.new() # a dome in front of the sky: far cheaper on a phone than to work out a new sky
	s.radius = 78.0
	s.height = 156.0
	s.radial_segments = 24
	s.rings = 12
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.30, 0.455, 0.50, 0.56, 1.0])
	g.colors = PackedColorArray([Color(0.03, 0.05, 0.18), Color(0.07, 0.13, 0.36), Color(0.20, 0.36, 0.62), Color(0.42, 0.56, 0.76), Color(0.16, 0.30, 0.54), Color(0.05, 0.12, 0.28)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 8
	tex.height = 256
	_skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_skin.cull_mode = BaseMaterial3D.CULL_FRONT
	_skin.albedo_texture = tex
	_skin.disable_fog = true
	_skin.render_priority = -60 # before anything else that is see-through
	_dome.mesh = s
	_dome.material_override = _skin
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3.ONE * 0.34
	mm.mesh = b
	mm.instance_count = 70
	for i in 70:
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(0.10, 0.9), r.randf_range(-1.0, -0.2)).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(Vector3(1, 1, 0).normalized(), r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.5, 1.3)), d * 74.0))
	_stars.multimesh = mm
	_shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shine.disable_fog = true
	_stars.material_override = _shine
	for n: GeometryInstance3D in [_dome, _stars]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.set_meta("soft", true)
		add_child(n)
	_show()


## At once, for whoever joins or starts again.
func jump() -> void:
	power = want
	glow = warm
	_show()


func _process(delta: float) -> void:
	if power == want and glow == warm:
		return
	power = move_toward(power, want, delta * quick)
	glow = move_toward(glow, warm, delta * 0.5)
	_show()


func _show() -> void:
	visible = power > 0.001
	var k := smoothstep(0.0, 1.0, power)
	_skin.albedo_color = Color(1, 1, 1, k * 0.97)
	_shine.albedo_color = Color(0.86, 0.93, 1.0, k * 0.8)
	if _day.is_empty():
		return
	_env.ambient_light_energy = lerpf(_day.amb, low, k)
	_env.ambient_light_color = (_day.tint as Color).lerp(tint, k).lerp(Color(1.0, 0.86, 0.78), glow * 0.5)
	_env.fog_light_color = (_day.fog as Color).lerp(FOG, k)
	_env.glow_intensity = lerpf(_day.glow, 0.85, k)
	for m in water:
		for q: Array in WATER:
			m.set_shader_parameter(q[0], (q[1] as Color).lerp(q[2], k))
	_sun.light_energy = lerpf(_day.sun, moon, k) + glow * 0.10
	_sun.light_color = (_day.sun_c as Color).lerp(Color(0.62, 0.76, 1.0), k).lerp(Color(1.0, 0.80, 0.46), glow * 0.8)
