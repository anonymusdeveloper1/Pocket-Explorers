class_name ShadowField
extends SpotField
## The shadow wall (MeadowLogic.Shadows): a large cloth, a row of lamps in front of it, and between them the field. Everybody's
## shadow moves over the cloth with them. The towers painted on it have to be filled exactly: then they turn to gold.

const BLOCK := 0.54 ## metres on the cloth
const TOP := 9 ## blocks it is high
const FOOT := 1.30 ## of the cloth, over the floor
const INK := Color(0.09, 0.08, 0.17)

var _shades: Array = [] ## for each of the four: [node, figure, line on top]
var _marks: Array[Node3D] = [] ## the number over each head
var _towers: Array = [] ## for each column: [how it looks when it is right, the number over it]
var _z := 0.0 ## where the cloth hangs


func d() -> MeadowLogic.Shadows: return logic() as MeadowLogic.Shadows


func _scenery() -> void:
	_z = -3.0 * CELL * 0.5 - 1.75
	var wide := 5.0 * CELL + 0.7
	var high := TOP * BLOCK + 0.85 # room for the number over the highest tower
	var b := []
	for side: float in [-1.0, 1.0]:
		b.append([Vector3(side * (wide * 0.5 + 0.22), (FOOT + high) * 0.5 + 0.2, _z - 0.10), Vector3(0.42, FOOT + high + 0.4, 0.42), Props.WOOD_D])
		b.append([Vector3(side * (wide * 0.5 + 0.22), FOOT + high + 0.55, _z - 0.10), Vector3(0.62, 0.34, 0.62), Props.GOLD])
	b.append([Vector3(0, FOOT + high + 0.16, _z - 0.10), Vector3(wide + 0.9, 0.30, 0.36), Props.WOOD])
	b.append([Vector3(0, FOOT * 0.5, _z - 0.10), Vector3(wide, FOOT, 0.34), Color(0.36, 0.30, 0.46), false, "boards"])
	add_child(Vox.node(b, 0.05))
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.albedo_color = Color(0.98, 0.87, 0.62)
	var cloth := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(wide, high, 0.06)
	m.material = skin
	cloth.mesh = m
	cloth.position = Vector3(0, FOOT + high * 0.5, _z)
	cloth.set_meta("optional", true)
	add_child(cloth)
	for x in 5: # a lamp for every column
		var p := Vector3((x - 2.0) * CELL, 0, 3.0 * CELL * 0.5 + 1.9)
		add_child(Vox.node([[p + Vector3(0, 0.18, 0), Vector3(0.70, 0.36, 0.56), Color(0.26, 0.24, 0.36)], [p + Vector3(0, 0.52, 0.04), Vector3(0.62, 0.46, 0.42), Color(0.34, 0.31, 0.46)], [p + Vector3(0, 0.52, -0.20), Vector3(0.46, 0.32, 0.08), Color(1.0, 0.90, 0.55), true]], 0.04))
	for x: float in [-2.6, 2.6]:
		var l := Props.light(Vector3(x, 2.2, 3.6), Color(1.0, 0.84, 0.56), 2.0, 9.0)
		add_child(l)
	for who: String in TeamLogic.FOUR:
		_add_shade(who)
		var n := Node3D.new()
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(n)
		Glyphs.row(n, [[str(MeadowLogic.Shadows.SIZE[TeamLogic.FOUR.find(who)])]], 0.60, Props.who_color(who).lightened(0.3))
		n.visible = false
		_marks.append(n)


## A shadow is the figure once more: flat, and black.
func _add_shade(who: String) -> void:
	var flat := Node3D.new()
	flat.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	flat.set_meta("optional", true)
	add_child(flat)
	var a := Avatar.create(who, who)
	flat.add_child(a)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = INK
	var box := AABB()
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = black
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("optional", true)
		box = box.merge(mi.get_aabb()) if box.size != Vector3.ZERO else mi.get_aabb()
	var springs := a.skeleton.get_node_or_null("Springs")
	if springs:
		springs.queue_free()
	var line := Vox.node([[Vector3.ZERO, Vector3(CELL * 0.86, 0.09, 0.05), Color.WHITE]], 0.0)
	line.set_meta("optional", true)
	line.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(line)
	_shades.append([flat, a, line, TALL[who]])


const TALL := {"orange": 1.67, "coral": 1.68, "cobalt": 1.79, "violet": 1.65} ## metres from the feet to the top of the hat


func _dress(instant: bool) -> void:
	_towers.clear()
	var b := []
	for c in d().many():
		var stone := Color(0.30, 0.28, 0.44).lightened(0.10 * (c / d().w) + 0.03 * ((c % d().w + c / d().w) % 2))
		b.append([at(c) + Vector3(0, 0.02, 0), Vector3(CELL - 0.06, 0.06, CELL - 0.06), stone, false, "stone"])
		if d().open_(c):
			for i in c / d().w: # closer to the lamps by so many
				b.append([at(c) + Vector3((i - (c / d().w - 1) * 0.5) * 0.36, 0.055, CELL * 0.5 - 0.30), Vector3(0.22, 0.05, 0.22), Color(1.0, 0.84, 0.42), true])
	b.append([Vector3(0, -0.01, 0), Vector3(d().w * CELL + 0.30, 0.06, d().h * CELL + 0.30), Color(0.44, 0.40, 0.56), false, "stone"])
	_base.add_child(Vox.node(b, 0.03))
	for y in d().h: # what every row adds
		var n := Node3D.new()
		n.position = Vector3(-d().w * CELL * 0.5 - 0.65, 0.55, (y - (d().h - 1) * 0.5) * CELL)
		_base.add_child(n)
		Glyphs.row(n, [["+%d" % y]], 0.5, Color(1.0, 0.86, 0.50))
	for i in d().cfg.shut.size():
		var c: int = d().cfg.shut[i]
		var n := Vox.node([[Vector3(0, 0.28, 0), Vector3(1.10, 0.52, 0.94), Color(0.52, 0.49, 0.66), false, "stone"], [Vector3(0.10, 0.58, -0.05), Vector3(0.66, 0.22, 0.60), Color(0.60, 0.57, 0.74), false, "stone"], [Vector3(-0.42, 0.18, 0.40), Vector3(0.40, 0.34, 0.36), Color(0.46, 0.43, 0.60), false, "stone"]], 0.06)
		n.position = at(c)
		n.rotation.y = c * 1.3
		rise(n, instant, 0.05 * i)
		block(c, 1.2, 0.9)
	var pale := Color(0.80, 0.62, 0.42)
	for x in d().w:
		var h: int = d().cfg.want[x]
		if h == 0:
			_towers.append([])
			continue
		var t := Node3D.new()
		t.position = Vector3(at(x).x, FOOT, _z + 0.05)
		var wall := []
		for y in h:
			wall.append([Vector3(0, (y + 0.5) * BLOCK, 0), Vector3(CELL * 0.86, BLOCK - 0.05, 0.03), pale.lightened(0.07 * (y % 2)), false, "plain"])
		for side: float in [-1.0, 0.0, 1.0]: # its battlements stand on top, they do not count
			wall.append([Vector3(side * CELL * 0.33, h * BLOCK + 0.09, 0), Vector3(CELL * 0.20, 0.18, 0.03), pale.darkened(0.12), false, "plain"])
		var skin := Vox.veil()
		skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		t.add_child(Vox.node(wall, 0.0, skin))
		var gold := []
		for y in h:
			gold.append([Vector3(0, (y + 0.5) * BLOCK, 0.012), Vector3(CELL * 0.86, BLOCK - 0.05, 0.03), Color(1.0, 0.72, 0.16), true])
		var full := Vox.node(gold, 0.0, Vox.glow(Color(1.0, 0.70, 0.14), 1.3))
		full.visible = false
		t.add_child(full)
		var n := Node3D.new()
		n.position = Vector3(0, h * BLOCK + 0.52, 0.10)
		t.add_child(n)
		Glyphs.row(n, [[str(h)]], 0.62, Color(1.0, 0.97, 0.88))
		rise(t, instant, 0.06 * x)
		_towers.append([full, n])


## Soft steps: between two rows the shadow grows, in the middle of one it is exactly as high as it counts.
static func _step(v: float) -> float: return floorf(v) + smoothstep(0.30, 0.70, v - floorf(v))


func _process(_delta: float) -> void:
	if level.stage != get_meta("stage", -1):
		for q: Array in _shades:
			q[0].visible = false
			q[2].visible = false
			q[1].process_mode = Node.PROCESS_MODE_DISABLED # they cost as much as four explorers
		return
	var s := range(4).map(func(k): return state.s[k] if d().rides(state.s, k) >= 0 else live[k])
	var high := d().heights(s)
	for k in 4:
		var p: Player = level.players.get(TeamLogic.FOUR[k])
		var q: Array = _shades[k]
		_marks[k].visible = p != null and not solved()
		if p == null:
			continue
		var x := p.get_global_transform_interpolated().origin
		p.crown = 0.72 if _marks[k].visible else 0.0
		_marks[k].global_position = x + Vector3(0, 2.05, 0)
		var on := d().rides(state.s, k)
		var foot := 0.0
		var from := x
		if on >= 0: # its shadow stands on that of the other
			from = (level.players[TeamLogic.FOUR[on]] as Player).get_global_transform_interpolated().origin
		var here := from - global_position
		var side := here.x / CELL + (d().w - 1) * 0.5
		var row := here.z / CELL + (d().h - 1) * 0.5
		var inside: bool = side > -0.6 and side < d().w - 0.4 and row > -0.6 and row < d().h - 0.4 and not solved()
		q[0].visible = inside
		q[2].visible = inside
		q[1].process_mode = Node.PROCESS_MODE_INHERIT if inside else Node.PROCESS_MODE_DISABLED
		if not inside:
			continue
		var more := _step(clampf(row, 0.0, d().h - 1.0))
		if on >= 0:
			foot = MeadowLogic.Shadows.SIZE[on] + more
			more = 0.0
		var h: float = MeadowLogic.Shadows.SIZE[k] + more
		var column := (_step(clampf(side, 0.0, d().w - 1.0)) - (d().w - 1) * 0.5) * CELL
		var sits: float = Shoulders.SEAT[TeamLogic.FOUR[k]] * p.avatar.sit.k # who sits has nothing below that
		var u: float = h * BLOCK / (float(q[3]) - sits)
		var broad := minf(u, 1.5)
		q[0].transform = Transform3D(Basis.from_scale(Vector3(broad, u, 0.02)), Vector3(column, FOOT + foot * BLOCK - sits * u, _z + 0.09 + 0.012 * k))
		q[1].rotation.y = p.avatar.global_rotation.y
		q[1].sit.k = p.avatar.sit.k
		if q[1].current() != p.avatar.current():
			q[1].play(p.avatar.current())
		q[1].anim.speed_scale = p.avatar.anim.speed_scale
		var up: bool = d().rider(state.s, k) >= 0 # only the top one shows how high it is
		q[2].visible = not up
		q[2].position = Vector3(column, FOOT + (foot + h) * BLOCK, _z + 0.16 + 0.01 * k)
		var c := roundi(clampf(side, 0.0, d().w - 1.0))
		var over: bool = foot + h > d().cfg.want[c] + 0.05
		q[2].material_override = Vox.glow(Color(1.0, 0.16, 0.12) if over else Props.who_color(TeamLogic.FOUR[k]), 1.6)
	for i in _towers.size():
		if _towers[i].is_empty():
			continue
		var full: bool = not active() or high[i] == d().cfg.want[i]
		if full and not _towers[i][0].visible and level.clock > 1.0:
			Sfx.play("lamp_tick", 0.9 + 0.1 * i, 0.0, global_position)
		_towers[i][0].visible = full
