class_name Boss
extends Creature
## What all bosses at the end of a third stage share: modes with a clock, three rounds, a body that
## is solid while it sleeps too, dizzy stars, light on its golden thing, and that golden thing
## flying off to a place of its own in the end.
##
## A boss fills in: `_make` (its rig), `_build` (what else belongs to it), `steps` (host only: one
## match over state.mode), `pose` (what the rig does now), `moments` (what happens at which second),
## `shows` (what changes in every picture), `view` (the camera), `task`, and for the companion and
## the test bot `plan` and `danger`. Everything the two phones need stands in `state`; put every key
## into the first state, because set_state only merges.
## Modes that every boss knows: still (there, but not awake), enter, asleep (beaten, stays there).

const CALM := ["away", "gone", "still", "asleep"]

var title := "" ## its name on the screen
var rig: BossRig
var _t := 0.0 ## seconds in this mode, on every phone
var _cues := {} ## what has already happened in this mode
var _joined := false ## this phone has just come into the middle of a mode
var _was := Vector3.ZERO ## host: one step of the physics ago
var _v := Vector3.ZERO ## host: how fast it moves
var _turn := 0.0
var _dizzy := 0.0
var _snore := 0.8
var _stars: Node3D
var _beam: Node3D
var _prize: Node3D ## the golden thing, once it has come off


func _init() -> void:
	kind = "boss"


func fact(k: String) -> float: return {"hp": 3.0, "speed": 3.0, "near": 5.0, "warn": 1.0, "leap": 6.0, "rest": 1.0, "size": 2.0}[k]
func fighting() -> bool: return not state.mode in CALM
func over() -> bool: return state.mode in ["gone", "asleep"]
func round_() -> int: return clampi(3 - int(state.hp), 0, 2)
func heart() -> Vector3: return spot + Vector3(0, 1.8, 0)
## It gets a bit kinder: every failed try makes warnings and times longer, by a third at most.
func ease_() -> float: return 1.0 + 0.1 * mini(int(state.get("fails", 0)), 3)
func aim_spots(_who: String) -> Array: return []
func struck_by(_who: String, _tool: String, _m: int) -> void: pass


# --- What a boss fills in ------------------------------------------------------------------------

func _make() -> BossRig: return null
func _build() -> void: pass
func steps(_delta: float) -> void: pass
func pose() -> String: return "stand"
func moments() -> void: pass
func shows(_delta: float) -> void: pass
## The mode has changed; `instant` for whoever joins or starts again.
func changed(_old: Dictionary, _instant: bool) -> void: pass
func task(_who: String) -> String: return ""
func hint(_who: String) -> String: return ""
## The camera of this fight: [eye, what it looks at].
func view(_p: Player, x: Vector3) -> Array: return [x + Vector3(0, 7, 13), x + Vector3(0, 2, 0)]
## It is beaten and its eyes are closing already.
func drowsy() -> bool: return false
## In which modes stars turn over its head and light falls on the golden thing.
func helpless() -> bool: return false
## The next small step of an explorer, see BossPlay. `lead`: this one begins when somebody has to.
func plan(_who: String, _lead: bool) -> Array: return ["wait"]
## What is about to hit this explorer: [] or ["go", place] or ["hop"].
func danger(_who: String) -> Array: return []
## What the companion says about it: [] or [sentence, a name so it is said once].
func words(_who: String) -> Array: return []
## Places where somebody could stand or hold on without thinking, for the test: ["hold", id] or
## ["go", place]. None of them may be enough to win.
func parking() -> Array: return []
## Places where explorers have to stand in this fight, for the test of the camera.
func stands() -> Array: return []
## The word on the button at the golden thing, "" when this explorer can't use it now.
func grip_word(_who: String, _id: String) -> String: return ""
func gripped(_who: String, _id: String) -> void: pass
## The tool button in this fight: "aim" (then `aim_spots` and `struck_by` do the rest), "hold" (see
## Player.tool_on and tool_dir), "tap", or "" when it does nothing now. Only on the summits.
func tool_mode(_who: String) -> String: return ""
## The word on that button, "" when a press would do nothing.
func tool_word(_who: String) -> String: return ""
## Host: the tool was tapped.
func tapped(_who: String, _at: Vector3) -> void: pass
## Where the look starts when a tool is raised to aim, INF for its heart.
func look_first(_who: String) -> Vector3: return Vector3.INF
## Does the stick pick a side meanwhile? (Player.tool_dir)
func tool_sides(_who: String) -> bool: return false
## What an explorer looks at while holding the tool up.
func tool_face(_who: String) -> Vector3: return heart()
## Something pulls at this explorer: metres a second, on top of where they walk.
func tug(_who: String) -> Vector3: return Vector3.ZERO
## Something else than an arrow flies from a tool: show it, call `land` when it arrives, return true.
func shoot(_who: String, _from: Vector3, _to: Vector3, _land: Callable) -> bool: return false
## Where the hand has to be: on the floor in front of the golden thing.
func grip_at() -> Vector3:
	var g := rig.gold_at()
	return Vector3(g.x, get_meta("home").y, g.z)


# --- Frame ---------------------------------------------------------------------------------------

func _build_boss() -> void:
	StormFx.prepare()
	rig = _make()
	_body.add_child(rig)
	_stars = Node3D.new()
	for i in 5:
		var s := Vox.node([[Vector3.ZERO, Vector3(0.30, 0.10, 0.10), Color(1.0, 0.84, 0.30), true], [Vector3.ZERO, Vector3(0.10, 0.30, 0.10), Color(1.0, 0.84, 0.30), true], [Vector3.ZERO, Vector3(0.18, 0.18, 0.08), Color(1.0, 0.84, 0.30), true]], 0.0)
		s.position = Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0)) * 0.95
		_stars.add_child(s)
	loose(_stars)
	_beam = Node3D.new()
	for i in 2:
		var r := Props.sun_ray(Vector2(1.5, 7.5), 0.55, Color(1.0, 0.80, 0.34))
		r.position.y = 3.9
		r.rotation = Vector3(0, PI * 0.5 * i, PI) # bright at the golden thing, fading upward
		_beam.add_child(r)
	loose(_beam)
	_was = spot
	_build()
	set_meta("yaw", _to_yaw) # `_build` may turn it
	rig.place(spot, _to_yaw, pose())


## For things that are placed anew in every picture.
func loose(n: Node3D) -> Node3D:
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.visible = false
	add_child(n)
	return n


## A claw, a foot or a head: a ball that goes where this bone goes, so nobody walks into it.
## off: in the axes of the model, in metres of the model
func _bump_bone(bone: String, radius: float, off := Vector3.ZERO) -> void:
	var s := SphereShape3D.new()
	s.radius = radius * rig.size
	_bump(s, Vector3.ZERO)
	var c: CollisionShape3D = _bulk.get_child(-1)
	c.set_meta("bone", bone)
	c.set_meta("off", off)


## Solid as long as it can be seen, also asleep. A shape with the meta "only" just in those modes.
func _physics_process(_delta: float) -> void:
	var jump := _bulk.global_position.distance_to(spot) > 1.2 # set to another place: for this step it must not touch anybody, or they are flung along
	_bulk.global_transform = Transform3D(Basis(Vector3.UP, _turn), spot)
	for n: CollisionShape3D in _bulk.get_children():
		n.disabled = jump or not visible or n.has_meta("only") and not state.mode in n.get_meta("only")
		if n.has_meta("bone") and visible:
			n.global_position = rig.at_bone(n.get_meta("bone"), n.get_meta("off"))


func wake() -> void:
	_v = Vector3.ZERO
	_was = spot
	_enter("enter", {"hp": 3, "fails": 0})


func _enter(mode: String, more := {}) -> void:
	more = more.duplicate()
	more["since"] = level.clock
	super(mode, more)


func host_step(delta: float) -> void:
	_was = spot
	_time += delta
	steps(delta)
	_v = (spot - _was) / delta if _was.distance_to(spot) < 0.4 else Vector3.ZERO # so the other phone can guess ahead
	_goal = spot
	_send -= delta
	if _send <= 0.0 and level.linked():
		_send = 0.05
		_stream.rpc(spot, _to_yaw, _v)


## Host: a hit on the golden thing. Say in `hero` who did it.
func score(mode: String, more := {}) -> void:
	var m := {"hp": state.hp - 1, "hits": state.get("hits", 0) + 1, "fails": 0}
	m.merge(more, true)
	_enter(mode, m)


func apply(old: Dictionary, instant: bool) -> void:
	visible = not state.mode in ["away", "gone"]
	if not state.mode in ["home", "asleep"] and is_instance_valid(_prize): # the fight starts again
		_prize.queue_free()
		_prize = null
		rig.gold_off = false
	if instant or old.is_empty():
		_t = maxf(level.clock - float(state.get("since", 0.0)), 0.0) if fighting() else 9.0
		_cues.clear()
		_joined = true
		if level.is_host() or not fighting():
			spot = get_meta("home")
		if state.has("_at"): # somebody joins in the middle
			spot = state._at[0]
			_to_yaw = state._at[1]
			state.erase("_at")
			rig.place(spot, _to_yaw, pose())
		_goal = spot
		_was = spot
		changed(old, true)
		return
	if old.get("mode", "") == state.mode:
		changed(old, false)
		return
	if state.mode == "still": # the fight starts again: back to where it slept
		spot = get_meta("home")
		_goal = spot
		_was = spot
		_v = Vector3.ZERO
		_to_yaw = get_meta("yaw", 0.0)
		rig.place(spot, _to_yaw, pose())
		_t = 0.0
		_cues.clear()
		changed(old, true)
		return
	_t = 0.0
	_cues.clear()
	_joined = false
	if old.get("hits", 0) < state.get("hits", 0):
		rig.hit(1.15)
		var h: Player = level.players.get(state.get("hero", ""))
		if h and h.local: # whoever hit the golden thing hops up to it
			var g := rig.gold_at()
			h.facing = atan2(g.x - h.global_position.x, g.z - h.global_position.z)
			h.press_jump()
	if state.mode == "asleep" and not is_instance_valid(_prize): # joined while it walked home
		changed(old, true)
		return
	changed(old, false)


## True once, as soon as this mode has lasted so long. Whoever joins in the middle does not get
## everything at once that has already happened.
func cue(at: float, what: String) -> bool:
	if _t < at or _cues.has(what):
		return false
	_cues[what] = true
	return not _joined


func _process(delta: float) -> void:
	if not visible:
		_stars.visible = false
		_beam.visible = false
		return
	if level.started or level.offline: # everything waits for a friend whose phone is still building the level
		_t += delta
	var at := spot
	if level.is_host(): # it moves with the physics; in between it is drawn where it would be
		at = _was.lerp(spot, Engine.get_physics_interpolation_fraction()) if _was.distance_to(spot) < 3.0 else spot
	else:
		_quiet += delta
		if _quiet < 0.15: # no news for longer: it waits instead of running on through everything
			_goal += _goal_v * delta
		spot = spot.lerp(_goal, 1.0 - exp(-14.0 * delta)) if spot.distance_to(_goal) < 8.0 else _goal
		at = spot
	_turn = _to_yaw
	yaw = _turn
	rig.rage = move_toward(rig.rage, round_() * 0.5, delta)
	rig.asleep = move_toward(rig.asleep, 1.0 if state.mode in CALM or drowsy() else 0.0, delta * 0.9)
	if state.mode == "asleep":
		_snore -= delta
		if _snore < 0.0:
			_snore = 1.25
			_zzz(at)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.010)
	var weak := helpless()
	rig.crown = 0.30 + pulse * 0.70 if weak else move_toward(rig.crown, 0.0, delta * 3.0)
	rig.step(delta, at, _turn, pose())
	moments()
	_joined = false
	shows(delta)
	_dizzy = move_toward(_dizzy, 1.0 if weak else 0.0, delta * (3.0 if weak else 6.0))
	_stars.visible = _dizzy > 0.01 and not rig.gold_off
	_beam.visible = _stars.visible
	if _stars.visible:
		var c := rig.gold_at()
		_stars.global_position = c + Vector3(0, 0.45 + sin(_t * 3.0) * 0.06, 0)
		_stars.rotation = Vector3(0.18, _t * 3.2, 0.12)
		_stars.scale = Vector3.ONE * maxf(_dizzy, 0.01)
		for s: Node3D in _stars.get_children():
			s.rotation.z += delta * 5.0
		_beam.global_position = c - Vector3(0, 0.2, 0)
		_beam.scale = Vector3(1, _dizzy, 1) * (0.92 + pulse * 0.12)
	_mark.visible = false


## A Z that floats up from whoever sleeps.
func _zzz(at: Vector3) -> void:
	var c := Color(0.92, 0.96, 1.0)
	var z := Vox.node([[Vector3(0, 0.22, 0), Vector3(0.52, 0.12, 0.12), c, true], [Vector3(0.12, 0.07, 0), Vector3(0.16, 0.18, 0.12), c, true], [Vector3(-0.12, -0.07, 0), Vector3(0.16, 0.18, 0.12), c, true], [Vector3(0, -0.22, 0), Vector3(0.52, 0.12, 0.12), c, true]], 0.0)
	z.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(z)
	Sfx.play("snore", randf_range(0.94, 1.06), 0.0, at)
	z.global_position = at + Vector3(0.7, 3.0, 0.8) * rig.size
	z.scale = Vector3.ONE * 0.4
	var t := z.create_tween().set_parallel()
	t.tween_property(z, "position", z.position + Vector3(0.9, 1.9, 0.2), 2.3)
	t.tween_property(z, "scale", Vector3.ONE * 1.25, 1.7)
	t.tween_property(z, "rotation:z", 0.35, 2.3)
	t.chain().tween_property(z, "scale", Vector3.ONE * 0.01, 0.25)
	t.chain().tween_callback(z.queue_free)


# --- Danger -------------------------------------------------------------------------------------

## A red shape of this fight, made once in `_build`.
func red(w: Warn) -> Warn:
	add_child(w)
	return w


## For `danger`: the way out of a red shape that is shown now, or [].
func leave(w: Warn, who: String, room := 0.35) -> Array:
	var at: Vector3 = level.players[who].global_position
	return ["go", w.way_out(at, room + 0.25, fits)] if w.visible and w.has(at, room) else []


## Can an explorer stand here in this fight?
func fits(at: Vector3) -> bool:
	var a: Rect2 = (level.parts.pack_boss as Pack).area.grow(-0.5)
	return a.has_point(Vector2(at.x, at.z)) and not is_nan(level.walk_height(at.x, at.z)) and Vector2(at.x - spot.x, at.z - spot.z).length() > 1.6 * rig.size


## Host: does this blow hit the explorer? The place of a friend's explorer arrives a little late, so
## it counts where they have gone meanwhile, and the edge is forgiving.
func strikes(w: Warn, who: String) -> bool: return w.has(place_of(who), -0.2)


## Host: where an explorer is by now.
func place_of(who: String) -> Vector3: return level.place_of(who)


# --- Impacts -------------------------------------------------------------------------------------

const EARTH := [Color(0.72, 0.62, 0.48), Color(0.58, 0.48, 0.38)]


## Something heavy comes down.
func slam(at: Vector3, k := 1.0, cols: Array = EARTH, hot := Color(1.6, 0.9, 0.3)) -> void:
	StormFx.wave(level, at, 3.6 * k, 0.8 * k, cols)
	StormFx.debris(level, at, int(22 * k), 7.5 * k)
	StormFx.cracks(level, at, 2.3 * k, hot, Color(0.22, 0.20, 0.22))
	Sfx.play("eagle_slam", randf_range(0.92, 1.04), 1.0, at)
	level.shake(0.34 * k)


## The golden thing was hit.
func ring() -> void:
	var g := rig.gold_at()
	StormFx.burst(level, g, [StormFx.GOLD, Color(2.0, 1.9, 1.4), Color(1.6, 0.9, 0.25)], 34, 3.8, 0.19)
	Fx.sparkle(level, g, Color(1.0, 0.86, 0.40), 34)
	StormFx.glare(level, g, Color(1.0, 0.85, 0.5), 3.6, 9.0, 0.35)
	Sfx.play("crown_hit", 1.0 - round_() * 0.04, 4.0, g)
	level.shake(0.34)


## The golden thing comes off, turns over in the air and lands at `to`, turned by `turn`.
## boxes: how it looks as an object of its own. With instant it is just there.
func give(boxes: Array, to: Vector3, turn := Vector3.ZERO, instant := false, landed := Callable()) -> void:
	var a := rig.gold_at()
	rig.gold_off = true
	if is_instance_valid(_prize):
		_prize.queue_free()
	var c := Vox.node(boxes, 0.02)
	_prize = c
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(c)
	if instant:
		c.global_position = to
		c.rotation = turn
		if landed.is_valid():
			landed.call(true)
		return
	c.global_position = a
	Sfx.play("crown_fly", 1.0, 2.0, a)
	var way := func(u: float):
		c.global_position = a.lerp(to, u) + Vector3(0, 4.0 * 4.0 * u * (1.0 - u), 0)
		c.rotation = turn + Vector3(TAU * 2.0, TAU * 1.5, 0) * (1.0 - u) * u
	var t := c.create_tween()
	t.tween_method(way, 0.0, 1.0, 1.3)
	t.tween_callback(func():
		Sfx.play("crown_land", 1.0, 3.0, to)
		Fx.sparkle(level, to, Color(1.0, 0.86, 0.40), 30)
		StormFx.glare(level, to + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.5), 5.0, 7.0, 0.5)
		if landed.is_valid():
			landed.call(false))
	t.tween_property(c, "scale", Vector3(1.15, 0.7, 1.15), 0.07)
	t.tween_property(c, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
