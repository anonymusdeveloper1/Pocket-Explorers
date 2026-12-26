extends Control
## All sentences of the phrase book with their pictures, to look at: pages with 52 of them.
## godot --path . --resolution 1600x1200 res://tools/phrase_view.tscn -- <folder> [first rule] [last rule]
## At least 1600 x 1030 points of the screen have to be free.

## From this sentence on the sentences belong to this world.
const WORLDS := {"Hold the bridge lever": "Creek", "Sort the crates onto plates 1 to 5": "Switchworks", "Open the lock: set the symbols in order": "Lighthouse", "Get both of you across the canals": "Floodworks", "Join the track from START to END": "Skyrail", "Cross on the stones that hold": "Grove", "Program the golem to reach green": "Mine", "Draw the stars in one line": "Observatory", "Drive the wolves away": "Cliff", "Raise your shield above your friend": "Falls", "Hook rings, or pull your friend": "Clockwork", "Open leaves for your friend": "ElderTree", "Send the light to the crystals": "Giant", "Hi! I do my part by myself and wait when it is your turn": "Cliff"}
var _page := 0
var _rows: Array = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var from := int(a[1]) if a.size() > 1 else 0
	var to := int(a[2]) if a.size() > 2 else Phrases.RULES.size()
	var lv: Level = Creek.new()
	for i in Phrases.RULES.size():
		var r: Array = Phrases.RULES[i]
		if WORLDS.has(r[0]):
			for c: Dictionary in ProjectSettings.get_global_class_list():
				if c.class == WORLDS[r[0]]:
					lv = load(c.path).new()
		if i >= from and i < to:
			var said := sample(r[0], "{n" in r[1])
			_rows.append([Phrases.pictures(said, lv, "orange"), said, i])
	for p in ceili(_rows.size() / 52.0):
		_page = p
		queue_redraw()
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/phrases_%02d.jpg" % [a[0], p], 0.9)
	print("VIEW %d sentences" % _rows.size())
	get_tree().quit()


## A sentence that fits this rule, with names and numbers in it.
static func sample(p: String, counts := false) -> String:
	var said := p.get_slice("|", 1) if "|" in p else p
	for q: String in (["A", "B"] if "?" in said and said.length() < 12 else []):
		var i := said.find("?")
		if i >= 0:
			said = said.left(i) + q + said.substr(i + 1)
	for q: String in (["B"] if "lamp *" in said and not "says" in said and not "Tell" in said else (["Coral", "B"] if "lamp *" in said else (["2", "5", "7"] if counts else ["Coral", "Orange", "5"]))):
		var i := said.find("*")
		if i >= 0:
			said = said.left(i) + q + said.substr(i + 1)
	return said


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.23, 0.27))
	for k in 52:
		var i := _page * 52 + k
		if i >= _rows.size():
			return
		var at := Vector2(16 + (k / 13) * 396, 6 + (k % 13) * 79)
		PicRow.paint(self, _rows[i][0], at + Vector2(0, 28), 52.0)
		draw_string(UI.body_font(), at + Vector2(0, 70), "%d  %s" % [_rows[i][2], _rows[i][1]], HORIZONTAL_ALIGNMENT_LEFT, 385, 14, UI.CREAM)
