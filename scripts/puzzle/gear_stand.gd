class_name GearStand
extends Part
## A pedestal with a tool on it, for one explorer. The tool stays theirs for the
## whole challenge.

var kind := "hammer"
var only := "orange"
var _tool: Node3D
var _light: OmniLight3D
var _t := 0.0


func _ready() -> void:
	reach = 1.7
	var c := Props.who_color(only)
	add_child(Vox.node([[Vector3(0, 0.12, 0), Vector3(1.5, 0.24, 1.5), Props.GREY_D], [Vector3(0, 0.40, 0), Vector3(0.95, 0.40, 0.95), Props.CREAM.darkened(0.08)], [Vector3(0, 0.64, 0), Vector3(1.15, 0.14, 1.15), c], [Vector3(0, 0.73, 0), Vector3(0.7, 0.05, 0.7), Props.GLOW, true]], 0.05))
	body(Vector3(1.0, 1.4, 1.0), Vector3(0, 0.7, 0))
	_tool = Node3D.new()
	var m := Gear.model(kind, only)
	m.rotation.z = 0.35
	m.position.y = -0.1
	_tool.add_child(m)
	_tool.scale = Vector3.ONE * 1.35
	_tool.position.y = 1.55
	add_child(_tool)
	_light = Props.light(Vector3(0, 1.7, 0.6), Gear.color(kind), 1.6, 4.0)
	add_child(_light)
	var l := Glyphs.label(Gear.KINDS[kind].name, 0.33, c.lightened(0.45))
	l.position.y = 2.62
	l.name = "Name"
	add_child(l)


func prompt(who: String) -> String:
	return "TAKE" if who == only and not state.get("taken", false) else ""


func host_use(who: String, down: bool) -> void:
	if down and prompt(who) != "":
		level.set_state(id, {"taken": true})


func apply(old: Dictionary, instant: bool) -> void:
	var taken: bool = state.get("taken", false)
	_tool.visible = not taken
	_light.visible = not taken
	get_node("Name").visible = not taken
	if not level.players.has(only):
		return
	var p: Player = level.players[only]
	p.set_gear(kind if taken else "")
	if taken and not old.get("taken", false) and not instant:
		Sfx.jingle("gear_get", 1.4)
		Settings.buzz(40)
		Fx.sparkle(level, global_position + Vector3(0, 1.6, 0), Gear.color(kind), 40)
		Fx.ring(level, global_position + Vector3(0, 0.1, 0), Gear.color(kind), 3.0, 0.6)
		p.do_emote("cheer", 1.2)
		p.use_gear(0.8)
		if only == level.active:
			level.toast.emit("You got the %s!" % (Gear.KINDS[kind].name as String).to_lower())


func _process(delta: float) -> void:
	_t += delta
	_tool.rotation.y = _t * 1.1
	_tool.position.y = 1.55 + sin(_t * 2.0) * 0.08
