extends Node
## Somebody leaves: Android's back button in every place, a friend who drops out while you
## walk, and a friend who drops out when the challenge is already over.
## godot --headless --path . res://tools/leave_test.tscn

var main: Node
var bad := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.keep = false
	Net.game_port = 47931
	Net.probe_port = 47932
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.4)
	check("Android's back button doesn't close the game", not ProjectSettings.get_setting("application/config/quit_on_go_back", true))
	main._settings()
	back()
	check("back closes the settings", main.overlay == null and main.where == "home")
	main._create_room()
	Net.set_ai(true)
	Net.toggle_claim("orange")
	Net.choose_world("creek")
	main._challenges()
	back()
	check("back in the challenge book leads to the room, not out of it", main.where == "lobby", main.where)
	Net.choose_world("creek")
	Net.set_ready(true)
	Net.start_game(7)
	await wait(1.0)
	back()
	check("back in a challenge is a pause", get_tree().paused and main.overlay != null)
	main._settings(main._pause_window)
	back()
	check("back in the settings leads to the pause", get_tree().paused and "GO ON" in buttons(), str(buttons()))
	back()
	check("back in the pause goes on", not get_tree().paused and main.overlay == null)
	main.hud.controls._stick_id = 0
	main.hud.controls._gear_id = 1
	main._on_friend_lost()
	check("a friend drops out: the thumbs are let go", main.hud.controls._stick_id == -1 and main.hud.controls._gear_id == -1)
	back()
	check("back doesn't lead around the choice", get_tree().paused and "GO ON WITH AI" in buttons(), str(buttons()))
	main._ai_steps_in()
	check("the AI goes on", not get_tree().paused and main.overlay == null)
	main.level.finish()
	await wait(4.0)
	check("the result can be seen", "CAMP" in buttons() and "AGAIN" in buttons(), str(buttons()))
	Net.lobby.ai = false # the friend comes back only now
	Net.in_game = true
	main._on_friend()
	await wait(0.2)
	check("a friend joins after the end: the result stays, with its buttons", "CAMP" in buttons() and "AGAIN" in buttons(), str(buttons()))
	Net.lobby.ai = false # as if a friend had played, who closes the game now
	Net.lobby.peers = 1
	Net.lobby.claims = {"orange": 1, "coral": -1}
	Net.in_game = true
	main._on_friend_lost()
	await wait(0.2)
	check("a friend leaves after the end: the result stays", not get_tree().paused and "CAMP" in buttons(), str(buttons()))
	check("alone there is no new game", not "AGAIN" in buttons() and not Net.in_game)
	Net.lobby.peers = 2
	Net.lobby.claims.coral = 99
	main._on_friend()
	await wait(0.2)
	check("the friend is back while the result still shows: a new game is possible again", "AGAIN" in buttons() and "NEXT CHALLENGE" in buttons(), str(buttons()))
	Net.lobby.peers = 1
	Net.lobby.claims.coral = Net.AWAY
	main._to_camp()
	check("and the way to the camp works, where a lost friend's explorer is free again", main.where == "lobby" and main.level == null and Net.owner_of("coral") == 0, str(Net.lobby.claims))
	print("LEAVE-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().paused = false
	get_tree().quit(1 if bad else 0)


func back() -> void: main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func buttons() -> Array:
	return main.overlay.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion()).map(func(b): return b.text) if main.overlay else []


func check(what: String, ok: bool, note := "") -> void:
	print("  %-4s %s %s" % ["ok" if ok else "BAD", what, note])
	bad += 0 if ok else 1
