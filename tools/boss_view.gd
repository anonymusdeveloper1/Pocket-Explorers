extends Node3D
## A stage to look at a boss without a level: it walks, turns, and takes all its poses.
## godot --path . --write-movie x.avi --fixed-fps 30 --resolution 1280x720 res://tools/boss_view.tscn -- --boss ursa
## or: -- --boss ursa --shots <folder>   pictures of every pose, several to a sheet

var rig: BossRig
var name_ := "ursa"
var shots := ""
var at := Vector3.ZERO
var yaw := 0.0
var cam := Camera3D.new()
var label := Label.new()
var steps := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	name_ = a[a.find("--boss") + 1] if a.has("--boss") else name_
	shots = a[a.find("--shots") + 1] if a.has("--shots") else ""
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.80, 0.95)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.72, 0.80, 0.95)
	env.environment.ambient_light_energy = 0.75
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.65, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var b := []
	for x in range(-8, 9):
		for z in range(-6, 7):
			b.append([Vector3(x * 1.5, -0.25, z * 1.5), Vector3(1.48, 0.5, 1.48), Color(0.46, 0.66, 0.36).darkened(0.10 * ((x + z) % 2))])
	add_child(Vox.node(b, 0.02))
	var man := Vox.node([[Vector3(0, 0.85, 0), Vector3(0.5, 1.7, 0.4), Color(1.0, 0.55, 0.15)]], 0.05) # as tall as an explorer
	man.position = Vector3(4.2, 0, 1.6)
	add_child(man)
	add_child(cam)
	cam.fov = 45
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(label)
	label.position = Vector2(20, 14)
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color.BLACK)
	rig = (load("res://scripts/bosses/%s_rig.gd" % name_) as GDScript).new()
	add_child(rig)
	rig.on_step = func(_n: int, p: Vector3, k: float):
		steps += 1
		Fx.dust(self, p, int(3 + k * 5))
	_look_from(Vector3(5.5, 4.2, 9.5))
	await get_tree().process_frame
	if shots != "":
		await _pictures()
	else:
		await _show()
	print("STEPS ", steps)
	get_tree().quit()


func _look_from(p: Vector3) -> void:
	cam.position = p
	cam.look_at(Vector3(0, 1.5, 0))


func run(seconds: float, pose: String, v := Vector3.ZERO, to_yaw := INF, quick := 1.0) -> void:
	label.text = "%s: %s" % [name_, pose]
	var t := 0.0
	while t < seconds:
		var d := get_process_delta_time()
		t += d
		at += v * d
		if to_yaw != INF:
			yaw = to_yaw
		elif v != Vector3.ZERO:
			yaw = lerp_angle(yaw, atan2(v.x, v.z), 1.0 - exp(-4.0 * d))
		rig.step(d, at, yaw, pose, quick)
		await get_tree().process_frame


func _show() -> void:
	at = Vector3(-5, 0, -1)
	yaw = PI * 0.5
	rig.place(at, yaw, "stand")
	for r: Array in rig.get_meta("show", [["walk", 3.0, 1.7], ["stand", 0.6, 0.0]]): # pose, seconds, metres per second, gallop
		if rig is WalkerRig:
			(rig as WalkerRig).gallop = r.size() > 3
		await run(r[1], r[0], Vector3(sin(yaw), 0, cos(yaw)) * r[2])
	if OS.get_cmdline_user_args().has("--walk"):
		return
	at = Vector3.ZERO
	rig.place(at, 0.35, "stand")
	for pose: String in rig.poses:
		await run(1.3, pose, Vector3.ZERO, 0.35)


## Every pose from the front and from the side, on one sheet each.
func _pictures() -> void:
	var list: Array = rig.poses.keys()
	for k in 2:
		_look_from(Vector3(3.2, 3.4, 9.4) if k == 0 else Vector3(-9.6, 2.6, 1.0))
		var sheet: Image = null
		for i in list.size():
			rig.place(Vector3.ZERO, 0.0, "stand")
			await run(1.1, list[i], Vector3.ZERO, 0.0, 1.6)
			var im := get_viewport().get_texture().get_image()
			im.resize(480, 270)
			im.convert(Image.FORMAT_RGB8)
			if sheet == null:
				sheet = Image.create(4 * 480, int(ceil(list.size() / 4.0)) * 270, false, Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, 480, 270), Vector2i(i % 4 * 480, i / 4 * 270))
		sheet.save_jpg("%s/%s_%d.jpg" % [shots, name_, k], 0.9)
