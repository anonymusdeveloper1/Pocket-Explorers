class_name Pace
extends Node
## Keeps the game fluent on slower phones: when the pictures come too slowly for a while, the world is drawn a little
## coarser. Menus, texts and symbols on the screen stay sharp. It never gets finer again by itself, or it would swing to and fro.

const STEPS := [1.0, 0.85, 0.72, 0.6]
const SLOW := 1.0 / 50.0 ## seconds a picture may take on average
const WATCH := 2.0 ## seconds it looks before it decides

static var step := 0 ## stays for the next levels too
var always := false ## tests: also on a PC
var _time := 0.0
var _pictures := 0
var _rest := 3.0 ## the first moments of a level say nothing: there is much to load


func _ready() -> void:
	if not OS.has_feature("mobile") and not always:
		set_process(false)
		return
	get_viewport().scaling_3d_scale = STEPS[step]


func _process(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		return
	if delta > 0.25: # a call, or the phone was put away
		_rest = 1.0
		return
	_time += delta
	_pictures += 1
	if _time < WATCH:
		return
	if _time / _pictures > SLOW and step < STEPS.size() - 1:
		step += 1
		get_viewport().scaling_3d_scale = STEPS[step]
		_rest = 1.0
		print("PACE %.0f pictures a second, drawn at %.0f %% now" % [_pictures / _time, STEPS[step] * 100.0])
	_time = 0.0
	_pictures = 0
