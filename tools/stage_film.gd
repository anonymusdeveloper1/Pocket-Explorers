extends Node
## A real game that begins at a later stage, for clips: the test bot plays you, the AIs play the others.
## godot --path . --write-movie x.avi --fixed-fps 30 --resolution 1280x720 res://tools/stage_film.tscn -- --world seasons --seed 5 --ai-game orange --ai-test --stage 2

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var k := int(a[a.find("--stage") + 1]) - 1
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.get("level") == null:
		await get_tree().process_frame
	var lv: Level = main.level
	lv.stage = k
	for w: String in lv.crew():
		lv.players[w].teleport(lv.spawn(k, w))
	lv.eye.snap()
	for b: Node in lv.get_children(): # the test bot has begun with the first stage already
		if b is Autoplay:
			b.queue_free()
	await get_tree().process_frame
	var bot := Autoplay.new()
	bot.level = lv
	bot.who = lv.active
	lv.add_child(bot)
