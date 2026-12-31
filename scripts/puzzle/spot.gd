class_name Spot
extends Knob
## A place where one only has to stand (SpotField). It has no button and looks like nothing: it is there for whoever wants to
## walk to it, the AI, the hints and the tests.


func _ready() -> void: reach = 1.0
func _process(_delta: float) -> void: pass
func prompt(_who: String) -> String: return ""
func ask_word(_who: String) -> String: return "STAND"
func apply(_old: Dictionary, _instant: bool) -> void: pass
