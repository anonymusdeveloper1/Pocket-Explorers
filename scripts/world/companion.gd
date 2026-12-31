class_name Companion
extends Node
## The second explorer when no friend is around. Runs on the device, offline.
##
## It knows the way through every puzzle and does its own part unasked: the moves
## in its colour, with the same reach and rules as a player. It never makes yours.
## It waits when the next step is yours, when it is a few steps ahead, and at every
## start button (ROLL, RUN, CHECK). Loose crates and weights are shared in turns.
## Tapping a thing is still an order and goes first. "Wait here" stops it until
## you say "Go on".

const LEAD := 3 ## so many different moves ahead of you, then it waits
const PACE := 0.9 ## seconds a puzzle must be still before its next move
const PATIENCE := 8.0 ## seconds it waits before it looks for a way that starts with its own move
const REST := 5.0 ## seconds it leaves your order alone before it goes on

var level: Level
var who := "coral"
var nav := AStarGrid2D.new()
var _job := Callable()
var _token := 0 ## changes with every order, which stops the running one
var _ready_to_walk := false
var _stay := false ## told to wait, or standing where an order sent it
var _spoken := {}
var _laid := {} ## bridges that are on the map now
var _wedged := 0 ## so often in a row she has found no way out of where she is
var _looks_at := 0.0 ## the next time she looks
var _shared := {}
var _stage := -1
var _quiet := 0.0
var _pause := false ## you told it to wait
var _rest := 0.0 ## clock time until which it leaves things as they are
var _lead := 0 ## its moves since your last one
var _last := -1
var _seen := [] ## puzzle state after its last look
var _since := 0.0 ## when that state came
var _way := [] ## the moves it has worked out...
var _way_from := [] ## ...from this state
var _way_in: Logic ## ...of this puzzle
var _placed := {} ## crates and weights it has put in place
var _blocked := 0.0
var _tried := [] ## state in which it has already looked for another way
var _probe: PhysicsShapeQueryParameters3D


func me() -> Player: return level.players[who]
func you() -> Player: return level.players[level.other(who)]
func pos(id: String) -> Vector3: return level.parts[id].global_position
func flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func tick() -> void:
	if is_inside_tree():
		await get_tree().physics_frame
	while is_inside_tree() and get_tree().paused: # a pause stops the companion too
		await get_tree().process_frame
	if level.five and level.five.asks(who):
		await _clap()


## You hold up a hand: whatever it is doing, it turns to you and claps it.
func _clap() -> void:
	var time := 0.0
	while is_inside_tree() and level.five.asks(who):
		_face_you()
		me().jump_held = false
		time += get_physics_process_delta_time()
		if time > 0.45:
			_use("five")
		await get_tree().physics_frame


## A stage is solved: it comes over, holds up its hand and gives you a moment. If you are already on your way, it leaves it.
func _celebrate(gate_x: float) -> bool:
	var key := "five%d" % level.stage
	if level.five == null or _spoken.has(key) or _pause:
		return false
	_spoken[key] = true
	var y := you().global_position
	if you().platform_id != "" or me().platform_id != "" or absf(y.y - me().global_position.y) > 0.8 or flat(y, me().global_position) > 8.0 or y.x > gate_x - 3.0:
		return false
	release()
	if me().carrying != "":
		_drop()
	var from := (me().global_position - y) * Vector3(1, 0, 1)
	var at := y + from.normalized() * 1.3
	if from.length() > 1.8 and not await walk(at.x, at.z, 0.4) or level.five.prompt(who) != "HIGH FIVE":
		return true
	_face_you()
	_use("five")
	say("High five!")
	await wait_for(func(): _face_you(); return level.five.state.up != who, HighFive.WAITS + 1.0)
	return true


## You have petted an animal: it wants to do that too, and then the animal turns a somersault.
func _pet_too() -> bool:
	for a: Pal in level.pals:
		if not a.calls(who) or flat(a.global_position, me().global_position) > 12.0:
			continue
		await _pet(a)
		return true
	return false


func _pet(a: Pal) -> void:
	var p := a.global_position
	var from := (p - you().global_position) * Vector3(1, 0, 1)
	for turn: float in [0.5, -0.5, 0.0, 0.25, -0.25]: # beside you, or across from you
		var at := p + from.normalized().rotated(Vector3.UP, turn * PI) * 1.05
		if not nav.is_point_solid(_cell(at.x, at.z)) and await walk(at.x, at.z, 0.35):
			break
	if flat(p, me().global_position) < a.reach and a.prompt(who) != "":
		_use(a.id)
		await nap(1.0)


func say(t: String, once := "") -> void:
	if once != "":
		if _spoken.has(once):
			return
		_spoken[once] = true
	if OS.is_debug_build():
		print("[ai %s] %6.1fs %s" % [who, level.clock, t])
	level.spoke.emit(who, t)


func _ready() -> void:
	name = "Companion"
	await tick()
	await tick()
	if not is_inside_tree():
		return
	while not level.settled: # bushes may still disappear
		await tick()
		if not is_inside_tree():
			return
	await _map()
	_ready_to_walk = true
	_live()


func reset() -> void:
	_token += 1
	_job = Callable()
	_stay = false
	_pause = false
	_shared.clear()
	_spoken.clear()
	_fresh()
	me().move = Vector2.ZERO


## Forgets what it had in mind for a puzzle.
func _fresh() -> void:
	_lead = 0
	_last = -1
	_seen = []
	_way = []
	_way_from = []
	_placed.clear()
	_blocked = 0.0
	_tried = []


# --- Finding the way ---------------------------------------------------------------

## Half-metre grid of floor where an explorer fits.
func _map() -> void:
	var area := level.walk_area()
	var lo := area.position
	var hi := area.end - Vector2i.ONE
	nav.region = Rect2i(lo * 2, (hi - lo + Vector2i.ONE) * 2)
	nav.cell_size = Vector2(0.5, 0.5)
	nav.offset = Vector2(0.25, 0.25)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	_probe = PhysicsShapeQueryParameters3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.40
	shape.height = 1.0
	_probe.shape = shape
	_probe.collision_mask = Level.BUMP
	var n := 0
	for cx in range(nav.region.position.x, nav.region.end.x):
		for cz in range(nav.region.position.y, nav.region.end.y):
			if _measure(Vector2i(cx, cz)):
				n += 1
				if n % 700 == 0: # spread the work so a phone does not stutter
					await tick()
					if not is_inside_tree():
						return
	if level is Creek:
		for cx in range(15, 29):
			for cz in range(-2, 2):
				nav.set_point_solid(Vector2i(cx, cz), false)


## Finds out whether an explorer fits into this cell. True when it had to look closely.
func _measure(c: Vector2i) -> bool:
	var p := nav.get_point_position(c)
	var y := level.walk_height(p.x, p.y)
	var bad := is_nan(y)
	var looked := not bad and not _doorway(p)
	if looked:
		_probe.transform = Transform3D(Basis(), Vector3(p.x, y + 0.75, p.y))
		bad = not level.get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty()
	nav.set_point_solid(c, bad)
	if not bad:
		for d: Vector2 in [Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6)]:
			if level.terrain.height(p.x + d.x, p.y + d.y) < y:
				nav.set_point_weight_scale(c, 5.0) # keep off the edges
				break
	return looked


## Something solid has come or gone here: measures this part of the floor again.
func remap(area: Rect2) -> void:
	for i in 3: # until the physics know about it
		await tick()
		if not is_inside_tree():
			return
	if not _ready_to_walk: # the first map is still being made, it will see it
		return
	var n := 0
	for cx in range(floori(area.position.x * 2.0), ceili(area.end.x * 2.0)):
		for cz in range(floori(area.position.y * 2.0), ceili(area.end.y * 2.0)):
			if nav.is_in_bounds(cx, cz):
				_measure(Vector2i(cx, cz))
				n += 1
				if n % 400 == 0: # a bit at a time, so a phone does not stutter
					await tick()
					if not is_inside_tree():
						return


func _doorway(p: Vector2) -> bool:
	for part: Part in level.parts.values():
		if part is Gate and absf(part.global_position.x - p.x) < 0.9 and absf(part.global_position.z - p.y) < 0.95:
			return true
	return false


func _cell(x: float, z: float) -> Vector2i:
	var c := Vector2i(floori(x * 2.0), floori(z * 2.0)).clamp(nav.region.position, nav.region.end - Vector2i.ONE)
	if not nav.is_point_solid(c):
		return c
	for r in range(1, 6):
		var best := c
		var best_d := 1e9
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var k := c + Vector2i(dx, dz)
				if nav.is_in_boundsv(k) and not nav.is_point_solid(k):
					var d := nav.get_point_position(k).distance_to(Vector2(x, z))
					if d < best_d:
						best = k
						best_d = d
		if best_d < 1e9:
			return best
	return c


func _clear_line(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.3)
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxi(n, 1))
		if nav.is_point_solid(Vector2i(floori(p.x * 2.0), floori(p.y * 2.0)).clamp(nav.region.position, nav.region.end - Vector2i.ONE)):
			return false
	return true


## Straight walk. False when a new order came or it could not get there.
func go(x: float, z: float, near := 0.3, limit := 9.0) -> bool:
	var t := _token
	var time := 0.0
	var best := 1e9
	var idle := 0.0
	var dodge := 0.0
	var turn := 1.0
	while true:
		if t != _token or not is_inside_tree() or level.done:
			me().move = Vector2.ZERO
			return false
		var p := me().global_position
		var d := Vector2(x - p.x, z - p.z)
		if d.length() < near:
			me().move = Vector2.ZERO
			return true
		var step := get_physics_process_delta_time()
		idle = 0.0 if d.length() < best - 0.05 else idle + step
		best = minf(best, d.length())
		if idle > 0.6 and dodge <= 0.0:
			dodge = 0.5
			turn = -turn
			idle = 0.0
			best = 1e9
		dodge -= step
		var v := d.normalized()
		me().move = v.rotated(turn * 1.35) if dodge > 0.0 else v * clampf(d.length() * 1.7, 0.35, 1.0)
		var here := level.terrain.height(p.x, p.z)
		var a := level.terrain.height(p.x + v.x * 0.4, p.z + v.y * 0.4)
		var b := level.terrain.height(p.x + v.x * 1.9, p.z + v.y * 1.9)
		var up := level.terrain.height(p.x + v.x * 0.75, p.z + v.y * 0.75)
		me().jump_held = true
		if me().is_on_floor() and me().platform_id == "" and (a < here - 0.6 and b >= here - 0.1 or up > here + 0.6 and up < here + 1.4 and me().is_on_wall()):
			me().press_jump()
		await tick()
		time += step
		if time > limit:
			me().move = Vector2.ZERO
			return false
	return false


## Walk around obstacles to a spot on the ground floor.
func walk(x: float, z: float, near := 0.3) -> bool:
	var t := _token
	for attempt in 3:
		var from := _cell(me().global_position.x, me().global_position.z)
		var path := nav.get_point_path(from, _cell(x, z), true)
		var i := 0
		while i < path.size():
			var here := Vector2(me().global_position.x, me().global_position.z)
			var k := i
			while k + 1 < path.size() and k < i + 24 and _clear_line(here, path[k + 1]):
				k += 1
			if not await go(path[k].x, path[k].y, 0.35, 1.5 + here.distance_to(path[k]) * 0.5):
				if t != _token:
					return false
				break
			i = k + 1
		if t != _token:
			return false
		var end := Vector2(me().global_position.x, me().global_position.z)
		if end.distance_to(Vector2(x, z)) < near:
			return true
		if end.distance_to(Vector2(x, z)) < 1.8 and await go(x, z, near, 2.0):
			return true
		if attempt == 1 and path.size() > 0 and path[-1].distance_to(Vector2(x, z)) < 0.8 and not _gate_between(end.x, x):
			Fx.dust(level, me().global_position, 14) # wedged on an open path: hop there
			me().teleport(Vector3(path[-1].x, level.walk_height(path[-1].x, path[-1].y) + 0.05, path[-1].y))
			Fx.dust(level, me().global_position, 14)
			return true
	return false


func _gate_between(a: float, b: float) -> bool:
	for p: Part in level.parts.values():
		if p is Gate and not p.state.get("open", false) and (p.global_position.x - a) * (p.global_position.x - b) < 0.0:
			return true
	return false


func wait_for(test: Callable, limit := 40.0) -> bool:
	var t := _token
	var time := 0.0
	while not test.call():
		await tick()
		time += get_physics_process_delta_time()
		if t != _token or time > limit or level.done or not is_inside_tree():
			return false
	return true


func nap(s: float) -> bool:
	var left := [s]
	return await wait_for(func(): left[0] -= get_physics_process_delta_time(); return left[0] <= 0.0, s + 1.0)


# --- Hands ----------------------------------------------------------------------------

func _use(id: String, down := true) -> void:
	level._use(who, id, down, me().global_position)


func release() -> void:
	if me().holding != "":
		_use(me().holding, false)


func hold(id: String) -> bool:
	if me().holding == id:
		return true
	release()
	var p := pos(id)
	var s := 1.0 if me().global_position.z > p.z else -1.0
	if not await walk(p.x, p.z + 1.05 * s, 0.4) and not await walk(p.x, p.z - 1.05 * s, 0.4):
		return false
	if level.parts[id].prompt(who) == "":
		return false
	_use(id)
	await nap(0.1)
	return me().holding == id


## Goes to a button and presses it. still: is it still the right one? You may have made a move while it
## was on its way, and then the same button could spoil everything.
func press(id: String, still := Callable()) -> bool:
	var k: Part = level.parts[id]
	var p := pos(id)
	if k is Knob and k.small: # on a raft or cart every button is within reach
		if flat(me().global_position, (k.get_parent() as Node3D).global_position) > 1.3:
			say("I have to get on first")
			return false
	elif k is Machines.TilePad:
		if not await walk(p.x, p.z, 0.5):
			return false
	elif flat(me().global_position, p) > 1.35 and not await walk(p.x, p.z + 0.95, 0.35) and flat(me().global_position, p) > 1.5:
		say("I can't get to that one")
		if OS.is_debug_build():
			print("[ai] no way from %s to %s at %s, solid=%s" % [me().global_position.snappedf(0.1), id, p, nav.is_point_solid(_cell(p.x, p.z + 0.95))])
		return false
	if k.ask_word(who) == "":
		say("I can't do that right now")
		return false
	me().facing = atan2(p.x - me().global_position.x, p.z - me().global_position.z)
	await nap(0.12)
	if still.is_valid() and not still.call():
		return false
	_use(id)
	return true


func grab(id: String) -> bool:
	var p := pos(id)
	if flat(me().global_position, p) > 1.2:
		await walk(p.x, p.z, 1.15)
	if flat(me().global_position, p) > 1.7 or level.parts[id].prompt(who) == "":
		return false
	_use(id)
	await nap(0.15)
	return me().carrying == id


func put(at: Vector3) -> bool:
	if not await walk(at.x, at.z + 1.2, 0.35) and flat(me().global_position, at) > 1.6:
		return false
	if me().carrying != "":
		_use(me().carrying)
		await nap(0.15)
	return me().carrying == ""


# --- Orders -----------------------------------------------------------------------------

func take(job: Callable) -> void:
	if level.boss(): # here it knows what to do by itself, and whatever it lets go of spoils the try
		if job.get_method() == &"_idea":
			job.call()
		return
	_token += 1
	_job = job
	_rest = level.clock + REST
	_lead = 0 # an order counts as your move
	me().move = Vector2.ZERO


## You tapped or pinged something.
func order(id: String, at: Vector3) -> void:
	if not _ready_to_walk or level.done:
		return
	if level is Tutorial:
		(level as Tutorial).point_at(id, at)
		return
	if id == "" and me().mount: # you pointed at where you hang
		take(_climb_near)
		return
	if id == "":
		if level is Floodworks and level.stage == 1:
			var n := _island(at)
			if n >= 0:
				take(_cross_to.bind(n))
				return
		if level is Grove and level.stage == 1:
			for f: String in ["stones_a", "stones_b"]:
				var c: int = (level.parts[f] as Machines2.StoneField).cell_of(at)
				if c >= 0:
					take(_try_stone.bind(level.parts[f], c))
					return
		take(_go_there.bind(at))
		return
	var p: Part = level.parts[id]
	if me().mount and not p is Crag:
		say("I am on the wall. Tap a block and I climb there")
		return
	if p is GearStand:
		if p.only == who:
			take(_fetch_gear)
		else:
			say("That tool is yours. Take it!")
		return
	if p is Knob:
		if p.only != "" and p.only != who:
			say("That one is yours, only %s can use it" % level.other(who).capitalize())
		else:
			take(_push.bind(id))
	elif p is Lever:
		if me().holding == id:
			take(_let_go)
		elif p.prompt(who) == "":
			say("I can't use that one")
		elif p.kind == "button":
			take(_push.bind(id))
		else:
			take(_hold_on.bind(id))
	elif p is Weight:
		if me().carrying != "":
			say("My hands are full. Where should I put this?")
		elif level is Creek and level.stage == 1 and id.begins_with("f"):
			take(_freight.bind(int(id.substr(1))))
		else:
			take(_pick.bind(id))
	elif p is Pal:
		if me().carrying != "" or me().holding != "":
			say("I can't do that right now")
		else:
			take(_pet.bind(p))
	elif p is Machines.Scale or p is Slot or p is Socket:
		if me().carrying == "":
			say("I am not carrying anything")
		else:
			take(_place.bind(p.global_position))
	elif p is Board:
		if p.only == level.other(who):
			say("I can't read that one. What does it say?")
		else:
			take(_read.bind(p))


## You tapped a block of the wall: climb there, or use my tool on it. Where both
## work (a peg to stand on or to knock out) it climbs; the menu has the other.
func order_cell(i: int) -> void:
	if not _ready_to_walk or level.done:
		return
	var w := me().mount
	if w == null:
		take(_mount)
		return
	var m := w.option_at(who, i)
	if m >= 0 and w.pitch().path(w.state.s, who == "coral", i) == [-1]:
		take(_wall_move.bind(m, i))
	else:
		take(_climb_to.bind(i))


func _go_there(at: Vector3) -> void:
	_stay = true
	say(["Going!", "Okay!", "On my way"].pick_random())
	await walk(at.x, at.z, 0.4)


func _push(id: String) -> void:
	_stay = true
	say(["On it!", "Got it!", "Pressing!"].pick_random())
	await press(id)


func _hold_on(id: String) -> void:
	say("I hold it. Tap it again and I let go")
	await hold(id)
	_stay = true


func _let_go() -> void:
	release()
	_stay = false
	say("Letting go")


func _pick(id: String) -> void:
	_stay = true
	if await grab(id):
		say("Got it. Where should I put it?")
	else:
		say("I can't reach that")


func _place(at: Vector3) -> void:
	_stay = true
	await put(at)


func _read(b: Board) -> void:
	_stay = false
	await walk(b.global_position.x, b.global_position.z + 1.3, 0.7)
	_share(b)


func _share(b: Board) -> void:
	level.notes[b.id] = b
	_shared[b.id] = true
	say("My clues are behind your compass. Tap it!")


func _go_on() -> void:
	release()
	_stay = false
	_pause = false
	_rest = -1.0 # start at once
	say("Okay, I do my part again!")


func _wait_here() -> void:
	_stay = true
	_pause = true
	say("I wait and do nothing until you say go on")


func _tap_tip() -> void:
	say("Tap one of my tiles and I use it")


## What the menu offers right now: [label, job, colour].
func options() -> Array:
	var out := []
	if not _ready_to_walk:
		return [["One moment...", _wait_here]]
	if level.boss() or level is Tutorial:
		return [["Do you have an idea?", _idea, "gold"]]
	if me().mount:
		return _wall_options()
	var m := _machine()
	if level is Floodworks and level.stage == 1:
		var n := _island(me().global_position)
		var lv := level as Floodworks
		if n >= 0:
			if lv.canals.cfg.valves.has(n):
				out.append(["Turn wheel " + level.parts["canal_v%d" % n].caption, _push.bind("canal_v%d" % n), "teal"])
			for e: Array in _open_edges(n):
				var d := Machines.Canal.island(e[0]) - Machines.Canal.island(n)
				var way: String = ("right" if d.x > 0 else "left") if absf(d.x) > 1.0 else ("down" if d.y > 0 else "up")
				out.append(["Cross to the " + way, _cross_to.bind(e[0]), "teal"])
	elif m:
		for id: String in level.parts:
			var k := level.parts[id] as Knob
			if k and k.machine == m and k.only == who and (k is GearPad or not (k is Machines.TilePad)) and k.ask_word(who) != "":
				out.append([_knob_name(k), _push.bind(id), "teal"])
		if m is Machines.Track or m is Machines2.PadField:
			out.append(["Tap my tiles and I turn them", _tap_tip])
	if level is Creek and level.stage == 1:
		var c := level as Creek
		if c.parts.lift_lever.state.only != who:
			for i in 4:
				if c.parts["s%d" % i].state.filled == "":
					out.append(["Deliver the " + Glyphs.NAMES[i], _freight.bind(i), "teal"])
	if me().carrying != "":
		out.append(["Put it down", _drop])
	if me().holding != "":
		out.append(["Let go", _let_go])
	out.append(["Do you have an idea?", _idea, "gold"])
	out.append(["Go on", _go_on] if _pause else ["Wait here", _wait_here])
	return out


func _knob_name(k: Knob) -> String:
	if k.machine is SlideFerry or k.machine is Machines.TwinCarts:
		return "Go " + k.label.to_lower()
	if k is GearPad:
		var t: String = k.machine.say_cell(k.index)
		return t.left(1).to_upper() + t.substr(1)
	if k.caption == "":
		return "%s dial %d" % [k.label.capitalize(), k.index + 1]
	if k.machine is Machines.MirrorField:
		return "Rotate mirror " + k.caption
	if k.machine is Machines.Railway:
		return "Switch " + k.caption
	return k.caption.substr(0, 1).to_upper() + k.caption.substr(1)


func _drop() -> void:
	if me().carrying != "":
		_use(me().carrying)


func _machine() -> Machine:
	for p: Part in level.parts.values():
		if p is Machine and p.get_meta("stage", -1) == level.stage and not p.solved():
			return p
	return null


## One good move, or a pointer to yours. Thinks on another thread.
func _idea() -> void:
	var beast := level.boss()
	if beast:
		say(beast.task(level.other(who)) if beast is Shroomshell and not (beast as Shroomshell).turning() else level.tip(level.other(who)))
		return
	if level.fighting() or level is Tutorial:
		say(level.tip(level.other(who)))
		return
	if me().mount:
		await _wall_idea()
		return
	var m := _machine()
	if m == null or m is Floodworks.ShiftTank:
		say(level.tip(level.other(who)))
		return
	if m is Machines2.StoneField:
		_stone_tip()
		return
	say("Let me think...")
	var l: Logic = m.logic()
	var s: Array = m.state.s.duplicate()
	if m is Machines.Canal:
		var a := _island(level.players.orange.global_position)
		var b := _island(level.players.coral.global_position)
		if a < 0 or b < 0:
			say("Let us both stand on an island first")
			return
		s = [a, b] + s
	var box := [[]]
	var id := WorkerThreadPool.add_task(func(): box[0] = l.solve(s))
	while not WorkerThreadPool.is_task_completed(id):
		await tick()
	WorkerThreadPool.wait_for_task_completion(id)
	if box[0].is_empty() or box[0][0] == -1:
		say("I see no way from here. We should start over")
		return
	var mv: int = box[0][0]
	var turn := l.who(mv)
	if m is Machines.Canal:
		var at: int = s[0 if turn == "orange" else 1]
		var e: int = mv % 10
		var next := -1
		if e < 9:
			var ed: Array = l.cfg.edges[e]
			next = ed[1] if ed[0] == at else ed[0]
		if turn == who:
			say("Watch this")
			if next >= 0:
				await _cross_to(next)
			else:
				await _push("canal_v%d" % at)
		else:
			say("You could turn your wheel" if next < 0 else "The way next to you is open. Go!")
		return
	var button := _button(m, mv)
	if button == null: # walls and planks have none
		say(level.tip(level.other(who)))
	elif turn == who: # a move without an owner is a start button, and those are yours
		say("How about this?")
		_stay = true
		await press(button.id, func() -> bool: return m.state.s == s)
	else:
		var what := m.say_cell(mv) if button is Machines.TilePad else _knob_name(button)
		say("It is your turn: " + ("" if m is Machines3.TotemPole else "try ") + what.left(1).to_lower() + what.substr(1))


func _button(m: Machine, mv: int) -> Knob:
	if m.part_for(mv):
		return m.part_for(mv) as Knob
	var want := 99 if (m is Machines.CipherWall or m is Machines2.GolemMap) and mv == m.logic().moves() - 1 else mv # CHECK
	for p: Part in level.parts.values():
		var k := p as Knob
		if k and k.machine == m and k.index == want:
			return k
	return null


# --- Life -------------------------------------------------------------------------------

func _live() -> void:
	if not level is Tutorial:
		say("Hi! I do my part by myself and wait when it is your turn", "hello")
	while is_inside_tree() and not level.done:
		if not is_inside_tree():
			return
		if _job.is_valid():
			var j := _job
			_job = Callable()
			await j.call()
			_rest = maxf(_rest, level.clock + REST) if _rest >= 0.0 else 0.0
			continue
		if level.stage != _stage:
			_stage = level.stage
			_stay = false
			_pause = false
			_fresh()
		if _stay and not _pause and me().holding == "" and level.clock > _rest:
			_stay = false # your order is done, so it goes on by itself
		if not await _duty() and not await _my_part():
			await _follow()
		if is_inside_tree():
			await tick()


## Teamwork that needs no order. Returns true while it has something to do.
func _duty() -> bool:
	var k := level.stage
	if level.basket_at(me().global_position) != "" and not level.fighting(): # nothing else while in the balloon
		return await _cliff()
	if me().down:
		me().move = Vector2.ZERO
		return true
	if level is Tutorial:
		_lay_bridges()
		_free_herself()
	if you().down and not level.fighting():
		say("Hold on, I'll help you up!", "rescue%d" % int(level.clock / 20.0))
		if await walk(you().global_position.x, you().global_position.z + 0.8, 0.9) or flat(me().global_position, you().global_position) < 1.6:
			_use("rescue_" + level.other(who))
			await nap(0.4)
		return true
	if level.fighting():
		await _fight()
		return true
	var den: Pack = level.parts.get("pack_boss")
	if den and k == 2 and level.puzzle_done(2) and not den.state.on and not den.state.done and not level.parts.has("gate_boss"): # the fight begins when both are there
		var to: Vector3 = den.start_at[0 if who == "orange" else 1]
		if not den._inside(me()):
			await walk(to.x, to.z, 0.6)
		return true
	var gate: Part = level.parts.get(["gate_a", "gate_b", "gate_c"][k] if level is Creek else "gate_%d" % k)
	var door: Part = level.parts.get("gate_boss")
	if door and k == 2 and door.state.open:
		gate = door
	if level is Tutorial and await _catch_up():
		return true
	if not _pause and me().holding == "" and me().carrying == "" and await _pet_too():
		return true
	if gate and gate.state.open and k < 2 and await _celebrate(gate.global_position.x):
		return true
	if gate and gate.state.open:
		if me().holding != "":
			release()
		if level is Creek and k == 1 and me().global_position.y > 3.0:
			await _come_down()
		_stay = false
		var gx := gate.global_position.x
		if you().global_position.x > gx - 3.0 and me().global_position.x < gx + 2.7: # all the way through
			if me().carrying != "":
				_drop()
			await walk(gx - 1.6, gate.global_position.z, 0.6)
			await go(gx + 3.4, gate.global_position.z + (0.8 if who == "orange" else -0.8), 0.4)
			return true
		return you().global_position.x > gx - 3.0 and you().global_position.x < gx + 1.6 # and there it waits, instead of coming back for you
	if level is Tutorial and (level as Tutorial).now() == "gate" and not _spoken.has("t_up"): # you have helped her up
		if (level as Tutorial).since < 3.5: # when the tick and the large task are gone, so that you see it
			_face_you()
			return true
		say("Thank you!", "t_up")
		await nap(1.4)
		return true
	if level.parts.has("h1") and k == 2 and await _handles():
		return true
	if level is Tutorial:
		await _tutorial()
		return true
	if level is Creek:
		if k == 0: return await _creek_bridge()
		if k == 1: return await _creek_lift()
		return await _creek_water()
	if level is Floodworks and k == 1:
		return await _canals()
	if level is Skyrail and k == 2:
		return await _carts()
	if level is Ascent:
		if me().gear == "":
			await _fetch_gear()
			return true
		if level.free_aim():
			if k != 1:
				return await _cliff()
			return false
		if k != 1 and await _wall():
			return true
	if level is Grove and k == 1:
		return await _stones()
	if not _stay:
		for b: Part in level.parts.values(): # read my own notes first
			if b is Board and b.only == who and b.get_meta("stage") == k and not _shared.has(b.id):
				if await walk(b.global_position.x, b.global_position.z + 1.3, 0.9):
					_share(b as Board)
				else:
					_shared[b.id] = false
				return true
	return false


# --- Doing its own part -------------------------------------------------------------

func _idle() -> bool: return _pause or level.clock < _rest or level.done


## Crates and weights first, then the machine of this stage. True after a move.
func _my_part() -> bool:
	if _idle() or me().holding != "":
		return false
	if await _my_load():
		return true
	var m := _machine()
	if m == null or m is Crag or m is FreeWall or m is SlideFerry or m is Machines.TwinCarts or m is Machines2.StoneField or m is Machines.Canal or not _with_me(m):
		return false
	return await _my_move(m)


## It starts when you are at the puzzle, not before.
func _with_me(m: Machine) -> bool:
	var p := you().global_position
	return m.view_area.has_point(Vector2(p.x, p.z)) or flat(p, m.view_at) < 13.0


## The way to the goal from the state a puzzle is in now. Your expected moves only
## shorten the way it knows; after any other move it thinks again, off the main
## thread, so nothing stutters.
func _think(l: Logic, s: Array) -> Array:
	if l != _way_in: # another round or section: old plans mean nothing here
		_way_in = l
		_way = []
		_way_from = []
	if _way_from == s and not _way.is_empty():
		return _way
	if _way_from.size() == s.size() and _way.size() > 1:
		for i in _way.size():
			if l.step(_way_from, _way[i]) == s:
				var left := _way.slice(0, i) + _way.slice(i + 1)
				if i == 0 or l.walk(s, left) == l.walk(_way_from, _way):
					_way = left
					_way_from = s.duplicate()
					return _way
				break
	var from := s.duplicate()
	var box := [[]]
	var id := WorkerThreadPool.add_task(func(): box[0] = l.solve(from))
	while not WorkerThreadPool.is_task_completed(id):
		await tick()
	WorkerThreadPool.wait_for_task_completion(id)
	_way = box[0]
	_way_from = from
	return _way


## Watches a puzzle: true once it has been still for a moment. A change that was
## not its own is your move, so it may go ahead again.
func _calm(key: Array) -> bool:
	if key != _seen:
		_seen = key
		_since = level.clock
		_lead = 0
		_last = -1
		_blocked = 0.0
	return level.clock - _since > (PACE if _last < 0 else PACE * 0.4)


## You and the companion may have different ways in mind and would wait for each
## other for ever. So after a while it looks for a way that is just as short and
## starts with a move of its own. -1 if there is none.
func _other_way(l: Logic, s: Array, length: int) -> int:
	if _blocked == 0.0 or level.clock - _blocked < PATIENCE or _tried == s:
		return -1
	_tried = s.duplicate()
	var from := s.duplicate()
	var box := [[]]
	var id := WorkerThreadPool.add_task(func():
		for m in l.moves():
			if l.who(m) != who:
				continue
			var n := l.step(from, m)
			if n.is_empty():
				continue
			var rest := l.solve(n)
			if rest != [-1] and rest.size() < length:
				box[0] = [m] + rest
				return)
	while not WorkerThreadPool.is_task_completed(id):
		await tick()
	WorkerThreadPool.wait_for_task_completion(id)
	if box[0].is_empty():
		return -1
	_way = box[0]
	_way_from = from
	return box[0][0]


## Its next move, or -1 when it has to wait for you.
func _next(l: Logic, s: Array, way: Array) -> int:
	if way.is_empty():
		return -1
	if way[0] == -1:
		say("I see no way from here. Press start over, then we try again", "stuck%s" % [s])
		return -1
	var i := l.early(s, way, who)
	if i < 0:
		_your_turn()
		return await _other_way(l, s, way.size())
	if _lead >= LEAD and way[i] != _last and l.early(s, way, level.other(who)) >= 0:
		_your_turn()
		return -1
	return way[i]


func _your_turn() -> void:
	if _blocked == 0.0:
		_blocked = level.clock
	elif level.clock - _blocked > 1.2: # not for a moment while you are already on it
		say("Your turn! I wait for you", "turn%d.%d" % [level.stage, _round()])
		if level.clock - _blocked > 30.0:
			_blocked = level.clock
			say("Still your turn. Tap my button if you want an idea")


func _round() -> int:
	var m: Machine = _crag() if me().mount else _machine()
	if level.free_aim() and level.stage != 1:
		return level.cliffs.find(level.section())
	return m.state.get("round", 0) if m else 0


func _moved(m: int, key: Array) -> void:
	_lead += 0 if m == _last else 1
	_last = m
	_seen = key
	_since = level.clock
	_blocked = 0.0


func _my_move(m: Machine) -> bool:
	if m.solved() or m.busy > 0.0 or m.state.get("won", 0) > m.state.round or m is Floodworks.ShiftTank:
		return false
	var key: Array = [m.state.round] + m.state.s
	if not _calm(key):
		return true # stay close, the next move comes soon
	var s: Array = m.state.s.duplicate()
	var t := _token
	var way := await _think(m.logic(), s)
	if t != _token or key != [m.state.round] + m.state.s or m.solved():
		return true # something happened meanwhile, look again
	var mv: int = await _next(m.logic(), s, way)
	if t != _token or key != [m.state.round] + m.state.s:
		return true
	var same := func() -> bool: return t == _token and key == [m.state.round] + m.state.s
	var button := _button(m, mv) if mv >= 0 else null
	if mv >= 0 and button == null and level.free_aim():
		if not await _aim_at("%s@%d" % [m.id, mv], same):
			return not same.call()
	elif button == null or button.ask_word(who) == "":
		return false
	elif not await press(button.id, same):
		if same.call():
			_rest = level.clock + 2.0
		return true
	await wait_for(func(): return key != [m.state.round] + m.state.s, 1.5)
	var now: Array = [m.state.round] + m.state.s
	if now != key:
		_moved(mv, now)
	return true


# --- Loose crates and weights ---------------------------------------------------------

## Which crate or weight belongs on which plate, given what already lies there.
func _loads() -> Dictionary:
	var out := {}
	if level is Switchworks and level.stage == 0:
		var a: Array = (level as Switchworks).clues.cfg.answer
		for i in a.size():
			out["c%d" % a[i]] = "bay%d" % i
	elif level is Creek and level.stage == 0 and level.parts.bridge.state.latched:
		out = _split("p", ["scale_0", "scale_1"], (level as Creek).scales)
	elif level is Floodworks and level.stage == 2:
		out = _split("w", ["pan0", "pan1"], (level as Floodworks).balance)
	return out


## Shares weights out over two scales, moving as little as possible of what is
## already there. With water in the tanks all weights are used, without it one or
## two stay behind.
func _split(prefix: String, pans: Array, l: Puzzles.Scales) -> Dictionary:
	var n: int = l.cfg.pips.size()
	var kinds := 2 if l.water > 0 else 3
	var best := {}
	var most := -1
	for code in int(pow(kinds, n)):
		var c := code
		var sum := [0, 0]
		var same := 0
		var to := {}
		for i in n:
			var d := c % kinds
			c /= kinds
			var id := "%s%d" % [prefix, i]
			var st: Dictionary = level.parts[id].state
			var on: String = st.on if st.at == "scale" else ""
			if d < 2:
				sum[d] += l.cfg.pips[i]
				to[id] = pans[d]
			same += 3 if on != "" and on == to.get(id, "") else (1 if on == "" and not to.has(id) else 0)
		var a: int = l.cfg.targets[0] - sum[0]
		var b: int = l.cfg.targets[1] - sum[1]
		if a >= 0 and b >= 0 and a + b == l.water and same > most:
			most = same
			best = to
	return best


## Puts one crate or weight in place, then it is your turn for one.
func _my_load() -> bool:
	var want := _loads()
	if want.is_empty():
		return false
	var mine := 0
	var yours := 0
	var wrong := ""
	var free := []
	for id: String in want:
		var st: Dictionary = level.parts[id].state
		if st.at == "scale" and st.on == want[id]:
			if _placed.has(id): mine += 1
			else: yours += 1
		elif st.at == "scale" and _placed.has(id):
			free.append(id) # my own mistake, now that you have changed something
		elif st.at == "scale":
			wrong = id
		elif st.at != "held" and (not level.parts[want[id]] is Slot or level.parts[want[id]].room()):
			free.append(id)
	if mine + yours == want.size():
		return level is Floodworks and await _my_water()
	if me().carrying != "":
		if want.has(me().carrying):
			await _bring(me().carrying, want[me().carrying])
			return true
		_drop()
		return true
	if mine > yours or free.is_empty():
		if _blocked == 0.0:
			_blocked = level.clock
		var waited := level.clock - _blocked
		if wrong != "" and waited > 10.0:
			say("I think the %s belongs somewhere else" % _load_name(wrong), "wrong_" + wrong)
		elif wrong == "" and waited > 1.2:
			say("Your turn! You bring the next one", "load%d" % yours)
		return false
	_blocked = 0.0
	var from := me().global_position
	free.sort_custom(func(a, b): return flat(pos(a), from) < flat(pos(b), from))
	if yours + mine == 0 and flat(you().global_position, pos(free[0])) > 24.0:
		return false # you are not here yet
	if await grab(free[0]):
		_placed.erase(free[0])
		say(["I take this one", "I know where this goes", "This one is mine"].pick_random())
		await _bring(free[0], want[free[0]])
	else:
		_rest = level.clock + 1.0
	return true


func _bring(id: String, to: String) -> void:
	await put(pos(to))
	if level.parts[id].state.at == "scale":
		_placed[id] = true


func _load_name(id: String) -> String:
	var shape: String = (level.parts[id] as Weight).shape
	return "%s crate" % Glyphs.NAMES[int(shape.substr(1))] if shape.begins_with("g") else "weight with %s dots" % shape.substr(1)


## Floodworks: the last bit of water between the two tanks.
func _my_water() -> bool:
	var lv := level as Floodworks
	var m: Machine = level.parts.shift
	var need: int = lv.balance.cfg.targets[0]
	for id: String in (level.parts.pan0 as Machines.Scale).load_ids():
		need -= int((level.parts[id] as Weight).shape.substr(1))
	var now: int = m.state.s[0]
	if now == need or m.busy > 0.0 or not _calm(m.state.s):
		return false
	var mv := 0 if now < need else 1
	if m.logic().who(mv) != who:
		_your_turn()
		return false
	if not await press("shift_%d" % mv):
		return false
	await wait_for(func(): return m.state.s[0] != now, 1.5)
	_moved(mv, m.state.s)
	return true


func _follow() -> void:
	if _stay or me().holding != "" or level is Tutorial: # there she knows where to wait, and you may be over a brook
		return
	var p := you().global_position
	var m := _machine()
	var near := 7.0 if m and _with_me(m) else 3.4 # while you think it does not run after every step
	if flat(me().global_position, p) > near and absf(p.y - me().global_position.y) < 1.5 and you().platform_id == "":
		var away := (me().global_position - p)
		away.y = 0
		var at := p + away.normalized() * 1.9
		if not nav.is_point_solid(_cell(p.x, p.z)):
			await walk(at.x, at.z, 0.7)


## Both handles of the last gate.
func _handles() -> bool:
	var h1: Part = level.parts.h1
	var h2: Part = level.parts.h2
	if h1.state.get("locked", false):
		return false
	if level is Creek and minf(me().global_position.x, you().global_position.x) < Creek.EXIT_X + 1.0:
		return false
	if me().holding in ["h1", "h2"]:
		return true
	if me().carrying != "":
		_drop()
	var y := you().global_position
	if flat(y, h1.global_position) > 14.0:
		return false
	var mine := h2 if h1.state.by != "" or h2.state.by == "" and flat(y, h1.global_position) <= flat(y, h2.global_position) else h1
	say("I'll take one handle, you take the other!", "handles")
	await hold(mine.id)
	return true


# --- Fights ----------------------------------------------------------------------------------

## Keeps its distance, steps aside when an animal is about to jump at it, and hits
## what its tool can hit. It leaves pauses, so you fight too.
func _fight() -> void:
	if level.pack().foes()[0] is Boss:
		await _boss(level.pack().foes()[0])
		return
	if you().down:
		say("Hold on, I'll help you up!", "rescue%d" % int(level.clock / 20.0))
		if await walk(you().global_position.x, you().global_position.z + 0.8, 0.9) or flat(me().global_position, you().global_position) < 1.6:
			_use("rescue_" + level.other(who))
			await nap(0.4)
		return
	var near: Creature = null
	for c: Creature in level.pack().foes():
		if c.fighting() and c.state.mode != "flee" and (near == null or c.spot.distance_to(me().global_position) < near.spot.distance_to(me().global_position)):
			near = c
	if near == null:
		return
	if near is StormEagle:
		await _storm(near)
		return
	if near.state.mode == "warn" and near.state.get("at", "") == who:
		await nap(0.35)
		var d := (me().global_position - near.spot) * Vector3(1, 0, 1)
		var side := d.normalized().cross(Vector3.UP) * (1.0 if int(level.clock) % 2 else -1.0)
		for s: float in [1.0, -1.0]: # to the side that is free
			var to := me().global_position + side * s * 2.4
			if level.creature_fits(near, to) and not is_nan(level.walk_height(to.x, to.z)):
				await go(to.x, to.z, 0.4, 0.7)
				return
		return
	if near.spot.distance_to(me().global_position) < 2.4:
		var away := (me().global_position - near.spot) * Vector3(1, 0, 1)
		var to := me().global_position + away.normalized() * 2.0
		if level.creature_fits(near, to) and not is_nan(level.walk_height(to.x, to.z)):
			await go(to.x, to.z, 0.5, 0.6)
			return
	if near.kind == "ram" and (near.state.mode == "stun") == (me().gear == "hammer"):
		say("I stop it with the hammer, you hit the crystal!" if me().gear == "hammer" else "You stop it, then I hit the crystal!", "ram")
		await nap(0.15)
		return
	var hits: int = near.state.get("hits", 0)
	if await _aim_at(near.id) and near.kind != "ram" and near.state.get("hits", 0) >= hits:
		await nap(1.1)


## A boss at the end of a third stage: the boss says what comes next, step by step.
func _boss(b: Boss) -> void:
	var play := BossPlay.new(b, who, func(id: String, down: bool): _use(id, down))
	play.slow = 0.35
	var t := _token
	while level.fighting() and t == _token and not level.done:
		play.step(get_physics_process_delta_time())
		var w := b.words(who)
		if not w.is_empty():
			say(w[0], w[1])
		await tick()
		if not is_inside_tree():
			return
	play.stop()


## The storm eagle: out of the red ring first, then what my tool can do.
func _storm(e: StormEagle) -> void:
	if e.state.mode in ["warn", "leap"]:
		var d := (me().global_position - (e.state.to as Vector3)) * Vector3(1, 0, 1)
		if d.length() < StormEagle.RING + 0.7:
			var k := level.pack()
			for a: float in [0.0, 1.2, -1.2, 2.4, -2.4, PI]:
				var to: Vector3 = (e.state.to as Vector3) + (d.normalized() if d.length() > 0.2 else Vector3.RIGHT).rotated(Vector3.UP, a) * 3.0
				if k.area.grow(-0.6).has_point(Vector2(to.x, to.z)) and level.creature_fits(e, to):
					await go(to.x, to.z, 0.4, 1.0)
					return
	if e.beside(me()) and e.state.mode != "leap": # too close to aim well
		var at := e.stand_for(me())
		if flat(me().global_position, at) > 0.6:
			await go(at.x, at.z, 0.5, 0.5)
			return
	var spots := e.aim_spots(who)
	if spots.is_empty():
		if me().gear == "hammer":
			say("Tie its legs, then I hit the crown!", "storm%d" % e.state.hp)
		elif e.state.mode in ["fall", "stun"]:
			say("Now the crown, quick!", "crown%d" % e.state.hp)
		await nap(0.1)
		return
	if await _aim_at(spots[0][0]):
		await nap(0.5)


# --- Cliffs that are climbed freely ---------------------------------------------------------

## One on the rock, one in the balloon, and at every ledge the other way round.
func _cliff() -> bool:
	var c := level as Cliff
	var w := c.section()
	var b := c.balloon()
	if w == null or who == w.climber():
		if b.near(who): # out of the basket, and aside, so the friend can get in
			if b.docked():
				var to := b.platform().global_position
				if b.aboard(who):
					await go(to.x + 0.5, to.z - 2.0, 0.4, 2.0)
				await go(to.x + 2.7, to.z - 2.4, 0.5, 3.0)
			return true
		if w == null:
			return false
		if not b.aboard(level.other(who)):
			say("I climb this part. You help me from the balloon", "rock%d" % w.part_no)
			return true
		if not _idle():
			await _my_rock(w)
		return true
	if not b.aboard(who):
		if b.state.stop % 2 == 0 and b.docked():
			var at := b.platform().global_position
			if b.aboard(w.climber()):
				say("This part is your climb. Hop out!", "out%d" % w.part_no)
				return true
			say("I help you from the balloon", "fly%d" % w.part_no)
			if me().global_position.y < at.y + 1.0 and flat(me().global_position, at) > 4.0 and w.part_no in [1, 3]:
				await walk(at.x, at.z - 2.4, 0.5)
			if absf(me().global_position.x - at.x) > 0.7:
				await go(at.x, me().global_position.z, 0.4, 4.0)
			await go(at.x, at.z + 0.2, 0.3, 4.0)
		return true
	if b.state.stop % 2 == 1:
		for p: Part in level.parts.values(): # an eagle comes first
			if p is Swooper and not p.aim_spots(who).is_empty():
				say("I get the eagle!", "eagle%d" % int(level.clock / 15.0))
				await _aim_at(p.id)
				return true
		if not _idle():
			await _my_help(w)
	return true


## On the rock: climb to where I have to wait, pull a lever, or go over the top.
func _my_rock(w: FreeWall) -> void:
	var s := w.now()
	var key: Array = [w.id] + s
	if not _calm(key):
		return
	var t := _token
	var mv: int = await _next(w.cl(), s, await _think(w.cl(), s))
	if mv < 0 or t != _token or key != [w.id] + w.now():
		return
	var n := w.cl().marks.length()
	var l := w.cl().levers.length()
	var alive := func(): return t == _token and is_inside_tree() and not level.done and not get_tree().paused
	if mv == w.cl().moves() - 1:
		var row := (w.cl().h - 1) * FreeWall.W
		var from := w.cell_at(me().grip) if me().cling else -1
		var goal := -1
		for i in range(row, row + FreeWall.W): # the closest hold right below the edge
			if w.cl().holds(i, w.state.s) and w.cl().area(s).has(i) and (goal < 0 or from >= 0 and absi(i - row - from % FreeWall.W) < absi(goal - row - from % FreeWall.W)):
				goal = i
		if goal >= 0 and await RockWalk.to_cell(me(), w, goal, alive):
			await RockWalk.over_top(me(), w, alive)
			say("I am up!", "up%d" % w.part_no)
	elif mv >= n + l:
		if await RockWalk.to_cell(me(), w, w.cl().stands[mv - n - l], alive):
			say("I wait here. You can move it now", "wait%d" % w.part_no)
	elif await RockWalk.to_cell(me(), w, w.cl().spot_of(w.cl().levers[mv - n]), alive):
		_use(w.id)
		await nap(0.4)
	_moved(mv, [w.id] + w.now())


## In the balloon: shoot the ring or hit the bolt that helps next.
func _my_help(w: FreeWall) -> void:
	var s := w.now()
	var key: Array = [w.id] + s
	if not _calm(key):
		return
	var mv: int = await _next(w.cl(), s, await _think(w.cl(), s))
	if mv < 0 or mv >= w.cl().marks.length() or key != [w.id] + w.now():
		return
	say("I shoot you a rope!" if me().gear == "bow" else "Watch the planks!", "help%d" % w.part_no)
	if await _aim_at("%s@%d" % [w.id, mv]):
		await wait_for(func(): return w.now() != s, 1.5)
		_moved(mv, [w.id] + w.now())


## Raises the tool, turns to the target and lets go, like a person.
func _aim_at(id: String, still := Callable()) -> bool:
	var where := func() -> Vector3: # it may be running
		for t: Array in level.targets(who):
			if t[0] == id:
				return t[1]
		return Vector3.INF
	if where.call() == Vector3.INF:
		return false
	level._raise.rpc(who, true, false)
	var ok := await wait_for(func():
		var spot: Vector3 = where.call()
		if spot == Vector3.INF or not me().aim_on:
			return true
		var d := spot - (me().global_position + Vector3(0, 1.4, 0))
		var yaw := atan2(d.x, d.z)
		me().aim_yaw = lerp_angle(me().aim_yaw, yaw, 0.14)
		me().aim_pitch = lerpf(me().aim_pitch, atan2(d.y, Vector2(d.x, d.z).length()), 0.14)
		return me().draw >= 1.0 and absf(angle_difference(me().aim_yaw, yaw)) < 0.05, 2.5)
	var at: Vector3 = where.call()
	ok = ok and at != Vector3.INF and me().aim_on and (not still.is_valid() or still.call())
	if me().aim_on:
		level._raise.rpc(who, false, ok)
	if ok:
		level._loose.rpc(who, at, id)
		await nap(0.7)
	return ok


# --- Climbing walls ------------------------------------------------------------------------

func _fetch_gear() -> void:
	var s: Part = level.parts["tool_" + who]
	if s.prompt(who) == "":
		return
	var p := s.global_position
	if await walk(p.x + 1.3, p.z, 0.4) or flat(me().global_position, p) < s.reach:
		_use(s.id)
		await nap(0.8)
		say({"hammer": "A hammer! I can use that", "bow": "A bow! I never miss", "shield": "A shield! Hide behind me", "staff": "Ooh, a frost staff!", "hook": "A hook! I can pull you", "blade": "It shines like the sun!"}[me().gear] if me().gear != "" else "Hm, it is stuck")


func _crag() -> Crag:
	return level.parts["wall_a" if level.stage == 0 else "wall_b"]


## Gets onto the wall once you are on it and climbs its part of the way.
func _wall() -> bool:
	var w := _crag()
	if w.solved():
		return false
	if w.on(who) and not w.on(level.other(who)) and w.state.round == 0 and w.cell(who) < Climb.W and _spoken.has("wall%d" % level.stage):
		await nap(1.5) # you stepped off again, so I do too
		if not w.on(level.other(who)) and w.on(who):
			w.tap(who, 3 + 4 * w.idx(who))
			await nap(0.3)
		return true
	if w.on(who):
		_spoken["wall%d" % level.stage] = true
		if w.on(level.other(who)) and not _idle():
			await _my_climb(w)
		return true
	if w.on(level.other(who)):
		await _mount()
		return true
	return false


## Its next step or tool move on the wall, if it is not waiting for you.
func _my_climb(w: Crag) -> void:
	if w.moving("orange") or w.moving("coral") or w.busy > 0.0 or w.state.get("won", 0) > w.state.round:
		return
	var key: Array = [w.state.round] + w.state.s
	if not _calm(key):
		return
	var s: Array = w.state.s.duplicate()
	var t := _token
	var way := await _think(w.pitch(), s)
	if t != _token or key != [w.state.round] + w.state.s or me().mount != w:
		return
	var mv: int = await _next(w.pitch(), s, way)
	if mv < 0:
		return
	if mv >= 8 and mv < 16:
		say({"hammer": "I hammer, hold on!", "bow": "I shoot!", "shield": "My shield helps you", "staff": "I freeze it", "hook": "My hook flies!", "blade": "Here comes the light"}[me().gear], "tool%d.%d" % [level.stage, w.state.round])
	if await _wall_step(mv):
		_moved(mv, [w.state.round] + w.state.s)


func _mount() -> void:
	var w := _crag()
	if w.on(who) or w.solved():
		return
	var at := w.to_global(w.spot(0, w.cell(who)))
	if await walk(at.x, at.z + 0.3, 0.5) or w.near(me().global_position) < 1.0:
		_use(w.id)
		await nap(0.4)


## One move on the wall, and wait until it is over.
func _wall_step(m: int) -> bool:
	var w := me().mount
	if w == null or not w.can(who, m):
		return false
	var c: int = w.state.c
	w.tap(who, m)
	return await wait_for(func(): return me().mount == null or w.state.c != c and not w.moving("orange") and not w.moving("coral") and w._lock[who] <= 0.0, 4.0)


func _wall_move(m: int, _i: int) -> void:
	_stay = true
	say(["On it!", "Got it!", "Here goes!"].pick_random())
	await _wall_step(m)


func _climb_to(i: int) -> void:
	_stay = true
	var w := me().mount
	if w == null or i == w.cell(who):
		return
	if who == "orange" and w.pitch()._shield_up(w.state.s[2]):
		say("I hold my %s up. Tell me to lower it first" % me().gear)
		return
	var path := w.pitch().path(w.state.s, who == "coral", i)
	if path == [-1]:
		var why := w.pitch().why(w.state.s, _toward(w.cell(who), i))
		say(why if why != "" and absi(Climb.at(i).x - Climb.at(w.cell(who)).x) + absi(Climb.at(i).y - Climb.at(w.cell(who)).y) == 1 else "I can't get there from here")
		return
	say(["Climbing!", "On my way", "Okay!"].pick_random())
	for m: int in path:
		if not await _wall_step(m):
			return


func _toward(a: int, b: int) -> int:
	var d := Climb.at(b) - Climb.at(a)
	return (0 if d.x > 0 else 1 if d.x < 0 else 2 if d.y > 0 else 3) + (4 if who == "coral" else 0)


func _climb_near() -> void:
	var w := me().mount
	if w == null:
		return
	var l := w.pitch()
	var goal := Climb.at(w.cell(level.other(who)))
	var best := w.cell(who)
	var best_d := 1e9
	for i in l.n:
		var d := Vector2(Climb.at(i) - goal).length()
		if d < best_d and l.path(w.state.s, who == "coral", i) != [-1]:
			best = i
			best_d = d
	if best == w.cell(who):
		say("This is as close as I get")
	else:
		await _climb_to(best)


func _wall_options() -> Array:
	var out := []
	var w := me().mount
	var ways := ["right", "left", "up", "down"]
	for q: Array in w.options(who):
		var word := {"hammer": "Hammer", "bow": "Shoot", "shield": "Bat you", "staff": "Freeze", "hook": "Hook", "blade": "Light"}[me().gear] as String
		var up := who == "orange" and w.pitch()._shield_up(w.state.s[2])
		if w.kind == "falls" and who == "orange":
			out.append(["Lower the shield" if up else "Raise the shield", _wall_move.bind(q[0], q[1]), "teal"])
		elif up:
			if out.is_empty():
				out.append(["Lower the blade", _wall_move.bind(q[0], q[1]), "teal"])
		else:
			out.append([word + " " + ways[q[0] & 3], _wall_move.bind(q[0], q[1]), "teal"])
	out.append(["Climb close to me", _climb_near])
	if w.pitch().can_fall(w.state.s, who == "coral"):
		out.append(["Climb down", _wall_move.bind(16 + w.idx(who), -1)])
	out.append(["Do you have an idea?", _idea, "gold"])
	out.append(["Go on", _go_on] if _pause else ["Wait here", _wait_here])
	return out


func _wall_idea() -> void:
	var w := me().mount
	if not w.on(level.other(who)):
		say("Get on the wall first, then we think")
		return
	say("Let me think...")
	var l := w.pitch()
	var s: Array = w.state.s.duplicate()
	var box := [[]]
	var id := WorkerThreadPool.add_task(func(): box[0] = l.solve(s))
	while not WorkerThreadPool.is_task_completed(id):
		await tick()
	WorkerThreadPool.wait_for_task_completion(id)
	if box[0].is_empty() or box[0][0] == -1:
		say("I see no way up from here. Let us go down and start over")
		return
	var m: int = box[0][0]
	if l.who(m) == who:
		say("How about this?")
		_stay = true
		await _wall_step(m)
		return
	var way: String = ["to the right", "to the left", "up", "down"][m & 3]
	if m >= 16:
		say("Your turn: let go and drop to the ledge")
	elif m < 8:
		say("Your turn: climb " + way)
	else:
		say("Your turn: use your %s %s" % [you().gear, way])


# --- Tutorial ------------------------------------------------------------------------------

## The friend shows how it is done, does their own part as in every challenge, and waits for you at every step.
func _tutorial() -> void:
	var lv := level as Tutorial
	var pt := level.parts
	var x := me().global_position.x
	var yours := you().global_position.x
	if not lv.here(): # only the way to the gate is left, and that is not open yet
		return
	match lv.now():
		"walk":
			if level.clock > 0.8:
				say("Hi! Come over to me!", "t_walk")
				_face_you("wave")
		"look":
			_face_you()
		"jump":
			for i in 2:
				var b: Array = Tutorial.BROOKS[i]
				if x < b[1]: # she jumps when you can see it: the tick and the big task are gone, and you are not far away
					await _at(b[0] - 1.9, -0.6)
					if i == 0 and lv.since < (3.6 if yours > b[0] - 5.0 else 14.0) or i == 1 and yours < b[0] - 3.2:
						_face_you("wave" if i == 1 else "")
						return
					if i == 0 and not _spoken.has("t_jump"):
						say("Jump, like me!", "t_jump")
						await nap(0.9)
					await _leap(b[0], b[1], -0.6)
					return
			await _at(Tutorial.BROOKS[1][1] + 2.4, -1.5)
			_face_you("wave")
		"hold":
			await _t_bridge(lv)
		"sign":
			if x < 45.0:
				await walk(49.6, 0.9, 0.5)
			elif lv.pointed != "" and pt.lock.state.s[0] < 0: # the last one you have tapped, also when you change your mind
				var id := lv.pointed
				var done := await press(id, func() -> bool: return lv.pointed == id)
				if not done and lv.pointed != id:
					return
				if lv.pointed == id:
					lv.pointed = ""
				await nap(0.6)
				level.objective_changed.emit()
				if not done:
					return
				var right: bool = pt.lock.solved() or pt.lock.state.get("won", 0) > 0
				lv.wrong += 0 if right else 1
				if not right: # for the right one there is the big tick
					say("Not this one. Look at your sign again")
			else:
				if yours > 42.0:
					say("I can't read your sign. Show me which one!", "t_sign")
				await _at(49.6, 0.9) # in front, so that nothing she says is before the signs
				_face_you()
		"help":
			await _at(57.0, -1.5)
			say("Hm, what now? Ask the compass!", "t_help")
			_face_you()
		"carry":
			if pt.plate.state.filled == "":
				if me().holding == "":
					say("I'll hold the bridge for you!", "t_hold")
					await hold("lever_b")
		"red":
			if x < 66.0: # you may still be standing at the plate: she comes in any case
				release()
				await walk(68.6, 0.2, 0.5)
				return
			if pt.apples.busy():
				say("Careful, apples!", "t_red")
				if pt.apples.ring.has(me().global_position, 0.4): # shows how it is done
					var to: Vector3 = pt.apples.ring.way_out(me().global_position, 0.8)
					await go(to.x, to.z, 0.3, 2.0)
				_face_you()
				return
			if x < 78.0 and yours > 71.0: # round you, not through you
				var side := -2.4 if you().global_position.z > 0.4 else 3.0
				if await walk(72.4, side, 0.6):
					await walk(79.8, side, 0.6)
			await _at(80.6, 1.8)
			_face_you("wave" if not lv.on_meadow() else "")
		"rescue": # she stands there and does not see the big apple
			if not pt.apples.busy() and not Tutorial.MEADOW.grow(-0.4).has_point(Vector2(x, me().global_position.z)):
				await walk(80.6, 1.8, 0.6)


## Runs over a bridge as long as it lies there. When somebody lets go of the lever, it stops at once instead of running into
## the water. True when it has arrived.
func _cross(b: Bridge, x: float, z: float) -> bool:
	var t := _token
	var time := 0.0
	while is_inside_tree() and t == _token and not level.done and time < 9.0:
		var d := Vector2(x - me().global_position.x, z - me().global_position.z)
		if d.length() < 0.4:
			break
		var fell := me().global_position.y < b.global_position.y - 0.5
		if fell or b.open < 0.96 and absf(me().global_position.x - x) > 0.8:
			me().move = Vector2.ZERO
			return false
		me().move = d.normalized() * clampf(d.length() * 1.7, 0.35, 1.0)
		await tick()
		time += get_physics_process_delta_time()
	me().move = Vector2.ZERO
	return absf(me().global_position.x - x) < 0.6


## You are over a water already and she is not, for example because both of you began this room again: she comes after
## you, whatever the lesson is by now.
func _catch_up() -> bool:
	var x := me().global_position.x
	var yours := you().global_position.x
	var pt := level.parts
	for i in 2:
		var b: Array = Tutorial.BROOKS[i]
		if x < b[1] and yours > b[1] + 0.3 and (level as Tutorial).lesson > 1:
			await _leap(b[0], b[1], -0.6)
			return true
	for q: Array in [[pt.bridge_a, Tutorial.BROOKS[2]], [pt.bridge_b, Tutorial.BROOKS[3]]]:
		if q[0].state.latched and x < q[1][1] + 0.4 and yours > q[1][1] + 0.3:
			release()
			await walk(q[1][1] + 1.3, 0.2, 0.5)
			return true
	return false


## Somebody may have pushed her behind the tent or into another corner without a way out. Then she hops onto the path, in the
## same part of the place: never over a water or through a gate.
func _free_herself() -> void:
	if level.clock < _looks_at or not me().is_on_floor():
		return
	_looks_at = level.clock + 1.0
	var x := me().global_position.x
	var path_at := Vector3.INF
	for q: Array in [[9.9, 3.5], [16.0, 13.5], [22.5, 19.4], [36.0, 26.4], [53.5, 42.6], [64.0, 56.6], [88.5, 70.6], [999.0, 91.0]]: # up to here: a free place
		if x < q[0]:
			path_at = Vector3(q[1], 1.05, 0.2)
			break
	var way := nav.get_point_path(_cell(x, me().global_position.z), _cell(path_at.x, path_at.z), true)
	if not way.is_empty() and way[-1].distance_to(Vector2(path_at.x, path_at.z)) < 1.2:
		_wedged = 0
		return
	_wedged += 1
	if _wedged > 2:
		_wedged = 0
		Fx.dust(level, me().global_position, 14)
		me().teleport(path_at)
		Fx.dust(level, path_at, 14)


## A bridge that stays down for good is a way like any other, also for her when she already stands on it.
func _lay_bridges() -> void:
	for id: String in ["bridge_a", "bridge_b"]:
		var b: Bridge = level.parts[id]
		if not b.state.latched or _laid.has(id):
			continue
		_laid[id] = true
		for cx in range(int(b.position.x) * 2 - 1, int(b.position.x + b.length) * 2 + 1):
			for cz in range(-2, 2):
				nav.set_point_solid(Vector2i(cx, cz), false)


## Goes there if she is not there already.
func _at(x: float, z: float) -> void:
	if flat(me().global_position, Vector3(x, 0, z)) > 0.8:
		await walk(x, z, 0.5)


## Stands and looks at you, and waves now and then when you have to come.
func _face_you(emote := "") -> void:
	var d := you().global_position - me().global_position
	me().move = Vector2.ZERO
	me().facing = lerp_angle(me().facing, atan2(d.x, d.z), 0.12)
	if emote != "" and me()._emote_left <= -1.6:
		me().do_emote(emote, 1.7)


## Runs up and jumps over the water between two banks.
func _leap(from: float, to: float, z: float) -> void:
	if me().global_position.x < from - 1.7 and not await walk(from - 1.9, z, 0.35):
		return
	var t := _token
	var time := 0.0
	while is_inside_tree() and t == _token and not level.done and time < 2.6 and me().global_position.x < to + 0.8:
		var p := me().global_position
		me().move = Vector2(1.0, clampf(z - p.z, -0.4, 0.4))
		me().jump_held = true
		if p.x > from - 0.5 and p.x < from + 0.1 and me().is_on_floor():
			me().press_jump()
		await tick()
		time += get_physics_process_delta_time()
	me().move = Vector2.ZERO


## You hold the lever, Coral runs across and puts a weight on the plate. Now the bridge stays down.
func _t_bridge(lv: Tutorial) -> void:
	var pt := level.parts
	var b: Array = Tutorial.BROOKS[2]
	if me().global_position.x < b[1]:
		if pt.lever_a.held():
			await _at(b[0] - 1.0, 0.2)
			if await wait_for(func(): return pt.bridge_a.open >= 1.0 or not pt.lever_a.held(), 4.0) and pt.lever_a.held():
				say("Thanks! I'm going across", "t_cross")
				if not await _cross(pt.bridge_a, b[1] + 1.4, 0.2):
					say("Don't let go while I am on it!")
			return
		await _at(b[0] - 1.3, 0.3)
		if you().global_position.x > 25.0:
			say("Hold it, then I can cross!", "t_lever")
		_face_you()
		return
	if pt.latch.state.filled == "":
		if me().carrying == "" and not await grab("w_latch"):
			return
		await walk(pos("latch").x, pos("latch").z + 1.15, 0.4)
		_use("w_latch")
		await nap(0.3)
		return
	say("Done! The bridge stays down", "t_done")
	await _at(b[1] + 3.0, -1.2)
	_face_you("wave")


# --- Creek Crossing ------------------------------------------------------------------------

func _creek_bridge() -> bool:
	var pt := level.parts
	if pt.bridge.state.latched:
		if me().holding == "lever_a":
			release()
		return false
	var far := me().global_position.x > 14.0
	if far:
		if pt.w_latch.state.at == "held" and pt.w_latch.state.by == level.other(who):
			return false
		if me().carrying != "w_latch":
			say("I look for the weight that fits the plate", "latch")
			await walk(19.5, 5.2, 0.4)
			await go(19.5, 8.9, 0.3)
			await go(pos("w_latch").x + signf(19.5 - pos("w_latch").x) * 0.9, 9.3, 0.3)
			await grab("w_latch")
			await go(19.5, 8.9, 0.3)
			await go(19.5, 4.8, 0.3)
		if me().carrying == "w_latch":
			await walk(pos("latch").x, pos("latch").z - 1.15, 0.4)
			_use("w_latch")
			await nap(0.3)
		return true
	if pt.lever_a.state.by == level.other(who): # you hold it, so I cross
		await walk(6.9, 0.4, 0.4)
		if await wait_for(func(): return (pt.bridge as Bridge).open >= 1.0, 5.0):
			say("Thanks! I'm going across", "cross")
			await _cross(pt.bridge, 15.6, 0.3)
		return true
	if me().holding == "lever_a":
		return true
	if _stay or level.clock < 2.5 or flat(you().global_position, pos("lever_a")) < 1.7:
		return _stay
	say("I hold the bridge. You go and find the right weight!", "bridge")
	await hold("lever_a")
	return true


func _come_down() -> void:
	if me().global_position.y > 3.0:
		await go(44.6, -4.0, 0.4)
		await go(44.6, 0.6, 0.4)


func _creek_lift() -> bool:
	var c := level as Creek
	var lever: Part = c.parts.lift_lever
	if not _shared.has("b_f" + who[0]) and me().global_position.y < 2.0:
		var b: Board = c.parts["b_f" + who[0]]
		await walk(b.global_position.x, b.global_position.z - 1.2, 0.9)
		_share(b)
		return true
	if lever.state.only != who:
		if _idle() or c.delivered() >= 4 or you().carrying != "":
			return false
		say("You run the lift now. I know which crate comes next", "deliver%d" % c.delivered())
		await _freight(c.order.cfg.answer[c.delivered()])
		return true
	# my turn at the lever: read what you need from where you stand
	await _come_down()
	var on := you().platform_id == "lift"
	var above := you().global_position.y > 3.0
	var load_: String = you().carrying
	var for_below: bool = load_ in ["f0", "f1"]
	var up := (on and not for_below) or (not on and above)
	if up and me().holding == "":
		say("Up you go!", "up%d" % c.delivered())
		await hold("lift_lever")
	elif not up and me().holding != "":
		await nap(0.35)
		release()
	elif me().holding == "" and flat(me().global_position, Vector3(30.8, 1, 1.4)) > 1.2:
		say("I run the lift. Step on it when you are ready", "run%d" % c.delivered())
		await walk(30.8, 1.4, 0.6)
	return true


## Fetch freight crate k and bring it to its plate. You work the lift.
func _freight(k: int) -> void:
	var c := level as Creek
	var lift: Mover = c.parts.lift
	_stay = true
	if c.parts.lift_lever.state.only == who:
		say("It is my turn at the lift, you carry this time")
		_stay = false
		return
	if c.parts["f%d" % k].state.at == "socket":
		say("That one is already in place")
		return
	say("I bring the %s" % Glyphs.NAMES[k])
	var had := me().carrying == "f%d" % k
	if me().carrying != "" and not had:
		_drop()
	if k < 2:
		if me().global_position.y < 3.0 and not had:
			if not await _ride_up(lift):
				return
		if not had:
			await go(pos("f%d" % k).x, -5.6, 1.0)
			if not await grab_high("f%d" % k):
				return
		await go(34.5, -4.6)
		say("Lift up please, then let go")
		if not await wait_for(func(): return lift.at.x > 0.99, 60.0): return
		await go(34.5, -1.5)
		if not await wait_for(func(): return lift.at.x < 0.01, 60.0): return
		await go(37.0, -0.4)
	else:
		await _come_down()
		if not had and not await grab("f%d" % k):
			return
		if me().global_position.y < 3.0 and not await _ride_up(lift):
			return
	var s := pos("s%d" % k)
	if s.y > 3.0:
		await go(s.x, s.z + 1.25)
	else:
		await walk(s.x, s.z - 1.25, 0.35)
	if me().carrying != "":
		_use(me().carrying)
	await nap(0.4)
	_stay = false


func grab_high(id: String) -> bool:
	await go(pos(id).x + signf(34.5 - pos(id).x) * 0.9, pos(id).z + 0.3, 0.3)
	_use(id)
	await nap(0.15)
	return me().carrying == id


func _ride_up(lift: Mover) -> bool:
	for attempt in 6:
		await walk(37.0, 0.9, 0.4)
		await go(37.2, -1.2)
		say("Let the lift come down for me", "down%d" % attempt)
		if not await wait_for(func(): return lift.at.x < 0.01, 60.0): return false
		if not await go(34.5, -1.5): return false
		say("I am on. Lift me up!")
		if not await wait_for(func(): return lift.at.x > 0.99 or me().platform_id != "lift", 90.0): return false
		if me().global_position.y > 3.0:
			await go(34.5, -4.6)
			return true
	return false


func _creek_water() -> bool:
	var pt := level.parts
	var mx := me().global_position.x
	var yx := you().global_position.x
	var ferry: Mover = pt.ferry
	if mx < 57.5:
		if yx < 57.5:
			if me().platform_id == "ferry" and you().platform_id != "ferry" and flat(you().global_position, pos("k0")) < 2.2:
				if await wait_for(func(): return ferry.at.x > 0.99, 4.0):
					await go(59.4, 0.4)
				return true
			if you().platform_id == "ferry":
				if me().platform_id == "ferry":
					await go(49.6, 0.6)
				say("I turn the wheel for you", "k0")
				if await hold("k0"):
					await wait_for(func(): return you().global_position.x > 57.8, 25.0)
					release()
				return true
			if flat(you().global_position, pos("k0")) < 2.2:
				say("I ride first. Hold the wheel!", "ride")
				if ferry.at.x < 0.01:
					await walk(50.3, 0.0, 0.4)
					await go(52.5, 0.0)
				return true
			return false
		say("Free the wheel over there and bring me across", "stuck")
		if me().platform_id == "ferry" or ferry.at.x < 0.01:
			if me().platform_id != "ferry":
				await walk(50.3, 0.0, 0.4)
				await go(52.5, 0.0)
			if ferry.at.x > 0.99:
				await go(59.4, 0.4)
			return true
		return true
	if yx < 57.5: # I am over, you are not
		if pt.k1.state.locked:
			await walk(60.6, -3.5, 0.4)
			if pt.release.prompt(who) != "":
				_use("release")
			await nap(0.4)
			return true
		if you().platform_id == "ferry":
			await nap(0.4)
			if await hold("k1"):
				await wait_for(func(): return you().global_position.x > 57.8 or you().platform_id != "ferry", 25.0)
				await nap(0.3)
				release()
		elif ferry.at.x > 0.01:
			say("I send the ferry back to you", "back")
			if await hold("k1"):
				await wait_for(func(): return ferry.at.x < 0.01, 10.0)
				release()
		return true
	var r: SlideFerry = pt.raft
	var a := r.to_global(r.cell_pos(r.logic().start()))
	if r.solved():
		if mx < Creek.EXIT_X:
			var l := r.logic()
			var b := r.to_global(r.cell_pos([l.cfg.to.x, l.cfg.to.y]))
			await go(b.x, b.z, 0.4)
			await go(Creek.EXIT_X + 0.7, b.z, 0.3)
			await walk(Creek.EXIT_X + 2.2, b.z, 0.5) # round whatever stands there
			return true
		return false
	if r.aboard(who):
		say("I steer %s, you steer %s" % (["east and west", "north and south"] if who == "orange" else ["north and south", "east and west"]), "raft")
		if r.aboard(level.other(who)) and not _idle():
			await _my_move(r)
		return true
	if you().platform_id == "raft" or flat(you().global_position, a) < 4.0:
		if me().platform_id != "raft":
			await walk(63.2, a.z, 0.4)
		if r.state.s == r.logic().start():
			await go(a.x + 0.3, a.z + (0.35 if who == "orange" else -0.35), 0.25)
		return true
	return false


# --- Floodworks: canals -----------------------------------------------------------------------

func _island(p: Vector3) -> int:
	if absf(p.y - 1.0) > 0.3:
		return -1
	for n in 8:
		var c := Machines.Canal.island(n)
		if absf(p.x - 31.0 - c.x) < 2.3 and absf(p.z - c.y) < 2.3:
			return n
	return -1


## Neighbours that can be reached right now: [island, edge].
func _open_edges(n: int) -> Array:
	var out := []
	var c := (level as Floodworks).canals.cfg
	var lv: Array = level.parts.canal.state.s
	for e: Array in c.edges:
		if n in [e[0], e[1]] and (e[2] < 0 or lv[e[2]] == e[3]):
			out.append([e[1] if e[0] == n else e[0], e])
	return out


func _cross_to(goal: int) -> void:
	_stay = true
	var n := _island(me().global_position)
	if n < 0:
		return
	var from := {n: -1} # shortest way over what is open now
	var queue := [n]
	while not queue.is_empty() and not from.has(goal):
		var at: int = queue.pop_front()
		for e: Array in _open_edges(at):
			if not from.has(e[0]):
				from[e[0]] = at
				queue.append(e[0])
	if not from.has(goal):
		say("I can't get there. The water is not right")
		return
	if goal != n:
		say("Crossing!")
	var path := []
	var k := goal
	while k != n:
		path.push_front(k)
		k = from[k]
	for next: int in path:
		if not await _step(n, next):
			return
		n = next


func _step(a: int, b: int) -> bool:
	var p := Machines.Canal.island(a) + Vector2(31, 0)
	var q := Machines.Canal.island(b) + Vector2(31, 0)
	if mini(a, b) == 0 and maxi(a, b) == 4:
		return await go(p.x - 1.4, p.y + 1.2) and await go(30.6, p.y + 1.2) and await go(30.6, q.y + 1.2) and await go(q.x - 1.2, q.y + 1.2)
	if p.y == q.y:
		var d := signf(q.x - p.x)
		return await go(p.x + d * 1.4, p.y + 0.9, 0.25) and await go(q.x - d * 1.4, q.y + 0.9, 0.25)
	var d := signf(q.y - p.y)
	return await go(p.x + 0.9, p.y + d * 1.4, 0.25) and await go(q.x + 0.9, q.y - d * 1.4, 0.25)


func _canals() -> bool:
	var x := me().global_position.x
	var home := 0 if who == "orange" else 4
	if x < 31.0:
		var c := Machines.Canal.island(home) + Vector2(31, 0)
		await walk(30.4, c.y + 1.2, 0.5)
		await go(c.x - 1.2, c.y + 1.2, 0.4)
		return true
	if x > 66.8:
		return false
	if you().global_position.x > 60.0 and (x > 65.0 or _island(me().global_position) in [3, 7]):
		await go(67.5, me().global_position.z, 0.5)
		return true
	if not _idle():
		await _my_crossing()
	return true


## Turns its wheel or goes one island on, but only while you stand safely on one.
func _my_crossing() -> void:
	var m: Machine = level.parts.canal
	var a := _island(level.players.orange.global_position)
	var b := _island(level.players.coral.global_position)
	var key: Array = [a, b] + m.state.s
	if not _calm(key) or a < 0 or b < 0 or you().platform_id != "" or m.busy > 0.0:
		return
	var l: Logic = (level as Floodworks).canals
	if l.won(key):
		return
	var way := await _think(l, key)
	if key != [_island(level.players.orange.global_position), _island(level.players.coral.global_position)] + m.state.s:
		return
	var mv: int = await _next(l, key, way)
	if key != [_island(level.players.orange.global_position), _island(level.players.coral.global_position)] + m.state.s:
		return
	if mv < 0:
		return
	var at: int = key[0 if who == "orange" else 1]
	var e: int = mv % (Puzzles.Canals.EDGES.size() + 1)
	if e == Puzzles.Canals.EDGES.size():
		say("I turn the wheel", "wheel")
		var same := func() -> bool: return key == [_island(level.players.orange.global_position), _island(level.players.coral.global_position)] + m.state.s
		if not await press("canal_v%d" % at, same): # never while you are on the way across
			if same.call():
				_rest = level.clock + 2.0
			return
		await wait_for(func(): return key.slice(2) != m.state.s, 1.5)
	else:
		var ed: Array = l.cfg.edges[e]
		await _step(at, ed[1] if ed[0] == at else ed[0])
	_moved(mv, [_island(level.players.orange.global_position), _island(level.players.coral.global_position)] + m.state.s)


# --- Skyrail: twin carts ------------------------------------------------------------------------

func _carts() -> bool:
	var m: Machines.TwinCarts = level.parts.carts
	var k := 0 if who == "orange" else 1
	var l := m.logic()
	if m.solved():
		if me().global_position.z > -5.0:
			var b := m.to_global(m.at(k, l.cfg.to[k].x, l.cfg.to[k].y))
			await go(b.x, b.z, 0.4)
			await go(b.x, -6.4, 0.4)
			return true
		return false
	var cart := m.platform_n(k).global_position
	if me().platform_id == "carts#%d" % k and maxf(absf(me().global_position.x - cart.x), absf(me().global_position.z - cart.z)) < 1.0:
		say("I am on my cart. I steer %s" % ("east and west" if k == 0 else "north and south"), "cart")
		if you().platform_id == "carts#%d" % (1 - k) and not _idle():
			await _my_move(m)
		return true
	if m.state.s != l.start():
		return true
	var a := m.to_global(m.at(k, l.cfg.from[k].x, l.cfg.from[k].y))
	if absf(me().global_position.x - a.x) > 0.9: # board from the open south side
		if not await walk(a.x, 8.3, 0.4):
			return true
	await go(a.x, a.z, 0.3)
	return true


# --- Glow Grove: stepping stones -------------------------------------------------------------------

## The field I have to cross next, or null when I am through.
func _field() -> Machines2.StoneField:
	for id: String in ["stones_a", "stones_b"]:
		var f: Machines2.StoneField = level.parts[id]
		if me().global_position.x < f.global_position.x + f.f().cfg.w * 2.0 - 0.1:
			return f
	return null


## A way over stones known to hold; diagonal steps are fine.
func _known_way(f: Machines2.StoneField, goal: Callable) -> Array:
	var w: int = f.f().cfg.w
	var here := f.cell_of(me().global_position)
	var back := {}
	var queue := []
	if here >= 0:
		back[here] = -1
		queue.append(here)
	else:
		for y in f.f().cfg.h:
			back[y * w] = -1
			queue.append(y * w)
		queue.sort_custom(func(a, b): return absf(f.to_global(f.at(a)).z - me().global_position.z) < absf(f.to_global(f.at(b)).z - me().global_position.z))
	while not queue.is_empty():
		var m: int = queue.pop_front()
		if goal.call(m):
			var out := []
			while m != -1:
				out.push_front(m)
				m = back[m]
			return out
		for k: int in f.f().around(m):
			if not back.has(k) and (f.state.s[k] == 1 or k % w == 0 or k % w == w - 1):
				back[k] = m
				queue.append(k)
	return []


func _hop_along(f: Machines2.StoneField, way: Array) -> bool:
	for m: int in way:
		var p := f.to_global(f.at(m))
		if not await go(p.x, p.z, 0.4, 4.0):
			return false
	return true


func _stones() -> bool:
	if _stay:
		return true
	var f := _field()
	if f == null:
		return false
	var w: int = f.f().cfg.w
	var x0 := f.global_position.x
	var x1 := x0 + w * 2.0
	var y := you().global_position
	if y.x > x0 - 3.0 and y.x < x1 and not _idle() and await _my_stone(f):
		return true
	if y.x < x0 - 0.3:
		if me().global_position.x < x0 and flat(me().global_position, y) > 3.0:
			await walk(minf(y.x + 0.8, x0 - 0.9), y.z + 1.2, 0.7)
		return true
	say("We take turns: I step on one new stone, then you", "stones")
	if y.x > x1:
		var way := _known_way(f, func(m): return m % w == w - 1)
		if way.is_empty() or not await _hop_along(f, way):
			return true
		await go(x1 + 1.3, me().global_position.z, 0.4, 4.0)
		return true
	var at := f.cell_of(y)
	var way := _known_way(f, func(m): return m == at or f.f().around(m).has(at))
	if way.size() > 1 or f.cell_of(me().global_position) < 0 and way.size() > 0:
		await _hop_along(f, way)
	else:
		await nap(0.2)
	return true


## Steps on one new stone that must hold by the numbers, then it is your turn.
func _my_stone(f: Machines2.StoneField) -> bool:
	var s: Array = f.state.s.duplicate()
	if not _calm([f.id] + s):
		return false
	if _lead >= 1:
		_your_turn()
		return false
	var l := f.f()
	var w: int = l.cfg.w
	var stood := range(s.size()).filter(func(m): return s[m] == 1)
	var box := [[[], []]]
	var id := WorkerThreadPool.add_task(func(): box[0] = l.deduce(stood))
	while not WorkerThreadPool.is_task_completed(id):
		await tick()
	WorkerThreadPool.wait_for_task_completion(id)
	var sure: Array = box[0][0].filter(func(m): return s[m] == 0)
	if sure.is_empty(): # the first column always holds and shows more numbers
		sure = range(0, s.size(), w).filter(func(m): return s[m] == 0)
	sure = sure.filter(func(m): return not _known_way(f, func(k): return l.around(k).has(m)).is_empty())
	if sure.is_empty() or f.state.s != s:
		_your_turn()
		return false
	var goal: int = sure.reduce(func(a, b): return a if a % w > b % w else b)
	say("This one must hold", "sure" + f.id)
	var way := _known_way(f, func(k): return l.around(k).has(goal))
	await _hop_along(f, way + [goal])
	await wait_for(func(): return f.state.s[goal] != 0, 1.5)
	_moved(goal, [f.id] + f.state.s)
	return true


func _try_stone(f: Machines2.StoneField, m: int) -> void:
	_stay = true
	var way := _known_way(f, func(k): return k == m or f.f().around(k).has(m))
	if way.is_empty():
		say("I can't reach that stone yet")
		return
	say("Are you sure? Okay!" if f.state.s[m] == 0 else "Going!")
	if way[-1] != m:
		way.append(m)
	await _hop_along(f, way)
	await nap(0.5)


func _stone_tip() -> void:
	var f := _field()
	for id: String in ["stones_a", "stones_b"]:
		var g: Machines2.StoneField = level.parts[id]
		if you().global_position.x < g.global_position.x + g.f().cfg.w * 2.0:
			f = g
			break
	if f == null:
		say("We are across!")
		return
	var stood := range(f.state.s.size()).filter(func(m): return f.state.s[m] == 1)
	if stood.is_empty():
		say("The first column always holds. Step on it and read the numbers")
		return
	var d := f.f().deduce(stood)
	var w: int = f.f().cfg.w
	if d[0].is_empty():
		say("Step on more stones at the edge first, then I can tell")
	else:
		var m: int = d[0].reduce(func(a, b): return a if a % w > b % w else b)
		say("Row %d, place %d must hold. The numbers leave no other way" % [m / w + 1, m % w + 1])
