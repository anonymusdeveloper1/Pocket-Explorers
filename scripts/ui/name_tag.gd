class_name NameTag
extends Control
## The plate over an explorer in the room: its name, whose it is, how many challenges they have won, and a green tick
## when it is taken.

var who := "": ## the part, see Cast. Another one, or another figure: it is painted anew
	set(v):
		who = v
		queue_redraw()
var role := "" ## "", "you", "friend" or "ai"
var won := -1 ## challenges won by whoever has it, -1: not shown
var _chip: KitChip
var _cups: KitChip
var _tick: KitTick


func _init(name_ := "") -> void:
	who = name_
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(196, 90)
	size = custom_minimum_size


func _ready() -> void:
	_chip = UI.chip("", "paper", "", 18)
	add_child(_chip)
	_cups = UI.chip("", "navy", "trophy", 16)
	add_child(_cups)
	_tick = UI.check_tile(false, 40)
	_tick.position = Vector2(170, 32)
	add_child(_tick)
	pivot_offset = Vector2(98, 90)
	_place()


func turn(to: String, won_ := -1) -> void:
	if won_ != won:
		won = won_
		_place()
	if to != role:
		role = to
		_place()
		if role != "":
			scale = Vector2.ONE * 1.18
			create_tween().tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _place() -> void:
	_chip.visible = role != ""
	_chip.text = {"": "", "you": "YOU", "friend": "FRIEND", "ai": "AI"}[role]
	_chip.kind = {"": "paper", "you": "green", "friend": "paper", "ai": "teal"}[role]
	_chip.pic = "ai_head" if role == "ai" else ""
	_chip.size = _chip.custom_minimum_size
	_cups.visible = role != "" and won >= 0
	_cups.text = str(won)
	_cups.size = _cups.custom_minimum_size
	var w := _chip.size.x + (_cups.size.x + 5.0 if _cups.visible else 0.0) # both in the middle
	_chip.position = Vector2(98 - w * 0.5, 2)
	_cups.position = Vector2(98 + w * 0.5 - _cups.size.x, 2 + (_chip.size.y - _cups.size.y) * 0.5)
	_tick.visible = role != ""
	_tick.turn(role != "")


func _draw() -> void:
	KitBox.stamp(get_canvas_item(), "glass", Rect2(4, 34, 188, 42))
	KitBox.stamp(get_canvas_item(), "tip", Rect2(87, 73.5, 22, 14))
	UI.write(self, Cast.name_of(who) if who != "" else "", Rect2(12, 34, 172, 41), 23, UI.CREAM, Color(0, 0, 0, 0.4))
