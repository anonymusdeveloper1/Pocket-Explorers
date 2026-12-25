class_name LightPost
extends TurnPost
## A mirror on a post, for the fight against Lanterna. Its explorer holds the crank and pushes the
## stick to where the light shall go. Ink makes the mirror blind and knocks it aside; its explorer
## turns it back, but only the friend can wipe it, with the cloth from the bucket beside it (Rag).

const GLASS_AT := Vector3(0, 2.85, -1.2) ## the middle of the mirror, seen from the crank
const PLATE := Vector2(2.1, 1.34)
const DOWN := 3.7 ## so deep it waits under the floor before the fight
const GLASS := Color(0.55, 0.86, 1.0)
const INK := Color(0.09, 0.05, 0.19)
const VIOLET := Color(0.60, 0.34, 1.0)

var who := "orange" ## whose mirror it is
var boss: Lanterna
var up := 0.0 ## how far it has come out of the floor
var out := 0.0 ## degrees: where its light goes, 0 to the back, 90 to the right. The boss works it out
var star := 0.0 ## how much light falls on it
var star_at := Vector3.INF ## and where
var wanted := 0.0 ## 1: your light belongs here
var wish := Color.WHITE ## in this colour
var warned := 0.0 ## 1: ink is about to hit it
var _all := Node3D.new()
var _fork := Node3D.new()
var _plate := Node3D.new()
var _glass: MeshInstance3D
var _skin := StandardMaterial3D.new()
var _ink: MeshInstance3D
var _drips: Array[Node3D] = []
var _star: Node3D
var _star_mat := StandardMaterial3D.new()
var _frame: Node3D
var _frame_mat := StandardMaterial3D.new()
var _shape: CollisionShape3D
var _dark := 0.0
var _drip := 0.0
var _t := 0.0
var _swing := 0.0 ## the plate wobbles after a knock
var _swing_v := 0.0


static func first(at: float) -> Dictionary: return {"by": "", "angle": at, "black": false, "knocks": 0}


func _ready() -> void:
	var c := Props.who_color(who)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_all)
	var iron := Color(0.30, 0.32, 0.44)
	var far := GLASS_AT.z
	_all.add_child(Vox.node([[Vector3(0, 0.07, far * 0.5), Vector3(1.10, 0.14, 1.96), Props.GREY_D], [Vector3(0, 0.18, 0), Vector3(0.92, 0.14, 0.74), c], [Vector3(0, 0.55, 0), Vector3(0.40, 0.70, 0.40), Props.GREY],
		[Vector3(0, 0.22, far * 0.55), Vector3(0.24, 0.20, 0.90), iron], [Vector3(0, 0.30, far), Vector3(0.74, 0.40, 0.62), Props.GREY], [Vector3(0, 0.55, far), Vector3(0.54, 0.16, 0.46), c], [Vector3(0, 1.20, far), Vector3(0.28, 1.36, 0.28), iron], [Vector3(0, 1.92, far), Vector3(0.44, 0.14, 0.44), Props.GOLD]], 0.03))
	# the crank: a wheel at hand height with a grip in the colour of its explorer
	_arm = Node3D.new()
	_arm.position = Vector3(0, 1.02, 0)
	var w := []
	for i in 8:
		var a := TAU * i / 8.0
		w.append([Vector3(cos(a), 0, sin(a)) * 0.50, Vector3(0.26, 0.13, 0.26), Props.GOLD if i % 2 else Props.GOLD.darkened(0.12)])
	w.append([Vector3.ZERO, Vector3(0.98, 0.08, 0.10), iron])
	w.append([Vector3.ZERO, Vector3(0.10, 0.08, 0.98), iron])
	w.append([Vector3(0, 0.20, 0.50), Vector3(0.20, 0.34, 0.20), c.lightened(0.12)])
	_arm.add_child(Vox.node(w, 0.02))
	_all.add_child(_arm)
	Hum.on(_arm, "loop_crank", -3.0, 2.4)
	# the fork turns with it, and the mirror hangs in the fork
	var x := PLATE.x * 0.5 + 0.20
	_fork.position = Vector3(0, GLASS_AT.y - 0.83, far)
	_fork.add_child(Vox.node([[Vector3(0, 0, 0), Vector3(x * 2.0, 0.14, 0.20), iron], [Vector3(-x, 0.44, 0), Vector3(0.13, 0.92, 0.20), iron], [Vector3(x, 0.44, 0), Vector3(0.13, 0.92, 0.20), iron], [Vector3(-x, 0.84, 0), Vector3(0.24, 0.24, 0.28), Props.GOLD], [Vector3(x, 0.84, 0), Vector3(0.24, 0.24, 0.28), Props.GOLD]], 0.02))
	_all.add_child(_fork)
	_plate.position = GLASS_AT
	_all.add_child(_plate)
	var p := PLATE * 0.5
	var b := [[Vector3(0, 0, 0), Vector3(PLATE.x, PLATE.y, 0.10), Color(0.24, 0.26, 0.38)]]
	for s: float in [-1.0, 1.0]:
		b.append([Vector3(0, s * p.y, 0), Vector3(PLATE.x + 0.16, 0.16, 0.22), c])
		b.append([Vector3(s * p.x, 0, 0), Vector3(0.16, PLATE.y, 0.22), c])
		for q: float in [-1.0, 1.0]:
			b.append([Vector3(s * p.x, q * p.y, 0), Vector3(0.26, 0.26, 0.28), Props.GOLD])
	_plate.add_child(Vox.node(b, 0.02))
	_skin.emission_enabled = true
	_skin.roughness = 0.12
	_skin.metallic_specular = 0.9
	_glass = Vox.node([[Vector3.ZERO, Vector3(PLATE.x - 0.14, PLATE.y - 0.14, 0.15), Color.WHITE]], 0.0, _skin)
	_plate.add_child(_glass)
	_ink = Vox.node([[Vector3(0, 0, 0), Vector3(PLATE.x - 0.02, PLATE.y - 0.02, 0.26), INK], [Vector3(-0.35, 0.20, 0), Vector3(0.52, 0.42, 0.34), INK.lightened(0.07)], [Vector3(0.42, -0.10, 0), Vector3(0.60, 0.50, 0.33), INK.lightened(0.04)], [Vector3(0.10, 0.36, 0), Vector3(0.34, 0.26, 0.36), Color(0.24, 0.13, 0.44)], [Vector3(-0.52, -0.28, 0), Vector3(0.30, 0.30, 0.36), Color(0.24, 0.13, 0.44)]], 0.03)
	_ink.visible = false
	_plate.add_child(_ink)
	for i in 6:
		var n := Vox.node([[Vector3(0, -0.5, 0), Vector3(0.17, 1.0, 0.17), INK if i % 2 else INK.lightened(0.06)], [Vector3(0, -1.0, 0), Vector3(0.24, 0.12, 0.24), Color(0.24, 0.13, 0.44)]], 0.0)
		n.position = Vector3(-0.85 + i * 0.34, -p.y + 0.06, 0)
		n.visible = false
		_plate.add_child(n)
		_drips.append(n)
	for m: StandardMaterial3D in [_star_mat, _frame_mat]:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
	_star = Vox.node([[Vector3.ZERO, Vector3(1.5, 0.10, 0.10), Color.WHITE], [Vector3.ZERO, Vector3(0.10, 1.5, 0.10), Color.WHITE], [Vector3.ZERO, Vector3(0.62, 0.24, 0.20), Color.WHITE], [Vector3.ZERO, Vector3(0.24, 0.62, 0.20), Color.WHITE], [Vector3.ZERO, Vector3(0.40, 0.40, 0.26), Color.WHITE]], 0.0, _star_mat)
	_star.position = GLASS_AT
	_star.visible = false
	_all.add_child(_star)
	var f := [] # four corners round the mirror
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			f.append([Vector3(sx * 1.42, sy * 1.08, 0), Vector3(0.50, 0.16, 0.16), Color.WHITE])
			f.append([Vector3(sx * 1.59, sy * 0.91, 0), Vector3(0.16, 0.50, 0.16), Color.WHITE])
	_frame = Vox.node(f, 0.0, _frame_mat)
	_frame.position = GLASS_AT
	_frame.visible = false
	_all.add_child(_frame)
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		n.set_meta("soft", true)
	var s := StaticBody3D.new()
	s.collision_layer = Level.THIN
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 1.9, 1.96)
	_shape = CollisionShape3D.new()
	_shape.shape = box
	_shape.position = Vector3(0, 0.95, far * 0.5)
	_shape.disabled = true
	s.add_child(_shape)
	add_child(s)
	angle = state.get("angle", 0.0)
	_told = angle
	_process(0.0)


# --- Turning -------------------------------------------------------------------------------------

func prompt(w: String) -> String:
	if w != who or boss == null or not boss.turning():
		return ""
	return label if state.by in ["", w] else ""


func host_use(w: String, down: bool) -> void:
	if down and prompt(w) != "":
		level.set_state(id, {"by": w, "side": 1.0})
	elif not down and state.by == w: # it stays exactly where the hand has left it
		level.set_state(id, {"by": "", "angle": angle if level.players[w].local else state.angle})


## Where the stick has to point so that the light moves on, clockwise seen from above.
func way() -> Vector2: return Vector2(cos(deg_to_rad(out)), sin(deg_to_rad(out)))
func stick(push: float) -> Vector2: return way() * push


func push_of(move: Vector2) -> float: return clampf(move.dot(way()), -1.0, 1.0)


var _late := 0.0 ## so long the push somebody came with goes on


## Whoever comes running does not turn a light away that already lies right.
func turn(_push: float, delta: float) -> void:
	var push := push_of((level.players[state.by] as Player).move)
	_late = _late + delta if pushed else 0.0
	pushed = pushed and absf(push) > 0.34 and _late < 0.5 and boss._hold[who]
	super(0.0 if pushed else push, delta)


## Host: ink hits it.
func splat(aside: float) -> void:
	level.set_state(id, {"by": "", "black": true, "angle": clampf(angle + aside, least, most), "knocks": int(state.knocks) + 1})


func middle() -> Vector3: return global_position + GLASS_AT


# --- What it looks like ----------------------------------------------------------------------------

func apply(old: Dictionary, instant: bool) -> void:
	super(old, instant)
	if instant:
		_dark = 1.0 if state.black else 0.0
		_drip = _dark
		return
	if state.black and not old.get("black", false):
		_swing_v = 9.0
		_drip = 0.0
		Lanterna.sound("ink_splat", 0.92, 2.0, middle())
		Lanterna.sound("light_off", 0.8, -2.0, middle())
		Fx.burst(level, middle(), {"size": 0.22, "amount": 40, "life": 0.9, "speed": 6.5, "spread": 180.0, "gravity": -13.0, "colors": [INK, INK.lightened(0.10), Color(0.30, 0.17, 0.55)]})
	elif old.get("black", false) and not state.black:
		Lanterna.sound("mirror", 1.15, 2.0, middle())
		Lanterna.sound("chime", 1.3, -4.0, middle())
		Fx.sparkle(level, middle(), GLASS, 26)


## Turns the mirror so that light from one direction leaves in the other, as real mirrors do.
func face(from: Vector3, to: Vector3) -> void:
	var n := (from.normalized() + to.normalized())
	if n.length() < 0.05:
		return
	n = n.normalized()
	_plate.basis = Basis.looking_at(-n) * Basis(Vector3.RIGHT, _swing * 0.5)
	_fork.rotation.y = atan2(n.x, n.z)


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	_arm.rotation = Vector3(0, deg_to_rad(-angle * 3.0), 0)
	var pop := DigSite.pop(up)
	_all.position.y = -DOWN * (1.0 - pop)
	_all.visible = up > 0.01
	if has_meta("gone") == _all.visible: # under the floor nobody can tap or use it
		remove_meta("gone") if _all.visible else set_meta("gone", true)
	if _shape.disabled != (up < 0.6):
		_shape.set_deferred("disabled", up < 0.6)
		if level.companion:
			level.companion.remap(Rect2(global_position.x, global_position.z, 0, 0).grow(1.4))
	if not _all.visible:
		return
	_swing_v += (-_swing * 90.0 - _swing_v * 5.0) * delta
	_swing += _swing_v * delta
	_dark = move_toward(_dark, 1.0 if state.black else 0.0, delta * (12.0 if state.black else 4.0))
	_drip = move_toward(_drip, 1.0 if state.black else 0.0, delta * (0.8 if state.black else 5.0))
	_ink.visible = _dark > 0.02
	_ink.scale = Vector3(0.4 + 0.6 * _dark, 0.4 + 0.6 * _dark, 1.0)
	for i in _drips.size():
		var n := _drips[i]
		var long := clampf(_drip * 1.6 - i % 3 * 0.25, 0.0, 1.0) * (0.35 + 0.18 * ((i * 5) % 4)) * (1.0 + 0.06 * sin(_t * 2.0 + i))
		n.visible = long > 0.03
		n.scale = Vector3(1, maxf(long, 0.01), 1)
		n.global_basis = Basis(Vector3.UP, _fork.rotation.y).scaled(n.scale) # they hang down however the mirror is tilted
	_skin.albedo_color = GLASS.lerp(Color.WHITE, star * 0.5)
	_skin.emission = GLASS.lerp(Color(1.0, 0.97, 0.88), star)
	_skin.emission_energy_multiplier = (0.45 + star * 0.55) * (1.0 - _dark)
	var beat := 0.5 + 0.5 * sin(_t * 9.0)
	var turn := (level.cam.global_position - _star.global_position).normalized() if level.cam else Vector3.BACK
	_star.visible = star > 0.02 and not state.black
	if _star.visible:
		_star.global_position = (star_at if star_at != Vector3.INF else _plate.global_position) + turn * 0.32
		_star.basis = Basis.looking_at(-turn) * Basis(Vector3.BACK, _t * 0.9)
		_star.scale = Vector3.ONE * (0.25 + star * (0.75 + 0.18 * beat))
	var sign_ := maxf(wanted, warned)
	_frame.visible = sign_ > 0.02
	if _frame.visible: # it breathes when your light belongs here, and closes in when ink comes
		_frame.position = _plate.position + turn * 0.5
		_frame.basis = Basis.looking_at(-turn)
		_frame.scale = Vector3.ONE * ((1.26 - 0.34 * warned + 0.10 * beat) if warned > 0.0 else 0.94 + 0.10 * beat) * (0.6 + 0.4 * sign_)
		_frame_mat.albedo_color = Color(1.05, 0.62, 2.1) * (0.6 + 0.6 * beat) if warned > 0.0 else wish.lerp(Color.WHITE, 0.10 + 0.35 * beat) * 1.35


func star_color(c: Color) -> void: _star_mat.albedo_color = c


## The bucket beside a mirror, with a cloth in the colour of the friend: only the friend can wipe.
class Rag extends Lever:
	const TIME := 0.6 ## so long you have to hold the button

	var post: LightPost
	var who := "coral" ## who can use it
	var up := 0.0
	var _all := Node3D.new()
	var _cloth: Node3D
	var _shape: CollisionShape3D
	var _t := 0.0
	var _far := 0.0 ## 1: the cloth is at the mirror
	var _rub := 0.0
	var _squeak := 0.0

	func _ready() -> void:
		reach = 1.6
		label = "WIPE"
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_all)
		var c := Props.who_color(who)
		var b := []
		for i in 8:
			var a := TAU * i / 8.0
			b.append([Vector3(cos(a) * 0.30, 0.28, sin(a) * 0.30), Vector3(0.22, 0.52, 0.22), Props.WOOD if i % 2 else Props.WOOD.lightened(0.08)])
		b.append([Vector3(0, 0.16, 0), Vector3(0.86, 0.09, 0.86), Props.GREY_D])
		b.append([Vector3(0, 0.44, 0), Vector3(0.84, 0.08, 0.84), Props.GREY_D])
		b.append([Vector3(0, 0.44, 0), Vector3(0.50, 0.12, 0.50), Color(0.40, 0.80, 0.98), true])
		_all.add_child(Vox.node(b, 0.02))
		_cloth = Node3D.new()
		_cloth.add_child(Vox.node([[Vector3(0, 0, 0), Vector3(0.62, 0.12, 0.44), c], [Vector3(-0.26, -0.18, 0), Vector3(0.13, 0.34, 0.40), c.lightened(0.10)], [Vector3(0.26, -0.13, 0), Vector3(0.13, 0.26, 0.36), c.darkened(0.08)], [Vector3(0, 0.05, 0), Vector3(0.40, 0.08, 0.14), Color(1.0, 0.97, 0.92)]], 0.02))
		_all.add_child(_cloth)
		for n: Node in find_children("*", "GeometryInstance3D", true, false):
			n.set_meta("soft", true)
		var s := StaticBody3D.new()
		s.collision_layer = Level.THIN
		var box := BoxShape3D.new()
		box.size = Vector3(0.62, 2.8, 0.62) # taller than it looks, or it would be a step onto the mirror
		_shape = CollisionShape3D.new()
		_shape.shape = box
		_shape.position.y = 1.4
		_shape.disabled = true
		s.add_child(_shape)
		add_child(s)
		_process(0.0)

	func prompt(w: String) -> String:
		return label if w == who and post.state.black and post.boss.turning() and state.by in ["", w] else ""

	func host_use(w: String, down: bool) -> void:
		if down and prompt(w) != "":
			level.set_state(id, {"by": w, "side": 1.0})
		elif not down and state.by == w:
			level.set_state(id, {"by": ""})

	func _paint() -> void: pass

	func _process(delta: float) -> void:
		_t += delta
		_all.position.y = -1.3 * (1.0 - DigSite.pop(up))
		_all.visible = up > 0.01
		if has_meta("gone") == _all.visible:
			remove_meta("gone") if _all.visible else set_meta("gone", true)
		if _shape.disabled != (up < 0.6):
			_shape.set_deferred("disabled", up < 0.6)
			if level.companion:
				level.companion.remap(Rect2(global_position.x, global_position.z, 0, 0).grow(1.0))
		if not _all.visible:
			return
		var rubs: bool = state.by != "" and post.state.black
		_far = move_toward(_far, 1.0 if rubs else 0.0, delta * 9.0)
		var rest := Vector3(0, 0.62, 0) # on the rim; when it is needed it hops
		if post.state.black and not rubs:
			rest.y += absf(sin(_t * 5.0)) * 0.34
		var right := post._plate.global_basis.x
		var on := post.middle() - global_position + right * sin(_t * 17.0) * 0.62 + Vector3(0, cos(_t * 11.0) * 0.34, 0) + Vector3(0, 0, 0.26)
		_cloth.position = rest.lerp(on, smoothstep(0.0, 1.0, _far))
		_cloth.rotation = Vector3(1.2 * _far, sin(_t * 17.0) * 0.3 * _far, sin(_t * 17.0) * 0.5 * _far)
		_cloth.scale = Vector3.ONE * (1.0 + 0.7 * _far)
		_rub -= delta
		if rubs and _far < 0.2 or not rubs:
			_squeak = 0.0
		_squeak -= delta
		if rubs and _squeak <= 0.0 and _far >= 0.2:
			_squeak = 0.8
			Lanterna.sound("wipe", 1.0, 5.0, post.middle())
		if rubs and _rub < 0.0:
			_rub = 0.13
			Fx.burst(level, global_position + on, {"size": 0.13, "amount": 7, "life": 0.7, "speed": 3.0, "spread": 160.0, "gravity": -9.0, "colors": [LightPost.INK, Color(0.86, 0.96, 1.0), Color(0.55, 0.84, 1.0)]})
