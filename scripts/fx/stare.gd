class_name Stare
extends Node3D
## A look that you can see: a beam from each eye to whoever is stared at, and a ring turning at the
## feet. Violet, so nobody takes it for danger or for something useful. When the look lasts only for
## a while, the ring loses its blocks one after the other.

const COL := Color(0.60, 0.22, 1.0)

var _beams: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _ring := MultiMeshInstance3D.new()
var _seen := 0.0 ## 0 to 1, how much of it can be seen
var _run := 0.0
var _at := Vector3.ZERO


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0)])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	for i in 2:
		var n := MeshInstance3D.new()
		n.mesh = m
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/stare.gdshader")
		mat.set_shader_parameter("tint", COL)
		n.material_override = mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.extra_cull_margin = 4.0
		n.set_meta("soft", true)
		add_child(n)
		_beams.append(n)
		_mats.append(mat)
	var g := ShaderMaterial.new()
	g.shader = preload("res://shaders/puff.gdshader")
	g.set_shader_parameter("glow", 1.5)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Vox.mesh([[Vector3.ZERO, Vector3(0.24, 0.07, 0.24), COL.lightened(0.06)]], 0.0, g)
	mm.instance_count = 10
	for i in 10:
		var a := TAU * i / 10.0
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * 0.68))
	_ring.multimesh = mm
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ring.set_meta("soft", true)
	add_child(_ring)
	visible = false


## In every picture. on: is somebody stared at; eyes: where the beams begin; at: that explorer;
## weak: 0 to 1, the look begins to wander off; left: how much of its time is left
func look(delta: float, on: bool, eyes: Array, at: Vector3, cam: Camera3D, weak := 0.0, left := 1.0) -> void:
	_seen = move_toward(_seen, 1.0 if on else 0.0, delta * (5.0 if on else 7.0))
	visible = _seen > 0.01
	if not visible:
		_at = at
		return
	_at = at if _at.distance_to(at) > 12.0 else _at.lerp(at, 1.0 - exp(-13.0 * delta)) # it swings over to whoever is next
	_run = fmod(_run + delta * 1.9, 1000.0)
	var flicker := 1.0 - weak * (0.45 + 0.45 * sin(_run * 17.0))
	for i in 2:
		var from: Vector3 = eyes[i]
		var to := _at + Vector3(0.0, 1.0, 0.0)
		var way := to - from
		var right := way.cross(cam.global_position - (from + to) * 0.5)
		right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
		var y := way.normalized()
		_beams[i].global_transform = Transform3D(Basis(right * 1.05, way, right.cross(y)), from)
		_mats[i].set_shader_parameter("strength", _seen * flicker * 0.62)
		_mats[i].set_shader_parameter("run", _run)
		_mats[i].set_shader_parameter("far", way.length())
	_ring.multimesh.visible_instance_count = clampi(ceili(left * 10.0), 0, 10)
	_ring.global_position = _at + Vector3(0, 0.08, 0)
	_ring.rotation.y = _run * 1.3
	_ring.scale = Vector3.ONE * _seen * (1.0 + 0.10 * sin(_run * 5.0)) * (0.75 + 0.25 * flicker)
