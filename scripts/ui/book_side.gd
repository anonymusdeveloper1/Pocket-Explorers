class_name BookSide
extends Control
## One of the two at the side of the challenge book: the head, whose it is, how many challenges they have won, who
## picks, and in a speech bubble the challenge they would like to play. A tap on the bubble opens that one. With three
## friends each of them has only a small plate, and the wish is in it.

signal go_there(id: String)

const WIDE := 148.0
const PLATE := 150.0
const LOW := 146.0 ## a small one
const BUBBLE := Rect2(4, 196, 140, 124)

var who := "orange"
var you := true
var picks := false ## this one decides
var small := false ## one of several friends
var won := 0 ## challenges
var of := 13
var away := false ## the line to them is broken
var wish := "" ## id of the challenge they would like
var wish_name := ""
var _pic: Texture2D
var _k := 0.0 ## the bubble jumps in
var _t := 0.0


func _init(who_: String, you_: bool, picks_: bool, small_ := false) -> void:
	small = small_
	who = who_
	you = you_
	picks = picks_
	size = Vector2(WIDE, LOW if small else 330.0)
	custom_minimum_size = size
	mouse_filter = MOUSE_FILTER_IGNORE
	var tap := Button.new() # over the bubble
	tap.name = "Bubble"
	tap.focus_mode = FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		tap.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	tap.position = BUBBLE.position
	tap.size = BUBBLE.size
	tap.pressed.connect(func():
		Sfx.play("click")
		go_there.emit(wish))
	add_child(tap)
	tap.visible = false


## Says whether there is a new wish.
func want(id: String, title: String) -> bool:
	if id == wish:
		return false
	wish = id
	wish_name = title
	_pic = ChallengeBook.small(ChallengeBook.paths(id)[0]) if id != "" else null
	_k = 0.0
	get_node("Bubble").visible = id != ""
	queue_redraw()
	return id != ""


func _process(delta: float) -> void:
	_t += delta
	if wish != "" or away:
		_k = minf(_k + delta * 3.0, 1.0)
		queue_redraw()


func _draw_small() -> void:
	var mid := WIDE * 0.5
	KitBox.stamp(get_canvas_item(), "navy", Rect2(8, 0, WIDE - 16, LOW))
	Icons.draw(self, who + "_head", Vector2(mid, 37), 64)
	_tag(Vector2(mid, 78), "PICKS" if picks else "FRIEND", "gold" if picks else "paper", "point" if picks else "", 14)
	if wish == "":
		Icons.draw(self, "trophy", Vector2(mid - 26, 115), 28)
		UI.write(self, "%d/%d" % [won, of], Rect2(mid - 9, 101, 62, 28), 18, UI.CREAM, Color(0, 0, 0, 0.4), HORIZONTAL_ALIGNMENT_LEFT)
		return
	var hop := 0.7 + 0.3 * sin(_k * PI * 0.5) + 0.16 * sin(_k * PI)
	var r := Rect2(-38, -21, 76, 42)
	draw_set_transform(Vector2(mid, 115), 0.0, Vector2.ONE * hop)
	KitBox.stamp(get_canvas_item(), "paper_s", r.grow(4.0))
	draw_texture_rect(_pic, r, false)
	Icons.draw(self, "heart", Vector2(40, -14), 30)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if small:
		_draw_small()
		return
	var ci := get_canvas_item()
	var mid := WIDE * 0.5
	KitBox.stamp(ci, "navy", Rect2(8, 0, WIDE - 16, PLATE))
	Icons.draw(self, who + "_head", Vector2(mid, 46), 78, Color(0.35, 0.38, 0.42, 0.8) if away else Color.WHITE)
	if away:
		Icons.draw(self, "wifi_off", Vector2(mid + 32, 66 + sin(_t * 3.0) * 2.0), 40)
	_tag(Vector2(mid, 98), "YOU" if you else "FRIEND", "green" if you else "paper", "", 15)
	Icons.draw(self, "trophy", Vector2(mid - 30, 125), 26)
	UI.write(self, "%d/%d" % [won, of], Rect2(mid - 14, 111, 62, 28), 18, UI.CREAM, Color(0, 0, 0, 0.4), HORIZONTAL_ALIGNMENT_LEFT)
	if picks:
		_tag(Vector2(mid, PLATE + 16), "YOU PICK" if you else "PICKS", "gold", "point", 16)
	if wish == "":
		return
	var hop := 0.7 + 0.3 * sin(_k * PI * 0.5) + 0.16 * sin(_k * PI) + (0.012 * sin(_t * 4.0) if not you else 0.0)
	var b := BUBBLE if picks else Rect2(BUBBLE.position - Vector2(0, 26), BUBBLE.size)
	var c := b.get_center()
	draw_set_transform(c - c * hop, 0.0, Vector2.ONE * hop)
	var up := Vector2(mid, b.position.y - 13)
	draw_colored_polygon(PackedVector2Array([up, up + Vector2(-15, 20), up + Vector2(15, 20)]), UI.WOOD_D)
	KitBox.stamp(ci, "paper", b)
	draw_colored_polygon(PackedVector2Array([up + Vector2(0, 6), up + Vector2(-11, 21), up + Vector2(11, 21)]), UI.PAPER)
	if _pic:
		draw_texture_rect(_pic, Rect2(b.position + Vector2(11, 12), Vector2(b.size.x - 22, 67)), false)
	UI.write(self, wish_name, Rect2(b.position + Vector2(8, 80), Vector2(b.size.x - 16, 24)), 14, UI.INK)
	Icons.draw(self, "heart", b.position + Vector2(b.size.x - 14, 14), 38 + (3.0 * sin(_t * 4.0) if not you else 0.0))
	draw_set_transform(Vector2.ZERO)


func place_bubble() -> void:
	if small:
		(get_node("Bubble") as Control).position = Vector2(24, 88)
		(get_node("Bubble") as Control).size = Vector2(100, 56)
		return
	get_node("Bubble").position = BUBBLE.position if picks else BUBBLE.position - Vector2(0, 26)


func _tag(c: Vector2, text: String, kind: String, pic: String, px: int) -> void:
	var w := UI.title_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 20.0 + (24.0 if pic != "" else 0.0)
	var r := Rect2(c.x - w * 0.5, c.y - 14, w, 29)
	KitBox.stamp(get_canvas_item(), "chip_" + kind, r)
	if pic != "":
		Icons.draw(self, pic, Vector2(r.position.x + 19, c.y - 1), 24)
	UI.write(self, text, Rect2(r.position.x + (32 if pic != "" else 8), r.position.y, w - (40 if pic != "" else 16), 27), px, UI.INK if kind != "green" else Color(0.09, 0.32, 0.27), Color(1, 1, 1, 0.5))
