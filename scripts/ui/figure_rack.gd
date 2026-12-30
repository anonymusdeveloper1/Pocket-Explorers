class_name FigureRack
extends VBoxContainer
## Beside an explorer in the camp: the heads of all who could play this part. A tap changes the figure (Cast). Only whoever
## plays the part sees it, and the host also for the AI.

var who := ""
var _heads := {}


func _init(who_: String) -> void:
	who = who_
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	for f: String in Cast.choices(who):
		var b := UI.button("", "paper", 20, Vector2(88, 88), "=%s_face" % f) # = : this head, whoever plays the part now
		b.pic_size = 66.0
		b.pressed.connect(func():
			get_parent().set_meta("stay", true)
			Net.dress(who, f))
		add_child(b)
		_heads[f] = b
	size = get_combined_minimum_size()


func refresh() -> void:
	var on := Net.may_dress(who)
	if on and not visible:
		UI.pop(self)
	visible = on
	for f: String in _heads:
		var b: KitButton = _heads[f]
		b.disabled = not Net.may_look(who, f) # the other one is that already
		var k := "green" if Cast.figure(who) == f else "paper"
		if b.kind != k:
			b.kind = k
