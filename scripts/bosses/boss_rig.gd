class_name BossRig
extends Node3D
## Moves the body of a boss. Nothing here is a recorded animation: every joint is a spring that
## runs after its goal. Heavy parts are firm, light ones late and loose, so they swing out when it
## stops. Feet are set down on the ground and stay there until the body has moved on.
## Each boss has a rig of its own that fills in `joints` and `poses` and says in `_move` how its
## bones follow them. The models come from tools/build_bosses.py; all their bones lie alike, so
## `_turn` turns a bone round the axes of the model: X to its left, Y up, Z ahead.

var kind := ""
var joints := {} ## what a pose is made of: name -> [turns per second, 1 = no swinging out]
var poses := {} ## pose -> {joint: goal}; what is missing is 0
var gaze := Vector3.INF ## what it looks at, or INF
var on_step := Callable() ## called with (number, place, strength) whenever a foot comes down
var charge := 0.0
var rage := 0.0
var crown := 0.0
var asleep := 0.0 ## 1: lines and eyes are almost dark
var gold_off := false ## the golden thing is gone
var size := 1.0 ## how much bigger than its model it is
var short := 0.62 ## how much a leg can fold up when the body goes down
var freeze := 0.0 ## seconds it stands still after a hard hit
var skin: ShaderMaterial
var bones: Skeleton3D
var _skin: Skin
var feet: Array[Foot] = []

var a := {} ## where the springs are now
var speed := Vector3.ZERO ## how fast it moves, smoothed
var push := Vector3.ZERO ## how fast that changes
var ahead := 0.0
var aside := 0.0
var spin := 0.0 ## how fast it turns
var _i := {} ## bone -> number
var _g: Array[Basis] = [] ## how the bones lie at rest
var _home: Array[Vector3] = []
var _rest := {} ## bone -> its place at rest in the model
var _s := {} ## the springs
var _was := Vector3.INF
var _yaw_was := 0.0
var _t := 0.0
var _run := 0.0
var _flash := 0.0
var _look := Vector2.ZERO
var _pose := ""


class Spring:
	var x := 0.0
	var v := 0.0
	var w := 1.0
	var d := 1.0

	func _init(turns: float, damp: float) -> void:
		w = turns * TAU
		d = damp

	func go(goal: float, dt: float, quick := 1.0) -> float: # stays calm at any frame rate
		var k := w * quick
		var f := 1.0 + 2.0 * dt * d * k
		var hoo := dt * k * k
		var inv := 1.0 / (f + dt * hoo)
		var x0 := x
		x = (f * x + dt * v + dt * hoo * goal) * inv
		v = (v + hoo * (goal - x0)) * inv
		return x


## A foot that stands on the ground. When the body has gone too far it takes a step.
class Foot:
	var leg := "" ## the bone at the hip
	var foot := "" ## the bone above the sole, "" for none
	var group := 0 ## feet of the same group step together, one group at a time
	var home := Vector3.ZERO ## where the sole is at rest, in the model
	var at := Vector3.ZERO ## where it stands, in the world
	var from := Vector3.ZERO
	var t := -1.0 ## how far its step is, below 0 it stands
	var high := 0.0
	var free := 0.0 ## 1: the leg hangs instead of standing
	var hang := 0.0 ## how far a hanging leg points ahead
	var out := Vector3.ZERO ## the sole is set down this far from its usual place


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # it is placed anew in every picture


func _ready() -> void:
	var m := (load("res://assets/bosses/%s.glb" % kind) as PackedScene).instantiate()
	add_child(m)
	bones = m.find_children("*", "Skeleton3D", true, false)[0]
	for i in bones.get_bone_count():
		var r := bones.get_bone_global_rest(i)
		_i[bones.get_bone_name(i)] = i
		_g.append(r.basis.orthonormalized())
		_home.append(bones.get_bone_rest(i).origin)
		_rest[bones.get_bone_name(i)] = r.origin
	var mesh: MeshInstance3D = m.find_children("*", "MeshInstance3D", true, false)[0]
	var old: StandardMaterial3D = mesh.mesh.surface_get_material(0)
	skin = ShaderMaterial.new()
	skin.shader = preload("res://shaders/boss.gdshader")
	skin.set_shader_parameter("skin", old.albedo_texture)
	skin.set_shader_parameter("lines", old.emission_texture)
	mesh.material_override = skin
	mesh.extra_cull_margin = 3.0 # it reaches further than at rest
	for k: String in joints:
		_s[k] = Spring.new(joints[k][0], joints[k][1])
	for k: Array in [["yaw", 1.4, 0.80], ["roll", 1.7, 0.50], ["squash", 3.0, 0.32], ["look_y", 2.2, 0.85], ["look_p", 2.2, 0.85], ["hop", 2.4, 0.28], ["nod", 2.0, 0.40], ["dip", 2.6, 0.42]]:
		if not _s.has(k[0]):
			_s[k[0]] = Spring.new(k[1], k[2])
	for k: String in _s:
		a[k] = 0.0
	_skin = mesh.skin.duplicate()
	_setup()
	mesh.skin = _skin


## For the rig of one boss: more springs, feet, chains.
func _setup() -> void: pass


## For the rig of one boss: turns the bones after the springs in `a`.
func _move(_dt: float) -> void: pass


# --- Things that happen to it --------------------------------------------------------------------

## Starts anew at a place, without swinging in from somewhere.
func place(at: Vector3, yaw: float, pose := "") -> void:
	_was = at
	speed = Vector3.ZERO
	push = Vector3.ZERO
	_yaw_was = yaw
	for k: String in _s:
		_s[k].v = 0.0
		_s[k].x = float(poses.get(pose, {}).get(k, 0.0)) if joints.has(k) else (yaw if k == "yaw" else 0.0)
		a[k] = _s[k].x
	gold_off = false
	asleep = 0.0
	global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3.ONE * size), at)
	for f in feet:
		f.t = -1.0
		f.at = global_transform * Vector3(f.home.x, 0, f.home.z)


## Gives a joint a knock; it swings out by itself.
func knock(joint: String, v: float) -> void: _s[joint].v += v


func hit(strength := 1.0) -> void:
	_flash = 1.0
	freeze = 0.09 * strength
	knock("squash", -2.4 * strength)
	knock("hop", 4.2 * strength)
	knock("nod", -5.0 * strength)


func thump(strength := 1.0) -> void: # it comes down hard
	knock("squash", -4.0 * strength)
	knock("dip", 5.0 * strength)
	knock("nod", 4.0 * strength)
	knock("hop", 2.0 * strength)


# --- Every picture -------------------------------------------------------------------------------

## at: the point between its feet; pose: a name of `poses`; quick: how fast it takes the pose
func step(dt: float, at: Vector3, yaw: float, pose: String, quick := 1.0) -> void:
	_pose = pose
	if _was == Vector3.INF:
		place(at, yaw, pose)
	if freeze > 0.0: # a hard hit: it hangs for a blink, shaking
		freeze -= dt
		_t += dt
		global_position = at + Vector3(sin(_t * 90.0), 0, cos(_t * 77.0)) * 0.05
		_glow(dt)
		return
	dt = clampf(dt, 0.0001, 0.05)
	_t += dt
	var v := (at - _was) / dt if at.distance_to(_was) < 6.0 else Vector3.ZERO
	_was = at
	var before := speed
	speed = speed.lerp(v, 1.0 - exp(-12.0 * dt))
	push = push.lerp((speed - before) / dt, 1.0 - exp(-9.0 * dt))
	var y := go("yaw", _s.yaw.x + angle_difference(_s.yaw.x, yaw), dt)
	spin = lerpf(spin, (y - _yaw_was) / dt, 1.0 - exp(-10.0 * dt))
	_yaw_was = y
	ahead = speed.dot(Vector3(sin(y), 0, cos(y)))
	aside = speed.dot(Vector3(cos(y), 0, -sin(y)))
	var goals: Dictionary = poses.get(pose, {})
	for k: String in joints:
		go(k, goals.get(k, 0.0), dt, quick)
	for k: String in ["squash", "hop", "nod", "dip"]:
		go(k, 0.0, dt)
	var squash := maxf(1.0 + a.squash, 0.5)
	global_transform = Transform3D(Basis(Vector3.UP, y).scaled_local(Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash)) * size), at)
	_move(dt)
	if _i.has("Gold"):
		if gold_off:
			bones.set_bone_pose_scale(_i.Gold, Vector3.ONE * 0.001)
		else:
			bones.set_bone_pose_scale(_i.Gold, Vector3.ONE)
	_glow(dt)


func _glow(dt: float) -> void:
	_flash = maxf(_flash - dt * 5.0, 0.0)
	_run = fmod(_run + dt * (4.0 + charge * 16.0 + rage * 2.0) * (1.0 - asleep * 0.8), TAU * 100.0)
	skin.set_shader_parameter("run", _run)
	skin.set_shader_parameter("charge", charge)
	skin.set_shader_parameter("rage", rage)
	skin.set_shader_parameter("flash", _flash)
	skin.set_shader_parameter("crown", crown)
	var breath := 1.0 - asleep * (0.80 + 0.14 * sin(_t * 1.3))
	skin.set_shader_parameter("shine", breath)
	skin.set_shader_parameter("lamps", 1.0 - asleep * 0.97)


func go(k: String, goal: float, dt: float, quick := 1.0) -> float:
	a[k] = _s[k].go(goal, dt, quick)
	return a[k]


## Slow, uneven movement of something alive, between -1 and 1.
func life(k: float, speed_ := 1.0) -> float: return sin(_t * 1.7 * speed_ + k * 2.1) * 0.6 + sin(_t * 2.9 * speed_ + k * 1.3) * 0.4


## Where to look, as [turn, nod], within limits; heavy heads move late and slowly.
func look(dt: float, from: String, most_y: float, most_p: float, quick := 1.0) -> Vector2:
	var to := Vector2.ZERO
	if gaze != Vector3.INF:
		var d := global_basis.orthonormalized().inverse() * (gaze - at_bone(from))
		to = Vector2(clampf(atan2(d.x, maxf(d.z, 0.2)), -most_y, most_y), clampf(atan2(-d.y, Vector2(d.x, d.z).length()), -most_p, most_p))
	if to.distance_to(_look) > 0.08: # it holds still, then it turns
		_look = to
	return Vector2(go("look_y", _look.x, dt, quick), go("look_p", _look.y, dt, quick))


# --- Feet ----------------------------------------------------------------------------------------

func add_foot(leg: String, foot: String, group: int) -> void:
	var f := Foot.new()
	f.leg = leg
	f.foot = foot
	f.group = group
	f.home = _rest[foot if foot != "" else leg]
	f.home.y = 0.0
	feet.append(f)
	var i: int = _i[leg]
	var ankle := Vector3(f.home.x, _rest[foot].y if foot != "" else 0.0, f.home.z)
	_rebase(i, Transform3D(Basis(Quaternion(Vector3.DOWN, (ankle - (_rest[leg] as Vector3)).normalized())), _rest[leg]), bones.get_bone_parent(i))
	if foot != "":
		_rebase(_i[foot], bones.get_bone_global_rest(_i[foot]), bones.get_bone_parent(i))


## Gives a bone other axes at rest, or another bone to hang on; nothing you see changes. A leg gets
## an axis along itself, so it can become shorter without getting crooked, and a foot hangs on the
## body: bones hand their squeeze on to what hangs on them, and that would press the foot flat.
func _rebase(i: int, to: Transform3D, parent: int) -> void:
	var old := bones.get_bone_global_rest(i)
	var kids := {}
	for k in bones.get_bone_count():
		if bones.get_bone_parent(k) == i:
			kids[k] = bones.get_bone_global_rest(k)
	if parent != bones.get_bone_parent(i):
		bones.set_bone_parent(i, parent)
	bones.set_bone_rest(i, bones.get_bone_global_rest(parent).affine_inverse() * to)
	bones.reset_bone_pose(i)
	_g[i] = to.basis.orthonormalized()
	_home[i] = bones.get_bone_rest(i).origin
	for k: int in kids:
		bones.set_bone_rest(k, to.affine_inverse() * (kids[k] as Transform3D))
		bones.reset_bone_pose(k)
		_home[k] = bones.get_bone_rest(k).origin
	for n in _skin.get_bind_count():
		var b := _skin.get_bind_bone(n)
		if (b if b >= 0 else bones.find_bone(_skin.get_bind_name(n))) == i:
			_skin.set_bind_pose(n, to.affine_inverse() * old * _skin.get_bind_pose(n))


## Sets the feet down and lifts them; call it when the trunk has been turned.
## stride: how far the body goes before a foot follows; time: seconds of a step; high: how high
func walk(dt: float, stride: float, time: float, high: float) -> void:
	stride *= size
	high *= size
	var fast := Vector2(speed.x, speed.z).length() + absf(spin) * 0.8
	time = clampf(time / (1.0 + fast * 0.22), 0.09, time)
	var busy := -1
	for f in feet:
		if f.t >= 0.0:
			busy = f.group
	var most := 0.0 # the group that is furthest behind goes next
	var next := -1
	for f in feet:
		var home := _was + Basis(Vector3.UP, _yaw_was) * (f.home + f.out) * size
		var off := Vector2(home.x - f.at.x, home.z - f.at.z).length()
		if f.t < 0.0 and off > most:
			most = off
			next = f.group
	for f in feet:
		var turn := Basis(Vector3.UP, _yaw_was)
		var to := _was + turn * (f.home + f.out) * size + speed * Vector3(1, 0, 1) * time * 0.62 + turn * Vector3(f.home.z, 0, -f.home.x) * size * spin * time * 0.5
		if f.t < 0.0 and f.free < 0.5 and f.group == next and (busy < 0 or busy == next) and most > (stride if fast > 0.25 else stride * 0.30):
			f.t = 0.0
			f.from = f.at
		if f.t >= 0.0:
			f.t += dt / time
			var u := smoothstep(0.0, 1.0, minf(f.t, 1.0))
			f.at = f.from.lerp(to, u)
			f.high = sin(PI * minf(f.t, 1.0)) * high
			if f.t >= 1.0:
				f.t = -1.0
				f.high = 0.0
				if on_step.is_valid():
					on_step.call(feet.find(f), f.at, clampf(fast * 0.35, 0.25, 1.4))
		f.at.y = _was.y
		_set_leg(f)


## Points a leg from its hip to where the foot stands; the sole stays flat.
func _set_leg(f: Foot) -> void:
	var i: int = _i[f.leg]
	var p := bones.get_bone_parent(i)
	var over := bones.get_bone_global_pose(p)
	var body := over.basis.orthonormalized() * _g[p].inverse()
	var hip := over * _home[i]
	var free := f.free
	var here := global_transform.affine_inverse() * (f.at + Vector3(0, f.high, 0))
	var rest: Vector3 = f.home - (_rest[f.leg] as Vector3)
	if f.foot != "": # the leg ends at the ankle, so a folded leg does not push the foot into the floor
		var ankle: float = _rest[f.foot].y
		here.y += ankle
		rest.y += ankle
	var want := here - hip
	var swing := Basis(Quaternion(rest.normalized(), want.normalized())) if want.length() > 0.05 else Basis.IDENTITY
	var long := clampf(want.length() / rest.length(), short, 1.22)
	if free > 0.0:
		swing = swing.slerp((body * Basis(Vector3.RIGHT, -f.hang + life(float(feet.find(f)), 2.2) * 0.16)).orthonormalized(), free)
		long = lerpf(long, 1.0, free)
	var lie := swing.orthonormalized() * _g[i]
	lie.y *= long
	bones.set_bone_pose(i, over.affine_inverse() * Transform3D(lie, hip))
	if f.foot != "":
		_world(f.foot, Basis(Vector3.RIGHT, f.high * 0.9).slerp((body * Basis(Vector3.RIGHT, -f.hang * 1.5 + 0.5)).orthonormalized(), free), hip + swing * rest * long)


# --- Bones ---------------------------------------------------------------------------------------

## Turns a bone round the axes of the model, on top of what the bones before it do.
func _turn(b: String, r: Basis, by := Vector3.ZERO) -> void:
	var i: int = _i[b]
	var p := bones.get_bone_parent(i)
	var over := _g[p].inverse() if p >= 0 else Basis.IDENTITY
	bones.set_bone_pose_rotation(i, (over * r * _g[i]).get_rotation_quaternion())
	bones.set_bone_pose_position(i, _home[i] + over * by)


## Gives a bone a direction and a place in the model, whatever the bones before it do.
func _world(b: String, r: Basis, at: Vector3) -> void:
	var i: int = _i[b]
	var p := bones.get_bone_parent(i)
	var over := bones.get_bone_global_pose(p) if p >= 0 else Transform3D.IDENTITY
	var pose := over.affine_inverse() * Transform3D(r * _g[i], at if at != Vector3.INF else over * _home[i])
	bones.set_bone_pose(i, pose)


func has_bone(b: String) -> bool: return _i.has(b)


## A place at a bone in the world; off is in the axes of the model.
func at_bone(b: String, off := Vector3.ZERO) -> Vector3:
	return bones.global_transform * (bones.get_bone_global_pose(_i[b]) * (_g[_i[b]].inverse() * off))


## How a bone lies in the world, turned like the model at rest.
func lies(b: String) -> Basis: return bones.global_basis.orthonormalized() * bones.get_bone_global_pose(_i[b]).basis.orthonormalized() * _g[_i[b]].inverse()


func gold_at() -> Vector3: return at_bone("Gold", Vector3(0, 0.15, 0))


# --- Tails, trunks and other chains --------------------------------------------------------------

var _chains := {}


## Lets a row of bones trail behind: each has its own spring and follows the one before it later.
## pitch and yaw are the bend of the whole chain in radians, wave = [how far, turns per second, how
## much later each bone is, 0 up and down or 1 sideways].
func chain(dt: float, row: Array, pitch: float, yaw: float, loose := 1.0, wave := [0.0, 0.0, 0.0, 1]) -> void:
	var key: String = row[0]
	if not _chains.has(key):
		_chains[key] = row.map(func(b): return [Spring.new(2.6 - 0.28 * row.find(b), 0.42), Spring.new(2.4 - 0.28 * row.find(b), 0.38)])
	var n := row.size()
	for k in n:
		var late := float(k + 1) / n
		var s: Array = _chains[key][k]
		var w: float = sin(_t * TAU * wave[1] - k * wave[2]) * wave[0] * (0.4 + 0.6 * late)
		var p: float = s[0].go(pitch / n + (w if wave[3] == 0 else 0.0) + clampf(push.dot(Vector3(sin(_yaw_was), 0, cos(_yaw_was))) * 0.010, -0.2, 0.2) * loose * late, dt)
		var q: float = s[1].go(yaw / n + (w if wave[3] == 1 else 0.0) - clampf(spin * 0.11 + aside * 0.03, -0.42, 0.42) * loose * late, dt)
		_turn(row[k], Basis(Vector3.UP, q) * Basis(Vector3.RIGHT, p))
