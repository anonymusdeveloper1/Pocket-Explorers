class_name Weight
extends Part
## A keyed counterweight. state.at is "pad", "ground", "held" or "socket".

var shape := "cube"
var home := Vector3.ZERO
var _visual: Node3D
var _t := 0.0


func _ready() -> void:
	home = position
	_visual = Props.weight(shape)
	add_child(_visual)


func prompt(who: String) -> String:
	if level.players[who].carrying != "":
		return ""
	return "GRAB" if state.at in ["pad", "ground", "scale"] else ""


func host_use(who: String, down: bool) -> void:
	if not down:
		return
	if state.at in ["pad", "ground", "scale"] and level.players[who].carrying == "":
		level.set_state(id, {"at": "held", "by": who})
	elif state.at == "held" and state.by == who:
		_put_down(who)


func _put_down(who: String) -> void:
	var p: Player = level.players[who]
	var here := level.use_at
	var s := level.open_socket_near(here)
	if s:
		var no := level.refuse_place(self, s) if s.shape == shape else ""
		if no != "":
			level.set_state(id, {"at": "pad", "by": ""})
			level.event.rpc("wrong_text", s.id, no)
		elif s.shape == shape:
			level.set_state(id, {"at": "socket", "by": "", "pos": s.position})
			level.set_state(s.id, {"filled": id})
		else:
			level.set_state(id, {"at": "pad", "by": ""})
			level.event.rpc("wrong", s.id, who)
		return
	var rest := level.rest_near(here)
	if rest:
		level.set_state(id, {"at": "scale", "on": rest.id, "by": ""})
		return
	var ahead := here + Vector3(sin(p.facing), 0, cos(p.facing)) * 0.85
	for spot: Vector3 in [ahead, here]:
		if level.terrain.is_safe(Vector3(spot.x, level.terrain.height(spot.x, spot.z), spot.z), 0.45) and absf(level.terrain.height(spot.x, spot.z) - here.y) < 0.4:
			level.set_state(id, {"at": "ground", "by": "", "pos": Vector3(spot.x, level.terrain.height(spot.x, spot.z), spot.z)})
			return
	level.event.rpc("cannot_drop", id, who)


func apply(old: Dictionary, instant: bool) -> void:
	for who: String in level.players:
		var p: Player = level.players[who]
		if state.at == "held" and state.by == who:
			p.carrying = id
			if not instant:
				p.avatar.kick(-2.0)
				Sfx.play("grab", 1.0, 0.0, global_position)
		elif p.carrying == id:
			p.carrying = ""
	if state.at != "held":
		var to := home
		if state.at == "scale":
			to = level.parts[state.on].seat(id)
		elif state.at != "pad":
			to = state.pos
		var from := global_position
		rotation = Vector3.ZERO
		position = to
		if not instant and old.get("at", "") == "held":
			if state.at == "pad":
				Fx.sparkle(level, from, Props.shape_color(shape), 12)
				Fx.sparkle(level, to + Vector3.UP * 0.5, Props.shape_color(shape), 16)
			else:
				Fx.dust(level, to, 12)
				Sfx.play("place", 1.0, 0.0, to)
				_visual.scale = Vector3(1.25, 0.7, 1.25)
				_visual.create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	reset_physics_interpolation()


func _process(delta: float) -> void:
	_t += delta
	if state.at == "held":
		var p: Player = level.players.get(state.by)
		if p:
			var x := p.get_global_transform_interpolated()
			var b := Basis(Vector3.UP, p.avatar.rotation.y)
			global_position = x.origin + b * Vector3(0, 0.48 + sin(_t * 9.0) * 0.015, 0.68)
			global_basis = b
			_visual.position.y = 0.0
	elif state.at == "scale":
		position = position.lerp(level.parts[state.on].seat(id), 1.0 - exp(-10.0 * delta))
	elif state.at == "pad":
		_visual.position.y = 0.10 + sin(_t * 2.0) * 0.05
	else:
		_visual.position.y = 0.0
