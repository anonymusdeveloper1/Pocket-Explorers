class_name NightLamp
extends Node3D
## A small lantern in the hand of an explorer, for the night. It has their colour and lights the ground round them.

var player: Player
var night: Dusk ## only when it is dark enough. Without one: always
var _bone := -1
var _swing := Vector2.ZERO
var _was := Vector3.INF


static func give(p: Player) -> NightLamp:
	var n := NightLamp.new()
	n.player = p
	p.add_child(n)
	return n


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var c := Props.who_color(player.who)
	add_child(Vox.node([[Vector3(0, -0.06, 0), Vector3(0.03, 0.12, 0.03), Props.WOOD_D], [Vector3(0, -0.14, 0), Vector3(0.24, 0.05, 0.24), Props.WOOD_D], [Vector3(0, -0.26, 0), Vector3(0.17, 0.20, 0.17), c.lerp(Color(1.0, 0.95, 0.80), 0.35), true], [Vector3(0, -0.38, 0), Vector3(0.24, 0.05, 0.24), Props.WOOD_D]], 0.0))
	var l := Props.light(Vector3(0, 0.35, 0), c.lerp(Color(1.0, 0.92, 0.76), 0.45), 1.5, 5.2)
	add_child(l)


func _process(delta: float) -> void:
	var a := player.avatar
	visible = a != null and a.visible and player.visible and (night == null or night.power > 0.45)
	if a == null:
		return
	var s := a.skeleton
	if _bone < 0:
		_bone = s.find_bone("LeftHand")
	var x := (s.global_transform * s.get_bone_global_pose(_bone)).origin
	var v := (x - _was) / maxf(delta, 0.001) if _was != Vector3.INF else Vector3.ZERO
	_was = x
	_swing = _swing.lerp(Vector2(clampf(v.x, -5, 5), clampf(v.z, -5, 5)) * 0.09, 1.0 - exp(-7.0 * delta))
	global_transform = Transform3D(Basis(Vector3.BACK, -_swing.x) * Basis(Vector3.RIGHT, _swing.y) * Basis(Vector3.UP, a.global_rotation.y), x)
