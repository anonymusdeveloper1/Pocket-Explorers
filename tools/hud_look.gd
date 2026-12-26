extends Node
## Pictures of everything that is shown while playing: the task, the help card with its tabs, signs, messages, the AI's
## menu, what lights up in the world and the first steps. Each moment gets a fresh level.
## tools/hud_look.sh <width>x<height> [moment ...]     without names: all of them

var lv: Level
var hud: Hud
var layer: CanvasLayer
var out := ""


## name: [world, function]
func moments() -> Dictionary:
	var out := {}
	for w: String in Phrases.GOLD: # the help card with every strip, only when asked for
		for n in 4:
			if OS.get_cmdline_user_args().has("strips"):
				out["strips_%s_%d" % [w, n + 1]] = [PhraseTest.make(w).get_script(), _strip.bind(n)]
	out.merge({
		"start": [Creek, _start],
		"lessons_walk": [Creek, _lesson.bind("walk")], "lessons_look": [Creek, _lesson.bind("look")], "lessons_use": [Creek, _lesson.bind("use")], "lessons_help": [Creek, _lesson.bind("help")],
		"lever": [Creek, _lever], "bubble": [Creek, _bubble], "toast": [Creek, _toast], "edge": [Creek, _edge],
		"sign": [Creek, _sign.bind("b_scales")], "sign_old": [Grove, _sign.bind("b0")], "sign_clue": [Creek, _sign.bind("b_fo")], "sign_friend": [Creek, _sign.bind("b_fc")], "sign_code": [Lighthouse, _sign.bind("b2")],
		"book_info": [Creek, _book.bind("info", 0)], "book_hint": [Creek, _book.bind("bulb", 0)], "book_clue": [Creek, _book.bind("clue", 1)], "book_folded": [Creek, _book.bind("folded", 1)], "book_clue2": [Switchworks, _book.bind("clue", 0)],
		"show_scales": [Creek, _show.bind(0)], "show_grove": [Grove, _show.bind(0)], "show_stones": [Grove, _show.bind(1)], "show_mine": [Mine, _show.bind(0)], "show_wall": [Falls, _wall_show], "show_canal": [Floodworks, _show.bind(1)],
		"ask": [Creek, _ask.bind(0)], "ask_mine": [Mine, _ask.bind(0)], "ask_lock": [Lighthouse, _ask.bind(0)],
		"boss": [Creek, _boss.bind(false, "creek", "")], "boss_show": [Creek, _boss.bind(true, "creek", "")], "boss_mole": [Mine, _boss.bind(true, "mine", "")], "boss_mammoth": [Falls, _boss.bind(true, "falls", "")], "boss_moon": [Observatory, _boss.bind(true, "observatory", "")], "boss_puff": [Skyrail, _boss.bind(true, "skyrail", "")], "boss_lamp": [Lighthouse, _boss.bind(true, "lighthouse", "")], "boss_giant": [Giant, _boss.bind(true, "giant", "")],
		"cliff_climber": [Cliff, _cliff_show.bind("orange")], "cliff_helper": [Cliff, _cliff_show.bind("coral")], "friend_turn": [Mine, _friend_turn], "book_toast": [Creek, _book_toast], "stuck": [Creek, _stuck],
		"tool": [Falls, _tool], "left": [Creek, _left],
	})
	return out


func _ready() -> void:
	Settings.keep = false
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var want := Array(a.slice(1))
	var all := moments()
	for n: String in all:
		if not want.is_empty() and not want.any(func(w): return n.match(w + "*")):
			continue
		Settings.lessons = FirstSteps.LESSONS.map(func(l): return l[0])
		Settings.tip_seen = true
		Settings.task_open = true
		Settings.left_handed = false
		lv = all[n][0].new()
		lv.world_seed = 7
		lv.offline = true
		lv.ai = "coral"
		add_child(lv)
		layer = CanvasLayer.new()
		add_child(layer)
		hud = Hud.new(lv)
		layer.add_child(hud)
		hud.controls.ask_pressed.connect(hud.toggle_ask)
		if lv.companion:
			lv.companion._pause = true
		await wait(0.8)
		await all[n][1].call()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
		print("LOOK ", n)
		remove_child(layer)
		layer.queue_free()
		remove_child(lv)
		lv.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func wait(s: float) -> void: await get_tree().create_timer(s).timeout


func put(who: String, x: float, z: float) -> void: lv.players[who].teleport(Vector3(x, lv.terrain.height(x, z) + 0.05, z))


func at_part(who: String, id: String, off: Vector3) -> void: lv.players[who].teleport(lv.parts[id].global_position + off + Vector3(0, 0.05, 0))


func quiet() -> void:
	hud._bubble_left = 0.0
	hud._toast_left = 0.0
	hud.guide.stop()


func _start() -> void:
	put("coral", 4.0, 2.4)
	await wait(1.2)


func _lesson(n: String) -> void:
	Settings.lessons = FirstSteps.LESSONS.map(func(l): return l[0]).filter(func(l): return l != n)
	Settings.tip_seen = n != "help"
	quiet()
	lv.clock = 20.0
	if n == "use":
		at_part("orange", "lever_a", Vector3(-0.2, 0, 1.1))
	await wait(1.75)


func _lever() -> void:
	at_part("orange", "lever_a", Vector3(-0.2, 0, 1.1))
	put("coral", 9.0, 0.3)
	await wait(0.4)
	lv.press_use(true)
	await wait(1.6)
	quiet()
	await wait(0.5)


func _bubble() -> void:
	put("coral", 6.6, 1.8)
	await wait(0.8)
	quiet()
	lv.spoke.emit("coral", "I hold the bridge. You go and find the right weight!")
	await wait(0.9)


func _toast() -> void:
	put("coral", 6.6, 1.8)
	quiet()
	lv.toast.emit("That shape does not fit this plate")
	await wait(0.9)


func _edge() -> void:
	put("coral", 24.0, 2.0)
	await wait(0.6)
	quiet()
	lv.spoke.emit("coral", "Your turn! I wait for you")
	await wait(0.9)


func _sign(id: String) -> void:
	var s: int = lv.parts[id].get_meta("stage")
	lv.stage = s
	at_part("orange", id, Vector3(0.3, 0, 1.6))
	put("coral", lv.parts[id].global_position.x + 3.0, lv.parts[id].global_position.z + 2.6)
	lv.eye.snap()
	await wait(1.2)
	quiet()
	await wait(0.6)


func _at_stage(s: int) -> void:
	lv.stage = s
	for w: String in ["orange", "coral"]:
		lv.players[w].teleport(lv.spawn(s, w))
	if lv is Creek and s == 0:
		lv.set_state("latch", {"filled": "w_latch"})
		lv.set_state("bridge", {"latched": true, "open": true})
		put("orange", 17.0, 1.0)
		put("coral", 19.0, 2.2)
	elif lv is Creek and s == 1:
		put("orange", 30.0, 1.8)
		put("coral", 32.6, 2.8)
	else:
		var m := hud.guide.machine()
		if m and not m is Machines2.StoneField and not m is Machines.Canal:
			put("orange", m.view_at.x - 1.0, m.view_at.z + 3.4)
			put("coral", m.view_at.x + 1.4, m.view_at.z + 3.6)
	lv.eye.snap()
	await wait(0.9)
	quiet()
	await wait(0.4)


func _book(tab: String, s: int) -> void:
	await _at_stage(s)
	for p: Part in lv.parts.values():
		if p is Board and p.only != "" and p.get_meta("stage") == s:
			lv.notes[p.id] = p
	if tab == "folded":
		Settings.task_open = false
	hud.toggle_book()
	hud._note.tab = tab if tab != "folded" else "bulb"
	await wait(0.9)


func _cliff_show(who: String) -> void:
	for w: String in ["orange", "coral"]:
		lv.set_state("tool_" + w, {"taken": true})
	var c := lv as Cliff
	var w := c.section()
	var b := c.balloon()
	b.state = {"stop": 1}
	b.apply({}, true)
	await get_tree().physics_frame
	lv.players[w.cl().helper()].teleport(b.platform().global_position + Vector3(0.3, 0.05, 0.1))
	lv.players[w.climber()].teleport(w.global_position + Vector3(-1.0, 0.05, 1.4))
	lv.active = who
	if lv.companion and lv.ai == who:
		lv.set_ai(lv.other(who))
		lv.companion._pause = true
	lv.eye.snap()
	await wait(1.0)
	quiet()
	hud.show_me()
	await wait(1.6)


## The next move is the friend's.
func _friend_turn() -> void:
	await _at_stage(0)
	var m := hud.guide.machine()
	var l := m.logic()
	var s: Array = m.state.s
	for i in 30: # until only the friend can go on
		var way := l.solve(s)
		if way.is_empty() or l.early(s, way, "orange") < 0:
			break
		s = l.step(s, way[l.early(s, way, "orange")])
	lv.set_state(m.id, {"s": s})
	await wait(0.6)
	quiet()
	hud.show_me()
	await wait(1.8)


func _book_toast() -> void:
	await _book("info", 0)
	lv.toast.emit("That shape does not fit this plate")
	await wait(0.8)


func _stuck() -> void:
	await _start()
	hud._note._open = false
	hud._known[1] = true
	hud._card._stuck = 200.0
	await wait(0.6)


func _strip(n: int) -> void:
	if n == 3:
		lv.skip_to_boss()
		lv.set_state("pack_boss", {"on": true, "wave": 0})
		await wait(0.3)
	else:
		await _at_stage(n)
	hud.toggle_book()
	hud._note.tab = "info"
	await wait(0.6)


func _show(s: int) -> void:
	await _at_stage(s)
	hud.show_me()
	await wait(2.2)


func _wall_show() -> void:
	for w: String in ["orange", "coral"]:
		lv.set_state("tool_" + w, {"taken": true})
	var c: Crag = lv.parts.wall_a
	var l := c.pitch(0)
	var q: Array = l.start()
	for mv: int in l.solve(q).slice(0, 5):
		q = l.step(q, mv)
	for w: String in ["orange", "coral"]:
		lv.players[w].teleport(c.to_global(c.spot(0, q[c.idx(w)])))
	c.state = {"on": [true, true], "round": 0, "s": q, "won": 0, "m": -1, "c": 0}
	c.apply({}, true)
	await wait(1.0)
	quiet()
	hud.show_me()
	await wait(2.0)


func _ask(s: int) -> void:
	await _at_stage(s)
	hud.toggle_ask()
	await wait(0.8)


## The first moment of a fight from tools/boss_rules, or the one with this name.
func _boss(show: bool, world: String, scene: String) -> void:
	var own: Dictionary = (load("res://tools/boss_rules/%s.gd" % world) as GDScript).get_script_constant_map()
	var s: Array = own.SCENES[scene if scene != "" else own.SCENES.keys()[1]]
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true, "wave": 0})
	lv.set_state("boss", {"mode": own.get("READY", "still"), "since": lv.clock})
	lv.players.orange.teleport(s[1] + Vector3(0, 0.05, 0))
	lv.players.coral.teleport(s[2] + Vector3(0, 0.05, 0))
	await wait(0.1)
	var st := {"since": lv.clock}
	for k: String in s[0]:
		if not k.begins_with("_"):
			st[k] = lv.clock + float(s[0][k]) if s[0][k] is String and (s[0][k] as String).begins_with("+") else s[0][k]
	lv.set_state("boss", st)
	await wait(0.9)
	quiet()
	if show:
		hud.show_me()
	await wait(1.1)


func _tool() -> void:
	for w: String in ["orange", "coral"]:
		lv.set_state("tool_" + w, {"taken": true})
	await _at_stage(1)
	at_part("orange", "puzzle_9", Vector3(0, 0, 0))
	await wait(0.8)
	quiet()
	await wait(0.4)


func _left() -> void:
	Settings.left_handed = true
	await _start()
