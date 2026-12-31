class_name Player
extends CharacterBody3D
## One explorer in a level. Its own phone simulates it; the other phone smooths
## the updates it receives. On a moving platform the position is sent relative
## to that platform, so riders never slide around on the friend's screen.

const SPEED := 5.0
const CARRY_SPEED := 3.7
const JUMP := 8.3
const CARRY_JUMP := 6.6
const GRAVITY := 23.0
const STANCE := 0.95
const CLIMB := 2.7
const HANDS_LOW := 1.4
const ROOM := 0.62 ## explorers keep this distance from each other

signal fell(who: String)

var who := "orange"
var local := false
var level: Node3D
var avatar: Avatar
var move := Vector2.ZERO ## camera-relative input, length 0..1
var jump_held := false
var frozen := false
var carrying := ""
var holding := "" ## id of the lever being held
var platform_id := ""
var safe_point := Vector3.ZERO ## the last good place that they have also walked away from: so nobody is stuck there
var _safe_next := Vector3.ZERO
var _carried := false ## a raft, a lift or a wall is bringing them somewhere else
var facing := 0.0
var emote := ""
var gear := "" ## tool this explorer carries in the climbing challenges
var mount: Crag ## climbing wall this explorer is on
var aiming := false ## gear button held down: the stick picks a target
var aim_dir := -1 ## 0 right, 1 left, 2 up, 3 down
var gear_out := 0.0 ## seconds the tool stays in the hand
var down := false ## no hearts left: sits until the friend helps
var hurt_left := 0.0 ## seconds of blinking, nothing can hit in that time
var cling: FreeWall ## cliff this explorer hangs on, moving freely
var grip := Vector2.ZERO ## where the hands are on it, in metres from its lower left
var _swing := Vector2.ZERO
var _leap := [] ## [from, to, seconds so far, seconds it takes]
var _over := -1.0 ## pulling itself over the edge, 0 to 1
var _cling_wait := 0.0
var _reached := 0.0 ## metres climbed since the last reach of an arm
var _arm := false
var aim_on := false ## looking along the bow or the hammer
var aim_yaw := 0.0 ## direction of the look, like `facing`
var aim_pitch := 0.0 ## up is positive
var tool_on := false ## holds the tool up for as long as the button is down
var tool_dir := 0 ## where the stick points meanwhile: -1 left, 1 right
var draw := 0.0 ## how far the bow is drawn, 0 to 1
var hand_up := false ## holds a hand up for a high five
var crown := 0.0 ## so much higher is the name, because a puzzle has something over their head
var seat: Seat ## sits there, and goes wherever it goes
var _hop_from := Vector3.ZERO ## a hop onto a seat, or down from it, begins here...
var _hop_to := Vector3.INF ## ...and ends here, INF: on the seat
var _hop := 1.0 ## 0 to 1
var _hop_time := 0.45
var _nudged := false ## the stick has been pushed and not let go since

var _coyote := 0.0
var _buffer := 0.0
var _was_air := false
var _air_time := 0.0
var _land_lock := 0.0
var _send := 0.0
var _safe_wait := 0.0
var _emote_left := 0.0
var _act := ""
var _act_left := 0.0
var _ask := 0.0
var _bumped := -1
var _held_fast := 0 ## pictures in which it did not move, although it has speed and nothing seems to be in the way...
var _aside := 1.0 ## ...and the side to which it steps then
var _point := Vector3.ZERO ## what a hand reaches for...
var _point_left := 0.0 ## ...for so many seconds
var _stroke := false ## and strokes it
var _glide := Vector3.ZERO ## a small step or hop it makes by itself
var _glide_left := 0.0
var _pushed := -1 ## the direction in which the stick was pushed last on a wall
var _slip := Vector3.ZERO ## stands on something that nobody can stand on: this way down...
var _slid := Vector3.ZERO ## ...and until they are at the bottom it is remembered: no jump in between
var _foot := Vector3.INF ## where they stood on real ground last: that way they slide back
var _slip_at := Vector3.ZERO ## where the slide was a moment ago...
var _slip_time := 0.0 ## ...and for how long it has not come any further
var _firm := 0.0 ## seconds in which nothing is slippery: whoever can't slide off anywhere may jump away
var _net_pos := Vector3.ZERO
var _net_vel := Vector3.ZERO
var _net_floor := true
var _net_seen := false
var _net_age := 0.0


func _ready() -> void:
	name = who.capitalize()
	collision_layer = 2
	collision_mask = Level.BUMP | Level.BEAST
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50)
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_ADD_VELOCITY
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.5
	var cs := CollisionShape3D.new()
	cs.shape = cap
	cs.position.y = 0.75
	add_child(cs)
	avatar = Avatar.create(who)
	add_child(avatar)
	avatar.stepped.connect(_footstep)
	safe_point = global_position
	_safe_next = global_position
	_net_pos = global_position


func press_jump() -> void:
	_buffer = 0.14


## Fell into a gap that is just as wide as an explorer: no way leads out, not even up.
func wedged() -> bool:
	if not can_process():
		return false
	for k in 9:
		var way := Vector3(0, 0.3, 0) if k == 8 else Vector3(0.14, 0, 0).rotated(Vector3.UP, TAU * k / 8.0)
		var hit := move_and_collide(way, true)
		if hit == null or hit.get_travel().length() > 0.05:
			return false
	return true


func teleport(p: Vector3, new_safe := true) -> void:
	global_position = p
	velocity = Vector3.ZERO
	if new_safe:
		safe_point = p
	_safe_next = safe_point
	_carried = false
	_net_pos = p
	_net_seen = false
	platform_id = ""
	cling = null
	_slip = Vector3.ZERO
	_slid = Vector3.ZERO
	_foot = Vector3.INF
	_leap = []
	_over = -1.0
	seat = null
	_hop = 1.0
	_upright()
	reset_physics_interpolation()


func do_emote(n: String, time := 3.0) -> void:
	emote = n
	_emote_left = time


## Which arm to use when looking along d: the one on the side of the camera, so that the big head never hides it. Two
## who look at each other so use the arms that lie on the same side. Tells in which direction that side is.
func _arm_for(d: Vector3) -> Vector3:
	var right := Vector3(-d.z, 0, d.x).normalized()
	avatar.arm.left = right.dot(Vector3(0.3, 0, 1)) < 0.0
	return -right if avatar.arm.left else right


## A hand reaches for a point. Whoever walks away from an animal stops stroking it.
func reach_for(at: Vector3, time: float, stroke := false) -> void:
	_arm_for(at - global_position)
	_point = at
	_point_left = time
	_stroke = stroke


## Steps toward a point until only `gap` metres are left, and looks at it.
func step_to(at: Vector3, gap: float, time := 0.25) -> void:
	var d := (at - global_position) * Vector3(1, 0, 1)
	if not local or d.length() < 0.05:
		return
	facing = atan2(d.x, d.z)
	_glide = d.normalized() * maxf(d.length() - gap, 0.0) / time
	_glide_left = time


## A high five: up and toward the friend, one arm stretched out to the friend's hand. Tells on which side of them they meet.
func hop_to(mid: Vector3, gap: float) -> Vector3:
	var out := _arm_for(mid - global_position)
	reach_for(mid + out * 0.42 + Vector3(0, 1.95, 0), 0.46)
	step_to(mid, gap, 0.2)
	avatar.kick(3.0)
	if local and is_on_floor():
		velocity.y = 7.6
	return out


func _reach(delta: float) -> void:
	_point_left -= delta
	var busy := seated() or mount != null or cling != null or carrying != "" or holding != "" or aim_on or tool_on or down
	if _stroke and (move.length() > 0.2 if local else Vector2(velocity.x, velocity.z).length() > 2.5):
		_point_left = 0.0
	var now := Time.get_ticks_msec() * 0.001
	var look := Vector3(sin(facing), 0, cos(facing))
	var right := Vector3(-look.z, 0, look.x)
	if _point_left > 0.0:
		avatar.arm.to = _point + (right * 0.16 * sin(now * 13.0) if _stroke else Vector3.ZERO)
	elif hand_up:
		avatar.arm.to = global_position + look * 0.35 + Vector3(0, 1.75, 0) + _arm_for(look) * (0.85 + 0.16 * sin(now * 9.0)) # beside the head
	avatar.arm.k = move_toward(avatar.arm.k, 1.0 if (_point_left > 0.0 or hand_up) and not busy else 0.0, delta * 8.0)


func set_gear(kind: String) -> void:
	gear = kind
	avatar.set_gear(kind)


## Plays the tool's animation; it stays in the hand for a moment.
func use_gear(speed := 1.0) -> void:
	if gear == "":
		return
	var hang := mount != null and mount.hanging(who)
	var clip: String = Gear.KINDS[gear].anim
	if clip in ["guard", "raise"]: # those two are poses that last
		clip = "cast"
	_act = ("wall_" if hang else "") + clip
	_act_left = avatar.anim.get_animation(_act).length / speed
	avatar.hold_gear(true)
	avatar.again(_act, 0.07, speed)
	gear_out = _act_left + (0.25 if hang else 1.6)
	Sfx.play("gear_" + gear, 1.0, 0.0, global_position)


## Raises the tool to aim. Everybody sees it, the camera only follows on this phone.
func start_aim() -> void:
	aim_on = true
	draw = 0.0
	aim_yaw = facing
	aim_pitch = 0.04
	avatar.hold_gear(true)
	avatar.again(Gear.KINDS[gear].anim, 0.14, 0.85)


func end_aim(shot: bool) -> void:
	aim_on = false
	avatar.pull(0.0, false)
	avatar.anim.speed_scale = 1.0
	if shot: # the clip goes on from the moment the string is let go
		_act = Gear.KINDS[gear].anim
		_act_left = avatar.anim.get_animation(_act).length - Gear.KINDS[gear].hit
		gear_out = 1.2
	draw = 0.0


## Holds the shield or the blade up, or takes it down again.
func keep_tool(on: bool) -> void:
	if tool_on == on:
		return
	tool_on = on
	if on:
		tool_dir = 0
		avatar.hold_gear(true)
		avatar.again(Gear.KINDS[gear].anim, 0.10, 1.4)
		Sfx.play("shield_up" if gear == "shield" else "gear_" + gear, 1.0, 0.0, global_position)
	else:
		gear_out = 0.7
		if gear == "shield":
			Sfx.play("shield_down", 1.0, -4.0, global_position)


## Stands firm behind the tool and turns to whatever it is held against.
func _animate_keep(delta: float) -> void:
	var b: Boss = level.boss()
	if local and b:
		var to: Vector3 = b.tool_face(who) - global_position
		facing = atan2(to.x, to.z)
	avatar.rotation.y = lerp_angle(avatar.rotation.y, facing, 1.0 - exp(-20.0 * delta))
	avatar.lean(0.0, delta)
	avatar.hold_gear(true)
	avatar.play(Gear.KINDS[gear].anim, 0.10)


func aim_by(d: Vector2) -> void:
	aim_yaw = wrapf(aim_yaw - d.x * 0.0042, -PI, PI)
	aim_pitch = clampf(aim_pitch - d.y * 0.0036, -1.1, 1.2)


func aim_dir3() -> Vector3:
	return Vector3(sin(aim_yaw) * cos(aim_pitch), sin(aim_pitch), cos(aim_yaw) * cos(aim_pitch))


## Holds the drawn pose just before the shot.
func _animate_aim(delta: float) -> void:
	if local:
		facing = aim_yaw
	var stance := STANCE if gear == "bow" else -0.12 # an archer stands sideways and only looks ahead
	var soft := 1.0 - exp(-14.0 * delta)
	avatar.head.yaw = lerpf(avatar.head.yaw, stance, soft)
	avatar.head.twist = lerpf(avatar.head.twist, 0.30 if gear == "bow" else 0.0, soft)
	avatar.head.pitch = lerpf(avatar.head.pitch, aim_pitch, soft)
	avatar.rotation.y = lerp_angle(avatar.rotation.y, facing - stance, 1.0 - exp(-22.0 * delta))
	avatar.lean(0.0, delta)
	avatar.hold_gear(true)
	draw = minf(draw + delta / 0.55, 1.0)
	avatar.pull(smoothstep(0.15, 1.0, draw), true)
	var hit: float = Gear.KINDS[gear].hit - 0.03
	if avatar.anim.current_animation_position >= hit:
		avatar.anim.speed_scale = 0.0


## The stick as one of four directions, or -1.
func stick_dir() -> int:
	if move.length() < (0.5 if _pushed < 0 else 0.42):
		_pushed = -1
		return -1
	var more: float = [0.68, 0.68, 1.47, 1.47, 1.0][_pushed] # a trembling thumb keeps the direction it has
	_pushed = _four(absf(move.x) > absf(move.y) * more)
	return _pushed


func _four(side: bool) -> int:
	if side:
		return 0 if move.x > 0 else 1
	return 2 if move.y < 0 else 3


## On a climbing wall the wall decides where we are; the stick asks for steps.
func _on_wall(delta: float) -> void:
	var d := stick_dir() if local and not frozen and who == level.active else -1
	_ask -= delta
	if d < 0:
		_bumped = -1
	elif aiming:
		aim_dir = d
	elif _ask <= 0.0 and not mount.moving(who) and level.started:
		if d != _bumped:
			aim_dir = d
		var m := d + (0 if who == "orange" else 4)
		if mount.can_step(who, d):
			_ask = 0.22
			_bumped = -1
			mount.ask(m)
			if mount == null: # that step led off the wall
				return
		elif d != _bumped: # once per push, not on every frame
			_bumped = d
			mount.refuse_step(who, m)
	velocity = Vector3.ZERO
	platform_id = ""
	global_position = mount.where(who)
	facing = mount.face(who)
	_net_seen = false


func _physics_process(delta: float) -> void:
	_reach(delta)
	if seated():
		_on_seat(delta)
		return
	if mount:
		_carried = true
		_on_wall(delta)
		if mount:
			_animate_wall(delta)
		return
	_cling_wait -= delta
	hurt_left = maxf(hurt_left - delta, 0.0)
	avatar.visible = hurt_left <= 0.0 or down or fmod(hurt_left, 0.18) > 0.06
	if local:
		if cling:
			_carried = true
			_climb(delta)
		else:
			_simulate(delta)
		_send -= delta
		if _send <= 0.0 and level and level.linked():
			_send = 0.05
			var base: Node3D = level.platform_node(platform_id)
			var p := base.to_local(global_position) if base else global_position
			_state.rpc(p, _speed(), facing, platform_id, is_on_floor())
	else:
		_follow(delta)
		if cling:
			grip = cling.uv_of(global_position)
	if cling:
		_animate_climb(delta)
	else:
		_animate(delta)


# --- Sitting -------------------------------------------------------------------------------

func sit_on(s: Seat, instant := false) -> void:
	seat = s
	_hop_from = global_position
	_hop_to = Vector3.INF
	_hop = 1.0 if instant else 0.0
	_hop_time = clampf(global_position.distance_to(s.place().origin) * 0.16, 0.34, 0.7)
	_nudged = true
	_buffer = 0.0
	velocity = Vector3.ZERO
	platform_id = ""
	keep_tool(false)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # it is put there anew in every picture, like the animal under it
	if not instant:
		_jumps()


## Down to the place beside the seat.
func get_off(instant := false) -> void:
	var to := seat.off() if seat else global_position
	seat = null
	_hop_from = global_position
	_hop_to = to
	_hop = 1.0 if instant else 0.0
	_hop_time = clampf(global_position.distance_to(to) * 0.16, 0.34, 0.7)
	_net_pos = to
	_net_seen = false
	if instant:
		_landed()
	else:
		_jumps()


func _jumps() -> void:
	avatar.kick(3.0)
	Sfx.speak("jump_", who, 1.0, -2.0, global_position)
	Sfx.play("leap", randf_range(0.96, 1.08), -2.0, global_position)


func _landed() -> void:
	global_position = _hop_to + Vector3(0, 0.03, 0)
	velocity = Vector3.ZERO
	_carried = true # from now on this side counts
	_upright()
	reset_physics_interpolation()


func _upright() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	if avatar:
		avatar.rotation = Vector3(0, avatar.rotation.y, 0)


## In the air on the way to a seat or down from it, or sitting there.
func seated() -> bool: return seat != null or _hop < 1.0


func _process(delta: float) -> void:
	if avatar:
		avatar.sit.k = move_toward(avatar.sit.k, 1.0 if seat and seat.folds() and _hop > 0.55 else 0.0, delta * 5.0)
	if not seated() or level == null:
		return
	var there := seat.place() if seat else Transform3D(Basis(Vector3.UP, facing), _hop_to)
	if _hop < 1.0:
		_hop = minf(_hop + delta / _hop_time, 1.0)
		var way := there.origin - _hop_from
		if Vector2(way.x, way.z).length() > 0.2 and seat == null:
			facing = atan2(way.x, way.z)
		global_position = _hop_from.lerp(there.origin, _hop) + Vector3(0, sin(_hop * PI) * (0.7 + way.length() * 0.12), 0)
		avatar.global_basis = Basis(Vector3.UP, lerp_angle(avatar.global_rotation.y, there.basis.get_euler().y, 1.0 - exp(-14.0 * delta)))
		avatar.play("jump" if _hop < 0.5 else "fall", 0.1, 1.2)
		if _hop >= 1.0:
			avatar.kick(-3.0)
			Sfx.play("land", 1.1, -7.0, global_position)
			if seat == null:
				_landed()
		return
	global_position = there.origin
	facing = there.basis.get_euler().y
	avatar.global_basis = avatar.global_basis.orthonormalized().slerp(there.basis.orthonormalized(), 1.0 - exp(-18.0 * delta))
	avatar.hold_gear(false)
	if avatar.current() != seat.clip():
		avatar.play(seat.clip(), 0.2)


## What the thumbs do meanwhile.
func _on_seat(delta: float) -> void:
	velocity = Vector3.ZERO
	platform_id = ""
	_was_air = false
	_air_time = 0.0
	_buffer -= delta
	if not local or frozen or seat == null or _hop < 1.0:
		return
	if _buffer > 0.0:
		_buffer = 0.0
		level.stand_up()
		return
	if move.length() < 0.35:
		_nudged = false
	elif move.length() > 0.55 and not _nudged:
		_nudged = true
		seat.pushed(who, Vector3(move.x, 0, move.y).normalized())


# --- Getting hit -------------------------------------------------------------------------

func hit_by(from: Vector3, out: bool) -> void:
	down = out
	hurt_left = 1.7
	keep_tool(false)
	if aim_on:
		end_aim(false)
	avatar.kick(-4.0)
	if not local:
		return
	var away := (global_position - from) * Vector3(1, 0, 1)
	if cling: # slips down a bit; with no hearts left it falls
		if out:
			down = false
			drop()
		else:
			for i in 8:
				grip = cling.slide(grip, Vector2(0, -0.2)) if grip.y > HANDS_LOW else grip
		return
	if away.length() < 0.12: # from right above: to the middle of the arena, away from its edge
		var k: Pack = level.pack() if level else null
		away = (Vector3(k.area.get_center().x, 0, k.area.get_center().y) - global_position) * Vector3(1, 0, 1) if k else Vector3.ZERO
		away = away.normalized() if away.length() > 0.5 else -Vector3(sin(facing), 0, cos(facing))
		global_position += away * 0.06
	velocity = away.normalized() * 6.0 + Vector3(0, 4.6, 0)


# --- Climbing freely ------------------------------------------------------------------

## Metres a second, also on a wall, where the physics doesn't move the explorer. The friend's phone needs it
## for the arms, and the host to know where somebody is by now.
func _speed() -> Vector3:
	if cling == null:
		return velocity
	var v: Vector2 = _swing if _leap.is_empty() else (_leap[1] - _leap[0]) / float(_leap[3])
	return Vector3(v.x, v.y, 0)


func take_hold(w: FreeWall, uv: Vector2) -> void:
	cling = w
	_leap = [] # nothing from an earlier hold goes on here
	_over = -1.0
	if w == null:
		_cling_wait = 0.5
		_was_air = true
		return
	grip = uv
	_swing = Vector2.ZERO
	_reached = 0.0
	velocity = Vector3.ZERO
	platform_id = ""
	avatar.play("hang", 0.10)
	Sfx.play("grip_stone", 1.0, 0.0, global_position)


## Lets go of the rock and drops.
func drop() -> void:
	if cling and local and _over < 0.0:
		level.hold_wall(who, null, Vector2.ZERO)
		velocity = Vector3(0, 0, 2.2)


func _climb(delta: float) -> void:
	_buffer -= delta
	var w := cling
	var lift := 0.0
	if _over >= 0.0:
		_over += delta / 0.62
		var a := w.point(grip)
		var b := Vector3(a.x, w.ledge() + 0.02, w.global_position.z - 0.75)
		global_position = Vector3(a.x, lerpf(a.y, b.y, smoothstep(0.0, 0.62, _over)), lerpf(a.z, b.z, smoothstep(0.45, 1.0, _over)))
		if _over >= 1.0:
			global_position = b
			level.hold_wall(who, null, Vector2.ZERO)
			velocity = Vector3.ZERO
		return
	var v := Vector2(move.x, -move.y) if not frozen else Vector2.ZERO
	if not _leap.is_empty():
		_leap[2] += delta
		var k := clampf(_leap[2] / _leap[3], 0.0, 1.0)
		grip = (_leap[0] as Vector2).lerp(_leap[1], smoothstep(0.0, 1.0, k))
		lift = sin(k * PI) * 0.42
		if k >= 1.0:
			_leap = []
			avatar.kick(-2.0)
			Sfx.play("grip_stone", 0.94, 2.0, global_position)
			Fx.dust(level, global_position + Vector3(0, 1.2, -0.2), 6)
	else:
		_swing = _swing.move_toward(v * CLIMB, 20.0 * delta)
		var to := w.slide(grip, _swing * delta)
		_reached += to.distance_to(grip)
		_swing = (to - grip) / delta
		grip = to
		if v.y > 0.5 and grip.y > w.height() - 0.55 and w.ok(grip):
			_pull_over()
		elif v.y < -0.5 and grip.y < FreeWall.HANDS + 0.05:
			drop()
			return
		elif _buffer > 0.0:
			_buffer = 0.0
			_jump_on(w, v if v.length() > 0.4 else Vector2.UP * -1.0)
	global_position = w.point(grip) + Vector3(0, 0, lift)
	facing = PI


func _jump_on(w: FreeWall, dir: Vector2) -> void:
	if dir.y > 0.5 and grip.y > w.height() - 1.0: # only from the highest row
		_pull_over()
		return
	var to := w.leap_to(grip, dir)
	if to == Vector2.INF:
		avatar.kick(1.6)
		Sfx.play("bump", 1.1, -4.0, global_position)
		return
	_leap = [grip, to, 0.0, 0.30 + grip.distance_to(to) * 0.07]
	avatar.kick(2.8)
	avatar.again("climb_r" if to.x > grip.x else "climb_l", 0.05, 1.5)
	Sfx.speak("jump_", who, 1.05, -2.0, global_position)
	Sfx.play("leap", 1.0, 0.0, global_position)


func _pull_over() -> void:
	_over = 0.0
	avatar.again("mantle", 0.08, avatar.anim.get_animation("mantle").length / 0.62)
	Sfx.speak("heave_", who, 1.0, 0.0, global_position)
	Sfx.play("cloth", 1.0, 0.0, global_position)


## An arm reaches out for every half metre, left and right in turn, as fast as the
## explorer really moves. Standing still it hangs.
func _animate_climb(delta: float) -> void:
	avatar.rotation.y = lerp_angle(avatar.rotation.y, facing, 1.0 - exp(-16.0 * delta))
	avatar.lean(clampf(-_swing.x * 0.05, -0.14, 0.14), delta)
	avatar.hold_gear(false)
	if not local:
		var g := _swing
		_swing = Vector2(_net_vel.x, _net_vel.y)
		_reached += g.length() * delta
	if _over >= 0.0 or not _leap.is_empty():
		return
	var pace := _swing.length()
	if pace > 0.35:
		if _reached > 0.46 or not avatar.current() in ["climb_l", "climb_r"]:
			_reached = 0.0
			_arm = not _arm
			var clip := "climb_r" if _arm else "climb_l"
			var time := 0.46 / maxf(pace, 0.9)
			avatar.again(clip, 0.10, clampf(avatar.anim.get_animation(clip).length / time, 0.7, 2.4))
			Sfx.play("grip_stone", randf_range(0.92, 1.12), -5.0, global_position)
			if randf() < 0.3:
				Fx.dust(level, global_position + Vector3(0.3 if _arm else -0.3, 1.3, -0.2), 3)
	elif avatar.current() != "hang" and not avatar.anim.is_playing() or pace < 0.1 and avatar.current() != "hang":
		avatar.play("hang", 0.2)


## Explorers don't walk through each other: whoever comes too close slides aside.
## Soft, and only on this phone's own explorer, so a slow Wi-Fi never blocks anyone.
func _make_room(delta: float) -> void:
	if level == null or platform_id != "" or holding != "":
		return
	for w: String in level.others(who):
		var f: Player = level.players.get(w)
		if f == null or f.mount or f.seated() or f.platform_id != "":
			continue
		var d := global_position - f.global_position
		if absf(d.y) > 1.3:
			continue
		var gap := Vector2(d.x, d.z)
		if gap.length() < ROOM:
			var away := gap.normalized() if gap.length() > 0.02 else Vector2(1.0 if level.crew().find(who) < level.crew().find(w) else -1.0, 0)
			var push := away * (ROOM - gap.length()) * 22.0 * delta * 6.0
			velocity.x += push.x
			velocity.z += push.y


func _simulate(delta: float) -> void:
	var on_floor := is_on_floor()
	_coyote = 0.0 if _slid != Vector3.ZERO else (0.11 if on_floor else _coyote - delta)
	_buffer -= delta
	var stuck := frozen or holding != "" or aim_on or tool_on or down or hurt_left > 1.35
	var speed := CARRY_SPEED if carrying != "" else SPEED
	var want := Vector3.ZERO
	if not stuck:
		want = Vector3(move.x, 0, move.y) * speed
		if _glide_left > 0.0 and move.length() < 0.2:
			want = _glide
		var b: Boss = level.boss()
		if b:
			want += b.tug(who)
	_glide_left -= delta
	if _slip != Vector3.ZERO:
		want = _slip * 3.4
	var flat := Vector3(velocity.x, 0, velocity.z)
	flat = flat.move_toward(want, (48.0 if on_floor else 24.0) * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	velocity.y -= GRAVITY * delta * (1.0 if jump_held or velocity.y <= 0.0 else 1.9)
	velocity.y = maxf(velocity.y, -26.0)
	if _buffer > 0.0 and _coyote > 0.0 and not stuck and _slid == Vector3.ZERO:
		velocity.y = CARRY_JUMP if carrying != "" else JUMP
		_coyote = 0.0
		_buffer = 0.0
		avatar.kick(3.2)
		Sfx.speak("jump_", who, 1.0, 0.0, global_position)
		Sfx.play("step_" + ground_kind(), 0.9, 1.0, global_position)
		Sfx.play("leap", randf_range(0.94, 1.08), 0.0, global_position)
		Fx.dust(level, global_position, 7)
	_make_room(delta)
	if _cling_wait <= 0.0 and carrying == "" and not stuck and (want.z < -2.0 or not on_floor and velocity.y < 6.0 and want.z < -0.5):
		for w: FreeWall in level.free_walls():
			var uv := w.grab(who, global_position)
			if uv != Vector2.INF:
				level.hold_wall(who, w, uv)
				return
	if want.length() > 0.3:
		facing = lerp_angle(facing, atan2(want.x, want.z), 1.0 - exp(-14.0 * delta))
	move_and_slide()
	if platform_id == "":
		_let_loose()
	platform_id = ""
	if is_on_floor() and level:
		for i in get_slide_collision_count():
			var hit := get_slide_collision(i)
			for j in hit.get_collision_count(): # who leans against something at the same time still stands on it
				var c := hit.get_collider(j)
				if c is Node and c.has_meta("platform") and (j == 0 or hit.get_normal(j).y > 0.7):
					platform_id = c.get_meta("platform")
	if platform_id == "" and level:
		platform_id = level.basket_at(global_position)
	_slip = _slips() if is_on_floor() and platform_id == "" and not down and _firm <= 0.0 else Vector3.ZERO
	_firm -= delta
	if is_on_floor() and _slip == Vector3.ZERO and _firm <= 0.0 and level and not level.over_floor(global_position):
		_foot = global_position
	if _slip != Vector3.ZERO:
		_slid = _slip
		_slip_time += delta
		if global_position.distance_to(_slip_at) > 0.25:
			_slip_at = global_position
			_slip_time = 0.0
		elif _slip_time > 0.5:
			_slip = Vector3.ZERO
			_slid = Vector3.ZERO
			_slip_time = 0.0
			_firm = 1.5
	elif _slid != Vector3.ZERO and (platform_id != "" or level == null or not level.over_floor(global_position) or is_on_floor()):
		_slid = Vector3.ZERO
	_carried = _carried or platform_id != ""
	if level and is_on_floor() and level.terrain.height(global_position.x, global_position.z) <= maxf(level.terrain.water_y, Terrain.FLOOR_Y): # on a bridge or a stepping stone
		_carried = true
	if level:
		_safe_wait -= delta
		if _safe_wait <= 0.0 and is_on_floor() and platform_id == "" and level.terrain.is_safe(global_position) and level.on_way(global_position):
			var here := global_position
			if _carried and not wedged(): # from now on this side counts
				safe_point = here
				_safe_next = here
				_carried = false
			elif not _carried and here.distance_to(_safe_next) > 0.5:
				safe_point = _safe_next
				_safe_next = here
			_safe_wait = 0.25
		if global_position.y < level.fall_y(global_position):
			fell.emit(who)


## The way down from the top of a sign, a button or a machine, see Level._slippery. Zero on everything one may stand on.
func _slips() -> Vector3:
	var on: Node3D = null
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		for j in hit.get_collision_count():
			if hit.get_normal(j).y > 0.7:
				var c := hit.get_collider(j) as Node
				if c == null or not c.has_meta("slip"):
					return Vector3.ZERO
				on = hit.get_collider_shape(j) as Node3D
	if level == null or not level.over_floor(global_position):
		return Vector3.ZERO
	if on == null: # just over the edge nothing is reported any more, but they are still held to it
		return _slid
	var away := (global_position - on.global_position) * Vector3(1, 0, 1)
	var home := (_foot - global_position) * Vector3(1, 0, 1) if _foot != Vector3.INF else Vector3.ZERO
	if home.length() > 0.3 and home.length() < 6.0:
		away = home
	if _slid != Vector3.ZERO and away.dot(_slid) > 0.0: # it goes on the way it has begun
		away = _slid
	var first := away.normalized() if away.length() > 0.08 else -Vector3(sin(facing), 0, cos(facing))
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.0]:
		var d := first.rotated(Vector3.UP, turn * PI * 0.5)
		if not test_move(global_transform.translated(Vector3(0, 0.06, 0)), d * 0.9):
			return d
	return first


## Exactly at the edge of a pillar the physics sometimes hold somebody fast: no way leads on or back. It still has all
## its speed then and touches no wall, as far as the physics know. Two centimetres to the side, and it goes on.
func _let_loose() -> void:
	var v := Vector3(velocity.x, 0, velocity.z)
	_held_fast = _held_fast + 1 if v.length() > 1.0 and not is_on_wall() and get_position_delta().length() < 0.0005 else 0
	if _held_fast > 2:
		_held_fast = 0
		_aside = -_aside
		global_position += v.normalized().rotated(Vector3.UP, PI * 0.5) * 0.02 * _aside - v.normalized() * 0.01


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _state(p: Vector3, v: Vector3, yaw: float, plat: String, on_floor: bool) -> void:
	if local or not is_inside_tree() or not level.started or multiplayer.get_remote_sender_id() != level.peer_of(who): # what is still on its way from the last game does not count
		return
	Net.hear_friend(multiplayer.get_remote_sender_id())
	_net_pos = p
	_net_vel = v
	facing = yaw
	platform_id = plat
	_net_floor = on_floor
	_net_age = 0.0
	if not _net_seen:
		_net_seen = true
		var base: Node3D = level.platform_node(plat)
		global_position = base.to_global(p) if base else p
		reset_physics_interpolation()


func _follow(delta: float) -> void:
	if not _net_seen:
		return
	var base: Node3D = level.platform_node(platform_id)
	var target := base.to_global(_net_pos) if base else _net_pos
	_net_age += delta
	if _net_age > 0.3: # no news: stand still instead of gliding away
		_net_vel = Vector3.ZERO
	elif base == null and _net_floor and level.terrain.is_safe(_net_pos) and level.on_way(_net_pos):
		safe_point = _net_pos
	if base == null:
		_net_pos += Vector3(_net_vel.x, 0, _net_vel.z) * delta * 0.8 # predict between packets
	velocity = _net_vel
	if global_position.distance_to(target) > 4.0:
		global_position = target
		reset_physics_interpolation()
	else:
		global_position = global_position.lerp(target, 1.0 - exp(-16.0 * delta))


## What the feet touch, for the right footstep.
func ground_kind() -> String:
	if level == null:
		return "wood"
	if platform_id != "":
		var on: Node = level.platform_node(platform_id)
		return on.get_meta("kind", "wood") if on else "wood"
	if mount:
		return mount.step_kind()
	var c: Array = level.terrain.cols.get(Vector2i(floori(global_position.x), floori(global_position.z)), [])
	if c.is_empty(): # a bridge has no ground below it
		return "wood" if level is Creek else "stone"
	return {"grass": "grass", "moss": "grass", "wood": "wood", "sand": "sand", "snow": "snow", "ice": "ice", "frost": "ice", "brass": "metal", "plank": "wood", "bark": "wood", "leaf": "grass", "ruin": "stone"}.get(c[1], "stone")


func grounded() -> bool:
	return seated() or (is_on_floor() if local else _net_floor)


func _animate_wall(delta: float) -> void:
	avatar.rotation.y = lerp_angle(avatar.rotation.y, facing, 1.0 - exp(-16.0 * delta))
	avatar.lean(0.0, delta)
	_was_air = false
	_air_time = 0.0
	_act_left -= delta
	gear_out -= delta
	var a: Array = mount.pose(who) # clip, speed, tool stays up
	avatar.hold_gear(gear_out > 0.0 or a[2])
	if _act_left > 0.0 and not mount.moving(who):
		return
	_act_left = 0.0
	if a[0] in Avatar.LOOPS:
		avatar.play(a[0], 0.12, a[1])


## A foot came down in the walk or run clip.
func _footstep() -> void:
	if not grounded() and mount == null:
		return
	var v := Vector2(velocity.x, velocity.z).length()
	var run := avatar.current() == "run"
	var quiet := 0.0 if local else -4.0
	if mount == null and v < 0.3 and platform_id == "":
		return
	Sfx.play("step_" + ground_kind(), randf_range(0.94, 1.07) * (0.94 if run else 1.04) * (1.0 if who == "orange" else 1.08), quiet + (0.0 if run else -5.0), global_position)
	if run or carrying != "":
		Sfx.play("cloth", randf_range(0.9, 1.1), quiet - (2.0 if carrying == "" else 0.0), global_position)
	if carrying != "":
		Sfx.play("load", randf_range(0.92, 1.08), quiet, global_position)
	if run:
		Fx.dust(level, global_position - Vector3(velocity.x, 0, velocity.z).normalized() * 0.2, 3)


func _animate(delta: float) -> void:
	if aim_on:
		_animate_aim(delta)
		return
	if tool_on:
		_animate_keep(delta)
		return
	for q: String in ["yaw", "pitch", "twist"]:
		avatar.head.set(q, lerpf(avatar.head.get(q), 0.0, 1.0 - exp(-12.0 * delta)))
	var ground := grounded()
	var hv := Vector2(velocity.x, velocity.z)
	if local and platform_id != "":
		hv = move * SPEED if holding == "" and not frozen else Vector2.ZERO
	var v := hv.length()
	var old := avatar.rotation.y
	avatar.rotation.y = lerp_angle(old, facing, 1.0 - exp(-18.0 * delta))
	var turn := angle_difference(old, avatar.rotation.y) / delta
	avatar.lean(clampf(-turn * 0.035, -0.22, 0.22) * clampf(v / SPEED, 0.0, 1.0), delta)
	if ground and _was_air and _air_time > 0.12:
		avatar.kick(-3.4 - minf(_air_time, 0.8) * 3.0)
		_land_lock = 0.16
		Fx.dust(level, global_position, 12)
		Fx.ring(level, global_position + Vector3(0, 0.05, 0), Color(1, 1, 0.9, 0.7), 1.3, 0.3)
		var hard := minf(_air_time, 0.8)
		Sfx.play("land", 1.12 - hard * 0.3, -9.0 + hard * 12.0, global_position)
		Sfx.play("step_" + ground_kind(), 0.82, 1.0 + hard * 4.0, global_position)
		if hard > 0.55:
			Sfx.play("cloth", 0.8, 1.0, global_position)
	_air_time = 0.0 if ground else _air_time + delta
	_was_air = not ground
	_land_lock -= delta
	_emote_left -= delta
	if v > 0.6 or not ground:
		_emote_left = 0.0
	_act_left -= delta
	gear_out -= delta
	if v > 0.6 or not ground or holding != "" or carrying != "":
		_act_left = 0.0
	avatar.hold_gear(gear_out > 0.0 and carrying == "" and holding == "")
	if down: # sits on the ground
		avatar.play("land", 0.15)
		if avatar.current() == "land" and avatar.anim.current_animation_position > avatar.anim.current_animation_length * 0.32:
			avatar.anim.speed_scale = 0.0
		return
	if _act_left > 0.0:
		return
	if holding != "":
		avatar.play("hold", 0.12)
	elif _emote_left > 0.0:
		avatar.play(emote, 0.2)
	elif not ground and carrying == "" and _air_time > 0.05:
		avatar.play("jump" if velocity.y > 0.5 else "fall", 0.10 if velocity.y > 0.5 else 0.22, 1.2)
	elif carrying != "":
		avatar.play("carry_walk" if v > 0.4 else "carry_idle", 0.15, maxf(v / 2.0, 1.0))
	elif v > 2.6:
		avatar.play("run", 0.14, v / 4.4)
	elif v > 0.35:
		avatar.play("walk", 0.14, v / 1.5)
	elif _land_lock > 0.0:
		avatar.play("land", 0.05)
	else:
		avatar.play("idle", 0.22)
