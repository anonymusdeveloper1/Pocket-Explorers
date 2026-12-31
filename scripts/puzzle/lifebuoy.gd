class_name Lifebuoy
extends Knob
## A lifebuoy that floats at a corner of every island in Season Shore. Whoever doesn't get any further swims back to the shore with it.

var place := 1
var _ring := Node3D.new()


func field() -> YearField: return machine as YearField


func _ready() -> void:
	reach = SeasonBell.REACH
	set_meta("optional", true)
	add_child(_ring)
	_ring.add_child(Vox.node(boxes(), 0.03))


static func boxes() -> Array:
	var b := []
	for i in 12:
		var a := TAU * i / 12.0
		b.append([Vector3(cos(a), 0, sin(a)) * 0.40, Vector3(0.24, 0.20, 0.24), Color(0.95, 0.27, 0.24) if i % 3 == 0 else Color(0.98, 0.97, 0.94)])
	return b.map(func(q): return [q[0] * 0.8, q[1] * 0.8, q[2]])


func prompt(who: String) -> String:
	return "SWIM" if visible and field().active() and field().place_of(level.players[who].global_position) == place else ""


func ask_word(who: String) -> String: return prompt(who)


func host_use(who: String, down: bool) -> void:
	if down and prompt(who) != "":
		machine.press(who, 4 + TeamLogic.FOUR.find(who))


func apply(_old: Dictionary, _instant: bool) -> void: pass


func _process(_delta: float) -> void:
	_ring.position.y = YearField.WATER_Y + 0.05 + 0.03 * sin(level.clock * 1.7 + place)
	_ring.rotation = Vector3(0.07 * sin(level.clock * 1.3 + place), place * 1.1, 0.07 * cos(level.clock * 1.1))
