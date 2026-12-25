class_name StormTrail
extends MeshInstance3D
## A soft ribbon of air behind something that moves fast, like the tip of a wing.
## It is built anew in every picture, so it is kept small: at most 60 points a second,
## and all of them go to the graphics card in one piece.

const LIFE := 0.27
const FINE := 2 ## pieces between two points, so a quick curve stays round
const STEP := 0.0155 ## seconds between two points

var power := 0.0 ## 0 nothing, 1 clearly visible
var wide := 0.26
var _p: Array[Vector3] = []
var _age: Array[float] = []
var _str: Array[float] = []
var _m := ArrayMesh.new()


func _init(width := 0.26, col := Color(0.70, 0.93, 1.0)) -> void:
	wide = width
	mesh = _m
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = col
	m.disable_fog = true
	material_override = m


func clear() -> void:
	_p.clear()
	_age.clear()
	_str.clear()
	_m.clear_surfaces()


func add(at: Vector3, delta: float) -> void:
	for i in _age.size():
		_age[i] += delta
	while not _age.is_empty() and _age[0] > LIFE:
		_age.pop_front()
		_p.pop_front()
		_str.pop_front()
	if not _p.is_empty() and _p[-1].distance_to(at) > 5.0:
		clear()
	if _p.size() > 1 and _age[-2] < STEP: # a quick screen draws more often than points are needed
		_p[-1] = at
		_age[-1] = 0.0
		_str[-1] = power
	else:
		_p.append(at)
		_age.append(0.0)
		_str.append(power)
	if _m.get_surface_count():
		_m.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if _p.size() < 3 or _str.max() < 0.03 or cam == null:
		return
	var eye := cam.global_position
	var last := _p.size() - 1
	var at_ := PackedVector3Array() # edge, middle, edge of every row
	var col := PackedColorArray()
	var tri := PackedInt32Array()
	var clear_ := Color(1, 1, 1, 0)
	for i in last:
		var a := _p[maxi(i - 1, 0)]
		var b := _p[mini(i + 2, last)]
		for k in FINE + int(i == last - 1):
			var u := float(k) / FINE
			var q := _p[i].cubic_interpolate(_p[i + 1], a, b, u)
			var d := _p[i].cubic_interpolate(_p[i + 1], a, b, u + 0.05) - q
			var fresh := 1.0 - lerpf(_age[i], _age[i + 1], u) / LIFE
			var side := d.cross(eye - q).normalized() * wide * 0.5 * (0.35 + 0.65 * fresh)
			var n := at_.size()
			at_.append_array([q + side, q, q - side])
			col.append_array([clear_, Color(1, 1, 1, fresh * fresh * lerpf(_str[i], _str[i + 1], u) * 0.62), clear_])
			if n: # clear in the middle, nothing at the edges
				tri.append_array([n - 3, n, n - 2, n - 2, n, n + 1, n - 2, n + 1, n - 1, n - 1, n + 1, n + 2])
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = at_
	all[Mesh.ARRAY_COLOR] = col
	all[Mesh.ARRAY_INDEX] = tri
	_m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
