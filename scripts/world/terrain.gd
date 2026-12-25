class_name Terrain
extends Node3D
## A map of 1 m columns turned into one mesh, box colliders and a water plane.

const GRASS := Color(0.52, 0.75, 0.16)
const STONE := Color(0.53, 0.48, 0.58)
const DARK := Color(0.42, 0.38, 0.49)
const PATH := Color(0.84, 0.75, 0.70)
const DIRT := Color(0.50, 0.34, 0.27)
const WOOD := Color(0.56, 0.32, 0.19)
const SAND := Color(0.95, 0.83, 0.58)
const FLOOR_Y := -2
const EXTRA := { # side colours: top block, below
	"frost": [Color(0.74, 0.88, 1.0), Color(0.46, 0.66, 0.88)], "brass": [Color(0.70, 0.47, 0.20), Color(0.30, 0.20, 0.16)],
	"plank": [Color(0.48, 0.30, 0.19), Color(0.30, 0.20, 0.16)], "iron": [Color(0.34, 0.27, 0.29), Color(0.24, 0.18, 0.19)],
	"bark": [Color(0.46, 0.30, 0.20), Color(0.40, 0.26, 0.18)], "leaf": [Color(0.34, 0.60, 0.17), Color(0.42, 0.28, 0.19)],
	"ruin": [Color(0.56, 0.57, 0.50), Color(0.42, 0.45, 0.43)], "mossy": [Color(0.32, 0.50, 0.24), Color(0.42, 0.45, 0.43)],
	"crag": [Color(0.54, 0.47, 0.50), Color(0.47, 0.41, 0.46)]}

var cols := {} # Vector2i -> [height, kind]
var water_y := -0.35
var min_safe := -99.0 ## lowest ground that counts as a respawn spot
var floating := false ## islands in the sky: undersides taper off
var rng := RandomNumberGenerator.new()


func fill(x0: int, z0: int, x1: int, z1: int, h: int, kind := "grass") -> void:
	for x in range(x0, x1):
		for z in range(z0, z1):
			cols[Vector2i(x, z)] = [h, kind]


func put(x: int, z: int, h: int, kind := "grass") -> void:
	cols[Vector2i(x, z)] = [h, kind]


func clear(x0: int, z0: int, x1: int, z1: int) -> void:
	for x in range(x0, x1):
		for z in range(z0, z1):
			cols.erase(Vector2i(x, z))


func paint(x0: int, z0: int, x1: int, z1: int, kind: String) -> void:
	for x in range(x0, x1):
		for z in range(z0, z1):
			if cols.has(Vector2i(x, z)):
				cols[Vector2i(x, z)][1] = kind


func height(x: float, z: float) -> float:
	var c: Array = cols.get(Vector2i(floori(x), floori(z)), [])
	return float(c[0]) if c else float(FLOOR_Y)


func is_land(x: float, z: float) -> bool:
	return height(x, z) > water_y


## True when the ground is level around a point, so it is safe to respawn there.
func is_safe(p: Vector3, r := 0.8) -> bool:
	var h := height(p.x, p.z)
	if h < water_y or h < min_safe or absf(p.y - h) > 0.3:
		return false
	for o: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if height(p.x + o.x, p.z + o.y) < h - 0.5:
			return false
	return true


func build() -> void:
	_mesh()
	_collide()


func _mesh() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var t := PackedVector2Array()
	var ix := PackedInt32Array()
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for key: Vector2i in cols:
		var h: int = cols[key][0]
		var kind: String = cols[key][1]
		var x := float(key.x)
		var z := float(key.y)
		var top := GRASS
		var tag := Vector2(0.5, 2.0)
		match kind:
			"stone": top = STONE.lightened(0.10); tag = Vector2(1.0, 0.0)
			"dark": top = DARK; tag = Vector2(0.5, 0.0)
			"moss": top = Color(0.20, 0.50, 0.36); tag = Vector2(0.5, 0.0)
			"slate": top = Color(0.46, 0.44, 0.58); tag = Vector2(1.0, 0.0)
			"rock": top = Color(0.36, 0.33, 0.46); tag = Vector2(0.5, 0.0)
			"snow": top = Color(0.93, 0.95, 1.0); tag = Vector2(0.5, 0.0)
			"ice": top = Color(0.66, 0.80, 0.96); tag = Vector2(0.5, 0.0)
			"wood": top = WOOD; tag = Vector2(1.0, 0.0)
			"sand": top = SAND; tag = Vector2(0.5, 0.0)
			"path": top = PATH; tag = Vector2(1.0, 0.0)
			"frost": top = Color(0.84, 0.93, 1.0); tag = Vector2(1.0, 0.0)
			"brass": top = Color(0.72, 0.55, 0.32); tag = Vector2(1.0, 0.0)
			"plank": top = Color(0.52, 0.36, 0.26); tag = Vector2(1.0, 0.0)
			"iron": top = Color(0.30, 0.24, 0.27); tag = Vector2(1.0, 0.0)
			"bark": top = Color(0.52, 0.35, 0.23); tag = Vector2(0.5, 0.0)
			"leaf": top = Color(0.42, 0.70, 0.20); tag = Vector2(0.5, 0.0)
			"ruin": top = Color(0.66, 0.66, 0.56); tag = Vector2(1.0, 0.0)
			"mossy": top = Color(0.38, 0.58, 0.26); tag = Vector2(0.5, 0.0)
			"crag": top = Color(0.60, 0.53, 0.55); tag = Vector2(0.5, 0.0)
		var s := v.size()
		for k in 4:
			var ox := 1.0 if k == 1 or k == 2 else 0.0
			var oz := 1.0 if k > 1 else 0.0
			v.append(Vector3(x + ox, h, z + oz))
			n.append(Vector3.UP)
			var dx := 1 if ox > 0.5 else -1
			var dz := 1 if oz > 0.5 else -1
			var occ := 0.0
			for o: Vector2i in [Vector2i(dx, 0), Vector2i(0, dz), Vector2i(dx, dz)]:
				if cols.get(key + o, [-9])[0] > h:
					occ += 0.33
			c.append(Color(top, 1.0 - occ * 0.75))
			t.append(tag)
		ix.append_array([s, s + 1, s + 2, s, s + 2, s + 3])
		for d in dirs:
			var under := FLOOR_Y - (absi(key.x * 7 + key.y * 5) % 3 if floating else 0)
			var nh: int = cols.get(key + d, [under])[0]
			var y := nh - 1
			while y < h - 1:
				y += 1
				var tall := 1 # the plain middle of a cliff is one tall face, the shader draws its blocks
				if y > nh and y < h - 2:
					tall = h - 2 - y
				var side := STONE
				if kind == "path" and y == h - 1:
					side = PATH.darkened(0.12)
				elif kind == "dark":
					side = DARK
				elif kind == "wood":
					side = WOOD
				elif EXTRA.has(kind):
					side = EXTRA[kind][0 if y == h - 1 else 1]
				elif kind == "rock" or kind == "slate":
					side = Color(0.34, 0.31, 0.44)
				elif kind == "ice":
					side = Color(0.55, 0.70, 0.90)
				elif kind == "moss":
					side = Color(0.18, 0.42, 0.34) if y == h - 1 else Color(0.34, 0.27, 0.40)
				elif kind == "snow":
					side = Color(0.86, 0.90, 1.0) if y == h - 1 else Color(0.50, 0.54, 0.70)
				elif kind == "sand" and y >= h - 1:
					side = SAND.darkened(0.12)
				elif kind == "grass" and y >= h - 2:
					side = DIRT.lerp(STONE, 0.45 if (key.x * 7 + key.y * 13) % 3 else 0.9)
				var nr := Vector3(d.x, 0, d.y)
				var a := Vector3(x + 0.5, y, z + 0.5) + nr * 0.5
				var r := Vector3(-d.y, 0, d.x) * 0.5
				var low := 0.45 if y == nh and nh > FLOOR_Y else 0.92
				var b := v.size()
				var up := Vector3(0, tall, 0)
				y += tall - 1
				v.append_array([a - r, a + r, a + r + up, a - r + up])
				n.append_array([nr, nr, nr, nr])
				c.append_array([Color(side, low), Color(side, low), Color(side, 1.0), Color(side, 1.0)])
				var st := Vector2(0.5, 1.0 if kind == "grass" and y == h - 1 else 0.0)
				t.append_array([st, st, st, st])
				if (v[b + 1] - v[b]).cross(v[b + 2] - v[b]).dot(nr) > 0.0:
					ix.append_array([b, b + 2, b + 1, b, b + 3, b + 2])
				else:
					ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV2] = t
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_plain = ShaderMaterial.new()
	_plain.shader = preload("res://shaders/terrain.gdshader")
	m.surface_set_material(0, _plain)
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = m
	add_child(mi)
	_ground = mi
	_holed = ShaderMaterial.new()
	_holed.shader = preload("res://shaders/terrain_peep.gdshader")
	var dot := MeshInstance3D.new() # so the graphics card knows this shader before it is needed
	var tiny := BoxMesh.new()
	tiny.size = Vector3.ONE * 0.01
	tiny.material = _holed
	dot.mesh = tiny
	dot.position = Vector3(0, FLOOR_Y - 1.0, 0)
	add_child(dot)


var _plain: ShaderMaterial
var _holed: ShaderMaterial
var _ground: MeshInstance3D


## A hole in the ground's walls between the camera and an explorer whose feet are at `feet`. k: 0 shut, 1 open.
func peep(feet: Vector3, camera: Vector3, k: float) -> void:
	if _ground == null:
		return
	_ground.material_override = _holed if k > 0.0 else null
	if k > 0.0:
		_holed.set_shader_parameter("peep_at", feet + Vector3(0, 0.8, 0))
		_holed.set_shader_parameter("peep_from", camera)
		_holed.set_shader_parameter("peep_floor", feet.y)
		_holed.set_shader_parameter("peep", k)


## Merges equal-height columns into as few boxes as possible.
func _collide() -> void:
	var body := StaticBody3D.new()
	body.name = "GroundBody"
	add_child(body)
	var done := {}
	var keys := cols.keys()
	keys.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for key: Vector2i in keys:
		if done.has(key):
			continue
		var h: int = cols[key][0]
		var w := 1
		while _same(key + Vector2i(w, 0), h, done):
			w += 1
		var d := 1
		while true:
			var ok := true
			for i in w:
				if not _same(key + Vector2i(i, d), h, done):
					ok = false
					break
			if not ok:
				break
			d += 1
		for i in w:
			for j in d:
				done[key + Vector2i(i, j)] = true
		var shape := BoxShape3D.new()
		shape.size = Vector3(w, h - FLOOR_Y + 1, d)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = Vector3(key.x + w * 0.5, (h + FLOOR_Y - 1) * 0.5, key.y + d * 0.5)
		body.add_child(cs)


func _same(k: Vector2i, h: int, done: Dictionary) -> bool:
	return cols.has(k) and not done.has(k) and cols[k][0] == h


func add_water(rect: Rect2, flow := Vector3(0, 0, 0.6)) -> MeshInstance3D:
	var res := 2.0
	var img := Image.create(int(rect.size.x * res), int(rect.size.y * res), false, Image.FORMAT_L8)
	for py in img.get_height():
		for px in img.get_width():
			var wx := rect.position.x + (px + 0.5) / res
			var wz := rect.position.y + (py + 0.5) / res
			var near := 9.0
			if is_land(wx, wz):
				near = 0.0
			else:
				for ox in range(-1, 2):
					for oz in range(-1, 2):
						if (ox or oz) and is_land(wx + ox, wz + oz):
							var bx := floorf(wx + ox)
							var bz := floorf(wz + oz)
							var ddx := maxf(maxf(bx - wx, 0.0), wx - bx - 1.0)
							var ddz := maxf(maxf(bz - wz, 0.0), wz - bz - 1.0)
							near = minf(near, sqrt(ddx * ddx + ddz * ddz))
			if near < 1.3:
				img.set_pixel(px, py, Color(1.0 - near / 1.3, 0, 0))
	var plane := PlaneMesh.new()
	plane.size = rect.size
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/water.gdshader")
	mat.set_shader_parameter("shore", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("area", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	mat.set_shader_parameter("flow", flow)
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(rect.get_center().x, water_y, rect.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
