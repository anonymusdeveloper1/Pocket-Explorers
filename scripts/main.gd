extends Node
## Screen flow: home > room > lobby > challenge > ready > level > results. With the AI nobody has to say
## that they are ready: home > explorer > challenge > level.
## The tutorial needs no room: it is offered at the first start and waits in the settings: home > level > home.
## Dev flags after "--": --auto-host <file>, --auto-guest <file>, --fast, --shots <dir>

## pics: what it is about. The first picture that exists is taken: "bridge|hold" is the photographed thing, or else the symbol.
const WORLDS := [
	{"id": "creek", "name": "Creek Crossing", "time": "10-15 min", "about": "Bridges, scales and rafts", "boss": "Mossback, the bridge that walks", "pics": ["bridge|hold", "scale|carry", "raft|ride"], "open": true},
	{"id": "switchworks", "name": "Switchworks", "time": "10-15 min", "about": "Clues, crates and dials", "boss": "Switchclaw, the copper crab", "pics": ["clue", "crate|push", "dial|turn"], "open": true},
	{"id": "lighthouse", "name": "Lighthouse Cove", "time": "10-15 min", "about": "Locks, mirrors and code", "boss": "Lanterna, the octopus with the lamp", "pics": ["lock", "mirror|sparkle", "lamp|bulb"], "open": true},
	{"id": "floodworks", "name": "Floodworks", "time": "10-15 min", "about": "Tanks, canals and balance", "boss": "Valvejaw, the crocodile in the lock", "pics": ["tank|count", "ferry|ride", "weight|carry"], "open": true},
	{"id": "skyrail", "name": "Skyrail", "time": "10-15 min", "about": "Tracks, switches and carts", "boss": "Captain Puff, the flying puffer fish", "pics": ["track|turn", "switch|push", "cart|ride"], "open": true},
	{"id": "grove", "name": "Glow Grove", "time": "12-18 min", "about": "Light caps, loose stones, flower rings", "boss": "Shroomshell, the glowing snail", "pics": ["cap|bulb", "stone|step_on", "ring|turn"], "open": true},
	{"id": "mine", "name": "Crystal Mine", "time": "15-20 min", "about": "A golem, a hidden picture, heavy slabs", "boss": "Digmore, the mole in the dark", "pics": ["golem|robot", "picture|look", "slab|push"], "open": true},
	{"id": "observatory", "name": "Star Observatory", "time": "15-20 min", "about": "Star lines, planet discs, star grid", "boss": "Ursa, the star bear", "pics": ["star", "disc|carry", "grid|count"], "open": true},
	{"id": "cliff", "name": "Eagle Cliff", "time": "15-20 min", "about": "Hammer and bow: pegs, ropes, snowballs", "boss": "The storm eagle", "pics": ["hammer|hit", "bow|shoot", "climb"], "open": true},
	{"id": "falls", "name": "Frozen Falls", "time": "15-20 min", "about": "Shield and frost staff: ice that melts again", "boss": "Tundro, the mammoth", "pics": ["shield|block", "staff|sparkle", "climb"], "open": true},
	{"id": "clockwork", "name": "Clockwork Tower", "time": "15-20 min", "about": "Hook and hammer: turning wheels, heavy brass", "boss": "Ticktock, the wind-up beetle", "pics": ["hook|throw", "hammer|hit", "cog|gear"], "open": true},
	{"id": "tree", "name": "Elder Tree", "time": "15-20 min", "about": "Bow and shield: leaves that open and close", "boss": "King Nutkin, the squirrel king", "pics": ["bow|shoot", "shield|block", "climb"], "open": true},
	{"id": "giant", "name": "Sleeping Giant", "time": "15-20 min", "about": "Sun blade and hook: light wakes old stones", "boss": "Grum, the stone giant", "pics": ["blade|sparkle", "hook|throw", "climb"], "open": true},
	{"id": "ruins", "name": "Rainbow Ruins", "time": "10-15 min", "about": "For four: everybody can do one thing", "four": true, "pics": ["four_face", "lamp_tile", "roll_stone"], "open": true},
	{"id": "lagoon", "name": "Lily Lagoon", "time": "10-15 min", "about": "For four: ride the giant frog together", "four": true, "pics": ["four_face", "frog", "pike"], "open": true},
	{"id": "meadow", "name": "Midnight Meadow", "time": "10-15 min", "about": "For four: lanterns, shadows and bridges of light", "four": true, "pics": ["four_face", "moonflower", "piggyback"], "open": true},
	{"id": "penguins", "name": "Penguin Pass", "time": "10-15 min", "about": "For four: throw the baby penguin home", "four": true, "pics": ["four_face", "chick", "nest"], "open": true},
	{"id": "seasons", "name": "Season Shore", "time": "10-15 min", "about": "For four: everybody brings one season", "four": true, "pics": ["four_face", "season_bell", "year_tree"], "open": true},
]
const TUTORIAL := {"id": "tutorial", "name": "Tutorial"} ## it is no challenge, so it is not in the book
## The switches in the settings: name, what it is called in Settings.
const SWITCHES := [["Vibration", "vibration"], ["Left hand", "left_handed"], ["Show the task", "task_open"], ["Signs pop up", "signs"], ["AI talks", "bubbles"]]

var camp: Camp
var level: Level
var ui: CanvasLayer
var screen: Control
var overlay: Control
var hud: Hud
var where := ""
var _code_text := ""
var _pick := 0
var _refresh := Callable()
var _out := Callable() ## what closes the window that is open, for the back button
var _way_back := Callable() ## where the arrow of this screen leads
var _fade: ColorRect
var _cover: Control ## the picture of a challenge, while its world is being built
var _rejoin := false
var _last_seed := 0
var _last_world := "creek"
var _walkie: Walkie ## the screen for the code, while it is open
var _calm := false ## the room has only grown: nothing slides in again
var _direct := false ## with the AI a chosen challenge begins at once
var _wait: WaitCard ## the window that waits for a lost friend, while it is open
var _wait_words: Label
var _waited := 0.0 ## seconds
var _book_seen := false ## the host has the challenges open, as far as this phone has noticed
var _kept := 0 ## what was written down last, see _keep_game
var _kept_clock := 0.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	ui = CanvasLayer.new()
	add_child(ui)
	var top := CanvasLayer.new()
	top.layer = 10
	add_child(top)
	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.14, 0.18, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_fade)
	Net.lobby_changed.connect(_lobby_changed)
	Net.join_failed.connect(_on_join_failed)
	Net.join_progress.connect(func(t: String):
		if _walkie:
			var found := t.begins_with("Found")
			_walkie.show_state("found" if found else "search", "Found! Going in…" if found else "Looking for your friend…", "yes" if found else "look"))
	Net.joined.connect(func():
		Sfx.play("join")
		_book_seen = false
		if not Net.in_game: # else the challenge comes in a moment, and until then the window says so
			_lobby()
		elif _wait:
			set_meta("returned", true)
			_wait_window(true))
	Net.friend_connected.connect(_on_friend)
	Net.friend_lost.connect(_on_friend_lost)
	Net.line_lost.connect(_on_line_lost)
	Net.heir_found.connect(func():
		if _wait and level and Net.is_host(): # the friend goes on with this game: into theirs
			Net.join_heir()
			_wait_window())
	Net.page_turned.connect(func():
		if where == "challenges" and _refresh.is_valid():
			_refresh.call())
	Net.room_closed.connect(_on_room_closed)
	Net.launch.connect(_on_launch)
	var pen := Timer.new()
	pen.process_mode = PROCESS_MODE_ALWAYS
	pen.wait_time = 2.0
	pen.autostart = true
	pen.timeout.connect(_keep_game)
	add_child(pen)
	_open_camp()
	_home()
	if Settings.tutorial == "" and (Settings.keep and OS.get_cmdline_user_args().is_empty() or has_meta("first")): # the first start on this phone
		_welcome()
	_dev_flags()
	if overlay == null and where == "home" and not "--go-on" in OS.get_cmdline_user_args():
		_offer_to_go_on()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST]: # perhaps the phone closes it now
		_keep_game(true)
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: # Android's back button, or a swipe in from the side
		if overlay: # some windows want an answer
			if _out.is_valid():
				_out.call()
		elif where == "level":
			_ask_pause()
		elif where == "home":
			get_tree().quit()
		elif _way_back.is_valid():
			_way_back.call()


# --- Screens --------------------------------------------------------------------

func _open_camp() -> void:
	if camp == null:
		if where != "": # out of a level: a short blink instead of a jump
			_fade.color.a = 1.0
			_fade.create_tween().tween_property(_fade, "color:a", 0.0, 0.35)
		camp = Camp.new()
		camp.process_mode = PROCESS_MODE_PAUSABLE
		add_child(camp)
	Sfx.place("camp")


func _swap(name_: String) -> Control:
	_settle()
	if screen:
		screen.hide() # at once: another finger that is lifted in the same moment must not press anything in it
		screen.queue_free()
	_close_overlay()
	where = name_
	_refresh = Callable()
	_way_back = Callable()
	_walkie = null
	screen = Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.set_meta("size", Net.size())
	ui.add_child(screen)
	screen.modulate.a = 0.0
	screen.create_tween().tween_property(screen, "modulate:a", 1.0, 0.22)
	return screen


func _place(c: Control, anchor: Vector2, offset: Vector2, parent: Control = null) -> void:
	(parent if parent else screen).add_child(c)
	_pin(c, anchor, offset)


## Holds it at a corner, an edge or the middle, with the size it needs now.
func _pin(c: Control, anchor: Vector2, offset: Vector2) -> void:
	c.reset_size()
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	var s := c.get_combined_minimum_size().max(c.size)
	c.offset_left = offset.x - s.x * anchor.x
	c.offset_right = c.offset_left + s.x
	c.offset_top = offset.y - s.y * anchor.y
	c.offset_bottom = c.offset_top + s.y


## Slides in from `from` and settles at its place. Only the way is added and taken off again: the place itself may
## change meanwhile, when a phone turns or the words get longer.
func _enter(c: Control, from: Vector2, late := 0.0) -> void:
	if _calm:
		return
	var far := [0.0]
	var slide := func(k: float):
		var d: Vector2 = from * (k - far[0])
		far[0] = k
		c.offset_left += d.x
		c.offset_right += d.x
		c.offset_top += d.y
		c.offset_bottom += d.y
	slide.call(1.0)
	var t := c.create_tween()
	t.tween_interval(late)
	t.tween_method(slide, 1.0, 0.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _back(action: Callable) -> void:
	_way_back = action
	var b := UI.button("", "wood", 24, Vector2(80, 82), "back")
	b.set_meta("sound", "back")
	var m := UI.safe_margins(get_viewport())
	_place(b, Vector2.ZERO, Vector2(30 + m.x, 24))
	b.pressed.connect(func(): action.call())


func _home() -> void:
	camp.show_view("home")
	_swap("home")
	var m := UI.safe_margins(get_viewport())
	var sign_ := HomeSign.new()
	_place(sign_, Vector2(0, 1), Vector2(46 + m.x, 4))
	sign_.picked.connect(func(way: String): {"create": _create_room, "join": _join, "ai": _play_ai}[way].call())
	_enter(sign_, Vector2(0, 420), 0.05)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(545, 266)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(logo, Vector2.ZERO, Vector2(38 + m.x, 32))
	logo.pivot_offset = Vector2(270, 133)
	_enter(logo, Vector2(0, -320))
	var bob := logo.create_tween().set_loops()
	bob.tween_property(logo, "rotation", 0.012, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(logo, "rotation", -0.012, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var gear := UI.button("", "wood", 24, Vector2(84, 86), "gear")
	_place(gear, Vector2(1, 0), Vector2(-30 - m.z, 24))
	gear.pressed.connect(_settings)


func _create_room() -> void:
	if Net.host_room():
		Sfx.play("join")
		_lobby()


## Straight into a game with the AI: choose an explorer, choose a challenge, and off.
func _play_ai() -> void:
	if Net.host_room():
		Net.set_ai(true)
		Sfx.play("join")
		_lobby()


func _join() -> void:
	camp.show_view("home")
	_swap("join")
	_back(_leave_room)
	_walkie = Walkie.new()
	_place(_walkie, Vector2(0, 0.5), Vector2(130 + UI.safe_margins(get_viewport()).x, 4))
	_walkie.send.connect(func(c: String):
		_code_text = c
		Net.join_room(c))
	_enter(_walkie, Vector2(0, 700))


## Why something did not work: a picture and a few words instead of a sentence.
func _why(reason: String) -> Array:
	for w: Array in [["not valid", "question", "This code does not exist. Check the numbers"], ["Connect to the same", "wifi_off", "This phone has no Wi-Fi"], ["already full", "together", "This room is full"], ["different game", "warning", "Get the newest game on both phones"], ["No room", "phones", "Nobody there. Same code? Same Wi-Fi?"], ["Could not open", "warning", "Close the other game and try again"], ["closed the room", "camp", "Your friend has gone"]]:
		if reason.contains(w[0]):
			return [w[1], w[2]]
	return ["warning", reason]


func _on_join_failed(reason: String) -> void:
	var w := _why(reason)
	Sfx.play("wrong")
	if where == "join" and _walkie:
		_walkie.show_state("bad", w[1], w[0])
	else:
		if where != "home" or _wait: # it was looking for a room it has been in, and that has ended
			SavedGame.drop()
			_close_level()
			_open_camp()
			_home()
		_notice("No room", w[1], [["OK", "teal", _close_overlay, "check"]], _close_overlay, _badged(w[0], "no"))


func _leave_room() -> void:
	SavedGame.drop()
	Net.leave()
	_close_level()
	_open_camp()
	_home()


func _lobby() -> void:
	_close_level()
	_open_camp()
	camp.show_view("lobby")
	_swap("lobby")
	_back(_leave_room)
	Net.open_book(false)
	Net.look_at_page("")
	var m := UI.safe_margins(get_viewport())
	var many := Net.size()
	var four := Net.four()
	var tags := []
	var areas := []
	var racks := []
	var nobody := [] # a question mark where nobody stands yet
	var under := [] # what stands under the places in a room for four: [button, place]
	for i in many: # the places: that of the owner on the left, those of the friends or the AI beside it
		var area := Button.new() # whoever stands there waves when tapped
		area.focus_mode = Control.FOCUS_NONE
		for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			area.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		area.pressed.connect(func():
			Sfx.play("click")
			if Net.part_at(i) != "":
				camp.celebrate(Net.part_at(i)))
		screen.add_child(area)
		areas.append(area)
		var tag := NameTag.new()
		screen.add_child(tag)
		tags.append(tag)
		if i > 0:
			nobody.append(Icons.rect("question", 92 if four else 116))
			screen.add_child(nobody[-1])
	var show_code := _code_plate()
	var show_heads := _heads_plate()
	var spare := UI.chip(Net.code, "glass", "radio", 17) # with the AI a friend can still come in
	_place(spare, Vector2(1, 0), Vector2(-30 - m.z, 108))
	for i in many:
		var rack := FigureRack.new(i)
		_place(rack, Vector2(0.5, 1), Vector2(-294 if i == 0 else 294, -104)) # under the places, on every screen
		racks.append(rack)
		under.append([rack, i])
		if four and i > 0 and Net.is_host(): # an AI for a free place, and away with it again
			for on: bool in [true, false]:
				var b := UI.button("ADD AI", "lila", 22, Vector2(196, 78), "ai_head") if on else UI.button("", "paper", 20, Vector2(78, 78), "cross")
				b.set_meta("on", on)
				_place(b, Vector2(0.5, 1), Vector2(0, -106))
				b.pressed.connect(Net.add_robot.bind(i) if on else Net.drop_robot.bind(i))
				under.append([b, i])
	var next := UI.button("CHALLENGES", "teal", 28, Vector2(400, 80), "map")
	next.go = true
	_place(next, Vector2(0.5, 1), Vector2(0, -12))
	next.pressed.connect(_challenges)
	var wish := _wish_plate()
	var trip := CodeTrip.new(Net.code)
	_place(trip, Vector2(0.5, 1), Vector2(0, -10))
	_enter(trip, Vector2(0, 260), 0.15)
	var wait := PanelContainer.new() # what is missing, in pictures
	wait.add_theme_stylebox_override("panel", KitBox.make("glass", Vector4(20, 8, 22, 8), 0.0))
	wait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(wait)
	var ai := UI.button("PLAY WITH AI", "lila", 24, Vector2(318, 84), "ai_head") # it takes the empty place
	_place(ai, Vector2(0.5, 1), Vector2(294, -104))
	_enter(ai, Vector2(0, 260), 0.10)
	ai.pressed.connect(func(): Net.set_ai(true))
	var real := UI.tile("phones", "FRIEND", "paper", Vector2(136, 92), 17) # and gives it back
	_place(real, Vector2(0.5, 1), Vector2(0, -100))
	real.pressed.connect(func(): Net.set_ai(false))
	var third := UI.tile("plus", "ADD AI", "lila", Vector2(112, 112), 17) # with a third one the room grows, a friend can come in too
	_place(third, Vector2(1, 0.5), Vector2(-26 - m.z, 0))
	third.pressed.connect(func(): Net.add_robot())
	_refresh = func():
		if camp.dress():
			Sfx.play("chime", 1.0, -4.0)
		for i in many:
			var part := Net.part_at(i)
			var o := Net.owner_of(part)
			var tag: NameTag = tags[i]
			tag.visible = part != ""
			tag.who = part
			tag.turn("" if part == "" else ("you" if o == Net.my_id() else ("ai" if Net.is_ai(o) else "friend")), Net.done_by(part).size() if Net.friend_present() and not Net.has_ai() and not Net.is_ai(o) else -1)
			(areas[i] as Control).visible = part != ""
			(racks[i] as FigureRack).refresh()
			if i > 0:
				(nobody[i - 1] as Control).visible = part == ""
		for u: Array in under:
			if u[0] is KitButton:
				u[0].visible = Net.part_at(u[1]) == "" if u[0].get_meta("on") else Net.is_ai(Net.owner_of(Net.part_at(u[1])))
		show_code.call()
		show_heads.call()
		var alone := not Net.friend_present() # somebody is missing
		spare.visible = Net.has_ai() and Net.online and not four
		next.visible = Net.both_claimed() # the friend may look at them too
		UI.wink(next, next.visible)
		wish.call()
		ai.visible = Net.is_host() and alone and not four
		real.visible = Net.has_ai() and not four
		third.visible = Net.is_host() and not alone and not four
		trip.visible = alone and Net.online
		for c in wait.get_children():
			wait.remove_child(c)
			c.queue_free()
		wait.visible = alone and not Net.online
		if wait.visible:
			wait.add_child(_picture_line("No Wi-Fi: play with the AI", ["wifi_off", "right", "ai_head"], 56, 20, UI.CREAM))
			_pin(wait, Vector2(0.5, 1), Vector2(0, -14))
	screen.set_meta("tags", tags)
	screen.set_meta("areas", areas)
	screen.set_meta("racks", racks)
	screen.set_meta("nobody", nobody)
	if four:
		screen.set_meta("under", under)
	_refresh.call()


## Beside the button to the challenges: what the friend would like to play. A tap opens the book there.
func _wish_plate() -> Callable:
	var b := UI.button("", "paper", 20, Vector2(206, 80))
	_place(b, Vector2(0.5, 1), Vector2(316, -12))
	var id := ["", ""] # the challenge, and who wishes for it
	var pic: Array[Texture2D] = [null] # held here, or it would be gone before it is painted
	b.draw.connect(func():
		if id[0] == "":
			return
		Icons.draw(b, id[1] + "_head", Vector2(38, 36), 50)
		b.draw_texture_rect(pic[0], Rect2(72, 10, 92, 52), false)
		Icons.draw(b, "heart", Vector2(172, 26), 40))
	b.pressed.connect(func():
		_pick = maxi(_worlds().find(_world(id[0])), 0)
		_challenges())
	return func():
		var by: Array = Net.lobby.claims.keys().filter(func(who): return Net.wish_of(who) != "") if Net.is_host() and Net.both_claimed() else []
		var now := Net.wish_of(by[0]) if by else ""
		if now != id[0] and now != "":
			UI.pop(b)
			Sfx.play("chime", 1.15)
			pic[0] = ChallengeBook.small(ChallengeBook.paths(now)[0])
		id[0] = now
		id[1] = by[0] if by else ""
		b.visible = now != ""
		b.queue_redraw()


## The wooden sign at the top: the code for a friend, or that you play with the AI. In a room for four always the code: a
## friend can take the place of an AI. Returns what keeps it up to date.
func _code_plate() -> Callable:
	var plate := UI.plate("wood", Vector4(40, 5, 40, 13))
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 14)
	plate.add_child(line)
	var pic := Icons.rect("radio", 70)
	line.add_child(pic)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -7)
	line.add_child(words)
	var small := UI.label("ROOM CODE", 15, UI.CREAM, true)
	words.add_child(small)
	var big := UI.label(Net.code, 44, Color.WHITE, true)
	words.add_child(big)
	_place(plate, Vector2(0.5, 0), Vector2(0, 18))
	_enter(plate, Vector2(0, -140))
	return func():
		var ai := Net.has_ai() and not Net.four()
		pic.texture = Icons.tex("ai_head" if ai else "radio")
		small.visible = not ai
		big.text = "PLAY WITH AI" if ai else Net.code
		big.add_theme_font_size_override("font_size", 30 if ai else 44)
		var w := plate.get_combined_minimum_size().x # in the middle again; it may still be sliding down
		plate.offset_left = -w * 0.5
		plate.offset_right = w * 0.5


## Who is here: a head for every place. An empty place is a shadow, and whoever comes jumps into it.
func _heads_plate() -> Callable:
	var plate := UI.plate("navy", Vector4(16, 5, 20, 13), false)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	plate.add_child(line)
	var pics: Array[TextureRect] = []
	for i in Net.size():
		pics.append(Icons.rect("friend", 50))
		line.add_child(pics[i])
	var number := UI.label("1/%d" % Net.size(), 27, UI.CREAM, true)
	number.custom_minimum_size = Vector2(66, 50)
	line.add_child(number)
	_place(plate, Vector2(1, 0), Vector2(-30 - UI.safe_margins(get_viewport()).z, 24))
	_enter(plate, Vector2(0, -140), 0.06)
	var here := [_heads()]
	return func():
		var now := _heads()
		number.text = "%d/%d" % [Net.lobby.peers, now.size()]
		for i in pics.size():
			var p := pics[i]
			p.texture = Icons.tex(now[i] if now[i] != "" else "friend")
			p.modulate = Color.WHITE if now[i] != "" else Color(0.02, 0.10, 0.13, 0.55)
			if here[0][i] == "" and now[i] != "":
				p.pivot_offset = Vector2(25, 25)
				p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.5).from(Vector2.ONE * 1.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		here[0] = now


## The heads in this room, "" where nobody is: for two you and the other one, for four as they stand in the camp.
func _heads() -> Array:
	if Net.four():
		return range(4).map(func(i): return "" if Net.part_at(i) == "" else ("ai_head" if Net.is_ai(Net.lobby.places[i]) else Net.part_at(i) + "_head"))
	var mine := Net.my_character()
	return [mine + "_head" if mine != "" else "you", _other_head()]


## Some pictures in a row, and a few words behind them. Signs like arrow, question and hourglass are smaller.
func _picture_line(text: String, pics: Array, px: float, size: int, col: Color) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	for p: String in pics:
		h.add_child(Icons.rect(p, px * (0.62 if p in ["right", "question", "wait"] else 1.0)))
	h.add_child(UI.label(text, size, col))
	return h


## The picture of whoever plays with you: "" while there is nobody.
func _other_head() -> String:
	if not Net.friend_present():
		return ""
	if Net.has_ai():
		return "ai_head"
	for who: String in Net.lobby.claims:
		if Net.lobby.claims[who] != Net.my_id():
			return who + "_head"
	return "friend"


func _process(delta: float) -> void:
	if _wait:
		_wait_say()
		_waited += delta / maxf(Engine.time_scale, 0.01)
		if _waited > 180.0 and _waited - delta <= 180.0: # who has gone for longer than that doesn't need a bright screen here
			DisplayServer.screen_set_keep_on(false)
		if _wait.has_meta("found") and level and level.started and Net.is_host(): # the friend's phone has built the level
			_together_again()
	if where == "lobby" and screen and screen.has_meta("tags") and camp:
		var tags: Array = screen.get_meta("tags")
		var areas: Array = screen.get_meta("areas")
		for i in tags.size():
			var at := camp.where(i)
			var up := clampf(1.0 + (at.y - Camp.spots()[i].y) * 2.5, 0.0, 1.0) # nothing shows of a place that is still in the ground
			(tags[i] as Control).modulate.a = up
			var p := camp.cam.unproject_position(at + Vector3(0, 1.98, 0))
			(tags[i] as Control).position = p - Vector2(98, 90)
			var foot := camp.cam.unproject_position(at)
			var h := foot.y - p.y + 26.0
			(areas[i] as Control).position = Vector2(p.x - h * 0.34, p.y - 14.0)
			(areas[i] as Control).size = Vector2(h * 0.68, h)
			if i > 0:
				var no: Control = screen.get_meta("nobody")[i - 1]
				no.position = (p + foot) * 0.5 - no.size * 0.5
				no.modulate.a = up
			for u: Array in screen.get_meta("under", []):
				if u[1] == i:
					var wide: float = (u[0] as Control).size.x
					(u[0] as Control).position.x = clampf(camp.settled(Camp.spots()[i]).x - wide * 0.5, 14.0, maxf(screen.size.x - wide - 14.0, 14.0)) # where the place will be: a button doesn't slide along with the camera


## The challenges for so many as are here: two, or three and four.
func _worlds() -> Array: return WORLDS.filter(func(w): return w.get("four", false) == Net.four())


## The friends you look at the challenges with, also one who is away for a moment.
func _mates() -> Array:
	var me := Net.my_character()
	if Net.four():
		return range(4).map(Net.part_at).filter(func(w): return w != me and Net.lobby.claims.get(w, 0) > 0)
	return [Cast.other(me)] if Net.friend_present() and not Net.has_ai() or Net.friend_away() else []


func _challenges() -> void:
	camp.show_view("lobby")
	_swap("challenges")
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.10, 0.12, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dim)
	var list := _worlds()
	var mates := _mates()
	screen.set_meta("mates", mates)
	var page: Array = Net.lobby.get("page", ["", 0])
	if mates and not Net.is_host() and Net.lobby.get("book", false):
		_pick = maxi(list.find(_world(page[0])), 0)
	_pick = mini(_pick, list.size() - 1)
	var book := ChallengeBook.new(list, _pick, "" if not mates else ("owner" if Net.is_host() else "friend"), Net.my_character(), mates)
	if mates and Net.is_host(): # the friends come along and see what is picked
		Net.turn_page(list[_pick].id, 0)
		Net.open_book(true)
	screen.add_child(book)
	_back(_lobby)
	_refresh = book.sync
	book.turned.connect(Net.turn_page)
	book.looked.connect(Net.look_at_page)
	book.wished.connect(Net.make_wish)
	book.chosen.connect(func(id: String):
		_pick = book.pick
		if Net.has_ai(): # nobody has to say that they are ready
			_direct = true
			Net.choose_world(id)
			Net.set_ready(true)
			_direct = false
			_begin()
		else:
			Net.choose_world(id))
	UI.pop(book)


## The picture first, then the work: building a world takes a moment.
func _begin() -> void:
	if not Net.can_start():
		return
	_show_cover(Net.lobby.world)
	for i in 2:
		await get_tree().process_frame
	Net.start_game(int(get_meta("seed", -1)))
	if not Net.in_game and _cover: # somebody has left in between
		_cover.queue_free()
		_cover = null


func _show_cover(id: String) -> void:
	if _cover:
		return
	_cover = Control.new()
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade.get_parent().add_child(_cover)
	_cover.add_child(_wallpaper(id))
	var tag := UI.plate("wood", Vector4(50, 10, 50, 18))
	var l := UI.label(_world(id).name.to_upper(), 40, UI.CREAM, true)
	tag.add_child(l)
	_place(tag, Vector2(0.5, 0.5), Vector2.ZERO, _cover)
	var way := HBoxContainer.new()
	way.add_theme_constant_override("separation", 8)
	var robot := "coral" if id == TUTORIAL.id else Net.character_of(Net.AI)
	for p: String in _heads() if Net.four() else ["orange_head", "coral_head"]:
		way.add_child(Icons.rect("ai_head" if robot + "_head" == p else p, 92))
	_place(way, Vector2(0.5, 0.5), Vector2(0, 98), _cover)


## The photograph of the first stage behind everything.
func _wallpaper(id: String) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = WayStrip.view(id, 0)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -4) # its soft edge stays outside
	pic.material = UI.rounded(Vector2(1280, 720), 0.0, 0.5)
	pic.modulate = Color(0.86, 0.88, 0.92)
	return pic


func _world(id: String) -> Dictionary:
	for w: Dictionary in WORLDS + [TUTORIAL]:
		if w.id == id:
			return w
	return WORLDS[0]


func _ready_screen() -> void:
	camp.show_view("lobby")
	_swap("ready")
	var world := _world(Net.lobby.world)
	screen.add_child(_wallpaper(world.id)) # there it is
	_back(func():
		if Net.is_host():
			Net.choose_world("")
		else:
			Net.choose_again())
	var tag := UI.plate("wood", Vector4(46, 8, 46, 16))
	var tl := UI.label(world.name.to_upper(), 32, UI.CREAM, true)
	tl.custom_minimum_size = Vector2(340, 48)
	tag.add_child(tl)
	_place(tag, Vector2(0.5, 0), Vector2(0, 22))
	_enter(tag, Vector2(0, -140))
	var b := UI.frame()
	var v: VBoxContainer = b[1]
	v.add_theme_constant_override("separation", 12)
	var way := WayStrip.new(world.id, 104.0, 50.0)
	way.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(way)
	var h := GridContainer.new() # two beside each other
	h.columns = 2
	h.add_theme_constant_override("h_separation", 14)
	h.add_theme_constant_override("v_separation", 10)
	h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(h)
	var ticks := {}
	var chips := {}
	var px := 50.0 if Net.four() else 66.0
	for who: String in range(Net.size()).map(Net.part_at):
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", KitBox.make("card", Vector4(14, 4, 14, 6) if Net.four() else Vector4(14, 8, 14, 10), 0.0))
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		row.add_child(Icons.rect(who + "_head", px))
		var c := UI.chip("", "paper", "", 18)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var box := Control.new()
		box.custom_minimum_size = Vector2(104, px - 6.0)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(c)
		row.add_child(box)
		chips[who] = c
		var t := UI.check_tile(false, px - 8.0)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(t)
		ticks[who] = t
		h.add_child(card)
	var go := UI.button("I'M READY", "teal", 30, Vector2(566, 82), "check")
	v.add_child(go)
	_place(b[0], Vector2(0.5, 1), Vector2(0, -16))
	_enter(b[0], Vector2(0, 460))
	go.pressed.connect(func():
		if Net.is_host() and Net.can_start():
			_begin()
		else:
			Net.set_ready(not Net.lobby.ready.get(Net.my_id(), false)))
	_refresh = func():
		for who: String in ticks:
			var o: int = Net.lobby.claims.get(who, 0)
			(ticks[who] as KitTick).turn(Net.lobby.ready.get(o, false))
			var c: KitChip = chips[who]
			c.kind = "green" if o == Net.my_id() else ("teal" if Net.is_ai(o) else "paper")
			c.text = "YOU" if o == Net.my_id() else ("AI" if Net.is_ai(o) else "FRIEND")
			c.size = c.custom_minimum_size
			c.position = Vector2(0, (px - 6.0 - c.size.y) * 0.5)
		var me: bool = Net.lobby.ready.get(Net.my_id(), false)
		var start := Net.is_host() and Net.can_start()
		go.text = "START" if start else ("WAITING" if me else "I'M READY")
		go.pic = "play" if start else ("wait" if me else "check")
		var k := "gold" if start else ("paper" if me else "teal")
		if go.kind != k:
			go.kind = k
		go.go = start
		UI.wink(go, start or not me)
	_refresh.call()


func _lobby_changed() -> void:
	if Net.in_game or _direct:
		return
	var open: bool = Net.lobby.get("book", false)
	var opened := open and not _book_seen
	var shut := _book_seen and not open
	_book_seen = open
	if where in ["lobby", "challenges", "ready"] and screen.get_meta("size") != Net.size(): # somebody third has come: it grows. Or they have gone again
		Sfx.play("whoosh")
		_calm = where == "lobby"
		_lobby()
		_calm = false
	elif Net.lobby.world != "" and Net.both_claimed():
		if where in ["lobby", "challenges"]:
			_ready_screen()
	elif where == "ready":
		if open and (Net.both_claimed() or Net.friend_away()):
			_challenges()
		else:
			_lobby()
	elif where == "challenges" and not Net.both_claimed() and not Net.friend_away():
		_lobby()
	elif where == "challenges" and Net.four() and screen.get_meta("mates") != _mates(): # a friend has taken the place of an AI
		_challenges()
	elif Net.mode == Net.Mode.GUEST and Net.both_claimed():
		if opened and where == "lobby": # come along
			_challenges()
		elif shut and where == "challenges" and Net.eyes_of(Net.my_character()) == "":
			_lobby()
	if _refresh.is_valid():
		_refresh.call()


# --- Overlays -------------------------------------------------------------------------

## The second tap of a double tap must not hit what has just appeared.
func _settle() -> void:
	get_viewport().gui_disable_input = true
	get_tree().create_timer(0.35, true, false, true).timeout.connect(func(): get_viewport().gui_disable_input = false)


func _open_overlay() -> Control:
	_close_overlay()
	_settle()
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.09, 0.12, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	ui.add_child(overlay)
	Sfx.play("open")
	return overlay


func _close_overlay() -> void:
	_out = Callable()
	if _wait and _waited > 180.0:
		DisplayServer.screen_set_keep_on(true)
	_wait = null
	if overlay:
		overlay.hide() # at once, as in _swap
		overlay.queue_free()
		overlay = null
		Sfx.play("close")


## A window: one picture that says it, a short line, and buttons with pictures. With `close` it also has a cross.
## A button is [word, kind, what it does, picture].
func _notice(title: String, text: String, buttons: Array, close := Callable(), pic: Control = null, icon := "") -> VBoxContainer:
	var o := _open_overlay()
	_out = close
	var b := UI.board(title.to_upper(), 560, close, icon)
	var v: VBoxContainer = b[1]
	if pic:
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(pic)
	if text != "":
		var l := UI.label(text, 21)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(460, 34)
		v.add_child(l)
	for x: Array in buttons:
		var bt := UI.button(x[0], x[1], 25, Vector2(440, 74), x[3] if x.size() > 3 else "")
		bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bt.pressed.connect(x[2])
		v.add_child(bt)
	_place(b[0], Vector2(0.5, 0.5), Vector2.ZERO, o)
	UI.pop(b[0])
	return v


## A big picture with a small one at its corner: a tent with a cross.
func _badged(pic: String, badge: String, px := 130.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px * 1.25, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		Icons.draw(c, pic, Vector2(px * 0.62, px * 0.5), px)
		if badge != "" and pic != "warning":
			Icons.draw(c, badge, Vector2(px * 1.02, px * 0.76), px * 0.46))
	return c


## One more question before something is lost. The pictures say what happens. no: where it leads back to.
func _sure(title: String, pics: Control, yes: Callable, no_ := Callable()) -> void:
	var back := no_ if no_.is_valid() else _pause_window
	var o := _open_overlay()
	_out = back
	var b := UI.board(title.to_upper(), 560, Callable(), "question")
	var v: VBoxContainer = b[1]
	v.add_theme_constant_override("separation", 20)
	v.add_child(pics)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	var no := UI.tile("cross", "NO", "red", Vector2(180, 130), 22)
	no.pressed.connect(back)
	row.add_child(no)
	var ok := UI.tile("check", "YES", "green", Vector2(180, 130), 22)
	ok.pressed.connect(yes)
	row.add_child(ok)
	v.add_child(row)
	_place(b[0], Vector2(0.5, 0.5), Vector2.ZERO, o)
	UI.pop(b[0])


## back: where it leads to when it is closed, nothing for the picture behind it
func _settings(back := Callable()) -> void:
	var leave := back if back.is_valid() else _close_overlay
	var o := _open_overlay()
	_out = leave
	var b := UI.board("SETTINGS", 850, leave, "gear")
	var v: VBoxContainer = b[1]
	v.add_theme_constant_override("separation", 8)
	for item: Array in [["Music", "music", ["music_off", "music", "music"]], ["Sounds", "sfx", ["sound_off", "sound_low", "sound"]], ["Camera", "look", ["camera", "camera", "camera"]]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var seen := func(x: float) -> String: return item[2][0 if x < 0.06 else (1 if x < 0.55 else 2)]
		var p := Icons.rect(seen.call(Settings.get(item[1])), 60)
		row.add_child(p)
		var l := UI.label(item[0], 24, UI.INK, true)
		l.custom_minimum_size = Vector2(130, 60)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(l)
		var bar := KitBar.new(Settings.get(item[1]))
		bar.custom_minimum_size = Vector2(560, 56)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.changed.connect(func(x: float):
			Settings.set(item[1], x)
			Settings.save()
			p.texture = Icons.tex(seen.call(x))
			Sfx.play("click"))
		row.add_child(bar)
		v.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	for item: Array in SWITCHES:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", KitBox.make("card", Vector4(12, 8, 14, 10), 0.0))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var on: bool = Settings.get(item[1])
		var shows := MiniScreen.new(item[1], on)
		shows.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(shows)
		var l := UI.label(item[0], 19, UI.INK, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(130, 66)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(l)
		var t := UI.toggle(on, func(x: bool):
			Settings.set(item[1], x)
			Settings.save()
			shows.turn(x)
			if item[1] == "vibration":
				Settings.buzz(60))
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(t)
		for c: Control in [row, shows, l]: # the whole card is the switch
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and Rect2(Vector2.ZERO, card.size).has_point(e.position):
				t.button_pressed = not t.button_pressed)
		grid.add_child(card)
	v.add_child(grid)
	var d := UI.button("DONE", "teal", 28, Vector2(300, 78), "check")
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.pressed.connect(leave)
	if level is Tutorial or level and level.ai == "": # fills the free place. A friend would be thrown out of the game by the tutorial
		grid.add_child(d)
	else: # the tutorial once more; in a game it asks first
		var again := UI.button("TUTORIAL", "lila", 24, Vector2(300, 78), "learn")
		again.go = true
		again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		again.pressed.connect(_tutorial if level == null else func(): _sure("Leave the game?", UI.steps([_two_heads(), "learn"], 96), _tutorial))
		grid.add_child(again)
		v.add_child(d)
	_place(b[0], Vector2(0.5, 0.5), Vector2.ZERO, o)
	UI.pop(b[0])


# --- Playing ------------------------------------------------------------------------------

func _on_launch(world: String, seed_value: int) -> void:
	Net.be_patient(true) # both phones are silent now until their level stands
	_enter_level(world, seed_value, Net.character_of(Net.AI) if Net.has_ai() and not Net.four() else "")


## kept: how the level was when this phone wrote it down, to go on from there.
func _enter_level(world: String, seed_value: int, ai: String, kept := {}) -> void:
	print("LOADS ", world)
	_last_seed = seed_value
	Sfx.play("whoosh")
	_close_overlay()
	get_tree().paused = false
	_show_cover(world)
	_refresh = Callable() # it belongs to the screen that goes away here
	_walkie = null
	if screen:
		screen.queue_free()
		screen = null
	if camp:
		camp.queue_free()
		camp = null
	if level:
		remove_child(level)
		level.queue_free()
	if hud:
		hud.queue_free()
	where = "level"
	level = _make_level(world)
	_last_world = world
	level.world_seed = seed_value
	level.ai = ai
	level.offline = level is Tutorial
	level.process_mode = PROCESS_MODE_PAUSABLE
	add_child(level)
	if not kept.is_empty():
		level.restore(kept)
	level.finished.connect(_results)
	level.stage_changed.connect(func(_n: int): _keep_game.call_deferred())
	hud = Hud.new(level)
	ui.add_child(hud)
	ui.move_child(hud, 0)
	Icons.in_game = true
	hud.controls.pause_pressed.connect(_ask_pause)
	hud.controls.ask_pressed.connect(hud.toggle_ask)
	if hud.coach:
		hud.coach.leave.connect(_ask_skip)
	Sfx.place(world)
	var gone := _cover # the picture melts into the world
	_cover = null
	gone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var melt := gone.create_tween()
	melt.tween_interval(0.25)
	melt.tween_property(gone, "modulate:a", 0.0, 0.55)
	melt.tween_callback(gone.queue_free)
	if has_meta("returned"):
		remove_meta("returned")
		hud.say("Together again!")
	print("LAUNCH ", world, " seed ", seed_value, " as ", Cast.figure("orange"), " and ", Cast.figure("coral"))
	if has_meta("bot"):
		_seat_bot(str(get_meta("bot")))


func _make_level(world: String) -> Level:
	match world:
		"switchworks": return Switchworks.new()
		"lighthouse": return Lighthouse.new()
		"floodworks": return Floodworks.new()
		"skyrail": return Skyrail.new()
		"grove": return Grove.new()
		"mine": return Mine.new()
		"observatory": return Observatory.new()
		"cliff": return Cliff.new()
		"falls": return Falls.new()
		"clockwork": return Clockwork.new()
		"tree": return ElderTree.new()
		"giant": return Giant.new()
		"tutorial": return Tutorial.new()
		"ruins": return Ruins.new()
		"lagoon": return Lagoon.new()
		"meadow": return Meadow.new()
		"penguins": return PenguinPass.new()
		"seasons": return SeasonShore.new()
	return Creek.new()


func _close_level() -> void:
	get_tree().paused = false
	Icons.in_game = false
	if hud:
		hud.queue_free()
		hud = null
	if level:
		remove_child(level)
		level.queue_free()
		level = null


func _ask_pause() -> void:
	if level and not level.done and overlay == null:
		_set_pause.rpc(true)


@rpc("any_peer", "call_local", "reliable")
func _set_pause(on: bool) -> void:
	if level == null:
		return
	if on:
		hud.controls.release_all()
		_pause_window()
		get_tree().paused = true
	else:
		get_tree().paused = false
		_close_overlay()


func _pause_window() -> void:
	if level == null: # another finger has just left the game
		return
	var on := func(): _set_pause.rpc(false)
	var o := _open_overlay()
	_out = on
	var b := UI.board("PAUSED", 700, on, "pause")
	var v: VBoxContainer = b[1]
	v.add_theme_constant_override("separation", 16)
	var teaches := level is Tutorial
	var both := HBoxContainer.new() # it is the same pause for both of you
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.add_theme_constant_override("separation", 10)
	for who: String in level.crew():
		both.add_child(Icons.rect("ai_head" if who in level.robots() else who + "_head", 58))
	if level.robots() and Net.online and not teaches: # a friend can come in and take over
		both.add_child(Icons.rect("plus", 26))
		var c := UI.chip(Net.code, "gold", "radio", 20)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		both.add_child(c)
	v.add_child(both)
	var go := UI.button("GO ON", "teal", 32, Vector2(620, 92), "play")
	go.pressed.connect(on)
	v.add_child(go)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var tiles := []
	if level.has_method("bring_back"):
		tiles.append(["lifebuoy", "BRING ME BACK", "paper", func():
			_set_pause.rpc(false)
			level.call("bring_back")])
	if teaches:
		tiles.append_array([["gear", "SETTINGS", "paper", func(): _settings(_pause_window)], ["skip", "SKIP TUTORIAL", "paper", _ask_skip]])
	else:
		tiles.append_array([["replay", "RESTART STAGE", "gold", func(): _sure("Start again?", _stage_again(), func():
			_set_pause.rpc(false)
			level.restart_stage())], ["gear", "SETTINGS", "paper", func(): _settings(_pause_window)], ["camp", "TO CAMP", "paper", func(): _sure("Leave the game?", UI.steps([_two_heads(), "camp"], 96), func(): _to_camp.rpc())]])
	var w := (620.0 - 12.0 * (tiles.size() - 1)) / tiles.size()
	for t: Array in tiles:
		var tb := UI.tile(t[0], t[1], t[2], Vector2(w, 144), 17)
		tb.pressed.connect(t[3])
		row.add_child(tb)
	_place(b[0], Vector2(0.5, 0.5), Vector2.ZERO, o)
	UI.pop(b[0])


## This stage, from the beginning. In the middle of a boss only the fight begins again: then its head.
func _stage_again() -> Control:
	var k := level.pack()
	var boss: bool = k != null and (k.foes()[0] is Boss or k.foes()[0] is StormEagle)
	var p := WayStrip.boss(_last_world, 144.0) if boss else UI.photo(WayStrip.view(_last_world, clampi(level.stage, 0, 2)), Vector2(256, 144), 16.0)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var r := Icons.rect("replay", 72 if boss else 104)
	r.position = Vector2(98, 78) if boss else Vector2(76, 20) # beside its face
	r.pivot_offset = Vector2(36, 40) if boss else Vector2(52, 58)
	p.add_child(r)
	var t := r.create_tween().set_loops()
	t.tween_interval(0.7)
	t.tween_property(r, "rotation", -TAU, 0.7).from(0.0).set_trans(Tween.TRANS_CUBIC)
	return p


func _two_heads(px := 78.0) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	for who: String in level.crew() if level else ["orange", "coral"]:
		h.add_child(Icons.rect("ai_head" if level and who in level.robots() else who + "_head", px))
	return h


@rpc("any_peer", "call_local", "reliable")
func _to_camp() -> void:
	SavedGame.drop()
	_close_level()
	Net.end_game()
	_lobby()
	if Net.seeking:
		_wait_window()


func _results(seconds: float) -> void:
	hud.hide_all()
	if level is Tutorial:
		_learned_all()
		return
	Settings.finish(_last_world)
	SavedGame.drop()
	var b := UI.board("DONE!", 560, Callable(), "trophy")
	var v: VBoxContainer = b[1]
	v.add_theme_constant_override("separation", 12)
	v.add_child(UI.label(level.title(), 32, UI.INK, true))
	var way := WayStrip.new(_last_world, 84.0, 34.0)
	way.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(way)
	var ticks := HBoxContainer.new()
	ticks.alignment = BoxContainer.ALIGNMENT_CENTER
	ticks.add_theme_constant_override("separation", 64)
	for i in 4 if level.has_boss() else 3:
		var t := UI.check_tile(false, 54)
		ticks.add_child(t)
		var w := t.create_tween() # one after the other
		w.tween_interval(0.35 + i * 0.28)
		w.tween_callback(func():
			t.turn(true)
			Sfx.play("chime", 1.0 + i * 0.12, -6.0))
	v.add_child(ticks)
	var time := UI.chip("%02d:%02d" % [int(seconds) / 60, int(seconds) % 60], "navy", "clock", 28)
	time.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(time)
	var host := Net.both_claimed() and Net.is_host()
	if not Net.both_claimed():
		v.add_child(_picture_line("Your friend has left", ["friend", "wifi_off"], 44, 20, UI.INK))
	elif not host: # the phone with the room chooses what comes next
		v.add_child(_picture_line("Your friend picks the next one", [Net.character_of(1) + "_head", "map", "wait"], 48, 20, UI.INK))
	if host:
		var n := UI.button("NEXT CHALLENGE", "teal", 25, Vector2(470, 76), "map")
		n.go = true
		n.pressed.connect(func():
			_to_camp.rpc()
			_challenges())
		v.add_child(n)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	if host:
		var again := UI.button("AGAIN", "gold", 24, Vector2(228, 72), "replay")
		again.pressed.connect(func(): _replay.rpc(randi() % 100000))
		row.add_child(again)
	var c := UI.button("CAMP", "paper" if host else "teal", 24, Vector2(228 if host else 470, 72), "camp")
	c.pressed.connect(func(): _to_camp.rpc())
	row.add_child(c)
	_show_result(b[0])


## The board at the left, confetti behind it, and two who look over its edge and cheer.
func _show_result(board: Control) -> void:
	_close_overlay()
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(overlay)
	_place(board, Vector2(0, 0.5), Vector2(56 + UI.safe_margins(get_viewport()).x, 12), overlay)
	UI.pop(board)
	overlay.add_child(Confetti.new())
	overlay.move_child(overlay.get_child(-1), 0)
	for i in 2:
		var h := Icons.rect((["orange", "coral"] if not level is Team else [level.active, level.other(level.active)])[i] + "_head", 94)
		overlay.add_child(h)
		overlay.move_child(h, 0)
		h.size = Vector2(94, 94)
		h.pivot_offset = Vector2(47, 85)
		h.rotation = -0.14 if i == 0 else 0.14
		var at := Vector2(board.position.x + (6.0 if i == 0 else board.size.x - 100.0), board.position.y - 43.0)
		h.position = at + Vector2(0, 40)
		var t := h.create_tween().set_loops()
		t.tween_interval(0.22 * i + 0.05)
		t.tween_property(h, "position:y", at.y - 14.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(h, "position:y", at.y, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_interval(0.5 - 0.22 * i)


@rpc("authority", "call_local", "reliable")
func _replay(seed_value: int) -> void:
	Net.in_game = true
	Net._launch_data = {"world": _last_world, "seed": seed_value} # a friend who drops out now has to come back to this one
	_on_launch(_last_world, seed_value)


# --- The tutorial ------------------------------------------------------------------------------

## The first start: nobody knows yet how this works. It can be skipped at once.
func _welcome() -> void:
	var o := _open_overlay()
	_out = _skip_tutorial
	var b := UI.board("WELCOME!", 640, Callable(), "learn")
	var v: VBoxContainer = b[1]
	v.add_theme_constant_override("separation", 16)
	var pic := UI.photo(WayStrip.view(TUTORIAL.id, 0), Vector2(448, 252), 18.0)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	v.add_child(UI.label("Learn to play in three minutes", 24, UI.INK, true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var no := UI.button("SKIP", "paper", 24, Vector2(170, 84), "skip")
	no.pressed.connect(_skip_tutorial)
	row.add_child(no)
	var go := UI.button("START", "teal", 32, Vector2(370, 84), "play")
	go.go = true
	go.pressed.connect(_tutorial)
	row.add_child(go)
	UI.wink(go)
	_place(b[0], Vector2(0.5, 0.5), Vector2.ZERO, o)
	UI.pop(b[0])


## Begins the tutorial, from wherever one is: nobody else can be in it, so a room is left.
func _tutorial() -> void:
	if _cover: # it is coming already
		return
	get_tree().paused = false
	Net.leave()
	_show_cover(TUTORIAL.id)
	for i in 2:
		await get_tree().process_frame
	_enter_level(TUTORIAL.id, randi() % 100000, "coral")


## SKIP in the tutorial, asked once more so that nobody loses it by a wrong tap.
func _ask_skip() -> void:
	if level == null or level.done:
		return
	var on := func(): _set_pause(false)
	if not get_tree().paused:
		hud.controls.release_all()
		get_tree().paused = true
	var o := _open_overlay()
	_out = on
	var b := UI.board("SKIP THE TUTORIAL?", 640, Callable(), "question")
	var v: VBoxContainer = b[1]
	v.add_theme_constant_override("separation", 16)
	v.add_child(UI.steps(["gear", "learn"], 96))
	v.add_child(UI.label("You can find it again in the settings", 22))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	v.add_child(row)
	for q: Array in [["play", "GO ON", "teal", on], ["skip", "SKIP", "paper", _skip_tutorial]]:
		var t := UI.tile(q[0], q[1], q[2], Vector2(210, 140), 23)
		t.pressed.connect(q[3])
		row.add_child(t)
	_place(b[0], Vector2(0.5, 0.5), Vector2.ZERO, o)
	UI.pop(b[0])


func _skip_tutorial() -> void:
	Settings.taught(false)
	if level:
		_leave_room()
	else:
		_settle() # the second tap of a double tap must not hit the boards behind it
		_close_overlay()
	_where_it_is()


## A small sign at the gear: here you find the tutorial again.
func _where_it_is() -> void:
	var m := UI.safe_margins(get_viewport())
	var tip := UI.plate("navy", Vector4(16, 8, 22, 16), false)
	tip.add_child(_picture_line("Tutorial", ["up", "learn"], 46, 22, UI.CREAM))
	_place(tip, Vector2(1, 0), Vector2(-30 - m.z, 122))
	_enter(tip, Vector2(0, -60))
	var t := tip.create_tween()
	t.tween_interval(6.0)
	t.tween_property(tip, "modulate:a", 0.0, 0.5)
	t.tween_callback(tip.queue_free)


## All ten lessons are done: what you can do now, and on into the game.
func _learned_all() -> void:
	Settings.taught(true)
	var b := UI.board("WELL DONE!", 600, Callable(), "trophy")
	var v: VBoxContainer = b[1]
	v.add_theme_constant_override("separation", 14)
	v.add_child(UI.label("Now you know how to play", 25, UI.INK, true))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	for i in Tutorial.LESSONS.size():
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", KitBox.make("card", Vector4(9, 7, 9, 9), 0.0))
		card.add_child(PicRow.new([Tutorial.LESSONS[i][2]], 80.0))
		grid.add_child(card)
		var t := UI.check_tile(false, 34)
		t.visible = false
		card.add_child(t)
		t.size_flags_horizontal = Control.SIZE_SHRINK_END
		t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var w := t.create_tween() # one after the other
		w.tween_interval(0.4 + i * 0.13)
		w.tween_callback(func():
			t.visible = true
			t.turn(true)
			Sfx.play("chime", 1.0 + i * 0.05, -8.0))
	v.add_child(_picture_line("Now with a friend, or with the AI", ["phones", "ai_head"], 54, 21, UI.INK))
	var go := UI.button("LET'S PLAY", "teal", 30, Vector2(500, 88), "play")
	go.go = true
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func():
		_leave_room()
		_where_it_is())
	v.add_child(go)
	UI.wink(go)
	_show_result(b[0])


# --- Friend comes and goes -----------------------------------------------------------------

func _on_friend(who := "") -> void:
	Sfx.play("join")
	if level is Team and Net.in_game: # the others play on
		level.set_ai("")
		if get_tree().paused:
			_set_pause.rpc(false)
		if level.done:
			_results(level.clock)
		else:
			level.event.rpc("say", "", "A friend plays %s now" % who.capitalize())
	elif level and Net.in_game:
		if level.taken_over():
			level.set_ai("")
			hud.say("Your friend takes over from the AI")
			if has_meta("bot"): # one that plays with the AI can't play with a friend
				level.find_children("*", "Autoplay", false, false).map(func(b): b.free())
				_seat_bot.call_deferred(str(get_meta("bot")))
		level.started = false # clock and fight wait until the friend's phone has built the level, see Level._begin
		if _wait and not level.done: # everything stands still until then, see _process
			_wait_window(true)
			return
		get_tree().paused = false
		if level.done:
			_results(level.clock) # with the buttons for a new game
		else:
			_close_overlay()
	elif level and level.done and overlay: # they are back after the end: on to the next one together
		_results(level.clock)


## A friend's phone has gone. For two this game waits for as long as it takes. For four nobody waits: an AI steps in, and the
## friend can come back any time.
func _on_friend_lost(who := "") -> void:
	if Net.four():
		if level and level.done:
			if overlay:
				_results(level.clock)
		elif level:
			level.set_ai(who)
			level.event.rpc("say", "", "The AI plays %s now" % who.capitalize())
	elif level and level.done: # all is won: the result stays, and nobody can come back into this game
		Net.end_game()
		if overlay:
			_results(level.clock)
	elif level:
		hud.controls.release_all() # fingers that are lifted during the pause would never be noticed
		level.friend_gone()
		get_tree().paused = true
		_keep_game(true)
		_wait_window()


## The phone with the room has gone. Net looks for it until it is there again.
func _on_line_lost() -> void:
	if level and level.done:
		if overlay:
			_results(level.clock)
		return
	if level:
		hud.controls.release_all()
		get_tree().paused = true
	_wait_window()


## Two phones and the line between them. Nobody has to press anything: as soon as the other phone is there, it goes on.
func _wait_window(found := false) -> void:
	var o := _open_overlay()
	var host := Net.is_host()
	var b := UI.board("YOUR FRIEND IS BACK!" if found else "WAITING FOR YOUR FRIEND", 620, Callable(), "together" if found else "wait")
	var v: VBoxContainer = b[1]
	v.add_theme_constant_override("separation", 12)
	var me := level.active if level else Net.my_character()
	if me == "":
		me = SavedGame.waiting().get("who", "orange")
	_waited = 0.0
	_wait = WaitCard.new(me, Net.character_of(1) if Net.four() else Cast.other(me))
	v.add_child(_wait)
	_wait_words = UI.label("", 22, UI.INK, true)
	_wait_words.custom_minimum_size = Vector2(540, 34)
	v.add_child(_wait_words)
	_wait_say()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	if found:
		_wait.found()
		_wait.set_meta("found", true)
		row.custom_minimum_size = Vector2(0, 20)
	elif host:
		var ai := UI.tile("ai_head", "GO ON WITH AI", "teal", Vector2(196, 126), 19)
		ai.pressed.connect(_ai_steps_in)
		row.add_child(ai)
		var code := VBoxContainer.new() # only for a friend who has to type it again
		code.alignment = BoxContainer.ALIGNMENT_CENTER
		code.add_child(UI.label("ROOM CODE", 15, UI.INK, true))
		code.add_child(UI.chip(Net.code, "gold", "radio", 22))
		row.add_child(code)
		var camp_ := UI.tile("camp", "TO CAMP", "paper", Vector2(196, 126), 19)
		camp_.pressed.connect(func(): _sure("Stop this game?", UI.steps([_two_heads(), "camp"], 96), func(): _to_camp(), _wait_window))
		row.add_child(camp_)
	else:
		if not _my_copy().is_empty():
			var ai := UI.tile("ai_head", "GO ON WITH AI", "teal", Vector2(196, 126), 19)
			ai.pressed.connect(_carry_on)
			row.add_child(ai)
		var out := UI.tile("home", "LEAVE", "paper", Vector2(196, 126), 19)
		out.pressed.connect(_leave_room)
		row.add_child(out)
	_place(b[0], Vector2(0.5, 0.5), Vector2.ZERO, o)
	UI.pop(b[0])


## What this phone knows about it.
func _wait_say() -> void:
	if _wait == null or not is_instance_valid(_wait_words):
		return
	var t := "Your game waits here" if Net.is_host() else "Looking for the other phone..."
	if _wait.back or _wait.has_meta("found"):
		t = "Here we go again!"
	elif RoomCode.local_addresses().is_empty():
		t = "This phone has no Wi-Fi"
	elif not Net.is_host() and Net._sought > 15.0:
		t = "Is the game open on the other phone?"
	if _wait_words.text != t:
		_wait_words.text = t


func _together_again() -> void:
	get_tree().paused = false
	_close_overlay()
	Sfx.play("chime")
	hud.say("Together again!")


## Guest: everything that is needed to go on with this game without the host, {} if this phone doesn't know enough.
func _my_copy() -> Dictionary:
	if level and level.started:
		return {} if level.done else {"who": level.active, "world": _last_world, "seed": _last_seed, "level": level.snapshot(), "looks": Net.lobby.get("looks", {}).duplicate(), "size": Net.size()}
	if level == null and where != "home":
		return {}
	var g := SavedGame.waiting()
	return g if g.has("level") and (level == null or g.world == _last_world and g.seed == _last_seed) else {}


## The friend's phone goes on without the one that had the room: it takes the game over, and the AI plays the other
## explorer. For four an AI plays all the others, until they find this room as they look for the old one. If the owner comes back, their phone finds this one (Net.scout), and they take over from the AI.
func _carry_on() -> void:
	var g := _my_copy()
	var room := Net.code
	Net.leave()
	_close_overlay()
	_show_cover(g.world)
	for i in 2:
		await get_tree().process_frame
	if not Net.reopen(room, g.who, g.world, g.seed, g.get("looks", {}), g.get("size", 2)):
		_cover.queue_free()
		_cover = null
		return
	Net.heir = true
	_enter_level(g.world, g.seed, "", g.level)
	if not Net.four(): # there the AIs are in already
		_ai_steps_in()


func _ai_steps_in() -> void:
	SavedGame.drop()
	var who := level.other(level.active)
	Net.lobby.claims[Cast.other(Net.my_character())] = Net.AI
	Net.lobby.ai = true
	Net.lobby.peers = 2
	level.set_ai(who)
	get_tree().paused = false
	_close_overlay()


## The friend has closed the room on purpose.
func _on_room_closed(reason: String) -> void:
	SavedGame.drop()
	_close_level()
	_open_camp()
	_home()
	_notice("Room closed", _why(reason)[1], [["OK", "teal", _close_overlay, "check"]], _close_overlay, _badged("camp", "no"))


# --- Going on after the app was closed -----------------------------------------------------------

## Writes the game down when something in it has changed, see SavedGame. The game with the AI is not kept.
func _keep_game(at_once := false) -> void:
	if not SavedGame.on() or level == null or level.done or level.offline or level is Team or level.ai != "" or Net.mode == Net.Mode.NONE:
		return
	if not level.started and not Net.is_host(): # it doesn't know yet how things are
		return
	var g := {"role": "host" if Net.is_host() else "guest", "code": Net.code, "who": level.active, "world": _last_world, "seed": _last_seed, "ip": Net._friend_ip, "level": level.snapshot(), "looks": Net.lobby.get("looks", {}).duplicate()}
	var h := hash([g.role, g.code, g.world, g.seed, g.level.states, level.stage])
	if h != _kept or at_once or absf(level.clock - _kept_clock) > 10.0: # the time and the places count too, but not so much
		_kept = h
		_kept_clock = level.clock
		SavedGame.keep(g, at_once)


## The phone has closed the game in the middle of a challenge with a friend.
func _offer_to_go_on() -> void:
	var g := SavedGame.waiting()
	if g.is_empty() or _world(g.world).id != g.world:
		return
	if g.role == "host": # perhaps the friend has gone on in the meantime
		Net._friend_ip = g.get("ip", "")
		Net.scout(g.code)
	var o := _open_overlay()
	_out = _forget_game
	var b := UI.board("GO ON PLAYING?", 640, Callable(), "together")
	var v: VBoxContainer = b[1]
	v.add_theme_constant_override("separation", 14)
	var pic := UI.photo(WayStrip.view(g.world, clampi(g.level.stage, 0, 2) if g.has("level") else 0), Vector2(400, 225), 18.0)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	v.add_child(_picture_line(_world(g.world).name, ["orange_head", "coral_head"], 50, 25, UI.INK))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var no := UI.button("NO", "paper", 24, Vector2(170, 84), "cross")
	no.pressed.connect(_forget_game)
	row.add_child(no)
	var go := UI.button("COME BACK", "teal", 30, Vector2(370, 84), "play")
	go.go = true
	go.pressed.connect(_go_on.bind(g))
	row.add_child(go)
	UI.wink(go)
	_place(b[0], Vector2(0.5, 0.5), Vector2.ZERO, o)
	UI.pop(b[0])


func _forget_game() -> void:
	SavedGame.drop()
	Net.stop_scout()
	_settle()
	_close_overlay()


func _go_on(g: Dictionary) -> void:
	if g.role == "guest":
		Net.come_back(g.code)
		_wait_window()
		return
	if Net.heir_ready():
		Net.join_heir()
		_wait_window()
		return
	Net._friend_ip = g.get("ip", "")
	_close_overlay()
	_show_cover(g.world)
	for i in 2:
		await get_tree().process_frame
	if not Net.reopen(g.code, g.who, g.world, g.seed, g.get("looks", {})):
		_cover.queue_free()
		_cover = null
		return
	_enter_level(g.world, g.seed, "", g.level)
	_on_friend_lost()


# --- Dev and automated checks ------------------------------------------------------------------

func _dev_flags() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		return
	var shots := a[a.find("--shots") + 1] if a.has("--shots") else ""
	for f: String in ["--auto-host", "--auto-guest", "--ai-test", "--ai-end", "--rejoin", "--screens-shot", "--menu-shot", "--lobby-shot", "--book-shot"]:
		if a.has(f): # nobody plays here: the player's settings and finished challenges stay as they are
			Settings.keep = false
	if not Settings.keep:
		Settings.figure = ""
	if a.has("--figures"): # who the host and the friend play as: --figures cobalt,violet
		Settings.figure = a[a.find("--figures") + 1].get_slice(",", 1 if a.has("--auto-guest") else 0)
	if a.has("--save"): # tests keep their game in a file of their own
		SavedGame.path = a[a.find("--save") + 1]
	if a.has("--seed"):
		set_meta("seed", int(a[a.find("--seed") + 1]))
	if a.has("--world"):
		set_meta("world", a[a.find("--world") + 1])
	if a.has("--port"):
		Net.game_port = int(a[a.find("--port") + 1])
		Net.probe_port = Net.game_port + 1
	if a.has("--host-ip"): # a virtual phone on this PC, which the search for a room can't see
		Net._host_ip = a[a.find("--host-ip") + 1]
		Net._friend_ip = Net._host_ip
	if a.has("--fast"):
		Engine.time_scale = 5.0
		Engine.max_physics_steps_per_frame = 32
	if a.has("--watch"): # prints what this phone sees, for the rejoin checks
		var tag := a[a.find("--watch") + 1]
		var tm := Timer.new()
		tm.process_mode = PROCESS_MODE_ALWAYS
		tm.wait_time = 0.5
		tm.ignore_time_scale = true
		tm.autostart = true
		add_child(tm)
		tm.timeout.connect(func():
			if a.has("--stall") and level and level.clock > 4.0 and not has_meta("stalled"): # as if the phone was put away for a moment
				set_meta("stalled", true)
				OS.delay_msec(int(a[a.find("--stall") + 1]))
			var st := "no level"
			if level:
				st = "at=%.2f " % Time.get_unix_time_from_system() + "stage=%d clock=%.2f paused=%s orange=%s coral=%s ai=%s bridge=%s" % [level.stage, level.clock, get_tree().paused, level.players.orange.global_position.snappedf(0.1), level.players.coral.global_position.snappedf(0.1), level.ai, level.parts.bridge.state if level is Creek else {}]
				if level.parts.has("boss") and level.parts.boss is Boss: # the same boss at the same place on both phones
					var b: Boss = level.parts.boss
					st += " boss=%s hp=%d fails=%d x=%.1f z=%.1f pose=%s door=%s rail=%s hearts=%s" % [b.state.mode, b.state.hp, b.state.fails, b.spot.x, b.spot.z, b.pose(), level.parts.gate_boss.state.open if level.parts.has("gate_boss") else "-", level.parts.boss_fence.state.up if level.parts.has("boss_fence") else "-", level.hearts]
				if level is Team:
					st += " me=%s robots=%s bots=%s mine=%s" % [level.active, level.robots(), level.bots, level.crew().filter(func(w): return level.players[w].local)]
				if level is Cliff:
					var st_: Array = level.cliffs.map(func(w): return [w.state.round, w.state.s])
					st += " tools=%s,%s walls=%s hearts=%s hanging=%s" % [level.players.orange.gear, level.players.coral.gear, st_, level.hearts, level.players.values().any(func(p): return p.cling != null)]
				if Level.RIDES.any(level.rides_out):
					st += " ride=out"
				if level is Ascent and not level.free_aim(): # the same on both phones, whoever comes and goes
					var w: Crag = level.parts["wall_a" if level.stage == 0 else "wall_b"]
					st += " tools=%s,%s wall=%d:%s on=%s hanging=%s" % [level.players.orange.gear, level.players.coral.gear, w.state.round, w.state.s, w.state.on, level.players.orange.mount == w and level.players.coral.mount == w]
			print("WATCH ", tag, " peers=", Net.lobby.peers, " me=", Net.my_character(), " ", st))
	if a.has("--buttons"): # prints every second which buttons this phone shows in a window
		var tag := a[a.find("--buttons") + 1]
		var t := Timer.new()
		t.wait_time = 1.0
		t.autostart = true
		t.process_mode = Node.PROCESS_MODE_ALWAYS
		t.timeout.connect(func():
			print("BUTTONS %s peers=%d %s" % [tag, Net.lobby.peers, overlay.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion()).map(func(b): return b.text) if overlay else []]))
		add_child(t)
	if a.has("--ai-game"): # --ai-game orange|coral [--ai-test]: a game with the companion
		await get_tree().create_timer(0.3).timeout
		_create_room()
		_robots()
		var two := a[a.find("--figures") + 1].split(",") if a.has("--figures") else PackedStringArray(["", ""]) # me, and the AI
		if Net.four():
			Net.pick(two[0] if two[0] != "" else a[a.find("--ai-game") + 1])
		else:
			Net.force_part(a[a.find("--ai-game") + 1], two[0], two[1] if two.size() > 1 else "")
		Net.choose_world(str(get_meta("world", "creek")))
		Net.set_ready(true)
		Net.start_game(int(get_meta("seed", 7)))
		print("ROOM ", Net.code)
		if a.has("--at-boss"): # straight to the summit of Eagle Cliff, for videos of the last fight
			await get_tree().process_frame
			level.skip_to_boss()
		if a.has("--ai-back"): # the AI steps in as soon as the friend is gone
			Net.friend_lost.connect(func(_who): _ai_steps_in.call_deferred())
		if a.has("--ai-end"): # all is won at once, the result is shown
			await get_tree().create_timer(2.0).timeout
			level._finish.rpc(level.clock)
		if a.has("--ai-camp"): # back to camp and into a second game
			await get_tree().create_timer(4.0).timeout
			_to_camp.rpc()
			await get_tree().create_timer(1.0).timeout
			print("AI-CAMP lobby=", where, " ai=", Net.has_ai(), " claims=", Net.lobby.claims)
			Net.choose_world("skyrail")
			Net.set_ready(true)
			Net.start_game(3)
			await get_tree().create_timer(4.0).timeout
			print("AI-CAMP second level ", level.title(), " companion=", level.companion != null, " ready=", level.companion._ready_to_walk)
			get_tree().quit()
		if a.has("--ai-test"): # the test bot plays the person and gives the orders
			level.set_meta("bot", true)
			level.finished.connect(func(_s: float):
				print("AI-GAME %s me=%s ok clock=%.1f" % [level.title(), level.active, level.clock])
				if a.has("--at-boss"): # the video still shows the result
					await get_tree().create_timer(3.0).timeout
				get_tree().quit())
			var bot := Autoplay.new()
			bot.level = level
			bot.who = level.active
			if shots != "":
				bot.shot.connect(func(n: String): get_viewport().get_texture().get_image().save_png("%s/%s_%s_%s.png" % [shots, get_meta("world", "creek"), level.active, n]))
			level.add_child(bot)
	if a.has("--peek"): # --ai-game who --peek x z file [book|ask]
		var i := a.find("--peek")
		await get_tree().create_timer(0.8).timeout
		level.me().teleport(Vector3(float(a[i + 1]), 1.05, float(a[i + 2])))
		await get_tree().create_timer(1.6).timeout
		if a.has("--book"):
			hud._book_open = true
			await get_tree().create_timer(0.5).timeout
		if a.has("--clean"): # picture for the challenge book
			hud.visible = false
			await get_tree().create_timer(1.4).timeout
		if a.has("--ask"):
			hud.toggle_ask()
			await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png(a[i + 3])
		get_tree().quit()
	if a.has("--lobby-shot"):
		_create_room()
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png(shots + "/lobby_alone.png")
		Net.pick("coral")
		Net.set_ai(true)
		await get_tree().create_timer(1.6).timeout
		get_viewport().get_texture().get_image().save_png(shots + "/lobby_ai.png")
		get_tree().quit()
	if a.has("--book-shot"): # the challenge menu: first look, growing, chosen, next view, and the picture of a boss
		_create_room()
		await get_tree().create_timer(0.8).timeout
		_challenges()
		var book: ChallengeBook = screen.find_children("*", "ChallengeBook", true, false)[0]
		for step: Array in [["1", 1.2, func(): book.choose(4)], ["2", 0.12, Callable()], ["3", 0.9, func(): book.look(1)], ["4", 0.9, func(): book.choose(11)], ["5", 1.0, func(): book.choose(12)], ["6", 0.9, func(): book.look(-1)], ["7", 1.0, Callable()]]:
			await get_tree().create_timer(step[1]).timeout
			get_viewport().get_texture().get_image().save_png("%s/book_%s.png" % [shots, step[0]])
			if (step[2] as Callable).is_valid():
				step[2].call()
		get_tree().quit()
	if a.has("--screens-shot"):
		await _screens(shots, a)
		get_tree().quit()
		return
	if a.has("--menu-shot"):
		for n: String in ["home", "join"]:
			if n == "join":
				_join()
			await get_tree().create_timer(1.6).timeout
			get_viewport().get_texture().get_image().save_png("%s/menu_%s.png" % [shots, n])
		get_tree().quit()
	if a.has("--carry-on"): # so many seconds after the host was lost, the friend goes on with the AI
		Net.line_lost.connect(func():
			await get_tree().create_timer(float(a[a.find("--carry-on") + 1]), true, false, true).timeout
			if Net.seeking:
				_carry_on())
	if a.has("--rejoin") or a.has("--go-on"): # with the code, or with the game that this phone has kept
		if a.has("--bot"): # and plays on
			set_meta("bot", "rejoined")
		if a.has("--rejoin"):
			Net.join_room(a[a.find("--rejoin") + 1])
		else:
			var g := SavedGame.waiting()
			print("GO-ON ", g.get("role", "nothing kept"), " ", g.get("world", ""), " stage=", g.level.stage if g.has("level") else -1)
			if g.is_empty():
				get_tree().quit(5)
				return
			if a.has("--host-ip"):
				g.ip = Net._friend_ip
			_go_on(g)
	for role: String in ["--auto-host", "--auto-guest"]:
		if a.has(role):
			_autotest(role == "--auto-host", a[a.find(role) + 1], shots)


## Every screen and every window once, for looking at them: --screens-shot --shots <folder> [--size 2340x1080]
func _screens(shots: String, a: PackedStringArray) -> void:
	if a.has("--size"): # bigger than the PC's screen is only possible without a border
		var s := a[a.find("--size") + 1].split("x")
		get_window().borderless = true
		get_window().size = Vector2i(int(s[0]), int(s[1]))
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray()
	var n := [0]
	var snap := func(name_: String, wait: float):
		n[0] += 1
		if not only.is_empty() and not name_ in only:
			return
		await get_tree().create_timer(wait).timeout
		get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [shots, n[0], name_])
	var friend := func(claims: Dictionary, ready_: Dictionary, world := ""):
		Net.lobby = {"claims": claims, "ready": ready_, "world": world, "peers": 2, "ai": false, "done": {1: ["creek", "grove"], 99: ["creek", "switchworks", "mine"]}, "wishes": {}, "eyes": {}}
		Net.lobby_changed.emit()
	Settings.finished = ["creek", "grove"]
	if _world(str(get_meta("world", "creek"))).get("four", false): # --world ruins: only what is different for four
		await _screens_for_four(snap)
		return
	await snap.call("home", 1.4)
	_settings()
	await snap.call("settings", 0.6)
	_join()
	for d in "4827":
		_walkie.type(d)
	await snap.call("join", 0.9)
	_walkie.type("1")
	_walkie.type("9")
	_walkie.show_state("search", "Looking for your friend…", "look")
	await snap.call("join_search", 0.7)
	_on_join_failed("No room with that code here. Use the same Wi-Fi as your friend.")
	await snap.call("join_wrong", 0.7)
	_create_room()
	await snap.call("lobby_alone", 1.9)
	friend.call({}, {})
	await snap.call("lobby_choose", 0.7)
	friend.call({"orange": 1, "coral": 99}, {})
	await snap.call("lobby_friend", 1.4)
	_challenges()
	await snap.call("book", 0.8)
	var book: ChallengeBook = screen.find_children("*", "ChallengeBook", true, false)[0]
	book.choose(8)
	await snap.call("book_cliff", 0.8)
	book.look(3)
	await snap.call("book_boss", 0.6)
	Net.lobby.wishes = {99: "grove"}
	Net.lobby.eyes = {99: "skyrail"}
	book.choose(2)
	book.sync()
	await snap.call("book_wish", 0.9)
	_lobby()
	Net.lobby.wishes = {99: "grove"}
	Net.lobby_changed.emit()
	await snap.call("lobby_wish", 1.2)
	friend.call({"orange": 1, "coral": 99}, {}, str(get_meta("world", "creek")))
	await snap.call("ready", 0.7)
	friend.call({"orange": 1, "coral": 99}, {1: true}, str(get_meta("world", "creek")))
	await snap.call("ready_waiting", 0.7)
	friend.call({"orange": 1, "coral": 99}, {1: true, 99: true}, str(get_meta("world", "creek")))
	await snap.call("ready_start", 0.9)
	Net._connecting = true
	Net.mode = Net.Mode.GUEST # the other phone
	friend.call({"orange": 99, "coral": 1}, {})
	await snap.call("lobby_guest", 1.4)
	Net.lobby.wishes = {}
	Net.lobby.book = true
	Net.lobby.page = ["switchworks", 1]
	Net.lobby_changed.emit()
	await get_tree().create_timer(0.6).timeout
	book = screen.find_children("*", "ChallengeBook", true, false)[0]
	Net.finger.emit("row", Vector2(270, 60), true)
	await snap.call("book_friend", 0.8)
	book._cards[5].pressed.emit()
	Net.lobby.wishes = {1: "grove"}
	book.sync()
	await snap.call("book_friend_wish", 1.0)
	Net.lobby.wishes = {}
	Net.lobby.book = false
	Net.mode = Net.Mode.HOST
	Net.leave()
	_play_ai()
	await snap.call("lobby_ai", 1.0)
	Net.pick("cobalt")
	await snap.call("lobby_ai_chosen", 1.4)
	_direct = true
	Net.choose_world(str(get_meta("world", "creek")))
	Net.set_ready(true)
	Net.start_game(7)
	_direct = false
	await get_tree().create_timer(1.2).timeout
	_ask_pause()
	await snap.call("pause", 0.6)
	_sure("Start again?", _stage_again(), func(): pass)
	await snap.call("sure_restart", 0.6)
	_sure("Leave the game?", UI.steps([_two_heads(), "camp"], 96), func(): pass)
	await snap.call("sure_camp", 0.6)
	_settings(_pause_window)
	await snap.call("settings_in_game", 0.6)
	_set_pause(false)
	Net.lobby.claims.coral = Net.AWAY
	level.set_ai("")
	_on_friend_lost()
	await snap.call("friend_lost", 0.6)
	_wait_window(true)
	_wait.remove_meta("found")
	await snap.call("friend_back", 0.8)
	Net.mode = Net.Mode.GUEST # the other phone, when the one with the room is gone
	Net._connecting = true
	level.started = true
	_wait_window()
	await snap.call("line_lost", 0.8)
	Net.mode = Net.Mode.HOST
	_ai_steps_in()
	level.done = true
	_results(462.0)
	await snap.call("results", 2.2)
	Net._connecting = true
	Net.mode = Net.Mode.GUEST
	Net.lobby = {"claims": {"orange": 1, "coral": 99}, "ready": {}, "world": "creek", "peers": 2, "ai": false}
	_results(462.0)
	await snap.call("results_guest", 2.2)
	Net.mode = Net.Mode.HOST
	_on_room_closed("Your friend closed the room.")
	await snap.call("room_closed", 0.8)
	Net.code = "482719"
	Net.mode = Net.Mode.GUEST
	Net._sought = 20.0
	_wait_window()
	await snap.call("line_lost_home", 0.8)
	Net.mode = Net.Mode.NONE
	SavedGame.path = "user://screens.dat"
	SavedGame.keep({"role": "guest", "code": "482719", "who": "orange", "world": "mine", "seed": 1})
	_offer_to_go_on()
	await snap.call("go_on", 0.8)
	SavedGame.drop()
	SavedGame.path = SavedGame.HOME
	_on_join_failed("Could not open a room. Close other copies of the game and try again.")
	await snap.call("no_room", 0.6)


## Tests: an AI for everybody who is missing, for four in a challenge for four.
func _robots() -> void:
	var many := 4 if _world(str(get_meta("world", "creek"))).get("four", false) else 2
	while Net.lobby.peers < many:
		Net.add_robot()


func _screens_for_four(snap: Callable) -> void:
	_create_room()
	await snap.call("four_alone", 2.4)
	Net._guests[98] = {"ip": "", "since": 0, "bye": false} # as if a friend had come in
	Net.lobby.done[98] = ["ruins"]
	Net._seat("orange", 98, "violet")
	Net.lobby.peers = 2
	Net._push_lobby()
	await snap.call("four_two", 1.6)
	Net._guests[99] = {"ip": "", "since": 0, "bye": false} # and the third one
	Net.lobby.done[99] = []
	Net._resize(4)
	Net._sit(2, 99, "coral")
	Net._count()
	Net._push_lobby()
	for k in 5:
		await snap.call("four_grows_%d" % k, 0.3)
	await snap.call("four_three", 1.6)
	Net.add_robot()
	await snap.call("four_full", 1.6)
	Net.lobby.wishes = {99: "ruins"}
	_challenges()
	await snap.call("four_book", 1.0)
	Net.mode = Net.Mode.GUEST # the phone of a friend. This one is still number 1, so 1 and 98 change places
	Net._inside = true
	Net._connecting = true
	Net.lobby.places = [98, 1, 99, Net.AI - 2]
	Net.lobby.claims = {"orange": 98, "violet": 1, "coral": 99, "cobalt": Net.AI - 2}
	Net.lobby.book = false
	Net.lobby.wishes = {}
	_lobby()
	await snap.call("four_guest", 1.6)
	Net.lobby.book = true
	Net.lobby.page = ["ruins", 1]
	_challenges()
	await snap.call("four_book_guest", 1.0)
	Net._inside = false
	Net.mode = Net.Mode.HOST
	Net.lobby.places = [1, 98, 99, Net.AI - 2]
	Net.lobby.claims = {"orange": 1, "violet": 98, "coral": 99, "cobalt": Net.AI - 2}
	Net.lobby.world = "ruins"
	_ready_screen()
	await snap.call("four_ready", 1.0)
	Net.lobby.ready = {1: true, 98: true, 99: true, Net.AI - 2: true}
	_refresh.call()
	await snap.call("four_start", 1.0)
	_show_cover("ruins")
	await snap.call("four_cover", 0.4)
	Net._guests = {} # alone with three AIs, so that nobody has to be waited for
	Net.lobby.places = [1, Net.AI, Net.AI - 1, Net.AI - 2]
	Net.lobby.claims = {"orange": 1, "violet": Net.AI, "coral": Net.AI - 1, "cobalt": Net.AI - 2}
	Net._count()
	Net.lobby.world = "ruins"
	Net.lobby.ready[1] = true
	Net.start_game(9)
	await get_tree().create_timer(1.6).timeout
	_ask_pause()
	await snap.call("four_pause", 0.6)
	_set_pause(false)
	level.done = true
	_results(462.0)
	await snap.call("four_results", 2.2)


## Drives the real screens and the level with a bot, over a real connection.
func _autotest(host: bool, path: String, shots: String) -> void:
	var tag := "host" if host else "guest"
	var snap := func(n: String):
		if shots != "":
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [shots, tag, n])
	var nap := func(s: float): await get_tree().create_timer(s, true, false, true).timeout
	var give_up := func(_x = null):
		if not (level and level.done): # in the lobby as well
			print("RESULT ", tag, " FAILED: the other side left")
			get_tree().quit(4)
	if not OS.get_cmdline_user_args().has("--stay"):
		Net.friend_lost.connect(give_up)
		Net.line_lost.connect(give_up)
	Net.room_closed.connect(give_up)
	await nap.call(0.6)
	if host:
		_create_room()
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(Net.code)
		f.close()
	else:
		_join()
		var digits := func() -> String: return path if path.length() == 6 and path.is_valid_int() else FileAccess.get_file_as_string(path) # it may not be written yet
		_code_text = digits.call()
		Net.join_failed.connect(func(why: String): # on a busy PC the other window may not be ready yet
			print("JOIN failed: ", why)
			await nap.call(1.5)
			Net.join_room(digits.call()))
		Net.join_room(_code_text)
	if _world(str(get_meta("world", "creek"))).get("four", false):
		if host: # --people 3: so many, and an AI for everybody else
			var people := int(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--people") + 1]) if OS.get_cmdline_user_args().has("--people") else 2
			while Net.guests().size() < people - 1:
				await nap.call(0.1)
			_robots()
		while not Net.four():
			await nap.call(0.1)
	while not Net.both_claimed(): # everybody stands there from the start
		await nap.call(0.1)
	await nap.call(0.9)
	snap.call("lobby")
	if host:
		_challenges()
		await nap.call(0.5)
		snap.call("challenges")
		Net.choose_world(str(get_meta("world", "creek")))
	while Net.lobby.world == "":
		await nap.call(0.1)
	Net.set_ready(true)
	await nap.call(0.5)
	snap.call("ready")
	if host:
		while not Net.can_start():
			await nap.call(0.1)
		Net.start_game(int(get_meta("seed", -1)))
	while level == null:
		await get_tree().process_frame
	if OS.get_cmdline_user_args().has("--camp-again"):
		await _camp_again(host, tag, nap)
		return
	if OS.get_cmdline_user_args().has("--replays"):
		await _replays(host, tag, nap)
		return
	set_meta("snap", snap)
	set_meta("bot", tag) # in every level that comes, also after the friend was lost and came back
	_seat_bot(tag)


## The test bot plays this phone's explorer from where it is, and says so when all is won.
func _seat_bot(tag: String) -> void:
	if Net.heir and not Net.friend_present() and OS.get_cmdline_user_args().has("--heir-waits"): # until the owner is back
		return
	level.set_meta("bot", true)
	var snap: Callable = get_meta("snap") if has_meta("snap") else func(_n: String): pass
	var bot := Autoplay.new()
	bot.level = level
	bot.who = level.active
	bot.shot.connect(func(n: String): snap.call(n))
	level.finished.connect(func(_s: float):
		await get_tree().create_timer(0.7, true, false, true).timeout
		snap.call("results")
		print("RESULT ", tag, " ok stage=", level.stage, " clock=", snappedf(level.clock, 0.1))
		await get_tree().create_timer(0.5, true, false, true).timeout
		get_tree().quit(0))
	level.add_child(bot)


## PLAY AGAIN many times while both stand in the last stage: does everybody start at the beginning?
func _replays(host: bool, tag: String, nap: Callable) -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[a.find("--replays") + 1])
	var wrong := 0
	for i in n + 1:
		while level == null or not level.started:
			await get_tree().process_frame
		await nap.call(0.15)
		for who: String in level.players:
			var at: Vector3 = level.players[who].global_position
			if at.distance_to(level.spawn(0, who)) > 4.0:
				wrong += 1
				print("REPLAY %s, start %d: %s stands at %s" % [tag, i, who, at.snappedf(0.1)])
		var now := level.get_instance_id()
		await nap.call(6.0 if a.has("--calm") else 0.5) # or long enough for the quick limit, see Net.be_patient
		level.me().teleport(level.spawn(2, level.active))
		level.me().move = Vector2(1, 0) if i % 2 else Vector2(-1, 0)
		await nap.call(0.5 + 0.013 * i)
		if host and i < n:
			_replay.rpc(100 + i)
		while i < n and (level == null or level.get_instance_id() == now):
			await get_tree().process_frame
	print("REPLAYS %s: %d of %d starts wrong" % [tag, wrong, n])
	await nap.call(0.8)
	get_tree().quit()


## Return to camp from a level, check the lobby still works, then start again.
func _camp_again(host: bool, tag: String, nap: Callable) -> void:
	while not level.started:
		await nap.call(0.1)
	await nap.call(0.6)
	if host:
		_to_camp.rpc()
	while level != null:
		await nap.call(0.05)
	await nap.call(0.8)
	var back := where == "lobby" and Net.both_claimed() and not Net.in_game
	if host:
		await nap.call(1.0) # let the guest look at its lobby before moving on
		Net.choose_world(str(get_meta("world", "creek")))
	while Net.lobby.world == "":
		await nap.call(0.1)
	Net.set_ready(true)
	if host:
		while not Net.can_start():
			await nap.call(0.1)
		Net.start_game()
	while level == null or not level.started:
		await nap.call(0.1)
	await nap.call(0.8)
	print("CAMP ", tag, " back_in_lobby=", back, " second_level_running=", level.started and level.clock > 0.0)
	level.done = true
	await nap.call(1.0) # so both sides print before either one leaves
	get_tree().quit()
