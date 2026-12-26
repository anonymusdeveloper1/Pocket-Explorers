class_name NameTag
extends Control
## The plate over an explorer in the room: its name, whose it is, and a green tick when it is taken.

var who := ""
var role := "" ## "", "you", "friend" or "ai"
var _chip: KitChip
var _tick: KitTick


func _init(name_: String) -> void:
	who = name_
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(196, 90)
	size = custom_minimum_size


func _ready() -> void:
	_chip = UI.chip("", "paper", "", 18)
	add_child(_chip)
	_tick = UI.check_tile(false, 40)
	_tick.position = Vector2(170, 32)
	add_child(_tick)
	pivot_offset = Vector2(98, 90)
	_place()


func turn(to: String) -> void:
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
	_chip.position = Vector2(98 - _chip.size.x * 0.5, 2)
	_tick.visible = role != ""
	_tick.turn(role != "")


func _draw() -> void:
	KitBox.stamp(get_canvas_item(), "glass", Rect2(4, 34, 188, 42))
	KitBox.stamp(get_canvas_item(), "tip", Rect2(87, 73.5, 22, 14))
	UI.write(self, who.capitalize(), Rect2(12, 34, 172, 41), 23, UI.CREAM, Color(0, 0, 0, 0.4))
