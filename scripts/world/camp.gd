class_name Camp
extends Node3D
## The camp: background of the home screen and the shared 3D character lobby.

var terrain: Terrain
var avatars := {}
var _stones := [{}, {}] ## for each place the stones to stand on, in both colours
var _four := [{}, {}, {}, {}] ## the same for a room for four: figure -> stones in its colour, "" -> without one. Each is built when somebody first stands there
var _corners: Array[Node3D] = [] ## flowers at the left and the right in front
var _many := 2 ## for so many it is laid out
var _slide := 1.0 ## 0 to 1: on the way there
var _due: Array[String] = [] ## they wave as soon as their place has come up
var _stood := ["", "", "", ""] ## the figure that stood on each place just now
var cam: Camera3D
var _view := "home"
var _t := 0.0
var _look := Vector3.ZERO
var _cam_v := Vector3.ZERO
var _look_v := Vector3.ZERO
var _emote_wait := 3.0

const VIEWS := {
	"home": [Vector3(-0.35, 2.05, 6.9), Vector3(-0.35, 1.72, 0.0), 40.0],
	"lobby": [Vector3(0, 2.75, 8.3), Vector3(0, 1.95, 0), 40.0],
	"lobby4": [Vector3(0, 3.10, 10.7), Vector3(0, 2.24, 0), 40.0], # from further back, so that four fit in
}
const SPOTS := [Vector3(-1.95, 1.44, 1.6), Vector3(1.95, 1.44, 1.6)] ## the places in the camp: the owner of the room, and the friend or the AI
const SPOTS4 := [Vector3(-3.78, 1.36, 1.6), Vector3(-1.26, 1.36, 1.6), Vector3(1.26, 1.36, 1.6), Vector3(3.78, 1.36, 1.6)] ## in a room for four
const SLIDE := 1.5 ## seconds until there is room for four, or only for two again
const HOME_SPOTS := {"orange": Vector3(1.95, 1.0, 2.0), "coral": Vector3(0.72, 1.0, 2.5)}


func _ready() -> void:
	Atmosphere.add(self, Vector3(-44, -42, 0))
	Atmosphere.clouds(self, Vector3(0, 6, 0))
	_ground()
	_props()
	for who: String in ["orange", "coral"]:
		for i in 2:
			var ped := Props.pedestal(Props.GOLD if who == "orange" else Props.CORAL)
			ped.position = Vector3(SPOTS[i].x, 1.0, SPOTS[i].z)
			ped.scale = Vector3(0.74, 1, 0.74)
			ped.visible = false
			add_child(ped)
			_stones[i][who] = ped
		var a := Avatar.create(who)
		a.position = HOME_SPOTS[who]
		add_child(a)
		avatars[who] = a
	cam = Camera3D.new()
	cam.fov = 40
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.make_current()
	cam.position = VIEWS.home[0]
	_look = VIEWS.home[1]
	cam.look_at(_look)


func _ground() -> void:
	terrain = Terrain.new()
	add_child(terrain)
	var t := terrain
	t.fill(-13, -9, 12, 9, 1)
	# cliffs on the left and behind
	for x in range(-13, 1):
		for z in range(-13, -6):
			var h := 3 + int((-z - 7) * 0.6) + (1 if (x * 3 + z * 5) % 4 == 0 else 0) - maxi(0, x + 3)
			t.put(x, z, maxi(h, 1))
	for z in range(-6, 3):
		for x in range(-13, -8):
			t.put(x, z, 3 + (1 if x < -10 else 0) + (1 if (x + z) % 3 == 0 else 0) - (1 if z > 0 else 0))
	for p: Vector2i in [Vector2i(-7, -6), Vector2i(-6, -6)]:
		t.put(p.x, p.y, 2, "path")
	# far islands with waterfalls across the lake
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 9:
		var cx := -26 + i * 8 + r.randi_range(-2, 2)
		var cz := -34 + r.randi_range(-6, 4)
		var top := r.randi_range(4, 10)
		var rad := r.randi_range(3, 5)
		for x in range(cx - rad, cx + rad):
			for z in range(cz - rad, cz + rad):
				var d := maxi(absi(x - cx), absi(z - cz))
				t.put(x, z, maxi(1, top - d - r.randi_range(0, 1)))
	t.build()
	t.add_water(Rect2(-60, -60, 120, 75), Vector3(0.2, 0, 0.25))
	for f: Array in [[Vector3(9.5, 3.4, -27.4), 3.0, 7.6], [Vector3(17, 2.6, -26.0), 2.0, 6.0], [Vector3(-7, 2.2, -28), 2.0, 5.4]]:
		var w := Props.waterfall(f[1], f[2])
		w.position = f[0]
		add_child(w)
		var m := Fx.mist(f[1])
		m.position = Vector3(f[0].x, -0.2, f[0].z + 0.4)
		add_child(m)


func _at(n: Node3D, at: Vector3, turn := 0.0, size := 1.0) -> Node3D:
	n.position = at
	n.rotation.y = turn
	n.scale *= size
	return n


func _props() -> void:
	var tent := Props.tent()
	tent.position = Vector3(-0.2, 1, -3.9)
	tent.rotation.y = 0.45
	tent.scale = Vector3.ONE * 0.95
	add_child(tent)
	var fire := Props.campfire()
	fire.position = Vector3(1.5, 1, -1.9)
	fire.scale = Vector3.ONE * 0.8
	add_child(fire)
	for b: Array in [[Vector3(0.0, 1, -1.5), 0.2], [Vector3(3.1, 1, -1.7), -0.25]]:
		var bench := Props.bench()
		bench.position = b[0]
		bench.rotation.y = b[1]
		bench.scale = Vector3.ONE * 0.8
		add_child(bench)
	var arch := Props.arch()
	arch.position = Vector3(-6.3, 2.0, -5.72)
	arch.scale = Vector3.ONE * 0.62
	add_child(arch)
	for d in Props.gate_doors():
		d.scale = Vector3.ONE * 0.62
		d.position = arch.position
		add_child(d)
	var steps := []
	for i in 4: # stairs up to the golden gate
		var h := 1.0 - i * 0.25
		steps.append([Vector3(-6.2 + i * 0.12, 1.0 + h * 0.5, -4.72 + i * 0.44), Vector3(2.5, h, 0.46), Color(0.70, 0.64, 0.70).darkened((i % 2) * 0.05), false, "stone"])
	for q: Array in [[-7.75, -4.3, 0.95, 0.72], [-7.6, -3.3, 0.7, 0.55], [-4.7, -4.4, 0.8, 0.6]]: # with blocks beside them
		steps.append([Vector3(q[0], 1.0 + q[2] * 0.5, q[1]), Vector3(q[3], q[2], q[3] * 1.1), Props.GREY.darkened(0.06), false, "stone"])
	add_child(Vox.node(steps, 0.05))
	add_child(_at(Props.stepping_stones([Vector2(0.1, 2.9), Vector2(-0.5, 4.0), Vector2(0.5, 4.9), Vector2(-0.2, 5.9), Vector2(0.9, 0.6), Vector2(0.4, -0.5), Vector2(-0.9, 1.3), Vector2(-4.7, -2.7), Vector2(-3.8, -2.0), Vector2(-4.4, -1.1)]), Vector3(0, 1, 0)))
	add_child(_at(Props.lamp_post(), Vector3(5.6, 1, -2.3), 0.15))
	add_child(_at(Props.barrel(), Vector3(6.5, 1, -1.7)))
	add_child(_at(Props.crate(1.15), Vector3(7.7, 1, -2.6), -0.2))
	add_child(_at(Props.crate(0.75), Vector3(7.6, 2.15, -2.7), 0.35))
	var roll := [] # a sleeping bag, rolled up on the crate beside the tent
	for q: Array in [[0.40, 0.22], [0.22, 0.40], [0.34, 0.34]]:
		roll.append([Vector3.ZERO, Vector3(0.86, q[0], q[1]), Props.TEAL.darkened(0.25), false, "cloth"])
		for x: float in [-0.25, 0.25]:
			roll.append([Vector3(x, 0, 0), Vector3(0.09, q[0] + 0.04, q[1] + 0.04), Props.TEAL.lightened(0.15), false, "cloth"])
	add_child(_at(Vox.node(roll, 0.02), Vector3(-2.9, 1.98, -3.0), 0.3))
	var rails := []
	for q: Array in [[-7.6, -1.2, 1.35], [-7.4, 0.8, 1.45], [8.2, -0.6, 1.2]]:
		rails.append(Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 1, q[1])))
	Props.scatter(self, Props.fence_mesh(), rails)
	for l: Vector3 in [Vector3(-7.75, 1.95, -4.3), Vector3(-4.7, 1.8, -4.4), Vector3(4.4, 1, -4.2)]:
		var lan := Props.lantern()
		lan.position = l
		add_child(lan)
	for c: Array in [[Vector3(7.6, 1, 0.2), 1.0, 0.2], [Vector3(7.5, 2, 0.1), 0.6, 0.6], [Vector3(-2.9, 1, -3.0), 0.8, 0.3], [Vector3(6.6, 1, 1.4), 0.65, -0.3]]:
		var cr := Props.crate(c[1])
		cr.position = c[0]
		cr.rotation.y = c[2]
		add_child(cr)
	for i in 2: # the corners in front, which move aside for four
		_corners.append(Node3D.new())
		add_child(_corners[i])
	for q: Array in [["purple", -3.5, 3.4, 1.2], ["white", -3.1, 4.4, 1.3], ["purple", 3.9, 3.7, 1.3], ["yellow", 3.2, 4.5, 1.1], ["white", 4.3, 2.9, 1.1], ["tuft", -4.0, 4.3, 1.4], ["tuft", 4.2, 4.6, 1.4], ["tuft", 3.6, 3.2, 1.2], ["tuft", -3.0, 3.6, 1.2], ["rock0", 4.9, 3.6, 1.35], ["rock1", -4.6, 3.6, 1.3]]:
		var mesh: Mesh = {"purple": Props.flower_mesh(Color(0.70, 0.45, 0.95), Color(0.85, 0.65, 1.0)), "white": Props.flower_mesh(Color(1, 0.98, 0.94)), "yellow": Props.flower_mesh(Color(1.0, 0.80, 0.12), Color(1.0, 0.60, 0.1)), "tuft": Props.tuft_mesh(), "rock0": Props.rock_mesh(0), "rock1": Props.rock_mesh(1)}[q[0]]
		Props.scatter(_corners[0 if q[1] < 0.0 else 1], mesh, [Transform3D(Basis(Vector3.UP, q[1] if not q[0].begins_with("rock") else 0.4).scaled(Vector3.ONE * float(q[3])), Vector3(q[1], 1, q[2]))], q[0] != "tuft", "soft")
	var trees := [[], [], []]
	for p: Array in [[-11, 4, 0], [-8.4, 3, -4], [-3, 1, -9.0], [9.5, 1, -4.5], [10.2, 1, 1.5], [-10.5, 3, 1.5], [6.8, 1, -7.2], [3.6, 1, -7.8]]:
		var i := absi(int(p[0] * 7)) % 3
		var y := terrain.height(p[0], p[2])
		trees[i].append(Transform3D(Basis(Vector3.UP, p[0]).scaled(Vector3.ONE * (0.95 + (i * 0.14))), Vector3(p[0], y, p[2])))
	var r := RandomNumberGenerator.new()
	r.seed = 8
	var far := [[], [], []]
	for k in 26: # trees on the far islands
		var x := r.randf_range(-30, 42)
		var z := r.randf_range(-40, -28)
		var y := terrain.height(x, z)
		if y > 1.5:
			far[k % 3].append(Transform3D(Basis(Vector3.UP, k).scaled(Vector3.ONE * r.randf_range(0.8, 1.3)), Vector3(floorf(x) + 0.5, y, floorf(z) + 0.5)))
	for i in 3:
		Props.scatter(self, Props.tree_mesh(i), trees[i])
		Props.scatter(self, Props.tree_mesh(i, true), far[i], false)
	decorate(self, terrain, Rect2(-13, -9, 25, 18), 0.34, 11, func(x: float, z: float): return absf(z - 1.8) < 1.9 and absf(x) < 5.4 or z > 3.2 and absf(x) < 2.6 or Vector2(x, z).distance_to(Vector2(-0.2, -3.9)) < 2.6 or Vector2(x, z).distance_to(Vector2(1.5, -1.9)) < 1.3)
	var motes := Fx.motes(Vector3(9, 2.5, 6))
	motes.position = Vector3(0, 3, 0)
	add_child(motes)
	var lv := Fx.leaves(Vector3(9, 1, 6))
	lv.position = Vector3(-3, 5.5, -2)
	add_child(lv)
	for i in 3:
		var ray := Props.sun_ray(Vector2(2.4, 16), 0.13)
		ray.position = Vector3(5 + i * 3.4, 7, -7 - i)
		ray.rotation_degrees = Vector3(0, 0, -32 - i * 4)
		add_child(ray)


## Scatters grass tufts, flowers, bushes and rocks on open grass, or on another kind of ground.
static func decorate(to: Node3D, t: Terrain, area: Rect2, density: float, seed_value: int, skip := Callable(), on := "grass") -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var sets := {"tuft": [], "purple": [], "white": [], "yellow": [], "bush": [], "rock0": [], "rock1": []}
	for x in range(int(area.position.x), int(area.end.x)):
		for z in range(int(area.position.y), int(area.end.y)):
			var c: Array = t.cols.get(Vector2i(x, z), [])
			if not c or c[1] != on or r.randf() > density:
				continue
			var px := x + r.randf_range(0.25, 0.75)
			var pz := z + r.randf_range(0.25, 0.75)
			if skip.is_valid() and skip.call(px, pz):
				continue
			var roll := r.randf()
			var kind := "tuft"
			if roll > 0.96: kind = "rock1"
			elif roll > 0.91: kind = "rock0"
			elif roll > 0.82: kind = "bush"
			elif roll > 0.72: kind = "purple"
			elif roll > 0.63: kind = "white"
			elif roll > 0.55: kind = "yellow"
			sets[kind].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.8, 1.25)), Vector3(px, c[0], pz)))
	Props.scatter(to, Props.tuft_mesh(), sets.tuft, false, "soft")
	Props.scatter(to, Props.flower_mesh(Color(0.70, 0.45, 0.95), Color(0.85, 0.65, 1.0)), sets.purple, true, "soft")
	Props.scatter(to, Props.flower_mesh(Color(1, 0.98, 0.94)), sets.white, true, "soft")
	Props.scatter(to, Props.flower_mesh(Color(1.0, 0.80, 0.12), Color(1.0, 0.60, 0.1)), sets.yellow, true, "soft")
	Props.scatter(to, Props.bush_mesh(), sets.bush, true, "optional")
	Props.scatter(to, Props.rock_mesh(0), sets.rock0, true, "optional")
	Props.scatter(to, Props.rock_mesh(1), sets.rock1, true, "optional")


static func spots() -> Array: return SPOTS4 if Net.four() else SPOTS


## Where a place is right now. When the third one comes, the first two move together to make room, and then two new places
## rise out of the ground one after the other.
func where(i: int) -> Vector3:
	var to: Vector3 = spots()[i]
	var k := clampf((_slide - (0.0 if i < 2 else 0.15 + 0.2 * (i - 1))) / 0.45, 0.0, 1.0)
	if i < 2:
		return ((SPOTS if Net.four() else SPOTS4)[i] as Vector3).lerp(to, smoothstep(0.0, 1.0, k))
	return to + Vector3(0, 2.3 * (ease(k, 0.3) + 0.10 * sin(k * PI) - 1.0), 0) # a bit too high first


## Puts the stones, and those who stand on them, where the places are.
func _lay() -> void:
	var four := Net.four()
	var wide := smoothstep(0.0, 1.0, clampf(_slide / 0.45, 0.0, 1.0))
	wide = wide if four else 1.0 - wide
	for i in spots().size():
		var at := where(i)
		for ped: Node3D in (_four if four else _stones)[i].values():
			ped.position = Vector3(at.x, 1.0 + at.y - spots()[i].y, at.z)
			ped.scale = Vector3(0.74, 1.0, 0.74).lerp(Vector3(0.62, 0.82, 0.62), wide if i < 2 else 1.0)
			ped.reset_physics_interpolation()
		var who := Net.part_at(i)
		if avatars.has(who):
			avatars[who].position = at
			avatars[who].reset_physics_interpolation()
	for i in 2:
		_corners[i].position.x = (-2.5 if i == 0 else 2.5) * wide


func _figure(who: String) -> Avatar:
	var a := Avatar.create(who)
	add_child(a)
	avatars[who] = a
	return a


## The stones of a place in a room for four. Only those in the right colour show.
func _stand(place: int, who: String) -> void:
	for w: String in _four[place]:
		_four[place][w].visible = w == who
	if not _four[place].has(who):
		var ped := Props.pedestal(Props.who_color(who) if who != "" else Props.GREY)
		add_child(ped)
		_four[place][who] = ped


## Everybody steps onto their place, as who they are now. The stones there show the colour they will have in the puzzles.
## True when somebody new stands there.
func dress() -> bool:
	var home := _view == "home"
	var many := Net.size()
	var news := false
	if many != _many:
		_slide = 1.0 if home or _stood[0] == "" else 0.0 # who only comes in now sees it as it is
		_many = many
	for who: String in Net.lobby.claims:
		if not avatars.has(who): # Cobalt and Violet as explorers of their own
			_figure(who)
	var place_of := {}
	for i in many:
		place_of[Net.part_at(i)] = i
	for who: String in avatars:
		if avatars[who].figure != Cast.figure(who):
			var turn: Vector3 = avatars[who].rotation
			avatars[who].queue_free()
			_figure(who).rotation = turn
		var place: int = place_of.get(who, -1)
		avatars[who].visible = HOME_SPOTS.has(who) if home else place >= 0
		if (home or place < 0) and HOME_SPOTS.has(who):
			avatars[who].position = HOME_SPOTS[who]
			avatars[who].reset_physics_interpolation()
	var left := Net.part_at(0) if Net.part_at(0) != "" else ("orange" if Net.part_at(1) == "" else Cast.other(Net.part_at(1)))
	for i in 4:
		if i < 2:
			for who: String in _stones[i]:
				_stones[i][who].visible = not home and many == 2 and (who == left) == (i == 0)
		if many == 4 and not home:
			_stand(i, Net.part_at(i))
		else:
			for ped: Node3D in _four[i].values():
				ped.hide()
	if home:
		for c in _corners:
			c.position.x = 0.0
	else:
		_lay()
	for i in 4:
		var part := Net.part_at(i) if i < many else ""
		var now := Cast.figure(part) if part != "" and not home else ""
		if now != _stood[i] and now != "":
			if i > 1 and _slide < 1.0:
				_due.append(part)
			else:
				celebrate(part)
			news = true
		_stood[i] = now
	return news


func show_view(v: String) -> void:
	_view = "lobby4" if v == "lobby" and Net.four() else v
	dress()


## Where the camera goes in this view. On a narrow screen from further back.
func _goal() -> Vector3:
	return VIEWS[_view][0] * Vector3(1, 1, maxf(1.0, 1.72 / get_viewport().get_visible_rect().size.aspect()))


## Where something will be on the screen when the camera has arrived.
func settled(at: Vector3) -> Vector2:
	var p := Transform3D(Basis.IDENTITY, _goal()).looking_at(VIEWS[_view][1]).affine_inverse() * at
	var half := get_viewport().get_visible_rect().size * 0.5
	return half + Vector2(p.x, -p.y) / -p.z * half.y / tan(deg_to_rad(VIEWS[_view][2]) * 0.5)


func celebrate(who: String) -> void:
	var a: Avatar = avatars[who]
	a.kick(4.0)
	a.play("wave", 0.15)
	_emote_wait = 2.6
	Fx.sparkle(self, a.global_position + Vector3(0, 1.0, 0), Props.who_color(who))
	Fx.ring(self, a.global_position + Vector3(0, 0.06, 0), Props.who_color(who), 2.4)


func _process(delta: float) -> void:
	_t += delta
	var v: Array = VIEWS[_view]
	var k := 1.0 - exp(-3.2 * delta)
	var to_ := _goal() + Vector3(sin(_t * 0.3) * 0.12, sin(_t * 0.43) * 0.05, 0) as Vector3
	var a_ := Eye.glide3(cam.position, to_, _cam_v, 0.6, delta)
	cam.position = a_[0]
	_cam_v = a_[1]
	var b_ := Eye.glide3(_look, v[1], _look_v, 0.6, delta)
	_look = b_[0]
	_look_v = b_[1]
	cam.look_at(_look)
	if _slide < 1.0 and _view != "home":
		_slide = minf(_slide + delta / SLIDE, 1.0)
		_lay()
		if _slide >= 1.0:
			for who in _due:
				if avatars.has(who) and avatars[who].visible:
					celebrate(who)
			_due.clear()
	for who: String in avatars:
		var a: Avatar = avatars[who]
		var to := cam.position - a.position
		a.rotation.y = lerp_angle(a.rotation.y, atan2(to.x, to.z) + (-0.15 * (1.0 if who == "orange" else -1.0) if _view == "home" else (0.25 if a.position.x < 0.0 else -0.25)), k)
	_emote_wait -= delta
	if _emote_wait <= 0.0:
		_emote_wait = randf_range(3.5, 6.0)
		for who: String in avatars:
			(avatars[who] as Avatar).play("idle", 0.35)
		if _view == "home":
			(avatars[["orange", "coral"].pick_random()] as Avatar).play("wave", 0.3)
	var fl := find_child("FireLight", true, false) as OmniLight3D
	if fl:
		fl.light_energy = 2.4 + sin(_t * 11.0) * 0.35 + sin(_t * 17.3) * 0.25
