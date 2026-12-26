extends SceneTree
## All symbols on one sheet, at 128, 64 and 36 pixels, on paper and on navy, to judge them.
## godot --headless --path . --script res://tools/icon_sheet.gd -- <out.png> [columns] [names...]
## Reads the SVG files directly, so nothing has to be imported first.

const DIR := "res://assets/ui/icons/"
const GROUNDS := [Color("fff0c9"), Color("123b45")]
const CELL := Vector2i(280, 172)


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var cols := int(a[1]) if a.size() > 1 else 6
	var names: Array = a.slice(2)
	if names.is_empty():
		for f in DirAccess.get_files_at(DIR):
			if f.ends_with(".svg"):
				names.append(f.trim_suffix(".svg"))
	var rows := ceili(names.size() / float(cols))
	var sheet := Image.create(CELL.x * cols, CELL.y * rows, false, Image.FORMAT_RGBA8)
	for i in names.size():
		var o := Vector2i(i % cols, i / cols) * CELL
		var full := Image.new()
		if full.load_svg_from_string(FileAccess.get_file_as_string(DIR + names[i] + ".svg"), 1.25) != OK:
			print("BAD ", names[i])
			continue
		full.convert(Image.FORMAT_RGBA8)
		for k in full.get_width():
			if maxf(maxf(full.get_pixel(k, 0).a, full.get_pixel(k, full.get_height() - 1).a), maxf(full.get_pixel(0, k).a, full.get_pixel(full.get_width() - 1, k).a)) > 0.05:
				print("CUT OFF AT THE EDGE ", names[i])
				break
		full.generate_mipmaps()
		# as big as it can be on the left half, 64 and 36 on the right, the two grounds side by side
		sheet.fill_rect(Rect2i(o, Vector2i(CELL.x / 2, CELL.y)), GROUNDS[0])
		sheet.fill_rect(Rect2i(o + Vector2i(CELL.x / 2, 0), Vector2i(CELL.x / 2, CELL.y)), GROUNDS[1])
		sheet.fill_rect(Rect2i(o, Vector2i(CELL.x, 1)), Color(0.5, 0.4, 0.3))
		for g in 2:
			var at := o + Vector2i(g * CELL.x / 2, 0)
			for s: Array in [[96, Vector2i(4, 4)], [64, Vector2i(4, 104)], [36, Vector2i(90, 118)]] if g == 0 else [[96, Vector2i(38, 4)], [64, Vector2i(70, 104)], [36, Vector2i(14, 118)]]:
				var small: Image = full.duplicate()
				small.resize(s[0], s[0], Image.INTERPOLATE_TRILINEAR)
				small.clear_mipmaps()
				sheet.blend_rect(small, Rect2i(0, 0, s[0], s[0]), at + s[1])
	sheet.save_png(a[0])
	print("SHEET ", names.size(), " ", sheet.get_size())
	quit()
