class_name HeadTurn
extends SkeletonModifier3D
## Bends an explorer on top of whatever clip is playing: an archer stands
## sideways, tilts the upper body up or down and still looks at the target.

var yaw := 0.0 ## where the target is, seen from the body, in radians
var pitch := 0.0 ## up is positive
var twist := 0.0 ## turns the upper body, so the arrow points at the aiming point


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null or absf(yaw) + absf(pitch) + absf(twist) < 0.01:
		return
	var side := Vector3(sin(yaw), 0, cos(yaw)).cross(Vector3.UP).normalized()
	_turn(s, "Spine", Basis(side, pitch * 0.85) * Basis(Vector3.UP, twist))
	_turn(s, "Head", Basis(Vector3.UP, yaw * 0.85 - twist))


func _turn(s: Skeleton3D, bone: String, by: Basis) -> void:
	var i := s.find_bone(bone)
	if i >= 0:
		var g := s.get_bone_global_pose(i)
		g.basis = by * g.basis
		s.set_bone_global_pose(i, g)
