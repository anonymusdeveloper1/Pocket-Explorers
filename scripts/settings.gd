extends Node
## Player preferences, saved on the device. No account, no cloud.

const PATH := "user://settings.cfg"

signal changed

var music := 0.6
var sfx := 0.85
var vibration := true
var left_handed := false
var look := 0.5 ## how quickly a finger turns the camera and aims: 0 calm, 1 quick
var task_open := true ## the task stays on the screen; closed, it waits in the compass
var tip_seen := false ## nobody has to be told twice where the help is
var signs := true ## signs open by themselves when you stand near them
var bubbles := true ## you see what the AI says
var finished: Array = [] ## the challenges you have won before
var lessons: Array = [] ## the first steps you have done once: walk, look, jump... (FirstSteps)
var figure := "" ## who you played as last time (Cast): "orange", "coral", "cobalt" or "violet"
var tutorial := "" ## "" as long as nobody has decided: then it is offered at the start. Then "skipped" or "done"
var keep := true ## tests switch this off, so they don't change what the player chose


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		music = cfg.get_value("audio", "music", music)
		sfx = cfg.get_value("audio", "sfx", sfx)
		vibration = cfg.get_value("input", "vibration", vibration)
		left_handed = cfg.get_value("input", "left_handed", left_handed)
		look = cfg.get_value("input", "look", look)
		task_open = cfg.get_value("screen", "task_open", task_open)
		tip_seen = cfg.get_value("screen", "tip_seen", tip_seen)
		signs = cfg.get_value("screen", "signs", signs)
		bubbles = cfg.get_value("screen", "bubbles", bubbles)
		finished = cfg.get_value("play", "finished", finished)
		lessons = cfg.get_value("play", "lessons", lessons)
		tutorial = cfg.get_value("play", "tutorial", tutorial)
		figure = cfg.get_value("play", "figure", figure)


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sfx", sfx)
	cfg.set_value("input", "vibration", vibration)
	cfg.set_value("input", "left_handed", left_handed)
	cfg.set_value("input", "look", look)
	cfg.set_value("screen", "task_open", task_open)
	cfg.set_value("screen", "tip_seen", tip_seen)
	cfg.set_value("screen", "signs", signs)
	cfg.set_value("screen", "bubbles", bubbles)
	cfg.set_value("play", "finished", finished)
	cfg.set_value("play", "lessons", lessons)
	cfg.set_value("play", "tutorial", tutorial)
	cfg.set_value("play", "figure", figure)
	if keep:
		cfg.save(PATH)
	changed.emit()


func finish(world: String) -> void:
	if not world in finished:
		finished.append(world)
		save()


## The tutorial is over. Who has played it to the end knows the first steps, nobody shows them again in the first game.
func taught(all: bool) -> void:
	if all:
		tip_seen = true
		for n: String in ["walk", "look", "jump", "use", "help"]:
			if not n in lessons:
				lessons.append(n)
	if tutorial != "done":
		tutorial = "done" if all else "skipped"
	save()


func buzz(ms := 25) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
