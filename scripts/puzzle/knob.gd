class_name Knob
extends Part
## A push button that asks a Machine to do move `index`. Its cap has the colour
## of the explorer who may use it.

var machine: Machine
var index := 0
var label := "PUSH"
var caption := ""
var picture: Array = [] ## what stands above it, for Glyphs.row. Without one the caption becomes a picture
var way := Vector3.ZERO ## it moves something in this direction: its cap is an arrow
var only := ""
var small := false
var glyph := -1
var _cap: MeshInstance3D
var _sign: Node3D
var _dip := 0.0

const SIGNS := {"START OVER": ["replay"], "CHECK": ["check", ["CHECK"]], "GO!": ["play", ["GO!"]], "roll": ["play", ["ROLL"]], "SEND": ["play", ["SEND"]], "water LEFT": ["waterdrop", "left"], "water RIGHT": ["waterdrop", "right"], "clockwise": ["turn"], "back": ["-turn"]}


func _ready() -> void:
	reach = 1.25 if small else 1.5
	var c := Props.TEAL if only == "" else Props.who_color(only)
	var h := 0.62 if small else 0.86
	var w := 0.34 if small else 0.62
	var top := 0.68 if way != Vector3.ZERO else w + 0.12
	add_child(Vox.node([[Vector3(0, h * 0.5, 0), Vector3(w, h, w), Props.GREY], [Vector3(0, h, 0), Vector3(top, 0.10, top), Props.GREY_D]], 0.04))
	_cap = Glyphs.arrow(way, c) if way != Vector3.ZERO else Vox.node([[Vector3.ZERO, Vector3(w * 0.72, 0.16, w * 0.72), c, true]], 0.02)
	_cap.position.y = h + (0.09 if way != Vector3.ZERO else 0.12)
	add_child(_cap)
	if not small:
		body(Vector3(0.6, 1.0, 0.6), Vector3(0, 0.5, 0))
	if way == Vector3.ZERO and (caption != "" or not picture.is_empty()):
		_sign = Node3D.new()
		_sign.position.y = h + (0.55 if small else 0.66)
		add_child(_sign)
		var signs := picture if not picture.is_empty() else _drawn()
		Glyphs.row(_sign, signs, (0.40 if small else 0.52) * (1.3 if signs.size() == 1 and signs[0] is String else 1.0), c.lightened(0.45))
	if glyph >= 0:
		var g := Glyphs.node(glyph, 0.5)
		g.position = Vector3(0, h * 0.55, w * 0.5 + 0.03)
		add_child(g)


## The caption, as far as a picture can say it.
func _drawn() -> Array:
	if SIGNS.has(caption):
		return SIGNS[caption]
	var a := caption.trim_prefix("to ").split(" to ") # from where to where
	var b: Variant = [a[-1]] if a[-1] != "EXIT" else "flag"
	if caption.begins_with("to "):
		return ["right", b]
	return [[a[0]], "right", b] if a.size() == 2 else [[caption]]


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
