class_name HintCard
extends Control
## The card with the help, at the top so you still see your explorer. The compass opens all of it with three tabs: how this
## stage works, as a strip of photographs; the hint for this moment, with SHOW ME; and the clues you have read. A sign
## opens only its own page. Everything on it is touched through `zones` of the display, so it works with any finger.

const NAMES := {"info": "HOW IT WORKS", "bulb": "HINT", "clue": "CLUES"}
const NOW := {"lighthouse b2": 2} ## the last lines of these signs belong to the round: they stand below the strip
const EXTRA := ["b1s"] ## signs for both of you that have clues and no rules

var level: Level
var place := Rect2() ## where the card is
var cross := Vector2.ZERO ## the middle of its cross
var pin := Rect2() ## the button that puts the task back on the screen
var eye := Rect2() ## SHOW ME
var tabs := {} ## name -> where it is
var tab := "bulb"
var task := "" ## the task and the hint it shows
var hint := ""
var _open := false
var _alpha := 0.0
var _key := ""
var _box: VBoxContainer
var _hold := {} ## name -> the control that has to be found by fingers


func _init(l: Level) -> void:
	level = l
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT)
func shown() -> bool: return _open and _alpha > 0.3
func seen() -> float: return _alpha
func close() -> void: _open = false


## Which tabs have something in them now.
func pages() -> PackedStringArray:
	var out := PackedStringArray()
	if How.has(How.world_of(level), stage()) or rules_sign() != null:
		out.append("info")
	out.append("bulb")
	if not clues().is_empty():
		out.append("clue")
	return out


## 1 to 3, 4 for the boss, and 5 for the animals on Eagle Cliff.
func stage() -> int:
	if level is Cliff and level.stage == 1 and level.fighting():
		return 5
	if level.stage == 2 and (level.fighting() or level.puzzle_done(2) or level is Cliff and (level as Cliff).section() == null):
		return 4
	return level.stage + 1


## The stage a sign explains, 0 when it has clues.
static func stage_of(b: Board) -> int:
	if b.only != "" or b.id in EXTRA:
		return 0
	var n := b.id.trim_prefix("b")
	return int(n) + 1 if n.is_valid_int() else int(b.get_meta("stage", 0)) + 1


func rules_sign() -> Board:
	for p: Part in level.parts.values():
		if p is Board and p.only == "" and not p.has_meta("gone") and stage_of(p) == stage():
			return p
	return null


## Signs with clues that you or the AI have read in this stage.
func clues() -> Array:
	var out := level.notes.values().filter(func(n: Board): return stage_of(n) == 0)
	out.sort_custom(func(a, b): return a.only == level.active and b.only != level.active) # yours first
	return out


# --- Opening ----------------------------------------------------------------------------------------

## Everything, from the compass. Called again and again while it is open: it only builds what has changed.
func book(folded: bool) -> void:
	_open = true
	var all := pages()
	if not tab in all:
		tab = "bulb"
	task = level.objective(level.active)
	hint = level.tip(level.active)
	var key: String = "book " + tab + str(all) + str(folded)
	if tab == "bulb":
		key += task + "|" + hint
	elif tab == "clue":
		key += str(clues().map(func(n: Board): return [n.id, n.text(n.only if n.only != "" else level.active)]))
	else:
		key += str(stage()) + str(_now_lines(rules_sign()))
	if key != _key:
		_build(key, _page.bind(folded), all)


func _page(v: VBoxContainer, folded: bool) -> void:
	match tab:
		"info":
			_rules(v, stage(), rules_sign(), 1.0)
		"bulb":
			_hint(v, folded)
		"clue":
			_clues(v, clues())


## One sign you stand at. text: what it says to you.
func sign(b: Board, text: Array) -> void:
	_open = true
	var key := "sign " + b.id + str(text) + str(b.only == "" or b.readable(level.active) or b.only == level.ai)
	if key == _key:
		return
	_build(key, _one.bind(b, text), PackedStringArray(), b)


func _one(v: VBoxContainer, b: Board, text: Array) -> void:
	if stage_of(b) > 0:
		_rules(v, stage_of(b), b, 0.84)
	elif text == b.text("") and b.only != "": # it is for the friend
		_not_for_you(v, b)
	else:
		_clues(v, [b])


func _build(key: String, fill: Callable, all := PackedStringArray(), b: Board = null) -> void:
	var fresh := _key.get_slice(" ", 0) != key.get_slice(" ", 0) or not _open or _box == null
	_key = key
	if _box:
		_box.queue_free()
	_hold = {}
	_box = VBoxContainer.new()
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", -20)
	_box.modulate.a = 0.0 if fresh else 1.0
	add_child(_box)
	var top := HBoxContainer.new()
	top.z_index = 1
	top.add_theme_constant_override("separation", 6)
	_box.add_child(top)
	var gap := Control.new()
	gap.custom_minimum_size.x = 26
	top.add_child(gap)
	if b:
		top.add_child(_plate(b))
	for n in all:
		top.add_child(_tab(n))
	var push := Control.new()
	push.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(push)
	var x := UI.button("", "red", 21, Vector2(62, 60), "cross")
	x.pic_size = 30.0
	_hold.cross = x
	top.add_child(x)
	var wood := PanelContainer.new()
	var frame := KitBox.make("frame", Vector4(16, 16, 16, 28), 0.5)
	frame.grain = KitBox.Grain.FRAME
	frame.screws = 4
	wood.add_theme_stylebox_override("panel", frame)
	_box.add_child(wood)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", KitBox.make("sheet", Vector4(18, 24, 18, 12), 0.0))
	wood.add_child(paper)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	paper.add_child(v)
	fill.call(v)
	for c: Control in _box.find_children("*", "Control", true, false): # fingers go through `zones`
		c.mouse_filter = MOUSE_FILTER_IGNORE
	_box.reset_size()


func _process(delta: float) -> void:
	_alpha = move_toward(_alpha, 1.0 if _open else 0.0, delta * 7.0)
	if _box == null:
		return
	if _alpha <= 0.0:
		_box.queue_free()
		_box = null
		_key = ""
		tabs = {}
		place = Rect2()
		pin = Rect2()
		eye = Rect2()
		return
	var m := UI.safe_margins(get_viewport())
	var room := size.x - m.x - m.z - 136.0 # the buttons at the right stay free
	_box.size = _box.get_combined_minimum_size()
	var aside := 0.04 if level is Tutorial and _key.begins_with("sign") else 0.5 # there the signs to be tapped stand beside it
	_box.position = Vector2(m.x + 8.0 + maxf((room - _box.size.x) * aside, 0.0), 12.0 - 26.0 * (1.0 - _alpha))
	_box.modulate.a = _alpha
	place = Rect2(_box.position, _box.size)
	cross = _box.position + _spot(_hold.cross).get_center()
	tabs = {}
	for n: String in NAMES:
		if _hold.has(n):
			tabs[n] = Rect2(_box.position + _spot(_hold[n]).position, _spot(_hold[n]).size)
	pin = Rect2(_box.position + _spot(_hold.pin).position, _spot(_hold.pin).size) if _hold.has("pin") else Rect2()
	eye = Rect2(_box.position + _spot(_hold.eye).position, _spot(_hold.eye).size) if _hold.has("eye") else Rect2()


## Where something is inside the card.
func _spot(c: Control) -> Rect2: return Rect2(c.global_position - _box.global_position, c.size)


# --- What stands on it ------------------------------------------------------------------------------

func _tab(n: String) -> Control:
	var on := n == tab
	var b := UI.button(NAMES[n], "gold" if on else "paper", 18, Vector2(80 + NAMES[n].length() * 13, 64), n)
	b.pic_size = 44.0
	b.size_flags_vertical = SIZE_SHRINK_END
	_hold[n] = b
	return b


## The name of a sign.
func _plate(b: Board) -> Control:
	var p := UI.plate("navy" if b.only == "" else "wood", Vector4(20, 6, 26, 14), false)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(Icons.rect("info" if stage_of(b) > 0 else ("clue" if b.only == "" else b.only + "_face"), 42))
	h.add_child(UI.label(b.title, 21, UI.CREAM, true))
	p.add_child(h)
	return p


## The lines of a sign that change with the round.
func _now_lines(b: Board) -> Array:
	if b == null:
		return []
	var n: int = NOW.get("%s %s" % [How.world_of(level), b.id], 0)
	return b.text(level.active).slice(-n) if n > 0 else []


## A strip of photographs with a few words under each; without one the text of the sign, with small pictures.
func _rules(v: VBoxContainer, n: int, b: Board, k: float) -> void:
	var world := How.world_of(level)
	var m := UI.safe_margins(get_viewport())
	var most := size.x - m.x - m.z - 150.0
	if How.has(world, n):
		var words := How.words(world, n)
		var w := floorf(clampf((most - 80.0 - (words.size() - 1) * 12.0) / words.size(), 180.0, 300.0 if words.size() < 4 else 272.0) * k)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		for i in words.size():
			var c := VBoxContainer.new()
			c.add_theme_constant_override("separation", 7)
			c.add_child(UI.photo(How.picture(world, n, i + 1), Vector2(w, roundf(w / 1.5)), 14.0))
			var l := UI.label(words[i], 19 if k > 0.9 else 17, UI.INK)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(w, 48 if k > 0.9 else 44)
			l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			l.add_theme_constant_override("line_spacing", -3)
			c.add_child(l)
			row.add_child(c)
		v.add_child(row)
		var now := _now_lines(b)
		if not now.is_empty():
			v.add_child(_lines(now, true, minf(most - 90.0, 900.0)))
	elif b:
		v.add_child(_lines(b.text(level.active), false, 620.0))


## Lines of text, each with its small pictures in front. in_row: all beside each other.
func _lines(lines: Array, in_row: bool, wide: float) -> Control:
	var box: BoxContainer = HBoxContainer.new() if in_row else VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22 if in_row else 5)
	for l: Array in lines:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var pics: Array = Phrases.pictures(l[0], level, level.active) if l.size() == 1 and l[0] is String else []
		var p := PicRow.new(pics, 40.0)
		p.size_flags_vertical = SIZE_SHRINK_CENTER
		if not in_row: # the words of all lines begin at the same place
			p.custom_minimum_size.x = lines.reduce(func(a, q): return maxf(a, PicRow.wide(Phrases.pictures(q[0], level, level.active) if q.size() == 1 and q[0] is String else [], 40.0)), 0.0)
		h.add_child(p)
		var long := ClueText.new([l], minf(UI.body_font().get_string_size(str(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 12.0, wide) if l.size() == 1 else wide, 18)
		long.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(long)
		box.add_child(h)
	return box


## The task, and the nudge for this moment.
func _hint(v: VBoxContainer, folded: bool) -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var a := _say("task", task, 58.0, 18, 250.0, "card")
	h.add_child(a)
	if folded: # the task can come back to the screen
		var keep := UI.button("KEEP ON SCREEN", "paper", 14, Vector2(190, 46), "pin")
		keep.pic_size = 30.0
		_hold.pin = keep
		a.get_child(0).get_child(1).add_child(keep)
	if hint != task:
		h.add_child(_say("bulb", hint, 72.0, 20, 400.0, "gold"))
	var go := UI.tile("show", "SHOW ME", "gold", Vector2(172, 150), 25)
	go.size_flags_vertical = SIZE_SHRINK_CENTER
	_hold.eye = go
	h.add_child(go)
	UI.wink(go)


## A sheet with a picture sentence and its words.
func _say(icon: String, text: String, px: float, fs: int, wide: float, kind: String) -> Control:
	var p := PanelContainer.new()
	var s: StyleBox = KitBox.make("card", Vector4(14, 14, 16, 12), 0.0)
	if kind == "gold":
		s = UI.box(Color(1.0, 0.92, 0.62), UI.GOLD.darkened(0.08), 14, 0, 4)
		s.shadow_size = 0
		s.content_margin_left = 14
		s.content_margin_top = 12
		s.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var i := Icons.rect(icon, 40 if icon == "task" else 64)
	i.size_flags_vertical = SIZE_SHRINK_BEGIN
	h.add_child(i)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var pics := Phrases.pictures(text, level, level.active)
	while PicRow.wide(pics, px) > wide and px > 30.0:
		px -= 2.0
	if not pics.is_empty():
		var row := PicRow.new(pics, px)
		row.put(pics, px, true)
		v.add_child(row)
	var short := Phrases.short(text, How.world_of(level))
	var l := UI.label(short, fs, UI.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -2)
	l.custom_minimum_size.x = maxf(minf(wide, UI.body_font().get_string_size(short, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 6.0), 180.0)
	v.add_child(l)
	return p


## What signs say, each on a card in the colour of whose it is.
func _clues(v: VBoxContainer, boards: Array) -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var alone := boards.size() == 1
	var most := size.y - 230.0
	for b: Board in boards:
		var lines: Array = b.text(b.only if b.only != "" else level.active)
		var col := Props.who_color(b.only) if b.only != "" else UI.GOLD
		var p := PanelContainer.new()
		var s := UI.box(Color(1.0, 0.97, 0.88), col, 14, 0, 4)
		s.content_margin_left = 16
		s.content_margin_right = 14
		s.content_margin_top = 10
		s.content_margin_bottom = 10
		s.shadow_size = 0
		p.add_theme_stylebox_override("panel", s)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 6)
		if not alone:
			var top := HBoxContainer.new()
			top.add_theme_constant_override("separation", 8)
			top.add_child(Icons.rect((b.only + "_face") if b.only != "" else "clue", 40))
			top.add_child(UI.label(b.title, 18, col.darkened(0.45), true))
			if b.only == level.ai and b.only != "":
				top.add_child(Icons.rect("robot", 32))
			c.add_child(top)
		var wide := 440.0 if boards.size() < 3 else 320.0
		var fs := 22 if not b.has_meta("large") else 30
		while fs > 13 and ClueText.high(lines, wide, fs) > most:
			fs -= 1
		var need := 0.0 # not wider than its longest line
		for l: Array in lines:
			need = maxf(need, l.reduce(func(a, t): return a + (fs * 1.62 + 6.0 if t is int else UI.body_font().get_string_size(str(t) + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x), 0.0))
		c.add_child(ClueText.new(lines, minf(wide, need + 4.0), fs))
		p.add_child(c)
		h.add_child(p)


## The sign of your friend: only they can read it, so ask.
func _not_for_you(v: VBoxContainer, b: Board) -> void:
	var row := PicRow.new([b.only + "_face", "sign_%s/read" % b.only, ">", "talk", ">", level.active + "_face"], 84.0)
	row.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(row)
	v.add_child(UI.label("Only %s can read this. Ask what it says!" % b.only.capitalize(), 20))
