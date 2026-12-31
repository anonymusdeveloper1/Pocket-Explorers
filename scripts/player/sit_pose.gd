class_name SitPose
extends SkeletonModifier3D
## Folds the legs of an explorer who sits, on top of whatever clip is playing: thighs ahead and a little apart, shins down.

var k := 0.0 ## 0 the clip alone, 1 it sits
var body: Node3D ## looks along its Z


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null or body == null or k < 0.01:
		return
	var turn := s.global_basis.orthonormalized().inverse() * body.global_basis.orthonormalized()
	for q: Array in [["Left", 1.0], ["Right", -1.0]]:
		_lay(s, q[0] + "UpLeg", q[0] + "Leg", turn * Vector3(q[1] * 0.42, -0.16, 1.0))
		_lay(s, q[0] + "Leg", q[0] + "Foot", turn * Vector3(q[1] * 0.10, -1.0, 0.18))


## Turns one bone, so that the next one lies in this direction.
func _lay(s: Skeleton3D, bone: String, next: String, want: Vector3) -> void:
	var i := s.find_bone(bone)
	var j := s.find_bone(next)
	if i < 0 or j < 0:
		return
	var g := s.get_bone_global_pose(i)
	var now := (s.get_bone_global_pose(j).origin - g.origin).normalized()
	if now.is_zero_approx():
		return
	g.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now, want.normalized()), smoothstep(0.0, 1.0, k))) * g.basis
	s.set_bone_global_pose(i, g)
