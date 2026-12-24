class_name Bridge
extends Part
## A drawbridge hinged on the near bank. state.down lowers it.

var length := 6.0
var open := 0.0
var _pivot: Node3D
var _shape: CollisionShape3D


func _ready() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)
	var b := []
	var r := RandomNumberGenerator.new()
	r.seed = 2
	var n := 12
	for i in n:
		b.append([Vector3((i + 0.5) * length / n, -0.08, 0), Vector3(length / n - 0.03, 0.16, 2.5), Color(0.86, 0.47, 0.20).darkened(r.randf() * 0.16)])
	for z: float in [-0.95, 0.95]:
		b.append([Vector3(length * 0.5, -0.24, z), Vector3(length, 0.18, 0.24), Props.WOOD_D])
	_pivot.add_child(Vox.node(b, 0.025))
	var sb := StaticBody3D.new()
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(length + 0.3, 0.3, 2.5)
	_shape.shape = box
	_shape.position = Vector3(length * 0.5, -0.15, 0)
	sb.add_child(_shape)
	add_child(sb)
	for x: float in [-0.35, length + 0.35]:
		for z: float in [-1.7, 1.7]:
			var post := Vox.node([[Vector3(0, -0.2, 0), Vector3(0.62, 2.2, 0.62), Props.WOOD_D], [Vector3(0, 1.05, 0), Vector3(0.74, 0.42, 0.74), Props.GOLD], [Vector3(0, 1.38, 0), Vector3(0.52, 0.32, 0.52), Props.GREY], [Vector3(0, 0.45, 0.30 * signf(z)), Vector3(0.36, 0.7, 0.2), Props.GREY]], 0.05)
			post.position = Vector3(x, 0, z)
			add_child(post)
			body(Vector3(0.6, 2.4, 0.6), Vector3(x, 0.6, z))
	Hum.on(_pivot, "loop_bridge", 2.0, 1.2, "timber")
	_pose()


func apply(old: Dictionary, instant: bool) -> void:
	if instant:
		open = 1.0 if state.get("down", false) else 0.0
		_pose()
	elif state.get("latched", false) and not old.get("latched", false):
		Sfx.play("solved", 1.0, -2.0)
		for i in 3:
			Fx.sparkle(level, global_position + Vector3(1.0 + i * 2.0, 0.3, 0), Props.GOLD, 14)
	elif old.get("down", false) != state.get("down", false):
		Sfx.play("bridge", 1.0, 0.0, global_position)


func _physics_process(delta: float) -> void:
	var goal := 1.0 if state.get("down", false) else 0.0
	if open == goal:
		return
	var was := open
	open = move_toward(open, goal, delta / 1.1)
	if open == 1.0 and was < 1.0:
		Fx.dust(level, global_position + Vector3(length, 0, 0), 16)
		level.shake(0.18)
	_pose()


func _pose() -> void:
	_pivot.rotation.z = (1.0 - open * open) * 1.32
	_shape.disabled = open < 0.96
