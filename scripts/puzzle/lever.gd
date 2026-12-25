class_name Lever
extends Part
## A control. kind "lever" and "wheel" act while held; "button" acts once.
## `only` limits it to one explorer and lights the lamp in that colour.

var kind := "lever"
var label := "HOLD"
var _arm: Node3D
var _lamp: MeshInstance3D
var _angle := 0.0


func _ready() -> void:
	var g := Props.GREY
	add_child(Vox.node([[Vector3(0, 0.05, 0), Vector3(1.5, 0.10, 1.3), Props.GOLD], [Vector3(0, 0.12, 0), Vector3(1.26, 0.10, 1.06), Props.GREY_D]], 0.03))
	body(Vector3(0.8, 1.0, 0.7), Vector3(0, 0.5, 0))
	_arm = Node3D.new()
	add_child(_arm)
	match kind:
		"lever":
			add_child(Vox.node([[Vector3(-0.27, 0.40, 0), Vector3(0.24, 0.56, 0.72), g], [Vector3(0.27, 0.40, 0), Vector3(0.24, 0.56, 0.72), g], [Vector3(-0.27, 0.72, 0), Vector3(0.24, 0.16, 0.44), g], [Vector3(0.27, 0.72, 0), Vector3(0.24, 0.16, 0.44), g], [Vector3(0, 0.30, 0), Vector3(0.34, 0.34, 0.66), Props.GREY_D]], 0.05))
			_arm.position.y = 0.45
			_arm.add_child(Vox.node([[Vector3(0, 0.36, 0), Vector3(0.18, 0.72, 0.18), Props.GOLD], [Vector3(0, 0.76, 0), Vector3(0.58, 0.18, 0.20), Props.GOLD.lightened(0.15)]], 0.04))
		"wheel":
			add_child(Vox.node([[Vector3(0, 0.45, 0), Vector3(0.42, 0.72, 0.36), g], [Vector3(0, 0.88, 0), Vector3(0.30, 0.22, 0.46), Props.GREY_D]], 0.05))
			_arm.position = Vector3(0, 0.90, 0.32)
			var b := [[Vector3.ZERO, Vector3(0.24, 0.24, 0.22), Props.GREY_D]]
			for i in 8:
				var a := TAU * i / 8.0
				b.append([Vector3(cos(a), sin(a), 0) * 0.40, Vector3(0.24, 0.24, 0.16), Props.TEAL if i % 2 else Props.TEAL.lightened(0.15)])
			b.append([Vector3.ZERO, Vector3(0.80, 0.10, 0.10), Props.GOLD])
			b.append([Vector3.ZERO, Vector3(0.10, 0.80, 0.10), Props.GOLD])
			_arm.add_child(Vox.node(b, 0.03))
			Hum.on(_arm, "loop_crank", 0.0, 2.6)
		"button":
			add_child(Vox.node([[Vector3(0, 0.45, 0), Vector3(0.56, 0.72, 0.56), g]], 0.05))
			_arm.position.y = 0.86
			_arm.add_child(Vox.node([[Vector3.ZERO, Vector3(0.40, 0.18, 0.40), Props.GOLD, true]], 0.03))
	_lamp = Vox.node([[Vector3.ZERO, Vector3(0.18, 0.18, 0.18), Color.WHITE]], 0.02)
	_lamp.position = Vector3(0.50, 0.26, 0.42)
	add_child(_lamp)
	_paint()


func prompt(who: String) -> String:
	if state.get("locked", false) or state.get("done", false):
		return ""
	var only: String = state.get("only", "")
	if only != "" and only != who:
		return ""
	var by: String = state.get("by", "")
	return label if by == "" or by == who else ""


func host_use(who: String, down: bool) -> void:
	if kind == "button":
		if down and prompt(who) != "":
			level.set_state(id, {"done": true})
	elif down and prompt(who) != "":
		var side := 1.0 if level.use_at.z >= global_position.z else -1.0
		level.set_state(id, {"by": who, "side": side if _room(side) or not _room(-side) else -side})
	elif not down and state.get("by", "") == who:
		level.set_state(id, {"by": ""})


## Is there room for an explorer on this side? Between a handle and a wall somebody would be stuck.
func _room(side: float) -> bool:
	var c := CapsuleShape3D.new()
	c.radius = 0.31
	c.height = 1.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.collision_mask = Level.BUMP
	q.transform.origin = global_position + Vector3(0, 0.78, 0.92 * side)
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func held() -> bool:
	return state.get("by", "") != ""


func apply(old: Dictionary, instant: bool) -> void:
	for who: String in level.players:
		var p: Player = level.players[who]
		if state.get("by", "") == who:
			p.holding = id
			var stand := global_position + Vector3(0, 0, 0.92 * state.get("side", 1.0))
			if p.local:
				p.global_position = Vector3(stand.x, p.global_position.y, stand.z)
				p.velocity = Vector3.ZERO
			var d := global_position - stand
			p.facing = atan2(d.x, d.z)
		elif p.holding == id:
			p.holding = ""
	if not instant:
		if old.get("by", "") != state.get("by", ""):
			Sfx.play("lever_on" if held() else "lever_off", 1.0, 0.0, global_position)
		if state.get("done", false) and not old.get("done", false):
			Sfx.play("button", 1.0, 0.0, global_position)
			Sfx.play("chime", 1.0, -2.0, global_position)
			Fx.sparkle(level, global_position + Vector3.UP, Props.GOLD)
		if old.get("locked", false) and not state.get("locked", false):
			Sfx.play("chime", 1.2, -3.0, global_position)
			Fx.sparkle(level, global_position + Vector3.UP, Props.TEAL)
	_paint()


func _paint() -> void:
	if _lamp == null:
		return
	var only: String = state.get("only", "")
	var c := Color(0.35, 1.0, 0.55)
	if state.get("locked", false):
		c = Color(0.30, 0.28, 0.34)
	elif only != "":
		c = Props.who_color(only)
	_lamp.material_override = Vox.glow(c, 0.3 if state.get("locked", false) else 2.0)


func _process(delta: float) -> void:
	match kind:
		"lever":
			_angle = lerpf(_angle, 0.85 * state.get("side", 1.0) if held() else -0.55 * state.get("side", 1.0), 1.0 - exp(-10.0 * delta))
			_arm.rotation.x = _angle
		"wheel":
			if held():
				_angle += delta * 2.6
			_arm.rotation.z = _angle
		"button":
			_arm.position.y = lerpf(_arm.position.y, 0.80 if state.get("done", false) else 0.88, 1.0 - exp(-12.0 * delta))
