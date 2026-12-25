extends Node
## Small things around the puzzles that reviewers found: does the AI wait beyond an open gate instead of
## running to and fro, does it answer when it is asked for an idea and leave start buttons alone, does a
## tap on the ground stay a tap on the ground, and does Pause fire no arrow?
## godot --headless --fixed-fps 60 --path . res://tools/mate_test.tscn

class Ears extends Companion: ## only notes which orders arrive
	var got: Array = []
	func _ready() -> void: pass
	func _physics_process(_d: float) -> void: pass
	func order(id: String, _at: Vector3) -> void: got.append(id)


var lv: Level
var bad := 0
var said: Array = []


func _ready() -> void:
	Settings.keep = false
	var only := OS.get_cmdline_user_args()
	for f: String in ["gate", "room", "idea", "start_button", "tap", "pause", "secret"]:
		if only.is_empty() or f in only:
			await call("_" + f)
	print("MATE-TEST %s" % ("ok" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(0 if bad == 0 else 1)


func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func until(f: Callable, s: float) -> void:
	var t := 0.0
	while not f.call() and t < s:
		await get_tree().physics_frame
		t += 1.0 / 60.0


func check(what: String, ok: bool, more := "") -> void:
	bad += 0 if ok else 1
	print("  %s  %s %s" % ["ok " if ok else "BAD", what, more])


func begin(l: Level, ai := true) -> void:
	if lv:
		remove_child(lv)
		lv.queue_free()
	lv = l
	lv.world_seed = 7
	lv.offline = true
	add_child(lv)
	lv.spoke.connect(func(_w: String, t: String): said.append(t))
	await wait(0.3)
	lv.active = "orange"
	if ai:
		lv.set_ai("coral")
	await wait(0.6)
	said.clear()


## Who plays Coral on the phone that hosts the game does not see what is only for Orange, from the first round on.
func _secret() -> void:
	if lv:
		remove_child(lv)
		lv.queue_free()
		lv = null
	var keep: Dictionary = Net.lobby.claims
	for mine: String in ["orange", "coral"]:
		Net.lobby.claims = {mine: Net.my_id(), "coral" if mine == "orange" else "orange": Net.AI}
		var l := Lighthouse.new()
		l.world_seed = 7
		add_child(l)
		await wait(0.2)
		var hidden: int = l.parts.cipher._flash.find_children("*", "Label3D", true, false).size()
		check("%s as host %s the signs of the first light code" % [mine, "sees" if mine == "orange" else "does not see"], l.active == mine and (hidden == 0) == (mine == "orange") and l.parts.cipher._flash.get_child_count() > 0, "%d question marks" % hidden)
		remove_child(l)
		l.queue_free()
		await wait(0.1)
	Net.lobby.claims = keep


## How far the AI walks in so many seconds.
func walked(s: float) -> float:
	var c: Player = lv.players.coral
	var was := c.global_position
	var sum := 0.0
	var t := 0.0
	while t < s:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		sum += Vector2(c.global_position.x - was.x, c.global_position.z - was.z).length()
		was = c.global_position
		if OS.get_cmdline_user_args().has("--where") and int(t * 60) % 30 == 0:
			print("    ", c.global_position.snappedf(0.1), " job ", lv.companion._job, " stay ", lv.companion._stay)
	return sum


func _gate() -> void:
	for l: Level in [Grove.new(), Observatory.new()]:
		await begin(l)
		var g: Vector3 = lv.parts.gate_0.global_position
		lv.set_state("gate_0", {"open": true})
		lv.players.orange.teleport(Vector3(g.x - 2.2, 1.05, g.z + 1.2))
		lv.players.coral.teleport(Vector3(g.x - 5.0, 1.05, g.z))
		await until(func(): return lv.players.coral.global_position.x > g.x + 2.6, 9.0)
		await wait(0.8)
		var far := await walked(8.0)
		check("%s: the AI goes through the open gate and waits there" % lv.title(), lv.players.coral.global_position.x > g.x + 1.5 and far < 1.5, "%.1f m to and fro in 8 s" % far)
		lv.players.orange.teleport(Vector3(g.x - 9.0, 1.05, g.z + 1.2))
		await until(func(): return lv.players.coral.global_position.x < g.x, 9.0)
		check("%s: if you walk away it follows you" % lv.title(), lv.players.coral.global_position.x < g.x, str(lv.players.coral.global_position.snappedf(0.1)))


func _room() -> void:
	await begin(Grove.new())
	lv.skip_to_boss()
	var den: Pack = lv.parts.pack_boss
	lv.players.orange.teleport(Vector3(den.area.position.x - 1.6, 1.05, 4.6))
	lv.players.coral.teleport(Vector3(den.area.position.x - 3.0, 1.05, 4.6))
	await until(func(): return den._inside(lv.players.coral), 9.0)
	await wait(3.5) # now it is at its place
	var far := await walked(8.0)
	check("before a boss the AI waits inside until you come", den._inside(lv.players.coral) and far < 1.5 and not den.state.on, "%.1f m to and fro in 8 s" % far)
	await begin(Switchworks.new())
	lv.skip_to_boss()
	lv.companion.reset() # it was on its way to a sign in the first room
	var door: Vector3 = lv.parts.gate_boss.global_position
	lv.players.orange.teleport(Vector3(door.x - 2.0, 1.05, door.z + 0.9))
	lv.players.coral.teleport(Vector3(door.x - 4.5, 1.05, door.z - 0.9))
	await until(func(): return lv.players.coral.global_position.x > door.x + 2.6, 9.0)
	await wait(1.5)
	far = await walked(8.0)
	check("the same behind the door of a boss hall", lv.players.coral.global_position.x > door.x + 1.5 and far < 1.5 and not lv.parts.pack_boss.state.on, "%.1f m to and fro in 8 s" % far)


func _idea() -> void:
	for l: Level in [Cliff.new(), Falls.new(), Clockwork.new()]:
		await begin(l)
		for who: String in ["orange", "coral"]:
			lv.set_state("tool_" + who, {"taken": true})
		await wait(0.3)
		said.clear()
		lv.companion._idea()
		await until(func(): return lv.hint("orange") in said, 6.0)
		check("%s: asked for an idea at the foot of the wall, it says something useful" % lv.title(), lv.hint("orange") in said, str(said).left(110))


func _start_button() -> void:
	await begin(Lighthouse.new())
	var m: Machine = null
	for p: Part in lv.parts.values():
		if p is Machine and p.get_meta("stage", -1) == 0 and m == null:
			m = p
	var l := m.logic()
	var s: Array = l.start()
	for mv: int in l.solve(s):
		if l.who(mv) == "":
			break
		s = l.step(s, mv)
	lv.set_state(m.id, {"s": s})
	var won: Array = [m.state.get("won", 0), m.state.get("round", 0)]
	said.clear()
	lv.companion._idea()
	await until(func(): return said.size() > 1, 6.0)
	await wait(3.0)
	check("asked for an idea it does not press the start button itself", [m.state.get("won", 0), m.state.get("round", 0)] == won and said.any(func(t): return "your turn" in t), str(said).left(140))


func _tap() -> void:
	await begin(Cliff.new(), false)
	var ears := Ears.new()
	ears.level = lv
	ears.who = "coral"
	lv.add_child(ears)
	lv.companion = ears
	var at: Vector3 = lv.players.orange.global_position + Vector3(0.3, 0, 0.2)
	await wait(1.0)
	lv.ping_at(lv.cam.unproject_position(at))
	await wait(0.2)
	check("a tap on the ground beside you is a tap on the ground", ears.got == [""], str(ears.got))
	lv.companion = null


func _pause() -> void:
	await begin(Cliff.new(), false)
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Hud.new(lv)
	layer.add_child(hud)
	for who: String in ["orange", "coral"]:
		lv.set_state("tool_" + who, {"taken": true})
	await wait(0.4)
	check("the tool button shows its word", lv.gear_label("orange") != "", lv.gear_label("orange"))
	for stops: bool in [true, false]:
		hud.controls._gear_id = 3
		lv.press_gear(true)
		await wait(0.9)
		check("aiming", lv.players.orange.aim_on and lv.players.orange.draw >= 0.35, str(lv.players.orange.draw))
		var n := lv.get_child_count()
		if stops:
			hud.controls.release_all()
		else:
			hud.controls._release(3)
		await get_tree().process_frame
		check("Pause ends the aim and nothing flies" if stops else "letting go does throw the hammer", not lv.players.orange.aim_on and (lv.get_child_count() > n) != stops, "%d new things" % (lv.get_child_count() - n))
		await wait(1.2)
	var c := hud.controls
	c._keys_use = true
	c._keys_gear = true
	c.release_all()
	check("keys count as let go after a pause", not c._keys_use and not c._keys_gear)
	layer.queue_free()
