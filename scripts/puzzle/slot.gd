class_name Slot
extends Part
## A numbered plate that holds any one crate.

var number := 1


func _ready() -> void:
	reach = 0.0
	add_child(Vox.node([[Vector3(0, 0.05, 0), Vector3(1.5, 0.10, 1.5), Props.GREY_D], [Vector3(0, 0.10, 0), Vector3(1.2, 0.08, 1.2), Props.TEAL.darkened(0.2)]], 0.03))
	var l := Glyphs.label(str(number), 0.8)
	l.position = Vector3(0, 1.75, -0.7)
	add_child(l)


func held() -> String:
	for w: Part in level.parts.values():
		if w is Weight and w.state.at == "scale" and w.state.on == id:
			return w.id
	return ""


func room() -> bool: return held() == ""
func seat(_w: String) -> Vector3: return global_position + Vector3(0, 0.14, 0)
