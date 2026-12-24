extends Node
## Player preferences, saved on the device. No account, no cloud.

const PATH := "user://settings.cfg"

signal changed

var music := 0.6
var sfx := 0.85
var vibration := true
var left_handed := false


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		music = cfg.get_value("audio", "music", music)
		sfx = cfg.get_value("audio", "sfx", sfx)
		vibration = cfg.get_value("input", "vibration", vibration)
		left_handed = cfg.get_value("input", "left_handed", left_handed)


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sfx", sfx)
	cfg.set_value("input", "vibration", vibration)
	cfg.set_value("input", "left_handed", left_handed)
	cfg.save(PATH)
	changed.emit()


func buzz(ms := 25) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
