class_name Gate
extends Part
## Stone arch with golden doors that swing open. Spans the Z axis.

var _doors: Array[MeshInstance3D]
var _hinges: Array[Node3D] = []
var _shape: CollisionShape3D
var _open := 0.0
var _ray: Node3D


func _ready() -> void:
	var a := Props.arch()
	a.rotation.y = PI / 2
	add_child(a)
	body(Vector3(1.0, 9.0, 0.9), Vector3(0, 4.5, 1.62)) # tall, so nobody hops over from a ledge
	body(Vector3(1.0, 9.0, 0.9), Vector3(0, 4.5, -1.62))
	_doors = Props.gate_doors()
	for i in 2:
		var h := Node3D.new()
		h.position = Vector3(0, 0, 1.2 if i == 0 else -1.2)
		h.rotation.y = PI / 2
		_doors[i].position = Vector3(1.2 if i == 0 else -1.2, 0, 0)
		h.add_child(_doors[i])
		add_child(h)
		_hinges.append(h)
	Hum.on(_hinges[0], "loop_gate", 3.0, 1.2, "thunk")
	var sb := body(Vector3(0.4, 9.0, 2.5), Vector3(0, 4.5, 0))
	_shape = sb.get_child(0)
	add_child(Props.light(Vector3(0, 2.6, 0), Color(1.0, 0.80, 0.35), 1.6, 5.5))
	_ray = Props.sun_ray(Vector2(2.4, 4.5), 0.45)
	_ray.rotation = Vector3(-PI / 2, PI / 2, 0)
	_ray.position = Vector3(-2.2, 0.06, 0)
	_ray.visible = false
	add_child(_ray)


func apply(old: Dictionary, instant: bool) -> void:
	var o: bool = state.get("open", false)
	_shape.set_deferred("disabled", o)
	_ray.visible = o
	if instant:
		_open = 1.0 if o else 0.0
	elif o and not old.get("open", false):
		Sfx.jingle("gate", 1.8)
		Settings.buzz(60)
		level.shake(0.25)
		Fx.dust(level, global_position, 24)
		Fx.sparkle(level, global_position + Vector3(0, 2.0, 0), Props.GOLD, 46)


func _process(delta: float) -> void:
	_open = move_toward(_open, 1.0 if state.get("open", false) else 0.0, delta / 1.3)
	var e := _open * _open * (3.0 - 2.0 * _open) * 1.75
	_hinges[0].rotation.y = PI / 2 - e
	_hinges[1].rotation.y = PI / 2 + e
