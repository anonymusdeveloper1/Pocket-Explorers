class_name EagleRig
extends Node3D
## Moves the body of the storm eagle. Nothing here is a recorded animation: every joint
## is a spring that runs after its goal. Heavy parts are firm and quick, light ones late
## and loose, so wing tips, tail and legs trail behind the body and swing out when it
## stops. The model with its 20 bones comes from tools/build_boss.py.

const MODEL := "res://assets/bosses/storm_eagle.glb"

## What a pose is made of, with the spring of each: [turns per second, 1 = no swinging out]
const JOINTS := {
	"lean": [2.3, 0.70], ## body forward
	"sink": [3.0, 0.48], ## down on its legs, in metres
	"chest": [2.6, 0.60], "neck": [2.9, 0.60], "head": [3.3, 0.62], "jaw": [6.5, 0.60],
	"up": [3.2, 0.62], ## wings raised
	"sweep": [2.9, 0.65], ## wings back
	"flat": [2.9, 0.70], ## feathers turned to the back instead of down
	"bend": [2.5, 0.42], ## tips curl up
	"fold": [2.7, 0.52], ## tips forward, below zero folded back
	"tail": [1.9, 0.36], "legs": [2.2, 0.42], "feet": [3.4, 0.52],
	"beat": [1.9, 1.00], ## how wide the wings beat
}
const POSES := { #   lean  sink  chest  neck  head   jaw    up  sweep  flat  bend  fold  tail  legs  feet  beat
	"glide":     [ 0.14, 0.00, 0.00, 0.00, 0.00, 0.03, 0.20, 0.04, 0.78, 0.07, 0.00, 0.05, 0.35, 0.50, 1.00],
	"fly":       [ 0.52, 0.00, 0.05,-0.18,-0.15, 0.05, 0.10, 0.22, 1.10, 0.05,-0.06, 0.02, 0.95, 0.80, 1.05],
	"roar":      [-0.26, 0.00,-0.16,-0.30,-0.18, 0.62, 0.62,-0.16, 0.30, 0.10, 0.05,-0.30,-0.10, 0.55, 0.16],
	"hover":     [-0.16, 0.00,-0.04, 0.10, 0.10, 0.10, 0.34,-0.04, 0.56, 0.06, 0.02,-0.25,-0.15, 0.40, 1.25],
	"wind":      [-0.34, 0.00,-0.12, 0.26, 0.20, 0.30, 1.02, 0.12, 0.42, 0.16, 0.02,-0.45, 0.25, 0.70, 0.00],
	"stoop":     [ 1.02, 0.00, 0.10,-0.30,-0.30, 0.20, 0.10, 1.10, 1.15, 0.04,-0.44, 0.25, 1.30, 1.10, 0.00],
	"strike":    [-0.42, 0.00,-0.10, 0.22, 0.18, 0.55, 0.92,-0.12, 0.34, 0.16, 0.04,-0.35,-0.85,-0.55, 0.00],
	"land":      [ 0.34, 0.50, 0.16, 0.12, 0.05, 0.25, 0.46, 0.16, 0.86,-0.10,-0.05, 0.42, 0.00, 0.00, 0.00], # wings stay over your heads
	"stand":     [ 0.08, 0.10, 0.00,-0.02, 0.00, 0.08, 0.50, 0.52, 0.70,-0.02,-0.22, 0.30, 0.00, 0.00, 0.00],
	"scream":    [ 0.20, 0.14, 0.08, 0.02,-0.12, 0.66, 0.66,-0.06, 0.40, 0.04, 0.04, 0.22, 0.00, 0.00, 0.10],
	"crouch":    [ 0.30, 0.44, 0.10,-0.12,-0.14, 0.10, 0.98, 0.10, 0.60, 0.12, 0.00, 0.40, 0.00, 0.00, 0.00],
	"push":      [-0.06, 0.00,-0.05,-0.16,-0.12, 0.30, 0.16, 0.00, 0.66, 0.05, 0.00,-0.30, 0.45, 0.85, 1.70],
	"struggle":  [-0.40, 0.00,-0.12,-0.32,-0.26, 0.60, 0.42,-0.02, 0.55, 0.10, 0.00, 0.10, 0.05, 0.60, 1.50],
	"drop":      [ 0.36, 0.00, 0.08,-0.22,-0.20, 0.50, 1.00, 0.10, 0.60, 0.24, 0.02, 0.55, 0.15, 0.40, 0.00],
	"down":      [ 0.40, 0.66, 0.12, 0.34, 0.08, 0.16,-0.42, 0.06, 1.16,-0.09,-0.04, 0.42, 0.00, 0.00, 0.00],
	"recoil":    [-0.46, 0.30,-0.20,-0.46,-0.30, 0.68, 0.80,-0.20, 0.40, 0.20, 0.05, 0.10, 0.00, 0.00, 0.00],
}
const SHARE := [0.7, 1.0, 1.25] ## how much the 2nd, 3rd and 4th part of a wing bend

var on_beat := Callable() ## called with the strength at every stroke down
var gaze := Vector3.INF ## what it looks at, or INF
var phase := 0.0 ## of the wing beat; 0 is up, half way is down
var skin: ShaderMaterial
var bones: Skeleton3D
var freeze := 0.0 ## seconds it hangs still after a hard hit
var crown_off := false

var _i := {} ## bone -> number
var _g: Array[Basis] = [] ## how the bones lie at rest
var _home: Array[Vector3] = []
var _s := {} ## the springs
var _now := {} ## where they are
var _was := Vector3.ZERO
var _speed := Vector3.ZERO
var _push := Vector3.ZERO
var _t := 0.0
var _run := 0.0
var _flash := 0.0
var _look_yaw := 0.0
var _look_pitch := 0.0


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


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # it is placed anew in every picture


func _ready() -> void:
	var m := (load(MODEL) as PackedScene).instantiate()
	add_child(m)
	bones = m.find_children("*", "Skeleton3D", true, false)[0]
	for i in bones.get_bone_count():
		_i[bones.get_bone_name(i)] = i
		_g.append(bones.get_bone_global_rest(i).basis.orthonormalized())
		_home.append(bones.get_bone_rest(i).origin)
	var mesh: MeshInstance3D = m.find_children("*", "MeshInstance3D", true, false)[0]
	var old: StandardMaterial3D = mesh.mesh.surface_get_material(0)
	skin = ShaderMaterial.new()
	skin.shader = preload("res://shaders/storm.gdshader")
	skin.set_shader_parameter("skin", old.albedo_texture)
	skin.set_shader_parameter("lines", old.emission_texture)
	mesh.material_override = skin
	mesh.extra_cull_margin = 3.0 # the wings reach further than at rest
	for k: String in JOINTS:
		_s[k] = Spring.new(JOINTS[k][0], JOINTS[k][1])
		_now[k] = 0.0
	for k: Array in [["yaw", 1.7, 0.72], ["roll", 1.5, 0.55], ["drag", 2.2, 0.36], ["swing", 1.5, 0.30], ["sway", 1.4, 0.30], ["wag", 1.3, 0.34], ["squash", 3.1, 0.30], ["look_y", 3.6, 0.78], ["look_p", 3.6, 0.78], ["hop", 2.4, 0.30], ["kick_l", 2.4, 0.26], ["kick_r", 2.4, 0.26], ["twist", 2.0, 0.42]]:
		_s[k[0]] = Spring.new(k[1], k[2])
		_now[k[0]] = 0.0


# --- Things that happen to it --------------------------------------------------------------------

## Starts anew at a place, without swinging in from somewhere.
func place(at: Vector3, yaw: float, pose := "glide") -> void:
	_was = at
	_speed = Vector3.ZERO
	_push = Vector3.ZERO
	for k: String in _s:
		_s[k].v = 0.0
		_s[k].x = POSES[pose][JOINTS.keys().find(k)] if JOINTS.has(k) else (yaw if k == "yaw" else 0.0)
		_now[k] = _s[k].x
	crown_off = false


## Gives a joint a knock; it swings out by itself.
func knock(joint: String, v: float) -> void: _s[joint].v += v


## A leg is pulled or hit: 0 is its right one, 1 its left one.
func yank(leg: int, strength := 1.0) -> void:
	knock("kick_l" if leg else "kick_r", 9.0 * strength)
	knock("roll", (-3.2 if leg else 3.2) * strength)
	knock("twist", (2.6 if leg else -2.6) * strength)
	knock("lean", -1.6 * strength)
	knock("jaw", 6.0 * strength)


func hit(strength := 1.0) -> void:
	_flash = 1.0
	freeze = 0.09 * strength
	knock("squash", -2.6 * strength)
	knock("hop", 4.2 * strength)
	knock("neck", -7.0 * strength)
	knock("head", -5.0 * strength)


func thump(strength := 1.0) -> void: # it comes down hard
	knock("squash", -4.4 * strength)
	knock("sink", 5.5 * strength)
	knock("bend", -5.0 * strength)
	knock("neck", 4.6 * strength)
	knock("tail", -5.0 * strength)
	knock("hop", 2.2 * strength)


# --- Every picture -------------------------------------------------------------------------------

## at: where its feet are; pose: a name of POSES; rate: beats per second; quick: how fast it takes the pose
func step(dt: float, at: Vector3, yaw: float, pose: String, rate := 1.2, quick := 1.0, ground := false) -> void:
	if freeze > 0.0: # a hard hit: it hangs in the air for a blink, shaking
		freeze -= dt
		position = at + Vector3(sin(_t * 90.0), cos(_t * 77.0), 0) * 0.05
		_t += dt
		_glow(dt)
		return
	dt = clampf(dt, 0.0001, 0.05)
	_t += dt
	var v := (at - _was) / dt if at.distance_to(_was) < 6.0 else Vector3.ZERO
	_was = at
	var before := _speed
	_speed = _speed.lerp(v, 1.0 - exp(-14.0 * dt))
	_push = _push.lerp((_speed - before) / dt, 1.0 - exp(-10.0 * dt))
	var y := _go("yaw", _s.yaw.x + angle_difference(_s.yaw.x, yaw), dt, 1.3 if ground else 1.0) + _go("twist", 0.0, dt)
	var ahead := _speed.dot(Vector3(sin(y), 0, cos(y)))
	var aside := _speed.dot(Vector3(cos(y), 0, -sin(y)))
	var n := 0
	for k: String in JOINTS:
		_go(k, POSES[pose][n], dt, quick)
		n += 1
	var a: Dictionary = _now
	# the beat: fast down, slower up
	var beat: float = maxf(a.beat, 0.0)
	var old := fposmod(phase, TAU)
	phase += dt * rate * TAU * (1.0 + 0.36 * sin(phase))
	if fposmod(phase, TAU) < old and beat > 0.25 and on_beat.is_valid():
		on_beat.call(beat)
	var c := cos(phase) * beat
	var s := sin(phase) * beat
	# what the way through the air does to it
	var drag := _go("drag", clampf(-_speed.y * 0.05, -0.55, 0.75), dt)
	var roll := _go("roll", clampf(-aside * 0.075, -0.5, 0.5) * (0.2 if ground else 1.0), dt)
	var swing := _go("swing", 0.0 if ground else clampf(ahead * 0.06 - _push.dot(Vector3(sin(y), 0, cos(y))) * 0.012, -0.7, 0.7), dt)
	var sway := _go("sway", 0.0 if ground else clampf(-aside * 0.07, -0.6, 0.6), dt)
	var wag := _go("wag", clampf(aside * 0.06, -0.5, 0.5) + sin(_t * 1.3) * 0.05, dt)
	var life := func(k: float) -> float: return sin(_t * 1.7 + k * 2.1) * 0.6 + sin(_t * 2.9 + k * 1.3) * 0.4
	var lean: float = a.lean + (0.0 if ground else clampf(ahead * 0.045, -0.25, 0.35)) + life.call(0.0) * 0.02
	var squash := 1.0 + _go("squash", 0.0, dt)
	position = at
	basis = Basis(Vector3.UP, y).scaled_local(Vector3(1.0 / sqrt(maxf(squash, 0.4)), maxf(squash, 0.4), 1.0 / sqrt(maxf(squash, 0.4))))
	# body
	var body := Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, lean)
	var lift := -0.14 * s if not ground else 0.0
	_turn("Root", body, Vector3(0, lift - a.sink, 0))
	var breath: float = sin(_t * (3.4 if pose == "down" else 2.1)) * 0.02
	_turn("Chest", Basis(Vector3.RIGHT, a.chest + 0.05 * c + breath) * Basis(Vector3.BACK, roll * -0.25))
	# head: it looks at something and stays level while the body moves
	var to_y := 0.0
	var to_p := 0.0
	if gaze != Vector3.INF:
		var d := (global_basis.orthonormalized() * body).inverse() * (gaze - head_at())
		to_y = clampf(atan2(d.x, maxf(d.z, 0.15)), -1.0, 1.0)
		to_p = clampf(atan2(-d.y, Vector2(d.x, d.z).length()), -0.6, 0.85)
	if absf(to_y - _look_yaw) + absf(to_p - _look_pitch) > 0.10: # like a bird: it holds still, then turns quickly
		_look_yaw = to_y
		_look_pitch = to_p
	var ly := _go("look_y", _look_yaw, dt)
	var lp := _go("look_p", _look_pitch, dt)
	var dizzy := Vector2(sin(_t * 5.2), cos(_t * 5.2)) * (0.20 if pose == "down" else 0.0)
	_turn("Neck", Basis(Vector3.UP, ly * 0.42 + dizzy.x * 0.6) * Basis(Vector3.RIGHT, a.neck + lp * 0.40 - 0.06 * c + dizzy.y * 0.5) * Basis(Vector3.BACK, -roll * 0.35))
	_turn("Head", Basis(Vector3.UP, ly * 0.58 + dizzy.x * 0.5) * Basis(Vector3.RIGHT, a.head + lp * 0.60 - 0.04 * c) * Basis(Vector3.BACK, -roll * 0.45 - dizzy.x * 0.9))
	_turn("Jaw", Basis(Vector3.RIGHT, clampf(a.jaw, 0.0, 0.75)))
	var hop: float = absf(_go("hop", 0.0, dt))
	if crown_off:
		bones.set_bone_pose_scale(_i.Crown, Vector3.ONE * 0.001)
	else:
		bones.set_bone_pose_scale(_i.Crown, Vector3.ONE * 1.02)
		_turn("Crown", Basis(Vector3.RIGHT, -hop * 0.5) * Basis(Vector3.BACK, hop * 0.35), Vector3(0, hop * 0.55 + 0.012, 0))
	# wings: every part follows the one before it a little later
	for side: String in ["L", "R"]:
		var q := 1.0 if side == "L" else -1.0
		var up: float = a.up + 0.60 * c + drag * 0.5 + life.call(q) * 0.025
		var flat: float = a.flat - 0.20 * s
		_turn("Wing1" + side, Basis(Vector3.UP, (a.sweep + 0.10 * cos(phase + 0.5) * beat) * q) * Basis(Vector3.BACK, up * q) * Basis(Vector3.RIGHT, flat))
		for j in 3:
			var late := 0.9 + 0.45 * j
			var bend: float = a.bend * SHARE[j] + (0.19 + 0.075 * j) * cos(phase - late) * beat + drag * (0.14 + 0.10 * j) + life.call(q + j * 0.7) * 0.03 * (j + 1)
			var fold: float = a.fold * SHARE[j] - 0.26 * maxf(-sin(phase - 0.25), 0.0) * beat * (0.6 if j == 0 else 1.0)
			_turn("Wing%d%s" % [j + 2, side], Basis(Vector3.UP, bend * q) * Basis(Vector3.BACK, fold * q))
		# legs hang down from the body, whichever way it leans; on the ground they stand
		var free := body.inverse()
		var kick := _go("kick_l" if side == "L" else "kick_r", 0.0, dt)
		var leg := Basis(Vector3.BACK, sway) * Basis(Vector3.RIGHT, a.legs + swing + kick * 0.5 + (0.0 if ground else sin(_t * 2.3 + q) * 0.07))
		_turn("Leg" + side, free * leg, free * Vector3(0, maxf(a.sink, 0.0), 0))
		_turn("Foot" + side, leg.inverse() * Basis(Vector3.RIGHT, a.feet + (0.0 if ground else swing * 0.4 + kick * 0.4)))
	# tail: last of all
	_turn("Tail1", Basis(Vector3.UP, -wag) * Basis(Vector3.RIGHT, a.tail * 0.6 + drag * -0.35 - 0.05 * s + life.call(3.0) * 0.03))
	_turn("Tail2", Basis(Vector3.UP, -wag * 1.3) * Basis(Vector3.RIGHT, a.tail * 0.6 + drag * -0.45 - 0.08 * sin(phase - 1.2) * beat + life.call(4.0) * 0.05))
	_glow(dt)


var charge := 0.0
var rage := 0.0
var crown := 0.0


func _glow(dt: float) -> void:
	_flash = maxf(_flash - dt * 5.0, 0.0)
	_run = fmod(_run + dt * (5.0 + charge * 16.0 + rage * 2.0), TAU * 100.0)
	skin.set_shader_parameter("run", _run)
	skin.set_shader_parameter("charge", charge)
	skin.set_shader_parameter("rage", rage)
	skin.set_shader_parameter("flash", _flash)
	skin.set_shader_parameter("crown", crown)


func _go(k: String, goal: float, dt: float, quick := 1.0) -> float:
	_now[k] = _s[k].go(goal, dt, quick)
	return _now[k]


## Turns a bone round the axes of the model, on top of what the bones before it do.
func _turn(b: String, r: Basis, by := Vector3.ZERO) -> void:
	var i: int = _i[b]
	var p := bones.get_bone_parent(i)
	var over := _g[p].inverse() if p >= 0 else Basis.IDENTITY
	bones.set_bone_pose_rotation(i, (over * r * _g[i]).get_rotation_quaternion())
	if by != Vector3.ZERO or p < 0:
		bones.set_bone_pose_position(i, _home[i] + over * by)
	else:
		bones.set_bone_pose_position(i, _home[i])


func at_bone(b: String, off := Vector3.ZERO) -> Vector3:
	return bones.global_transform * (bones.get_bone_global_pose(_i[b]) * (_g[_i[b]].inverse() * off))


func head_at() -> Vector3: return at_bone("Head", Vector3(0, 0.25, 0))
func crown_at() -> Vector3: return at_bone("Crown", Vector3(0, 0.18, 0))
func heart_at() -> Vector3: return at_bone("Chest", Vector3(0, 0.2, 0))
func ankle_at(leg: int) -> Vector3: return at_bone("FootL" if leg else "FootR", Vector3(0, 0.02, 0))
func tip_at(side: int) -> Vector3: return at_bone("Wing4L" if side else "Wing4R", Vector3(0.66 if side else -0.66, 0.0, 0))
