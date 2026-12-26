extends Node
## Everything written on the screen can be closed with a finger, stays closed, and can be
## brought back. A finger that closes something must not point, jump or walk; a drag that
## starts on a message still steers or looks around.
## godot --headless --path . res://tools/close_test.tscn

var level: Level
var hud: Hud
var pings := 0
var bad := 0


func _ready() -> void:
	Settings.keep = false # the player's own choices stay as they are
	get_window().size = Vector2i(1280, 720) # without a window it would be a square
	level = Creek.new()
	level.world_seed = 5
	level.offline = true
	level.ai = "coral"
	add_child(level)
	hud = Hud.new(level)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	level.pinged.connect(func(_w: String, _at: Vector3): pings += 1)
	hud.controls.ask_pressed.connect(hud.toggle_ask)
	await wait(1.0)
	await notch()
	for left_handed: bool in [false, true]:
		Settings.left_handed = left_handed
		print(" ", "left-handed" if left_handed else "right-handed")
		fresh()
		await wait(0.3)
		await task_and_notebook()
		await messages()
		await signs()
		await menu()
	fresh()
	await wait(0.3)
	await new_clue()
	await first_steps()
	fresh()
	await wait(0.3)
	await on_top_of_each_other()
	await lost_finger()
	await new_rule()
	await answers()
	fresh()
	await wait(0.3)
	await switched_off()
	await rejoined()
	await at_the_end()
	print("CLOSE-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func fresh() -> void:
	Settings.task_open = true
	Settings.tip_seen = true
	Settings.lessons = FirstSteps.LESSONS.map(func(l): return l[0])
	Settings.signs = true
	Settings.bubbles = true
	hud._shut.clear()
	hud._hushed.clear()
	hud._known.clear()
	hud._asked = -99.0
	hud._book_open = false
	hud._card.news = false
	hud.guide.stop()
	level.me().teleport(Vector3(5.0, level.terrain.height(5.0, 0.0) + 0.05, 0.0))


func task_and_notebook() -> void:
	var card := hud._card.position
	var compass := card + TaskCard.COMPASS
	await tap(compass)
	check("a tap on the compass opens the help card", hud._book_open and hud._note.shown())
	check("the first time it explains how the stage works", hud._note.tab == "info" or not "info" in hud._note.pages(), hud._note.tab)
	await tap(hud._note.cross)
	check("its cross closes it", not hud._book_open and pings == 0)
	await tap(compass)
	check("the next time it opens with the hint", hud._note.tab == "bulb" and hud._note.eye.size.x > 0.0, hud._note.tab)
	for n: String in hud._note.tabs.keys():
		await tap((hud._note.tabs[n] as Rect2).get_center())
		check("a tap on the picture of a tab turns to it: " + n, hud._book_open and hud._note.tab == n and hud._note.shown())
	await tap(hud._note.place.position + hud._note.place.size * Vector2(0.5, 0.6))
	check("a tap on the card closes it too", not hud._book_open and pings == 0)
	await tap(compass)
	await tap(hud._note.eye.get_center())
	check("SHOW ME closes the card and something lights up", not hud._book_open and hud.guide.left > 0.0 and pings == 0)
	hud.guide.stop()
	await wait(0.4)
	check("after a while it is dark again", hud.guide.left <= 0.0 and hud.guide._arrows.all(func(n): return not n.visible) and not hud.guide.is_processing())
	await tap(card + Vector2(200, 50))
	check("a tap on the pictures of the task shows where that is", hud.guide.left > 0.0 and not hud._book_open and pings == 0)
	hud.guide.stop()
	await tap(card + hud._card.cross())
	await wait(0.4)
	check("the cross folds the task away", not Settings.task_open and hud._card.open == 0.0 and not hud._book_open and pings == 0)
	hud.close_toast()
	await tap(card + Vector2(330, 60))
	check("where it was one can point again", pings == 1, "pings %d" % pings)
	level.objective_changed.emit()
	check("no dot without a new task", not hud._card.news)
	hud._card.text = "something old"
	level.objective_changed.emit()
	check("a new task shows as a dot, not as a text", hud._card.news and hud._card.open == 0.0)
	await tap(compass)
	check("the compass shows it", hud._book_open and not hud._card.news and hud._note.tab == "bulb" and hud._note.task == level.objective("orange"))
	check("and offers to keep it on the screen", hud._note.pin.size.x > 0.0)
	await tap(hud._note.pin.get_center())
	await wait(0.4)
	check("then it is back", Settings.task_open and hud._card.open == 1.0 and not hud._book_open)


## The see-through hand: it goes away when you have done it, or with its cross, and never comes back.
func first_steps() -> void:
	Settings.lessons = []
	Settings.tip_seen = false
	level.clock = maxf(level.clock, 20.0)
	await wait(1.0)
	var f := hud.first
	check("the first steps begin with walking", f._now == "walk" and f.cross != Vector2.INF, f._now)
	level.me().move = Vector2.RIGHT
	level.set_meta("bot", true) # as if a thumb held the stick
	level.remove_meta("bot")
	hud.controls._stick_id = 5
	hud.controls._stick_home = Vector2(100, 500)
	hud.controls._stick_at = Vector2(174, 500)
	await wait(1.1)
	hud.controls._stick_id = -1
	check("who has walked is not told again", "walk" in Settings.lessons, str(Settings.lessons))
	await wait(1.4)
	check("then comes looking around", f._now == "look", f._now)
	await tap(f.cross)
	check("its cross closes it and nothing else", "look" in Settings.lessons and pings == 0 and not hud._book_open)
	await wait(1.4)
	check("then jumping", f._now == "jump", f._now)
	level.me().jump_held = true
	await wait(0.1)
	level.me().jump_held = false
	check("a jump ends it", "jump" in Settings.lessons)
	await wait(1.6)
	check("at last it shows the compass", f._now == "help", f._now)
	await tap(hud._card.position + TaskCard.COMPASS)
	await wait(0.2)
	check("which opens the card and is known then", hud._book_open and "help" in Settings.lessons)
	hud._book_open = false
	level.me().teleport(level.parts.lever_a.global_position + Vector3(0, 0.05, 1.1))
	await wait(1.4)
	check("the hand button is shown when it lights up for the first time", f._now == "use", f._now + " " + hud.controls._label)
	await tap(f.cross)
	await wait(1.2)
	check("and never again", f._now == "" and f.cross == Vector2.INF, f._now)
	Settings.lessons = FirstSteps.LESSONS.map(func(l): return l[0])
	Settings.tip_seen = true


func messages() -> void:
	hud._asked = -99.0 # the pointing before this is long ago
	hud.say("A message to close")
	await wait(0.1)
	await tap(hud._toast.get_rect().get_center())
	check("a tap closes a message", hud._toast.modulate.a == 0.0 and pings == 0)
	hud.say("A message to drag on")
	await wait(0.1)
	var yaw := level.cam_yaw
	var was := level.me().global_position
	await drag(hud._toast.get_rect().get_center() + Vector2(60, 0))
	check("a drag on a message still looks around", hud._toast_left > 0.0 and (absf(level.cam_yaw - yaw) > 0.05 or was.distance_to(level.me().global_position) > 0.3) and pings == 0)
	level.cam_yaw = 0.0
	hud.close_toast()
	level.spoke.emit("coral", "I am a bubble")
	await wait(0.15)
	check("the AI's bubble shows", hud._bubble_at.size.x > 0.0)
	await tap(hud._bubble_at.get_center())
	check("a tap closes it", hud._bubble_at.size.x == 0.0 and pings == 0)
	level.spoke.emit("coral", "I am a bubble")
	await wait(0.15)
	check("the same sentence doesn't come back", hud._bubble_at.size.x == 0.0)
	level.spoke.emit("coral", "Something new")
	await wait(0.15)
	check("a new sentence does", hud._bubble_at.size.x > 0.0)
	hud.close_bubble()


## The AI has read its sign: the dot leads to the clues, not to the hint.
func new_clue() -> void:
	book("n", "coral", 2)
	level.spoke.emit("coral", "My clues are behind your compass. Tap it!")
	await wait(0.1)
	check("clues of the AI show as a dot on the compass", hud._card.news)
	await tap(hud._card.position + TaskCard.COMPASS)
	check("which opens them", hud._book_open and hud._note.tab == "clue" and not hud._card.news, hud._note.tab)
	await tap(hud._note.cross)
	hud.close_bubble()
	(level.notes["n"] as Board).free()
	level.notes.erase("n")


func signs() -> void:
	var b: Board = null
	for p: Part in level.parts.values():
		if p is Board and p.only == "" and b == null:
			b = p
	var at := b.global_position + Vector3(0, 0.05, 1.5)
	level.me().teleport(at)
	await wait(0.5)
	check("a sign opens by itself", hud._note.shown() and level.use_label("orange") != "READ")
	await tap(hud._note.cross)
	await wait(0.3)
	check("its cross closes it", not hud._note.shown() and pings == 0)
	check("then the hand button says READ", level.use_label("orange") == "READ", level.use_label("orange"))
	level.me().teleport(Vector3(5.0, level.terrain.height(5.0, 0.0) + 0.05, 0.0))
	await wait(0.4)
	check("away from it there is nothing to read", level.use_label("orange") != "READ")
	level.me().teleport(at)
	await wait(0.4)
	check("coming back it stays closed", not hud._note.shown() and level.use_label("orange") == "READ")
	await tap(hud.controls._use_center())
	await wait(0.3)
	check("READ opens it", hud._note.shown())
	await tap(hud._note.place.get_center())
	await wait(0.3)
	check("a tap on it closes it again", not hud._note.shown() and pings == 0)
	level.me().teleport(Vector3(5.0, level.terrain.height(5.0, 0.0) + 0.05, 0.0))
	await wait(0.3)


func menu() -> void:
	level.set_ai("coral") if level.companion == null else null
	await wait(0.4)
	await tap(hud.controls._ask_center())
	check("the AI's menu opens", hud._menu != null)
	var side := hud._menu.position + Vector2(-60, 60)
	await tap(side)
	check("a tap beside it closes it", hud._menu == null and pings == 0)
	await tap(hud.controls._ask_center())
	(hud._menu.get_child(0).get_child(1) as Button).pressed.emit()
	check("its cross closes it", hud._menu == null)
	await tap(side)
	check("then one can point there again", pings == 1, "pings %d" % pings)


func switched_off() -> void:
	Settings.bubbles = false
	Settings.signs = false
	level.spoke.emit("coral", "Nobody sees this")
	await wait(0.15)
	check("speech bubbles can be switched off", hud._bubble_at.size.x == 0.0)
	for p: Part in level.parts.values():
		if p is Board and p.only == "":
			level.me().teleport(p.global_position + Vector3(0, 0.05, 1.5))
	await wait(0.4)
	check("signs that don't open by themselves can still be read", not hud._note.shown() and level.use_label("orange") == "READ")


## Phones with a camera hole move the buttons inwards: no cross may get under them.
func notch() -> void:
	fresh()
	hud.controls._m = Vector4(100, 0, 100, 0)
	for z: float in [-9.0, -1.0]: # high up, and in the middle of the picture
		for i in 24:
			level.players.coral.teleport(level.me().global_position + Vector3(2.0 + i * 0.5, 0.0, z))
			await get_tree().process_frame
			if level.cam.unproject_position(level.players.coral.global_position + Vector3(0, 2.15, 0)).x > 1130.0:
				break
		level.spoke.emit("coral", "A long sentence at the right side of the picture, %d" % z)
		await wait(0.2)
		var x := hud._bubble_at.position + Vector2(hud._bubble_at.size.x - 20, 20)
		var least := 999.0
		for b: Vector2 in [hud.controls._pause_center(), hud.controls._ping_center(), hud.controls._ask_center()]:
			least = minf(least, b.distance_to(x))
		check("with a camera hole the cross of a bubble is clear of the buttons", hud._bubble_at.size.x > 0.0 and least > 62.0, "%.0f px" % least)
		await tap(x)
		check("and closes it", hud._bubble_at.size.x == 0.0 and hud._menu == null and pings == 0)
	hud.controls._m = Vector4.ZERO


func book(id: String, only: String, rows: int) -> void:
	var b := Board.new()
	b.only = only
	b.title = "Clue " + id
	for i in rows:
		b.lines.append(["Row %d:" % (i + 1), i % 4, "then", (i + 1) % 4, "and", (i + 2) % 4])
	level.notes[id] = b


func on_top_of_each_other() -> void:
	Settings.task_open = false
	book("a", "orange", 7)
	book("b", "coral", 7)
	hud._book_open = true
	hud.turn_to("bulb")
	await wait(0.4)
	var n := hud._note
	check("the hint fits on the screen with its button", n.pin.size.x > 0.0 and n.pin.end.y < hud.size.y - 4.0 and n.place.end.y < hud.size.y, "ends at %.0f of %.0f" % [n.place.end.y, hud.size.y])
	hud.turn_to("clue")
	await wait(0.2)
	check("many clues fit on the screen too", "clue" in n.tabs and n.place.end.y < hud.size.y and n.place.position.x >= 0.0 and n.place.end.x < hud.size.x - 100.0, "ends at %.0f of %.0f, %s" % [n.place.end.y, hud.size.y, n.place])
	hud.say("A message over the notebook")
	await wait(0.1)
	await tap(hud._toast.position + Vector2(hud._toast.size.x - 28, hud._toast.size.y * 0.5 - 3.0))
	check("the cross of a message closes the message, not the notebook under it", hud._toast_left <= 0.0 and hud._book_open)
	hud._book_open = false
	for id: String in ["a", "b"]:
		(level.notes[id] as Board).free()
		level.notes.erase(id)
	Settings.task_open = true
	await wait(0.4)


## The friend presses pause while your finger is on a text.
func lost_finger() -> void:
	hud.say("A message under a finger")
	await wait(0.1)
	finger(hud._toast.get_rect().get_center(), true)
	hud.controls.release_all()
	hud.close_toast()
	await wait(0.3)
	await tap(Vector2(700, 420))
	check("a finger that was lost in the pause does nothing later", pings == 1, "pings %d" % pings)


func new_rule() -> void:
	var b: Board = null
	for p: Part in level.parts.values():
		if p is Board and p.only == "":
			b = p
	b.source = func(): return [["Rule one"]]
	level.me().teleport(b.global_position + Vector3(0, 0.05, 1.5))
	await wait(0.5)
	await tap(hud._note.cross)
	await wait(0.4)
	check("a sign with a rule can be closed", not hud._note.shown())
	b.source = func(): return [["Rule two"]]
	await wait(0.4)
	check("with a new rule it opens again", hud._note.shown())
	b.source = Callable()
	fresh()
	await wait(0.4)


func ask_idea() -> void:
	await tap(hud.controls._ask_center())
	for b: Node in hud._menu.find_children("*", "Button", true, false):
		if "idea" in (b as Button).text.to_lower():
			(b as Button).pressed.emit()
			return
	check("the menu has the idea", false)


## What you ask the AI for is always shown.
func answers() -> void:
	level.spoke.emit("coral", "Something it says often")
	await wait(0.15)
	await tap(hud._bubble_at.get_center())
	await ask_idea()
	level.spoke.emit("coral", "Something it says often") # looked at at once, because it goes on talking by itself
	check("an answer shows, even if you closed the same sentence before", hud._bubble == "Something it says often" and hud._bubble_left > 3.0)
	hud.guide.stop()
	await wait(0.4)
	level.spoke.emit("coral", "Lift up please, then let go")
	check("an idea you have asked for lights up in the world too", hud.guide.left > 1.0)
	hud.guide.stop()
	hud._asked = -99.0
	await wait(0.4)
	level.spoke.emit("coral", "Your turn! I wait for you")
	check("what it says by itself gives nothing away", hud.guide.left <= 0.0)
	hud._bubble_left = 0.0
	Settings.bubbles = false
	await ask_idea()
	level.spoke.emit("coral", "The answer")
	check("with bubbles off the answer is a message", "The answer" in hud._toast.text and hud._toast.modulate.a > 0.5)
	hud.close_toast()
	Settings.bubbles = true
	level.companion.reset()


func rejoined() -> void:
	hud.close_toast()
	level._begin({}, {}, 1, level.clock)
	await wait(0.1)
	check("a friend who joins doesn't complete a stage", not "complete" in hud._toast.text or hud._toast_left <= 0.0, hud._toast.text)


func at_the_end() -> void:
	hud._book_open = true
	await wait(0.4)
	level.done = true
	await wait(0.5)
	check("the notebook closes for the victory picture", not hud._note.shown() and hud._note._alpha < 0.05)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func finger(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = down
	hud.controls._input(e)


## A short tap. Whatever it does, the explorer must stay where it is.
func tap(p: Vector2) -> void:
	pings = 0
	var was := level.me().global_position
	finger(p, true)
	await wait(0.07)
	finger(p, false)
	await wait(0.12)
	if was.distance_to(level.me().global_position) > 0.06:
		check("a tap at %s must not move anybody" % p.round(), false)


func drag(p: Vector2) -> void:
	pings = 0
	finger(p, true)
	for i in 8:
		await wait(0.02)
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = p + Vector2(i * 9 + 9, 0)
		e.relative = Vector2(9, 0)
		hud.controls._input(e)
	finger(p + Vector2(72, 0), false)
	await wait(0.05)


func check(what: String, ok: bool, note := "") -> void:
	print("  %-4s %s %s" % ["ok" if ok else "BAD", what, note])
	bad += 0 if ok else 1
