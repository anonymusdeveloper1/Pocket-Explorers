class_name Plate
extends Part
## Pressure plate: down while an explorer stands on it.

var _top: MeshInstance3D


func _ready() -> void:
	add_child(Vox.node([[Vector3(0, 0.04, 0), Vector3(1.8, 0.08, 1.8), Props.GREY_D]], 0.02))
	_top = Vox.node([[Vector3(0, 0.12, 0), Vector3(1.45, 0.14, 1.45), Props.TEAL], [Vector3(0, 0.20, 0), Vector3(0.7, 0.04, 0.7), Props.TEAL.lightened(0.4), true]], 0.03)
	add_child(_top)


func host_check() -> void:
	var on := false
	for p: Player in level.players.values():
		var d := p.global_position - global_position
		if Vector2(d.x, d.z).length() < 0.95 and absf(d.y) < 0.5 and p.grounded():
			on = true
	if on != state.get("down", false):
		level.set_state(id, {"down": on})


func apply(old: Dictionary, instant: bool) -> void:
	if not instant and old.get("down", false) != state.get("down", false):
		Sfx.play("plate", 1.0 if state.down else 1.2, 0.0, global_position)
		if state.down:
			Fx.ring(level, global_position + Vector3(0, 0.15, 0), Props.TEAL, 2.4)


func _process(delta: float) -> void:
	_top.position.y = lerpf(_top.position.y, -0.09 if state.get("down", false) else 0.0, 1.0 - exp(-14.0 * delta))
