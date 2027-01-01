extends Node
## How the distance looks: turned as far to the left as a finger can, ahead, and as far to the right, one row for each stage.
## godot --path . --resolution 1280x720 res://tools/horizon_view.tscn -- <world|camp|tutorial> <path and name> [tilt]
## tilt: -0.30 is as flat as a finger can push the camera, then one sees the most. Saves every picture and one sheet of all.
const YAWS := [1.45, 0.0, -1.45]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var tile := Vector2i(640, 360)
	var sheet := Image.create(tile.x * 3, tile.y * 3, false, Image.FORMAT_RGB8)
	var tilt := float(a[2]) if a.size() > 2 else -0.30
	if a[0] == "camp":
		var c := Camp.new()
		add_child(c)
		for i in 2:
			c.show_view(["home", "lobby"][i])
			await get_tree().create_timer(1.8).timeout
			_take(sheet, tile, Vector2i(i, 0), a[1] + "_%d.png" % i)
	else:
		var lv: Level = {"cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "creek": Creek, "grove": Grove, "mine": Mine, "observatory": Observatory, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "tutorial": Tutorial}[a[0]].new()
		lv.world_seed = 3
		lv.offline = true
		add_child(lv)
		lv.active = "orange"
		await get_tree().process_frame
		for s in 3:
			lv.stage = s
			for who: String in ["orange", "coral"]:
				lv.players[who].teleport(lv.spawn(s, who) + Vector3(2.0, 0.05, 0))
			for i in 3:
				lv.cam_yaw = YAWS[i]
				lv.cam_tilt = tilt
				await get_tree().create_timer(0.12).timeout
				lv.eye.snap()
				await get_tree().create_timer(0.1).timeout
				_take(sheet, tile, Vector2i(i, s), a[1] + "_%d%d.png" % [s, i])
	sheet.save_png(a[1] + "_sheet.png")
	print("SHOT ", a[0], " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


func _take(sheet: Image, tile: Vector2i, at: Vector2i, path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	img.convert(Image.FORMAT_RGB8)
	img.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(img, Rect2i(Vector2i.ZERO, tile), at * tile)
