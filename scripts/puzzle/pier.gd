class_name Pier
extends Knob
## The stone at one end of a bridge of light (BeamField). GLIDE carries whoever stands here over to the other end, as long as the
## one whose colour the bridge has stands at one of its ends, and it is not their own bridge.

var end := 0 ## 0 or 1
var _stone: Node3D
var _arrow: MeshInstance3D


func field() -> BeamField: return machine as BeamField
func bridge() -> Array: return field().b().cfg.line[index]
func node() -> int: return bridge()[end]
func move_of(who: String) -> int: return TeamLogic.FOUR.find(who) * field().b().cfg.line.size() + index


func _ready() -> void:
	reach = 1.35
	set_meta("optional", true)
	var c := Props.who_color(only)
	_stone = Vox.node([[Vector3(0, 0.05, 0), Vector3(1.20, 0.12, 1.20), Props.GREY], [Vector3(0, 0.10, 0), Vector3(0.96, 0.10, 0.96), c]], 0.03)
	add_child(_stone)
	var out: Vector3 = field().tip(index, end) - field().tip(index, 1 - end)
	_arrow = Glyphs.arrow(-out.normalized(), Color.WHITE)
	_arrow.position.y = 0.20
	_arrow.scale = Vector3(0.9, 0.4, 0.9)
	add_child(_arrow)


func prompt(who: String) -> String:
	return "GLIDE" if field().open() and not level.players[who].seated() and field().state.s[TeamLogic.FOUR.find(who)] == node() else ""


func ask_word(who: String) -> String: return prompt(who)


func host_use(who: String, down: bool) -> void:
	if down and prompt(who) != "":
		machine.tap(who, move_of(who))


func apply(_old: Dictionary, _instant: bool) -> void: pass


func _process(_delta: float) -> void:
	var on := field().shines(index)
	_arrow.material_override = Vox.glow(Color(1.0, 0.98, 0.90) if on else Color(0.30, 0.32, 0.40), 1.8 if on else 0.05)
