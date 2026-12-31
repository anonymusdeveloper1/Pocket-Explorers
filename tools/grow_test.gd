extends "res://tools/four_test.gd"
## A room that grows, with real friends: games of their own that join by code. One of them crashes in the camp and is back at once,
## before anybody could notice: that is not somebody third. With the third one there are four places, and when they are lost two.
## godot --headless --path . res://tools/grow_test.tscn [-- <port>]

var _games := []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.keep = false
	Settings.finished = []
	Settings.figure = ""
	Settings.tutorial = "done"
	var a := OS.get_cmdline_user_args()
	Net.game_port = int(a[0]) if a else 48040
	Net.probe_port = Net.game_port + 1
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.5)
	main._create_room()
	var most := [2]
	Net.lobby_changed.connect(func(): most[0] = maxi(most[0], Net.size()))
	var first := friend("violet")
	await until("a friend comes in: two of two", func(): return Net.size() == 2 and Net.guests().size() == 1 and number() == "2/2")
	await wait(1.0)
	OS.kill(first)
	first = friend("violet")
	var old: int = Net.guests()[0]
	await until("their game crashes and is back at once: still two of two, and Violet", func(): return Net.guests().size() == 1 and Net.guests()[0] != old and number() == "2/2" and Net.figure_of(Net.guests()[0]) == "violet")
	check("and nobody has taken them for somebody third", most[0] == 2, str(most[0]))
	friend("violet")
	await until("the third one: three of four", func(): return Net.size() == 4 and Net.guests().size() == 2 and number() == "3/4")
	check("the first friend is still Violet, the other one somebody else", Net.figure_of(Net.guests()[0]) == "violet" and Net.figure_of(Net.guests()[1]) == "coral", str(Net.lobby.claims))
	await wait(1.5)
	var fourth := friend("cobalt")
	await until("the fourth one: all are there", func(): return number() == "4/4" and Net.figure_of(Net.guests()[2]) == "cobalt" and button("CHALLENGES") != null)
	await wait(1.0)
	OS.kill(fourth) # a line may be silent for long in the camp: it takes 20 to 40 seconds until this is noticed
	OS.kill(first)
	await until("two are lost: two of two again", func(): return Net.size() == 2 and Net.guests().size() == 1 and number() == "2/2" and Net.figure_of(Net.guests()[0]) == "coral", 60.0)
	_games.map(OS.kill)
	print("GROW-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func friend(likes: String) -> int:
	_games.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--rejoin", Net.code, "--port", str(Net.game_port), "--figures", likes]))
	return _games[-1]


func until(what: String, test: Callable, most := 25.0) -> void:
	var t := 0.0
	while not test.call() and t < most:
		await get_tree().process_frame
		t += get_process_delta_time()
	check(what, test.call(), "after %.1f s %s %s" % [t, Net.lobby.claims, number()])
