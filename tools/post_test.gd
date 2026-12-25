extends Node
## A post that is turned with the stick (TurnPost): by hand, with stops, by the companion's steps,
## and when something knocks it aside.
## godot --headless --fixed-fps 60 --path . res://tools/post_test.tscn

class Room extends Switchworks:
	func _build() -> void:
		super()
		for i in 2:
			var q := TurnPost.new()
			q.least = -80.0
			q.most = 80.0
			q.stops = [-50, 0, 50] if i else []
			add_part(q, "post%d" % i, Vector3(8 + i * 4, 1, 3), {"by": "", "angle": 0.0})


var bad := 0
var lv: Level


func _ready() -> void:
	lv = Room.new()
	lv.world_seed = 3
	lv.offline = true
	add_child(lv)
	await wait(0.4)
	var o: Player = lv.players.orange
	var a: TurnPost = lv.parts.post0
	var b: TurnPost = lv.parts.post1
	o.teleport(a.global_position + Vector3(0, 0.05, 1.05))
	await wait(0.1)
	check("the button says HOLD", lv.use_label("orange") == "HOLD", lv.use_label("orange"))
	lv.press_use(true)
	await wait(0.1)
	check("it is held", o.holding == "post0")
	var at := o.global_position
	o.move = Vector2(1, 0)
	await wait(1.0)
	check("full stick for a second: about 45 degrees", absf(a.angle - 45.0) < 4.0, "%.1f" % a.angle)
	check("the explorer stays where it is", o.global_position.distance_to(at) < 0.1)
	o.move = Vector2(-0.4, 0)
	await wait(1.0)
	check("a little stick turns it slowly back", a.angle < 42.0 and a.angle > 30.0, "%.1f" % a.angle)
	o.move = Vector2(1, 0)
	await wait(3.0)
	check("it stops at its end", is_equal_approx(a.angle, 80.0), "%.1f" % a.angle)
	o.move = Vector2.ZERO
	await wait(0.3)
	check("everybody knows where it stands", absf(a.state.angle - a.angle) < 0.2, "%.1f" % a.state.angle)
	a.knock(20.0)
	await wait(0.1)
	check("knocked aside: the hand opens", o.holding == "" and a.state.by == "")
	await wait(0.8)
	check("and it stands there", absf(a.angle - 20.0) < 0.5, "%.1f" % a.angle)
	# with stops
	o.teleport(b.global_position + Vector3(0, 0.05, 1.05))
	await wait(0.1)
	lv.press_use(true)
	await wait(0.1)
	o.move = Vector2(1, 0)
	await wait(0.75)
	o.move = Vector2.ZERO
	await wait(1.0)
	check("it slips into the closest stop", is_equal_approx(b.angle, 50.0) and absf(b.state.angle - 50.0) < 0.2, "%.1f" % b.angle)
	lv.press_use(false)
	await wait(0.1)
	check("letting go leaves it there", o.holding == "" and absf(b.state.angle - 50.0) < 0.2)
	# the step of the companion and the test bot
	var boss := Boss.new()
	boss.level = lv
	var play := BossPlay.new(boss, "coral", func(id: String, down: bool): lv._use("coral", id, down, lv.players.coral.global_position))
	lv.players.coral.teleport(a.global_position + Vector3(1.0, 0.05, 1.6))
	for i in 360:
		play._pressed -= 1.0 / 60.0
		play._do(["turn", "post0", -37.0], 1.0 / 60.0)
		await get_tree().physics_frame
	check("the step \"turn\" goes there, takes it and turns it to -37", absf(a.angle + 37.0) < 1.5 and lv.players.coral.holding == "post0", "%.1f" % a.angle)
	boss.free()
	print("POST-TEST ", "ok" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(1 if bad else 0)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func check(what: String, ok: bool, note := "") -> void:
	print("  %-4s %s %s" % ["ok" if ok else "BAD", what, note])
	bad += 0 if ok else 1
