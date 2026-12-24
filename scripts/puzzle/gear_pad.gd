class_name GearPad
extends Machines.TilePad
## A floor plate from which an explorer uses their tool on a Machine. Its word
## appears on the gear button, not on the use button.

var tag := "" ## number or word floating above it


func _ready() -> void:
	reach = 1.15
	if only == "":
		only = machine.logic().who(index)
	var c := Props.who_color(only)
	add_child(Vox.node([[Vector3(0, 0.03, 0), Vector3(1.42, 0.08, 1.42), c.darkened(0.25)], [Vector3(0, 0.06, 0), Vector3(1.16, 0.08, 1.16), Color(0.24, 0.24, 0.32)], [Vector3(0, 0.11, 0), Vector3(0.62, 0.05, 0.16), c, true], [Vector3(0, 0.11, 0), Vector3(0.16, 0.05, 0.62), c, true]], 0.02))
	if tag != "":
		var l := Glyphs.label(tag, 0.42, c.lightened(0.45))
		l.position.y = 0.55
		add_child(l)


func prompt(_who: String) -> String:
	return ""


func tool_prompt(who: String) -> String:
	var p: Player = level.players.get(who)
	return Gear.KINDS[p.gear].word if p and p.gear != "" and who == only and machine.can(who, index) else ""


func ask_word(who: String) -> String:
	return tool_prompt(who)


func host_use(who: String, down: bool) -> void:
	if down and tool_prompt(who) != "":
		level.set_state(id, {"n": state.get("n", 0) + 1})
		machine.tap(who, index)


func apply(_old: Dictionary, instant: bool) -> void:
	if instant or not level.players.has(only):
		return
	var p: Player = level.players[only]
	var to: Vector3 = machine.aim_point(index) - p.global_position
	p.facing = atan2(to.x, to.z)
	p.use_gear()
	Fx.ring(level, global_position + Vector3(0, 0.12, 0), Props.who_color(only), 1.8, 0.3)
