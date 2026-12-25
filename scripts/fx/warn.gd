class_name Warn
extends Node3D
## Danger on the floor. Red, striped at its edge, and it fills up until the blow falls. Nothing
## else in a boss fight is red. Make one per blow with `ring`, `lane`, `fan` or `path`, place it with
## `put`, `from_to` or `along`, and call `fill` in every picture: 0 to 1, below 0 it is gone.
## It also knows who stands in it, and the shortest way out for the companion.

const RING := 0
const LANE := 1
const FAN := 2
const PATH := 3

var kind := RING
var size := Vector2.ONE ## half width (ring: radius, fan: half angle) and length (fan: radius)
var way := PackedVector2Array() ## corners of a path, seen from the first one
var full := -1.0
var _m := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _sparks: CPUParticles3D
var _run := 0.0


static func ring(radius: float) -> Warn: return Warn.new()._made(RING, Vector2(radius, radius))
static func lane(half: float, long := 1.0) -> Warn: return Warn.new()._made(LANE, Vector2(half, long))
static func fan(half_angle: float, radius: float) -> Warn: return Warn.new()._made(FAN, Vector2(half_angle, radius))
static func path(half: float) -> Warn: return Warn.new()._made(PATH, Vector2(half, 1.0))


## Not danger but the opposite: blue and without sparks, "here you are safe".
func cool() -> Warn:
	_mat.set_shader_parameter("cool", 1.0)
	_mat.render_priority = 2 # over the red
	_sparks.queue_free()
	_sparks = null
	return self


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	_mat.shader = preload("res://shaders/warn.gdshader")
	_m.material_override = _mat
	_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_m.set_meta("optional", true)
	_m.position.y = 0.05
	add_child(_m)
	_sparks = Fx.emitter({"size": 0.10, "glow": true, "once": false, "amount": 22, "life": 0.6, "speed": 2.6, "spread": 10.0, "gravity": 0.6, "colors": [Color(1.0, 0.36, 0.18), Color(1.0, 0.70, 0.40)], "box": Vector3.ONE})
	_sparks.emitting = false
	add_child(_sparks)


func _made(k: int, s: Vector2) -> Warn:
	kind = k
	size = s
	_mat.set_shader_parameter("kind", k)
	_shape()
	return self


## The floor it lies on, a little larger than the shape.
func _shape() -> void:
	var r := Rect2(-size.x, 0, size.x * 2.0, size.y)
	if kind == RING:
		r = Rect2(-size.x, -size.x, size.x * 2.0, size.x * 2.0)
	elif kind == FAN:
		var w := sin(minf(size.x, PI * 0.5)) * size.y
		r = Rect2(-w, 0, w * 2.0, size.y)
	elif kind == PATH and not way.is_empty():
		r = Rect2(way[0], Vector2.ZERO)
		for p in way:
			r = r.expand(p)
		r = r.grow(size.x)
	var q := PlaneMesh.new()
	q.size = r.size + Vector2(0.4, 0.4)
	q.center_offset = Vector3(r.get_center().x, 0, r.get_center().y)
	_m.mesh = q
	_mat.set_shader_parameter("size", size)
	if _sparks == null:
		return
	_sparks.emission_box_extents = Vector3(r.size.x * 0.42, 0.02, r.size.y * 0.42)
	_sparks.position = q.center_offset


## A ring round `at`; a lane or a fan begins there and points to `yaw`, like a boss does.
func put(at: Vector3, yaw := 0.0) -> Warn:
	position = at
	rotation.y = yaw
	return self


func from_to(a: Vector3, b: Vector3) -> Warn:
	var long := Vector2(b.x - a.x, b.z - a.z).length()
	if absf(long - size.y) > 0.02:
		size.y = maxf(long, 0.1)
		_shape()
	return put(a, atan2(b.x - a.x, b.z - a.z))


## A line with up to 15 bends.
func along(points: Array) -> Warn:
	put(points[0])
	way.clear()
	size.y = 0.0
	for p: Vector3 in points.slice(0, 16):
		var q := Vector2(p.x - points[0].x, p.z - points[0].z)
		if not way.is_empty():
			size.y += way[-1].distance_to(q)
		way.append(q)
	var all := way.duplicate()
	all.resize(16)
	_mat.set_shader_parameter("way", all)
	_mat.set_shader_parameter("steps", way.size())
	_shape()
	return self


func fill(u: float) -> void:
	full = u
	visible = u >= 0.0
	if _sparks:
		_sparks.emitting = visible
	if visible:
		_mat.set_shader_parameter("fill", minf(u, 1.0))


func _process(delta: float) -> void:
	if visible:
		_run = fmod(_run + delta * (0.6 + clampf(full, 0.0, 1.0) * 2.6), 1.0)
		_mat.set_shader_parameter("run", _run)


## How far a place is outside of the shape; inside it is below 0.
func off(p: Vector3) -> float:
	var q := p - position
	var v := Vector2(q.x, q.z)
	if kind != PATH:
		v = v.rotated(rotation.y) # x to the side, y ahead
	match kind:
		RING:
			return v.length() - size.x
		LANE:
			return maxf(absf(v.x) - size.x, maxf(-v.y, v.y - size.y))
		FAN:
			return maxf(v.length() - size.y, absf(v.x) * cos(size.x) - v.y * sin(size.x))
	var best := 1e6
	for i in way.size() - 1:
		best = minf(best, v.distance_to(Geometry2D.get_closest_point_to_segment(v, way[i], way[i + 1])))
	return best - size.x


## Is this place in it? more: how much room round it counts too.
func has(p: Vector3, more := 0.0) -> bool: return off(p) < more and absf(p.y - position.y) < 1.4


## The closest place outside, with some room to spare. fits: says whether one can stand there.
func way_out(p: Vector3, room := 0.6, fits := Callable()) -> Vector3:
	for r: float in [0.5, 0.9, 1.3, 1.7, 2.2, 2.8, 3.5, 4.4, 5.5]:
		for i in 16:
			var a := TAU * i / 16.0
			var to := p + Vector3(cos(a), 0, sin(a)) * r
			if off(to) >= room and (not fits.is_valid() or fits.call(to)):
				return to
	return p
