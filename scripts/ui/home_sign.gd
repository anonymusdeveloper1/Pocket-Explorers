class_name HomeSign
extends Control
## The sign post of the first screen: three boards, three ways into the game.

signal picked(way: String)

const BOARDS := [["CREATE ROOM", "gold", "camp", -1.7, "create", 70.0], ["JOIN BY CODE", "teal", "radio", 1.2, "join", 72.0], ["PLAY WITH AI", "lila", "ai_head", -0.9, "ai", 84.0]]
const HIGH := 104.0


func _init() -> void:
	custom_minimum_size = Vector2(472, 3 * HIGH + 84.0)
	size = custom_minimum_size
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	var alive := create_tween().set_loops() # now and then one of the pictures moves
	alive.tween_interval(1.6)
	for i in BOARDS.size():
		var d: Array = BOARDS[i]
		var wood := PanelContainer.new()
		var f := KitBox.make("frame", Vector4(34, 10, 34, 21), 0.6)
		f.grain = KitBox.Grain.FRAME
		f.screws = 4
		wood.add_theme_stylebox_override("panel", f)
		wood.mouse_filter = MOUSE_FILTER_IGNORE
		var b := UI.button(d[0], d[1], 27, Vector2(396, 78), d[2])
		b.pic_size = d[5]
		b.go = true
		b.pressed.connect(func(): picked.emit(d[4]))
		alive.tween_property(b, "nod", 1.0, 0.62).from(0.0)
		alive.tween_interval(1.5)
		wood.add_child(b)
		add_child(wood)
		wood.size = Vector2(464, HIGH + 5.0)
		wood.position = Vector2(4, 6 + i * HIGH)
		wood.pivot_offset = wood.size * 0.5
		wood.rotation_degrees = d[3]
	var grass := Control.new() # in front of the posts
	grass.mouse_filter = MOUSE_FILTER_IGNORE
	grass.draw.connect(func():
		KitBox.stamp(grass.get_canvas_item(), "bush_l", Rect2(16, size.y - 76, 136, 78))
		KitBox.stamp(grass.get_canvas_item(), "bush_r", Rect2(306, size.y - 76, 90, 78)))
	add_child(grass)


func _draw() -> void:
	for x: float in [80.0, 334.0]:
		KitBox.stamp(get_canvas_item(), "post", Rect2(x, 0, 46, size.y + 12))
