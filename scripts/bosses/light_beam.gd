class_name LightBeam
extends Node3D
## A beam of light between two places: a bright core, a soft shell round it, and little blocks that
## run along it, so everybody sees where the light comes from and where it goes. Call `span` in
## every picture; with `power` 0 it is gone.

const GAP := 0.95 ## metres between two of the blocks that run along

static var _flat: ArrayMesh ## a strip one metre long and wide, its V runs along
static var _box: BoxMesh

var _core := MeshInstance3D.new()
var _shell := MeshInstance3D.new()
var _bits := MultiMeshInstance3D.new()
var _hot := StandardMaterial3D.new()
var _soft := ShaderMaterial.new()
var _dots := StandardMaterial3D.new()
var _run := 0.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	if _flat == null:
		_flat = ArrayMesh.new()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 0, 1), Vector3(-0.5, 0, 1)])
		arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		_flat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_box = BoxMesh.new()
	for m: StandardMaterial3D in [_hot, _dots]:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
	_soft.shader = preload("res://shaders/beam.gdshader")
	_core.mesh = _box
	_core.material_override = _hot
	_shell.mesh = _flat
	_shell.material_override = _soft
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _box
	mm.instance_count = 24
	mm.visible_instance_count = 0
	_bits.multimesh = mm
	_bits.material_override = _dots
	_bits.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	for n: GeometryInstance3D in [_shell, _core, _bits]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		n.extra_cull_margin = 4.0
		n.set_meta("soft", true)
		add_child(n)
	visible = false


## a, b: from where to where the light runs. col: its colour, core: that of its middle, thick: metres,
## power: 0 to 1, fast: metres a second of the little blocks
func span(a: Vector3, b: Vector3, col: Color, core: Color, thick: float, power: float, delta: float, cam: Camera3D, fast := 7.0) -> void:
	var way := b - a
	var long := way.length()
	visible = power > 0.01 and long > 0.15
	if not visible:
		return
	global_position = Vector3.ZERO
	var z := way / long
	var x := z.cross(cam.global_position - (a + b) * 0.5)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	var y := z.cross(x)
	_run = fmod(_run + delta * fast, GAP)
	var beat := 1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.021 + a.x)
	var w := thick * power * beat
	_core.transform = Transform3D(Basis(x * w, y * w, z * long), (a + b) * 0.5)
	_shell.transform = Transform3D(Basis(x * thick * 7.0, y, z * long), a)
	_hot.albedo_color = Color(core.r * 1.15, core.g * 1.15, core.b * 1.15)
	_dots.albedo_color = Color(core.r * 1.5, core.g * 1.5, core.b * 1.5)
	_soft.set_shader_parameter("tint", col)
	_soft.set_shader_parameter("power", 0.6 * power)
	_soft.set_shader_parameter("long", long)
	_soft.set_shader_parameter("wide", thick * 7.0)
	var n := clampi(int(long / GAP) + 1, 0, 24)
	_bits.multimesh.visible_instance_count = n
	for i in n:
		var d := _run + i * GAP
		if d > long:
			d = long
		var turn := Basis(z, d * 2.6 + i) * Basis(x, d * 1.9)
		var s := lerpf(0.12, thick, 0.55) * (1.75 + 0.45 * sin(i * 2.3)) * power * clampf(minf(d, long - d) * 3.0, 0.02, 1.0)
		_bits.multimesh.set_instance_transform(i, Transform3D((turn * Basis(x, y, z)).scaled(Vector3.ONE * s), a + z * d))
