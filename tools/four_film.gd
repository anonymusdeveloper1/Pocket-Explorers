extends "res://tools/four_test.gd"
## Films how a room for two becomes one for four, as if three friends came in one after the other.
## godot --path . --position 3000,3000 --resolution 1280x720 --fixed-fps 30 --write-movie x.avi res://tools/four_film.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.keep = false
	Settings.finished = []
	Settings.figure = ""
	Settings.tutorial = "done"
	Net.game_port = 47981
	Net.probe_port = 47982
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(1.6)
	await tap(button("CREATE ROOM"))
	await wait(3.0)
	await arrives(91, "violet")
	await wait(3.0)
	await arrives(92, "coral")
	await wait(4.2)
	await arrives(93, "cobalt")
	await wait(3.0)
	await tap(button("CHALLENGES"))
	await wait(3.2)
	Net.choose_world("ruins")
	await wait(1.4)
	for id in [92, 91, 93, 1]:
		Net._ready_up(id, true)
		await wait(0.5)
	await wait(1.6)
	get_tree().quit()


func arrives(id: int, likes: String) -> void:
	Sfx.play("join")
	await comes(id, likes)
