class_name FigureRack
extends HBoxContainer
## Below a place in the camp: the heads of all four figures. A tap, and whoever stands there is that one. Only for your own
## place, and for the owner of the room also for that of the AI. A figure that is taken is grey.

var place := 0
var _heads := {}


func _init(place_: int) -> void:
	place = place_
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	for f: String in Cast.FIGURES:
		var b := UI.button("", "paper", 20, Vector2(82, 84), "=%s_face" % f) # = : this head, whoever plays the part now
		b.pic_size = 62.0
		b.pressed.connect(func(): Net.pick(f, _who()))
		add_child(b)
		_heads[f] = b
	size = get_combined_minimum_size()


## The peer who stands there, 0 for nobody.
func _who() -> int:
	var part := Net.part_at(place)
	return Net.owner_of(part) if part != "" else 0


func refresh() -> void:
	var o := _who()
	var on := Net.may_pick(o)
	if on and not visible:
		UI.pop(self)
	visible = on
	for f: String in _heads:
		var b: KitButton = _heads[f]
		b.disabled = Net.is_taken(f, o)
		var k := "green" if Net.figure_of(o) == f else "paper"
		if b.kind != k:
			b.kind = k
