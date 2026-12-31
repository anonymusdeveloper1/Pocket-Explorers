class_name Pal
extends Part
## A small friendly animal, one in every stage. It looks at whoever comes near and likes to be petted. When both
## explorers pet it shortly one after the other, it is so happy that it turns a somersault. Only for fun: it never
## comes before anything that matters (`Level.toy`), and `Level._place_pals` puts it where it is in nobody's way.

const TOGETHER := 9.0 ## seconds in which the second one has to pet it too
const INK := Color(0.10, 0.08, 0.14)
const BEAK := Color(1.0, 0.58, 0.14)
const PINK := Color(1.0, 0.62, 0.66)
const WHITE := Color(0.96, 0.95, 0.92)
const LIVES := {"creek": "duck", "switchworks": "mouse", "lighthouse": "duck", "floodworks": "frog", "skyrail": "owl", "grove": "hedgehog", "mine": "mouse",
	"observatory": "owl", "cliff": "bunny", "falls": "penguin", "clockwork": "mouse", "tree": "hedgehog", "giant": "frog", "lagoon": "duck", "meadow": "owl", "penguins": "bunny", "seasons": "duck"} ## who lives in which world
const COATS := { ## the coat of each stage
	"duck": [Color(1.0, 0.82, 0.26), Color(0.96, 0.95, 0.92), Color(0.62, 0.44, 0.30)],
	"mouse": [Color(0.66, 0.62, 0.70), Color(0.80, 0.62, 0.42), Color(0.93, 0.90, 0.86)],
	"frog": [Color(0.42, 0.74, 0.24), Color(0.16, 0.66, 0.58), Color(0.86, 0.72, 0.20)],
	"owl": [Color(0.58, 0.40, 0.28), Color(0.50, 0.52, 0.66), Color(0.86, 0.78, 0.66)],
	"hedgehog": [Color(0.44, 0.30, 0.22), Color(0.34, 0.32, 0.42), Color(0.60, 0.40, 0.22)],
	"bunny": [Color(0.93, 0.90, 0.86), Color(0.72, 0.52, 0.36), Color(0.60, 0.58, 0.64)],
	"penguin": [Color(0.18, 0.24, 0.40), Color(0.26, 0.36, 0.50), Color(0.24, 0.20, 0.32)],
}
const VOICE := {"duck": ["pal_quack", 1.0], "penguin": ["pal_quack", 0.72], "frog": ["pal_ribbit", 1.0], "owl": ["pal_hoot", 1.0], "mouse": ["pal_squeak", 1.18], "hedgehog": ["pal_squeak", 0.82], "bunny": ["pal_squeak", 1.0]}

var kind := "duck"
var coat := 0
var _turn := Node3D.new() ## in its middle, for the somersault
var _body := Node3D.new()
var _head := Node3D.new()
var _limbs: Array[Node3D] = [] ## wings or ears, left and right
var _solid: StaticBody3D
var _t := randf() * 9.0
var _joy := 0.0 ## seconds of being petted
var _trick := -1.0 ## seconds into the somersault
var _lean := Vector3.ZERO ## toward the hand
var _hop := -1.0
var _next_hop := 2.0
var _look := 0.0
var _petted := {} ## host: who -> when


func _ready() -> void:
	reach = 1.5
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	scale = Vector3.ONE * 1.25
	_turn.position.y = 0.34
	_body.position.y = -0.34
	add_child(_turn)
	_turn.add_child(_body)
	_body.add_child(_head)
	call("_" + kind, COATS[kind][coat % 3])
	apply({}, true)


## body, head, where the head sits, one wing or ear, where the right one sits, and whether it belongs to the head
func _build(body_: Array, head_: Array, neck: Vector3, limb := [], joint := Vector3.ZERO, on_head := false) -> void:
	_body.add_child(Vox.node(body_, 0.02))
	_head.position = neck
	_head.add_child(Vox.node(head_, 0.02))
	for side: float in [-1.0, 1.0] if limb else []:
		var n := Vox.node(limb.map(func(b: Array): return [b[0] * Vector3(side, 1, 1)] + b.slice(1)), 0.015)
		n.position = joint * Vector3(side, 1, 1)
		(_head if on_head else _body).add_child(n)
		_limbs.append(n)


static func _two(at: Vector3, size: Vector3, c: Color) -> Array:
	return [[at, size, c, false, "plain"], [at * Vector3(-1, 1, 1), size, c, false, "plain"]]


func _duck(c: Color) -> void:
	_build([[Vector3(0, 0.24, 0), Vector3(0.38, 0.27, 0.50), c, false, "plain"], [Vector3(0, 0.36, -0.27), Vector3(0.20, 0.13, 0.13), c, false, "plain"]] + _two(Vector3(0.10, 0.05, 0.05), Vector3(0.13, 0.09, 0.20), BEAK),
		[[Vector3(0, 0.14, 0.02), Vector3(0.30, 0.29, 0.30), c, false, "plain"], [Vector3(0, 0.10, 0.22), Vector3(0.19, 0.08, 0.14), BEAK, false, "plain"]] + _two(Vector3(0.09, 0.19, 0.168), Vector3(0.065, 0.085, 0.02), INK),
		Vector3(0, 0.38, 0.14), [[Vector3(0.03, -0.07, -0.02), Vector3(0.07, 0.17, 0.32), c.darkened(0.14), false, "plain"]], Vector3(0.19, 0.34, 0))


func _penguin(c: Color) -> void:
	_build([[Vector3(0, 0.29, 0), Vector3(0.40, 0.44, 0.32), c, false, "plain"], [Vector3(0, 0.26, 0.165), Vector3(0.28, 0.32, 0.02), WHITE, false, "plain"]] + _two(Vector3(0.11, 0.05, 0.10), Vector3(0.14, 0.09, 0.22), BEAK),
		[[Vector3(0, 0.13, 0), Vector3(0.34, 0.27, 0.30), c, false, "plain"], [Vector3(0, 0.10, 0.155), Vector3(0.26, 0.17, 0.02), WHITE, false, "plain"], [Vector3(0, 0.07, 0.20), Vector3(0.11, 0.06, 0.10), BEAK, false, "plain"]] + _two(Vector3(0.08, 0.14, 0.172), Vector3(0.055, 0.075, 0.02), INK),
		Vector3(0, 0.50, 0), [[Vector3(0.03, -0.14, 0), Vector3(0.06, 0.30, 0.18), c.darkened(0.12), false, "plain"]], Vector3(0.20, 0.46, 0))


func _owl(c: Color) -> void:
	_build([[Vector3(0, 0.28, 0), Vector3(0.40, 0.42, 0.34), c, false, "plain"], [Vector3(0, 0.25, 0.175), Vector3(0.27, 0.29, 0.02), c.lightened(0.45), false, "plain"]] + _two(Vector3(0.10, 0.045, 0.10), Vector3(0.12, 0.08, 0.18), BEAK),
		[[Vector3(0, 0.15, 0), Vector3(0.46, 0.30, 0.34), c.lightened(0.06), false, "plain"], [Vector3(0, 0.08, 0.19), Vector3(0.07, 0.09, 0.05), BEAK, false, "plain"]] + _two(Vector3(0.11, 0.16, 0.172), Vector3(0.18, 0.18, 0.02), WHITE) + _two(Vector3(0.11, 0.16, 0.185), Vector3(0.09, 0.11, 0.02), INK) + _two(Vector3(0.18, 0.34, 0.02), Vector3(0.10, 0.10, 0.10), c.darkened(0.15)),
		Vector3(0, 0.48, 0), [[Vector3(0.03, -0.14, 0), Vector3(0.07, 0.32, 0.26), c.darkened(0.16), false, "plain"]], Vector3(0.20, 0.45, 0))


func _frog(c: Color) -> void:
	_build([[Vector3(0, 0.18, -0.03), Vector3(0.44, 0.25, 0.44), c, false, "plain"], [Vector3(0, 0.15, 0.195), Vector3(0.32, 0.17, 0.02), c.lightened(0.55), false, "plain"]] + _two(Vector3(0.25, 0.11, -0.10), Vector3(0.14, 0.20, 0.30), c.darkened(0.12)) + _two(Vector3(0.18, 0.04, 0.22), Vector3(0.13, 0.07, 0.15), c.darkened(0.06)),
		[[Vector3(0, 0.10, 0.04), Vector3(0.42, 0.20, 0.34), c.lightened(0.05), false, "plain"], [Vector3(0, 0.05, 0.215), Vector3(0.26, 0.028, 0.012), c.darkened(0.55), false, "plain"]] + _two(Vector3(0.13, 0.24, 0.08), Vector3(0.14, 0.13, 0.14), c.lightened(0.05)) + _two(Vector3(0.13, 0.25, 0.155), Vector3(0.10, 0.09, 0.02), WHITE) + _two(Vector3(0.13, 0.25, 0.168), Vector3(0.05, 0.07, 0.02), INK) + _two(Vector3(0.17, 0.09, 0.213), Vector3(0.06, 0.04, 0.012), PINK),
		Vector3(0, 0.29, 0.06))


func _mouse(c: Color) -> void:
	_build([[Vector3(0, 0.20, -0.05), Vector3(0.32, 0.28, 0.42), c, false, "plain"], [Vector3(0, 0.11, -0.36), Vector3(0.06, 0.06, 0.24), PINK, false, "plain"], [Vector3(0, 0.19, -0.47), Vector3(0.055, 0.16, 0.055), PINK, false, "plain"]] + _two(Vector3(0.10, 0.04, 0.10), Vector3(0.10, 0.07, 0.15), PINK),
		[[Vector3(0, 0.10, 0.05), Vector3(0.30, 0.25, 0.27), c.lightened(0.05), false, "plain"], [Vector3(0, 0.06, 0.21), Vector3(0.15, 0.11, 0.09), c.lightened(0.35), false, "plain"], [Vector3(0, 0.10, 0.262), Vector3(0.06, 0.05, 0.03), PINK, false, "plain"]] + _two(Vector3(0.09, 0.15, 0.188), Vector3(0.06, 0.085, 0.02), INK),
		Vector3(0, 0.27, 0.13), [[Vector3(0, 0.09, 0), Vector3(0.20, 0.20, 0.06), c.darkened(0.08), false, "plain"], [Vector3(0, 0.09, 0.032), Vector3(0.12, 0.12, 0.012), PINK, false, "plain"]], Vector3(0.16, 0.18, 0.0), true)


func _hedgehog(c: Color) -> void:
	var b := [[Vector3(0, 0.23, -0.07), Vector3(0.44, 0.33, 0.48), c, false, "plain"], [Vector3(0, 0.09, 0.0), Vector3(0.36, 0.10, 0.50), c.lightened(0.55), false, "plain"]] + _two(Vector3(0.11, 0.035, 0.12), Vector3(0.10, 0.07, 0.12), INK.lightened(0.2))
	for i in 3: # its spikes stand up in rows
		for j in 4:
			b.append([Vector3((i - 1) * 0.15, 0.42, 0.10 - j * 0.125), Vector3(0.06, 0.13, 0.06), c.lightened(0.18 + 0.22 * ((i + j) % 2)), false, "plain"])
			b += _two(Vector3(0.24, 0.17 + i * 0.09, 0.08 - j * 0.12), Vector3(0.08, 0.055, 0.055), c.lightened(0.15 + 0.2 * ((i + j) % 2)))
	_build(b, [[Vector3(0, 0.05, 0.06), Vector3(0.28, 0.22, 0.20), c.lightened(0.55), false, "plain"], [Vector3(0, 0.02, 0.19), Vector3(0.14, 0.11, 0.10), c.lightened(0.65), false, "plain"], [Vector3(0, 0.06, 0.25), Vector3(0.07, 0.06, 0.04), INK, false, "plain"]] + _two(Vector3(0.085, 0.09, 0.163), Vector3(0.055, 0.075, 0.02), INK),
		Vector3(0, 0.18, 0.17), [[Vector3(0, 0.03, 0), Vector3(0.10, 0.10, 0.05), c.lightened(0.35), false, "plain"]], Vector3(0.13, 0.16, 0.05), true)


func _bunny(c: Color) -> void:
	_build([[Vector3(0, 0.21, -0.05), Vector3(0.34, 0.30, 0.42), c, false, "plain"], [Vector3(0, 0.23, -0.30), Vector3(0.15, 0.15, 0.12), WHITE, false, "plain"]] + _two(Vector3(0.12, 0.045, 0.08), Vector3(0.12, 0.08, 0.24), c.lightened(0.25)),
		[[Vector3(0, 0.12, 0.03), Vector3(0.31, 0.27, 0.27), c.lightened(0.05), false, "plain"], [Vector3(0, 0.06, 0.18), Vector3(0.15, 0.10, 0.05), WHITE, false, "plain"], [Vector3(0, 0.10, 0.21), Vector3(0.055, 0.045, 0.02), PINK, false, "plain"]] + _two(Vector3(0.09, 0.16, 0.168), Vector3(0.06, 0.09, 0.02), INK),
		Vector3(0, 0.32, 0.12), [[Vector3(0, 0.17, 0), Vector3(0.11, 0.36, 0.07), c, false, "plain"], [Vector3(0, 0.17, 0.037), Vector3(0.055, 0.27, 0.012), PINK, false, "plain"]], Vector3(0.09, 0.24, 0.0), true)


# --- Being petted ---------------------------------------------------------------------------

func prompt(who: String) -> String:
	return "PET" if state.has("at") and not level.fighting() and not level.done and absf(level.players[who].global_position.y - global_position.y) < 0.6 else ""


## Host: has the friend petted it a moment ago, and this one not yet?
func calls(who: String) -> bool:
	return level.clock - _petted.get(level.other(who), -99.0) < TOGETHER - 2.0 and level.clock - _petted.get(who, -99.0) > TOGETHER and prompt(who) != ""


func host_use(who: String, down: bool) -> void:
	if not down or prompt(who) == "":
		return
	_petted[who] = level.clock
	var both: bool = level.clock - _petted.get(level.other(who), -99.0) < TOGETHER
	if both:
		_petted.clear()
	level.set_state(id, {"n": state.get("n", 0) + 1, "by": who, "both": state.get("both", 0) + (1 if both else 0)})


func apply(old: Dictionary, instant: bool) -> void:
	visible = state.has("at")
	if not visible:
		return
	if _solid == null: # explorers can't walk through it, and everybody who looks for a way knows it is there
		position = state.at
		rotation.y = state.get("yaw", 0.0)
		_solid = StaticBody3D.new()
		_solid.collision_layer = Level.THIN
		_solid.set_meta("slip", true)
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = 0.30
		s.height = 0.62
		c.shape = s
		c.position.y = 0.31
		_solid.add_child(c)
		add_child(_solid)
	if instant or state.get("n", 0) == old.get("n", 0):
		return
	var p: Player = level.players[state.by]
	var to := (p.global_position - global_position) * Vector3(1, 0, 1)
	_joy = 1.5
	_lean = to.normalized() * 0.10
	p.step_to(global_position, 0.84)
	p.reach_for(global_position + Vector3(0, 0.62, 0), 1.1, true)
	Sfx.play(VOICE[kind][0], VOICE[kind][1] * randf_range(0.96, 1.05), 0.0, global_position)
	Fx.hearts(level, global_position + Vector3(0, 1.0, 0), Props.who_color(state.by), 2)
	if state.by == level.active:
		Settings.buzz(20)
	if state.get("both", 0) > old.get("both", 0):
		await get_tree().create_timer(0.55, false).timeout
		if is_inside_tree():
			_somersault()


func _somersault() -> void:
	_trick = 0.0
	_joy = 2.2
	Sfx.play("pal_happy", VOICE[kind][1], 0.0, global_position)
	Sfx.play("leap", 1.3, -3.0, global_position)
	Settings.buzz(40)
	Fx.hearts(level, global_position + Vector3(0, 1.3, 0), Props.ORANGE, 3)
	Fx.hearts(level, global_position + Vector3(0, 1.3, 0), Props.CORAL, 3)
	Fx.ring(level, global_position + Vector3(0, 0.06, 0), Color(1, 0.86, 0.4, 0.8), 2.4, 0.5)


# --- What it does all day ----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not visible or level.players.size() < 2 or level.me().global_position.distance_squared_to(global_position) > 900.0:
		return
	_t += delta
	_joy = maxf(_joy - delta, 0.0)
	var a: Vector3 = level.players.orange.global_position - global_position
	var b: Vector3 = level.players.coral.global_position - global_position
	var d := a if a.length_squared() < b.length_squared() else b
	var near := d.length() < 5.5 and absf(d.y) < 2.0
	var want := clampf(angle_difference(global_rotation.y, atan2(d.x, d.z)), -PI, PI) if near else 0.5 * sin(_t * 0.4)
	_look = lerp_angle(_look, want, 1.0 - exp(-6.0 * delta))
	_body.rotation.y = lerp_angle(_body.rotation.y, _look, 1.0 - exp(-3.0 * delta)) # first the head, then the rest of it
	_head.rotation.y = clampf(angle_difference(_body.rotation.y, _look), -0.8, 0.8)
	_head.rotation.x = lerpf(_head.rotation.x, 0.22 if _joy > 0.0 else (-0.16 if near else 0.06 * sin(_t * 1.1)), 1.0 - exp(-8.0 * delta))
	_next_hop -= delta
	if _next_hop <= 0.0 and _hop < 0.0 and _trick < 0.0:
		_hop = 0.0
		_next_hop = randf_range(1.6, 3.0) if near else randf_range(3.5, 7.0)
	var up := 0.0
	var squash := 1.0 + 0.022 * sin(_t * 3.0)
	if _hop >= 0.0:
		_hop += delta / 0.34
		up = 0.16 * sin(minf(_hop, 1.0) * PI)
		if _hop >= 1.0:
			_hop = -1.0
	if _joy > 0.0:
		squash -= 0.10 * absf(sin(_t * 12.0)) * minf(_joy, 1.0)
	_turn.rotation.x = 0.0
	if _trick >= 0.0:
		_trick += delta / 0.85
		var k := minf(_trick, 1.0)
		up = 1.25 * 4.0 * k * (1.0 - k)
		_turn.rotation.x = -TAU * smoothstep(0.08, 0.92, k)
		if _trick >= 1.0:
			_trick = -1.0
			Fx.dust(level, global_position, 9)
			Sfx.play("land", 1.5, -8.0, global_position)
	_turn.position = Vector3(0, 0.34 + up, 0) + (_lean.rotated(Vector3.UP, -global_rotation.y) * minf(_joy, 1.0))
	_turn.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))
	var flap := (0.5 + 0.5 * sin(_t * 26.0)) if _joy > 0.0 or _trick >= 0.0 else maxf(sin(_t * 1.3) - 0.93, 0.0) * 5.0
	for i in _limbs.size():
		_limbs[i].rotation.z = (-1.0 if i == 0 else 1.0) * flap * (0.35 if kind in ["mouse", "bunny", "hedgehog"] else 1.1)
