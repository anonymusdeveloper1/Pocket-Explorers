class_name MailRail
extends Slot
## The mail railway in front of Captain Puff: a cart, points and three ramps over the edge of the
## island. A parcel in the cart rides up the ramp that is set and flies on to the place behind it.
## Dots show the whole way, up the ramp and through the air. The boss says when the cart may go
## and what the parcel meets.
## state: n trips so far; run 0 waits, 1 on its way, 2 rolls back; from: when that began; held:
## seconds it had to wait since; stop: since when it stands still, or -1; up: seconds to the points;
## track: the one it took, -1 as long as the wheel still counts; far: metres from where it rolls back.

const MID := 111.5
const STOP := Vector3(MID, 1.0, 3.9) ## where the cart waits
const KNOT := Vector3(MID, 1.0, 1.5) ## the points
const ANGLE := [-40.0, 0.0, 40.0] ## the tracks, degrees to the right of straight on
const FOOT := 2.7 ## metres from the points to the foot of a ramp
const TIP := 4.8 ## and to its end
const HIGH := 0.9 ## how high a ramp is
const CLIMB := 1.05 ## seconds from the points to the end of a ramp
const FLY := 0.66 ## and through the air to the bell
const BACK := 1.9 ## all the way back
const FULL := 7.2 ## metres from the station to the end of a ramp
const TURNING := 0.30 ## seconds the points need from one track to the next; then they lock
const REACH := 8.0 ## metres from the points to the bell
const BELL := 2.15 ## height of the bell when it hangs low
const FALL := 16.0 ## how fast a flying parcel falls
const SEAT := 0.44 ## height of the floor of the cart
const HALF := 0.4 ## half a parcel
const LATE := 0.15 ## so long after the points the wheel still counts, twice as long if they are just moving
const CLOUD := -1.0 ## top of the clouds: what falls there bounces back
const FENCE := -0.85 ## explorers stay on this side
const DOTS := 14
const STEP := 0.92 ## metres between two dots
const STEEL := Color(0.74, 0.75, 0.84)

var boss: CaptainPuff
var _cart := AnimatableBody3D.new()
var _seen := Transform3D() ## where the cart is drawn
var _points := Node3D.new()
var _turned := 0.0
var _dots := MultiMeshInstance3D.new()
var _mat := StandardMaterial3D.new()
var _ways: Array = [] ## the dots of each track
var _ran := 0.0
var _lamps: Array = [] ## along each ramp: [dark, burning]
var _bars: Array[Node3D] = [] ## one closes each gap in the fence until the cart comes
var _frame: MeshInstance3D ## the outline of a parcel in the empty cart: here it belongs
var _was_set := -1 ## host: where the wheel pointed last
var _set_at := -9.0 ## host: since when
var _heard := -1 ## the trip whose rattling up the ramp has been heard


static func first() -> Dictionary:
	return {"n": 0, "run": 0, "from": 0.0, "held": 0.0, "stop": -1.0, "up": 1.5, "track": -1, "far": FULL}


# --- Where everything is -------------------------------------------------------------------------

static func way(track: int) -> Vector3:
	var a := deg_to_rad(ANGLE[track])
	return Vector3(sin(a), 0, -cos(a))


## Where his bell hangs when he is behind this track.
static func aim(track: int) -> Vector3: return KNOT + way(track) * REACH + Vector3(0, BELL - KNOT.y, 0)


## A place on the rails, q metres from the station. The cart looks along -z.
static func on_rail(track: int, q: float) -> Transform3D:
	var before := STOP.z - KNOT.z
	if q <= before:
		return Transform3D(Basis(), STOP - Vector3(0, 0, q))
	var r := q - before
	var u := clampf((r - FOOT) / (TIP - FOOT), 0.0, 1.0)
	var yaw := -deg_to_rad(ANGLE[track]) * smoothstep(0.0, 0.8, r)
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, atan2(2.0 * HIGH * u, TIP - FOOT)), KNOT + way(track) * r + Vector3(0, HIGH * u * u, 0))


## The middle of the parcel, t seconds after it has left the ramp: up a little, onto the bell, and
## past it down to the clouds.
static func flight(track: int, t: float) -> Vector3:
	var y0 := KNOT.y + HIGH + SEAT + HALF
	var v := (BELL - y0) / FLY + 0.5 * FALL * FLY
	return KNOT + way(track) * (TIP + (REACH - TIP) / FLY * t) + Vector3(0, y0 - KNOT.y + v * t - 0.5 * FALL * t * t, 0)


## Metres it has rolled after t seconds: slowly to the points, then faster and faster.
static func metres(t: float, up: float) -> float:
	var before := STOP.z - KNOT.z
	if t < up:
		return before * t * t / (up * up)
	var v := 2.0 * before / up
	var s := minf(t - up, CLIMB)
	return before + v * s + (TIP - v * CLIMB) / (CLIMB * CLIMB) * s * s


## Is this place on the rails or beside them, closer than `room`?
static func beside(p: Vector3, room: float) -> bool:
	if p.z > FENCE - 0.6 and p.z < STOP.z + 0.98 and Vector2(p.x - MID, 0).length() < room and p.z > KNOT.z:
		return true
	for i in 3:
		var a := KNOT + way(i) * 4.0
		var c := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(KNOT.x, KNOT.z), Vector2(a.x, a.z))
		if c.distance_to(Vector2(p.x, p.z)) < room:
			return true
	return false


## Does somebody who stands here stop the cart? Whoever leans against its side in the station does not:
## it passes there without touching. Near the points it swings out.
static func blocks(p: Vector3) -> bool: return beside(p, wide(p))
static func wide(p: Vector3) -> float: return 0.86 if p.z > 2.5 else 0.95


# --- State ---------------------------------------------------------------------------------------

func parcel() -> Part: return level.parts.pf_parcel
func held() -> String: return "pf_parcel" if parcel().state.at == "scale" else ""
func room() -> bool: return state.run == 0 and held() == ""
func loaded() -> bool: return held() != ""
func rolling() -> bool: return state.run == 1
## Seconds it has been rolling.
func rolled() -> float: return (float(state.stop) if state.stop >= 0.0 else level.clock) - float(state.from) - float(state.held)
## Seconds from SEND until the parcel is at the bell.
func trip(up: float) -> float: return up + CLIMB + FLY
## The track the wheel points at.
func set_() -> int: return (level.parts.pf_wheel as CaptainPuff.Wheel).track()
## The track the cart takes, or will take if nobody turns the wheel any more.
func track() -> int: return state.track if state.run > 0 and state.track >= 0 else set_()


func cart_at() -> Transform3D:
	match int(state.run):
		1:
			return on_rail(track(), metres(rolled(), state.up))
		2:
			return on_rail(track(), float(state.far) * (1.0 - smoothstep(0.0, 1.0, rolled() / way_back())))
	return on_rail(1, 0.0)


func way_back() -> float: return BACK * lerpf(0.45, 1.0, clampf(float(state.far) / FULL, 0.0, 1.0))


func seat(_w: String) -> Vector3: return _seen * Vector3(0, SEAT, 0)
func seat_at() -> Transform3D: return _seen * Transform3D(Basis(), Vector3(0, SEAT, 0))


## Is an explorer in front of the cart? Whoever stands behind the station is not.
func in_way() -> bool:
	var at := cart_at()
	var ahead := -1.0 if state.run == 1 else 1.0
	var fast := 0.35 if state.run == 1 and rolled() < float(state.up) else 0.8
	for who: String in level.players:
		var p := boss.place_of(who)
		var q := at.affine_inverse() * p
		if blocks(p) and absf(q.x) < wide(p) and q.z * ahead > -0.1 and q.z * ahead < 1.15 + fast + (0.4 if state.stop >= 0.0 else 0.0) and (state.run == 1 or p.z < STOP.z + 0.98): # it goes on only with a little more room than it stops at
			return true
	return false


## Does nobody stand on the rails?
func rails_free() -> bool:
	return not level.players.keys().any(func(w): return blocks(boss.place_of(w)))


# --- Host ----------------------------------------------------------------------------------------

func send(up: float) -> void:
	level.set_state(id, {"n": int(state.n) + 1, "run": 1, "from": level.clock, "held": 0.0, "stop": -1.0, "up": up, "track": -1})


func _physics_process(_delta: float) -> void:
	_cart.global_transform = Transform3D(Basis(Vector3.UP, _seen.basis.get_euler().y), _seen.origin)
	if not level.is_host() or not level.started:
		return
	if set_() != _was_set:
		_was_set = set_()
		_set_at = level.clock
	if state.run == 0:
		return
	var no := in_way()
	if no != (state.stop >= 0.0):
		level.set_state(id, {"stop": level.clock} if no else {"stop": -1.0, "held": float(state.held) + level.clock - float(state.stop)})
	if state.stop >= 0.0:
		return
	var t := rolled()
	if state.run == 2:
		if t >= way_back():
			level.set_state(id, {"run": 0, "track": -1, "far": FULL})
		return
	if state.track < 0 and t >= float(state.up) + LATE:
		if level.clock - _set_at >= TURNING - 0.02:
			level.set_state(id, {"track": set_()})
		elif t >= float(state.up) + LATE * 2.0: # still between two tracks: it can't get over them
			level.set_state(id, {"run": 2, "from": level.clock, "held": 0.0, "stop": -1.0, "track": set_(), "far": metres(t, state.up)})
			boss.bumped()
			return
	if t >= float(state.up) + CLIMB:
		var i := track()
		if loaded():
			level.set_state("pf_parcel", {"at": "shot", "on": "", "by": "", "track": i, "t0": level.clock, "pos": flight(i, 0.0)})
		level.set_state(id, {"run": 2, "from": level.clock, "held": 0.0, "stop": -1.0, "track": i, "far": FULL})


# --- What everybody sees -------------------------------------------------------------------------

func apply(old: Dictionary, instant: bool) -> void:
	if instant:
		_seen = cart_at()
		_turned = ANGLE[set_()] if level.parts.has("pf_wheel") else 0.0
		return
	if state.run != old.get("run", 0):
		match int(state.run):
			1:
				Sfx.play("cart", 1.0, 5.0, STOP)
				Fx.dust(level, STOP + Vector3(0, 0, 0.7), 10)
				_mat.albedo_color = Color.WHITE
			2:
				var at := on_rail(track(), float(state.far)).origin + Vector3(0, 0.6, 0)
				if float(state.far) < FULL: # it bumps against the points
					Sfx.play("clang", 0.8, 6.0, at)
					Sfx.play("bonk", 0.7, 0.0, at)
				else:
					Sfx.play("clang", 1.15, 4.0, at)
					Sfx.play("whoosh", 1.25, 5.0, at)
				StormFx.burst(level, at, [Color(2.0, 1.6, 0.7), Color(1.8, 1.8, 1.9)], 12, 1.6, 0.12)
				level.shake(0.10)
			0:
				Sfx.play("thunk", 1.0, -2.0, STOP)
	if state.stop >= 0.0 and old.get("stop", -1.0) < 0.0:
		Sfx.play("lever_off", 1.5, 2.0, _seen.origin)
		Fx.sparkle(level, _seen.origin + Vector3(0, 0.15, 0), Color(1.0, 0.85, 0.5), 10)


func _process(delta: float) -> void:
	var to := cart_at()
	if _seen.origin.distance_to(to.origin) > 1.4 or state.run == 0 and _seen.origin.distance_to(to.origin) < 0.02:
		_seen = to
	else: # when the wheel is turned at the last moment it slips over quickly instead of jumping
		var k := 1.0 - exp(-26.0 * delta)
		_seen = Transform3D(Basis(_seen.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), k)), _seen.origin.lerp(to.origin, k)) if state.run == 1 and rolled() > float(state.up) else to
	(_cart.get_child(0) as Node3D).global_transform = _seen
	if state.run == 1 and _heard != int(state.n) and rolled() > float(state.up) - 0.05:
		_heard = state.n
		if rolled() < float(state.up) + 0.3: # not for whoever joins later
			Sfx.play("cart_fly", 1.0, 7.0, on_rail(track(), 5.0).origin)
	var on := track()
	_turned = move_toward(_turned, ANGLE[on], delta * ANGLE[2] / TURNING)
	_points.rotation.y = -deg_to_rad(_turned)
	var open: bool = boss.fighting() and state.run != 2 and boss.state.mode in ["play", "laugh", "hit"]
	for i in 3:
		(_lamps[i][1] as Node3D).visible = open and i == on or boss.state.mode == "home" and int(boss._t * 6.0) % 3 == i or boss.state.mode == "asleep" # in the end all of them burn
	for i in 3: # the bar goes up when the cart comes, and down when it is back at the points
		var up: bool = i == on and (state.run == 1 and rolled() > float(state.up) - 0.45 or state.run == 2 and rolled() < way_back() * 0.62)
		var was := _bars[i].rotation.z
		_bars[i].rotation.z = move_toward(was, -1.35 if up else 0.0, delta * (5.5 if up else 2.6))
		if was < 0.0 and _bars[i].rotation.z == 0.0:
			Sfx.play("thunk", 1.35, -7.0, _bars[i].global_position)
	_frame.visible = open and state.run == 0 and parcel().state.at in ["ground", "pad", "held"]
	if _frame.visible:
		_frame.global_transform = seat_at() * Transform3D(Basis(), Vector3(0, 0.05 + 0.05 * sin(Time.get_ticks_msec() * 0.006), 0))
	_dots.visible = open and boss.state.mode != "hit"
	if _dots.visible:
		_draw_way(on, delta)


## The dots run along the way of the parcel. They end at him if he is there, and are golden when it
## would ring the bell.
func _draw_way(on: int, delta: float) -> void:
	_ran = fmod(_ran + delta * (2.2 if state.run == 1 else 1.3), 1.0)
	var row: PackedVector3Array = _ways[on]
	var there := boss.settled() == on
	var gold := there and not boss.big()
	_mat.albedo_color = _mat.albedo_color.lerp(Color(1.0, 0.80, 0.16) if gold else Color(0.86, 0.95, 1.0), 1.0 - exp(-10.0 * delta))
	var last := DOTS as float
	if there:
		last = 0.0
		while last < DOTS - 1 and not boss.touches(row[int(last)] if last < row.size() else row[-1], 0.0):
			last += 1.0
	var pulse := 1.0 + (0.22 * sin(Time.get_ticks_msec() * 0.012) if gold else 0.0)
	for i in DOTS:
		var u := i + _ran
		var k := int(u)
		var size := 0.0
		var at := Vector3.ZERO
		if k + 1 < row.size() and u < last + 0.4:
			at = row[k].lerp(row[k + 1], u - k)
			size = minf(u * 0.8, 1.0) * clampf((last + 0.4 - u) * 0.9, 0.0, 1.0) * pulse
			if not there: # it goes on into the open air
				size *= clampf((row.size() - 1.0 - u) * 0.16, 0.0, 1.0)
		_dots.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * maxf(size, 0.001)), at))


# --- Building ------------------------------------------------------------------------------------

func _ready() -> void:
	reach = 0.0
	_build_rails()
	_build_cart()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.disable_fog = true
	_mat.albedo_color = Color.WHITE
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.27
	cube.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cube
	mm.instance_count = DOTS
	_dots.multimesh = mm
	_dots.top_level = true
	_dots.custom_aabb = AABB(KNOT - Vector3(9, 4, 13), Vector3(18, 12, 16))
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dots.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_dots)
	_dots.global_transform = Transform3D()
	for i in 3:
		_ways.append(_line(i))


## Points on the way of a parcel, all the same distance from each other.
static func _line(track: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var was := Vector3.INF
	var gone := STEP
	for n in 900:
		var q := n * 0.02
		var at := on_rail(track, STOP.z - KNOT.z + 0.55 + q).origin + Vector3(0, 0.32, 0) if q < TIP - 0.55 else flight(track, (q - TIP + 0.55) / ((REACH - TIP) / FLY)) - Vector3(0, 0.15, 0)
		if was != Vector3.INF:
			gone += at.distance_to(was)
		was = at
		if gone >= STEP:
			gone -= STEP
			out.append(at)
		if out.size() > DOTS or at.y < 0.2:
			break
	return out


func _build_rails() -> void:
	var piece := Vox.mesh([[Vector3(0, 0.05, 0), Vector3(1.16, 0.10, 0.22), Props.WOOD_D], [Vector3(-0.38, 0.13, 0), Vector3(0.11, 0.10, 0.46), STEEL], [Vector3(0.38, 0.13, 0), Vector3(0.11, 0.10, 0.46), STEEL]], 0.015)
	var all: Array = []
	var q := -0.75
	while q < 1.5: # up to the points
		all.append(Transform3D(Basis(), STOP - Vector3(0, 0, q) - position))
		q += 0.45
	for i in 3:
		var r := 0.98
		while r < TIP:
			var t := on_rail(i, STOP.z - KNOT.z + r)
			all.append(Transform3D(t.basis, t.origin - position))
			r += 0.44
	Props.scatter(self, piece, all)
	# the points: a plate that turns
	_points.position = KNOT - position
	_points.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_points)
	add_child(_at(KNOT, Vox.node([[Vector3(0, 0.005, 0), Vector3(1.9, 0.06, 1.3), Props.GREY_D], [Vector3(0, 0.005, 0), Vector3(1.3, 0.06, 1.9), Props.GREY_D]], 0.01))) # lower than a red ring lies
	var b := [[Vector3(0, 0.065, 0), Vector3(1.24, 0.07, 1.62), Props.GOLD.darkened(0.10)]]
	for z: float in [-0.55, 0.0, 0.55]:
		b.append([Vector3(0, 0.10, z), Vector3(1.10, 0.06, 0.20), Props.WOOD_D])
	for x: float in [-0.38, 0.38]:
		b.append([Vector3(x, 0.15, 0), Vector3(0.12, 0.10, 1.66), STEEL.lightened(0.2)])
	_points.add_child(Vox.node(b, 0.015))
	# the ramps, on wooden legs that reach down beside the island
	for i in 3:
		b = []
		var steps := 6
		for k in steps:
			var u := (k + 0.5) / steps
			var r := lerpf(FOOT, TIP, u)
			var y := HIGH * u * u
			for x: float in [-0.52, 0.52]:
				b.append([Vector3(x, (y - 0.06) * 0.5, -r), Vector3(0.18, maxf(y - 0.06, 0.06), (TIP - FOOT) / steps + 0.02), Props.WOOD.darkened(0.06 * (k % 2))])
			if k % 2:
				b.append([Vector3(0, maxf(y - 0.20, 0.03), -r), Vector3(1.0, 0.12, 0.14), Props.WOOD_D])
		for x: float in [-0.52, 0.52]:
			b.append([Vector3(x, HIGH * 0.5 - 1.5, -TIP + 0.12), Vector3(0.24, HIGH + 3.0, 0.24), Props.WOOD_D])
			b.append([Vector3(x * 1.45, HIGH + 0.16, -TIP + 0.10), Vector3(0.30, 0.62, 0.34), Props.GREY_D]) # what stops the cart
			b.append([Vector3(x * 1.45, HIGH + 0.24, -TIP + 0.32), Vector3(0.24, 0.24, 0.14), Props.GOLD])
		b.append([Vector3(0, -0.5, -TIP + 0.12), Vector3(1.2, 0.18, 0.18), Props.WOOD_D])
		var n := Vox.node(b, 0.025)
		n.position = KNOT - position
		n.rotation.y = -deg_to_rad(ANGLE[i])
		add_child(n)
	_build_lights()


## Small lamps along the ramps: those of the track that is set burn. Between the posts of the fence
## a bar closes every track, so nobody walks out there.
func _build_lights() -> void:
	var x0 := tan(deg_to_rad(ANGLE[2])) * (KNOT.z - FENCE)
	var b := []
	for x: float in [-1.5, -0.5, 0.5, 1.5]:
		b.append([Vector3(x * x0, 0.48, 0), Vector3(0.26, 0.96, 0.26), Props.GREY_D])
		b.append([Vector3(x * x0, 1.00, 0), Vector3(0.36, 0.14, 0.36), Props.GOLD])
	add_child(_at(Vector3(MID, 1.0, FENCE), Vox.node(b, 0.03)))
	for i in 3:
		b = [[Vector3(0.16, 0, 0), Vector3(0.34, 0.24, 0.22), Props.GREY]]
		for k in 5: # blue and white, never red
			b.append([Vector3(0.42 + k * 0.28, 0, 0), Vector3(0.28, 0.16, 0.14), Color(0.96, 0.97, 1.0) if k % 2 else Color(0.16, 0.42, 0.88)])
		var bar := _at(Vector3(MID + (i - 1.5) * x0 + 0.06, 1.72, FENCE), Vox.node(b, 0.02))
		bar.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(bar)
		_bars.append(bar)
		var pair := []
		for on: bool in [false, true]:
			b = []
			for k in 4:
				var r := FOOT + 0.35 + k * 0.52
				var u := clampf((r - FOOT) / (TIP - FOOT), 0.0, 1.0)
				for x: float in [-0.70, 0.70]:
					b.append([Vector3(x, HIGH * u * u + 0.26, -r), Vector3(0.20, 0.20, 0.20), Color(1.0, 0.84, 0.36) if on else Color(0.26, 0.26, 0.36), on])
					if not on:
						b.append([Vector3(x, HIGH * u * u + 0.10, -r), Vector3(0.14, 0.16, 0.14), Props.GREY_D])
			for x: float in [-0.70, 0.70]:
				for r: float in [1.25, 1.75, 2.25]: # flat in the floor where explorers walk
					b.append([Vector3(x, 0.045, -r), Vector3(0.22, 0.09, 0.22), Color(1.0, 0.84, 0.36) if on else Color(0.26, 0.26, 0.36), on])
			var n := _at(KNOT, Vox.node(b, 0.015))
			n.rotation.y = -deg_to_rad(ANGLE[i])
			if on:
				n.visible = false
				n.scale = Vector3(1.0, 1.002, 1.0)
			add_child(n)
			pair.append(n)
		_lamps.append(pair)


func _build_cart() -> void:
	_cart.sync_to_physics = false
	_cart.collision_layer = Level.BEAST
	_cart.collision_mask = 0
	_cart.top_level = true
	_cart.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var look := Node3D.new()
	look.top_level = true
	look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var b := [[Vector3(0, 0.36, 0), Vector3(1.02, 0.16, 1.28), Props.GOLD], [Vector3(0, 0.25, 0), Vector3(0.70, 0.14, 1.16), Props.GREY_D]]
	for x: float in [-0.48, 0.48]:
		b.append([Vector3(x, 0.52, 0.10), Vector3(0.10, 0.18, 1.06), Props.TEAL])
		for z: float in [-0.40, 0.40]:
			b.append([Vector3(x * 0.80, 0.24, z), Vector3(0.14, 0.34, 0.34), Props.GREY_D.darkened(0.15)])
			b.append([Vector3(x * 0.99, 0.24, z), Vector3(0.06, 0.14, 0.14), Props.GOLD])
	b.append([Vector3(0, 0.62, 0.62), Vector3(1.02, 0.42, 0.10), Props.TEAL])
	b.append([Vector3(0, 0.88, 0.62), Vector3(1.10, 0.10, 0.16), Props.GOLD])
	look.add_child(Vox.node(b, 0.03))
	_cart.add_child(look)
	b = []
	for x: float in [-0.42, 0.42]:
		for z: float in [-0.42, 0.42]:
			b.append([Vector3(x, 0.42, z), Vector3(0.07, 0.90, 0.07), Color.WHITE])
		for y: float in [0.0, 0.84]:
			b.append([Vector3(x, y, 0), Vector3(0.07, 0.07, 0.84), Color.WHITE])
			b.append([Vector3(0, y, x), Vector3(0.84, 0.07, 0.07), Color.WHITE])
	_frame = Vox.node(b, 0.0, CaptainPuff.flat())
	_frame.top_level = true
	_frame.visible = false
	_frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_frame.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_frame)
	var s := BoxShape3D.new() # higher than you see, so nobody rides on it
	s.size = Vector3(1.10, 3.6, 1.36)
	var c := CollisionShape3D.new()
	c.shape = s
	c.position.y = 1.8
	_cart.add_child(c)
	add_child(_cart)
	_seen = on_rail(1, 0.0)
	_cart.global_transform = _seen
	Hum.on(look, "loop_rail", 2.0, 5.0)


func _at(p: Vector3, n: Node3D) -> Node3D:
	n.position = p - position
	return n
