class_name Chick
extends Pal
## A penguin of Penguin Pass: the baby that is thrown from one to the next, or its mother in the nest. It is no toy: nobody pets it.

const DOWN := Color(0.62, 0.66, 0.78) ## the colour of a baby's down

var grown := false
var mood := "wait" ## wait, held, fly, home
var turn := 0.0 ## where it looks, in the world, when it doesn't look round by itself
var _spin := 0.0


static func baby() -> Chick:
	var n := Chick.new()
	n.kind = "penguin"
	return n


static func mother() -> Chick:
	var n := baby()
	n.grown = true
	n.mood = "nest"
	return n


func _ready() -> void:
	super()
	visible = true
	scale = Vector3.ONE * (1.95 if grown else 1.18)


func _penguin(c: Color) -> void:
	if grown:
		super(Color(0.16, 0.20, 0.36))
		return
	_build([[Vector3(0, 0.26, 0), Vector3(0.42, 0.40, 0.36), DOWN, false, "plain"], [Vector3(0, 0.24, 0.185), Vector3(0.28, 0.28, 0.02), WHITE, false, "plain"]] + _two(Vector3(0.11, 0.05, 0.10), Vector3(0.13, 0.09, 0.20), BEAK),
		[[Vector3(0, 0.15, 0), Vector3(0.42, 0.33, 0.36), c.lerp(Color(0.20, 0.22, 0.34), 0.6), false, "plain"], [Vector3(0, 0.12, 0.185), Vector3(0.32, 0.22, 0.02), WHITE, false, "plain"], [Vector3(0, 0.07, 0.23), Vector3(0.10, 0.06, 0.09), BEAK, false, "plain"], [Vector3(0, 0.35, 0), Vector3(0.10, 0.09, 0.08), DOWN, false, "plain"]] + _two(Vector3(0.09, 0.15, 0.202), Vector3(0.065, 0.085, 0.02), INK) + _two(Vector3(0.14, 0.07, 0.20), Vector3(0.06, 0.04, 0.012), PINK),
		Vector3(0, 0.44, 0), [[Vector3(0.03, -0.11, 0), Vector3(0.06, 0.24, 0.18), DOWN.darkened(0.10), false, "plain"]], Vector3(0.21, 0.42, 0))


func prompt(_who: String) -> String: return ""
func apply(_old: Dictionary, _instant: bool) -> void: pass


func peep(high := 1.0) -> void: Sfx.play("pal_quack", (0.86 if grown else 1.42) * high * randf_range(0.96, 1.05), -3.0, global_position)


func cheer() -> void:
	_joy = 1.6
	_hop = 0.0


func _process(delta: float) -> void:
	_t += delta
	_joy = maxf(_joy - delta, 0.0)
	var up := 0.0
	var flap := maxf(sin(_t * 1.3) - 0.93, 0.0) * 5.0
	var squash := 1.0 + 0.022 * sin(_t * 3.0)
	var face := turn
	_turn.rotation = Vector3.ZERO
	match mood:
		"fly":
			_spin += delta
			flap = 0.5 + 0.5 * sin(_t * 34.0)
			_turn.rotation.x = -TAU * _spin * 1.1
			_head.rotation.x = -0.2
		"held":
			flap = 0.18 + 0.12 * sin(_t * 9.0)
			_head.rotation.y = 0.45 * sin(_t * 1.7)
			_head.rotation.x = 0.05
		"walk":
			up = 0.07 * absf(sin(_t * 11.0))
			_turn.rotation.z = 0.16 * sin(_t * 11.0)
		_:
			face = turn + 0.35 * sin(_t * 0.6)
			_head.rotation.y = 0.5 * sin(_t * 0.9)
			_head.rotation.x = 0.06 * sin(_t * 1.1)
			_next_hop -= delta
			if _next_hop <= 0.0:
				_next_hop = randf_range(2.0, 4.5)
				_hop = 0.0
	if mood != "fly":
		_spin = 0.0
	if _joy > 0.0:
		flap = 0.5 + 0.5 * sin(_t * 26.0)
		if _hop < 0.0:
			_hop = 0.0
	if _hop >= 0.0:
		_hop += delta / 0.34
		up += (0.30 if _joy > 0.0 else 0.12) * sin(minf(_hop, 1.0) * PI)
		if _hop >= 1.0:
			_hop = -1.0
	_body.rotation.y = lerp_angle(_body.rotation.y, face - global_rotation.y, 1.0 - exp(-10.0 * delta))
	_turn.position = Vector3(0, 0.34 + up, 0)
	_turn.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))
	for i in _limbs.size():
		_limbs[i].rotation.z = (-1.0 if i == 0 else 1.0) * flap * 1.2
