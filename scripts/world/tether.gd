class_name Tether
extends Node3D
## The rope Coral ties to a leg of the storm eagle, with a peg in the ground. It sags
## while there is room and snaps tight, with a hum, when the eagle comes to its end.

const PARTS := 16
const ROPE := [Color(0.95, 0.80, 0.52), Color(0.80, 0.62, 0.36)]

var from := Callable() ## where it is tied on
var peg := Vector3.ZERO
var length := 6.0
var _mm := MultiMesh.new()
var _hum := 0.0
var _tight := false
var _t := 0.0


func _init(tied: Callable, at: Vector3, long: float) -> void:
	from = tied
	peg = at
	length = long
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = Fx._mesh(1.0)
	_mm.instance_count = PARTS
	for i in PARTS:
		_mm.set_instance_color(i, ROPE[i % 2])
	var n := MultiMeshInstance3D.new()
	n.multimesh = _mm
	n.custom_aabb = AABB(peg - Vector3(20, 8, 20), Vector3(40, 24, 40))
	add_child(n)
	var p := Vox.node([[Vector3(0, 0.16, 0), Vector3(0.17, 0.52, 0.17), Props.WOOD], [Vector3(0, 0.46, 0), Vector3(0.26, 0.12, 0.26), Props.WOOD_D], [Vector3(0, 0.26, 0), Vector3(0.27, 0.12, 0.27), ROPE[0]]], 0.02)
	add_child(p)
	p.position = peg
	p.rotation = Vector3(0.18, 0.5, -0.12)
	_place()


func _process(delta: float) -> void:
	_t += delta
	_hum = maxf(_hum - delta * 0.9, 0.0)
	_place()


func _place() -> void:
	if not from.is_valid():
		return
	var a: Vector3 = from.call()
	var b := peg + Vector3(0, 0.26, 0)
	var d := a.distance_to(b)
	if d > length * 0.97 and not _tight and _t > 0.15:
		_tight = true
		_hum = 0.30
		Sfx.play("rope_tight", randf_range(0.92, 1.08), 0.0, a)
	elif d < length * 0.90:
		_tight = false
	var sag := sqrt(maxf(length - d, 0.0) * d) * 0.55
	var side := (a - b).cross(Vector3.UP).normalized()
	var p := func(u: float) -> Vector3:
		var q := b.lerp(a, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0) + side * sin(u * PI * 2.0) * cos(_t * 70.0) * _hum
		q.y = maxf(q.y, peg.y + 0.05)
		return q
	var last: Vector3 = p.call(0.0)
	for i in PARTS:
		var next: Vector3 = p.call((i + 1.0) / PARTS)
		var w := next - last
		if w.length() < 0.01:
			w = Vector3(0, 0.01, 0)
		var bz := Basis.looking_at(w, Vector3.UP if absf(w.normalized().y) < 0.98 else Vector3.RIGHT)
		_mm.set_instance_transform(i, Transform3D(bz.scaled_local(Vector3(0.10, 0.10, w.length() * 1.05)), (last + next) * 0.5))
		last = next


## Torn: the bits fly, and it is gone.
func snap() -> void:
	if not is_inside_tree():
		return
	var a: Vector3 = from.call()
	for i in 4:
		Fx.burst(get_parent(), a.lerp(peg, i / 4.0), {"size": 0.13, "amount": 6, "life": 0.8, "speed": 4.5, "spread": 180.0, "gravity": -12.0, "colors": ROPE})
	Sfx.play("rope_snap", randf_range(0.92, 1.1), 2.0, a)
	queue_free()
