class_name Hud
extends Control
## Everything that the game tells you while you play, in pictures with a few words: the task (TaskCard), the help
## behind the compass and on signs (HintCard), short messages (Toast), what the AI says, and the first steps. What it is
## about also lights up in the world (Guide). Each of them can be closed and stays closed until you ask for it:
##  - the task folds into the compass; a gold dot on the compass says that there is a new one
##  - a sign you have closed opens again with READ on the hand button
##  - a sentence of the AI you have tapped away is not said again in this challenge

const FAR := 6.0 ## metres: beyond that the camera looks over at what is shown

var level: Level
var controls: TouchControls
var guide: Guide
var first: FirstSteps
var coach: Coach ## the same, in the tutorial
var _card: TaskCard
var _toast: Toast
var _toast_left := 0.0
var _note: HintCard
var _book_open := false
var _known := {} ## stages whose strip you have seen
var _warm := 0 ## the stage whose strip has been loaded already
var _shut := {} ## signs that were closed by hand
var _reading := "" ## a sign that was opened with READ
var _menu: VBoxContainer
var _bubble := ""
var _bubble_pics: Array = []
var _bubble_left := 0.0
var _bubble_pos := Vector2.INF ## its corner on the screen, it glides after who speaks
var _bubble_side := 0 ## 0 over the head of who speaks, -1 left of it, 1 right of it
var _bubble_since := 9.0
var _voice := "" ## who has not been heard yet: the sound comes with the bubble
var _bubble_at := Rect2()
var _hushed := {} ## sentences that were tapped away
var _hp := 3 ## of the boss, to see when it loses one
var _hp_hop := 0.0
var _asked := -99.0 ## until when a sentence of the AI is an answer to you: those are always shown
var _look_over := false ## the camera has to look over as soon as it is known where the thing is
var _to_show := "" ## a new task that has not been lit up in the world yet
var _news_in := "bulb" ## the tab on which the news is
var _lesson := -1 ## the lesson whose task has been held up large
var _lit := 0.0 ## seconds until it looks again whether the way has to be shown


func _init(l: Level) -> void:
	level = l


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var m := UI.safe_margins(get_viewport())
	guide = Guide.new()
	guide.level = level
	level.add_child(guide)
	controls = TouchControls.new()
	controls.level = level
	controls.zones = zones
	add_child(controls)
	_card = TaskCard.new(level)
	_card.home = Vector2(m.x + 22, 18)
	_card.position = _card.home
	_card.open = 1.0 if _card.pinned() else 0.0
	add_child(_card)
	_note = HintCard.new(level)
	add_child(_note)
	_toast = Toast.new()
	add_child(_toast)
	if level is Tutorial:
		coach = Coach.new(level, controls)
		coach.hud = self
		first = coach
	else:
		first = FirstSteps.new(level, controls)
	first.compass = _card
	add_child(first)
	controls.book_pressed.connect(toggle_book)
	controls.close_pressed.connect(close_top)
	level.objective_changed.connect(_refresh)
	level.stage_changed.connect(_on_stage)
	level.toast.connect(say)
	level.spoke.connect(_on_spoke)
	level.read_sign.connect(func(id: String):
		_reading = id
		_book_open = false
		Sfx.play("open"))
	level.pinged.connect(func(who: String, _p: Vector3):
		if who == level.active: # with the AI this is an order
			_asked = maxf(_asked, level.clock + 2.5)
		else:
			say("%s is pointing at something" % who.capitalize()))
	_refresh()
	_card.news = false


# --- Closing and opening ---------------------------------------------------------------------

## What a finger can close or open now: [place, what happens, at once or only on a short
## tap]. The first one under the finger counts.
func zones() -> Array:
	if not is_instance_valid(level) or level.done or not controls.visible:
		return []
	var z := []
	if coach and coach.skip_place().size.x > 0.0:
		z.append([coach.skip_place().grow(8), func(): coach.leave.emit(), false])
	if first.cross != Vector2.INF:
		z.append([_around(first.cross, 30.0), first.skip, true])
	if _toast_left > 0.0: # it lies on top of the card
		z.append([_toast.get_rect().grow(8), close_toast, false])
	if _note.shown() and _menu == null:
		z.append([_around(_note.cross, 42.0), close_note, true])
		for n: String in _note.tabs:
			z.append([(_note.tabs[n] as Rect2).grow(4), turn_to.bind(n), true])
		if _note.eye.size.x > 0.0:
			z.append([_note.eye.grow(8), show_me, true])
		if _note.pin.size.x > 0.0:
			z.append([_note.pin.grow(6), pin_task, true])
		z.append([_note.place, close_note if coach == null or (level as Tutorial).now() != "help" else func(): pass, false]) # there one has to find SHOW ME on it
	if _bubble_at.size.x > 0.0 and coach == null: # in the tutorial a tap goes through it to what is behind
		z.append([_bubble_at.grow(8), close_bubble, false])
	if coach and _card.is_large() and (level as Tutorial).now() == "help": # the big compass that is held up opens the help as well
		z.append([_around(_card.position + TaskCard.COMPASS * _card.scale, 54.0 * _card.scale.x), toggle_book, true])
	if _card.covered < 0.5 and not _card.is_large():
		var c := _card.position
		z.append([_around(c + TaskCard.COMPASS, 54.0), toggle_book, true])
		if _card.pinned():
			if coach == null: # there it always stays
				z.append([_around(c + _card.cross(), 36.0), fold, true])
			if coach == null or (level as Tutorial).gesture() != "tap": # there one of the signs may be behind it
				z.append([Rect2(c + Vector2(40, -8), Vector2(_card.wide - 40.0, TaskCard.HIGH + 26.0)), where_is_it, true])
	if _menu: # anywhere beside it
		z.append([Rect2(Vector2.ZERO, size), toggle_ask, false])
	return z


func _around(c: Vector2, r: float) -> Rect2: return Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)


## The compass. First it explains how the stage works, later it opens with the hint. A new task always comes first.
func toggle_book() -> void:
	_book_open = not _book_open
	_reading = ""
	if _book_open:
		_note.tab = _news_in if _card.news else ("info" if not _known.has(_note.stage()) and "info" in _note.pages() else "bulb")
		_card.helped()
	_card.news = false
	if not Settings.tip_seen:
		Settings.tip_seen = true
		Settings.save()
	Sfx.play("open" if _book_open else "close")


func turn_to(tab: String) -> void:
	_note.tab = tab
	Sfx.play("click")


## The whole card, or the sign you stand at. A closed sign stays closed.
func close_note() -> void:
	if _book_open:
		_book_open = false
	else:
		var b := level.board_near()
		if b:
			_shut[b.id] = hash(_says(b))
		_reading = ""
	Sfx.play("close")


func close_toast() -> void:
	_toast_left = 0.0
	_toast.modulate.a = 0.0
	Sfx.play("close")


func close_bubble() -> void:
	_hushed[_bubble] = true
	_bubble_left = 0.0
	_bubble_at = Rect2()
	Sfx.play("close")


## The task goes into the compass, and stays there in the next challenges too.
func fold() -> void:
	Settings.task_open = false
	Settings.tip_seen = true
	Settings.save()
	_card.news = false
	say("Your task is in the compass now")
	Sfx.play("close")


func pin_task() -> void:
	Settings.task_open = true
	Settings.save()
	_book_open = false
	Sfx.play("open")


## Key X: whatever lies on top.
func close_top() -> void:
	if _menu:
		toggle_ask()
	elif _note.shown():
		close_note()
	elif _toast_left > 0.0:
		close_toast()
	elif _bubble_at.size.x > 0.0:
		close_bubble()
	elif Settings.task_open and coach == null:
		fold()


# --- Lighting up in the world ------------------------------------------------------------------

## SHOW ME: the card makes room, and the next good step lights up in the world.
func show_me() -> void:
	if level is Tutorial:
		(level as Tutorial).asked = true
	_book_open = false
	_card.helped()
	Sfx.play("open")
	for t: String in [level.objective(level.active), level.tip(level.active)]:
		if _light_up(t, 9.0, true):
			return
	if coach: # what to do now has no place: the hand on the screen shows it, or the red ring
		return
	var thing := Phrases.thing(Phrases.pictures(level.objective(level.active), level, level.active))
	for n: String in ["idea", "machine", "wall", "gate", "board", "mate"] if not level.fighting() else ["idea", "boss"]:
		if guide.show(PackedStringArray(["idea", n]), 7.0, true, thing): # as soon as there is an idea it takes the place of the other
			_look_over = true
			return


## A tap on the pictures of the task: where is that? It says nothing about the way to solve it.
func where_is_it() -> void:
	Sfx.play("click")
	if not _light_up(level.objective(level.active), 6.0, false):
		toggle_book()


func _light_up(text: String, seconds: float, deep: bool) -> bool:
	var places := Phrases.places(text, How.world_of(level))
	if places.is_empty() or not guide.show(places, seconds, deep, Phrases.thing(Phrases.pictures(text, level, level.active))):
		return false
	_look_over = true
	return true


## A new task lights up for a moment, when it is not right in front of you.
func _show_task(t: String) -> void:
	var places := Phrases.places(t, How.world_of(level))
	var over := "gate" in places or not level.fighting() and level.puzzle_done(level.stage)
	if level.has_meta("bot") or guide.left > 0.3 and guide.asked() and not over: # what you have asked for stays, until the puzzle is solved
		return
	if places.is_empty(): # what was lit up belongs to the task before
		guide.stop()
	if places.is_empty() or not guide.show(places, 5.0, false, Phrases.thing(Phrases.pictures(t, level, level.active))):
		return
	var at := guide.first()
	if at == Vector3.INF or at.distance_to(level.me().global_position) < 2.2:
		guide.stop()


## In the tutorial the place of the task stays lit until you are there.
func _keep_lit(delta: float) -> void:
	_lit -= delta
	if _book_open or coach.cheering() or level.done or not level.started:
		return
	var places := Phrases.places(_card.text, "tutorial")
	if places.is_empty() or "idea" in places: # that would be the answer
		return
	if guide.left > 0.0: # it goes on without a flicker
		if guide.left < 0.6 and guide.is_about(places) and guide.first() != Vector3.INF and guide.first().distance_to(level.me().global_position) > 1.8:
			guide.left = 6.0
		return
	if _lit > 0.0:
		return
	_lit = 0.4
	var there: Array[Guide.Mark] = []
	for n in places:
		there.append_array(guide.find(n, level.active))
	if not there.is_empty() and there[0].at.call().distance_to(level.me().global_position) > 1.8:
		guide.show(places, 6.0, false, Phrases.thing(_card.pics))


# --- The AI's menu -------------------------------------------------------------------------------

## What the companion can do right now, as tiles in one or two rows.
func toggle_ask() -> void:
	if _menu:
		_menu.queue_free()
		_menu = null
		controls.blocked = Rect2()
		return
	if level.companion == null:
		return
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 6)
	var opts := level.companion.options()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var name_ := UI.plate("navy", Vector4(10, 4, 24, 12), false)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(Icons.rect(level.ai + "_face", 50))
	row.add_child(UI.label("ASK " + level.ai.to_upper(), 21, UI.CREAM, true))
	name_.add_child(row)
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_)
	var x := UI.button("", "red", 18, Vector2(62, 62), "cross")
	x.pic_size = 30.0
	x.pressed.connect(toggle_ask)
	top.add_child(x)
	_menu.add_child(top)
	var grid := GridContainer.new()
	grid.columns = opts.size() if opts.size() <= 4 else ceili(opts.size() / 2.0)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	var m := UI.safe_margins(get_viewport())
	var wide := clampf((size.x - m.x - m.z - 142.0 - 24.0) / grid.columns - 8.0, 84.0, 148.0 if opts.size() <= 4 else 126.0)
	for o: Array in opts:
		var pics := Phrases.pictures(o[0], level, level.active)
		var b := PicTile.new(pics if pics else ["question"], Phrases.short(o[0], How.world_of(level)), o[2] if o.size() > 2 else "paper", Vector2(wide, 132 if opts.size() <= 4 else 116), 16 if opts.size() <= 4 else 14)
		b.pressed.connect(func():
			toggle_ask()
			_asked = level.clock + 12.0 # it may have to think
			if level.companion:
				level.companion.take(o[1]))
		grid.add_child(b)
	_menu.add_child(grid)
	add_child(_menu)
	_menu.reset_size()
	var at := Vector2(size.x - m.z - 142.0 - _menu.size.x, clampf(300.0 - _menu.size.y * 0.5, 26.0, maxf(26.0, size.y - _menu.size.y - 14.0)))
	_menu.position = at
	UI.pop(_menu)
	controls.blocked = Rect2(at - Vector2(8, 8), _menu.size + Vector2(16, 16))


# --- What is said --------------------------------------------------------------------------------

## In the tutorial: the tick, or the task that is held up in the middle.
func _something_large() -> bool: return coach != null and (coach.cheering() or _card.is_large() or _card.text != level.objective(level.active))


func _on_spoke(who: String, text: String) -> void:
	if text.contains("behind your compass") and not _book_open: # nothing is lost: the compass says that something is new
		_card.news = true
		_news_in = "clue"
	var asked := level.clock < _asked
	if _hushed.has(text) and not asked:
		return
	if asked and _menu == null and not level.fighting() and _light_up(text, 7.0, true): # an idea you have asked for: show it, too
		Sfx.play("open")
	if not Settings.bubbles:
		if asked:
			say(text)
			_toast_left = 3.2 + text.length() * 0.035
		return
	if text != _bubble: # the same once more stays where it is
		_bubble_pos = Vector2.INF
	_bubble = text
	_bubble_pics = Phrases.pictures(text, level, level.active)
	_bubble_left = 3.2 + text.length() * 0.035
	_bubble_since = 0.0
	_voice = who


## What was said is over: in the tutorial a new lesson begins.
func drop_bubble() -> void:
	_bubble_left = 0.0
	_voice = ""


func say(t: String) -> void:
	if coach and Phrases.pictures(t, level, level.active) == Phrases.pictures(level.objective(level.active), level, level.active): # the task says it already
		return
	_toast.put(t, Phrases.pictures(t, level, level.active))
	_toast.position = Vector2((size.x - _toast.size.x) * 0.5, 156)
	_toast_left = 2.4 + t.length() * 0.012


func hide_all() -> void:
	controls.visible = false
	first.visible = false
	_card.visible = false
	_note.visible = false
	_toast.visible = false
	guide.stop()
	if _menu:
		toggle_ask()


func _on_stage(n: int) -> void:
	if n > 0 and coach == null:
		say("Stage %d complete!" % n)
		Sfx.jingle("stage", 2.6)
	_refresh()


func _refresh() -> void:
	if coach and coach.cheering(): # the next task comes when the tick is gone, see _process
		return
	var t := level.objective(level.active)
	if not _card.put(t):
		return
	if coach:
		var n := (level as Tutorial).lesson if (level as Tutorial).here() else 100 + level.stage
		var what := (level as Tutorial).now()
		if what == "rescue" and level.friend().down: # this is what counts, not the apple before
			n = 200
		if n != _lesson and what != "carry" and (what != "rescue" or n == 200): # carry: there the camera looks over at what SHOW ME has found
			_card.hold_up(0.9 if _lesson < 0 else 0.0)
		_lesson = n
	if not _card.pinned() and not _book_open:
		_card.news = true
		_news_in = "bulb"
		_card.jump()
	_to_show = t


func _process(delta: float) -> void:
	if not is_instance_valid(level) or not level.is_inside_tree(): # it is being taken down
		return
	_toast_left -= delta
	var waits := _book_open or _something_large() # what the AI says waits until you can see it
	if _voice != "" and not waits:
		Sfx.play("talk", 1.15 if _voice == "coral" else 0.92)
		_voice = ""
	_bubble_since += delta if not waits else 0.0
	_bubble_left = _bubble_left - (0.0 if waits else delta) if Settings.bubbles else 0.0
	if _toast_left < 0.0:
		_toast.modulate.a = maxf(_toast.modulate.a - delta * 3.0, 0.0)
	_notes()
	if coach:
		if not coach.cheering() and _card.text != level.objective(level.active):
			_refresh()
		_keep_lit(delta)
	if _to_show != "" and level.started:
		_show_task(_to_show)
		_to_show = ""
	_toast.position.y = clampf(_note.place.end.y + 8.0 if _note.shown() else 0.0, 156.0, size.y - _toast.size.y - 60.0) # below the card with the help
	_card.covered = _note.seen()
	if level.eye:
		level.eye.thumbs = controls.busy()
		var you := level.me().get_global_transform_interpolated().origin
		var hat := level.cam.unproject_position(Vector3(you.x, level.eye._ground + 1.85, you.z)).y # a hop does not move the picture
		level.eye.lower = clampf((_note.place.end.y + 8.0 - hat) / (size.y * 0.1) + level.eye._low, 0.0, 2.2) if _note.shown() else 0.0 # the card must not hide you
	if _note.stage() != _warm:
		_warm = _note.stage()
		How.warm(How.world_of(level), _warm)
	_card.offer = "info" if not _known.has(_note.stage()) and How.has(How.world_of(level), _note.stage()) else "" # how it works, not seen yet
	controls.meant = coach.button() if coach else (guide.button if guide.left > 0.0 else "")
	if _look_over and guide.thinking() and guide.left < 8.4 and _toast_left <= 0.0: # a hard one on a slow phone
		say("One moment...")
	if _look_over and guide.first() != Vector3.INF and not (coach and coach.cheering()):
		_look_over = false
		var at: Array = _edge(guide.first() + Vector3(0, 1.0, 0), 190.0)
		if (guide.first().distance_to(level.me().global_position) > FAR or not at[0]) and not level.fighting():
			level.eye.glance(guide.first(), 1.8)
	elif _look_over and guide.left <= 0.0:
		_look_over = false
	queue_redraw()


## Shows the sign next to you, or the whole card when the compass is tapped.
func _notes() -> void:
	level.sign_near = ""
	if level.done:
		_note.close()
		if _menu:
			toggle_ask()
	if level.done or not level.started:
		return
	var b := level.board_near()
	if b == null or b.id != _reading:
		_reading = ""
	if _book_open:
		_note.book(not _card.pinned())
		if _note.tab == "info":
			_known[_note.stage()] = true
	elif b and level.me().carrying == "" and (_reading == b.id or ((level as Tutorial).now() == "sign" if coach else Settings.signs) and not level.fighting() and _shut.get(b.id, 0) != hash(_says(b))): # with a new rule on it a closed sign opens again
		_note.sign(b, _says(b))
		if HintCard.stage_of(b) > 0:
			_known[HintCard.stage_of(b)] = true
	else:
		_note.close()
		if b and level.me().carrying == "":
			level.sign_near = b.id


## What a sign says to you now.
func _says(b: Board) -> Array:
	return b.text(b.only if b.only != "" and b.only == level.ai and level.notes.has(b.id) else level.active)


# --- Drawn over the world ------------------------------------------------------------------------------

## Where a place in the world is on the screen: [is it to be seen, point, direction from the middle]. What is not to be
## seen gets a point at the edge, clear of the buttons.
func _edge(at: Vector3, border := 24.0) -> Array:
	var behind := level.cam.is_position_behind(at)
	var p := level.cam.unproject_position(at)
	if not behind and p.x > border and p.y > border and p.x < size.x - border and p.y < size.y - border:
		return [true, p, Vector2.ZERO]
	var inner := Rect2(Vector2(80, 170), size - Vector2(160, 260))
	var mid := size * 0.5
	var d := (p - mid) * (-1.0 if behind else 1.0)
	d = d.normalized() if d.length() > 1.0 else Vector2.RIGHT
	var k := minf(absf(inner.size.x * 0.5 / d.x) if absf(d.x) > 0.001 else 9999.0, absf(inner.size.y * 0.5 / d.y) if absf(d.y) > 0.001 else 9999.0)
	var e := inner.get_center() + d * k
	for i in 2:
		for b: Array in controls.busy(): # up along the edge, until it is clear of the buttons
			var c: Vector2 = b[0]
			var r: float = b[1] + 46.0
			if e.distance_to(c) < r:
				e.y = c.y - sqrt(r * r - (e.x - c.x) * (e.x - c.x))
	if e.y < 392.0: # beside the column of buttons at the right
		e.x = minf(e.x, size.x - controls._m.z - 186.0)
	return [false, e.clamp(Vector2(52, 52), size - Vector2(52, 52)), d]


## A round picture at the edge with an arrow that says where it is.
func _pointer(e: Vector2, d: Vector2, col: Color, picture: String, r := 34.0) -> void:
	var o := Vector2(-d.y, d.x)
	var out := 4.0 * absf(sin(Time.get_ticks_msec() * 0.004))
	for i in 2:
		var g := 5.0 * (1 - i)
		draw_colored_polygon(PackedVector2Array([e + d * (r + 24.0 + out + g * 1.3), e + d * (r - 4.0) + o * (19 + g), e + d * (r - 4.0) - o * (19 + g)]), RoundKey.LINE if i == 0 else col)
	RoundKey.body(self, e, r, col)
	Icons.draw(self, picture, e, r * 1.22)


## The name over the friend, or their head at the edge when they are out of sight. The same for what is shown to you.
func _draw() -> void:
	_bubble_at = Rect2()
	if not is_instance_valid(level) or level.done or level.cam == null:
		return
	var danger := _show_hearts()
	if danger and _note.seen() < 0.1:
		_hearts(Vector2(size.x * 0.5, 44), level.hearts[level.active], 44.0)
	if _note.seen() < 0.1:
		_boss_plate()
	var talks := _bubble_left > 0.0 and _menu == null and not _book_open and not _something_large()
	if not talks:
		_bubble_pos = Vector2.INF
	var p := Vector2.INF ## of the last one
	var edge: Array[Vector2] = [] ## where heads are already
	for them: String in level.others(level.active):
		var f: Player = level.players[them]
		if f.seat is Saddle and level.me().seat is Saddle: # the four sit too close together for names
			continue
		var speaks: bool = level.crew().size() == 2 or them == _voice
		var at := f.get_global_transform_interpolated().origin + Vector3(0, 2.15 + f.crown, 0)
		var col := Props.who_color(f.who)
		var e := _edge(at)
		p = e[1]
		if e[0]:
			var name_t := Cast.name_of(f.who)
			var w := UI.title_font().get_string_size(name_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var r := Rect2(p - Vector2(w * 0.5 + 12, 28), Vector2(w + 24, 28))
			if _bubble_left <= 0.0 or not speaks or _book_open or _something_large(): # the bubble shows who it is
				draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -3), p + Vector2(7, -3), p + Vector2(0, 7)]), RoundKey.LINE)
				KitBox.stamp(get_canvas_item(), "chip_navy", r)
				UI.write(self, name_t, Rect2(r.position, r.size - Vector2(0, 2)), 16, col.lightened(0.45), Color(0, 0, 0, 0.4))
			if danger:
				_hearts(r.position + Vector2(r.size.x * 0.5, -12 if _bubble_left <= 0.0 else 14), level.hearts[f.who], 21.0)
			if talks and speaks:
				_talk(p + Vector2(0, -16 if not danger else -30), col, f.who)
		else:
			for q in edge:
				if p.distance_to(q) < 78.0:
					p.y = q.y + (78.0 if q.y < size.y * 0.5 else -78.0)
			edge.append(p)
			_pointer(p, e[2], col, f.who + "_face")
			if talks and speaks:
				_talk(p + Vector2(0, -44), col, f.who)
	if guide.left > 0.3 and guide.first() != Vector3.INF:
		var g := _edge(guide.first() + Vector3(0, 0.8, 0), 60.0)
		var q: Vector2 = g[1]
		if g[0] and q.x > size.x - controls._m.z - 132.0 and q.y < 356.0: # the buttons at the right are over it
			g = [false, Vector2(size.x - controls._m.z - 178.0, q.y), Vector2.RIGHT]
		if not g[0] and _bubble_at.size.x > 0.0 and _bubble_at.grow(44.0).has_point(g[1]): # beside the speech bubble, never on it
			var up := _bubble_at.position.y - 48.0
			var down := _bubble_at.end.y + 48.0
			g[1].y = down if g[1].y > _bubble_at.get_center().y and down < size.y - 60.0 or up < 60.0 else up
		if not g[0] and (g[1] as Vector2).distance_to(p) > 70.0:
			_pointer(g[1], g[2], UI.GOLD, guide.pic if guide.pic != "" else "star", 38.0)


## Who you are fighting, and its golden thing once for every hit it still takes.
func _boss_plate() -> void:
	var k := level.pack()
	var foe: Creature = k.foes()[0] if k else null
	if foe == null or not (foe is Boss or foe is StormEagle) or not foe.fighting():
		_hp = 3
		return
	var n: int = foe.state.hp
	if n < _hp:
		_hp_hop = 1.0
	_hp = n
	_hp_hop = maxf(_hp_hop - get_process_delta_time() * 1.6, 0.0)
	var world := How.world_of(level)
	var t: String = (foe as Boss).title.to_upper() if foe is Boss else "STORM EAGLE"
	var w := UI.title_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var r := Rect2(size.x - UI.safe_margins(get_viewport()).z - 138.0 - w - 190.0, 20, w + 190.0, 50)
	KitBox.stamp(get_canvas_item(), "navy", r, Color(1, 1, 1, 0.92))
	Icons.draw(self, "boss_" + world, r.position + Vector2(30, 21), 62.0)
	UI.write(self, t, Rect2(r.position + Vector2(64, 0), Vector2(w + 4.0, 44)), 18, UI.CREAM, Color(0, 0, 0, 0.4), HORIZONTAL_ALIGNMENT_LEFT)
	for i in 3:
		var c := r.position + Vector2(w + 88.0 + i * 36.0, 22)
		var u := 34.0 * (1.0 + (0.9 * _hp_hop if i == n else 0.0))
		var there := i < n or i == n and _hp_hop > 0.75
		Icons.draw(self, Phrases.GOLD[world], c, u, Color.WHITE if there else Color(0.16, 0.24, 0.28, 0.85))
		if not there:
			Icons.draw(self, "yes", c + Vector2(4, 4), 20.0)


## Hearts: big ones for you, small ones over the friend. Only where something can hit you, or while one is missing.
func _hearts(mid: Vector2, n: int, px: float) -> void:
	for i in Level.HEARTS:
		Icons.draw(self, "heart" if i < n else "heart_empty", mid + Vector2((i - (Level.HEARTS - 1) * 0.5) * px * 1.04, 0), px)


func _show_hearts() -> bool:
	return level.fighting() or coach and (level as Tutorial).now() in ["red", "rescue"] or level.hearts.values().any(func(n): return n < Level.HEARTS) or level.parts.values().any(func(p): return p is Swooper and p.state.mode != "away")


## Where the speech bubble is: over the head of who speaks, or beside it when there is no room. That is settled when a sentence
## begins and stays, until it really does not fit any more: nobody can read a bubble that hops to and fro.
func _side_of(foot: Vector2, box: Vector2, top: float) -> int:
	var m := controls._m
	var fits := func(side: int, slack: float) -> bool: return foot.x - box.x - 64.0 > 22.0 + m.x - slack if side < 0 else foot.x + box.x + 64.0 < size.x - 130.0 - m.z + slack
	var begins := _bubble_pos == Vector2.INF
	if not begins and (_bubble_side == 0 and foot.y - box.y > top - 46.0 or _bubble_side != 0 and fits.call(_bubble_side, 32.0)):
		return _bubble_side
	if foot.y - box.y > top - 10.0:
		return 0
	var you := level.cam.unproject_position(level.me().get_global_transform_interpolated().origin + Vector3(0, 1.2, 0))
	var roomy := -1 if foot.x > size.x * 0.5 else 1 # there it can stay when the speaker runs on
	for free: bool in [true, false]: # rather not on your own explorer
		for side: int in [roomy, -roomy]:
			var r := Rect2(Vector2(foot.x + side * (box.x * 0.5 + 64.0) - box.x * 0.5, maxf(foot.y - box.y * 0.5 + 26.0, top)), box)
			if fits.call(side, 0.0) and not (free and r.grow(24.0).has_point(you)):
				return side
	return 0


## A speech bubble with the head of who speaks, its pictures and the words. It keeps clear of the buttons.
func _talk(foot: Vector2, col: Color, who: String) -> void:
	var f := UI.body_font()
	var a := clampf(minf(_bubble_since / 0.14, _bubble_left / 0.25), 0.0, 1.0)
	var px := 44.0
	while PicRow.wide(_bubble_pics, px) > 330.0:
		px -= 1.0
	var row := PicRow.wide(_bubble_pics, px)
	var fs := 18
	var lines := []
	var line := ""
	for w: String in Cast.tell(Phrases.short(_bubble, How.world_of(level))).split(" "):
		if f.get_string_size(line + w, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > maxf(row, 280.0) and line != "":
			lines.append(line)
			line = ""
		line += w + " "
	lines.append(line)
	var wide := row
	for l: String in lines:
		wide = maxf(wide, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var box := Vector2(wide + 92.0, lines.size() * 22 + 27.0 + (px + 5.0 if row > 0.0 else 0.0))
	box.y = maxf(box.y, 62.0)
	var m := controls._m # the buttons at the side move inwards when the phone has a camera hole there
	var top := 158.0
	if _toast_left > 0.0: # below a message
		top = _toast.position.y + _toast.size.y + 14.0
	_bubble_side = _side_of(foot, box, top)
	var at := Vector2(clampf(foot.x - box.x * 0.5 + _bubble_side * (box.x * 0.5 + 64.0), 22 + m.x, size.x - box.x - 130 - m.z), clampf(foot.y - (box.y if _bubble_side == 0 else box.y * 0.5 - 26.0), top, size.y - box.y - 12))
	for i in 2:
		for b: Array in controls.busy():
			var c: Vector2 = b[0]
			var r: float = b[1]
			if c.distance_to(c.clamp(at, at + box)) < r: # the shorter way out: up, or to the middle
				var up := at.y + box.y - c.y + r
				var aside := at.x + box.x - c.x + r if c.x > size.x * 0.5 else c.x + r - at.x
				at += Vector2(0, -up) if up < aside else Vector2(-aside if c.x > size.x * 0.5 else aside, 0)
	_bubble_pos = at if _bubble_pos == Vector2.INF else _bubble_pos.lerp(at, 1.0 - exp(-15.0 * get_process_delta_time()))
	at = _bubble_pos
	var r := Rect2(at, box)
	if foot.y > r.end.y - 4.0 and foot.x > r.position.x + 20.0 and foot.x < r.end.x - 20.0: # a tail to who speaks
		var t := Vector2(foot.x, r.end.y)
		draw_colored_polygon(PackedVector2Array([t + Vector2(-15, -6), t + Vector2(15, -6), t + Vector2(0, 17)]), Color(RoundKey.LINE, a))
	elif foot.x > r.end.x or foot.x < r.position.x: # the same at the side
		var out := 1.0 if foot.x > r.end.x else -1.0
		var t := Vector2(r.end.x if out > 0.0 else r.position.x, clampf(foot.y + 30.0, r.position.y + 24.0, r.end.y - 24.0))
		if out > 0.0 or t.y > r.position.y + 58.0: # at the left upper corner is the head of who speaks
			draw_colored_polygon(PackedVector2Array([t + Vector2(-6 * out, -14), t + Vector2(-6 * out, 14), t + Vector2(18 * out, 0)]), Color(RoundKey.LINE, a))
	KitBox.stamp(get_canvas_item(), "paper", r, Color(1, 1, 1, a))
	var x := at.x + 50.0
	var y := at.y + 9.0
	if row > 0.0:
		PicRow.paint(self, _bubble_pics, Vector2(x, y + px * 0.5), px, a, _bubble_since)
		y += px + 5.0
	else:
		y += maxf((box.y - 27.0 - lines.size() * 22) * 0.5, 0.0)
	for l: String in lines:
		draw_string(f, Vector2(x, y + fs), l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UI.INK, a))
		y += 22.0
	RoundKey.body(self, at + Vector2(15, 26), 29.0, col)
	Icons.draw(self, who + "_face", at + Vector2(15, 26), 41.0)
	if coach == null:
		RoundKey.cross(self, at + Vector2(box.x - 20, 20), 11.0, Color(0.45, 0.24, 0.14), a)
	_bubble_at = Rect2(at - Vector2(14, 4), box + Vector2(14, 4))
