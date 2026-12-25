class_name Fence
extends Part
## A low rail that keeps explorers out of the way of a boss, with an unseen wall above it. When the
## boss is beaten it sinks into the floor.

var from := Vector3.ZERO
var to := Vector3.ZERO
var col := Color(0.72, 0.46, 0.30)
var _rail: Node3D
var _wall: CollisionShape3D
var _up := 1.0


func _ready() -> void:
	reach = 0.0
	var way := to - from
	var long := way.length()
	var n := int(ceil(long / 1.6))
	var b := []
	for i in n + 1:
		b.append([Vector3(long * i / n, 0.42, 0), Vector3(0.22, 0.84, 0.22), Props.GREY_D])
		b.append([Vector3(long * i / n, 0.88, 0), Vector3(0.30, 0.12, 0.30), Props.GOLD])
		if i < n:
			for y: float in [0.34, 0.66]:
				b.append([Vector3(long * (i + 0.5) / n, y, 0), Vector3(long / n - 0.18, 0.13, 0.12), col])
	_rail = Vox.node(b, 0.025)
	_rail.rotation.y = -atan2(way.z, way.x)
	add_child(_rail)
	var s := StaticBody3D.new()
	s.collision_layer = Level.UNSEEN
	var box := BoxShape3D.new()
	box.size = Vector3(long + 0.3, 9.0, 0.3)
	_wall = CollisionShape3D.new()
	_wall.shape = box
	_wall.position = way * 0.5 + Vector3(0, 4.5, 0)
	_wall.rotation.y = _rail.rotation.y
	s.add_child(_wall)
	add_child(s)


func apply(old: Dictionary, instant: bool) -> void:
	_wall.set_deferred("disabled", not state.up)
	if instant:
		_up = 1.0 if state.up else 0.0
		_process(0.0) # one that begins lowered is not seen for a moment
	elif old.get("up", true) != state.up:
		Sfx.play("slab", 0.8, 0.0, global_position + (to - from) * 0.5)
	if level.companion: # its map of the floor has changed
		var r := Rect2(global_position.x, global_position.z, 0, 0).expand(Vector2(global_position.x + to.x - from.x, global_position.z + to.z - from.z))
		level.companion.remap(r.grow(1.5))


func _process(delta: float) -> void:
	_up = move_toward(_up, 1.0 if state.up else 0.0, delta * 0.9)
	_rail.position.y = -1.05 * (1.0 - smoothstep(0.0, 1.0, _up))
	_rail.visible = _up > 0.01
