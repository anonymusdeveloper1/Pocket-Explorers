extends Node
## Sends finger touches to the touch controls, the way a phone does.
## A tap must point at things on both halves of the screen and must not move the
## explorer; a drag on the left must walk and must not point at anything.
## godot --headless --path . res://tools/touch_test.tscn

var level: Level
var hud: Hud
var pings := []
var bad := 0


func _ready() -> void:
	level = Switchworks.new()
	level.world_seed = 5
	level.offline = true
	add_child(level)
	hud = Hud.new(level)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	level.pinged.connect(func(_w: String, at: Vector3): pings.append(at))
	await wait(1.0)
	var size := hud.controls.size
	for left_handed in [false, true]:
		Settings.left_handed = left_handed
		await wait(0.2)
		var hand := "left-handed" if left_handed else "right-handed"
		for x: float in [0.16, 0.30, 0.42, 0.55, 0.66]: # taps across the open middle of the picture
			await tap("%s tap at %d%%" % [hand, x * 100], Vector2(size.x * x, size.y * 0.42), 0.0, true)
		await tap(hand + " tap with a wobbling finger", Vector2(size.x * 0.3, size.y * 0.45), 9.0, true)
		var side := 0.75 if left_handed else 0.25
		await drag(hand + " drag beside the stick", Vector2(size.x * side, size.y * 0.5))
		await drag(hand + " drag on the stick", hud.controls._stick_center())
		await walk_and_tap(hand)
	Settings.left_handed = false
	print("TOUCH-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func finger(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	hud.controls._input(e)


func slide(i: int, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = to
	e.relative = to - from
	hud.controls._input(e)


func check(what: String, ok: bool, note := "") -> void:
	print("  %-4s %s %s" % ["ok" if ok else "BAD", what, note])
	if not ok:
		bad += 1


func tap(what: String, p: Vector2, wobble: float, points: bool) -> void:
	pings.clear()
	var was := level.me().global_position
	finger(0, p, true)
	await wait(0.05)
	if wobble > 0.0:
		slide(0, p, p + Vector2(wobble, 0))
	await wait(0.05)
	var c: Vector2 = hud.controls._knob
	finger(0, p + Vector2(wobble, 0), false)
	await wait(0.35)
	var moved := was.distance_to(level.me().global_position)
	check(what, (pings.size() == 1) == points and moved < 0.05 and c.length() < 0.05, "pings=%d moved=%.2f" % [pings.size(), moved])


func drag(what: String, p: Vector2) -> void:
	pings.clear()
	var was := level.me().global_position
	finger(0, p, true)
	for i in 8:
		await wait(0.03)
		slide(0, p + Vector2(i * 9, 0), p + Vector2(i * 9 + 9, 0))
	await wait(0.4)
	finger(0, p + Vector2(72, 0), false)
	var moved := was.distance_to(level.me().global_position)
	await wait(0.4)
	check(what, pings.is_empty() and moved > 0.5, "pings=%d moved=%.2f" % [pings.size(), moved])
	level.me().teleport(was)
	await wait(0.2)


## One thumb walks while another finger taps, on the same half of the screen.
func walk_and_tap(hand: String) -> void:
	pings.clear()
	var c: Vector2 = hud.controls._stick_center()
	var was := level.me().global_position
	finger(0, c, true)
	slide(0, c, c + Vector2(60, 0))
	await wait(0.3)
	var p := Vector2(hud.controls.size.x * (0.7 if Settings.left_handed else 0.3), hud.controls.size.y * 0.4)
	finger(1, p, true)
	await wait(0.08)
	finger(1, p, false)
	await wait(0.2)
	finger(0, c, false)
	check(hand + " tap while walking", pings.size() == 1 and was.distance_to(level.me().global_position) > 0.3, "pings=%d" % pings.size())
	level.me().teleport(was)
	await wait(0.2)
