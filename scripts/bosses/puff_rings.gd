class_name PuffRings
extends Machine
## The two flower rings while Shroomshell lies at them: grey buds that stay shut, and two blossoms
## full of sleep. The rules are in `Puffs`. The four TURN buttons of the old puzzle drive this one
## as long as she is there. When she tips over, all flowers fold flat before she lands on them.

const R := 3.3
const TIME := 0.42 ## seconds of one turn
const WIDE := 0.72 ## how far the petals reach from the middle of a flower
const TALL := 0.95
const PINK := Color(1.0, 0.36, 0.66)
const BLUE := Color(0.10, 0.84, 0.86)
const MOON := Color(0.98, 0.86, 0.58)
const LEAF := Color(0.16, 0.44, 0.30)
const BUD := Color(0.52, 0.50, 0.62)
const HUBS := [Vector3(-R * 0.5, 0, 0), Vector3(R * 0.5, 0, 0)]
const ANGLES := [{1: 60, 2: 0, 3: -60, 4: -120, 5: 180, 0: 120}, {1: 120, 6: 60, 7: 0, 8: -60, 3: -120, 9: 180}] ## where a place is on the left and on the right ring, in degrees

var boss: Shroomshell
var _tracks: Array[Node3D] = []
var _slots: Array[Node3D] = [] ## the flower on each of the ten places
var _run: Array = [] ## while a ring turns: [flower, its angle at the start]
var _on := 0 ## which ring
var _way := 0.0 ## how far it turns, in radians
var _t := 1.0 ## 0 to 1
var _grown := 0.0 ## 1: the flowers have come out of the ground
var _flat := 0.0 ## 1: they are pressed flat
var _nests: Array[Node3D] = [] ## the places under her head and her tail
var _mats := {} ## colour name -> material, so a kind of blossom can pulse
var _still := 0.0 ## seconds since the last turn, on every phone
var _spores: Array[CPUParticles3D] = []
var _lamps: Array[OmniLight3D] = []
var _zed := 1.0
var _veil := [0.0, 0.0] ## slime on the tracks


func begin(r: Array) -> Machine:
	super(r)
	state = {"round": 0, "s": r[0].start(), "m": -1, "n": 0}
	set_meta("first", state.duplicate(true))
	return self


func logic() -> Logic: return rounds[clampi(state.round, 0, rounds.size() - 1)]
func puffs() -> Puffs: return logic() as Puffs
## Nobody but the fight has anything to do with it.
func solved() -> bool: return boss == null or not boss.fighting()
func move_time() -> float: return TIME
func right() -> bool: return logic().won(state.s)
## Has every flower come to rest?
func rested() -> bool: return _t >= 1.0


func can(who: String, m: int) -> bool:
	return boss != null and boss.turning() and m >= 0 and m < 4 and logic().who(m) == who and not boss.stuck(who) and not right()


func press(who: String, m: int) -> void:
	if busy > 0.0 or not can(who, m):
		return
	busy = TIME
	level.set_state(id, {"s": logic().step(state.s, m), "m": m, "n": int(state.n) + 1})


func host_tick(delta: float) -> void:
	busy = maxf(busy - delta, 0.0)
	_next_tap()


## Host: the blossoms of a round, closer to the goal after failed tries.
func deal(r: int, fails: int) -> void:
	busy = 0.0
	_queued = []
	level.set_state(id, {"round": r, "s": (rounds[r] as Puffs).begin_at(fails), "m": -1, "n": 0})


func apply(old: Dictionary, instant: bool) -> void:
	_still = 0.0
	if instant or state.m < 0 or old.get("n", -9) + 1 != state.n:
		_plant()
		return
	var was := _slots.duplicate()
	_t = 1.0
	_place()
	var m: int = state.m
	_on = m / 2
	var ring: Array = Puzzles2.Rings.LEFT if _on == 0 else Puzzles2.Rings.RIGHT
	_run.clear()
	for k in 6:
		var from: int = ring[k]
		_slots[ring[(k + (1 if m % 2 == 0 else 5)) % 6]] = was[from]
		_run.append([was[from], deg_to_rad(ANGLES[_on][from])])
	_way = (-1.0 if m % 2 == 0 else 1.0) * TAU / 6.0
	_t = 0.0
	Sfx.play("ring", 0.94 if _on == 0 else 1.08, 0.0, global_position + HUBS[_on])
	Sfx.play("stone_in", 1.15, -8.0, global_position + HUBS[_on])


func spot(p: int) -> Vector3:
	var on := 0 if ANGLES[0].has(p) else 1
	return HUBS[on] + _round(deg_to_rad(ANGLES[on][p]))


func _round(a: float) -> Vector3: return Vector3(cos(a), 0, -sin(a)) * R


# --- What you see -------------------------------------------------------------------------------

func _ready() -> void:
	view_at = global_position + Vector3(0, 0.6, -0.6)
	for k: String in ["bud", "pink", "blue", "moon", "nest0", "nest1"]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/puff.gdshader")
		m.set_shader_parameter("glow", 0.10 if k == "bud" else 0.5)
		_mats[k] = m
	for on in 2: # the same tracks as in the puzzle, so it stays the same place
		var c := Props.who_color("orange" if on == 0 else "coral")
		var b := []
		for i in 30:
			var a := TAU * i / 30.0
			b.append([_round(a) + Vector3(0, 0.10, 0), Vector3(0.62, 0.18, 0.62), c.darkened(0.15 + (i % 2) * 0.12)])
		b.append([Vector3(-0.9 if on == 0 else 0.9, 0.09, 0), Vector3(1.0, 0.18, 1.0), c])
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/puff.gdshader")
		m.set_shader_parameter("glow", 0.06)
		_mats["track%d" % on] = m
		var n := Vox.node(b, 0.03, m)
		n.position = HUBS[on] - Vector3(0, 0.012 * on, 0)
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(n)
		_tracks.append(n)
	for k: String in ["bud", "pink", "blue", "moon"]: # while the level is still loading, so nothing stutters later
		_shapes.get_or_add(k, Vox.mesh(_boxes(k), 0.03))
	for k in 2:
		var n := Node3D.new()
		n.position = spot([Puffs.HEAD, Puffs.TAIL][k])
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(n)
		_nests.append(n)
		var p := Fx.emitter({"size": 0.12, "glow": true, "once": false, "amount": 16, "life": 1.7, "speed": 1.3, "spread": 16.0, "gravity": 0.5, "box": Vector3(0.45, 0.05, 0.45), "colors": [Color.WHITE], "shape": [Vector2(0, 0), Vector2(0.2, 1), Vector2(1, 0)]})
		p.emitting = false
		p.position = Vector3(0, 0.5, 0)
		n.add_child(p)
		_spores.append(p)
		var l := Props.light(Vector3(0, 1.0, 0), Color.WHITE, 0.0, 3.6)
		n.add_child(l)
		_lamps.append(l)


## Which colour the blossom number b has in this round, and what a place asks for.
func colour(b: int) -> Color: return MOON if puffs().alike else (PINK if b == 0 else BLUE)
func _kind(b: int) -> String: return "moon" if puffs().alike else ("pink" if b == 0 else "blue")


## Puts every flower where the state says.
func _plant() -> void:
	_t = 1.0
	_run.clear()
	for n in _slots:
		n.queue_free()
	_slots.clear()
	var garden_: bool = boss != null and (boss.over() or boss.state.mode == "home")
	for p in 10:
		var b: int = (state.s as Array).find(p)
		var n := _flower(["pink", "blue", "moon"][p % 3] if garden_ else ("bud" if b < 0 else _kind(b)))
		add_child(n)
		_slots.append(n)
	for k in 2: # the two places show the same shape and colour as the blossom that belongs there
		var n := _nests[k]
		if n.has_meta("ring"):
			(n.get_meta("ring") as Node).queue_free()
		var c := colour(k)
		var b := []
		var star := _kind(k) == "blue"
		for i in 16 if star else 12:
			var a := TAU * i / (16.0 if star else 12.0)
			var far: float = [1.22, 0.92, 0.72, 0.92][i % 4] if star else 0.96
			b.append([Vector3(cos(a) * far, 0.21, sin(a) * far), Vector3(0.28, 0.09, 0.28) if star and i % 4 == 0 else Vector3(0.22, 0.08, 0.22), c])
		var r := _shown("nest " + _kind(k), b, _mats["nest%d" % k])
		n.add_child(r)
		n.set_meta("ring", r)
		_spores[k].color = c
		_lamps[k].light_color = c
	_place()


## She is beaten: all buds open.
func garden() -> void:
	_plant()
	_grown = 0.0 if boss.state.mode == "home" else 1.0


static var _shapes := {} ## every shape is built once


func _shown(shape: String, boxes: Array, mat: Material) -> MeshInstance3D:
	if not _shapes.has(shape):
		_shapes[shape] = Vox.mesh(boxes, 0.03)
	var n := MeshInstance3D.new()
	n.mesh = _shapes[shape]
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # what glows needs none, and a phone is glad
	return n


func _flower(kind: String) -> Node3D:
	var n := Node3D.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.set_meta("kind", kind)
	n.add_child(_shown(kind, [] if _shapes.has(kind) else _boxes(kind), _mats[kind]))
	return n


static func _boxes(kind: String) -> Array:
	var b := [[Vector3(0, 0.22, 0), Vector3(0.17, 0.30, 0.17), LEAF]]
	match kind:
		"bud": # shut, grey, no petals to see: an egg with folds in green leaves
			b.append_array([[Vector3(0.26, 0.12, 0.06), Vector3(0.34, 0.07, 0.20), LEAF.lightened(0.10)], [Vector3(-0.24, 0.10, -0.08), Vector3(0.34, 0.07, 0.20), LEAF]])
			b.append_array([[Vector3(0, 0.30, 0), Vector3(0.34, 0.14, 0.34), LEAF.lightened(0.06)], [Vector3(0, 0.44, 0), Vector3(0.48, 0.20, 0.48), BUD.darkened(0.08)], [Vector3(0, 0.61, 0), Vector3(0.44, 0.18, 0.44), BUD], [Vector3(0, 0.76, 0), Vector3(0.32, 0.15, 0.32), BUD.lightened(0.10)], [Vector3(0.02, 0.87, 0), Vector3(0.17, 0.11, 0.17), BUD.lightened(0.20)]])
			for i in 4: # leaves that hold it shut
				var a := PI * 0.5 * i + PI * 0.25
				b.append([Vector3(cos(a) * 0.23, 0.44, sin(a) * 0.23), Vector3(0.12, 0.26, 0.12), LEAF.lightened(0.16)])
		"blue": # a star with four long points
			for i in 4:
				var a := PI * 0.5 * i
				var d := Vector3(cos(a), 0, sin(a))
				b.append_array([[d * 0.28 + Vector3(0, 0.44, 0), Vector3(0.32, 0.15, 0.32), BLUE.darkened(0.10)], [d * 0.50 + Vector3(0, 0.50, 0), Vector3(0.24, 0.14, 0.24), BLUE], [d * 0.64 + Vector3(0, 0.58, 0), Vector3(0.16, 0.13, 0.16), BLUE.lightened(0.25)]])
				var q := Vector3(cos(a + PI * 0.25), 0, sin(a + PI * 0.25))
				b.append([q * 0.30 + Vector3(0, 0.40, 0), Vector3(0.18, 0.12, 0.18), BLUE.darkened(0.30)])
			b.append_array([[Vector3(0, 0.52, 0), Vector3(0.28, 0.20, 0.28), Color(0.90, 1.0, 0.98)], [Vector3(0, 0.64, 0), Vector3(0.14, 0.10, 0.14), Color(1.0, 0.86, 0.35)]])
		_: # round and full
			var c := PINK if kind == "pink" else MOON
			for i in 8:
				var a := TAU * i / 8.0
				b.append([Vector3(cos(a) * 0.46, 0.42 + 0.05 * (i % 2), sin(a) * 0.46), Vector3(0.36, 0.15, 0.36), c.darkened(0.12 * (i % 2))])
			for i in 5:
				var a := TAU * (i + 0.5) / 5.0
				b.append([Vector3(cos(a) * 0.22, 0.56, sin(a) * 0.22), Vector3(0.24, 0.16, 0.24), c.lightened(0.22)])
			b.append([Vector3(0, 0.68, 0), Vector3(0.20, 0.14, 0.20), Color(1.0, 0.80, 0.25)])
	return b


## All flowers at their places, or on their way round.
func _place() -> void:
	for p in _slots.size():
		_slots[p].position = spot(p)
	if _t < 1.0:
		var u := smoothstep(0.0, 1.0, _t)
		for q: Array in _run:
			(q[0] as Node3D).position = HUBS[_on] + _round(q[1] + _way * u)


func _process(delta: float) -> void:
	visible = boss != null and (boss.fighting() or boss.over())
	if not visible:
		_grown = 0.0
		return
	_still += delta
	var before := _t
	_t = minf(_t + delta / TIME, 1.0)
	if before < 1.0:
		var u := smoothstep(0.0, 1.0, _t) - smoothstep(0.0, 1.0, before)
		_tracks[_on].rotation.y += _way * u
	_place()
	_grown = move_toward(_grown, 1.0 if boss.blooming() else 0.0, delta * (1.5 if boss.blooming() else 3.0))
	_flat = move_toward(_flat, 1.0 if boss.crushing() else 0.0, delta * 4.5)
	var now := Time.get_ticks_msec() * 0.001
	var reach := boss.wave_reach()
	for p in 10:
		var n := _slots[p]
		var g := clampf(_grown * 2.2 - p * 0.12, 0.0, 1.0)
		var up := g * (1.0 + 0.55 * sin(g * PI)) # they pop out and settle
		var alive: bool = n.get_meta("kind") != "bud"
		var sway := 1.0 + (0.05 * sin(now * 2.6 + p) if alive else 0.02 * sin(now * 1.7 + p * 2.0))
		var wide := lerpf(1.0, 1.25, _flat) * minf(up, 1.2) * (2.0 - sway)
		n.visible = g > 0.01
		n.scale = Vector3(maxf(wide, 0.01), maxf(lerpf(1.0, 0.10, _flat) * up * sway, 0.01), maxf(wide, 0.01))
		n.position.y = lerpf(0.08, 0.14, _flat)
		if reach >= 0.0: # the wave lifts them
			var at := global_position + n.position
			n.position.y += FloorWave.crest(Vector2(at.x - boss.BED.x, at.z - boss.BED.z).length() - reach) * 0.55
	for on in 2: # a stuck ring is covered with slime, one that can be turned gleams a little
		var who := "orange" if on == 0 else "coral"
		_veil[on] = move_toward(_veil[on], 0.80 if boss.stuck(who) else 0.0, delta * 3.5)
		var m: ShaderMaterial = _mats["track%d" % on]
		m.set_shader_parameter("veil", Color(0.42, 0.10, 0.82, _veil[on]))
		m.set_shader_parameter("glow", 0.06 + _veil[on] * 0.45 + (0.10 + 0.10 * sin(now * 3.0) if boss.turning() and not boss.stuck(who) else 0.0))
	var pulse := 0.5 + 0.5 * sin(now * 4.2)
	for k: String in ["pink", "blue", "moon"]:
		(_mats[k] as ShaderMaterial).set_shader_parameter("glow", (0.22 if k == "moon" else 0.46) + 0.22 * pulse)
	for k in 2:
		var is_ := boss.end(k)
		(_mats["nest%d" % k] as ShaderMaterial).set_shader_parameter("glow", (1.15 if is_ == 1 else 0.30 + 0.75 * pulse) * (0.6 if puffs().alike else 1.0))
		_nests[k].visible = _grown > 0.5 and _flat < 0.5 and boss.fighting()
		_spores[k].emitting = is_ == 1 and _flat < 0.5 and boss.fighting()
		_lamps[k].light_energy = move_toward(_lamps[k].light_energy, (1.5 if is_ == 1 else 0.45) if _nests[k].visible else 0.0, delta * 5.0)
	_zed -= delta
	if _zed < 0.0 and _flat < 0.5 and _grown > 0.9 and boss.fighting(): # what is in them: sleep
		_zed = 1.1
		for p in 10:
			if _slots[p].get_meta("kind") != "bud" and randf() < 0.7:
				_sleepy(global_position + _slots[p].position + Vector3(0.2, 0.9, 0))


static var _letter: Mesh


## A small z that floats up out of a blossom.
func _sleepy(at: Vector3) -> void:
	if _letter == null:
		var c := Color(0.92, 0.96, 1.0)
		_letter = Vox.mesh([[Vector3(0, 0.13, 0), Vector3(0.32, 0.07, 0.07), c, true], [Vector3(0.06, 0.05, 0), Vector3(0.10, 0.09, 0.07), c, true], [Vector3(-0.06, -0.04, 0), Vector3(0.10, 0.09, 0.07), c, true], [Vector3(0, -0.13, 0), Vector3(0.32, 0.07, 0.07), c, true]], 0.0)
	var z := MeshInstance3D.new()
	z.mesh = _letter
	z.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(z)
	z.global_position = at
	z.scale = Vector3.ONE * 0.3
	var t := z.create_tween().set_parallel()
	t.tween_property(z, "position", z.position + Vector3(0.35, 1.3, 0), 1.7)
	t.tween_property(z, "scale", Vector3.ONE, 0.6)
	t.chain().tween_property(z, "scale", Vector3.ONE * 0.01, 0.2)
	t.chain().tween_callback(z.queue_free)


# --- The buttons --------------------------------------------------------------------------------

## A TURN button of the flower rings. In the fight it turns the rings of the snail, and as long as
## she stares at its explorer it is stuck in violet slime.
class TurnKnob extends Knob:
	var rings: Machine ## the puzzle before the fight
	var puffs: PuffRings
	var _slime: Node3D
	var _goo := 0.0
	var _pull := 0.0 ## how far the threads are stretched
	var _pull_v := 0.0
	var _words: Node3D ## "clockwise" or "back"
	var _reach := -1.0 ## where the wave was a picture ago

	func _ready() -> void:
		super()
		_words = find_children("*", "Label3D", true, false)[0]
		const C := Color(0.52, 0.16, 0.92)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/puff.gdshader")
		m.set_shader_parameter("glow", 0.85)
		var b := [[Vector3(0, 1.02, 0), Vector3(0.74, 0.20, 0.74), C], [Vector3(0.05, 1.15, 0.03), Vector3(0.42, 0.14, 0.40), C.lightened(0.18)], [Vector3(0, 0.05, 0.05), Vector3(1.30, 0.07, 1.10), C.darkened(0.25)], [Vector3(0.12, 0.09, 0.14), Vector3(0.90, 0.07, 0.86), C.darkened(0.1)]]
		for q: Array in [[0.33, 0.33, 0.72, 0.13], [-0.34, 0.30, 0.55, 0.11], [0.30, -0.33, 0.60, 0.10], [-0.32, -0.32, 0.80, 0.12], [0.02, 0.37, 0.86, 0.10], [-0.37, 0.02, 0.42, 0.10], [0.37, -0.04, 0.50, 0.09]]: # threads that run down
			b.append([Vector3(q[0], 0.98 - q[2] * 0.5, q[1]), Vector3(q[3], q[2], q[3]), C.lightened(0.06)])
			b.append([Vector3(q[0], 0.98 - q[2], q[1]), Vector3(q[3] + 0.06, 0.12, q[3] + 0.06), C.lightened(0.22)])
		_slime = Vox.node(b, 0.03, m)
		_slime.set_meta("optional", true)
		(_slime as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_slime.scale = Vector3.ONE * 0.01
		_slime.visible = false
		add_child(_slime)

	func _boss() -> Shroomshell: return puffs.boss if puffs else null
	func _held(who: String) -> bool: return _boss() and _boss().turning() and _boss().stuck(who) and who == only

	func prompt(who: String) -> String:
		return "STUCK" if _held(who) else super(who)

	func host_use(who: String, down: bool) -> void:
		if down and _held(who): # the threads stretch and pull it back
			level.set_state(id, {"tug": int(state.get("tug", 0)) + 1})
			return
		super(who, down)

	func apply(old: Dictionary, instant: bool) -> void:
		if not instant and old.get("tug", 0) != state.get("tug", 0):
			_pull_v = 7.0
			Sfx.play("rope_tight", 1.25, 0.0, global_position)
			_boss().tugged(only)
			return
		if instant or old.get("n", 0) != state.get("n", 0):
			super(old, instant)

	func _process(delta: float) -> void:
		var b := _boss()
		machine = puffs if b and (b.fighting() or b.over()) else rings
		super(delta)
		var on: bool = b != null and b.turning() and b.stuck(only)
		if on != (_goo > 0.5):
			Sfx.play("splash_small" if on else "rope_snap", 0.72 if on else 1.3, -3.0, global_position)
			if not on:
				Fx.burst(level, global_position + Vector3(0, 1.1, 0), {"size": 0.13, "glow": true, "amount": 12, "life": 0.6, "speed": 3.4, "spread": 70.0, "gravity": -12.0, "colors": [Color(0.52, 0.16, 0.92), Color(0.70, 0.40, 1.0)]})
			_goo = 1.0 if on else 0.0
			_pull_v += 5.0
		if b and b.fighting(): # the wave gives it a kick from below
			var far := Vector2(global_position.x - Shroomshell.BED.x, global_position.z - Shroomshell.BED.z).length()
			var now := b.wave_reach()
			if _reach < far and now >= far:
				_pull_v += 6.0
			_reach = now
		_pull_v += (0.0 - _pull) * 240.0 * delta
		_pull_v *= exp(-6.0 * delta)
		_pull = clampf(_pull + _pull_v * delta, -0.5, 0.6)
		var s := move_toward(_slime.scale.x, _goo, delta * 6.0)
		_slime.visible = s > 0.02
		_slime.scale = Vector3(maxf(s, 0.01), maxf(s * (1.0 + _pull + 0.03 * sin(Time.get_ticks_msec() * 0.006)), 0.01), maxf(s, 0.01))
		_cap.position.y = 0.98 + maxf(_pull, 0.0) * 0.5
		_words.visible = b == null or b.turning() or not (b.fighting() or b.over()) # nobody needs them while she lies there
