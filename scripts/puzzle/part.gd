class_name Part
extends Node3D
## Base of every networked puzzle object. The host owns `state` and sends each
## change to both phones; `apply` turns it into visuals and collisions.

var id := ""
var level: Level
var state := {}
var reach := 1.75


func setup(l: Level, part_id: String, pos: Vector3, first := {}) -> Part:
	level = l
	id = part_id
	name = part_id
	position = pos
	state = first.duplicate(true)
	set_meta("first", first.duplicate(true))
	return self


## Label for the action button, or "" when this explorer can not use it now.
func prompt(_who: String) -> String:
	return ""


## The word on the button this part answers to, use or gear.
func ask_word(who: String) -> String:
	return prompt(who)


## Host only.
func host_use(_who: String, _down: bool) -> void:
	pass


func apply(_old: Dictionary, _instant: bool) -> void:
	pass


func use_point() -> Vector3:
	return global_position


func body(size: Vector3, pos: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var s := BoxShape3D.new()
	s.size = size
	var c := CollisionShape3D.new()
	c.shape = s
	c.position = pos
	b.add_child(c)
	add_child(b)
	return b
