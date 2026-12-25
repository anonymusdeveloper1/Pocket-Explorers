class_name Links
extends Node3D
## A chain between two places, such as from the grapple hook to what it holds. Call `span` in every
## picture; without it the chain is hidden.

var _all: Array[Node3D] = []


func _init(count := 16) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	for k in count:
		var n := Vox.node([[Vector3.ZERO, Vector3(0.14, 0.07, 0.30), Gear.STEEL], [Vector3.ZERO, Vector3(0.05, 0.10, 0.16), Gear.STEEL.darkened(0.3)]], 0.01)
		add_child(n)
		_all.append(n)


func span(a: Vector3, b: Vector3, slack := 0.25) -> void:
	visible = a.distance_to(b) > 0.2
	if not visible:
		return
	for k in _all.size():
		var u := (k + 0.5) / _all.size()
		_all[k].global_position = a.lerp(b, u) - Vector3(0, sin(PI * u) * slack, 0)
		_all[k].look_at(b + Vector3(0, 0.001, 0), Vector3.UP if k % 2 else Vector3(0.7, 0.7, 0))
