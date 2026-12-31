class_name SeasonBell
extends Knob
## A bell of Season Shore (YearField). Whoever rings it brings their own season. It hangs over the water at a corner of its island;
## the one of the shore stands on the ground.

const REACH := 2.4

var place := 0 ## on which island
var _swing := 0.0
var _hang := Node3D.new()


func field() -> YearField: return machine as YearField


func _ready() -> void:
	reach = REACH if place > 0 else 1.9
	set_meta("optional", true)
	var b := []
	if place > 0: # a small pier of stones
		b.append_array([[Vector3(0, -0.55, 0), Vector3(1.0, 0.9, 1.0), Props.GREY_D, false, "stone"], [Vector3(0, -0.08, 0), Vector3(0.86, 0.16, 0.86), Props.GREY, false, "stone"]])
	else:
		b.append([Vector3(0, 0.08, 0), Vector3(1.2, 0.16, 0.8), Props.GREY, false, "stone"])
	for x: float in [-0.42, 0.42]:
		b.append([Vector3(x, 0.92, 0), Vector3(0.15, 1.78, 0.15), Props.WOOD_D, false, "wood"])
	b.append_array([[Vector3(0, 1.78, 0), Vector3(1.16, 0.15, 0.2), Props.WOOD, false, "wood"], [Vector3(0, 1.94, 0), Vector3(1.34, 0.14, 0.62), Props.WOOD_D, false, "wood"], [Vector3(0, 2.05, 0), Vector3(1.0, 0.12, 0.42), Props.WOOD, false, "wood"]])
	add_child(Vox.node(b, 0.03))
	_hang.position.y = 1.68
	add_child(_hang)
	_hang.add_child(Vox.node(bell_boxes(), 0.03))
	if place == 0:
		body(Vector3(1.1, 1.9, 0.5), Vector3(0, 0.95, 0))


static func bell_boxes() -> Array:
	var g := Props.GOLD
	return [[Vector3(0, -0.07, 0), Vector3(0.10, 0.14, 0.10), Props.GREY_D], [Vector3(0, -0.20, 0), Vector3(0.26, 0.16, 0.26), g.lightened(0.12)], [Vector3(0, -0.38, 0), Vector3(0.40, 0.24, 0.40), g], [Vector3(0, -0.55, 0), Vector3(0.54, 0.12, 0.54), g.darkened(0.08)], [Vector3(0, -0.66, 0), Vector3(0.13, 0.12, 0.13), Props.WOOD_D]]


func prompt(who: String) -> String:
	if is_queued_for_deletion() or not visible or not field().active() or field().place_of(level.players[who].global_position) != place:
		return ""
	return "RING" if field().can_ring(TeamLogic.FOUR.find(who)) else ""


func ask_word(who: String) -> String: return prompt(who)


func host_use(who: String, down: bool) -> void:
	if down and prompt(who) != "":
		machine.press(who, TeamLogic.FOUR.find(who))


func apply(_old: Dictionary, _instant: bool) -> void: pass


func ring(k: int) -> void:
	_swing = 1.0
	Sfx.play("bell", [0.88, 1.18, 1.40, 1.04][k], 1.0, global_position)


func _process(delta: float) -> void:
	_swing = move_toward(_swing, 0.0, delta * 0.55)
	_hang.rotation.x = sin((1.0 - _swing) * 26.0) * 0.75 * _swing * _swing
