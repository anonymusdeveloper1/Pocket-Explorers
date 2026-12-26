class_name Atmosphere
## Shared daylight, sky, glow and drifting clouds.

const BRIGHT := { # sky above, horizon, ambient colour and strength, sun colour and strength
	"alpine": [Color(0.16, 0.44, 0.86), Color(0.76, 0.88, 0.98), Color(0.74, 0.80, 1.0), 0.48, Color(1.0, 0.92, 0.78), 1.0],
	"ice": [Color(0.22, 0.56, 0.90), Color(0.80, 0.94, 1.0), Color(0.72, 0.86, 1.0), 0.52, Color(1.0, 0.97, 0.92), 0.86],
	"forest": [Color(0.24, 0.58, 0.70), Color(0.80, 0.93, 0.74), Color(0.76, 0.90, 0.80), 0.50, Color(1.0, 0.93, 0.70), 0.98],
	"sunset": [Color(0.38, 0.36, 0.72), Color(1.0, 0.70, 0.50), Color(0.88, 0.76, 0.96), 0.52, Color(1.0, 0.78, 0.52), 1.0]}


## mood: "day", "dusk" (glowing forest), "cave", "night" (snow and stars), "clock"
## (warm lamps indoors), and the bright ones "alpine", "ice", "forest", "sunset".
static func add(to: Node3D, sun_dir := Vector3(-52, -38, 0), mood := "day") -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.14, 0.47, 0.90)
	sky_mat.sky_horizon_color = Color(0.66, 0.87, 0.98)
	sky_mat.ground_horizon_color = Color(0.60, 0.84, 0.96)
	sky_mat.ground_bottom_color = Color(0.25, 0.60, 0.85)
	sky_mat.sun_angle_max = 12.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.70, 0.78, 1.0)
	e.ambient_light_energy = 0.46
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 1.0
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.10
	e.adjustment_contrast = 1.03
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(0.62, 0.84, 0.98)
	e.fog_depth_begin = 24.0
	e.fog_depth_end = 95.0
	e.fog_density = 0.75
	e.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = e
	to.add_child(we)
	var tone := {
		"dusk": [Color(0.16, 0.12, 0.38), Color(0.62, 0.36, 0.62), Color(0.66, 0.66, 1.0), 0.78, Color(0.86, 0.78, 1.0), 0.72, Color(0.34, 0.24, 0.52)],
		"cave": [Color(0.05, 0.05, 0.10), Color(0.10, 0.09, 0.18), Color(0.72, 0.70, 0.96), 0.74, Color(1.0, 0.88, 0.70), 0.72, Color(0.08, 0.07, 0.14)],
		"clock": [Color(0.10, 0.06, 0.07), Color(0.30, 0.17, 0.11), Color(1.0, 0.88, 0.80), 0.60, Color(1.0, 0.90, 0.74), 0.80, Color(0.28, 0.16, 0.11)],
		"night": [Color(0.03, 0.05, 0.18), Color(0.16, 0.24, 0.50), Color(0.56, 0.66, 1.0), 0.54, Color(0.72, 0.82, 1.0), 0.58, Color(0.12, 0.18, 0.38)],
	}.get(mood, []) as Array
	if not tone.is_empty():
		sky_mat.sky_top_color = tone[0]
		sky_mat.sky_horizon_color = tone[1]
		sky_mat.ground_horizon_color = tone[1]
		sky_mat.ground_bottom_color = tone[0]
		sky_mat.sun_angle_max = 0.0
		e.ambient_light_color = tone[2]
		e.ambient_light_energy = tone[3]
		e.fog_light_color = tone[6]
		e.fog_depth_begin = 22.0
		e.fog_depth_end = 80.0
		e.glow_intensity = 0.85
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = sun_dir
	sun.light_color = Color(1.0, 0.94, 0.80)
	sun.light_energy = 0.98
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.82
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	# one map for all: the camera is nine metres away from everything, so a first map for what is close would stay empty
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 36.0
	if not tone.is_empty():
		sun.light_color = tone[4]
		sun.light_energy = tone[5]
	to.add_child(sun)
	if BRIGHT.has(mood):
		var b: Array = BRIGHT[mood]
		sky_mat.sky_top_color = b[0]
		sky_mat.sky_horizon_color = b[1]
		sky_mat.ground_horizon_color = b[1]
		sky_mat.ground_bottom_color = b[1].darkened(0.25)
		e.fog_light_color = b[1]
		e.ambient_light_color = b[2]
		e.ambient_light_energy = b[3]
		sun.light_color = b[4]
		sun.light_energy = b[5]
		e.fog_depth_begin = 26.0
		e.fog_depth_end = 110.0


static func clouds(to: Node3D, centre: Vector3, spread := 60.0, count := 7) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for i in count:
		var c := MeshInstance3D.new()
		c.mesh = Props.cloud_mesh(i % 3)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.position = centre + Vector3(r.randf_range(-spread, spread), r.randf_range(9, 24), r.randf_range(-70, -42))
		c.scale = Vector3.ONE * r.randf_range(0.7, 1.3)
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		to.add_child(c)
		var tw := c.create_tween().set_loops()
		tw.tween_property(c, "position:x", c.position.x + 9.0, 45.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(c, "position:x", c.position.x, 45.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
