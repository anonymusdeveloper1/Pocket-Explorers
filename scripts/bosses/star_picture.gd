class_name StarPicture
extends Node3D
## The stars in the floor round Ursa and the links between them, as everybody sees them. An open link
## is a row of thin dashes, a drawn one a thick band in the colour of whoever drew it (Coral's has a
## white core). The white points in the corners of a star count its open links. A dotted trail leads
## from the last star of a line to the feet of its explorer.
## Ursa says in every picture how things are (`star`, `link`, `pen`, `tie`); this moves them there.

const NAVY := Color(0.09, 0.11, 0.27)
const BAND := [Color(1.0, 0.46, 0.03), Color(1.0, 0.33, 0.52)] ## Coral's is far from the red of danger
const ICE := Color(0.62, 0.82, 1.0)
const GOLD := Color(1.0, 0.70, 0.12)
const GAP := 1.02 ## a link begins so far from the middle of its star
const CORNER := [Vector3(-0.74, 0.12, 0.74), Vector3(0.74, 0.12, -0.74), Vector3(0.74, 0.12, 0.74), Vector3(-0.74, 0.12, -0.74)]

var stars: Array[Star] = []
var _places: Array = [] ## of the stars when they are up
var links: Array[Link] = []
var _pens: Array[MultiMeshInstance3D] = []
var _ties: Array[MeshInstance3D] = []
var _band: Array = [] ## the meshes of a drawn link, one metre long: [wide, core] for Orange, Coral and gold
var _dash: StandardMaterial3D
var _next: StandardMaterial3D
var _left: StandardMaterial3D
var _t := 0.0


class Star:
	var n := Node3D.new()
	var looks := {} ## name -> what lies on the plate
	var points: Array[Node3D] = []
	var up := 0.0 ## 0 in the floor, 1 there
	var to := 0.0
	var pop := 0.0
	var look := ""
	var open := -1


class Link:
	var n := Node3D.new()
	var dash: MeshInstance3D
	var bands: Array[Node3D] = [] ## Orange's, Coral's, golden
	var a := 0
	var b := 0
	var owner := -1
	var grown := 0.0
	var back := false ## drawn from b to a
	var up := 0.0
	var to := 0.0
	var flash := 0.0
	var alone := 0.0 ## left over: its dashes swell
	var way := Vector3.ZERO
	var long := 1.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## places: where the stars are, seen from here
func build(places: Array) -> void:
	_places = places
	_dash = _shine(Color(0.24, 0.31, 0.66), 0.35)
	_next = _shine(ICE, 1.0)
	_left = _shine(Color.WHITE, 1.4)
	for k in 3:
		var c: Color = GOLD if k == 2 else BAND[k]
		_band.append([Vox.mesh([[Vector3(0.5, 0.075, 0), Vector3(1.0, 0.11, 0.46), Color.WHITE]], 0.0, _shine(c, 0.95 if k < 2 else 0.8)), Vox.mesh([[Vector3(0.5, 0.14, 0), Vector3(1.0, 0.04, 0.17 if k == 1 else 0.13), Color.WHITE]], 0.0, _shine(Color.WHITE if k == 1 else c.lightened(0.45), 1.25))])
	for v in places.size():
		var s := Star.new()
		s.n.position = places[v]
		s.n.visible = false
		add_child(s.n)
		var frame := []
		for q: float in [-0.92, 0.92]:
			frame.append([Vector3(q, 0.06, 0), Vector3(0.12, 0.13, 1.96), Color(0.38, 0.47, 0.84)])
			frame.append([Vector3(0, 0.06, q), Vector3(1.96, 0.13, 0.12), Color(0.38, 0.47, 0.84)])
		s.n.add_child(_flat(Vox.node([[Vector3(0, 0.04, 0), Vector3(1.9, 0.08, 1.9), NAVY]] + frame, 0.0)))
		var sym := _cross(0.0)
		var ex := _cross(PI * 0.25)
		s.looks = {
			"open": _pile([[sym, ICE, 0.9, 0.10]]),
			"gold": _pile([[_plus(), GOLD, 0.75, 0.085], [sym, Color(1.0, 0.96, 0.75), 1.2, 0.12]]),
			"orange": _pile([[_plus(), BAND[0], 1.0, 0.085], [sym, NAVY, 0.0, 0.12]]),
			"coral": _pile([[_plus(), BAND[1], 1.0, 0.085], [sym, Color.WHITE, 0.9, 0.12]]),
			"orange_x": _pile([[_plus(), BAND[0].darkened(0.35), 0.45, 0.085], [ex, NAVY, 0.0, 0.12]]),
			"coral_x": _pile([[_plus(), BAND[1].darkened(0.35), 0.45, 0.085], [ex, NAVY, 0.0, 0.12]]),
			"done": _pile([[sym, Color(0.24, 0.29, 0.52), 0.1, 0.10]]),
			"left": _pile([[sym, Color.WHITE, 1.5, 0.10]]),
		}
		for k: String in s.looks:
			(s.looks[k] as Node3D).visible = false
			s.n.add_child(s.looks[k])
		for c: Vector3 in CORNER:
			var p := _flat(Vox.node([[Vector3.ZERO, Vector3(0.27, 0.15, 0.27), Color.WHITE]], 0.0, _shine(Color(0.95, 0.98, 1.0), 1.1)))
			p.position = c
			s.n.add_child(p)
			s.points.append(p)
		stars.append(s)
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var box := BoxMesh.new()
		box.size = Vector3(0.16, 0.10, 0.16)
		box.material = _shine(BAND[k], 1.0)
		mm.mesh = box
		mm.instance_count = 12
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 4, 40))
		m.visible = false
		add_child(m)
		_pens.append(m)
	for v in places.size():
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1, 1, 1)
		m.mesh = box
		m.material_override = StormFx._light(Color(2.0, 1.75, 1.1))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_ties.append(m)


## Other links: a new picture. They stay in the floor until `link` calls them.
func lay(pairs: Array) -> void:
	for l in links:
		l.n.queue_free()
	links.clear()
	for e: Array in pairs:
		var l := Link.new()
		l.a = e[0]
		l.b = e[1]
		var from: Vector3 = _places[l.a]
		var to: Vector3 = _places[l.b]
		l.way = (to - from).normalized()
		l.long = from.distance_to(to) - GAP * 2.0
		l.n.position = from + l.way * GAP
		l.n.rotation.y = -atan2(l.way.z, l.way.x)
		l.n.visible = false
		var many := maxi(roundi(l.long / 0.68), 2)
		var row := []
		for i in many:
			row.append([Vector3(l.long * (i + 0.5) / many, 0.05, 0), Vector3(l.long / many * 0.60, 0.07, 0.17), Color.WHITE])
		l.dash = _flat(Vox.node(row, 0.0, _dash))
		l.n.add_child(l.dash)
		for k in 3:
			var band := Node3D.new()
			for q: Mesh in _band[k]:
				var m := _flat(MeshInstance3D.new())
				m.mesh = q
				band.add_child(m)
			band.visible = false
			l.n.add_child(band)
			l.bands.append(band)
		add_child(l.n)
		links.append(l)


# --- How things are now -------------------------------------------------------------------------------

func star(v: int, there: bool, look: String, open: int) -> void:
	var s := stars[v]
	s.to = 1.0 if there else 0.0
	if s.look != look:
		if s.looks.has(s.look):
			(s.looks[s.look] as Node3D).visible = false
		s.look = look
		(s.looks[look] as Node3D).visible = true
	if s.open != open:
		s.open = open
		for i in 4:
			s.points[i].visible = i < open


## how: "dash", "next" (the local explorer can draw it now), "left" (nobody can), "lit" (all of it shines).
func link(i: int, there: bool, owner: int, back: bool, how: String, instant := false) -> void:
	var l := links[i]
	l.to = 1.0 if there else 0.0
	if l.owner != owner:
		l.owner = owner
		l.back = back
		l.grown = 1.0 if instant else 0.0
		for k in 3:
			l.bands[k].visible = k == owner
	l.dash.visible = owner < 0 or l.grown < 1.0
	l.alone = 1.0 if how == "left" and owner < 0 else 0.0
	l.dash.material_override = _left if how == "left" else (_next if how == "next" else _dash)


func pop(v: int, k := 1.0) -> void: stars[v].pop = k
func flash_link(i: int, k := 1.0) -> void: links[i].flash = k
## The colour in which the links shine that you can draw now.
func yours(k: int) -> void:
	_next.albedo_color = BAND[k].lightened(0.25)
	_next.emission = _next.albedo_color


func pen(k: int, on: bool, from := Vector3.ZERO, to := Vector3.ZERO) -> void:
	var m := _pens[k]
	var way := to - from
	way.y = 0.0
	var long := way.length() - 1.1
	m.visible = on and long > 0.3
	if not m.visible:
		return
	var n := clampi(ceili(long / 0.55), 1, 12)
	var dir := way.normalized()
	m.multimesh.visible_instance_count = n
	for i in n:
		var u := fposmod((i + _t * 2.2) / n, 1.0)
		m.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (sin(u * PI) * 0.6 + 0.4)), from + dir * (1.1 + long * u) + Vector3(0, 0.10, 0)))


## A thread of light from a star to a place (in the world); k: how far it has come, 0 is none.
func tie(v: int, to: Vector3, k: float, strong := 1.0) -> void:
	var m := _ties[v]
	m.visible = k > 0.01
	if not m.visible:
		return
	var a := stars[v].n.global_position + Vector3(0, 0.18, 0)
	var b := a.lerp(to, k)
	var thick := (0.10 + 0.03 * sin(_t * 37.0 + v * 2.0)) * strong
	m.global_transform = Transform3D(Basis.looking_at(b - a, Vector3.UP).scaled_local(Vector3(thick, thick, a.distance_to(b))), (a + b) * 0.5)


## Where a drawn band is, for things that fall off it.
func blocks(owner: int, step := 0.55) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for l in links:
		if l.owner == owner:
			for i in int(l.long / step):
				out.append(l.n.position + l.way * step * (i + 0.5))
	return out


func _process(delta: float) -> void:
	_t += delta
	var pulse := 0.5 + 0.5 * sin(_t * 6.0)
	_next.emission_energy_multiplier = 0.35 + pulse * 0.9
	_left.emission_energy_multiplier = 1.6 if fmod(_t, 0.36) < 0.2 else 0.15
	for s in stars:
		s.up = move_toward(s.up, s.to, delta * 3.4)
		s.pop = move_toward(s.pop, 0.0, delta * 3.0)
		s.n.visible = s.up > 0.01
		if s.n.visible:
			var k := _spring(s.up) if s.to > 0.5 else s.up
			s.n.scale = Vector3(k, 1.0, k) * (1.0 + s.pop * 0.22 * sin(s.pop * PI))
			s.n.rotation.y = (1.0 - s.up) * 1.6
			s.n.position.y = -0.3 * (1.0 - s.up) + sin(minf(s.up, 1.0) * PI) * 0.35 + s.pop * 0.10
			var beat := 1.0 + 0.16 * pulse if s.look in ["orange", "coral", "gold"] else 1.0
			(s.looks[s.look] as Node3D).scale = Vector3(1, beat, 1)
			for i in 4:
				s.points[i].scale = Vector3.ONE * (1.0 + (0.35 * pulse if s.look == "left" else 0.0))
	for l in links:
		l.up = move_toward(l.up, l.to, delta * 4.0)
		l.flash = move_toward(l.flash, 0.0, delta * 1.6)
		l.n.visible = l.up > 0.01
		if not l.n.visible:
			continue
		l.dash.scale = Vector3(1, 1.0 + l.alone * 0.6, l.up * (1.0 + l.alone * (1.0 + pulse * 0.6)))
		if l.owner >= 0:
			l.grown = minf(l.grown + delta * 4.6, 1.0)
			var band := l.bands[l.owner]
			var g := 1.0 - pow(1.0 - l.grown, 2.0)
			var wide := l.up * (1.0 + (1.0 - l.grown) * 0.9 + l.flash * 0.8)
			band.scale = Vector3(maxf(l.long * g, 0.01), 1.0 + l.flash * 1.4, wide)
			band.position.x = l.long * (1.0 - g) if l.back else 0.0
			band.position.y = 0.02 + l.flash * 0.05


# --- Building -------------------------------------------------------------------------------------------

static func _spring(u: float) -> float: return 1.0 + sin(u * PI * 1.5) * (1.0 - u) * 0.55 if u > 0.35 else u / 0.35 * 0.9


static func _shine(c: Color, power: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = power
	m.roughness = 0.7
	return m


static func _flat(n: MeshInstance3D) -> MeshInstance3D:
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Several flat shapes on top of each other: [boxes, colour, how it shines, height]
static func _pile(rows: Array) -> Node3D:
	var n := Node3D.new()
	for r: Array in rows:
		var b := []
		for q: Array in r[0]:
			b.append([Vector3(q[0].x, r[3], q[0].y), Vector3(q[1].x, 0.05, q[1].y), Color.WHITE])
		var m := _flat(Vox.node(b, 0.0, _shine(r[1], r[2])))
		m.rotation.y = r[0][0][2] if r[0][0].size() > 2 else 0.0
		n.add_child(m)
	return n


## A star of blocks: a cross with a thick middle. Turned by 45 degrees and thinner it says "no".
static func _cross(turn: float) -> Array:
	if turn > 0.0:
		return [[Vector2.ZERO, Vector2(1.36, 0.28), turn], [Vector2.ZERO, Vector2(0.28, 1.36)]]
	return [[Vector2.ZERO, Vector2(1.16, 0.36)], [Vector2.ZERO, Vector2(0.36, 1.16)], [Vector2.ZERO, Vector2(0.74, 0.74)]]


## A plate without its corners, so the points stay on dark ground.
static func _plus() -> Array: return [[Vector2.ZERO, Vector2(1.74, 1.02)], [Vector2.ZERO, Vector2(1.02, 1.74)]]
