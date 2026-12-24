class_name Socket
extends Part
## An outlined plate that accepts one weight shape.

var shape := "cube"
var _symbol: Node3D
var _t := 0.0


func _ready() -> void:
	var v := Props.socket(shape)
	add_child(v)
	_symbol = v.get_node("Symbol")


func apply(old: Dictionary, instant: bool) -> void:
	if state.get("filled", "") != "" and old.get("filled", "") == "" and not instant:
		var c: Color = Props.shape_color(shape)
		Fx.ring(level, global_position + Vector3(0, 0.2, 0), c, 3.2, 0.7)
		Fx.sparkle(level, global_position + Vector3(0, 0.8, 0), c, 40)
		Sfx.jingle("solved", 1.4)
		Settings.buzz(40)
		level.shake(0.12)


func _process(delta: float) -> void:
	_t += delta
	var full: bool = state.get("filled", "") != ""
	_symbol.position.y = 0.0 if full else 0.03 + 0.03 * sin(_t * 3.0)
	_symbol.scale = Vector3(1.25, 1, 1.25) * (1.0 if full else 1.0 + 0.05 * sin(_t * 3.0))
