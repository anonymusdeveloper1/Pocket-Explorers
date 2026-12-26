class_name MiniScreen
extends Control
## A tiny phone that shows what a setting changes: the thumbs swap sides, the task folds away, signs open
## or stay shut, the robot speaks or is quiet.

const BODY := Vector2(112, 66)

var kind := "" ## left_handed, task_open, signs, bubbles, vibration
var _k := 0.0
var _t := 0.0
static var _frame: StyleBoxFlat
static var _card: StyleBoxFlat


func _init(kind_: String, on: bool) -> void:
	kind = kind_
	_k = 1.0 if on else 0.0
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = BODY
	if _frame == null:
		_frame = UI.box(Color(1.0, 0.96, 0.86), Color(0.29, 0.12, 0.08), 11, 0, 3)
		_frame.shadow_size = 3
		_card = UI.box(Color(1.0, 0.94, 0.79), Color(0.45, 0.24, 0.14), 4, 0, 2)
		_card.shadow_size = 0


func turn(on: bool) -> void:
	var t := create_tween()
	t.tween_method(func(v: float): _k = v; queue_redraw(), _k, 1.0 if on else 0.0, 0.28).set_trans(Tween.TRANS_CUBIC)
	if kind == "vibration" and on:
		var x := position.x
		for i in 6:
			t.tween_property(self, "position:x", x + (2.5 if i % 2 else -2.5), 0.035)
		t.tween_property(self, "position:x", x, 0.03)


func _draw() -> void:
	if kind == "vibration":
		Icons.draw(self, "phone", BODY * 0.5, 62, Color(1, 1, 1, 1.0 - _k))
		Icons.draw(self, "vibrate", BODY * 0.5, 78, Color(1, 1, 1, _k))
		return
	draw_style_box(_frame, Rect2(Vector2.ZERO, BODY))
	var r := Rect2(9, 6, BODY.x - 18, BODY.y - 12)
	draw_rect(r, Color(0.42, 0.76, 0.96))
	draw_rect(Rect2(r.position.x, r.end.y - 21, r.size.x, 21), Color(0.50, 0.78, 0.16))
	draw_rect(Rect2(r.position.x, r.end.y - 21, r.size.x, 4), Color(0.66, 0.90, 0.26))
	match kind:
		"left_handed": # the ring is the stick, the green one the hand button
			var a := Vector2(lerpf(r.position.x + 18, r.end.x - 18, _k), r.end.y - 18)
			var b := Vector2(lerpf(r.end.x - 18, r.position.x + 18, _k), r.end.y - 18)
			draw_circle(a, 13, Color(0.05, 0.14, 0.18, 0.55), true, -1.0, true)
			draw_arc(a, 13, 0, TAU, 32, UI.CREAM, 2.0, true)
			draw_circle(a, 6, UI.CREAM, true, -1.0, true)
			draw_circle(b, 13, Color(0.03, 0.34, 0.31), true, -1.0, true)
			draw_arc(b, 13, 0, TAU, 32, UI.GOLD, 2.4, true)
			Icons.draw(self, "hold", b, 17)
		"task_open":
			var w := lerpf(0.0, 56.0, _k)
			if w > 4.0:
				draw_rect(Rect2(r.position + Vector2(12, 5), Vector2(w, 17)), Color(0.06, 0.20, 0.24))
				if _k > 0.7:
					draw_rect(Rect2(r.position + Vector2(29, 9), Vector2(30, 3)), UI.GOLD)
					draw_rect(Rect2(r.position + Vector2(29, 15), Vector2(22, 3)), UI.CREAM)
			Icons.draw(self, "compass", r.position + Vector2(14, 14), 25)
			Icons.draw(self, "orange_head", Vector2(r.get_center().x + 12, r.end.y - 14), 24)
		"signs":
			Icons.draw(self, "sign", Vector2(r.position.x + 21, r.end.y - 17), 32)
			Icons.draw(self, "orange_head", Vector2(r.position.x + 45, r.end.y - 12), 20)
			if _k > 0.02:
				var s := Vector2(36, 34) * (0.4 + 0.6 * _k)
				var q := Rect2(Vector2(r.end.x - 22, r.position.y + 25) - s * 0.5, s)
				_card.bg_color.a = _k
				_card.border_color.a = _k
				draw_style_box(_card, q)
				for i in 3:
					draw_rect(Rect2(q.position + Vector2(6, 7 + i * 8) * (0.4 + 0.6 * _k), Vector2(24 - i * 5, 3) * _k), Color(0.55, 0.32, 0.18, _k))
		"bubbles":
			Icons.draw(self, "ai_head", Vector2(r.position.x + 26, r.end.y - 19), 34)
			if _k > 0.02:
				Icons.draw(self, "speech", Vector2(r.position.x + 64, r.position.y + 17), 40 * (0.4 + 0.6 * _k), Color(1, 1, 1, _k))
		_: # a new switch without a picture of its own yet
			Icons.draw(self, kind, r.get_center(), 44, Color(1, 1, 1, 0.45 + 0.55 * _k))
