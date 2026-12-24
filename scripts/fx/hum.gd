class_name Hum
extends AudioStreamPlayer3D
## A sound for as long as its parent moves. It fades in when the parent starts to
## slide or turn, follows the speed, and ends with a knock when the parent stops.

var full := 2.0 ## speed at which it is loudest, in metres per second (or radians)
var stop_sound := ""
var gain := 0.0
var hush := 0.0
var _last := Transform3D()
var _level := 0.0
var _still := 0.0
var _moved := 0.0


static func on(n: Node3D, loop: String, db := 0.0, at_speed := 2.0, end_sound := "") -> Hum:
	var h := Hum.new()
	h.stream = Sfx.loop_stream(loop)
	h.gain = db
	h.full = at_speed
	h.stop_sound = end_sound
	n.add_child(h)
	return h


func _ready() -> void:
	bus = "World"
	unit_size = 11.0
	max_db = 2.0
	max_distance = 60.0
	attenuation_filter_cutoff_hz = 20500.0
	panning_strength = 0.8
	volume_db = -60.0
	_last = _now()


func _now() -> Transform3D:
	return (get_parent() as Node3D).global_transform


func _physics_process(delta: float) -> void:
	var t := _now()
	var v := maxf(t.origin.distance_to(_last.origin), _last.basis.x.normalized().distance_to(t.basis.x.normalized())) / delta
	_last = t
	if v > 40.0: # placed somewhere else, not moved
		return
	_still = 0.0 if v > 0.03 else _still + delta
	_moved = _moved + delta if v > 0.03 else _moved
	var want := clampf(v / full, 0.0, 1.0)
	want = 0.35 + 0.65 * want if v > 0.03 else 0.0
	_level = move_toward(_level, want, delta * (9.0 if want > _level else 7.0))
	if _level > 0.01 and Settings.sfx > 0.01:
		if not playing and stream:
			play(randf() * stream.get_length() * 0.8)
			Sfx.report(stream)
		volume_db = gain + linear_to_db(_level)
		pitch_scale = 0.86 + 0.22 * _level
	elif playing:
		stop()
	if _still > 0.05 and _moved > 0.0:
		if _moved > 0.12 and stop_sound != "":
			Sfx.play(stop_sound, 1.0, 0.0, t.origin)
		_moved = 0.0
