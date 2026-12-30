class_name Icons
## All small pictures of the menus, buttons and hints, by name. Symbols are drawn (assets/ui/icons/*.svg), things
## and heads are photographed from the game itself (assets/ui/things/*.webp, made by tools/things.sh).

static var _tex := {}
static var in_game := false ## then nothing waits for a file, see _soon
static var _coming := {} ## name -> [its file, and who wants to draw it]: they are being loaded in the background


static func tex(n: String) -> Texture2D: return _pic(Cast.picture(n))


static func _pic(n: String) -> Texture2D:
	if not _tex.has(n):
		var t: Texture2D = null
		if _coming.has(n):
			t = ResourceLoader.load_threaded_get(_coming[n][0])
		elif _file(n) != "":
			t = load(_file(n))
		elif OS.is_debug_build():
			push_warning("NO PICTURE " + n)
		_tex[n] = t
	return _tex[n]


static func has(n: String) -> bool:
	return tex(n) != null


static func _file(n: String) -> String:
	for p: String in ["res://assets/ui/icons/%s.svg" % n, "res://assets/ui/things/%s.webp" % n]:
		if ResourceLoader.exists(p):
			return p
	return ""


## While a game runs, a picture that is needed for the first time comes a moment later, and who wants it draws again then.
## Loading it at once would hold up the whole game for some milliseconds, and the camera would jerk.
static func _soon(on: CanvasItem, n: String) -> Texture2D:
	n = Cast.picture(n)
	if not in_game or _tex.has(n) or _file(n) == "" or DisplayServer.get_name() == "headless": # there two threads can't make pictures at once
		return _pic(n)
	if not _coming.has(n):
		if ResourceLoader.load_threaded_request(_file(n)) != OK:
			return _pic(n)
		if _coming.is_empty():
			(Engine.get_main_loop() as SceneTree).process_frame.connect(_arrive, CONNECT_ONE_SHOT)
		_coming[n] = [_file(n)]
	if not on in _coming[n]:
		_coming[n].append(on)
	return null


static func _arrive() -> void:
	for n: String in _coming.keys():
		if not _tex.has(n) and ResourceLoader.load_threaded_get_status(_coming[n][0]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_pic(n)
		for q: Variant in _coming[n].slice(1):
			if is_instance_valid(q):
				q.queue_redraw()
		_coming.erase(n)
	if not _coming.is_empty():
		(Engine.get_main_loop() as SceneTree).process_frame.connect(_arrive, CONNECT_ONE_SHOT)


## Draws it with its middle at c, `size` wide at most.
static func draw(on: CanvasItem, n: String, c: Vector2, size: float, tint := Color.WHITE) -> void:
	var t := _soon(on, n)
	if t:
		var s := t.get_size() * (size / maxf(t.get_width(), t.get_height()))
		on.draw_texture_rect(t, Rect2(c - s * 0.5, s), false, tint)


static func rect(n: String, size: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(n)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
