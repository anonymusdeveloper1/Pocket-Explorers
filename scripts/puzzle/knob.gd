class_name Knob
extends Part
## A push button that asks a Machine to do move `index`. Its cap has the colour
## of the explorer who may use it.

var machine: Machine
var index := 0
var label := "PUSH"
var caption := ""
var only := ""
var small := false
var glyph := -1
var _cap: MeshInstance3D
var _dip := 0.0


func _ready() -> void:
	reach = 1.25 if small else 1.5
	var c := Props.TEAL if only == "" else Props.who_color(only)
	var h := 0.62 if small else 0.86
	var w := 0.34 if small else 0.62
	add_child(Vox.node([[Vector3(0, h * 0.5, 0), Vector3(w, h, w), Props.GREY], [Vector3(0, h, 0), Vector3(w + 0.12, 0.10, w + 0.12), Props.GREY_D]], 0.04))
	_cap = Vox.node([[Vector3.ZERO, Vector3(w * 0.72, 0.16, w * 0.72), c, true]], 0.02)
	_cap.position.y = h + 0.12
	add_child(_cap)
	if not small:
		body(Vector3(0.6, 1.0, 0.6), Vector3(0, 0.5, 0))
	if caption != "":
		var l := Glyphs.label(caption, 0.34 if small else 0.40, c.lightened(0.45))
		l.position.y = h + (0.55 if small else 0.62)
		add_child(l)
	if glyph >= 0:
		var g := Glyphs.node(glyph, 0.5)
		g.position = Vector3(0, h * 0.55, w * 0.5 + 0.03)
		add_child(g)


func prompt(who: String) -> String:
	return label if (only == "" or only == who) and machine.can(who, index) else ""


func host_use(who: String, down: bool) -> void:
	if down and prompt(who) != "":
		level.set_state(id, {"n": state.get("n", 0) + 1})
		machine.tap(who, index)


func apply(_old: Dictionary, instant: bool) -> void:
	if not instant:
		_dip = 1.0
		Sfx.play("button", 1.0, 0.0, global_position)


func _process(delta: float) -> void:
	_dip = maxf(_dip - delta * 4.0, 0.0)
	_cap.scale.y = 1.0 - _dip * 0.7
