class_name FloorWave
extends Node3D
## A wave that runs through the floor. The blocks of the ground jump up one ring after the other,
## red hot at the crest, and flat red blocks run a little ahead of it. You jump over it.
## Whoever uses it says where it is: `reach` metres from `middle`, below 0 it is gone.

const U := 0.5 ## edge of a block
const HIGH := 0.62
const AHEAD := 1.0 ## so far ahead of the crest the floor turns red
const BEHIND := 1.25

var middle := Vector3.ZERO
var ground := Color(0.20, 0.50, 0.36)
var _cells: Array[Vector3] = [] ## x, distance, z: sorted by the distance
var _far := PackedFloat32Array()
var _mm := MultiMesh.new()
var _light: OmniLight3D


## area: where there is floor, seen from above
func _init(at: Vector3, area: Rect2) -> void:
	middle = at
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in int(area.size.x / U):
		for k in int(area.size.y / U):
			var x := area.position.x + (i + 0.5) * U
			var z := area.position.y + (k + 0.5) * U
			_cells.append(Vector3(x, Vector2(x - at.x, z - at.z).length() + r.randf_range(-0.12, 0.12), z))
	_cells.sort_custom(func(a, b): return a.y < b.y)
	for c in _cells:
		_far.append(c.y)
	var box := BoxMesh.new()
	box.size = Vector3(U * 0.96, 1.0, U * 0.96)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/puff.gdshader")
	mat.set_shader_parameter("glow", 0.80)
	box.material = mat
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = box
	_mm.instance_count = 420
	_mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = _mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.custom_aabb = AABB(Vector3(area.position.x, at.y - 1.0, area.position.y), Vector3(area.size.x, 3.0, area.size.y))
	n.set_meta("soft", true)
	add_child(n)
	_light = Props.light(Vector3.ZERO, Color(1.0, 0.25, 0.12), 0.0, 6.0)
	add_child(_light)
	visible = false


## How high the floor stands `off` metres behind (below 0) or ahead of the crest, 0 to 1.
static func crest(off: float) -> float:
	return pow(cos(clampf(off / 0.72, -1.0, 1.0) * PI * 0.5), 1.4)


## toward: where most eyes are, there the light of the wave goes along with it
func show_at(reach: float, toward := Vector3.INF) -> void:
	visible = reach >= 0.0 and reach < _far[-1] + BEHIND
	if not visible:
		return
	var i := _far.bsearch(reach - BEHIND)
	var n := 0
	while i < _far.size() and _far[i] < reach + AHEAD and n < _mm.instance_count:
		var c := _cells[i]
		var off := c.y - reach
		var up := crest(off)
		var tall := HIGH * up * (0.82 + 0.36 * fposmod(c.x * 1.7 + c.z * 2.3, 1.0))
		var hot := up
		if off > 0.0: # it comes: the floor turns red before it moves
			hot = maxf(up, 0.55 * (1.0 - off / AHEAD))
			tall = maxf(tall, 0.05)
		else: # it has passed: the blocks cool down and settle
			tall = maxf(tall, 0.07 * (1.0 + off / BEHIND))
			hot = maxf(up, 0.30 * (1.0 + off / BEHIND))
		var red := Color(0.88, 0.07, 0.05).lerp(Color(1.0, 0.30, 0.17), clampf(up * 1.6 - 0.7, 0.0, 1.0))
		_mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(1.0, maxf(tall, 0.01), 1.0)), Vector3(c.x, middle.y + tall * 0.5, c.z)))
		_mm.set_instance_color(n, ground.darkened(0.3).lerp(red, clampf(hot * 1.25, 0.0, 1.0)))
		n += 1
		i += 1
	_mm.visible_instance_count = n
	if toward != Vector3.INF:
		var way := (toward - middle) * Vector3(1, 0, 1)
		_light.position = middle + way.normalized() * reach + Vector3(0, 1.0, 0)
		_light.light_energy = 1.6
