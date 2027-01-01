class_name StormSky
extends Node3D
## The weather of the last fight. The sky darkens, clouds turn in a circle, sleet flies and
## lightning flickers far away. When the eagle gives up, the sun comes back.

const DARK := Color(0.66, 0.77, 1.0)
const RIM := Color(0.36, 0.46, 0.64) ## of the sky where it meets the sea, and of the haze over the sea

var level: Level
var want := 0.0 ## 0 the usual weather, 1 full storm
var power := 0.0
var _env: Environment
var _sun: DirectionalLight3D
var _calm := {}
var _dome: MeshInstance3D
var _skin: StandardMaterial3D
var _clouds: Array[Node3D] = []
var _sleet: CPUParticles3D
var _flash := 0.0
var _next := 2.5
var _t := 0.0


func _init(of: Level) -> void:
	level = of
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var w := level.find_children("*", "WorldEnvironment", true, false)
	_env = w[0].environment if not w.is_empty() else null
	_sun = level.find_child("Sun", true, false)
	if _env and _sun:
		_calm = {"amb": _env.ambient_light_energy, "tint": _env.ambient_light_color, "fog": _env.fog_light_color, "sun": _sun.light_energy, "sun_c": _sun.light_color}
	# a dome in front of the sky: far cheaper on a phone than to work out a new sky
	var s := SphereMesh.new()
	s.radius = Horizon.DOME # behind the islands on the horizon
	s.height = Horizon.DOME * 2.0
	s.radial_segments = 24
	s.rings = 12
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.34, 0.50])
	g.colors = PackedColorArray([Color(0.05, 0.08, 0.19), Color(0.13, 0.19, 0.36), RIM])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 8
	tex.height = 128
	_skin = StandardMaterial3D.new()
	_skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_skin.cull_mode = BaseMaterial3D.CULL_FRONT
	_skin.albedo_texture = tex
	_skin.disable_fog = true
	_skin.render_priority = -60 # before anything else that is see-through
	_dome = MeshInstance3D.new()
	_dome.mesh = s
	_dome.material_override = _skin
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dome)
	var grey := StandardMaterial3D.new()
	grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grey.albedo_color = Color(0.17, 0.22, 0.37)
	grey.disable_fog = true
	var pale := grey.duplicate()
	pale.albedo_color = Color(0.25, 0.32, 0.49)
	for i in 14:
		var c := MeshInstance3D.new()
		c.mesh = Props.cloud_mesh(i % 3)
		c.material_override = grey if i % 2 else pale
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.set_meta("a", TAU * i / 14.0 + (i % 3) * 0.2)
		c.set_meta("r", 17.0 + (i % 4) * 4.5)
		c.set_meta("y", 11.5 + (i % 3) * 2.6)
		c.set_meta("s", 0.9 + (i % 5) * 0.16)
		add_child(c)
		_clouds.append(c)
	_sleet = Fx.emitter({"once": false, "amount": 110, "life": 0.85, "speed": 19.0, "spread": 4.0, "dir": Vector3(-0.55, -1, 0.12), "gravity": -4.0, "box": Vector3(15, 0.5, 8), "colors": [Color(0.86, 0.94, 1.0, 0.55)], "shape": [Vector2(0, 1), Vector2(1, 1)]})
	var m := BoxMesh.new()
	m.size = Vector3(0.026, 0.62, 0.026)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	m.material = mat
	_sleet.mesh = m
	Fx.shy(_sleet, 5.0, 9.0)
	_sleet.particle_flag_rotate_y = false
	_sleet.particle_flag_align_y = true
	_sleet.angle_max = 0.0
	_sleet.position = Vector3(3, 11, 2)
	_sleet.emitting = false
	add_child(_sleet)
	_show()


## Everything is lit for a blink.
func flash(k := 1.0) -> void: _flash = maxf(_flash, k)


func _process(delta: float) -> void:
	if power == 0.0 and want == 0.0:
		return
	_t += delta
	power = move_toward(power, want, delta * (0.75 if want > power else 0.45))
	_flash = maxf(_flash - delta * 4.2, 0.0)
	Sfx.weather(power)
	if want > 0.5:
		_next -= delta
		if _next < 0.0: # far away, over the mountains
			_next = randf_range(4.0, 8.5)
			var x := randf_range(-34, 34)
			StormFx.bolt(self, global_position + Vector3(x + randf_range(-8, 8), 34, -46), global_position + Vector3(x, 3, -46), 0.55, 3, 4)
			flash(0.40)
			var at := global_position + Vector3(x * 0.4, 8, -24)
			get_tree().create_timer(randf_range(0.35, 0.9)).timeout.connect(func(): Sfx.play("thunder", randf_range(0.85, 1.1), -7.0, at))
	_show()


func _show() -> void:
	visible = power > 0.001
	_sleet.emitting = power > 0.35 and want > 0.0
	var k := smoothstep(0.0, 1.0, power)
	var f := _flash * (0.75 + 0.25 * sin(_t * 90.0))
	_skin.albedo_color = Color(1.0 + f * 1.5, 1.0 + f * 1.7, 1.0 + f * 1.7, k * 0.96)
	for c in _clouds:
		var a: float = c.get_meta("a") + _t * 0.10
		var r: float = c.get_meta("r")
		c.position = Vector3(cos(a) * r, float(c.get_meta("y")) + (1.0 - k) * 7.0 + sin(_t * 0.6 + a) * 0.4, sin(a) * r * 0.75 - 7.0)
		c.scale = Vector3.ONE * maxf(k * float(c.get_meta("s")), 0.001)
	if _calm.is_empty():
		return
	_env.ambient_light_energy = lerpf(_calm.amb, _calm.amb * 0.92, k) + f * 0.75
	_env.ambient_light_color = (_calm.tint as Color).lerp(DARK, k)
	_env.fog_light_color = (_calm.fog as Color).lerp(Color(0.32, 0.41, 0.58), k)
	Horizon.mood(level, Color(RIM.r * (1.0 + f * 1.5), RIM.g * (1.0 + f * 1.7), RIM.b * (1.0 + f * 1.7)), k * 0.96)
	_sun.light_energy = lerpf(_calm.sun, _calm.sun * 0.56, k) + f * 0.5
	_sun.light_color = (_calm.sun_c as Color).lerp(Color(0.78, 0.88, 1.0), k)


func _exit_tree() -> void: Sfx.weather(0.0)
