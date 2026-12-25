extends Node
## Player preferences, saved on the device. No account, no cloud.

const PATH := "user://settings.cfg"

signal changed

var music := 0.6
var sfx := 0.85
var vibration := true
var left_handed := false
var task_open := true ## the task stays on the screen; closed, it waits in the compass
var tip_seen := false ## nobody has to be told twice where the notebook is
var signs := true ## signs open by themselves when you stand near them
var bubbles := true ## you see what the AI says
var keep := true ## tests switch this off, so they don't change what the player chose


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		music = cfg.get_value("audio", "music", music)
		sfx = cfg.get_value("audio", "sfx", sfx)
		vibration = cfg.get_value("input", "vibration", vibration)
		left_handed = cfg.get_value("input", "left_handed", left_handed)
		task_open = cfg.get_value("screen", "task_open", task_open)
		tip_seen = cfg.get_value("screen", "tip_seen", tip_seen)
		signs = cfg.get_value("screen", "signs", signs)
		bubbles = cfg.get_value("screen", "bubbles", bubbles)


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sfx", sfx)
	cfg.set_value("input", "vibration", vibration)
	cfg.set_value("input", "left_handed", left_handed)
	cfg.set_value("screen", "task_open", task_open)
	cfg.set_value("screen", "tip_seen", tip_seen)
	cfg.set_value("screen", "signs", signs)
	cfg.set_value("screen", "bubbles", bubbles)
	if keep:
		cfg.save(PATH)
	changed.emit()


func buzz(ms := 25) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
