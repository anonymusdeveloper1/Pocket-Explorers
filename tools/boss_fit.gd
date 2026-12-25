extends Node
## Measures every pose of a boss: which part is how deep in the floor, and how far it reaches.
## With "move" it runs to and fro and turns instead, and every moment with a leg in the floor is told.
## godot --headless --path . res://tools/boss_fit.tscn -- <boss> [size] [pose,pose | move [speed]]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var rig: BossRig = (load("res://scripts/bosses/%s_rig.gd" % a[0]) as GDScript).new()
	rig.size = float(a[1]) if a.size() > 1 else 1.0
	add_child(rig)
	var mesh: MeshInstance3D = rig.find_children("*", "MeshInstance3D", true, false)[0]
	var arr: Array = mesh.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	if a.size() > 2 and a[2] == "move":
		_move(rig, mesh, v, bones, w, per, float(a[3]) if a.size() > 3 else 4.0)
		return
	for pose: String in rig.poses:
		if a.size() > 2 and not pose in a[2].split(","):
			continue
		rig.place(Vector3.ZERO, 0.0, pose)
		for i in 90: # until everything hangs still
			rig.step(1.0 / 60.0, Vector3.ZERO, 0.0, pose)
		var by: Array[Transform3D] = []
		var names := []
		for i in mesh.skin.get_bind_count():
			var b := mesh.skin.get_bind_bone(i)
			b = b if b >= 0 else rig.bones.find_bone(mesh.skin.get_bind_name(i))
			names.append(rig.bones.get_bone_name(b))
			by.append(rig.bones.global_transform * rig.bones.get_bone_global_pose(b) * mesh.skin.get_bind_pose(i))
		var low := {}
		var lo := Vector3.INF
		var hi := -Vector3.INF
		var near := {} # how far ahead each part reaches below the height of a rail
		for i in range(0, v.size(), 3):
			var at := Vector3.ZERO
			var best := 0
			for j in per:
				at += by[bones[i * per + j]] * v[i] * w[i * per + j]
				if w[i * per + j] > w[i * per + best]:
					best = j
			var n: String = names[bones[i * per + best]]
			low[n] = minf(low.get(n, 9.0), at.y)
			lo = lo.min(at)
			hi = hi.max(at)
			if at.y < 1.0:
				near[n] = maxf(near.get(n, -9.0), at.z)
		var deep := low.keys().filter(func(n): return low[n] < -0.06)
		deep.sort_custom(func(p, q): return low[p] < low[q])
		var out := near.keys()
		out.sort_custom(func(p, q): return near[p] > near[q])
		var hands := {}
		for h: String in ["HandL", "HandR"]:
			if rig.has_bone(h):
				hands[h] = rig.at_bone(h, Vector3(0, -0.4, 0)).snappedf(0.1)
		if a.has("hands"):
			print("             fists: ", hands)
		print("%-12s x %.1f..%.1f  y %.1f..%.1f  z %.1f..%.1f  gold %s | in the floor: %s | furthest ahead below 1 m: %s" % [pose, lo.x, hi.x, lo.y, hi.y, lo.z, hi.z, rig.gold_at().snappedf(0.1), ", ".join(deep.map(func(n): return "%s %.2f" % [n, low[n]])), ", ".join(out.slice(0, 3).map(func(n): return "%s %.1f" % [n, near[n]]))])
	get_tree().quit()


func _move(rig: BossRig, mesh: MeshInstance3D, v: PackedVector3Array, bones: PackedInt32Array, w: PackedFloat32Array, per: int, fast: float) -> void:
	var at := Vector3.ZERO
	var yaw := 0.0
	rig.place(at, yaw, "walk")
	var worst := {}
	for n in 900:
		var t := n / 60.0
		var go := Vector3(1 if fmod(t, 5.0) < 2.5 else -1, 0, 0) * fast if t < 7.5 else Vector3(sin(yaw), 0, cos(yaw)) * fast
		if fmod(t, 5.0) > 2.2 and fmod(t, 5.0) < 2.6: # it stops and turns round
			go = Vector3.ZERO
		yaw += 0.0 if t < 7.5 else 1.4 / 60.0
		at += go / 60.0
		rig.step(1.0 / 60.0, at, yaw, "walk")
		if n % 3:
			continue
		var by: Array[Transform3D] = []
		var names := []
		for i in mesh.skin.get_bind_count():
			var b := mesh.skin.get_bind_bone(i)
			b = b if b >= 0 else rig.bones.find_bone(mesh.skin.get_bind_name(i))
			names.append(rig.bones.get_bone_name(b))
			by.append(rig.bones.global_transform * rig.bones.get_bone_global_pose(b) * mesh.skin.get_bind_pose(i))
		for i in range(0, v.size(), 11):
			var p := Vector3.ZERO
			for j in per:
				p += by[bones[i * per + j]] * v[i] * w[i * per + j]
			if p.y < -0.25:
				var k: String = names[bones[i * per]]
				if not worst.has(k) or worst[k][0] > p.y:
					var f: Array = rig.feet.filter(func(q): return q.leg == k or q.foot == k)
					worst[k] = [p.y, "%.2f s, foot %s from the hip, step %.2f, high %.2f" % [t, (f[0].at - at).snappedf(0.1) if f else "-", f[0].t if f else 0.0, f[0].high if f else 0.0]]
	print("moving at %.1f m/s, in the floor by more than 0.25 m: %s" % [fast, worst if worst else "nothing"])
	get_tree().quit()
