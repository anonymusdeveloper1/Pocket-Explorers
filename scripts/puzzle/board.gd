class_name Board
extends Part
## A notice board. Its text opens on the phone of whoever stands near it. When
## `only` is set, the other explorer just sees scrambled runes, so the two have
## to talk. A line is an Array of Strings and symbol numbers.

var title := "How it works"
var only := ""
var lines: Array = []
var source := Callable() ## for text that changes with the round


func _ready() -> void:
	reach = 2.6
	var c := Props.GOLD if only == "" else Props.who_color(only)
	add_child(Vox.node([[Vector3(-0.62, 0.55, 0), Vector3(0.16, 1.1, 0.16), Props.WOOD_D], [Vector3(0.62, 0.55, 0), Vector3(0.16, 1.1, 0.16), Props.WOOD_D], [Vector3(0, 1.25, 0), Vector3(1.75, 1.05, 0.16), Props.WOOD], [Vector3(0, 1.25, 0.07), Vector3(1.5, 0.82, 0.08), Color(1.0, 0.93, 0.78)], [Vector3(0, 1.84, 0), Vector3(1.9, 0.16, 0.26), c]], 0.03))
	var b := []
	for i in 3:
		b.append([Vector3(-0.1 + (i % 2) * 0.1, 1.45 - i * 0.2, 0.13), Vector3(0.95 - i * 0.14, 0.07, 0.03), c.darkened(0.25)])
	add_child(Vox.node(b, 0.0))
	var mark := Glyphs.label("?" if only == "" else only.substr(0, 1).to_upper(), 0.6, c.lightened(0.25))
	mark.position = Vector3(0, 2.35, 0)
	add_child(mark)
	body(Vector3(1.7, 1.8, 0.3), Vector3(0, 0.9, 0))


func readable(who: String) -> bool:
	return only == "" or only == who


func text(who: String) -> Array:
	if readable(who) and source.is_valid():
		return source.call()
	return lines if readable(who) else [["Only %s can read these runes." % only.capitalize()], ["Ask what they say!"]]
