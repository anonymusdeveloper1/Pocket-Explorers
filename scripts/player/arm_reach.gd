class_name ArmReach
extends SkeletonModifier3D
## Lifts one arm of an explorer toward a point, on top of whatever clip is playing:
## a raised hand, a clap in the air, a hand that strokes an animal.

var to := Vector3.ZERO ## in the world
var k := 0.0 ## 0 the clip alone, 1 the arm points there
var left := false ## which arm


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null or k < 0.01:
		return
	var goal := s.global_transform.affine_inverse() * to
	var side := "Left" if left else "Right"
	_point(s, side + "Arm", side + "ForeArm", goal)
	_point(s, side + "ForeArm", side + "Hand", goal)


## Turns one bone, so that the next one lies in the direction of the goal.
func _point(s: Skeleton3D, bone: String, next: String, goal: Vector3) -> void:
	var i := s.find_bone(bone)
	var j := s.find_bone(next)
	if i < 0 or j < 0:
		return
	var g := s.get_bone_global_pose(i)
	var now := (s.get_bone_global_pose(j).origin - g.origin).normalized()
	var want := (goal - g.origin).normalized()
	if now.is_zero_approx() or want.is_zero_approx() or now.dot(want) < -0.999:
		return
	g.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now, want), smoothstep(0.0, 1.0, k))) * g.basis
	s.set_bone_global_pose(i, g)
