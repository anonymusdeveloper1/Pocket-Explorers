class_name HowTool
extends Node
## Takes the pictures for "How it works": a real moment of a puzzle, seen from close by, with a few marks drawn into it.
## godot --path . res://tools/how.tscn -- <out folder> <world> [1_2 3 ...]     (stage_picture, or a whole stage)
## Run it with tools/how.sh, which also shows all strips of a world on one sheet.
##
## Each world has a file tools/how/<world>.gd with one function per picture: `s1_2` is the second picture of stage 1, stage
## 4 is the boss, 5 are the animals of Eagle Cliff. Each picture begins with a fresh level. The function puts everything in place with the helpers below, says
## where the camera stands, and draws the marks. The words under the pictures are in scripts/ui/how.gd.

const SIZE := Vector2(480, 320) ## of the finished picture; marks are measured in this too
const FINE := 3 ## so many times larger while it is made
const GOOD := Color(0.24, 0.85, 0.52)
const BAD := Color(0.96, 0.30, 0.24)
const GOLD := Color(1.0, 0.76, 0.18)
const ORANGE := Color(1.0, 0.55, 0.10)
const CORAL := Color(0.97, 0.40, 0.36)
const WHITE := Color(1.0, 0.97, 0.87)
var make := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant}

var lv: Level
var o: Player ## Orange
var c: Player ## Coral
var world := ""
var seed_ := 7
var _view: SubViewport
var _paper: Control
var _marks: Array[Callable] = []
var _cam: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	world = a[1]
	AudioServer.set_bus_mute(0, true)
	_view = SubViewport.new()
	_view.size = Vector2i(SIZE) * FINE
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var layer := CanvasLayer.new()
	layer.scale = Vector2.ONE * FINE
	_view.add_child(layer)
	_paper = Control.new()
	_paper.size = SIZE
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_paper.draw.connect(func():
		for m in _marks:
			m.call())
	layer.add_child(_paper)
	var moments: RefCounted = load("res://tools/how/%s.gd" % world).new()
	for stage in range(1, 6):
		for n in range(1, 6):
			var key := "%d_%d" % [stage, n]
			if not moments.has_method("s" + key) or a.size() > 2 and not key in a.slice(2) and not str(stage) in a.slice(2):
				continue
			await _begin(stage)
			await moments.call("s" + key, self)
			await _take("%s/%s_%s.webp" % [out, world, key])
			var words := How.words(world, stage)
			print("HOW %s_%s|%s" % [world, key, words[n - 1] if words.size() >= n else "(no words yet in scripts/ui/how.gd)"])
			_view.remove_child(lv)
			lv.queue_free()
			await get_tree().process_frame
	get_tree().quit()


func _begin(stage: int) -> void:
	_marks.clear()
	_cam = null
	lv = make[world].new()
	lv.world_seed = seed_
	lv.offline = true
	_view.add_child(lv)
	o = lv.players.orange
	c = lv.players.coral
	for who: String in ["orange", "coral"] if lv is Ascent else []:
		lv.set_state("tool_" + who, {"taken": true})
	lv.stage = mini(stage - 1, 2) if stage < 5 else 1
	await wait(0.25)


# --- Setting the scene -----------------------------------------------------------------------

func wait(s: float) -> void: await get_tree().create_timer(s).timeout


## An explorer stands here, on whatever is there, and looks at `to` (a place or the id of a part).
func put(who: String, x: float, z: float, to: Variant = null) -> void:
	var y := lv.terrain.height(x, z)
	put_at(who, Vector3(x, y + 0.03, z), to)


func put_at(who: String, at: Vector3, to: Variant = null) -> void:
	var p: Player = lv.players[who]
	p.teleport(at)
	if to != null:
		turn(who, to)


func turn(who: String, to: Variant) -> void:
	var p: Player = lv.players[who]
	var d := spot(to) - p.global_position
	p.facing = atan2(d.x, d.z)
	p.avatar.rotation.y = p.facing


## A place: a Vector3 as it is, or the id of a part of the level, or "orange" and "coral".
func spot(of: Variant, up := 0.0) -> Vector3:
	if of is Vector3:
		return of + Vector3(0, up, 0)
	if lv.players.has(of):
		return lv.players[of].global_position + Vector3(0, up, 0)
	return lv.parts[of].global_position + Vector3(0, up, 0)


## Takes hold of a lever, a wheel or a crate, or presses a button, as a player does.
func use(who: String, id: String) -> void:
	lv._use(who, id, true, lv.players[who].global_position)


func state(id: String, patch: Dictionary) -> void: lv.set_state(id, patch)


## This crate or weight is in the hands of an explorer.
func carry(who: String, id: String) -> void: lv.set_state(id, {"at": "held", "by": who})


## This weight lies on a scale or on a numbered plate.
func load_on(id: String, on: String) -> void: lv.set_state(id, {"at": "scale", "on": on, "by": ""})


## The puzzle after its first `n` right moves, or a part of them from 0.0 to 1.0. round_: which one, from 0
func solve(id: String, n: float, round_ := 0) -> Array:
	var m: Machine = lv.parts[id]
	var l: Logic = m.rounds[round_]
	var s: Array = l.start()
	var way := l.solve(s)
	for q: int in way.slice(0, roundi(n * way.size()) if n is float and n <= 1.0 else int(n)):
		s = l.step(s, q)
	m.state.merge({"round": round_, "s": s, "won": 0}, true)
	m.apply({}, true)
	return s


## Both hang on a climbing wall ("wall_a", "wall_b") after its first n right moves: Frozen Falls, Clockwork Tower, Elder
## Tree and Sleeping Giant. round_: which wall of this part, from 0
func wall(id: String, round_: int, n: int) -> void:
	var m: Crag = lv.parts[id]
	var l := m.pitch(round_)
	var s: Array = l.start()
	for q: int in l.solve(s).slice(0, n):
		s = l.step(s, q)
	for who: String in ["orange", "coral"]:
		lv.players[who].teleport(m.to_global(m.spot(round_, s[m.idx(who)])))
	m.state = {"on": [true, true], "round": round_, "s": s, "won": 0, "m": -1, "c": 0}
	m.apply({}, true)


## Eagle Cliff: section 1 to 5 after its first n right moves. The climber waits on the rock, the helper is in the balloon.
func cliff(section: int, n: int) -> void:
	var e := lv as Cliff
	e.stage = 0 if section < 3 else 2
	for j in section - 1:
		e.set_state("wall_%d" % (j + 1), {"won": 1, "round": 1})
	var w: FreeWall = e.parts["wall_%d" % section]
	var s: Array = w.cl().start()
	for q: int in w.cl().solve(s).slice(0, n):
		s = w.cl().step(s, q)
	var b: Balloon = e.parts["balloon_a" if section < 3 else "balloon_b"]
	b.state = {"stop": 1 + 2 * (section - 1 if section < 3 else section - 3)}
	b.apply({}, true)
	w.state.s = [-1] + s.slice(1)
	w.apply({}, true)
	await get_tree().physics_frame
	var h: Player = e.players[w.cl().helper()]
	h.teleport(b.platform().global_position + Vector3(0.3, 0.05, 0.1))
	h.facing = PI
	if s[0] >= 0:
		e.hold_wall(w.climber(), w, w.middle(s[0]))
	else:
		e.players[w.climber()].teleport(w.global_position + Vector3(-1.5, 0.05, 1.2))


## A moment of the boss fight, by its name in SCENES of tools/boss_rules/<world>.gd. more: changes to the state of the boss
func fight(name_: String, more := {}) -> void:
	var rules: GDScript = load("res://tools/boss_rules/%s.gd" % world)
	var own := rules.get_script_constant_map()
	var s: Array = own.SCENES[name_].duplicate()
	lv.skip_to_boss()
	if lv.parts.has("gate_boss"):
		lv.set_state("gate_boss", {"open": false})
	lv.set_state("pack_boss", {"on": true, "wave": 0})
	var b: Boss = lv.parts.boss
	lv.set_state("boss", {"mode": own.get("READY", "still"), "since": lv.clock})
	o.teleport(s[1] + Vector3(0, 0.05, 0))
	c.teleport(s[2] + Vector3(0, 0.05, 0))
	await wait(0.05)
	for id: String in s[3]:
		if id in lv.players:
			lv.keep_tool(id, true)
		else:
			lv._use(s[3][id], id, true, lv.players[s[3][id]].global_position)
	var st: Dictionary = s[0].duplicate()
	st.merge(more, true)
	st["since"] = lv.clock
	for k: String in st:
		if st[k] is String and (st[k] as String).begins_with("+"):
			st[k] = lv.clock + float(st[k])
	if st.has("_air"):
		st["air"] = st._air.map(func(q): return [q[0], q[1], q[2], lv.clock + q[3], lv.clock + q[4]])
		st.erase("_air")
	if st.has("_cog"):
		st["cog"] = [st._cog[0], lv.clock + st._cog[1]]
		st.erase("_cog")
	if st.has("_spot"):
		b.spot = st._spot
		b._was = b.spot
		b._goal = b.spot
		st.erase("_spot")
	lv.set_state("boss", st)
	if "_cool" in b: # nothing else begins while the picture is taken
		b.set("_cool", 99.0)
	if own.get("STAGED", false):
		await rules.stage(lv, s)
	if rules.get_script_method_list().any(func(m): return m.name == "prepare"):
		rules.prepare(lv, name_)


## Everything stands still now. Then `pose` can put an explorer into any clip.
func freeze() -> void:
	lv.process_mode = Node.PROCESS_MODE_DISABLED


## An explorer in the middle of a clip: idle walk run jump fall land hold carry_idle carry_walk wave cheer climb_l climb_r hang
## swing shoot guard cast throw raise. at: seconds into it. Freezes the level first.
func pose(who: String, clip: String, at := 0.3) -> void:
	freeze()
	var v: Avatar = lv.players[who].avatar
	v.anim.speed_scale = 1.0
	v.anim.play(clip, 0.0)
	v.anim.seek(at, true)
	v.anim.pause()
	v.skeleton.force_update_all_bone_transforms()


## Takes something out of the picture that is in the way.
func hide(id: String) -> void:
	lv.parts[id].visible = false
	lv.parts[id].set_process(false) # some of them show themselves again


## Puts a part of the level somewhere else, closer to the others, so all of it fits into one picture.
func move(id: String, x: float, z: float) -> void:
	lv.parts[id].position = Vector3(x, lv.terrain.height(x, z), z)


## Numbers and names that float over things: only those of these parts stay (ids, or places within r metres).
func only_labels(of: Array = [], r := 2.6) -> void:
	var signs := lv.find_children("*", "MeshInstance3D", true, false).filter(func(n): return n.has_meta("sign"))
	for l: GeometryInstance3D in lv.find_children("*", "Label3D", true, false) + lv.find_children("*", "Sprite3D", true, false) + signs:
		if not of.any(func(q): return lv.parts[q].is_ancestor_of(l) if q is String else spot(q).distance_to(l.global_position) < r):
			l.layers = 0


# --- The camera --------------------------------------------------------------------------------

## From where the picture is taken and what is in its middle. fov: smaller is closer, 30 to 45 look best.
func look(eye: Vector3, at: Variant, fov := 36.0) -> void:
	lv.set_process(false) # its own camera stands still
	_cam = Camera3D.new()
	_cam.fov = fov
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lv.add_child(_cam)
	_cam.look_at_from_position(eye, spot(at))
	_cam.make_current()


## Where a place is in the picture.
func seen(at: Variant, up := 0.0) -> Vector2:
	return _cam.unproject_position(spot(at, up)) / FINE


# --- Marks. They are placed in the world, off: moved by so many points in the picture ----------------------

## A symbol or a photographed thing (see Icons), on a round tile so it stands out.
func icon(n: String, at: Variant, up := 0.0, size := 72.0, off := Vector2.ZERO, tile := true) -> void:
	_marks.append(func():
		var p := seen(at, up) + off
		if tile:
			_paper.draw_circle(p + Vector2(0, 3), size * 0.62, Color(0.10, 0.05, 0.04, 0.35))
			_paper.draw_circle(p, size * 0.62, Color(0.29, 0.12, 0.08))
			_paper.draw_circle(p, size * 0.62 - 4.0, WHITE)
		Icons.draw(_paper, n, p, size * (0.92 if tile else 1.0)))


func tick(at: Variant, up := 0.0, size := 62.0, off := Vector2.ZERO) -> void: icon("yes", at, up, size, off, false)
func cross(at: Variant, up := 0.0, size := 62.0, off := Vector2.ZERO) -> void: icon("no", at, up, size, off, false)


## The hand on something that has to be held.
func hand(at: Variant, up := 0.0, size := 68.0, off := Vector2.ZERO) -> void: icon("hold", at, up, size, off)


## A round number, for an order.
func number(n: Variant, at: Variant, up := 0.0, col := GOLD, off := Vector2.ZERO) -> void:
	_marks.append(func():
		var p := seen(at, up) + off
		_paper.draw_circle(p, 27.0, Color(0.29, 0.12, 0.08))
		_paper.draw_circle(p, 23.0, col)
		var f := UI.title_font()
		var w := f.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 34)
		_paper.draw_string(f, p + Vector2(-w.x * 0.5, 12.0), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.29, 0.12, 0.08)))


## A thick arrow through these places. bend: how far it swings up between two of them, in points.
func arrow(way: Array, col := GOLD, up := 0.0, wide := 13.0, bend := 0.0) -> void:
	_marks.append(func():
		var p := PackedVector2Array()
		for i in way.size():
			var q := seen(way[i], up)
			if i > 0 and bend != 0.0:
				var a := p[-1]
				for k in range(1, 12):
					var u := k / 12.0
					p.append(a.lerp(q, u) - Vector2(0, bend * 4.0 * u * (1.0 - u)))
			p.append(q)
		_arrow(p, col, wide))


## The same with places in the picture instead of the world.
func flat_arrow(p: PackedVector2Array, col := GOLD, wide := 13.0) -> void:
	_marks.append(func(): _arrow(p, col, wide))


func _arrow(p: PackedVector2Array, col: Color, wide: float) -> void:
	if p.size() < 2:
		return
	var tip := p[-1]
	var k := p.size() - 2
	while k > 0 and p[k].distance_to(tip) < wide * 1.6:
		k -= 1
	var d := (tip - p[k]).normalized()
	var body := p.slice(0, k + 1)
	body.append(tip - d * wide * 1.5)
	var side := Vector2(-d.y, d.x) * wide * 1.55
	var head := PackedVector2Array([tip + d * wide * 0.5, tip - d * wide * 1.6 + side, tip - d * wide * 1.6 - side])
	for pass_ in 2:
		var ink := Color(0.29, 0.12, 0.08) if pass_ == 0 else col
		var more := 4.5 if pass_ == 0 else 0.0
		_paper.draw_polyline(body, ink, wide + more * 2.0, true)
		for q in body:
			_paper.draw_circle(q, wide * 0.5 + more, ink)
		var mid := (head[0] + head[1] + head[2]) / 3.0
		var big := PackedVector2Array()
		for q in head:
			big.append(q + (q - mid).normalized() * more * 1.9)
		_paper.draw_colored_polygon(big, ink)


## A ring on the floor round something that matters.
func ring(at: Variant, r := 1.0, col := GOLD, up := 0.08) -> void:
	_marks.append(func():
		var p := PackedVector2Array()
		for i in 49:
			var a := TAU * i / 48.0
			p.append(seen(spot(at) + Vector3(cos(a) * r, up, sin(a) * r)))
		_paper.draw_polyline(p, Color(0.29, 0.12, 0.08, 0.9), 11.0, true)
		_paper.draw_polyline(p, col, 6.0, true))


## A short word or a number in big letters, for what no picture can say (a sum, a target).
func word(t: String, at: Variant, up := 0.0, size := 34, col := WHITE, off := Vector2.ZERO) -> void:
	_marks.append(func():
		var f := UI.title_font()
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		var p := seen(at, up) + off + Vector2(-w.x * 0.5, size * 0.36)
		_paper.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 12, Color(0.29, 0.12, 0.08))
		_paper.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col))


func _take(file: String) -> void:
	if _cam == null:
		push_error("This picture has no camera: call look()")
		return
	_paper.queue_redraw()
	for i in 4:
		await RenderingServer.frame_post_draw
	var img := _view.get_texture().get_image()
	img.resize(int(SIZE.x), int(SIZE.y), Image.INTERPOLATE_LANCZOS)
	img.save_webp(file, true, 0.88)
