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
	Settings.tip_seen = false
	Settings.signs = true
	Settings.bubbles = true
	hud._shut.clear()
	hud._hushed.clear()
	hud._asked = -99.0
	hud._book_open = false
	hud._news = false
	level.me().teleport(Vector3(5.0, level.terrain.height(5.0, 0.0) + 0.05, 0.0))


func task_and_notebook() -> void:
	var card := hud._card.position
	check("the tip shows at first", hud._book_tip.visible)
	await tap(card + hud._book_tip.position + Vector2(hud._book_tip.size.x - 18, 12))
	check("its cross closes the tip and nothing else", not hud._book_tip.visible and not hud._book_open and Settings.task_open and pings == 0)
	await tap(card + Vector2(250, 60))
	check("a tap on the task opens the notebook", hud._book_open and hud._note.shown())
	await tap(hud._note.cross)
	check("its cross closes the notebook", not hud._book_open and pings == 0)
	await tap(card + Vector2(46, 47))
	await tap(hud._note.place.get_center())
	check("a tap on the notebook closes it too", not hud._book_open and pings == 0)
	await tap(card + Vector2(483, 47))
	await wait(0.4)
	check("the cross folds the task away", not Settings.task_open and not hud._sheet.visible and not hud._book_open and pings == 0)
	hud.close_toast()
	await tap(card + Vector2(330, 60))
	check("where it was one can point again", pings == 1, "pings %d" % pings)
	level.objective_changed.emit()
	check("no dot without a new task", not hud._news)
	hud._goal.text = "something old"
	level.objective_changed.emit()
	check("a new task shows as a dot, not as a text", hud._news and not hud._sheet.visible)
	await tap(card + Vector2(46, 47))
	check("the compass shows it", hud._book_open and not hud._news and hud._note._pages[0][0] == "Task")
	check("and offers to keep it on the screen", hud._note.pin.size.x > 0.0)
	await tap(hud._note.pin.get_center())
	await wait(0.4)
	check("then it is back", Settings.task_open and hud._sheet.visible and not hud._book_open)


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
	await wait(0.4)
	var n := hud._note
	check("a long notebook fits on the screen with its button", n.pin.size.x > 0.0 and n.pin.end.y < hud.size.y - 4.0 and n.place.end.y < hud.size.y, "ends at %.0f of %.0f" % [n.place.end.y, hud.size.y])
	hud.say("A message over the notebook")
	await wait(0.1)
	await tap(hud._toast.position + Vector2(hud._toast.size.x - 27, hud._toast.size.y * 0.5))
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
