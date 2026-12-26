extends Node
## All pieces of the interface on one screen, to judge them: buttons in every state, tags, switches, a board.
## godot --path . --resolution 1280x720 res://tools/kit_view.tscn -- <out.png>


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ground := TextureRect.new()
	ground.texture = load("res://assets/ui/photos/creek_1.webp")
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var y := 14.0
	var kinds := ["gold", "teal", "paper", "red", "navy", "wood", "green"]
	var words := ["SELECT", "CHALLENGES", "CAMP", "LEAVE", "WAIT", "BACK", "READY"]
	var pics := ["point", "map", "camp", "cross", "wait", "back", "check"]
	for i in kinds.size():
		for k in 3:
			var b := UI.button(words[i], kinds[i], 23, Vector2(196, 66), pics[i])
			b.go = i == 1
			b.position = Vector2(14 + k * 206, y)
			root.add_child(b)
			if k == 1:
				press(b)
			b.disabled = k == 2
		y += 74.0
	var x := 14.0
	for d in 5:
		var b := UI.button(str(d + 1), "paper", 28, Vector2(72, 64))
		b.position = Vector2(x, y)
		root.add_child(b)
		x += 80.0
	var del := UI.button("", "red", 24, Vector2(72, 64), "backspace")
	del.position = Vector2(x, y)
	root.add_child(del)
	var gear := UI.button("", "wood", 24, Vector2(76, 78), "gear")
	gear.position = Vector2(x + 84, y - 8)
	root.add_child(gear)
	var chips := HBoxContainer.new()
	chips.position = Vector2(14, 612)
	for c: Array in [["YOU", "green", ""], ["FRIEND", "paper", ""], ["AI", "teal", "ai_head"], ["10-15", "navy", "clock"], ["3", "gold", "stages"], ["", "glass", "bow"], ["NO", "red", "cross"], ["off", "grey", ""]]:
		chips.add_child(UI.chip(c[0], c[1], c[2]))
	root.add_child(chips)
	var sign_ := UI.plate("wood", Vector4(40, 6, 40, 14))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(Icons.rect("radio", 64))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -8)
	v.add_child(UI.label("ROOM CODE", 15, UI.CREAM, true))
	v.add_child(UI.label("482719", 40, Color.WHITE, true))
	h.add_child(v)
	sign_.add_child(h)
	sign_.position = Vector2(640, 12)
	root.add_child(sign_)
	var count := UI.plate("navy", Vector4(18, 6, 18, 14), false)
	var ch := HBoxContainer.new()
	ch.add_child(Icons.rect("orange_head", 46))
	ch.add_child(Icons.rect("coral_head", 46))
	ch.add_child(UI.label("2 / 2", 26, UI.CREAM, true))
	count.add_child(ch)
	count.position = Vector2(1030, 12)
	root.add_child(count)
	var bd := UI.board("PAUSED", 560, func(): pass, "pause")
	bd[0].position = Vector2(670, 118)
	root.add_child(bd[0])
	(bd[1] as VBoxContainer).add_child(UI.steps(["phone", "radio", "phones"], 64))
	for on: bool in [true, false]:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 16)
		r.add_child(Icons.rect("sound" if on else "music", 48))
		r.add_child(KitBar.new(0.625 if on else 0.25))
		r.add_child(UI.toggle(on))
		bd[1].add_child(r)
	var t := HBoxContainer.new()
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_theme_constant_override("separation", 10)
	for q: Array in [["lifebuoy", "HELP", "paper"], ["replay", "RESTART", "gold"], ["gear", "SETTINGS", "paper"], ["camp", "CAMP", "paper"]]:
		t.add_child(UI.tile(q[0], q[1], q[2], Vector2(116, 126), 16))
	bd[1].add_child(t)
	var ticks := HBoxContainer.new()
	ticks.alignment = BoxContainer.ALIGNMENT_CENTER
	for on: bool in [true, true, false]:
		ticks.add_child(UI.check_tile(on, 50))
	bd[1].add_child(ticks)
	var ph := UI.photo(load("res://assets/ui/photos/creek_4.webp"), Vector2(150, 84), 14.0)
	ph.position = Vector2(560, 612)
	root.add_child(ph)
	var p := UI.panel(Color(0.06, 0.20, 0.24, 0.92), Color(0.27, 0.14, 0.11), 14, 0, 3)
	p.add_child(UI.label("a plain panel", 20, UI.CREAM))
	p.position = Vector2(450, 540)
	root.add_child(p)
	var cr := Control.new()
	cr.draw.connect(func(): UI.cross(cr, Vector2(20, 20), 17, Color(0.13, 0.36, 0.41), UI.CREAM))
	cr.position = Vector2(590, 548)
	root.add_child(cr)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()


## Keeps a button pressed for the picture.
func press(b: Button) -> void:
	b.toggle_mode = true
	b.button_pressed = true
