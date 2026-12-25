class_name StormEagle
extends Creature
## The boss of Eagle Cliff. High in the air only arrows reach it: Coral ties a rope
## to each of its legs, and two ropes pull it down. On the ground only the hammer
## helps: Orange hits the golden crown. After three rounds it gives up.
## It attacks by falling on a spot that glows red just before.
## This file decides what it does, where it flies, and when it flashes and thunders.
## EagleRig moves its body, StormFx and StormSky make the effects.

const HOVER := [3.6, 3.0, 2.5] ## seconds in the air, shorter every round
const RING := 1.75
const ENTER := 2.7
const DIVE := 0.44
const DROP := 1.05
const RED := Color(1.0, 0.22, 0.16)

var rig: EagleRig
var sky: StormSky
var _from := Vector3.ZERO
var _was := Vector3.ZERO ## host: one step of the physics ago
var _v := Vector3.ZERO ## host: how fast it flies
var _lap := 0.0 ## host: where it is on its round
var _angry := 0 ## host: quick attacks still to come after a hit on the crown
var _aside := 1.0 ## host: from which side it comes down
var _t := 0.0 ## seconds in this mode, on every phone
var _done := {} ## what has already happened in this mode
var _seen := Vector3.ZERO ## where it was drawn last
var _way := Vector3.ZERO ## where it is flying to, smoothed
var _ring: Node3D
var _fill: MeshInstance3D
var _sparks: CPUParticles3D
var _shade: MeshInstance3D
var _halos: Array[Node3D] = [] ## rings round the legs, only for whoever has the bow
var _ropes: Array = [null, null]
var _trails: Array[StormTrail] = []
var _stars: Node3D
var _beam: Node3D
var _arc := 0.0
var _dizzy := 0.0
var _crown: Node3D ## the crown, once it lies on the gate


func _init() -> void:
	kind = "storm"


func fact(k: String) -> float:
	return {"hp": 3.0, "speed": 4.2, "near": 5.0, "warn": 1.0, "leap": 9.0, "rest": 1.35, "size": 1.3}[k]


func heart() -> Vector3: return spot + Vector3(0, 1.9 - (0.6 if state.mode == "stun" else 0.0), 0)
func air() -> bool: return state.mode in ["prowl", "warn"]
func round_() -> int: return clampi(3 - int(state.hp), 0, 2)
func tied(leg: int) -> bool: return bool(state.get("ropes", 0) >> leg & 1)


## The middle of the summit, at the height of the floor.
func _mid() -> Vector3:
	var a: Rect2 = level.parts.pack_boss.area
	return Vector3(a.get_center().x, get_meta("home").y, a.get_center().y)


func aim_spots(who: String) -> Array:
	var out := []
	if level.players[who].gear == "hammer":
		if state.mode == "stun":
			out.append([id, rig.crown_at(), 0.9])
	elif air():
		for i in 2:
			if not tied(i):
				out.append(["%s@%d" % [id, i], foot(i), 0.62])
	return out


## The ankle, where the rope is tied.
func foot(i: int) -> Vector3: return rig.ankle_at(i)


func struck_by(who: String, tool: String, m: int) -> void:
	if tool == "hammer" and state.mode == "stun":
		var hp: int = state.hp - 1
		_angry = 3 - hp # one after the first hit, two after the second
		_enter("flee" if hp <= 0 else "rise", {"hp": hp, "ropes": 0, "hits": state.get("hits", 0) + 1})
	elif tool != "hammer" and air():
		if tied(m):
			return
		var p: Vector3 = level.players[who].global_position
		var d := (spot - p) * Vector3(1, 0, 1)
		var peg := Vector3(p.x, _mid().y, p.z) + d.normalized() * minf(1.1, d.length() * 0.4)
		var pegs: Array = (state.get("pegs", [null, null]) as Array).duplicate()
		pegs[m] = [peg, maxf(foot(m).distance_to(peg) * 1.08, 5.4)]
		var more := {"ropes": state.get("ropes", 0) | 1 << m, "pegs": pegs, "hits": state.get("hits", 0) + 1}
		if more.ropes == 3:
			var mid := _mid()
			var pull: Vector3 = (pegs[0][0] + pegs[1][0]) * 0.5
			more["to"] = Vector3(clampf(lerpf(spot.x, pull.x, 0.35), mid.x - 6.0, mid.x + 6.0), mid.y, clampf(lerpf(spot.z, pull.z, 0.35), mid.z - 1.8, mid.z + 2.0))
			_enter("fall", more)
		else:
			level.set_state(id, more)
	# anything else was thrown before it changed its mind; that is nobody's mistake


## A good place to aim from: some metres away, inside the arena, not beside the friend.
func stand_for(p: Player) -> Vector3:
	var k := level.pack()
	if k == null:
		return p.global_position
	var mate: Vector3 = level.players[level.other(p.who)].global_position
	var best := p.global_position
	var least := 1e9
	for i in 16:
		var a := TAU * i / 16.0
		var at := Vector3(clampf(spot.x + cos(a) * 7.5, k.area.position.x + 1.6, k.area.end.x - 1.6), k.global_position.y, clampf(spot.z + sin(a) * 7.5, k.area.position.y + 1.4, k.area.end.y - 0.9))
		var cost := at.distance_to(p.global_position) + maxf(5.6 - Vector2(at.x - spot.x, at.z - spot.z).length(), 0.0) * 4.0 + maxf(2.8 - at.distance_to(mate), 0.0) * 3.0
		if cost < least:
			least = cost
			best = at
	return best


func beside(p: Player) -> bool: return Vector2(p.global_position.x - spot.x, p.global_position.z - spot.z).length() < 4.2


## Looks at a place, but never turns its back to the camera, which is in the south.
func _face(at: Vector3, most: float) -> float:
	return clampf(atan2(at.x - spot.x, maxf(at.z - spot.z, 0.4)), -most, most)


## From up there it sees everybody; it takes turns, so nobody is hunted all the time.
func _prey() -> Player:
	var up: Array = level.players.values().filter(func(p): return not p.down)
	return up[int(state.get("turn", 0)) % up.size()] if not up.is_empty() else null


# --- Where it flies ------------------------------------------------------------------------------

## Out of the clouds, low over your heads, and up again: the same on every phone.
func _arrive(t: float) -> Vector3:
	var m := _mid()
	var u := 1.0 - pow(1.0 - clampf(t / 1.6, 0.0, 1.0), 1.7)
	var p := [m + Vector3(-20, 13, -16), m + Vector3(-9, 2.0, 4.0), m + Vector3(8.0, 2.2, 3.4), m + Vector3(3.2, 2.3, -1.5)]
	return (p[0] as Vector3).bezier_interpolate(p[1], p[2], p[3], u) + Vector3(0, 0.3 * smoothstep(1.6, 2.4, t), 0)


## The fall on the red ring: first it tips over, then it shoots down in a curve.
func _dive(t: float) -> Vector3:
	var to: Vector3 = state.to
	var u := pow(clampf(t / DIVE, 0.0, 1.0), 1.9)
	var over := Vector3(lerpf(_from.x, to.x, 0.8), _from.y + 0.7, lerpf(_from.z, to.z, 0.8))
	return _from.lerp(over, u).lerp(over.lerp(to, u), u)


## Both ropes hold: it tugs at them, then it comes down.
func _drop(t: float) -> Vector3:
	var tug := func(q: float) -> Vector3: return _from + Vector3(sin(q * 19.0) * 0.22, -0.5 * smoothstep(0.0, 0.5, q) - 0.26 * absf(sin(q * 12.5)), 0)
	if t < 0.5:
		return tug.call(t)
	var u := clampf((t - 0.5) / (DROP - 0.5), 0.0, 1.0)
	return (tug.call(0.5) as Vector3).lerp(state.to, u * u)


## Host: a soft spring pulls it to a place. It speeds up and brakes gently, and keeps its
## swing when the goal changes.
func _steer(to: Vector3, firm: float, delta: float) -> void:
	_v = (_v + (to - spot) * firm * firm * delta) / (1.0 + 2.0 * firm * delta + firm * firm * delta * delta)
	spot += _v * delta


func _enter(mode: String, more := {}) -> void:
	_from = spot
	super(mode, more)


func host_step(delta: float) -> void:
	_was = spot
	_time += delta
	if level.pack() == null:
		return
	var mid := _mid()
	match state.mode:
		"enter":
			spot = _arrive(_time)
			_to_yaw = 0.0
			if _time > ENTER:
				_v = Vector3(0, 0.5, 0)
				_lap = 0.6
				_enter("prowl")
		"prowl": # a lying eight over the summit
			_lap += delta * 0.82 * _side
			var at := mid + Vector3(sin(_lap) * 5.8, 3.0 + sin(_lap * 2.0 + 0.6) * 0.5, sin(_lap * 2.0) * 1.7 - 0.7)
			for i in 2:
				if tied(i): # on the rope
					var q: Array = state.pegs[i]
					at = (q[0] as Vector3) + (at - (q[0] as Vector3)).limit_length(float(q[1]) + 0.3)
					at.y = maxf(at.y, mid.y + 2.3)
			_steer(at, 2.7, delta)
			var p := _prey()
			if p:
				_to_yaw = _face(p.global_position, 1.0)
				if _time > (0.5 if _angry > 0 else HOVER[round_()]):
					_angry = maxi(_angry - 1, 0)
					_aside = 1.0 if spot.x > p.global_position.x else -1.0
					_enter("warn", {"at": p.who, "to": Vector3(p.global_position.x, mid.y, p.global_position.z), "turn": int(state.get("turn", 0)) + 1, "last": 1.05 - round_() * 0.12})
		"warn": # the ring stays where the explorer was: step out of it
			var to: Vector3 = state.to
			var high := 3.4 + 0.9 * smoothstep(0.55, 1.0, _time / float(state.last))
			_steer(Vector3(clampf(to.x + _aside * 2.1, mid.x - 8.5, mid.x + 8.5), to.y + high, to.z - 1.1), 4.4, delta)
			_to_yaw = _face(to if absf(to.x - spot.x) > 1.0 else mid, 0.8)
			if _time > float(state.last):
				_enter("leap")
		"leap":
			spot = _dive(_time)
			if _time >= DIVE and not _bit:
				_bit = true
				spot = state.to
				_v = Vector3.ZERO
				for p: Player in level.players.values():
					var at := level.place_of(p.who)
					if Vector2(at.x - spot.x, at.z - spot.z).length() < RING - 0.2 and at.y < spot.y + 1.2: # the edge is forgiving
						level.hurt(p.who, spot)
				_enter("rest", {"last": 0.6 if _angry > 0 else fact("rest")})
		"rest":
			var p := _prey()
			if p:
				_to_yaw = _face(p.global_position, 0.7)
			if _time > float(state.last):
				_side = -_side
				_enter("rise")
		"fall":
			spot = _drop(_time)
			_to_yaw = _face(mid, 0.55) # the crown toward you
			if _time >= DROP:
				spot = state.to
				_v = Vector3.ZERO
				_enter("stun", {"last": 6.0 - round_() * 0.6})
		"stun":
			if _time > float(state.last): # it tears the ropes
				_enter("rise", {"ropes": 0})
		"rise": # down on its legs, and up with all its strength
			if _time > 0.16 and not _bit:
				_bit = true
				_v = Vector3(_side * 1.4, 8.6, -0.8)
			if _bit:
				_steer(Vector3(clampf(spot.x, mid.x - 5.6, mid.x + 5.6), mid.y + 3.2, mid.z - 0.6), 2.9, delta)
			if _time > 0.95:
				_lap = asin(clampf((spot.x - mid.x) / 5.8, -1.0, 1.0))
				_enter("prowl")
		"flee": # it staggers, then it is off into the clouds
			if _time > 0.72 and not _bit:
				_bit = true
				_v = Vector3(-2.0, 8.0, 0.5)
			if _bit:
				_steer(mid + Vector3(30, 17, -30), 0.85, delta)
			if _time > 3.6:
				_enter("gone")
	_goal = spot
	_send -= delta
	if _send <= 0.0 and level.linked():
		_send = 0.05
		_stream.rpc(spot, _to_yaw, _v if state.mode in ["prowl", "warn", "rise", "flee"] else Vector3.ZERO)


func wake() -> void:
	_side = 1.0
	_angry = 0
	_v = Vector3.ZERO
	spot = _arrive(0.0)
	_was = spot
	_enter("enter", {"hp": 3, "ropes": 0, "pegs": [null, null]})


# --- What everybody sees and hears ---------------------------------------------------------------

func apply(old: Dictionary, instant: bool) -> void:
	visible = state.mode != "away" and state.mode != "gone"
	if is_instance_valid(_crown) and not state.mode in ["flee", "gone"]: # the fight starts again
		_crown.queue_free()
		_crown = null
	if sky:
		sky.want = 1.0 if visible and state.mode != "flee" else 0.0
	for i in 2:
		var on: bool = tied(i) and state.get("pegs", [null, null])[i] != null
		if on and not is_instance_valid(_ropes[i]):
			var q: Array = state.pegs[i]
			_ropes[i] = Tether.new(rig.ankle_at.bind(i), q[0], q[1])
			add_child(_ropes[i])
			if not instant and not old.is_empty():
				Fx.dust(level, q[0], 8)
				Sfx.play("peg", 0.8, 0.0, q[0])
		elif not on and is_instance_valid(_ropes[i]):
			if instant or not visible:
				_ropes[i].queue_free()
			else:
				_ropes[i].snap()
			_ropes[i] = null
	if instant or old.is_empty():
		_t = 0.0
		_done.clear()
		if state.mode in ["leap", "fall"]: # joined in the middle of it: where it was before is not known any more
			_from = (state.to as Vector3) + Vector3(0, 3.4, -1.1)
		elif state.mode == "gone" and not is_instance_valid(_crown):
			_set_crown()
		return
	if old.get("hits", 0) != state.get("hits", 0):
		_struck(old)
	if old.get("mode", "") == state.mode:
		return
	if not level.is_host():
		_from = spot
		if state.mode in ["rest", "stun"]: # its own reckoning may be a blink behind
			spot = state.to
			_goal = spot
	_t = 0.0
	_done.clear()
	match state.mode:
		"enter":
			spot = _arrive(0.0)
			_seen = spot
			rig.place(spot, 0.8, "fly")
			for t in _trails:
				t.clear()
			Sfx.play("thunder", 0.9, 2.0, _mid() + Vector3(-8, 6, -8))
			sky.flash(1.0)
		"warn":
			Sfx.play("eagle_cry", randf_range(0.94, 1.06), 2.0, spot)
			Sfx.play("charge", 1.0 + round_() * 0.06, 0.0, state.to)
		"leap":
			Sfx.play("eagle_dive", randf_range(0.95, 1.05), 4.0, spot)
		"rest": # it has struck the ground, with lightning
			_impact(1.0)
			var top := spot + Vector3(randf_range(-3, 3), 19, -5)
			StormFx.bolt(level, top, spot + Vector3(0, 0.1, 0), 0.34, 4, 4)
			StormFx.glare(level, spot + Vector3(0, 1.4, 0), Color(0.6, 0.92, 1.0), 4.5, 11.0, 0.35)
			StormFx.cracks(level, spot, 2.7)
			sky.flash(1.0)
			Sfx.play("thunder", randf_range(1.05, 1.2), -2.5, spot)
		"stun":
			_impact(0.8)
			StormFx.feathers(level, spot + Vector3(0, 1.2, 0), 16)
			Sfx.play("eagle_down", 1.0, 2.0, spot)
			level.toast.emit("It is down! Orange, hit the golden crown")
		"fall":
			Sfx.play("eagle_hurt", 0.86, 4.0, spot)


## An arrow or the hammer has hit it.
func _struck(old: Dictionary) -> void:
	if int(state.hp) < int(old.get("hp", 3)): # the hammer on the crown
		var at := rig.crown_at()
		rig.hit(1.25)
		StormFx.burst(level, at, [StormFx.GOLD, Color(2.0, 1.9, 1.4), Color(1.6, 0.9, 0.25)], 34, 3.8, 0.19)
		Fx.sparkle(level, at, Color(1.0, 0.86, 0.40), 34)
		StormFx.glare(level, at, Color(1.0, 0.85, 0.5), 3.6, 9.0, 0.35)
		StormFx.feathers(level, heart(), 20, 6.5)
		for i in 3:
			StormFx.bolt(level, at, at + Vector3(randf_range(-2.6, 2.6), randf_range(0.6, 2.6), randf_range(-1, 1)), 0.09, 1, 3)
		Sfx.play("crown_hit", 1.0 - round_() * 0.04, 4.0, at)
		Sfx.play("eagle_hurt", randf_range(0.94, 1.04), 4.0, spot)
		level.shake(0.34)
		sky.flash(0.5)
		return
	for i in 2:
		if tied(i) and not (old.get("ropes", 0) >> i & 1):
			rig.yank(i)
			Fx.sparkle(level, foot(i), Color(1.0, 0.9, 0.55), 18)
			StormFx.feathers(level, foot(i) + Vector3(0, 0.7, 0), 5, 3.0)
			Sfx.play("rope", 1.0, 3.0, spot)
			if state.mode != "fall":
				Sfx.play("eagle_hurt", randf_range(1.08, 1.2), 0.0, spot)


func _impact(k: float) -> void:
	rig.thump(0.7 + 0.4 * k)
	StormFx.wave(level, spot, 3.9 * k, 0.95 * k)
	StormFx.debris(level, spot, int(28 * k), 8.5 * k)
	StormFx.gust(level, spot, 4.4 * k, 1.2)
	Sfx.play("eagle_slam", randf_range(0.94, 1.04), 3.0, spot)
	level.shake(0.42 * k)


## True once, as soon as this mode has lasted so long.
func _cue(at: float, what: String) -> bool:
	if _t < at or _done.has(what):
		return false
	_done[what] = true
	return true


func _build_storm() -> void:
	StormFx.prepare()
	rig = EagleRig.new()
	_body.add_child(rig)
	_body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	rig.on_beat = _wing_beat
	for i in 2:
		var h := Vox.node(FreeWall._halo_boxes(), 0.0)
		h.visible = false
		_loose(h)
		_halos.append(h)
	_ring = Vox.node(range(28).map(func(i): return [Vector3(cos(TAU * i / 28.0), 0, sin(TAU * i / 28.0)) * RING, Vector3(0.26, 0.06, 0.26), RED, true]) + [[Vector3.ZERO, Vector3(0.5, 0.05, 0.5), RED, true]], 0.0)
	_ring.visible = false
	_loose(_ring)
	_fill = _disc(Color(1.0, 0.16, 0.10, 0.34))
	_shade = _disc(Color(0.02, 0.04, 0.12, 0.34))
	_sparks = Fx.emitter({"size": 0.10, "glow": true, "once": false, "amount": 26, "life": 0.55, "speed": 3.4, "spread": 12.0, "gravity": 1.0, "colors": [Color(1.0, 0.40, 0.20), Color(1.0, 0.85, 0.5)]})
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_sparks.emission_ring_axis = Vector3.UP
	_sparks.emission_ring_radius = RING
	_sparks.emission_ring_inner_radius = RING * 0.9
	_sparks.emission_ring_height = 0.05
	_sparks.emitting = false
	_loose(_sparks)
	for i in 3: # behind both wing tips, and a broad one behind the body when it falls
		var t := StormTrail.new(0.30 if i < 2 else 1.7, Color(0.72, 0.94, 1.0) if i < 2 else Color(0.45, 0.90, 1.0))
		add_child(t)
		_trails.append(t)
	_stars = Node3D.new()
	for i in 5:
		var s := Vox.node([[Vector3.ZERO, Vector3(0.30, 0.10, 0.10), Color(1.0, 0.84, 0.30), true], [Vector3.ZERO, Vector3(0.10, 0.30, 0.10), Color(1.0, 0.84, 0.30), true], [Vector3.ZERO, Vector3(0.18, 0.18, 0.08), Color(1.0, 0.84, 0.30), true]], 0.0)
		s.position = Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0)) * 0.95
		_stars.add_child(s)
	_loose(_stars)
	_beam = Node3D.new()
	for i in 2:
		var r := Props.sun_ray(Vector2(1.5, 7.5), 0.55, Color(1.0, 0.80, 0.34))
		r.position.y = 3.9
		r.rotation = Vector3(0, PI * 0.5 * i, PI) # bright at the crown, fading upward
		_beam.add_child(r)
	_loose(_beam)
	sky = StormSky.new(level)
	sky.position = get_meta("home") + Vector3(-1.4, 0, 0)
	level.add_child.call_deferred(sky)


## A slim, high body; and when it lies there dizzy, its wings are in the way too.
func _build_bulk() -> void:
	var c := CapsuleShape3D.new()
	c.radius = 0.95
	c.height = 4.4
	_bump(c, Vector3(0, 2.2, 0))
	for s: float in [-1.0, 1.0]:
		var b := BoxShape3D.new()
		b.size = Vector3(2.1, 2.4, 0.9)
		_bump(b, Vector3(s * 1.85, 1.2, -0.25)).set_meta("only", ["stun"])


func _loose(n: Node3D) -> void: # placed anew in every picture
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.visible = false
	add_child(n)


func _disc(c: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = 1.0
	m.bottom_radius = 1.0
	m.height = 0.01
	m.radial_segments = 28
	m.rings = 0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = c
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_loose(n)
	return n


## Every stroke of the wings can be heard, and blows the snow about when it is low.
func _wing_beat(strength: float) -> void:
	var floor_ := _mid().y
	Sfx.play("eagle_wing", randf_range(0.92, 1.08) - strength * 0.06, -5.0 + strength * 4.0, spot)
	if _seen.y - floor_ < 4.6 and absf(_seen.x - _mid().x) < 9.5 and absf(_seen.z - _mid().z) < 4.4:
		StormFx.gust(level, Vector3(_seen.x, floor_, _seen.z), 1.8 + strength, clampf(strength * 0.75 - (_seen.y - floor_) * 0.06, 0.2, 1.2))
	if strength > 1.3 or randf() < 0.25:
		StormFx.feathers(level, rig.heart_at(), 2, 2.5)


## The pose for this moment: [name, beats per second, how quickly, on the ground]
func _pose() -> Array:
	var last := float(state.get("last", 1.0))
	match state.mode:
		"enter":
			return ["fly", 2.0, 1.0, false] if _t < 1.5 else ["roar", 1.5, 1.5, false]
		"warn":
			return ["hover", 2.2, 1.2, false] if _t < last - 0.36 else ["wind", 0.0, 1.7, false]
		"leap":
			return ["stoop", 0.0, 2.7, false] if _t < DIVE * 0.62 else ["strike", 0.0, 3.0, false]
		"rest":
			if _t < 0.20:
				return ["land", 0.0, 1.5, true]
			if _t > last - 0.20:
				return ["crouch", 0.0, 1.6, true]
			return ["scream", 0.0, 1.5, true] if last > 1.0 and _t < 0.92 else ["stand", 0.0, 1.2, true]
		"rise":
			return ["crouch", 0.0, 2.0, true] if _t < 0.16 else ["push", 2.7, 1.5, false]
		"fall":
			return ["struggle", 3.1, 1.5, false] if _t < 0.5 else ["drop", 0.0, 1.7, false]
		"stun":
			return ["down", 0.0, 1.2, true]
		"flee":
			if _t < 0.52:
				return ["recoil", 0.0, 1.8, true]
			if _t < 0.72:
				return ["crouch", 0.0, 1.9, true]
			return ["push", 2.4, 1.3, false] if _t < 1.5 else ["fly", 1.8, 0.9, false]
	return ["glide", 1.15 + round_() * 0.12, 1.0, false]


func _process(delta: float) -> void:
	if not visible:
		for n: Node3D in [_ring, _fill, _shade, _stars, _beam, _halos[0], _halos[1]]:
			n.visible = false
		_sparks.emitting = false
		return
	_t += delta
	var mode: String = state.mode
	var at := spot
	if level.is_host(): # it moves with the physics; in between it is drawn where it would be
		at = _was.lerp(spot, Engine.get_physics_interpolation_fraction()) if _was.distance_to(spot) < 3.0 else spot
	elif mode in ["enter", "leap", "fall"]: # these ways are known, no need to wait for the host
		spot = _arrive(_t) if mode == "enter" else (_dive(_t) if mode == "leap" else _drop(_t))
		_goal = spot
		at = spot
	else:
		_goal += _goal_v * delta
		spot = spot.lerp(_goal, 1.0 - exp(-14.0 * delta))
		at = spot
	var v := (at - _seen) / maxf(delta, 0.001) if at.distance_to(_seen) < 4.0 else Vector3.ZERO
	_seen = at
	_way = _way.lerp(v, 1.0 - exp(-8.0 * delta))
	var turn := _to_yaw
	if mode == "enter" and _t < 1.35 or mode == "flee" and _t > 0.9: # it looks where it flies
		turn = atan2(_way.x, _way.z) if _way.length() > 1.0 else turn
	yaw = turn
	# what it looks at
	rig.gaze = Vector3.INF
	var p := _prey()
	if mode in ["warn", "leap"]:
		rig.gaze = (state.to as Vector3) + Vector3(0, 0.6, 0)
	elif mode in ["prowl", "rest", "rise"] and p or mode == "enter" and _t > 1.2 and p:
		rig.gaze = p.global_position + Vector3(0, 1.1, 0)
	var pose := _pose()
	var last := float(state.get("last", 1.0))
	if mode == "prowl": # a few strokes, then it glides for a while
		rig.phase = rig.phase
		var glide := smoothstep(0.15, 0.75, sin(_t * 1.25 + 0.4))
		pose[1] = float(pose[1]) * lerpf(1.15, 0.55, glide)
		rig._s.beat.v -= glide * 7.0 * delta
	rig.charge = clampf(_t / last, 0.0, 1.0) if mode == "warn" else (1.0 if mode == "leap" else move_toward(rig.charge, 0.0, delta * 2.5))
	rig.rage = move_toward(rig.rage, round_() * 0.5, delta)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.010)
	rig.crown = 0.35 + pulse * 0.75 if mode == "stun" else move_toward(rig.crown, 0.0, delta * 3.0)
	rig.step(delta, at, turn, pose[0], pose[1], pose[2], pose[3])
	_moments(mode, last)
	_show(mode, last, delta, at, pulse)


## Things that happen at a certain second of a mode.
func _moments(mode: String, last: float) -> void:
	match mode:
		"enter":
			if _cue(0.55, "whoosh"):
				Sfx.play("eagle_dive", 0.72, 4.0, _seen)
			if _cue(1.55, "scream"):
				Sfx.play("eagle_scream", 1.0, 4.0, _seen)
				level.shake(0.30)
				sky.flash(1.0)
				for s: float in [-1.0, 1.0]:
					var top := _seen + Vector3(s * 5.5, 15, -5)
					StormFx.bolt(level, top, _mid() + Vector3(s * 8.4, 0.1, -3.4), 0.30, 3, 4)
				StormFx.feathers(level, rig.heart_at(), 10)
		"warn":
			if _cue(0.10, "gather") or _cue(0.45, "gather2"):
				StormFx.gather(level, rig.heart_at(), 3.4, 0.42)
		"rest":
			if last > 1.0 and _cue(0.26, "scream"):
				Sfx.play("eagle_cry", 0.86, 3.0, _seen)
		"rise":
			if _cue(0.16, "push"):
				StormFx.gust(level, Vector3(_seen.x, _mid().y, _seen.z), 4.2, 1.2)
				StormFx.feathers(level, rig.heart_at(), 6)
				Sfx.play("eagle_wing", 0.78, 4.0, _seen)
				if round_() > 0:
					Sfx.play("eagle_scream", 1.10 + round_() * 0.05, 3.0, _seen)
		"stun": # shortly before it tears itself free it stirs
			for i in 5:
				if _cue(last - 1.3 + i * 0.24, "stir%d" % i):
					rig.knock("roll", 2.6 if i % 2 else -2.6)
					rig.knock("up", 4.5)
					rig.knock("neck", -3.5)
					Sfx.play("eagle_wing", 1.3, -4.0, _seen)
		"flee":
			if _cue(0.12, "crown"):
				_lose_crown()
			if _cue(0.72, "push"):
				StormFx.gust(level, Vector3(_seen.x, _mid().y, _seen.z), 4.2, 1.2)
				StormFx.feathers(level, rig.heart_at(), 14)
				Sfx.play("eagle_flee", 1.0, 4.0, _seen)


## The place of the crown on top of the golden gate.
func _crown_home() -> Vector3: return level.parts.gate_2.global_position + Vector3(0, 4.02, 0)


func _set_crown() -> void:
	_crown = Vox.node(_crown_boxes(), 0.02)
	_crown.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(_crown)
	_crown.global_position = _crown_home()
	_crown.rotation = Vector3(0, PI * 0.5, 0)


## The crown comes off, turns over in the air and lands on the gate.
func _lose_crown() -> void:
	rig.crown_off = true
	_set_crown()
	var c := _crown
	var a := rig.crown_at()
	var b := _crown_home()
	c.global_position = a
	Sfx.play("crown_fly", 1.0, 2.0, a)
	var way := func(u: float):
		c.global_position = a.lerp(b, u) + Vector3(0, 5.2 * 4.0 * u * (1.0 - u), 0)
		c.rotation = Vector3(u * TAU * 2.0, u * TAU * 1.5 + PI * 0.5 * u, 0) * (1.0 if u < 1.0 else 0.0) + Vector3(0, PI * 0.5 if u >= 1.0 else 0.0, 0)
	var t := c.create_tween()
	t.tween_method(way, 0.0, 1.0, 1.35)
	t.tween_callback(func():
		Sfx.play("crown_land", 1.0, 3.0, b)
		Fx.sparkle(level, b, Color(1.0, 0.86, 0.40), 30)
		StormFx.glare(level, b + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.5), 5.0, 7.0, 0.5))
	t.tween_property(c, "scale", Vector3(1.15, 0.7, 1.15), 0.07)
	t.tween_property(c, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _crown_boxes() -> Array:
	var g := Color(1.0, 0.76, 0.22)
	var b := []
	for i in 12:
		var a := TAU * i / 12.0
		b.append([Vector3(cos(a) * 0.38, 0.12, sin(a) * 0.38), Vector3(0.20, 0.22, 0.20), g.darkened(0.10 * (i % 2))])
		if i % 3 == 0:
			b.append([Vector3(cos(a) * 0.38, 0.34, sin(a) * 0.38), Vector3(0.16, 0.26, 0.16), g.lightened(0.12)])
			b.append([Vector3(cos(a) * 0.38, 0.51, sin(a) * 0.38), Vector3(0.11, 0.11, 0.11), Color(0.35, 0.95, 1.0), true])
	return b


## The extras that change in every picture.
func _show(mode: String, last: float, delta: float, at: Vector3, pulse: float) -> void:
	var floor_ := _mid().y
	var bow: bool = level.me().gear == "bow"
	for i in 2: # what Coral has to hit
		_halos[i].visible = air() and not tied(i) and bow
		if _halos[i].visible:
			_halos[i].global_position = foot(i)
			_halos[i].look_at(level.cam.global_position)
			_halos[i].scale = Vector3.ONE * (0.66 + pulse * 0.08)
	# the red ring fills up; when it is full, the eagle comes down
	var danger := mode in ["warn", "leap"]
	_ring.visible = danger
	_fill.visible = danger
	_sparks.visible = danger
	_sparks.emitting = danger
	if danger:
		var full := clampf((_t if mode == "warn" else last + _t) / (last + DIVE), 0.0, 1.0)
		var to: Vector3 = (state.to as Vector3) + Vector3(0, 0.08, 0)
		_ring.global_position = to
		_ring.rotation.y += delta * (1.5 + full * 7.0)
		_ring.scale = Vector3.ONE * (1.0 + 0.05 * sin(_t * (14.0 + full * 26.0)) + 0.35 * maxf(0.2 - _t, 0.0) * 5.0 * float(mode == "warn"))
		_fill.global_position = to - Vector3(0, 0.03, 0)
		_fill.scale = Vector3(RING * full, 1, RING * full)
		_sparks.global_position = to
	# its shadow helps to see where it is
	var high := at.y - floor_
	_shade.visible = high < 6.0 and absf(at.x - _mid().x) < 10.0 and absf(at.z - _mid().z) < 4.8
	_shade.global_position = Vector3(at.x, floor_ + 0.035, at.z)
	_shade.scale = Vector3(1, 1, 0.8) * lerpf(1.9, 1.0, clampf(high / 5.0, 0.0, 1.0))
	# ribbons of air
	for i in 3:
		var t := _trails[i]
		var q := rig.tip_at(i) if i < 2 else rig.heart_at()
		var fast := q.distance_to(t.get_meta("q", q)) / maxf(delta, 0.001)
		t.set_meta("q", q)
		t.power = clampf((fast - 6.0) / 12.0, 0.0, 1.0) if i < 2 else (0.75 if mode == "leap" or mode == "enter" and _t < 1.3 else 0.0)
		t.add(q, delta)
	# small lightning on its feathers
	_arc -= delta
	var every := {"warn": 0.075, "leap": 0.05, "enter": 0.22, "stun": 0.7, "flee": 9.0}.get(mode, 2.2 - round_() * 0.7) as float
	if _arc < 0.0:
		_arc = every * randf_range(0.7, 1.4)
		var tip := rig.tip_at(randi() % 2)
		var a := tip.lerp(rig.heart_at(), randf_range(0.0, 0.5))
		StormFx.bolt(level, a, rig.heart_at() + Vector3(randf_range(-0.8, 0.8), randf_range(-0.5, 0.9), 0.5) if randf() < 0.6 else a + Vector3(randf_range(-1.4, 1.4), randf_range(-1.6, 0.4), randf_range(0, 0.8)), 0.055, 1, 2)
		if mode == "warn" and _t > last * 0.55: # it feels for the spot it is going to hit
			var w := randf() * TAU
			StormFx.bolt(level, rig.ankle_at(randi() % 2), (state.to as Vector3) + Vector3(cos(w), 0, sin(w)) * RING, 0.05, 1, 2)
		if every < 1.0 and randf() < 0.4 or every >= 1.0:
			Sfx.play("zap", randf_range(0.85, 1.25), -8.0, a)
	# dizzy stars, and a light on the crown
	_dizzy = move_toward(_dizzy, 1.0 if mode == "stun" else 0.0, delta * (3.0 if mode == "stun" else 6.0))
	_stars.visible = _dizzy > 0.01
	_beam.visible = _dizzy > 0.01
	if _stars.visible:
		var c := rig.crown_at()
		_stars.global_position = c + Vector3(0, 0.38 + sin(_t * 3.0) * 0.06, 0)
		_stars.rotation = Vector3(0.18, _t * 3.2, 0.12)
		_stars.scale = Vector3.ONE * maxf(_dizzy, 0.01)
		for s: Node3D in _stars.get_children():
			s.rotation.z += delta * 5.0
		_beam.global_position = c - Vector3(0, 0.2, 0)
		_beam.scale = Vector3(1, _dizzy, 1) * (0.92 + pulse * 0.12)
	_mark.visible = false
