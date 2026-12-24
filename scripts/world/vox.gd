class_name Vox
## Builds voxel meshes from lists of boxes: [centre, size, colour] or
## [centre, size, colour, glow]. Boxes get real bevels so edges catch the light.

static var _solid: StandardMaterial3D
static var _glow: Dictionary = {}


static func solid() -> StandardMaterial3D:
	if _solid == null:
		_solid = StandardMaterial3D.new()
		_solid.vertex_color_use_as_albedo = true
		_solid.vertex_color_is_srgb = true
		_solid.roughness = 0.85
		_solid.metallic_specular = 0.25
	return _solid


static func glow(color: Color, energy := 2.2) -> StandardMaterial3D:
	var key := color.to_html() + str(energy)
	if not _glow.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		m.roughness = 0.6
		_glow[key] = m
	return _glow[key]


static func mesh(boxes: Array, bevel := 0.035, material: Material = null) -> ArrayMesh:
	var plain := _Buf.new()
	var lit := {}
	for b: Array in boxes:
		var buf := plain
		if b.size() > 3 and b[3]:
			var key: Color = b[2]
			if not lit.has(key):
				lit[key] = _Buf.new()
			buf = lit[key]
		_box(buf, b[0], b[1], b[2], minf(bevel, minf(b[1].x, minf(b[1].y, b[1].z)) * 0.3))
	var out := ArrayMesh.new()
	if plain.v.size() > 0:
		plain.commit(out, material if material else solid())
	for key: Color in lit:
		lit[key].commit(out, glow(key))
	out.set_meta("boxes", boxes) # Level makes decorations solid from these
	return out


static func node(boxes: Array, bevel := 0.035, material: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(boxes, bevel, material)
	return mi


static func _box(buf: _Buf, c: Vector3, s: Vector3, col: Color, b: float) -> void:
	var h := s * 0.5
	var i := h - Vector3(b, b, b)
	if b < 0.004:
		i = h
	for axis in 3:
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for sgn: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var q: Array[Vector3] = []
			for k in 4:
				var p := Vector3.ZERO
				p[axis] = sgn * h[axis]
				p[u] = i[u] * (-1.0 if k == 0 or k == 3 else 1.0)
				p[w] = i[w] * (-1.0 if k < 2 else 1.0)
				q.append(c + p)
			buf.quad(q[0], q[1], q[2], q[3], n, col)
	if b < 0.004:
		return
	var edge := col.lightened(0.12)
	for axis in 3: # edges running along this axis
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for su: float in [-1.0, 1.0]:
			for sw: float in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[u] = su
				n[w] = sw
				var a := Vector3.ZERO
				a[u] = su * h[u]
				a[w] = sw * i[w]
				var d := Vector3.ZERO
				d[u] = su * i[u]
				d[w] = sw * h[w]
				var e := Vector3.ZERO
				e[axis] = i[axis]
				buf.quad(c + a - e, c + a + e, c + d + e, c + d - e, n.normalized(), edge)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var sg := Vector3(sx, sy, sz)
				buf.tri(c + sg * Vector3(h.x, i.y, i.z), c + sg * Vector3(i.x, h.y, i.z), c + sg * Vector3(i.x, i.y, h.z), sg.normalized(), edge)


class _Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()

	func tri(p0: Vector3, p1: Vector3, p2: Vector3, nr: Vector3, col: Color) -> void:
		var s := v.size()
		if (p1 - p0).cross(p2 - p0).dot(nr) > 0.0:
			var t := p1
			p1 = p2
			p2 = t
		v.append_array([p0, p1, p2])
		n.append_array([nr, nr, nr])
		c.append_array([col, col, col])
		ix.append_array([s, s + 1, s + 2])

	func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nr: Vector3, col: Color) -> void:
		var s := v.size()
		v.append_array([p0, p1, p2, p3])
		n.append_array([nr, nr, nr, nr])
		c.append_array([col, col, col, col])
		if (p1 - p0).cross(p2 - p0).dot(nr) > 0.0:
			ix.append_array([s, s + 2, s + 1, s, s + 3, s + 2])
		else:
			ix.append_array([s, s + 1, s + 2, s, s + 2, s + 3])

	func commit(m: ArrayMesh, mat: Material) -> void:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = ix
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, mat)
