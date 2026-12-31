class_name Mound
extends Knob
## The heap of snow on which the baby penguin waits (TossField). Whoever takes it is the first to throw.

func _ready() -> void: reach = 1.75
func _process(_delta: float) -> void: pass
func apply(_old: Dictionary, _instant: bool) -> void: pass
func prompt(who: String) -> String:
	var f := machine as TossField
	return "GRAB" if f.active() and f.busy <= 0.0 and f.state.s[1] < 0 and not level.players[who].seated() else ""


func ask_word(_who: String) -> String: return "GRAB"


func host_use(who: String, down: bool) -> void:
	if down and prompt(who) != "":
		machine.tap(who, TeamLogic.FOUR.find(who))
