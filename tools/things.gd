extends Node
## Photographs of the real things of the game, for hints, buttons and menus: each one alone, in soft light, a little from
## above, on nothing. They are taken out of the levels themselves, so when the blocks get another look, one command makes
## all of them again: tools/things.sh, which also cuts them out, gives them a dark soft line and makes them small.
## godot --path . res://tools/things.tscn -- <out folder> [world or name ...]
##
## Each world has a function that returns {name: [nodes, options]}. Options: yaw and pitch (degrees, where the camera
## stands), labels (keep the numbers and signs that float over it), on ("water" or "grass": it lies on a piece of that),
## more (boxes that are added).

const SIZE := 640
const WORLDS := ["creek", "switchworks", "lighthouse", "floodworks", "skyrail", "grove", "mine", "observatory", "cliff", "falls", "clockwork", "tree", "giant", "ruins", "lagoon", "meadow", "penguins", "seasons"]
const GROUPS := ["tools", "faces", "bosses", "golden"]
const WATER := [Color(0.10, 0.52, 0.86), Color(0.22, 0.66, 0.94), Color(0.62, 0.90, 1.0)]

var make := {"creek": Creek, "switchworks": Switchworks, "lighthouse": Lighthouse, "floodworks": Floodworks, "skyrail": Skyrail, "grove": Grove, "mine": Mine, "observatory": Observatory, "cliff": Cliff, "falls": Falls, "clockwork": Clockwork, "tree": ElderTree, "giant": Giant, "ruins": Ruins, "lagoon": Lagoon, "meadow": Meadow, "penguins": PenguinPass, "seasons": SeasonShore}
var _studio: SubViewport
var _table: Node3D ## what is photographed lies here and is turned, so the light always falls the same way
var _cam: Camera3D
var _out := ""
var _only: PackedStringArray = []
var _soft := {}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	_only = a.slice(1)
	get_viewport().disable_3d = true # the levels are only there to take things out of
	AudioServer.set_bus_mute(0, true)
	_light()
	await _all(_tools(), "tools")
	await _all(_faces(), "faces")
	await _all(_beasts(), "bosses")
	await _all(_golden(), "golden")
	for w: String in WORLDS:
		if not _only.is_empty() and not w in _only and Array(_only).all(func(n): return n in WORLDS + GROUPS):
			continue # a single name can be in any world
		var lv: Level = make[w].new()
		lv.world_seed = 5
		lv.offline = true
		add_child(lv)
		await wait(0.3)
		await _all(await call("_" + w, lv), w)
		remove_child(lv)
		lv.queue_free()
		await wait(0.05)
	get_tree().quit()


func _wants(n: String, group := "") -> bool: return _only.is_empty() or n in _only or group in _only
func wait(s: float) -> void: await get_tree().create_timer(s).timeout


# --- The studio ------------------------------------------------------------------------------

func _light() -> void:
	_studio = SubViewport.new()
	_studio.size = Vector2i(SIZE, SIZE)
	_studio.own_world_3d = true
	_studio.transparent_bg = true
	_studio.msaa_3d = Viewport.MSAA_4X
	_studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_studio)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.80, 0.84, 1.0)
	e.ambient_light_energy = 0.62
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = e
	_studio.add_child(we)
	for l: Array in [[Vector3(-46, 34, 0), Color(1.0, 0.95, 0.84), 0.92, true], [Vector3(-18, -120, 0), Color(0.75, 0.86, 1.0), 0.34, false]]: # the sun from the upper left, and an edge of light from behind
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(l[0].x, -l[0].y, 0)
		sun.light_color = l[1]
		sun.light_energy = l[2]
		sun.shadow_enabled = l[3]
		sun.shadow_opacity = 0.7
		sun.shadow_bias = 0.03
		sun.shadow_normal_bias = 1.0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 60.0
		_studio.add_child(sun)
	_table = Node3D.new()
	_studio.add_child(_table)
	_cam = Camera3D.new()
	_cam.fov = 22.0
	_cam.far = 400.0
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_studio.add_child(_cam)
	_cam.make_current()


func _all(list: Dictionary, world := "") -> void:
	for n: String in list:
		if not _wants(n, world):
			continue
		if list[n][0].is_empty() or list[n][0].any(func(q): return q == null):
			print("MISSING ", n)
			continue
		await _shoot(n, list[n][0], list[n][1] if list[n].size() > 1 else {})


func _shoot(n: String, what: Array, o: Dictionary) -> void:
	for c in _table.get_children():
		_table.remove_child(c)
		c.queue_free()
	_table.transform = Transform3D.IDENTITY
	for q: Node3D in what:
		_copy(q, o.get("labels", false))
	if o.has("more"):
		var extra := Vox.node(o.more, 0.03)
		_copy(extra, false)
		extra.free()
	var box := _box()
	if o.has("on"):
		_ground(box, o.on, o.get("deep", 0.0))
		box = _box()
	_table.rotation_degrees.y = -float(o.get("yaw", 28.0))
	var mid := _table.basis * box.get_center()
	_table.position = -mid
	var pitch := deg_to_rad(-float(o.get("pitch", 24.0)))
	var look := Basis(Vector3.RIGHT, pitch)
	var far := 0.0
	for g: Node3D in _table.get_children():
		var b: AABB = g.get_aabb()
		for i in 8:
			var p := look.inverse() * (_table.transform * g.transform * b.get_endpoint(i))
			far = maxf(far, p.z + maxf(absf(p.x), absf(p.y)) / tan(deg_to_rad(_cam.fov * 0.5)))
	_cam.transform = Transform3D(look, look * Vector3(0, 0, far * 1.03 / float(o.get("room", 1.0))))
	for i in 3:
		await RenderingServer.frame_post_draw
	_studio.get_texture().get_image().save_png("%s/%s.png" % [_out, n])
	print("THING ", n)
	for q: Node3D in what: # made only for this picture
		if not q.is_inside_tree():
			q.queue_free()


## Every visible mesh of it, without its scripts, sounds and lamps.
func _copy(from: Node3D, labels: bool) -> void:
	for g: Node in [from] + from.find_children("*", "GeometryInstance3D", true, false):
		if not g is GeometryInstance3D or not (g as Node3D).is_visible_in_tree() and from.is_inside_tree():
			continue
		var c: GeometryInstance3D
		if g is MeshInstance3D and g.mesh:
			c = MeshInstance3D.new()
			c.mesh = g.mesh
			for i in g.mesh.get_surface_count():
				var q := _calm(g.mesh.surface_get_material(i))
				if q != g.mesh.surface_get_material(i):
					c.set_surface_override_material(i, q)
		elif g is Label3D and labels:
			c = g.duplicate(0)
		else:
			continue
		var m: Material = g.material_override
		if m is ShaderMaterial and m.shader.resource_path.get_file() == "ray.gdshader": # light in the air
			c.free()
			continue
		c.material_override = _calm(m)
		c.transform = g.global_transform if g.is_inside_tree() else g.transform
		_table.add_child(c)


## What glows in the game has a halo there. Here it would only be white, so it glows less and keeps its colour.
func _calm(m: Material) -> Material:
	if m is StandardMaterial3D and m.emission_enabled and m.emission_energy_multiplier > 0.6:
		if not _soft.has(m):
			_soft[m] = m.duplicate()
			var c: Color = m.albedo_color
			if m.emission_energy_multiplier > Vox.SHARE: # Vox.glow paints those darker, because so much light comes on top
				c = Color(c.r * 2.0, c.g * 2.0, c.b * 2.0).clamp()
			_soft[m].albedo_color = c
			_soft[m].emission = c
			_soft[m].emission_energy_multiplier = 0.42
		return _soft[m]
	return m


func _box() -> AABB:
	var all := AABB()
	for g: Node3D in _table.get_children():
		var b: AABB = g.transform * g.get_aabb()
		all = b if all.size == Vector3.ZERO else all.merge(b)
	return all


## A piece of water round it, for what floats, or of a meadow.
func _ground(b: AABB, kind: String, deep := 0.0) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var q := []
	var u := 0.36
	var n := Vector2i(ceili((b.size.x + 0.9) / u), ceili((b.size.z + 0.9) / u))
	var from := b.get_center() - Vector3(n.x - 1, 0, n.y - 1) * u * 0.5
	var cols: Array = {"water": WATER, "grass": [Color(0.42, 0.72, 0.14), Color(0.48, 0.78, 0.18), Color(0.56, 0.84, 0.26)]}[kind]
	for x in n.x:
		for z in n.y:
			var edge := x in [0, n.x - 1] or z in [0, n.y - 1]
			var c: Color = cols[2] if r.randf() < (0.34 if edge else 0.10) else cols[r.randi_range(0, 1)]
			q.append([Vector3(from.x + x * u, b.position.y - 0.05 - deep, from.z + z * u), Vector3(u, 0.36 + r.randf() * 0.05, u), c])
	_table.add_child(Vox.node(q, 0.0))


## What stands within `r` metres of a place and belongs to this part of the level.
func _near(part: Node3D, at: Vector3, r: float) -> Array:
	return part.find_children("*", "GeometryInstance3D", true, false).filter(func(g: Node3D):
		if not g.is_visible_in_tree():
			return false
		var d: Vector3 = (g.global_transform * (g as VisualInstance3D).get_aabb()).get_center() - at
		return Vector2(d.x, d.z).length() < r)


## A piece out of the large meshes of this part: the boxes whose middle lies within `r` metres of a place.
func _cut(part: Node3D, at: Vector3, r: float, low := -9.0, high := 9.0) -> Array:
	var b := []
	for g: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
		if g.mesh and g.mesh.has_meta("boxes") and g.is_visible_in_tree():
			for q: Array in g.mesh.get_meta("boxes"):
				var c: Vector3 = g.global_transform * (q[0] as Vector3)
				if Vector2(c.x - at.x, c.z - at.z).length() < r and c.y - at.y > low and c.y - at.y < high:
					b.append([c - at, q[1], q[2]] + q.slice(3))
	return [Vox.node(b, 0.03)]


## A body with bones, stiff in the pose it has now, or only the part of it that these bones move.
func _still(mi: MeshInstance3D, sk: Skeleton3D, keep: Array = [], least := 0.5) -> MeshInstance3D:
	var skin := mi.skin
	var to: Array[Transform3D] = []
	var mine := []
	for b in skin.get_bind_count():
		var i := skin.get_bind_bone(b)
		if i < 0:
			i = sk.find_bone(skin.get_bind_name(b))
		to.append(sk.get_bone_global_pose(i) * skin.get_bind_pose(b))
		mine.append(keep.is_empty() or sk.get_bone_name(i) in keep)
	var a := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var bones = a[Mesh.ARRAY_BONES]
	var weights = a[Mesh.ARRAY_WEIGHTS]
	var per: int = bones.size() / v.size()
	var is_in := PackedByteArray()
	is_in.resize(v.size())
	for i in v.size():
		var p := Vector3.ZERO
		var q := Vector3.ZERO
		var part := 0.0
		for k in per:
			var w: float = weights[i * per + k]
			if w > 0.0:
				var b: int = bones[i * per + k]
				p += to[b] * v[i] * w
				q += to[b].basis * n[i] * w
				part += w if mine[b] else 0.0
		v[i] = p
		n[i] = q.normalized()
		is_in[i] = int(part >= least)
	var ix := PackedInt32Array()
	var old: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var used := {}
	for t in range(0, old.size(), 3):
		if is_in[old[t]] and is_in[old[t + 1]] and is_in[old[t + 2]]:
			for k in 3:
				ix.append(old[t + k])
				used[old[t + k]] = true
	for i in v.size(): # what is left out must not count when the picture is framed
		if not used.has(i):
			v[i] = v[ix[0]]
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = ix
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var out := MeshInstance3D.new()
	out.mesh = m
	out.material_override = mi.material_override if mi.material_override else mi.get_active_material(0)
	out.transform = sk.global_transform
	return out


## Another place for something that has no place of its own here.
func _moved(n: Node3D, at: Vector3) -> Node3D:
	add_child(n)
	n.global_position = at
	n.visible = true
	return n


# --- Tools, heads and bosses -----------------------------------------------------------------

func _tools() -> Dictionary:
	var out := {}
	for k: String in Gear.KINDS:
		var n := Gear.model(k, "orange" if k in ["hammer", "blade", "shield"] else "coral")
		n.rotation = {"hammer": Vector3(0, 0.9, -0.55), "bow": Vector3(0, 1.35, -0.35), "shield": Vector3(0, PI - 0.4, 0), "staff": Vector3(0, 0, -0.6), "hook": Vector3(0.25, 2.3, 0), "blade": Vector3(0, 1.3, -0.6)}[k]
		out[k] = [[n], {"yaw": 0, "pitch": 14}]
	return out


const HEAD := {"orange": ["Head"], "coral": ["Head", "Pony1", "Pony2", "Pony3"], "cobalt": ["Head"], "violet": ["Head", "EarA1", "EarA2", "EarB1", "EarB2"]}


func _faces() -> Dictionary:
	var out := {}
	for who: String in HEAD:
		var v := Avatar.create(who if who in ["orange", "coral"] else "orange", who)
		add_child(v)
		v.play("idle", 0.0)
		v.anim.seek(0.1, true)
		v.skeleton.force_update_all_bone_transforms()
		var mesh: MeshInstance3D = v.find_children("*", "MeshInstance3D", true, false)[0]
		out[who + "_face"] = [[_still(mesh, v.skeleton, HEAD[who], 0.55)], {"yaw": 22 if who == "orange" else 8, "pitch": 3 if who == "orange" else 0}]
		out[who + "_whole"] = [[_still(mesh, v.skeleton)], {"yaw": 22 if who == "orange" else -24, "pitch": 8}]
		v.visible = false
	return out


## Of every boss: the bones of its head (all of it if there are none), the pose, and from where it is seen.
const BEASTS := {
	"creek": [["Neck", "Head"], "stand", 28],
	"switchworks": [[], "laugh", 16],
	"lighthouse": [["Mantle", "Gold"], "stand", 24],
	"floodworks": [["Neck", "Head", "Jaw"], "stand", 34],
	"skyrail": [[], "puffed", 20],
	"grove": [[], "stand", 40],
	"mine": [["Head", "Helmet", "Gold", "Nose"], "stand", 22],
	"observatory": [["Neck", "Head", "EarL", "EarR", "Gold"], "stand", 24],
	"cliff": [["Neck", "Head", "Crown", "Jaw"], "scream", 34],
	"falls": [["Head", "EarL", "EarR", "Trunk1", "Trunk2", "Trunk3", "Trunk4", "Gold"], "stand", 26],
	"clockwork": [[], "stand", 30],
	"tree": [["Head", "Helmet", "EarL", "EarR", "Gold"], "stand", 24],
	"giant": [["Head"], "stand", 22],
}


func _beasts() -> Dictionary:
	var out := {}
	var kinds := {"creek": Mossback, "switchworks": Switchclaw, "lighthouse": Lanterna, "floodworks": Valvejaw, "skyrail": CaptainPuff, "grove": Shroomshell, "mine": Digmore, "observatory": Ursa, "falls": Tundro, "clockwork": Ticktock, "tree": KingNutkin, "giant": Grum}
	for w: String in BEASTS:
		if not (_wants("boss_" + w, "bosses") or _wants("whole_" + w, "bosses") or w == "lighthouse" and "gold_lamp" in _only):
			continue
		var q: Array = BEASTS[w]
		var rig: Node3D
		if w == "cliff":
			rig = EagleRig.new()
		else:
			var b: Boss = kinds[w].new()
			rig = b._make()
			b.free()
			rig.size = 1.0
		add_child(rig)
		rig.place(Vector3.ZERO, 0.0, q[1])
		for i in 90:
			rig.step(1.0 / 60.0, Vector3.ZERO, 0.0, q[1])
		rig.bones.force_update_all_bone_transforms()
		var mesh: MeshInstance3D = rig.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.skin != null)[0]
		out["boss_" + w] = [[_still(mesh, rig.bones, q[0])], {"yaw": q[2], "pitch": 8}]
		out["whole_" + w] = [[_still(mesh, rig.bones)], {"yaw": q[2], "pitch": 10}]
		if w == "lighthouse":
			out["gold_lamp"] = [[_still(mesh, rig.bones, ["Gold"], 0.9)], {"yaw": 24, "pitch": 12}]
		rig.visible = false
	return out


## The golden thing of each boss, as an object of its own.
func _golden() -> Dictionary:
	return {
		"gold_weight": [[Vox.node(Mossback._golden(), 0.03)]],
		"gold_switch": [[Vox.node(Switchclaw._switch(), 0.03)], {"yaw": -40}],
		"gold_wheel": [[Vox.node(Valvejaw._wheel(), 0.03)], {"yaw": 24, "pitch": 6}],
		"bell": [[Vox.node(CaptainPuff._bell(), 0.03)], {"yaw": 24, "pitch": 10}],
		"gold_cap": [[Vox.node(Shroomshell._mushroom(1.0), 0.02)], {"yaw": 24, "pitch": 14}],
		"helmet_lamp": [[Vox.node(DigSite.lantern(), 0.02)], {"yaw": 24, "pitch": 10}],
		"moon": [[Vox.node(Ursa.crescent(0.10, 0.20, Color(1.0, 0.80, 0.26)), 0.01)], {"yaw": 14, "pitch": 4}],
		"gold_crown": [[Vox.node(StormEagle._crown_boxes(), 0.02)], {"yaw": 24, "pitch": 16}],
		"bell_falls": [[Vox.node(Tundro._bell(), 0.02)], {"yaw": 24, "pitch": 10}],
		"gold_key": [[Vox.node(Ticktock._key(), 0.03)], {"yaw": 18, "pitch": 6}],
		"king_crown": [[Vox.node(KingNutkin._crown_boxes(), 0.015)], {"yaw": 24, "pitch": 16}],
		"sun_disc": [[Vox.node(Grum._disc(), 0.03)], {"yaw": 18, "pitch": 6}],
	}


# --- The worlds ------------------------------------------------------------------------------

func _creek(lv: Creek) -> Dictionary:
	lv.set_state("bridge", {"latched": true, "down": true})
	lv.parts.bridge.apply({}, true)
	lv.set_state("gate_b", {"open": true})
	lv.set_state("p0", {"at": "scale", "on": "scale_0"})
	lv.set_state("p1", {"at": "scale", "on": "scale_0"})
	await wait(1.6)
	var out := {
		"lever": [[lv.parts.lever_a], {"yaw": 40}],
		"wheel": [[lv.parts.k0]],
		"button": [[lv.parts.release]],
		"bridge": [[lv.parts.bridge], {"yaw": -52, "pitch": 24}],
		"gate": [[lv.parts.gate_a], {"yaw": -62, "pitch": 12}],
		"gate_open": [[lv.parts.gate_b], {"yaw": -62, "pitch": 12, "more": _glow_in(lv.parts.gate_b.global_position)}],
		"scale": [[lv.parts.scale_0, lv.parts.p0, lv.parts.p1]],
		"raft": [[lv.parts.raft], {"on": "water"}],
		"ferry": [[lv.parts.ferry], {"on": "water"}],
		"lift": [[lv.parts.lift], {"yaw": 34, "pitch": 16, "more": _shaft(lv.parts.lift.platform().global_position)}],
		"sign_all": [[lv.parts.b_scales], {"labels": true, "pitch": 12}],
		"sign_orange": [[lv.parts.b_fo], {"labels": true, "pitch": 12}],
		"sign_coral": [[lv.parts.b_fc], {"labels": true, "pitch": 12}],
		"crate": [[_plain_crate()], {"yaw": 32}],
		"weight": [[Props.weight("p3")], {"yaw": 32}],
		"green": [[Vox.node([[Vector3(0, 0, 0), Vector3(2.4, 0.24, 2.4), Props.GREY_D], [Vector3(0, 0.14, 0), Vector3(2.1, 0.12, 2.1), Color(0.35, 1.0, 0.55), true]], 0.04)], {"yaw": 30, "pitch": 38}],
		"dock": [[Vox.node([[Vector3.ZERO, Vector3(2.4, 0.12, 2.4), Color(0.35, 1.0, 0.55), true]], 0.0)], {"on": "water", "deep": 0.16}],
	}
	for k: String in ["cube", "cross", "tower"]:
		out["weight_" + k] = [[Props.weight(k)], {"yaw": 32}]
		out["plate_" + k] = [[Props.socket(k)], {"yaw": 32, "pitch": 42}]
	for k in Glyphs.NAMES.size(): # each with its own sign
		out["crate_%d" % k] = [[Props.weight("g%d" % k)], {"yaw": 32}]
	var plate := Props.socket("cube") # and a plate without one, for sentences that hold for all of them
	plate.get_node("Symbol").free()
	out["plate"] = [[plate], {"yaw": 32, "pitch": 42}]
	await _all(out, "creek")
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true})
	lv.set_state("boss", {"mode": "wait", "since": lv.clock})
	lv.set_state("h1", {"locked": false})
	await wait(0.3)
	return {
		"handles": [_handles(lv), {"yaw": -64, "pitch": 14}],
		"handle": [[lv.parts.h1], {"yaw": 40}],
		"see_saw": [[lv.parts.boss._plate], {"yaw": 24, "pitch": 34}],
		"red": [[_red(Warn.lane(1.1, 3.0))], {"yaw": 30, "pitch": 38}],
		"red_ring": [[_red(Warn.ring(1.5))], {"yaw": 30, "pitch": 38}],
		"water": [[Node3D.new()], {"yaw": 28, "pitch": 34, "more": _waves()}],
	}


## A small picture as blocks.
func _pixels(rows: Array, c: Color) -> Array:
	var b := []
	for y in rows.size():
		for x in (rows[y] as String).length():
			if rows[y][x] == "#":
				b.append([Vector3(x * 0.2, -y * 0.2, 0), Vector3(0.21, 0.21, 0.34), c.lightened(0.35 if y < 4 else 0.0)])
	return b


## A bit of water, and it is not still.
func _waves() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 6
	var b := []
	for x in 6:
		for z in 6:
			var high := 0.5 + 0.16 * sin(x * 1.1 + z * 0.7)
			b.append([Vector3(x * 0.4, high * 0.5, z * 0.4), Vector3(0.4, high, 0.4), WATER[2] if high > 0.63 and r.randf() < 0.7 else WATER[r.randi_range(0, 1)]])
	return b


## The last gate with a handle right and left of it, closer than in the game.
func _handles(lv: Creek) -> Array:
	var out := [lv.parts.gate_c]
	for side: float in [-1.0, 1.0]:
		var n := Node3D.new()
		for g: MeshInstance3D in lv.parts.h1.find_children("*", "MeshInstance3D", true, false):
			var c := MeshInstance3D.new()
			c.mesh = g.mesh
			c.material_override = g.material_override
			c.transform = lv.parts.h1.global_transform.affine_inverse() * g.global_transform
			n.add_child(c)
		out.append(_moved(n, lv.parts.gate_c.global_position + Vector3(-1.6, 0, side * 2.3)))
	return out


## The golden light in an open gate.
func _glow_in(at: Vector3) -> Array:
	return [[at + Vector3(0.1, 1.5, 0), Vector3(0.1, 3.0, 2.3), Color(1.0, 0.80, 0.26), true]]


## A step in the rock, with the lift half way up.
func _shaft(at: Vector3) -> Array:
	var b := []
	for x in 5:
		for y in 6:
			b.append([at + Vector3((x - 2) * 0.72, -1.5 + y * 0.62, -2.0), Vector3(0.70, 0.60, 0.70), Props.GREY.darkened(((x * 3 + y * 5) % 4) * 0.05)])
		b.append([at + Vector3((x - 2) * 0.72, 2.0, -2.0), Vector3(0.72, 0.24, 0.72), Props.LEAF])
	for x: float in [-1.75, 1.75]:
		b.append([at + Vector3(x, 0.2, 0), Vector3(0.2, 3.4, 0.2), Props.GOLD])
	return b


## The red shape that says "step out of it".
func _red(w: Warn) -> Node3D:
	add_child(w)
	w.fill(0.75)
	return w


func _switchworks(lv: Switchworks) -> Dictionary:
	var m: Machines.Sidings = lv.parts.belts
	var d: Machines.Dials = lv.parts.dials
	lv.set_state("c1", {"at": "scale", "on": "bay1"})
	await wait(0.6)
	await _all({
		"bay": [[lv.parts.bay0], {"labels": true}],
		"bay_full": [[lv.parts.bay1, _moved(_plain_crate(), lv.parts.c1.global_position)]],
		"belt": [[_moved(Vox.node(Machines.belt(Vector3(-2.0, 0, 0), Vector3(2.0, 0, 0)), 0.02), Vector3.ZERO), _moved(m._crates[0].duplicate(0), Vector3(0.7, 0.86, 0)), _moved(m._crates[1].duplicate(0), Vector3(-0.6, 0.86, 0))], {"yaw": 24}],
		"dial": [[d._hands[0].get_parent()], {"yaw": 18, "pitch": 4}],
		"knob_orange": [[lv.parts.dials_0]],
		"knob_coral": [[lv.parts.dials_1]],
		"knob": [[lv.parts.dials_r]],
	}, "switchworks")
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true})
	lv.set_state("boss", {"mode": "show", "since": lv.clock})
	await wait(0.3)
	var out := {}
	for i in 3:
		out["lever_" + ["red", "yellow", "blue"][i]] = [[lv.parts["sc%d" % i]], {"yaw": 30, "pitch": 14}]
	out["spark"] = [[Vox.node(_pixels(["...##", "..##.", ".##..", "#####", "..##.", ".##..", "##...", "#...."], Color(1.0, 0.24, 0.12)), 0.02)], {"yaw": 24, "pitch": 8}]
	return out


func _lighthouse(lv: Lighthouse) -> Dictionary:
	var m: Machines.MirrorField = lv.parts.mirrors
	var l: Dictionary = m.logic().cfg
	var c: Machines.CipherWall = lv.parts.cipher
	var o: OrderLock = lv.parts.lock
	await wait(1.2)
	await _all({
		"code_lock": [_near(o, o.to_global(o.place(1) + Vector3(0, 0, -0.8)), 0.8), {"yaw": 24, "pitch": 12}],
		"mirror": [_near(m, m.to_global(m.at(l.mirrors[0])), 0.8), {"yaw": -14, "pitch": 14}],
		"crystal": [_shining(_near(m, m.to_global(m.at(l.crystals[0])), 0.8), m), {"pitch": 14}],
		"lamp": [_shining(_near(m, m.to_global(m.at(l.prism)), 0.8), m), {"yaw": 28, "pitch": 14}],
		"light": [_near(m, m.to_global(m.at(Vector2i(-1, l.row))), 0.8), {"yaw": 56, "pitch": 18, "more": [[m.to_global(m.at(Vector2i(0, l.row), 1.0)) + Vector3(-0.2, 0, 0), Vector3(1.9, 0.16, 0.16), Color(1.0, 0.86, 0.36), true]]}],
		"flash": [[Glyphs.node(1, 1.0, 0.1)], {"yaw": 18, "pitch": 6, "more": Glyphs.boxes(3, Vector3(1.3, 0, 0), 1.0, 0.1) + Glyphs.boxes(2, Vector3(-1.3, 0, 0), 1.0, 0.1) + [[Vector3(0, 0, -0.1), Vector3(4.2, 1.9, 0.12), Color(0.08, 0.13, 0.20)], [Vector3(0, 0, -0.3), Vector3(4.7, 2.4, 0.3), Props.GREY], [Vector3(0, 1.3, -0.25), Vector3(5.0, 0.3, 0.6), Props.CREAM]]}],
		"table": [[Glyphs.node(1, 0.8, 0.1)], {"yaw": 14, "pitch": 6, "more": _table_of(c)}],
	}, "lighthouse")
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true})
	lv.set_state("boss", {"mode": "sit", "since": lv.clock})
	await wait(2.6)
	await _all({
		"light_post": [[lv.parts.light_orange], {"yaw": 26, "pitch": 14}],
		"rag": [[lv.parts.rag_orange], {"yaw": 26, "pitch": 20}],
	}, "lighthouse")
	lv.set_state("light_orange", {"black": true})
	await wait(1.6)
	return {"ink": [[lv.parts.light_orange], {"yaw": 26, "pitch": 14}]}


## Coral's table: this sign becomes that one.
func _table_of(_c: Node3D) -> Array:
	var b := [[Vector3(0.95, -0.55, -0.1), Vector3(3.2, 2.5, 0.12), Color(1.0, 0.93, 0.78)], [Vector3(0.95, -0.55, -0.2), Vector3(3.5, 2.8, 0.12), Props.CORAL]]
	b.append_array(Glyphs.boxes(3, Vector3(1.9, 0, 0), 0.8, 0.1))
	b.append_array(Glyphs.boxes(4, Vector3(0, -1.1, 0), 0.8, 0.1) + Glyphs.boxes(0, Vector3(1.9, -1.1, 0), 0.7, 0.1))
	for y: float in [0.0, -1.1]:
		b.append_array([[Vector3(0.80, y, 0), Vector3(0.34, 0.16, 0.08), Color(0.33, 0.16, 0.12)], [Vector3(1.04, y, 0), Vector3(0.14, 0.44, 0.08), Color(0.33, 0.16, 0.12)], [Vector3(1.18, y, 0), Vector3(0.14, 0.18, 0.08), Color(0.33, 0.16, 0.12)]])
	return b


## Crystals that have caught the light.
func _shining(all: Array, m: Machines.MirrorField) -> Array:
	for g: Array in m._gems:
		if g[0] in all:
			(g[0] as MeshInstance3D).material_override = Vox.glow(Color(0.40, 1.0, 0.75), 2.4)
	return all


func _floodworks(lv: Floodworks) -> Dictionary:
	var m: Machines.Tanks = lv.parts.tanks
	var k: Machines.Canal = lv.parts.canal
	var full: int = [0, 1, 2].reduce(func(a, b): return a if float(m.state.s[a]) / m.logic().cfg.caps[a] >= float(m.state.s[b]) / m.logic().cfg.caps[b] else b)
	m._level(full, float(m.logic().cfg.caps[full]) * 0.62)
	await _all({
		"tank": [_near(m, m.to_global(m.spot(full)), 1.2), {"yaw": 24, "pitch": 14}],
		"valve": [[lv.parts["canal_v%d" % int(k.logic().cfg.valves.keys()[0])]]],
		"canal_raft": [_canal(k, true), {"yaw": 34, "pitch": 24}],
		"canal_path": [_canal(k, false), {"yaw": 34, "pitch": 24}],
	}, "floodworks")
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true})
	lv.set_state("boss", {"mode": "swim", "since": lv.clock})
	await wait(0.3)
	return {
		"pump_orange": [[lv.parts.vj0], {"yaw": 30}],
		"pump_coral": [[lv.parts.vj1], {"yaw": 30}],
	}


## A channel one can cross: high water with its raft, or low water with the stone path.
func _canal(k: Machines.Canal, raft: bool) -> Array:
	var b := []
	var c: Color = Glyphs.COLORS[4 if raft else 0]
	for s: float in [-1.0, 1.0]:
		b.append([Vector3(0, -0.1, s * 1.65), Vector3(5.0, 2.2, 0.3), Props.GREY])
		b.append([Vector3(0, 1.06, s * 1.65), Vector3(5.0, 0.14, 0.36), c])
	b.append([Vector3(0, -0.45, 0), Vector3(5.0, 1.5 if raft else 0.5, 3.0), Color(0.12, 0.58, 0.92)])
	if raft:
		for i in 7:
			b.append([Vector3((i - 3) * 0.69, 0.55, 0), Vector3(0.64, 0.3, 2.7), Color(0.86, 0.47, 0.20).darkened((i % 2) * 0.12)])
	else:
		for i in 5:
			b.append([Vector3(i - 2, -0.10, 0), Vector3(0.94, 0.3, 2.0), Props.GREY.lightened(0.18 if i % 2 else 0.08)])
	return [Vox.node(b, 0.03)]


func _skyrail(lv: Skyrail) -> Dictionary:
	var r: Machines.Railway = lv.parts.rail
	var t: Machines.Track = lv.parts.track
	var c: Machines.TwinCarts = lv.parts.carts
	var bend := 0
	while t.logic().cfg.kinds[bend] == 0:
		bend += 1
	await _all({
		"track": [_near(t, t.to_global(t.at(bend)), 0.9), {"yaw": 24, "pitch": 40}],
		"cart": [[r._cart], {"yaw": 30}],
		"parcel": [[Vox.node(Parcel.boxes(), 0.04)], {"yaw": 30}],
		"switch": [_rails(r), {"yaw": 60, "pitch": 40}],
		"cart_orange": [[c._carts[0]], {"yaw": 28}],
		"cart_coral": [[c._carts[1]], {"yaw": 28}],
		"platform": [[Vox.node(_stop(r), 0.03)], {"yaw": -30, "pitch": 26}],
	}, "skyrail")
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true})
	lv.set_state("boss", {"mode": "play", "since": lv.clock})
	await wait(0.3)
	return {
		"steer": [[lv.parts.pf_wheel], {"yaw": 28, "pitch": 22}],
		"mail_cart": [[lv.parts.pf_rail._cart.get_child(0)], {"yaw": 34}],
	}


## A stop of the parcel run, with the end of its rails. Its sign is another one every time.
func _stop(r: Machines.Railway) -> Array:
	var b := [[Vector3(0.9, 0.20, 0), Vector3(1.9, 0.50, 1.9), Props.GOLD], [Vector3(0.9, 0.47, 0), Vector3(1.5, 0.08, 1.5), Props.GOLD.lightened(0.25)]]
	r._rail(b, Vector3(-1.5, 0, 0), Vector3(-0.1, 0, 0))
	return b


## A crate to carry, without a sign.
func _plain_crate() -> Node3D:
	var b := [[Vector3(0, 0.40, 0), Vector3(0.72, 0.72, 0.72), Props.WOOD]]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.append([Vector3(sx * 0.31, 0.40, sz * 0.31), Vector3(0.18, 0.80, 0.18), Props.GREY_D])
	return Vox.node(b, 0.05)


## A piece of the railway with its points.
func _rails(r: Machines.Railway) -> Array:
	var b := []
	r._rail(b, Vector3(-1.3, 0, 0), Vector3.ZERO)
	r._rail(b, Vector3.ZERO, Vector3(1.7, 0, -1.2))
	r._rail(b, Vector3.ZERO, Vector3(1.7, 0, 1.2))
	return [Vox.node(b, 0.02), Vox.node([[Vector3(0.55, 0.45, 0), Vector3(1.5, 0.20, 0.34), Glyphs.COLORS[0], true], [Vector3(0, 0.40, 0), Vector3(0.6, 0.5, 0.6), Props.GREY_D]], 0.02)]


func _grove(lv: Grove) -> Dictionary:
	var m: Machines2.LightField = lv.parts.lights
	var s: Machines2.StoneField = lv.parts.stones_a
	var r: Machines2.FlowerRings = lv.parts.rings
	var on: int = m.state.s.find(1)
	var off: int = m.state.s.find(0)
	var st: Array = s.state.s.duplicate()
	var safe := range(st.size()).filter(func(i): return s.f().cfg.loose[i] == 0 and s.f().number(i) in [1, 2])
	var loose := range(st.size()).filter(func(i): return s.f().cfg.loose[i] == 1)
	st[safe[0]] = 1
	st[loose[0]] = 2
	lv.set_state("stones_a", {"s": st})
	await wait(0.2)
	await _all({
		"cap": [[m._caps[on], _moved(Vox.node(m.plate(on), 0.02), m._base.global_position)], {"yaw": 24, "pitch": 36}],
		"cap_off": [[m._caps[off], _moved(Vox.node(m.plate(off), 0.02), m._base.global_position)], {"yaw": 24, "pitch": 36}],
		"ring": [_rings(r), {"yaw": 0, "pitch": 46}],
		"blossom": [[r._beads[0]], {"yaw": 24, "pitch": 30}],
		"ring_right": [await _rings_right(r), {"yaw": 0, "pitch": 46}],
		"stone": [[s._nodes[safe[0]], s._tags[safe[0]]], {"yaw": 24, "pitch": 30, "labels": true, "on": "water"}],
		"stone_loose": [[s._nodes[loose[0]], s._tags[loose[0]]], {"yaw": 24, "pitch": 30, "labels": true, "on": "water"}],
	}, "grove")
	return {
		"blossom_pink": [[Vox.node(PuffRings._boxes("pink"), 0.03)], {"yaw": 24, "pitch": 34}],
		"blossom_blue": [[Vox.node(PuffRings._boxes("blue"), 0.03)], {"yaw": 24, "pitch": 34}],
		"blossom_moon": [[Vox.node(PuffRings._boxes("moon"), 0.03)], {"yaw": 24, "pitch": 34}],
		"wave": [[Vox.node(range(7).map(func(i): return [Vector3((i - 3) * 0.5, 0.14 + 0.12 * cos((i - 3) * 0.5), 0.10 * absf(i - 3)), Vector3(0.48, 0.28 + 0.24 * cos((i - 3) * 0.5), 0.5), Color(0.66, 0.34, 1.0).lightened(0.10 * (i % 2)), true]), 0.03)], {"yaw": 0, "pitch": 26}],
	}


## They look like the picture at the back.
func _rings_right(r: Machines2.FlowerRings) -> Array:
	var b := []
	for p in 10:
		b.append(Vox.node([[r.global_position + r.spot(p) + Vector3(0, 0.1, 0), Vector3(1.0, 0.5, 1.0), Machines2.FlowerRings.COLORS[Puzzles2.Rings.GOAL[p]], true]], 0.03))
	return _rings(r).slice(-1) + b


## The two rings without the picture behind them.
func _rings(r: Machines2.FlowerRings) -> Array:
	var at := r.global_position
	var all := r._beads.duplicate()
	var b := []
	for g: MeshInstance3D in r.find_children("*", "MeshInstance3D", false, false):
		if g.mesh.has_meta("boxes"):
			for q: Array in g.mesh.get_meta("boxes"):
				if (g.position + q[0]).z > -4.5 and not g.get_parent() in r._beads:
					b.append([at + g.position + q[0], q[1], q[2]] + q.slice(3))
	return all + [Vox.node(b, 0.03)]


func _ruins(lv: Ruins) -> Dictionary:
	var m: TeamMachines.StoneFloor = lv.parts.roll
	var cell: float = lv.parts.lamps.cell
	m.begin([m.rounds[2]]) # with gems
	m._load_round(true)
	var lit := TeamMachines.LampFloor.lamp()
	lit.material_override = Vox.glow(TeamMachines.LampFloor.LIT, 2.1)
	var out := {
		"roll_stone": [[m._balls[0]], {"yaw": 28, "pitch": 24}],
		"roll_gem": [[m._gems[0]], {"yaw": 28, "pitch": 14}],
		"roll_goal": [[Vox.node(TeamMachines.StoneFloor.goal(Vector3.ZERO), 0.02)], {"yaw": 24, "pitch": 40}],
		"roll_rock": [[Vox.node(TeamMachines.StoneFloor.rock(Vector3.ZERO), 0.03)], {"yaw": 24, "pitch": 26}],
		"lamp_tile": [[Vox.node(TeamMachines.LampFloor.tile("cobalt", Vector3.ZERO, cell), 0.02), lit], {"yaw": 24, "pitch": 40}],
	}
	for who: String in TeamLogic.FOUR:
		out["mark_" + who] = [[Vox.node(TeamMachines.LampFloor.tile(who, Vector3.ZERO, cell), 0.02)], {"yaw": 0, "pitch": 56}]
	return out


func _lagoon(lv: Lagoon) -> Dictionary:
	var out := {
		"pad": [[Vox.node(FrogPond.pad_boxes(Color(0.36, 0.70, 0.31)), 0.03)], {"yaw": 24, "pitch": 34}],
		"lotus": [[Vox.node(FrogPond.flower_boxes(), 0.03)], {"yaw": 24, "pitch": 34}],
		"log_raft": [[Vox.node(FrogPond.log_boxes(), 0.03)], {"yaw": 28, "pitch": 30}],
		"fly": [[FrogPond.fly_node()], {"yaw": 34, "pitch": 18}],
		"cushion": [[Vox.node([[Vector3(0, 0.15, 0), Vector3(0.78, 0.16, 0.78), Color(0.96, 0.88, 0.66)], [Vector3(0, 0.23, 0), Vector3(0.58, 0.08, 0.58), Color(1.0, 0.95, 0.80)]], 0.04)], {"yaw": 28, "pitch": 30}],
	}
	var m: LeafFloor = lv.parts.leaf
	m.begin([m.rounds[1]])
	m._load_round(true)
	m._leaf.basis = Basis(Vector3.BACK, -0.16)
	out["wobble_leaf"] = [[m._leaf], {"yaw": 18, "pitch": 26, "labels": true}]
	for q: Array in [["frog", FrogRig.new(), "sit", 34, 14], ["frog_lick", FrogRig.new(), "lick", 52, 12], ["pike", PikeRig.new(), "lurk", 62, 14]]:
		if not _wants(q[0], "lagoon"):
			q[1].free()
			continue
		var rig: BossRig = q[1]
		add_child(rig)
		rig.place(Vector3.ZERO, 0.0, q[2])
		for i in 90:
			rig.step(1.0 / 60.0, Vector3.ZERO, 0.0, q[2])
		rig.bones.force_update_all_bone_transforms()
		var mesh: MeshInstance3D = rig.find_children("*", "MeshInstance3D", true, false).filter(func(n): return n.skin != null)[0]
		var all: Array = [_still(mesh, rig.bones)]
		if q[0] == "frog_lick":
			var at: Vector3 = rig.mouth()
			all.append(Vox.node([[at + Vector3(0, 0, 0.75), Vector3(0.24, 0.14, 1.5), Color(0.98, 0.45, 0.55)], [at + Vector3(0, 0, 1.55), Vector3(0.40, 0.24, 0.30), Color(1.0, 0.55, 0.64)]], 0.03))
		out[q[0]] = [all, {"yaw": q[3], "pitch": q[4]}]
		rig.visible = false
	return out


func _meadow(lv: Meadow) -> Dictionary:
	var small := GardenField.flower(false)
	var large := GardenField.flower(true)
	var bud := GardenField.flower(false)
	for f: Array in [small, large]:
		f[1].visible = false
	bud[2].visible = false
	for p: MeshInstance3D in large[3]:
		p.material_override = Vox.glow(Props.GOLD, 2.2)
	var out := {
		"moonflower": [[_moved(small[0], Vector3(300, 0, 0))], {"yaw": 20, "pitch": 40}],
		"moonflower_big": [[_moved(large[0], Vector3(310, 0, 0))], {"yaw": 20, "pitch": 34}],
		"moonbud": [[_moved(bud[0], Vector3(320, 0, 0))], {"yaw": 20, "pitch": 18}],
		"night_bush": [[Vox.node(GardenField.bush_boxes(4), 0.05)], {"yaw": 24, "pitch": 20}],
		"wall_lamp": [[Vox.node([[Vector3(0, 0.18, 0), Vector3(0.70, 0.36, 0.56), Color(0.42, 0.38, 0.56)], [Vector3(0, 0.52, -0.04), Vector3(0.62, 0.46, 0.42), Color(0.52, 0.47, 0.68)], [Vector3(0, 0.52, 0.20), Vector3(0.46, 0.32, 0.08), Color(1.0, 0.88, 0.45), true]], 0.04)], {"yaw": 30, "pitch": 18}],
	}
	for k in 4: # what the lantern of each lights
		var b := []
		var g := MeadowLogic.Garden.sized(5, 5, 0, 0, 0)
		g.cfg = {"bush": [], "flower": [], "asleep": [], "shut": []}
		var on := g.shine(k, 12)
		for c in 25:
			b.append([Vector3((c % 5 - 2) * 0.5, 0, (c / 5 - 2) * 0.5), Vector3(0.46, 0.14, 0.46), GardenField.tint(k) if c in on else (Color(1.0, 0.95, 0.75) if c == 12 else Color(0.22, 0.30, 0.42)), c in on or c == 12])
		out["shine_" + TeamLogic.FOUR[k]] = [[Vox.node(b, 0.02)], {"yaw": 0, "pitch": 56}]
	for up: bool in [false, true]:
		var s := Sleeper.new()
		s.level = lv
		s.kind = "bunny"
		s.coat = 0
		add_child(s)
		s.global_position = Vector3(330 + 5 * int(up), 0, 0)
		s.lit = up
		s._up = 1.0 if up else 0.0
		s._t = 2.4 # a large z
		s._process(0.0)
		s.set_process(false)
		out["awake" if up else "sleepy"] = [[s], {"yaw": 24, "pitch": 14, "labels": true}]
	var pair := [] # one on the shoulders of the other
	for who: String in ["cobalt", "violet"]:
		var v := Avatar.create(who, who)
		add_child(v)
		v.position = Vector3(350, 1.79 - Shoulders.SINK - Shoulders.SEAT.violet if who == "violet" else 0.0, 0)
		v.play("idle", 0.0)
		v.anim.seek(0.1, true)
		v.skeleton.force_update_all_bone_transforms()
		if who == "violet":
			v.sit.k = 1.0
			v.sit._process_modification()
		pair.append(_still(v.find_children("*", "MeshInstance3D", true, false)[0], v.skeleton))
		v.visible = false
	out["piggyback"] = [pair, {"yaw": -20, "pitch": 6}]
	var t := [] # a tower with a shadow in it
	for y in 4:
		t.append([Vector3(0, y * 0.5 + 0.25, 0), Vector3(1.5, 0.46, 0.10), Color(1.0, 0.74, 0.20), true])
	for x: float in [-0.55, 0.0, 0.55]:
		t.append([Vector3(x, 2.10, 0), Vector3(0.36, 0.22, 0.10), Color(0.82, 0.60, 0.40)])
	var ink := Color(0.10, 0.09, 0.18)
	for q: Array in [[0, 1.52, 0.86, 0.72], [0, 1.86, 0.62, 0.20], [0, 0.82, 0.62, 0.80], [-0.40, 0.90, 0.18, 0.56], [0.40, 0.90, 0.18, 0.56], [-0.17, 0.22, 0.22, 0.44], [0.17, 0.22, 0.22, 0.44]]:
		t.append([Vector3(q[0], q[1], 0.06), Vector3(q[2], q[3], 0.06), ink])
	out["shadow_tower"] = [[Vox.node(t, 0.0)], {"yaw": 14, "pitch": 8}]
	for lit: bool in [true, false]:
		var b := [[Vector3(0, 0, 1.5), Vector3(1.4, 0.4, 0.9), Color(0.42, 0.72, 0.20)], [Vector3(0, 0, -1.5), Vector3(1.4, 0.4, 0.9), Color(0.42, 0.72, 0.20)]]
		if lit:
			b.append_array([[Vector3(0, 0.16, 0), Vector3(1.0, 0.06, 2.6), Color(0.45, 0.70, 1.0), true], [Vector3(0, 0.19, 0), Vector3(0.36, 0.08, 2.6), Color(0.85, 0.94, 1.0), true]])
		else:
			for i in 4:
				b.append([Vector3(0, 0.12, -0.75 + i * 0.5), Vector3(0.22, 0.10, 0.22), Color(0.36, 0.46, 0.62)])
		out["light_bridge" if lit else "dark_bridge"] = [[Vox.node(b, 0.03)], {"yaw": 62, "pitch": 26}]
	return out


func _seasons(_lv: SeasonShore) -> Dictionary:
	var out := {}
	for k in 4: # the symbols of the seasons, each on its tile
		var c := SeasonThings.color(k)
		var b := [[Vector3(0, 0, -0.10), Vector3(1.30, 1.30, 0.16), c, true], [Vector3(0, 0, -0.06), Vector3(1.10, 1.10, 0.16), Color(0.13, 0.17, 0.30), false, "plain"]]
		b.append_array(SeasonThings.symbol(k, Vector3(0, 0, 0.06), 0.94, false, 0.10))
		out["season_" + TeamLogic.FOUR[k]] = [[Vox.node(b, 0.02)], {"yaw": 0, "pitch": 0}]
	var bell := _moved(Vox.node(SeasonBell.bell_boxes(), 0.03), Vector3(0, 0.72, 0))
	bell.rotation.z = 0.22
	var bar := Vox.node([[Vector3(0, 0.80, 0), Vector3(0.95, 0.13, 0.20), Props.WOOD, false, "wood"], [Vector3(-0.42, 0.36, 0), Vector3(0.12, 0.80, 0.14), Props.WOOD_D, false, "wood"], [Vector3(0.42, 0.36, 0), Vector3(0.12, 0.80, 0.14), Props.WOOD_D, false, "wood"], [Vector3(0, 0.92, 0), Vector3(1.16, 0.12, 0.46), Props.WOOD_D, false, "wood"]], 0.03)
	out["season_bell"] = [[bar, bell], {"yaw": 24, "pitch": 6}]
	var sea := func() -> Node3D: return Vox.node([[Vector3(0, -0.55, 0), Vector3(2.7, 0.24, 2.0), Color(0.10, 0.55, 0.80), false, "plain"], [Vector3(0, -0.28, -1.5), Vector3(2.7, 0.80, 1.0), Terrain.GRASS, false, "grass"], [Vector3(0, -0.28, 1.5), Vector3(2.7, 0.80, 1.0), Terrain.GRASS, false, "grass"]], 0.03)
	out["season_path"] = [[sea.call(), Vox.node(SeasonThings.path(2, 3), 0.03), Vox.node(SeasonThings.tile(2), 0.02)], {"yaw": 30, "pitch": 32}]
	out["season_vine"] = [[sea.call(), Vox.node(SeasonThings.path(4, 3), 0.03), Vox.node(SeasonThings.tile(4), 0.02)], {"yaw": 30, "pitch": 32}]
	out["crack_path"] = [[sea.call(), Vox.node(SeasonThings.path(3, 3), 0.03), Vox.node(SeasonThings.cracks(3), 0.0), Vox.node(SeasonThings.tile(3, true), 0.02)], {"yaw": 30, "pitch": 40}]
	out["bean_seed"] = [[Vox.node(SeasonThings.stalk(0, 3), 0.03)], {"yaw": 24, "pitch": 14}]
	out["bean"] = [[Vox.node(SeasonThings.stalk(3, 3), 0.03)], {"yaw": 24, "pitch": 8}]
	out["year_flag"] = [[Vox.node([[Vector3(0, 0.62, 0), Vector3(0.10, 1.24, 0.10), Props.WOOD_D, false, "wood"], [Vector3(0, 0.05, 0), Vector3(0.34, 0.10, 0.34), Props.GREY, false, "stone"], [Vector3(0.28, 1.0, 0), Vector3(0.46, 0.38, 0.06), Props.TEAL], [Vector3(0.58, 0.98, 0.01), Vector3(0.16, 0.28, 0.06), Props.TEAL.darkened(0.12)]], 0.02)], {"yaw": 12, "pitch": 8}]
	out["year_tree"] = [[SeasonShore.year_tree()], {"yaw": 0, "pitch": 6}]
	return out


func _penguins(lv: PenguinPass) -> Dictionary:
	var out := {
		"ice_pillar": [[Vox.node(TossField.pillar_boxes(4), 0.06)], {"yaw": 24, "pitch": 14}],
		"ice_hole": [[Vox.node(TossField.hole_boxes(Vector3.ZERO, 5), 0.03)], {"yaw": 24, "pitch": 40}],
		"fish": [[Vox.node(TossField.fish_boxes(), 0.02)], {"yaw": 60, "pitch": 12}],
	}
	var i := 0
	for q: Array in [["chick", "wait", 24], ["chick_fly", "held", 24], ["nest", "nest", 20]]:
		var c := Chick.mother() if q[0] == "nest" else Chick.baby()
		c.level = lv
		c.mood = q[1]
		add_child(c)
		c.global_position = Vector3(400 + 6 * i, 0, 0)
		c._hop = -1.0
		c._next_hop = 9.0
		c._process(0.0)
		c.set_process(false)
		i += 1
		var all: Array = [c]
		if q[0] == "chick_fly": # wings out, and lines behind it
			for k in 2:
				c._limbs[k].rotation.z = (-1.0 if k == 0 else 1.0) * 1.35
			c._turn.rotation.z = -0.35
			for k in 3:
				all.append(_moved(Vox.node([[Vector3.ZERO, Vector3(0.55 - 0.12 * k, 0.07, 0.07), Color(0.75, 0.90, 1.0)]], 0.0), c.global_position + Vector3(-0.95, 0.25 + 0.26 * k, 0)))
		elif q[0] == "nest":
			all.append(_moved(Vox.node(TossField.nest_boxes(), 0.04), c.global_position - Vector3(0, 0.10, 0)))
		out[q[0]] = [all, {"yaw": q[2], "pitch": 12}]
	for good: bool in [false, true]: # where it lands, and whether somebody is there
		var b := []
		for k in 16:
			var a := TAU * k / 16.0
			b.append([Vector3(cos(a), 0, sin(a)) * 0.78, Vector3(0.24, 0.10, 0.24), Color(0.36, 0.90, 0.40) if good else Color(1.0, 0.78, 0.18), true])
		out["ring_ok" if good else "ring_wait"] = [[Vox.node(b, 0.0)], {"yaw": 0, "pitch": 42}]
	var red := Color(0.95, 0.28, 0.26)
	var f := [[Vector3(0, 1.0, 0), Vector3(0.16, 2.0, 0.16), Props.WOOD], [Vector3(0, 2.06, 0), Vector3(0.28, 0.18, 0.28), Props.GOLD]]
	for k in 4:
		f.append([Vector3(0.26 + k * 0.32, 1.60 - 0.04 * k, 0), Vector3(0.34, 0.66 - k * 0.12, 0.10), red.lightened(0.10 * (k % 2))])
	out["wind_flag"] = [[Vox.node(f, 0.02)], {"yaw": 10, "pitch": 8}]
	return out


func _mine(lv: Mine) -> Dictionary:
	var g: Machines2.GolemMap = lv.parts.golem
	var p: Machines2.PictureFloor = lv.parts.picture
	var y: Machines2.SlabYard = lv.parts.yard
	var won: Array = p.logic().start()
	for q: int in p.logic().solve(won):
		won = p.logic().step(won, q)
	p._show(won.map(func(_v): return -1), true)
	p.state.s = won
	p._show(won, true)
	var slabs: Array = y.logic().cfg.slabs
	var along := func(up: bool) -> Node3D:
		for i in range(1, slabs.size()):
			if bool(slabs[i][3]) == up:
				return y._slabs[i]
		return null
	await _all({
		"golem": [[g._golem], {"yaw": 28}],
		"command": [[Vox.node(_commands([0, 2, 0]), 0.02)], {"yaw": 16, "pitch": 40}],
		"picture": [[p._base], {"yaw": 0, "pitch": 46}],
		"slab": [[y._slabs[0]], {"yaw": 24, "pitch": 34}],
		"slab_orange": [[along.call(false)], {"yaw": 24, "pitch": 34}],
		"slab_coral": [[along.call(true)], {"yaw": 24, "pitch": 34}],
	}, "mine")
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true})
	lv.set_state("boss", {"mode": "dig", "since": lv.clock})
	await wait(1.2)
	return {
		"lamp_plate_orange": [[_lamp_plate(Props.ORANGE, Color(1.0, 0.60, 0.12))], {"yaw": 0, "pitch": 48}],
		"lamp_plate_coral": [[_lamp_plate(Props.CORAL, Color(1.0, 0.84, 0.80))], {"yaw": 0, "pitch": 48}],
		"earth": [[DigSite.heap(3, 1.3, 26, 3)], {"yaw": 24, "pitch": 26}],
	}


## A burning lamp plate of the dig site, without a letter: which one it is changes.
func _lamp_plate(col: Color, hot: Color) -> Node3D:
	return Vox.node([[Vector3(0, 0.02, 0), Vector3(1.78, 0.12, 1.78), Props.GREY_D], [Vector3(0, 0.045, 0), Vector3(1.66, 0.12, 1.66), col], [Vector3(0, 0.06, 0), Vector3(1.40, 0.13, 1.40), hot, true], [Vector3(0, 0.04, -1.3), Vector3(1.48, 0.14, 0.52), Props.GOLD.darkened(0.12)], [Vector3(0, 0.09, -1.3), Vector3(1.30, 0.14, 0.34), hot.lightened(0.3), true]], 0.02)


## Plates with arrows: the list the golem walks by. 0 ahead, 1 left, 2 right
func _commands(list: Array) -> Array:
	var b := []
	for i in list.size():
		var x := (i - (list.size() - 1) * 0.5) * 1.3
		b.append([Vector3(x, 0, 0), Vector3(1.2, 0.5, 1.2), Props.GREY])
		b.append([Vector3(x, 0.28, 0), Vector3(1.26, 0.12, 1.26), Props.who_color("orange" if i % 2 == 0 else "coral")])
		b.append([Vector3(x, 0.32, 0), Vector3(1.0, 0.10, 1.0), Color(0.12, 0.17, 0.24)])
		for q: Array in Machines2.GolemMap.sign_(list[i]):
			b.append([Vector3(x, 0.40, 0) + (q[0] as Vector3) * 1.15, (q[1] as Vector3) * Vector3(1.15, 1, 1.15), q[2], true])
	return b


func _observatory(lv: Observatory) -> Dictionary:
	var m: Machines2.StarMap = lv.parts.stars
	var d: Machines2.DiscStumps = lv.parts.discs
	var g: Machines2.StarGrid = lv.parts.grid
	await _all({
		"star_tile": [[m._stars[0]], {"yaw": 24, "pitch": 40}],
		"star_line": [_stars(), {"yaw": 0, "pitch": 50}],
		"disc": [d._discs.duplicate(), {"yaw": 24, "pitch": 18}],
		"grid": [[g._base], {"yaw": 0, "pitch": 48}],
	}, "observatory")
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true})
	lv.set_state("boss", {"mode": "live", "since": lv.clock})
	await wait(0.3)
	var pic: StarPicture = lv.parts.boss.find_children("*", "", true, false).filter(func(n): return n is StarPicture)[0]
	for s: StarPicture.Star in pic.stars:
		for look: String in s.looks:
			(s.looks[look] as Node3D).visible = look == "gold"
		for q in s.points:
			q.visible = false
		s.n.visible = true
		s.n.scale = Vector3.ONE
	pic.set_process(false)
	var out := {"star_gold": [[_moved(pic.stars[0].n.duplicate(0), Vector3.ZERO)], {"yaw": 24, "pitch": 40}]}
	var plain := pic.stars[1] # only in the first round good beginnings are golden
	for look: String in plain.looks:
		(plain.looks[look] as Node3D).visible = look == "open"
	out["star_open"] = [[_moved(plain.n.duplicate(0), Vector3.ZERO)], {"yaw": 24, "pitch": 40}]
	return out


## Four stars in one line, drawn as in the puzzle.
func _stars() -> Array:
	var at := [Vector3(-2.2, 0, 1.2), Vector3(-0.7, 0, -1.2), Vector3(0.9, 0, 1.0), Vector3(2.4, 0, -1.0)]
	var out := []
	for i in 4:
		var c := Props.who_color("orange" if i % 2 == 0 else "coral")
		var n := Vox.node([[Vector3(0, 0.05, 0), Vector3(1.3, 0.1, 1.3), c.darkened(0.25)], [Vector3(0, 0.12, 0), Vector3(1.0, 0.1, 0.36), c, true], [Vector3(0, 0.12, 0), Vector3(0.36, 0.1, 1.0), c, true], [Vector3(0, 0.13, 0), Vector3(0.7, 0.1, 0.7), c, true]], 0.02)
		n.position = at[i]
		out.append(n)
		if i < 3:
			var d: Vector3 = at[i + 1] - at[i]
			var l := Vox.node([[Vector3.ZERO, Vector3(d.length() - 1.0, 0.12, 0.30), Color(1.0, 0.86, 0.40), true]], 0.0)
			l.position = at[i] + d * 0.5
			l.rotation.y = -atan2(d.z, d.x)
			out.append(l)
	return out


func _cliff(lv: Cliff) -> Dictionary:
	for who: String in ["orange", "coral"]:
		lv.set_state("tool_" + who, {"taken": true})
	var w: FreeWall = lv.cliffs[0]
	var bow: FreeWall = lv.cliffs.filter(func(q): return q.cl().kind == "bow")[0]
	var iron: FreeWall = lv.cliffs.filter(func(q): return q.cl().kind != "bow")[0]
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 5
	var b := []
	for x in 3:
		for y in 3:
			if x == 0 and y == 2 or x == 2 and y == 0:
				w._smooth(b, Vector3(x - 1, y - 1, 0), rnd)
			else:
				w._rough(b, Vector3(x - 1, y - 1, 0), rnd)
	var smooth := []
	for x in 2:
		for y in 2:
			w._smooth(smooth, Vector3(x, y, 0), rnd)
	var m: Machines3.SnowRun = lv.parts.puzzle
	var eagle: Swooper = lv.parts.eagle_a
	for id: String in ["wolf_1", "ram"]:
		lv.set_state(id, {"mode": "prowl", "hp": 3})
	eagle.visible = true
	eagle.set_process(false)
	eagle._body.rotation = Vector3.ZERO
	for i in 2:
		eagle._wings[i].rotation.z = 0.32 * (-1.0 if i == 0 else 1.0)
	var b_: Balloon = lv.parts.balloon_a
	b_.set_process(false)
	b_._top.visible = true
	b_._veil.albedo_color.a = 1.0
	b_._veil.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	b_._flame.visible = true
	await wait(0.3)
	var rope := Vox.node((bow._ropes[0].get_child(0) as MeshInstance3D).mesh.get_meta("boxes").filter(func(q): return q[0].y > -1.75).map(func(q): return [q[0], q[1] * Vector3(1.5, 1.0, 1.5), q[2]]), 0.02)
	var face := func(n: Node3D) -> float: return -rad_to_deg(n.global_rotation.y)
	return {
		"rock_wall": [[Vox.node(b, 0.035)], {"yaw": 24, "pitch": 6}],
		"smooth_wall": [[Vox.node(smooth, 0.03)], {"yaw": 24, "pitch": 6}],
		"rope": [_mark(bow).map(func(q): return _loose(q)) + [rope], {"yaw": 24, "pitch": 4}],
		"target": [_mark(bow), {"yaw": 24, "pitch": 4}],
		"bolt": [_mark(iron), {"yaw": 24, "pitch": 6}],
		"peg": [_mark(iron), {"yaw": 24, "pitch": 6}],
		"balloon": [[lv.parts.balloon_a], {"yaw": 24, "pitch": 6}],
		"wolf": [[lv.parts.wolf_1._body], {"yaw": 34 + face.call(lv.parts.wolf_1._body), "pitch": 12}],
		"ram": [[lv.parts.ram._body], {"yaw": 34 + face.call(lv.parts.ram._body), "pitch": 12}],
		"eagle": [[eagle._body], {"yaw": 28, "pitch": 14}],
		"snowball": [[m._balls[0]], {"yaw": 20, "pitch": 12}],
		"basket": [_cut(m, m.to_global(m.basket(3)), 1.05, -1.0, 0.42), {"yaw": 20, "pitch": 24, "more": Glyphs.boxes(3, Vector3(0, -0.12, 0.74), 0.62, 0.10)}],
		"plank": [[m._planks[0]], {"yaw": 20, "pitch": 14}],
	}


## A copy that hangs at the origin.
func _loose(n: Node3D) -> Node3D:
	var c := MeshInstance3D.new()
	c.mesh = (n as MeshInstance3D).mesh
	return c


## What the helper can hit: a ring for the bow, a bolt for the hammer.
func _mark(w: FreeWall) -> Array:
	return w._glow[0].get_parent().get_children().filter(func(q): return q != w._glow[0])


func _falls(lv: Falls) -> Dictionary:
	var w: Crag = lv.parts.wall_a
	var f: Machines3.FrostFloor = lv.parts.puzzle
	var d: Dictionary = w._nodes[0]
	var one: int = d.ice.keys()[0]
	(d.ice[one] as Node3D).visible = true
	var c: int = f.fr().cfg.goal.find(1)
	(f._tiles[c] as Node3D).visible = true
	await _all({
		"ice": [[d.ice[one]], {"yaw": 28, "pitch": 14}],
		"ice_tile": [[f._tiles[c]], {"yaw": 24, "pitch": 34}],
	}, "falls")
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true})
	lv.set_state("boss", {"mode": "wait", "since": lv.clock, "ice": [0, 1]})
	await wait(0.6)
	return {
		"puddle": [[lv.parts.boss._pools[2][0]], {"yaw": 24, "pitch": 34}],
		"puddle_ice": [[lv.parts.boss._pools[0][1]], {"yaw": 24, "pitch": 34}],
		"shield_mark": [[lv.parts.boss._marks[0]], {"yaw": 24, "pitch": 24}],
	}


func _clockwork(lv: Clockwork) -> Dictionary:
	var w: Crag = lv.parts.wall_a
	var y: Machines3.HeavyYard = lv.parts.puzzle
	await _all({
		"cog": [[w._nodes[0].wheels[0]], {"yaw": 24, "pitch": 4}],
		"brass": [[y._weights[0]], {"yaw": 28, "pitch": 18}],
		"brass_grey": [[y._weights[1]], {"yaw": 28, "pitch": 18}],
		"hook_ring": [[_hook_ring()], {"yaw": 24, "pitch": 6}],
	}, "clockwork")
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true})
	lv.set_state("boss", {"mode": "tick", "since": lv.clock})
	await wait(0.3)
	return {
		"box_orange": [[lv.parts.boss._box[0]], {"yaw": 28, "pitch": 18}],
		"box_coral": [[lv.parts.boss._box[1]], {"yaw": 28, "pitch": 18}],
		"lane": [[Vox.node([[Vector3(0, 0, -1.3), Vector3(5.0, 0.08, 0.20), Color(1.0, 0.92, 0.62), true], [Vector3(0, 0, 1.3), Vector3(5.0, 0.08, 0.20), Color(1.0, 0.92, 0.62), true], [Vector3(-2.4, 0, 0), Vector3(0.20, 0.08, 2.6), Color(1.0, 0.92, 0.62), true], [Vector3(2.4, 0, 0), Vector3(0.20, 0.08, 2.6), Color(1.0, 0.92, 0.62), true], [Vector3(0, -0.10, 0), Vector3(5.2, 0.12, 2.9), Color(0.50, 0.34, 0.22)]], 0.0)], {"yaw": 24, "pitch": 36}],
	}


## The golden ring the hook flies to.
func _hook_ring() -> Node3D:
	var b := [[Vector3(0, 0.42, 0.20), Vector3(0.34, 0.24, 0.36), Props.GREY_D]]
	for k in 10:
		var a := TAU * k / 10.0
		b.append([Vector3(cos(a) * 0.36, sin(a) * 0.36 + 0.06, 0.34), Vector3(0.24, 0.24, 0.17), Props.GOLD if k % 2 else Props.GOLD.lightened(0.2)])
	return Vox.node(b, 0.02)


func _tree(lv: ElderTree) -> Dictionary:
	var w: Crag = lv.parts.wall_a
	var t: Machines3.NutTrunks = lv.parts.puzzle
	var leaf: Array = w._nodes[0].leaves.filter(func(q): return (q[0].get_child(0) as Node3D).scale.x > 0.9)
	await _all({
		"leaf": [[leaf[0][0]], {"yaw": 28, "pitch": 18}],
		"nut": [[t._nut(1)], {"yaw": 18, "pitch": 12}],
		"trunk": [_trunk(t), {"yaw": 18, "pitch": 14}],
		"trunk_right": [_trunk(t, 1), {"yaw": 18, "pitch": 14}],
		"trunk_empty": [_trunk(t, -1), {"yaw": 18, "pitch": 14}],
	}, "tree")
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true})
	lv.set_state("boss", {"mode": "throw", "since": lv.clock, "hp": 2})
	await wait(0.4)
	return {
		"flower": [[lv.parts.boss._flower], {"yaw": 14, "pitch": 6}],
		"big_leaf": [[lv.parts.boss._leaf], {"yaw": 20, "pitch": 6}],
		"big_nut": [[_moved(lv.parts.boss._big.duplicate(0), Vector3.ZERO)], {"yaw": 20, "pitch": 14}],
		"round_nut": [[Vox.node(KingNutkin._nut_boxes(0), 0.03)], {"yaw": 20, "pitch": 14}],
		"prickly_nut": [[Vox.node(KingNutkin._nut_boxes(1), 0.03)], {"yaw": 24, "pitch": 18}],
		"blue_field": [[_red(Warn.lane(1.4, 2.8).cool())], {"yaw": 24, "pitch": 40}],
	}


## One hollow trunk with its nuts, or with three of the kind `only`, or with none at all.
func _trunk(t: Machines3.NutTrunks, only := -2) -> Array:
	var at := t.to_global(t.trunk(0))
	var bark: Node3D = _cut(t, at, 1.25)[0]
	if only != -2: # without what lies in it
		bark = Vox.node((bark as MeshInstance3D).mesh.get_meta("boxes").filter(func(b): return absf(b[0].x) > 0.6 or b[0].z < -0.3 or b[0].y < 0.4), 0.03)
		return [_moved(bark, at)] + range(t.nl().deep if only >= 0 else 0).map(func(i): return _moved(t._nut(only), t.to_global(t.spot(i))))
	return [_moved(bark, at)] + _near(t, at, 0.9).filter(func(g): return g.global_position.y > at.y + 0.3)


func _giant(lv: Giant) -> Dictionary:
	var w: Crag = lv.parts.wall_a
	var t: Machines3.TotemPole = lv.parts.puzzle
	(w._nodes[0].gems[0][0] as MeshInstance3D).material_override = Vox.glow(Color(1.0, 0.76, 0.12), 2.2)
	await _all({
		"sunstone": [[w._nodes[0].gems[0][0]], {"yaw": 24, "pitch": 8, "more": _frame_of(w._nodes[0].gems[0][0])}],
		"light_stone": [[w._nodes[0].stones[0][0]], {"yaw": 28, "pitch": 14}],
		"totem": [t._stones.duplicate(), {"yaw": 20, "pitch": 6}],
		"totem_right": [range(4).map(func(k): return _moved(Machines3.TotemPole.stone(k), Vector3(0, k * Machines3.TotemPole.H, 0))), {"yaw": 20, "pitch": 6}],
	}, "giant")
	lv.skip_to_boss()
	lv.set_state("pack_boss", {"on": true})
	lv.set_state("boss", {"mode": "stand", "since": lv.clock, "hp": 3})
	await wait(0.4)
	var b: Grum = lv.parts.boss
	b.set_process(false)
	(b._gems[0] as MeshInstance3D).material_override = Vox.glow(Color(1.0, 0.76, 0.12), 2.2)
	var k: int = Grum.slot(b.state.stones[0])
	return {
		"rising_stone": [[b._body_[k]], {"yaw": 28, "pitch": 20}],
		"light_gem": [[b._gems[0]], {"yaw": 24, "pitch": 8, "more": Glyphs.boxes(0, b._gems[0].global_position + Vector3(0, 1.3, 0.1), 0.95, 0.12)}],
		"sun_strip": [[Vox.node([[Vector3.ZERO, Vector3(4.6, 0.10, 2.2), Color(1.0, 0.86, 0.42), true], [Vector3(0, -0.1, 0), Vector3(5.2, 0.14, 2.8), Color(0.42, 0.62, 0.26)]], 0.0)], {"yaw": 24, "pitch": 34}],
	}


## The dark plate behind a crystal on the wall.
func _frame_of(n: Node3D) -> Array: return [[n.global_position + Vector3(0, 0, 0.10), Vector3(1.24, 1.24, 0.20), Color(0.25, 0.26, 0.28)]]
