class_name Rescue
extends Part
## Stands at one explorer and lets the friend help them up again.

var of := "orange"


func _process(_delta: float) -> void:
	var p: Player = level.players.get(of)
	if p:
		global_position = p.global_position


func prompt(who: String) -> String:
	return "HELP UP" if who != of and level.players[of].down and not level.players[who].down else ""


func host_use(who: String, down: bool) -> void:
	if down and prompt(who) != "":
		level.help_up(of)
