class_name ChallengeBook
extends Control
## Picking a challenge: one big picture with views from inside, and all challenges
## as small pictures below. Tap a small one and it grows into the big one; swipe
## the big one, or tap its arrows or the row of 1, 2, 3 and crown, to look around inside.
## Small pictures say how long it takes and what it is about; finished ones have a green tick.
##
## With friends all see the same book. The owner of the room picks, and the friends see every picture that is opened
## and the owner's finger as a hand. A friend can look around too, and wish for one: then it hangs in a bubble at
## the side on all phones. Behind the heads stands who has won what.

signal chosen(id: String)
signal turned(id: String, picture: int) ## the owner looks at this
signal looked(id: String) ## the friend looks at this one on its own, "" follows the owner again
signal wished(id: String) ## the friend would like this one, "" takes it back

const BIG := Vector2(912, 513)
const TOP := 28.0
const EDGE := Vector4(18, 18, 18, 30) ## the wooden frame around the big picture
const SMALL := Vector2(168, 95)
const TURN := 4.5 ## seconds until the next view comes by itself

var worlds: Array = []
var pick := 0
var view := 0
var _old: TextureRect ## the picture that is leaving
var _big: TextureRect
var _name: Label
var _about: Label
var _facts: HBoxContainer ## time, stages, boss
var _things: HBoxContainer ## what it is about
var _dots: Control
var _strip: ScrollContainer
var _cards: Array[TextureButton] = []
var _frame: Panel
var _play: KitButton
var _won: KitChip
var _side := 26.0 ## where the row of small pictures begins, clear of a camera hole
var _wait := TURN
var _from := Vector2.INF
var _paths := {}
var role := "" ## "": nobody else is here. "owner" picks, "friend" watches and wishes
var me := "orange"
var mates: Array = [] ## the friends: one, or up to three
var lead := "coral" ## the one who picks, for a friend
var own := false ## the friend looks around on its own
var _mine: BookSide
var _theirs: Array[BookSide] = []
var _follow: KitButton
var _hand: Control ## the owner's finger, on the friend's phone
var _hand_at := ["big", Vector2.ZERO] ## where it is: on the big picture or in the row
var _hand_down := false
var _hand_left := 0.0
var _hand_quiet := 0.0 ## seconds without news of it: that it was lifted may have got lost
var _told := 0.0
var _marks: Array[Control] = []
var _tip: Control ## what the friend can do here, for a moment
static var _tipped := false
var _back_in := 0.0 ## after a wish the friend follows the owner again by itself
var _ahead := "" ## the picture that is being loaded for the next view


func _init(list: Array, first := 0, role_ := "", me_ := "orange", mates_ := []) -> void:
	worlds = list
	pick = first
	role = role_
	me = me_ if me_ != "" else "orange"
	mates = mates_
	lead = mates[0] if mates.size() == 1 else Net.character_of(1)


## Three stages, and the boss where there is one.
static func paths(id: String) -> Array:
	var out := range(4).map(func(k): return "res://assets/ui/photos/%s_%d.webp" % [id, k + 1]).filter(func(p): return ResourceLoader.exists(p))
	return out if not out.is_empty() else ["res://assets/ui/world_%s.png" % id]


## The same photograph in small, where there is one.
static func small(path: String) -> Texture2D:
	var s := path.replace("/photos/", "/photos/small/")
	return load(s if ResourceLoader.exists(s) else path)


## "bridge|hold": the first of them there is a picture of.
static func first_of(names: String) -> String:
	for n in names.split("|"):
		if n == "four_face" or ResourceLoader.exists("res://assets/ui/icons/%s.svg" % n) or ResourceLoader.exists("res://assets/ui/things/%s.webp" % n):
			return n
	return "question"


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_frame = Panel.new()
	var fb := KitBox.make("frame", Vector4.ZERO, 0.5)
	fb.grain = KitBox.Grain.FRAME
	fb.screws = 4
	fb.inset = 11.0
	_frame.add_theme_stylebox_override("panel", fb)
	_frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_frame)
	_old = _photo()
	_big = _photo()
	_big.mouse_filter = MOUSE_FILTER_STOP
	_big.gui_input.connect(_swipe)
	_name = _text(42, true)
	_about = _text(19)
	_facts = _row(8)
	_things = _row(8)
	_dots = Control.new()
	_dots.mouse_filter = MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	add_child(_dots)
	_play = UI.button("PLAY", "gold", 33, Vector2(232, 88), "play") if role != "friend" else UI.button("I WANT THIS", "lila", 26, Vector2(286, 88), "heart")
	_play.pressed.connect(func():
		if role == "friend":
			_wish()
		else:
			chosen.emit(worlds[pick].id))
	add_child(_play)
	UI.wink(_play)
	if role != "":
		_two_sides()
	var won := worlds.filter(func(w): return w.id in Settings.finished).size()
	if won > 0 and role == "": # how many are done
		_won = UI.chip("%d/%d" % [won, worlds.size()], "gold" if won == worlds.size() else "navy", "trophy", 22)
		add_child(_won)
	_strip = ScrollContainer.new()
	_strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_strip)
	var room := MarginContainer.new() # so that ticks and rings at the edge are not cut off
	var m := UI.safe_margins(get_viewport())
	_side = 26.0 + m.x
	for s: Array in [["left", int(_side)], ["right", 26 + int(m.z)], ["top", 12], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + s[0], s[1])
	_strip.add_child(room)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	room.add_child(row)
	for i in worlds.size():
		row.add_child(_card(i))
	if role == "friend":
		_hand = Control.new()
		_hand.mouse_filter = MOUSE_FILTER_IGNORE
		_hand.modulate.a = 0.0
		_hand.draw.connect(_draw_hand)
		add_child(_hand)
		Net.finger.connect(_finger_at)
		if not _tipped:
			_say_tip()
	resized.connect(_layout)
	_layout()
	_show(false)
	sync()
	await get_tree().process_frame
	_strip.scroll_horizontal = int(_scroll_for(pick))


func _photo() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.material = UI.rounded(BIG, 13.0, 1.0)
	add_child(t)
	return t


func _text(px: int, title := false) -> Label:
	var l := UI.label("", px, UI.CREAM, title)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(l)
	return l


func _row(gap: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(h)
	return h


## A small picture with rounded corners and its name.
func _card(i: int) -> Control:
	var b := TextureButton.new()
	b.custom_minimum_size = SMALL
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
	b.texture_normal = small(_views(i)[0])
	b.material = UI.rounded(SMALL, 14.0, 1.0)
	b.mouse_filter = MOUSE_FILTER_PASS # so a drag moves the row
	b.pivot_offset = SMALL * 0.5
	b.pressed.connect(func():
		Sfx.play("click")
		if role == "friend":
			look_around()
		choose(i)
		if role == "friend":
			looked.emit(worlds[pick].id))
	var l := UI.label(worlds[i].name, 15, UI.CREAM, true)
	l.position = Vector2(0, SMALL.y - 31)
	l.size = Vector2(SMALL.x, 28)
	b.add_child(l)
	for r: Array in [["Edge", "photo"], ["Ring", "ring"]]: # wood, and gold around the chosen one
		var p := Panel.new()
		p.name = r[0]
		p.add_theme_stylebox_override("panel", KitBox.make(r[1], Vector4.ZERO, 0.0))
		p.mouse_filter = MOUSE_FILTER_IGNORE
		p.position = Vector2(-4, -4)
		p.size = SMALL + Vector2(8, 8)
		b.add_child(p)
	if role != "":
		var k := Control.new()
		k.name = "Marks"
		k.mouse_filter = MOUSE_FILTER_IGNORE
		k.draw.connect(_draw_marks.bind(k, i))
		b.add_child(k)
		_marks.append(k)
	elif worlds[i].id in Settings.finished:
		var t := UI.check_tile(true, 36)
		t.position = Vector2(SMALL.x - 31, -7)
		b.add_child(t)
	_cards.append(b)
	return b


func _views(i: int) -> Array:
	if not _paths.has(i):
		_paths[i] = paths(worlds[i].id)
	return _paths[i]


## The big pictures are heavy: only the one that shows is loaded, and the next one in the background.
func _photo_of(k: int) -> Texture2D:
	var all := _views(pick)
	var t: Texture2D = _fetch() if _ahead == all[k] else load(all[k])
	_fetch()
	if all.size() > 1:
		_ahead = all[(k + 1) % all.size()]
		ResourceLoader.load_threaded_request(_ahead)
	return t


func _fetch() -> Texture2D:
	var t: Texture2D = ResourceLoader.load_threaded_get(_ahead) if _ahead != "" else null
	_ahead = ""
	return t


func _exit_tree() -> void:
	_fetch()


func _place_of() -> Rect2:
	return Rect2(Vector2((size.x - BIG.x) * 0.5, TOP + maxf(size.y - 720.0, 0.0) * 0.5), BIG)


func _layout() -> void:
	var r := _place_of()
	for t: TextureRect in [_old, _big]:
		t.position = r.position
		t.size = r.size
	_frame.position = r.position - Vector2(EDGE.x, EDGE.y)
	_frame.size = r.size + Vector2(EDGE.x + EDGE.z, EDGE.y + EDGE.w)
	_things.position = r.position + Vector2(24, BIG.y - 78)
	_facts.position = r.position + Vector2(24, 18)
	_about.position = r.position + Vector2(28, BIG.y - 108)
	_name.position = r.position + Vector2(26, BIG.y - 160)
	_dots.position = r.position
	_dots.size = r.size
	_play.position = r.end - Vector2(_play.custom_minimum_size.x + 22, _play.custom_minimum_size.y + 16)
	if _won:
		_won.size = _won.custom_minimum_size
		_won.position = Vector2(size.x - UI.safe_margins(get_viewport()).z - _won.size.x - (14.0 if size.x < 1400.0 else 30.0), 26)
	if _mine:
		var m := UI.safe_margins(get_viewport())
		var gap := (r.position.x - EDGE.x - BookSide.WIDE) * 0.5
		_mine.position = Vector2(maxf(gap, m.x + 2.0) if size.x > 1400.0 else gap, maxf(r.position.y + 78.0, 112.0))
		var there := Vector2(minf(size.x - gap, size.x - m.z - 2.0) - BookSide.WIDE if size.x > 1400.0 else size.x - gap - BookSide.WIDE, _mine.position.y)
		for i in _theirs.size():
			_theirs[i].position = there + Vector2(0, i * (BookSide.LOW + 6.0))
		_follow.position = (there + Vector2(0, 186) if _theirs.size() == 1 else _mine.position + Vector2(0, 322)) + Vector2((BookSide.WIDE - _follow.custom_minimum_size.x) * 0.5, 0)
	if _tip:
		_tip.position = Vector2((size.x - _tip.size.x) * 0.5, r.position.y + 86.0)
	_strip.position = Vector2(0, r.end.y + EDGE.w + 8)
	_strip.size = Vector2(size.x, SMALL.y + 24)


func _scroll_for(i: int) -> float:
	return maxf(i * (SMALL.x + 14) + _side + SMALL.x * 0.5 - _strip.size.x * 0.5, 0.0)


## The small picture grows into the big one.
func choose(i: int) -> void:
	if i == pick:
		return
	var card := _cards[i].get_global_rect()
	_old.texture = _big.texture
	_old.modulate.a = 1.0
	pick = i
	view = 0
	_show(false)
	if role == "owner":
		turned.emit(worlds[pick].id, view)
	var r := _place_of()
	_big.position = card.position - global_position
	_big.size = card.size
	_big.modulate.a = 1.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_big, "position", r.position, 0.38)
	t.tween_property(_big, "size", r.size, 0.38)
	for l: Control in [_name, _about, _facts, _things, _play, _dots]:
		l.modulate.a = 0.0
		t.tween_property(l, "modulate:a", 1.0, 0.25).set_delay(0.22)
	t.tween_property(_strip, "scroll_horizontal", int(_scroll_for(i)), 0.4)


## Another view of the same challenge slides in.
func look(step: int) -> void:
	var n := _views(pick).size()
	if n < 2:
		return
	_old.texture = _big.texture
	view = posmod(view + step, n)
	_show(true)
	if role == "owner":
		turned.emit(worlds[pick].id, view)
	var r := _place_of()
	_big.size = r.size
	_big.position = r.position + Vector2(46 * signi(step), 0)
	_big.modulate.a = 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_big, "position", r.position, 0.3)
	t.tween_property(_big, "modulate:a", 1.0, 0.3)


func _show(_slide: bool) -> void:
	_wait = TURN
	var w: Dictionary = worlds[pick]
	_big.texture = _photo_of(view)
	_name.text = w.name
	var boss: bool = view == 3 and w.has("boss") # the fourth picture
	_about.text = str(w.boss) if boss else w.about
	_about.add_theme_color_override("font_color", UI.GOLD if boss else UI.CREAM)
	for h: HBoxContainer in [_facts, _things]:
		for c in h.get_children():
			c.queue_free()
	_facts.add_child(UI.chip(str(w.time).trim_suffix(" min"), "navy", "clock", 20))
	if mates.size() > 1: # the heads of those who have won it
		var won := ([me] + mates).filter(func(who): return w.id in Net.done_by(who))
		if won:
			var c := Control.new()
			c.custom_minimum_size = Vector2(42 + won.size() * 30, 41)
			c.mouse_filter = MOUSE_FILTER_IGNORE
			c.draw.connect(func():
				KitBox.stamp(c.get_canvas_item(), "chip_green", Rect2(Vector2.ZERO, c.custom_minimum_size))
				for k in won.size():
					Icons.draw(c, won[k] + "_head", Vector2(23 + k * 30, 19), 34)
				Icons.draw(c, "check", Vector2(c.custom_minimum_size.x - 21, 19), 28))
			_facts.add_child(c)
	elif role != "":
		for who: String in [me] + mates:
			_facts.add_child(_has_won(who, w.id in Net.done_by(who)))
	elif w.id in Settings.finished:
		_facts.add_child(UI.chip("", "green", "check", 20))
	for p: String in (["boss_%s|crown" % w.id] if boss else w.get("pics", [])):
		_things.add_child(_thing(first_of(p)))
	_play.disabled = not w.open
	_wish_button()
	for k in _cards.size():
		_cards[k].get_node("Ring").visible = k == pick
		_cards[k].get_node("Edge").visible = k != pick
		_cards[k].self_modulate = Color.WHITE if k == pick else Color(0.80, 0.80, 0.84)
	_dots.queue_redraw()


## One of the things it is about, on a small tile of paper.
func _thing(n: String) -> Control:
	var c := Control.new()
	var w := 132.0 if n == "four_face" else 66.0
	c.custom_minimum_size = Vector2(w, 64)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		KitBox.stamp(c.get_canvas_item(), "paper_s", Rect2(0, 0, w, 64))
		PicRow.one(c, n, Vector2(w * 0.5, 29), 50))
	return c


func _swipe(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_from = e.position
		elif _from != Vector2.INF:
			var d: float = e.position.x - _from.x
			var at := _tab_at(e.position)
			var step := 0
			if absf(d) > 40.0:
				step = -1 if d > 0 else 1
			elif at >= 0 and at != view:
				step = at - view
			elif e.position.x < 100 or e.position.x > BIG.x - 100:
				step = -1 if e.position.x < 100 else 1
			else:
				_from = Vector2.INF
				return
			if role == "friend":
				look_around()
				looked.emit(worlds[pick].id)
			look(step)
			Sfx.play("click")
			_wait = 12.0
			_from = Vector2.INF


func _process(delta: float) -> void:
	if role == "friend":
		_watch(delta)
		if _led(): # the owner turns the pages
			return
	if _from == Vector2.INF:
		_wait -= delta
	if _wait <= 0.0:
		look(1)


# --- Several at the same book ------------------------------------------------------------------

## You at the left, your friends at the right.
func _two_sides() -> void:
	_mine = BookSide.new(me, true, role == "owner")
	for who: String in mates:
		_theirs.append(BookSide.new(who, false, role == "friend" and who == lead, mates.size() > 1))
	for s: BookSide in [_mine] + _theirs:
		s.of = worlds.size()
		s.go_there.connect(func(id: String):
			if role == "friend":
				look_around()
				looked.emit(id)
			choose(_index(id)))
		s.place_bubble()
		add_child(s)
	_follow = UI.tile("look", "WATCH", "teal", Vector2(122, 108), 17)
	_follow.visible = false
	_follow.pressed.connect(follow)
	add_child(_follow)


## The friend sees what the owner looks at.
func _led() -> bool: return role == "friend" and not own and Net.lobby.get("book", false)


func _say_tip() -> void:
	_tipped = true
	_tip = PanelContainer.new()
	_tip.add_theme_stylebox_override("panel", KitBox.make("glass", Vector4(20, 8, 24, 10), 0.0))
	_tip.mouse_filter = MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	_tip.add_child(h)
	for p: String in [lead + "_head", "point"]:
		h.add_child(Icons.rect(p, 44))
	h.add_child(UI.label("Your friend picks. Wish for one!", 21, UI.CREAM))
	h.add_child(Icons.rect("heart", 38))
	add_child(_tip)
	_tip.reset_size()
	var t := _tip.create_tween()
	t.tween_interval(6.0)
	t.tween_property(_tip, "modulate:a", 0.0, 0.5)
	t.tween_callback(func():
		_tip.queue_free()
		_tip = null)


func _index(id: String) -> int:
	for i in worlds.size():
		if worlds[i].id == id:
			return i
	return pick


## The friend stops following the owner.
func look_around() -> void:
	own = true
	_back_in = 0.0
	_wait = 12.0
	sync()


func follow() -> void:
	if own:
		own = false
		_back_in = 0.0
		looked.emit("")
		sync()


func _wish() -> void:
	var id: String = worlds[pick].id
	var back: bool = Net.wish_of(me) == id
	wished.emit("" if back else id)
	Sfx.play("grab" if back else "chime")
	if own and not back and Net.lobby.get("book", false):
		_back_in = 1.8


func _wish_button() -> void:
	if role != "friend":
		return
	var mine: bool = Net.wish_of(me) == worlds[pick].id
	_play.text = "MY WISH" if mine else "I WANT THIS"
	_play.pic = "check" if mine else "heart"
	if _play.kind != ("green" if mine else "lila"):
		_play.kind = "green" if mine else "lila"


## Something has changed in the room: show it. Can be called at any time.
func sync() -> void:
	if role == "" or _mine == null:
		return
	var page: Array = Net.lobby.get("page", ["", 0])
	if role == "friend":
		_follow.visible = own and Net.lobby.get("book", false)
		UI.wink(_follow, _follow.visible)
	if _led() and page[0] != "":
		choose(_index(page[0]))
		if view != page[1]:
			look(int(page[1]) - view)
	for s: BookSide in [_mine] + _theirs:
		var wish := Net.wish_of(s.who)
		if s.want(wish, worlds[_index(wish)].name if wish != "" else "") and role == "owner":
			Sfx.play("chime", 1.15)
			Settings.buzz(30)
		var list := Net.done_by(s.who)
		s.won = worlds.filter(func(w): return w.id in list).size()
		s.away = not s.you and not Net.friend_present()
		s.queue_redraw()
	_play.disabled = not worlds[pick].open or role == "owner" and not Net.friend_present()
	_wish_button()
	for k in _marks:
		k.queue_redraw()


## A head and a tick, or an empty place.
func _has_won(who: String, won: bool) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(76, 41)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		KitBox.stamp(c.get_canvas_item(), "chip_green" if won else "chip_navy", Rect2(0, 0, 76, 41))
		Icons.draw(c, who + "_head", Vector2(23, 19), 34)
		if won:
			Icons.draw(c, "check", Vector2(54, 19), 28)
		else:
			c.draw_arc(Vector2(54, 19), 10, 0, TAU, 32, Color(1, 0.97, 0.87, 0.35), 2.5, true))
	return c


## On a small picture: who has won it, whether a friend looks at it, and a wish.
func _draw_marks(on: Control, i: int) -> void:
	var ci := on.get_canvas_item()
	var id: String = worlds[i].id
	var won := ([me] + mates).filter(func(who): return id in Net.done_by(who))
	if not won.is_empty():
		var w := 34.0 + won.size() * 27.0
		var r := Rect2(SMALL.x + 7 - w, -10, w, 36)
		KitBox.stamp(ci, "chip_green", r)
		for k in won.size():
			Icons.draw(on, won[k] + "_head", r.position + Vector2(19 + k * 27, 17), 28)
		Icons.draw(on, "check", Vector2(r.end.x - 17, 7), 24)
	var x := 12.0
	if ([me] + mates).any(func(who): return Net.wish_of(who) == id):
		on.draw_circle(Vector2(x + 2, 10), 20, UI.WOOD_D, true, -1.0, true)
		on.draw_circle(Vector2(x + 2, 9), 17.5, UI.PAPER, true, -1.0, true)
		Icons.draw(on, "heart", Vector2(x + 2, 10), 28)
		x += 40.0
	var page: Array = Net.lobby.get("page", ["", 0])
	if not Net.friend_present() or not Net.lobby.get("book", false):
		return
	for who: String in [lead] if role == "friend" else mates:
		var eyes := Net.eyes_of(who) if role == "owner" else ""
		if (eyes if eyes != "" else page[0]) == id:
			on.draw_circle(Vector2(x + 2, 10), 20, UI.WOOD_D, true, -1.0, true)
			on.draw_circle(Vector2(x + 2, 9), 17.5, UI.GOLD if role == "friend" else UI.TEAL, true, -1.0, true)
			Icons.draw(on, who + "_head", Vector2(x + 2, 8), 31)
			x += 37.0


# --- The owner's finger --------------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if role != "owner" or not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		return
	var now := Time.get_ticks_msec() * 0.001
	if e is InputEventMouseMotion and now - _told < 0.06:
		return
	_told = now
	var p: Vector2 = e.position - global_position
	var down: bool = e is InputEventMouseMotion or e.pressed
	if p.y > _strip.position.y - 6.0: # by its place in the row, which every phone has scrolled differently
		Net.show_finger("row", Vector2(p.x + _strip.scroll_horizontal - _side, p.y - _strip.position.y), down)
	else:
		Net.show_finger("big", p - _place_of().position, down)


func _finger_at(zone: String, at: Vector2, down: bool) -> void:
	var fresh := _hand_left <= 0.0
	_hand_at = [zone, at]
	_hand_down = down
	_hand_left = 1.1
	_hand_quiet = 0.0
	if fresh:
		_hand.position = _hand_place()


func _hand_place() -> Vector2:
	if _hand_at[0] == "row":
		return _strip.position + Vector2(_hand_at[1].x + _side - _strip.scroll_horizontal, _hand_at[1].y)
	return _place_of().position + _hand_at[1]


func _watch(delta: float) -> void:
	if _back_in > 0.0:
		_back_in -= delta
		if _back_in <= 0.0:
			follow()
	_hand_quiet += delta
	if _hand_quiet > 2.5:
		_hand_down = false
	if not _hand_down:
		_hand_left -= delta
	_hand.modulate.a = move_toward(_hand.modulate.a, 1.0 if _hand_left > 0.0 and not own else 0.0, delta * 6.0)
	if _hand.modulate.a <= 0.0:
		return
	if _hand_at[0] == "row" and _hand_down: # follow it along the row
		var x := _hand_place().x
		if x < 90.0 or x > size.x - 90.0:
			_strip.scroll_horizontal += int((x - size.x * 0.5) * minf(delta * 4.0, 1.0))
	_hand.position = _hand.position.lerp(_hand_place(), 1.0 - exp(-18.0 * delta))
	_hand.queue_redraw()


func _draw_hand() -> void:
	var c := Props.who_color(lead)
	if _hand_down:
		_hand.draw_circle(Vector2.ZERO, 26, Color(c, 0.35), true, -1.0, true)
		_hand.draw_arc(Vector2.ZERO, 26, 0, TAU, 40, Color(1, 1, 1, 0.9), 3.0, true)
	var push := Vector2(0, 0) if _hand_down else Vector2(5, 7)
	Icons.draw(_hand, "point", Vector2(20, 26) + push, 66)
	Icons.draw(_hand, lead + "_head", Vector2(50, 52) + push, 36)


## The row above: stage 1, 2, 3 and the crown for the boss.
func _tab(i: int) -> Rect2:
	var n := _views(pick).size()
	return Rect2(BIG.x * 0.5 + (i - n * 0.5) * 58.0 + 3.0, 14, 52, 48)


func _tab_at(p: Vector2) -> int:
	for i in _views(pick).size():
		if _tab(i).grow(4).has_point(p):
			return i
	return -1


func _draw_dots() -> void:
	var n := _views(pick).size()
	if n < 2:
		return
	for i in n:
		var r := _tab(i)
		KitBox.stamp(_dots.get_canvas_item(), "gold_s" if i == view else "navy_s", r)
		if i == 3:
			Icons.draw(_dots, "crown", r.get_center() - Vector2(0, 3), 34)
		else:
			UI.write(_dots, str(i + 1), Rect2(r.position, r.size - Vector2(0, 5)), 22, UI.INK if i == view else UI.CREAM, Color(1, 1, 1, 0.5) if i == view else Color(0, 0, 0, 0.4))
	for s: float in [-1.0, 1.0]: # arrows
		var c := Vector2(BIG.x * 0.5 + s * (BIG.x * 0.5 - 42), BIG.y * 0.46)
		_dots.draw_circle(c, 29, Color(0.03, 0.14, 0.17, 0.62), true, -1.0, true)
		_dots.draw_arc(c, 28, 0, TAU, 48, Color(1, 0.97, 0.87, 0.55), 2.0, true)
		_dots.draw_set_transform(c, 0.0 if s > 0 else PI)
		Icons.draw(_dots, "next", Vector2(2, 0), 32)
		_dots.draw_set_transform(Vector2.ZERO)
