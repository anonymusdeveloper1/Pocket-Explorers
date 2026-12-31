class_name Avatar
extends Node3D
## The visible explorer: animation, squash and stretch, and swinging hair,
## scarf and backpack. Used by the player in a level and by the camp lobby.

const SCENES := {
	"orange": preload("res://assets/characters/orange.glb"),
	"coral": preload("res://assets/characters/coral.glb"),
	"cobalt": preload("res://assets/characters/cobalt.glb"),
	"violet": preload("res://assets/characters/violet.glb"),
}
## What takes the colour of the part, for the figures that can play either: the sleeping bag, collar, cuffs...
const ACCENT := {"cobalt": preload("res://assets/characters/cobalt_accent.png"), "violet": preload("res://assets/characters/violet_accent.png")}
## Their skin lies in the shade of brim and hood, so it gets a little light of its own: where, and which
const SKIN := {"cobalt": [preload("res://assets/characters/cobalt_skin.png"), Color(0.93, 0.66, 0.48)], "violet": [preload("res://assets/characters/violet_skin.png"), Color(0.96, 0.80, 0.64)]}
const SKIN_LIGHT := 0.30
## What swings: first and last bone, stiffness, drag, gravity
const SPRINGS := {
	"orange": [["Backpack", "Backpack", 5.0, 0.55, 0.0]],
	"coral": [["Pony1", "Pony3", 1.6, 0.35, 0.6], ["Scarf1", "Scarf2", 0.9, 0.4, 0.8]],
	"cobalt": [["Backpack", "Backpack", 5.0, 0.55, 0.0]],
	"violet": [["EarA1", "EarA2", 2.6, 0.32, 0.15], ["EarB1", "EarB2", 2.2, 0.32, 0.3], ["Tail", "Tail", 3.0, 0.4, 0.0]],
}
const LOOPS := ["idle", "walk", "run", "fall", "hold", "carry_idle", "carry_walk", "hang", "pulled", "guard", "raise", "wall_guard", "wall_raise"]
const FEET := {"walk": [0.22, 0.70], "run": [0.275, 0.75], "carry_walk": [0.22, 0.70]} ## when a foot lands, as part of the clip

signal stepped ## a foot touches the ground

var who := "orange" ## the part, see Cast
var figure := "orange" ## and who plays it
var anim: AnimationPlayer
var skeleton: Skeleton3D
var _model: Node3D
var _squash := 1.0
var _squash_v := 0.0
var _lean := 0.0
var _current := ""
var gear := ""
var _on_back: BoneAttachment3D
var _in_hand: BoneAttachment3D
var _phase := 0.0
var _string: Array[Node3D] = [] ## upper and lower half of the bow string
var _nocked: Node3D ## the arrow on it
var _pull := 0.0
var head: HeadTurn
var arm: ArmReach
var sit: SitPose


## looks: a certain figure, or whoever plays this part now
static func create(character: String, looks := "") -> Avatar:
	var a := Avatar.new()
	a.who = character
	a.figure = looks if looks != "" else Cast.figure(character)
	return a


func _ready() -> void:
	_model = SCENES[figure].instantiate()
	add_child(_model)
	anim = _model.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	for n in LOOPS:
		if anim.has_animation(n):
			anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 1.0
		if ACCENT.has(figure):
			_paint(mi)
	head = HeadTurn.new()
	skeleton.add_child(head)
	arm = ArmReach.new()
	skeleton.add_child(arm)
	sit = SitPose.new()
	sit.body = self
	skeleton.add_child(sit)
	_add_springs()
	play("idle", 0.0)


## Gives the figure the colour of its part. Its picture is white there, and a mask says where.
func _paint(mi: MeshInstance3D) -> void:
	var m := (mi.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
	var dot := Image.create(4, 4, false, Image.FORMAT_RGB8)
	dot.fill(Cast.accent(who))
	m.detail_enabled = true
	m.detail_mask = ACCENT[figure]
	m.detail_albedo = ImageTexture.create_from_image(dot)
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.emission_enabled = true
	m.emission_texture = SKIN[figure][0]
	m.emission = SKIN[figure][1]
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_energy_multiplier = SKIN_LIGHT
	mi.set_surface_override_material(0, m)


func _add_springs() -> void:
	var chains: Array = SPRINGS[figure]
	var s := SpringBoneSimulator3D.new()
	s.name = "Springs"
	skeleton.add_child(s)
	s.setting_count = chains.size()
	for i in chains.size():
		var c: Array = chains[i]
		if skeleton.find_bone(c[0]) < 0:
			push_warning("missing spring bone " + str(c[0]))
			continue
		s.set_root_bone_name(i, c[0])
		s.set_end_bone_name(i, c[1])
		s.set_extend_end_bone(i, true)
		s.set_end_bone_length(i, 0.25)
		s.set_stiffness(i, c[2])
		s.set_drag(i, c[3])
		s.set_gravity(i, c[4])


func play(n: String, blend := 0.16, speed := 1.0) -> void:
	if not anim.has_animation(n):
		return
	anim.speed_scale = speed
	if n == _current:
		return
	_current = n
	anim.play(n, blend)


func current() -> String:
	return _current


## Plays a short clip from its start, even when it is the one that just ran.
func again(n: String, blend := 0.06, speed := 1.0) -> void:
	_current = ""
	if anim.current_animation == n:
		anim.stop(true)
	play(n, blend, speed)


func set_gear(kind: String) -> void:
	if kind == gear:
		return
	gear = kind
	for a: Node in [_on_back, _in_hand]:
		if a:
			a.queue_free()
	_on_back = null
	_in_hand = null
	if kind == "":
		return
	_on_back = _attach("Spine", skeleton.get_bone_global_rest(skeleton.find_bone("Spine")).affine_inverse() * Gear.on_back(kind, figure))
	_in_hand = _attach("LeftHand" if kind == "bow" else "RightHand", Gear.in_hand())
	hold_gear(false)


func _attach(bone: String, at: Transform3D) -> BoneAttachment3D:
	var b := BoneAttachment3D.new()
	b.bone_name = bone
	skeleton.add_child(b)
	var bow := gear == "bow" and bone == "LeftHand"
	var m := Gear.model(gear, who, bow)
	m.transform = at
	m.extra_cull_margin = 1.0
	b.add_child(m)
	if bow:
		m.scale = Vector3.ONE * 1.22
		_string.clear()
		for i in 2:
			var s := Vox.node([[Vector3.ZERO, Vector3(0.022, 1.0, 0.022), Color(0.96, 0.94, 0.86)]], 0.0)
			m.add_child(s)
			_string.append(s)
		_nocked = Vox.node(Gear.ARROW, 0.01)
		m.add_child(_nocked)
		pull(0.0, false)
	return b


## Pulls the string of the bow back, 0 to 1, with or without an arrow on it.
func pull(k: float, arrow: bool) -> void:
	_pull = k
	if gear != "bow" or _string.is_empty() or not is_instance_valid(_string[0]):
		return
	var hand := Vector3(0, 0, 0.19 + 0.34 * k)
	for i in 2:
		var tip := Vector3(0, 0.53 if i == 0 else -0.53, 0.19)
		var d := tip - hand
		_string[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1)), hand + d * 0.5)
	_nocked.visible = arrow
	_nocked.position = hand + Vector3(0, 0.0, -0.43)


## The tool is either in the hand or on the back.
func hold_gear(yes: bool) -> void:
	if _in_hand:
		_in_hand.visible = yes
		_on_back.visible = not yes


## Middle of the tool, where arrows and hooks start.
## Something on the head that stays there, such as a crown. at: from the bone of the head
func wear(n: Node3D, at: Transform3D) -> BoneAttachment3D:
	var b := BoneAttachment3D.new()
	b.bone_name = "Head"
	skeleton.add_child(b)
	b.add_child(n)
	n.transform = at
	return b


func gear_point() -> Vector3:
	if _in_hand and _in_hand.is_inside_tree():
		return _in_hand.global_transform * (Gear.in_hand() * Vector3(0, 0.3, -0.2))
	return to_global(Vector3(0, 1.0, 0.3))


## Tells when a foot of the running clip lands.
func _feet() -> void:
	if not FEET.has(_current) or anim.current_animation != _current:
		_phase = 0.0
		return
	var now := anim.current_animation_position / anim.current_animation_length
	for f: float in FEET[_current]:
		if now >= _phase and _phase < f and now >= f or now < _phase and (f > _phase or f <= now):
			stepped.emit()
	_phase = now


## Positive stretches upward, negative squashes. It springs back by itself.
func kick(amount: float) -> void:
	_squash_v += amount


func lean(target: float, delta: float) -> void:
	_lean = lerpf(_lean, target, 1.0 - exp(-9.0 * delta))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_squash_v += (1.0 - _squash) * 260.0 * delta
	_squash_v *= exp(-13.0 * delta)
	_squash = clampf(_squash + _squash_v * delta, 0.62, 1.4)
	var w := 1.0 / sqrt(_squash)
	_model.scale = Vector3(w, _squash, w)
	_model.rotation.z = _lean
	_feet()


func hand_point() -> Vector3:
	return to_global(Vector3(0, 0.66, 0.66))
