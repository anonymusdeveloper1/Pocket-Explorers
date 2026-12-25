extends Node3D
## All twelve bosses one after the other, each in the colours of its world, for a video.
## godot --path . --write-movie x.avi --fixed-fps 60 --resolution 1280x720 res://tools/boss_parade.tscn [-- --only ursa]

## name, world, how you beat it, mood, ground, what stands about, then the rows:
## [pose, seconds, metres per second ahead, what happens at its start]
const SHOW := [
	["mossback", "Mossback", "Creek Crossing", "Call him onto the plate, lock it, and tip him over", "day", Color(0.44, 0.66, 0.34), "tree", 1.4,
		[["walk", 1.5, 1.3], ["windup", 0.8, 0.0, "growl"], ["run", 0.75, 5.2, "gallop"], ["brake", 0.5, 1.2, "wave"], ["caught", 0.6, 0.0], ["lifted", 0.9, 0.0]]],
	["switchclaw", "Switchclaw", "Switchworks", "Pass the current from lever to lever, never let go too early", "day", Color(0.56, 0.44, 0.34), "crate", 1.0,
		[["walk", 1.4, 2.4, "side"], ["slam_up", 0.7, 0.0, "charge"], ["slam", 0.28, 0.0, "wave"], ["stuck", 0.6, 0.0], ["rise", 0.6, 0.0, "zap"], ["shock", 0.5, 0.0, "hit"], ["off", 1.0, 0.0]]],
	["lanterna", "Lanterna", "Lighthouse Cove", "Bounce her own light from mirror to mirror, back into her lamp", "day", Color(0.86, 0.76, 0.54), "rock", 0.8,
		[["creep", 1.2, 0.9], ["wind_1", 0.8, 0.0, "charge"], ["throw_1", 0.45, 0.0, "whoosh"], ["dazzled", 0.6, 0.0], ["hit", 0.6, 0.0, "hit"], ["slump", 0.7, 0.0], ["sleep", 1.0, 0.0, "sleep"]]],
	["valvejaw", "Valvejaw", "Floodworks", "Shut both lock doors together, then pump in turns", "day", Color(0.50, 0.58, 0.62), "rock", 1.1,
		[["swim", 1.5, 3.0], ["coil", 0.6, 0.0, "growl"], ["snap", 0.32, 1.5, "whoosh"], ["hang", 0.6, 0.0, "wave"], ["stranded", 0.8, 0.0], ["rolled", 1.2, 0.0]]],
	["captain_puff", "Captain Puff", "Skyrail", "Right track, right moment: his own parcels ring the bell", "day", Color(0.46, 0.68, 0.36), "crate", 0.0,
		[["fly", 1.3, 1.8], ["breath", 0.9, 0.0], ["drop", 0.45, 0.0, "whoosh"], ["puffed", 0.9, 0.0, "charge"], ["slip_l", 0.7, 0.0], ["hit", 0.7, 0.0, "hit"], ["leak", 0.7, 0.0]]],
	["shroomshell", "Shroomshell", "Glow Grove", "Hop so she stares at you, while your friend turns the rings", "dusk", Color(0.24, 0.36, 0.40), "tree", 1.1,
		[["crawl", 1.6, 1.0], ["spit_wind", 0.8, 0.0], ["spit", 0.4, 0.0, "whoosh"], ["tuck", 0.6, 0.0, "charge"], ["slam", 0.4, 0.0, "wave"], ["yawn", 0.9, 0.0], ["tipped", 1.3, 0.0]]],
	["digmore", "Digmore", "Crystal Mine", "You know his row, your friend his column: cross two beams", "cave", Color(0.36, 0.32, 0.46), "rock", 0.9,
		[["burst", 0.6, 0.0, "wave"], ["growl", 0.6, 0.0, "growl"], ["windup", 0.8, 0.0, "charge"], ["strike", 0.35, 0.0, "wave"], ["blinded", 0.8, 0.0], ["dizzy", 1.0, 0.0, "hit"], ["yawn", 0.9, 0.0]]],
	["ursa", "Ursa", "Star Observatory", "Draw one star picture with two lines, both at the same time", "night", Color(0.62, 0.72, 0.90), "tree", 1.2,
		[["walk", 1.4, 1.7], ["rear", 1.0, 0.0, "roar"], ["stamp", 0.45, 0.0, "wave"], ["scrape", 0.6, 0.0, "growl"], ["run", 0.7, 6.0, "gallop"], ["caught", 1.0, 0.0, "hit"]]],
	["tundro", "Tundro", "Frozen Falls", "Freeze the puddles, call him, and let him slip", "ice", Color(0.84, 0.92, 0.98), "rock", 1.5,
		[["walk", 1.5, 1.7], ["breathe_in", 0.8, 0.0], ["blow", 0.5, 0.0, "whoosh"], ["scrape", 0.6, 0.0, "growl"], ["run", 0.65, 6.0, "gallop"], ["slip", 0.7, 2.5, "wave"], ["dizzy", 1.0, 0.0]]],
	["ticktock", "Ticktock", "Clockwork Tower", "Slide the weights into his lane, then hold his key", "clock", Color(0.50, 0.38, 0.28), "crate", 1.0,
		[["walk", 1.4, 1.7], ["windup", 0.7, 0.0, "charge"], ["run", 0.6, 6.0], ["rammed", 0.3, 0.0, "wave"], ["stuck", 0.8, 0.0], ["jolt", 0.4, 0.0, "hit"], ["slow", 0.6, 0.0], ["sleep", 0.9, 0.0, "sleep"]]],
	["king_nutkin", "King Nutkin", "Elder Tree", "Catch his nuts with the shield and bat them at the crown", "forest", Color(0.42, 0.62, 0.30), "tree", 0.9,
		[["walk", 0.8, 1.8], ["squat", 0.4, 0.0], ["leap", 0.45, 3.4, "hop"], ["land", 0.4, 0.0, "wave"], ["proud", 0.7, 0.0], ["aim", 0.7, 0.0], ["throw", 0.4, 0.0, "whoosh"], ["crown_hit", 0.6, 0.0, "hit"], ["bow", 1.1, 0.0]]],
	["grum", "Grum", "Sleeping Giant", "Light lifts stone steps: hop up and hook the golden sun", "sunset", Color(0.52, 0.56, 0.46), "rock", 1.8,
		[["heap", 0.7, 0.0], ["wake", 1.0, 0.0, "wake"], ["fist_up_r", 0.9, 0.0, "charge"], ["blow_r", 0.4, 0.0, "wave"], ["held_r", 0.6, 0.0], ["pulled", 0.6, 0.0, "hit"], ["look_down", 0.7, 0.0], ["yawn", 1.0, 0.0]]],
]

const YAW := {"shroomshell": 1.15, "valvejaw": 0.95, "tundro": 0.80, "ursa": 0.75, "mossback": 0.70, "ticktock": 0.65} ## who looks best from the side

var rig: BossRig
var stage: Node3D
var cam := Camera3D.new()
var at := Vector3.ZERO
var yaw := 0.0
var up := 0.0
var shaking := 0.0
var fade := ColorRect.new()
var words: Array[Label] = []
var _t := 0.0


func _ready() -> void:
	add_child(cam)
	cam.fov = 40
	var layer := CanvasLayer.new()
	add_child(layer)
	for q: Array in [[58, 528, UI.GOLD, UI.title_font()], [28, 598, UI.CREAM, UI.title_font()], [31, 638, UI.CREAM, UI.body_font()]]:
		var l := Label.new()
		l.add_theme_font_override("font", q[3])
		l.add_theme_font_size_override("font_size", q[0])
		l.add_theme_color_override("font_color", q[2])
		l.add_theme_color_override("font_outline_color", Color(0.06, 0.12, 0.16))
		l.add_theme_constant_override("outline_size", 14)
		l.position = Vector2(48, q[1])
		layer.add_child(l)
		words.append(l)
	fade.color = Color(0.05, 0.10, 0.13)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fade)
	StormFx.prepare()
	Sfx.place("cliff")
	var a := OS.get_cmdline_user_args()
	var only := a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray()
	for s: Array in SHOW:
		if only.is_empty() or s[0] in only:
			await _one(s)
	get_tree().quit()


func _one(s: Array) -> void:
	if stage:
		stage.queue_free()
		await get_tree().process_frame
	stage = Node3D.new()
	add_child(stage)
	Atmosphere.add(stage, Vector3(-48, 32, 0), s[4])
	var ground: Color = s[5]
	var b := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(s[0])
	for x in range(-12, 13):
		for z in range(-9, 8):
			var far := Vector2(x * 1.4, z * 1.6).length()
			if far < 16.5 + rng.randf() * 1.5:
				b.append([Vector3(x * 1.5, -0.5 - (0.04 if (x + z) % 2 else 0.0), z * 1.5), Vector3(1.5, 1.0, 1.5), ground.darkened(rng.randf() * 0.10 + 0.05 * ((x + z) % 2))])
	stage.add_child(Vox.node(b, 0.03))
	for i in 15: # behind it, never in the way
		var m: Mesh = Props.tree_mesh(i % 3) if s[6] == "tree" else (Props.rock_mesh(i % 2) if s[6] == "rock" or i % 2 else null)
		var n: Node3D = MeshInstance3D.new() if m else Props.crate(1.3 + rng.randf() * 0.6)
		if m:
			(n as MeshInstance3D).mesh = m
		n.position = Vector3(-15.0 + i * 2.1 + rng.randf_range(-0.6, 0.6), 0, -8.5 - rng.randf() * 3.5 + absf(i - 7) * 0.45)
		n.rotation.y = rng.randf() * TAU
		n.scale = Vector3.ONE * rng.randf_range(0.9, 1.4)
		stage.add_child(n)
	for who: String in ["orange", "coral"]: # so one sees how big it is
		var av := Avatar.create(who)
		stage.add_child(av)
		av.position = Vector3(4.6 + (1.2 if who == "coral" else 0.0), 0, 2.3 + (0.7 if who == "coral" else 0.0))
		av.rotation.y = -1.15
		av.play("idle")
	rig = (load("res://scripts/bosses/%s_rig.gd" % s[0]) as GDScript).new()
	stage.add_child(rig)
	var heavy: float = s[7]
	rig.on_step = func(_n: int, p: Vector3, k: float):
		Fx.dust(stage, p, int(2 + k * 5))
		Sfx.play("step_stone" if heavy < 1.05 else "stone_hit", 0.85 if heavy < 1.05 else 0.62, -14.0 + heavy * 5.0, p)
	words[0].text = s[1]
	words[1].text = s[2]
	words[2].text = s[3]
	var rows: Array = s[8]
	var side: bool = rows[0].size() > 3 and rows[0][3] == "side"
	yaw = float(YAW.get(s[0], 0.45)) if not side else 0.12
	var way := Vector3(sin(yaw), 0, cos(yaw)) if not side else Vector3.RIGHT
	var ahead := 0.0
	for r: Array in rows:
		ahead += r[1] * r[2]
	at = -way * ahead * 0.80 + Vector3(-0.3, 0, -0.4)
	up = 1.5 if s[0] == "captain_puff" else 0.0
	_t = 0.0
	rig.place(at + Vector3(0, up, 0), yaw, rows[0][0])
	rig.gaze = Vector3(4.8, 1.2, 2.6)
	get_tree().create_tween().tween_property(fade, "color:a", 0.0, 0.25)
	for i in rows.size():
		var r: Array = rows[i]
		var what: String = r[3] if r.size() > 3 else ""
		if rig is WalkerRig:
			(rig as WalkerRig).gallop = what == "gallop"
		_event(what, heavy)
		if i == rows.size() - 1:
			get_tree().create_tween().tween_property(fade, "color:a", 1.0, 0.25).set_delay(maxf(r[1] - 0.25, 0.05))
		var t := 0.0
		while t < r[1]:
			var d := get_process_delta_time()
			t += d
			_t += d
			at += way * r[2] * d
			var hop := sin(PI * minf(t / r[1], 1.0)) * 1.7 if what == "hop" else 0.0
			rig.charge = clampf(t / r[1], 0.0, 1.0) if what == "charge" else move_toward(rig.charge, 0.0, d * 3.0)
			rig.asleep = move_toward(rig.asleep, 1.0 if what == "sleep" else 0.0, d * 1.6)
			rig.step(d, at + Vector3(0, up + hop, 0), yaw, r[0], 1.0 if r[1] > 0.5 else 1.8)
			_camera(d)
			await get_tree().process_frame


func _camera(d: float) -> void:
	shaking = maxf(shaking - d * 1.4, 0.0)
	var a := 0.10 + sin(_t * 0.28) * 0.16
	var to := Vector3(at.x * 0.60 + 0.9, 1.65 + up * 0.7, at.z * 0.5)
	cam.position = to + Vector3(sin(a) * 9.8, 2.5, cos(a) * 9.8) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shaking * 0.12
	cam.look_at(to)


func _event(what: String, heavy: float) -> void:
	var p := at + Vector3(0, 0.05, 0)
	match what:
		"wave":
			StormFx.wave(stage, p, 4.0, 0.8, [Color(0.75, 0.70, 0.62), Color(0.62, 0.58, 0.52)])
			StormFx.debris(stage, p, 22, 7.5)
			StormFx.cracks(stage, p, 2.4, Color(1.6, 0.9, 0.3), Color(0.22, 0.20, 0.22))
			rig.thump(1.0)
			shaking = 1.0
			Sfx.play("eagle_slam", 0.9, 2.0, p)
		"hit":
			rig.hit(1.1)
			StormFx.burst(stage, rig.gold_at(), [StormFx.GOLD, Color(2.0, 1.9, 1.4), Color(1.6, 0.9, 0.25)], 30, 3.4, 0.17)
			Sfx.play("crown_hit", 1.0, 0.0, p)
			shaking = 0.6
		"growl":
			Sfx.play("growl", 0.95 - heavy * 0.2, 4.0, p)
		"roar":
			Sfx.play("roar", 0.85, 4.0, p)
		"wake":
			Sfx.play("giant_wake", 1.0, 3.0, p)
		"charge":
			Sfx.play("charge", 1.1, -2.0, p)
		"zap":
			Sfx.play("zap", 0.9, 0.0, p)
			for i in 3:
				StormFx.bolt(stage, rig.gold_at(), p + Vector3(randf_range(-2.4, 2.4), 0, randf_range(-1, 2)), 0.07, 1, 3)
		"whoosh", "hop":
			Sfx.play("whoosh", 0.8, 2.0, p)
