class_name Guide
extends Node
## Shows a thing in the world, on this phone only: a chunky arrow hops over it, small blocks turn round it on the floor,
## and glowing footsteps lead there when it is far. The colour says whose turn it is, gold means both of you.
## While nothing is marked it sleeps.
##
## It gets names of parts (with * for many), or: mate, gate, gold (the golden thing of a boss), boss, wall, clue (my sign),
## board (the sign that explains), machine, restart, balloon, carts, goal (a place in the tutorial), and idea: the next good move. That one is worked
## out on another thread, at a boss it comes from the boss's own plan. It shows one step and never the whole solution.

## One marked thing.
class Mark:
	var at := Callable() ## where it stands now; Vector3.INF when it is gone
	var high := 1.6 ## the arrow hops so far above that
	var wide := 0.8 ## how far the blocks are from its middle, 0 for none
	var floor_ := 0.06 ## how high above its foot they lie: things like tiles are flat themselves
	var upright := false ## the thing is on a wall, so the blocks turn round it there
	var col := UI.GOLD
	var id := "" ## the part, if it is one


const NEAR := 4.5 ## closer than this it needs no footsteps
const STEPS := 14
const GAP := 0.60
const MOST := 5 ## so many things at once
const INK := Color(0.23, 0.10, 0.07)
const CORNERS: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]

static var _shapes := {} ## the meshes by name and colour
static var _late: Array[int] = [] ## thinking that was still going on when its level was left

var level: Level
var marks: Array[Mark] = []
var pic := "" ## the thing as a picture, for the arrow at the edge of the screen
var left := 0.0 ## seconds
var button := "" ## this button on the screen is meant: use, gear or jump
var _names := PackedStringArray()
var _deep := false ## the next good move may be worked out
var _t := 0.0
var _again := 0.0
var _there := 0.0 ## seconds you have been at the thing
var _arrows: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _steps: MultiMeshInstance3D
var _grid: AStarGrid2D
var _path := PackedVector3Array()
var _path_for := Vector3.INF
var _path_at := Vector3.INF
var _brain: Companion ## knows the puzzles. It only thinks here: it is never in the level
var _want := {} ## which crate or weight belongs where...
var _want_for := [] ## ...as long as they lie like this
var _job := -1 ## the task that is thinking...
var _box: Array = [] ## ...what it has found...
var _key: Array = [] ## ...and for which state
var _step_key: Array = [] ## the state for which a step is shown...
var _step_move := -1 ## ...which one that is...
var _step_mine := false ## ...and if it is yours to make
var _shut: Array[Vector2i] = [] ## squares of the way on which something solid stood last time
var _planks := {} ## squares over the water, where a bridge lies now
var _boxes: Array[Rect2] = [] ## everything solid that stands on the ground, seen from above
var _solids: Array = [] ## everything solid, looked up when something begins to light up


func _ready() -> void:
	process_mode = PROCESS_MODE_PAUSABLE
	set_process(false)
	for id in _late.duplicate():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_late.erase(id)


func _exit_tree() -> void:
	if _job >= 0:
		_late.append(_job)
		_job = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_brain):
		_brain.free()


# --- Showing and hiding ----------------------------------------------------------------------------

## Marks things for so many seconds. deep: "idea" is the next good move; otherwise it is only the place of the puzzle.
## False when there is nothing to show.
func show(names: PackedStringArray, seconds := 7.0, deep := true, picture := "") -> bool:
	_names = names
	_deep = deep
	pic = picture
	left = seconds
	_t = 0.0
	_there = 0.0
	_again = 0.4
	_key = []
	_step_key = []
	_step_move = -1
	_solids = []
	button = ""
	_path_for = Vector3.INF
	marks = []
	_look()
	if marks.is_empty() and _job < 0 and button == "":
		left = 0.0
		return false
	set_process(true)
	return true


func stop() -> void: left = minf(left, 0.25)


func thinking() -> bool: return _job >= 0 and marks.is_empty()
func asked() -> bool: return _deep ## SHOW ME, and not only the light for a new task
func is_about(names: PackedStringArray) -> bool: return _names == names


## Where the first marked thing is, or Vector3.INF.
func first() -> Vector3: return Vector3.INF if marks.is_empty() else marks[0].at.call()


func _process(delta: float) -> void:
	left -= delta
	_t += delta
	if _job >= 0 and WorkerThreadPool.is_task_completed(_job):
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
		_look()
	_again -= delta
	if _again <= 0.0:
		_again = 0.35
		_look()
	if left <= 0.0 or level.done:
		_hide()
		return
	var me := level.me().get_global_transform_interpolated().origin
	var cam := level.cam.global_position
	var grow := minf(minf(_t / 0.22, left / 0.22), 1.0)
	grow = maxf(sin(grow * PI * 0.62) / sin(PI * 0.62), 0.001)
	for i in MOST:
		var on := i < marks.size()
		var at: Vector3 = marks[i].at.call() if on else Vector3.INF
		on = on and at != Vector3.INF
		if i >= _arrows.size():
			if not on:
				break
			_arrows.append(_new_mesh())
			_rings.append(_new_mesh())
		_arrows[i].visible = on
		_rings[i].visible = on and marks[i].wide > 0.0
		if not on:
			continue
		var m := marks[i]
		var hop := absf(sin((_t + i * 0.13) * 4.2))
		var top := at + Vector3(0, m.high + 0.16 + hop * 0.42, 0)
		var k := grow * clampf(top.distance_to(cam) / 11.0, 0.85, 2.4) # far away it is bigger, so it can be seen
		var a := _arrows[i]
		a.mesh = _shape("arrow", m.col)
		a.global_transform = Transform3D(Basis(Vector3.UP, atan2(cam.x - top.x, cam.z - top.z) + 0.34 * sin(_t * 2.1)).scaled(Vector3(k * (1.12 - 0.12 * hop), k * (0.86 + 0.14 * hop), k)), top)
		if m.wide > 0.0:
			var r := _rings[i]
			r.mesh = _shape("ring", m.col)
			var w := m.wide * (1.0 + 0.07 * sin(_t * 4.2)) * grow
			var turn := Basis(Vector3.UP, _t * 0.9).scaled(Vector3(w, 1.0, w))
			r.global_transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * turn, at + Vector3(0, 0, 0.12)) if m.upright else Transform3D(turn, at + Vector3(0, m.floor_, 0))
	_walk(me, first() if not marks.is_empty() and marks[0].col != Props.who_color(level.other(level.active)) else Vector3.INF, grow)
	var to := first()
	if to != Vector3.INF and Vector2(to.x - me.x, to.z - me.z).length() < 1.5 and absf(to.y - me.y) < 1.6:
		_there += delta
		if _there > 1.6: # you have found it
			left = minf(left, 0.3)


func _hide() -> void:
	left = 0.0
	marks = []
	button = ""
	for n: Node3D in _arrows + _rings:
		n.visible = false
	if _steps:
		_steps.visible = false
	set_process(false)


# --- What is meant ---------------------------------------------------------------------------------

## Finds the things again: they move, somebody takes them, and the next good move changes with every one.
func _look() -> void:
	var who := level.active
	var found: Array[Mark] = []
	button = ""
	if "idea" in _names:
		if _deep:
			found = _idea(who)
			if found.is_empty() and _job >= 0:
				return # still thinking, so what is marked stays
		elif not level.fighting():
			found = _place_of_puzzle(who)
	if found.is_empty() and button == "":
		for n in _names:
			if n != "idea":
				found.append_array(find(n, who))
	if found.size() > MOST:
		found.resize(MOST)
	if found.size() == 2 and _names.has("h1"): # the footsteps lead to the handle that is closer
		var me := level.me().global_position
		found.sort_custom(func(a, b): return a.at.call().distance_to(me) < b.at.call().distance_to(me))
	marks = found


## The things that a name stands for.
func find(n: String, who: String) -> Array[Mark]:
	var out: Array[Mark] = []
	var mate := level.other(who)
	var p := level.parts
	match n:
		"":
			pass
		"mate":
			out.append(_explorer(mate))
		"gold":
			var b := level.boss()
			if b:
				out.append(_spot(func(): return b.rig.gold_at() if is_instance_valid(b) else Vector3.INF, 0.6, 0.0, UI.GOLD)) # right over it: on the floor below, the arrow would be inside the animal
			else:
				return find("boss", who)
		"boss":
			var k := level.pack()
			var c: Creature = null if k else p.get("boss", p.get("storm"))
			for id: String in k.waves.slice(k.state.wave).reduce(func(all, w): return all + w, []) if k else []: # also who comes next: the ram after the wolves
				if not p[id].over():
					c = p[id]
					break
			if c:
				out.append(_spot(func(): return c.heart() - Vector3(0, 1.8, 0) if is_instance_valid(c) and not c.over() else Vector3.INF, 4.3, 1.9, UI.GOLD))
		"gate":
			var g := _gate()
			if g:
				out.append(_part(g, UI.GOLD))
		"goal":
			var t := level as Tutorial
			if t and t.goal() != Vector3.INF:
				out.append(_spot(t.goal, 1.8, 1.1, UI.GOLD))
		"machine":
			var m := machine()
			if m:
				return _heart_of(m, who)
		"restart":
			for q: Part in p.values():
				if q is Knob and q.machine == machine() and q.index < 0:
					out.append(_part(q, UI.GOLD))
		"wall":
			out = _wall(who)
		"balloon":
			if level is Cliff:
				var b := (level as Cliff).balloon()
				out.append(_spot(func(): return b.platform().global_position, 2.6, 1.3, UI.GOLD))
		"carts":
			for m: Part in p.values():
				if m is Machines.TwinCarts:
					var k := 0 if who == "orange" else 1
					out.append(_spot(func(): return m.platform_n(k).global_position, 1.9, 1.1, Props.who_color(who)))
		"board", "clue":
			for q: Part in p.values():
				if q is Board and not q.has_meta("gone") and q.get_meta("stage", -1) == level.stage and (q.only == "" if n == "board" else q.only == who):
					out.append(_part(q, UI.GOLD if q.only == "" else Props.who_color(q.only)))
			if n == "clue" and out.is_empty():
				return find("board", who)
			var me := level.me().global_position
			out.sort_custom(func(a, b): return a.at.call().distance_to(me) < b.at.call().distance_to(me))
			out = out.slice(0, 1)
		_:
			n = n.replace("_me", "_" + who).replace("_mate", "_" + mate)
			for id: String in p:
				if id in ["h1", "h2"] and p[id].state.get("by", "") == mate: # your friend has that handle, you need the other one
					continue
				if out.size() < MOST and id.match(n) and not p[id].has_meta("gone") and not (p[id] is GearStand and p[id].state.get("taken", false)):
					out.append(_part(p[id], _colour(p[id], who)))
	return out


func _gate() -> Gate:
	if level.stage == 2 and level.puzzle_done(2) and level.parts.has("gate_boss") and not level.solved(2):
		return level.parts.gate_boss
	return level.parts.get("gate_%d" % level.stage, level.parts.get("gate_" + "abc"[clampi(level.stage, 0, 2)]))


## What the task of this puzzle speaks of: the green dock, the lamp house, your buttons. It says nothing about the way there.
func _heart_of(m: Machine, who: String) -> Array[Mark]:
	var at := m.view_at if m.view_at != Vector3.ZERO else m.global_position
	var k := 0 if who == "orange" else 1
	if m is SlideFerry:
		if not (m as SlideFerry).aboard(who):
			return [_part(m, UI.GOLD)]
		at = m.to_global((m as SlideFerry).cell_pos([m.rounds[0].cfg.to.x, m.rounds[0].cfg.to.y]))
	elif m is Machines.TwinCarts:
		if level.players[who].platform_id != "%s#%d" % [m.id, k]:
			return find("carts", who)
		var to: Vector2i = m.rounds[0].cfg.to[k]
		at = m.to_global((m as Machines.TwinCarts).at(k, to.x, to.y))
	elif m is Machines.MirrorField:
		at = m.to_global((m as Machines.MirrorField).at(m.logic().cfg.prism, 1.6))
		return [_spot(func(): return at, 1.9, 0.0, UI.GOLD)]
	elif m is Machines2.StoneField:
		at = m.to_global(Vector3(m.rounds[0].cfg.w, 0, m.rounds[0].cfg.h) * (Machines2.StoneField.CELL * 0.5))
	elif m is Machines2.GolemMap: # the green field; a button of yours would look like the next good move
		at = m.to_global((m as Machines2.GolemMap).cell(m.logic().cfg.goal))
		return [_spot(func(): return at, 1.0, 1.0, UI.GOLD)]
	elif m is Machines2.FlowerRings: # the picture at the back
		at = m.to_global(Vector3(0, 3.0, -5.2))
		return [_spot(func(): return at, 1.1, 0.0, UI.GOLD)]
	elif m is Machines.Canal: # the far bank, not the water in the middle
		at = Vector3(67.5, 1.0, 0.0)
	return [_spot(func(): return at, 1.9, 1.5, UI.GOLD)]


## The first machine of this stage that is not solved yet.
func machine() -> Machine:
	if level is Grove and level.stage == 1: # a pond is never solved, one just gets across
		return _mind(level.active)._field()
	for q: Part in level.parts.values():
		if q is Machine and q.get_meta("stage", -1) == level.stage and not (q as Machine).solved() and not (q is Floodworks.ShiftTank) and not (q is FreeWall):
			return q
	return null


## Where the puzzle of this stage is, without saying anything about it.
func _place_of_puzzle(who: String) -> Array[Mark]:
	if level is Tutorial: # an arrow in the middle of three signs would look like the answer
		return []
	if level is Creek and level.stage == 0:
		return find("scale_*", who)
	if level is Creek and level.stage == 1:
		return find("lift", who)
	if level is Switchworks and level.stage == 0:
		return find("bay*", who)
	if level is Floodworks and level.stage == 2:
		return find("pan*", who)
	if level is Ascent and level.stage != 1:
		return _wall(who)
	return find("machine", who)


func _wall(who: String) -> Array[Mark]:
	if level is Cliff:
		var w := (level as Cliff).section()
		if w:
			return [_spot(func(): return Vector3(w.global_position.x, w.global_position.y, w.global_position.z + 0.9), 2.4, 1.2, Props.who_color(w.climber()))]
		return []
	var c: Crag = level.parts.get("wall_a" if level.stage == 0 else "wall_b")
	if c == null or c.solved() or level.players[who].mount:
		return []
	return [_spot(func(): return c.to_global(c.spot(0, c.cell(who))), 2.2, 0.9, Props.who_color(who))]


## Whose thing is this? Without an owner it belongs to whoever reads the task.
func _colour(q: Part, who: String) -> Color:
	var by := ""
	if q is Knob or q is Board:
		by = q.only
	elif q is GearStand:
		by = "orange" if q.id.ends_with("orange") else "coral"
	elif q is Gate or q.id in ["h1", "h2"]:
		return UI.GOLD
	return Props.who_color(by if by != "" else who)


func _spot(at: Callable, high: float, wide: float, col: Color) -> Mark:
	var m := Mark.new()
	m.at = at
	m.high = high
	m.wide = wide
	m.col = col
	return m


func _explorer(who: String) -> Mark:
	var p: Player = level.players[who]
	return _spot(func(): return p.get_global_transform_interpolated().origin if is_instance_valid(p) else Vector3.INF, 2.7, 0.0 if p.mount or p.cling else 0.75, Props.who_color(who) if not level is Tutorial else UI.GOLD) # there red has to mean danger and nothing else


func _part(q: Part, col: Color) -> Mark:
	if q is Mover or q is SlideFerry:
		var n := level.platform_node(q.id)
		return _spot(func(): return n.global_position if is_instance_valid(n) else Vector3.INF, 1.8, 1.7, col)
	if q is Machine:
		return _heart_of(q, level.active)[0]
	var box := _size(q)
	var mid := Vector3(box.get_center().x, 0, box.get_center().z).limit_length(1.5)
	var out := _spot(func(): return q.global_position + mid if is_instance_valid(q) and not q.has_meta("gone") else Vector3.INF,
		clampf(box.end.y, 0.2, 4.0) + 0.3, clampf(maxf(box.size.x, box.size.z) * 0.5 + 0.22, 0.62, 2.0), col)
	out.id = q.id
	if q is GearStand: # over the name of the tool
		out.high = 3.0
	if box.end.y < 0.5: # flat on the floor: the blocks lie on it
		out.floor_ = box.end.y + 0.06
		out.wide = minf(out.wide, 0.75)
	return out


## Something on a wall.
func _on_wall(at: Vector3, wide: float, col: Color) -> Mark:
	var m := _spot(func(): return at, wide + 0.1, wide, col)
	m.upright = true
	return m


## How big a thing is, seen from its own place.
static func _size(q: Node3D) -> AABB:
	var out := AABB()
	for n: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not n.is_visible_in_tree() or n.has_meta("soft") or n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var b := n.global_transform * n.get_aabb()
		b.position -= q.global_position
		out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


# --- The next good move ----------------------------------------------------------------------------

func _mind(who: String) -> Companion:
	if _brain == null:
		_brain = Companion.new()
	_brain.level = level
	_brain.who = who
	return _brain


func _idea(who: String) -> Array[Mark]:
	var mine := Props.who_color(who)
	var p := level.players[who] as Player
	if level.fighting():
		return _fight(who)
	if p.mount:
		return _crag(p.mount, who)
	if level is Cliff and level.stage != 1:
		return _cliff(who)
	if level is Ascent and level.stage != 1:
		return _wall(who)
	if level is Creek and level.stage == 1:
		return _freight(level, who)
	var load_ := _loads(who)
	if not load_.is_empty() or button != "":
		return load_
	var m: Machine = machine()
	if level is Floodworks and level.stage == 2: # the last bit of water
		m = level.parts.shift
	if m == null and not _step_key.is_empty(): # the last step is made: the light goes out
		left = minf(left, 0.3)
	if m == null or m.busy > 0.0 or m.state.get("won", 0) > m.state.get("round", 0):
		return marks
	if m is Machines2.StoneField:
		return _stone(who)
	if m is SlideFerry and not (m as SlideFerry).aboard(who):
		return [_part(m, mine)]
	if m is FrogPond and p.seat == null: # first onto the frog
		return [_part((m as FrogPond).saddles[TeamLogic.FOUR.find(who)], mine)]
	if m is Machines.TwinCarts and p.platform_id != "%s#%d" % [m.id, 0 if who == "orange" else 1]:
		return find("carts", who)
	var s: Array = m.state.s.duplicate()
	if m is Machines.Canal:
		var mind := _mind(who)
		var on := [mind._island(level.players.orange.global_position), mind._island(level.players.coral.global_position)]
		var me := 0 if who == "orange" else 1
		if on[me] < 0 and p.global_position.x < 31.0: # its first island
			var c := Machines.Canal.island(me * 4)
			return [_spot(func(): return Vector3(31.0 + c.x, 1.0, c.y), 2.0, 1.4, mine)]
		if on[1 - me] < 0:
			return find("mate", who)
		if on[me] < 0:
			return marks
		s = on + s
	if m is Floodworks.ShiftTank:
		return _water(m, who)
	var way: Variant = _solved(m.logic(), s, [m.id, m.state.round] + s)
	if way == null:
		return []
	if way.is_empty():
		return []
	if way[0] == -1:
		return find("restart", who)
	var i := m.logic().early(s, way, who)
	var mv: int = way[maxi(i, 0)]
	var by := m.logic().who(mv)
	if i < 0 and m.logic().who(way[0]) == "": # a start button is always yours
		by = ""
	if _made([m.id, m.state.round] + s, mv, by == "" or by == who):
		return marks
	if m is FrogPond:
		return [_rider(m, mv)]
	if m is TossField:
		return _tossed(m, mv, by, who)
	if m is YearField:
		var q := m.part_for(mv)
		var there: Array[Mark] = [_spot(func(): return q.global_position if is_instance_valid(q) else Vector3.INF, 2.6 if mv < 8 else 2.0, 0.9 if mv < 8 else 1.2, Props.who_color(by))]
		if by != who:
			there.append(_explorer(by))
		return there
	if m is SpotField:
		var to: Array[Mark] = [_place(m, mv, Props.who_color(by))]
		if by != who:
			to.append(_explorer(by))
		return to
	var out: Array[Mark] = []
	if m is Machines.Canal:
		var at: int = s[0 if by == "orange" else 1]
		var e: int = mv % 10
		if e < 9:
			var ed: Array = m.logic().cfg.edges[e]
			var c := Machines.Canal.island(ed[1] if ed[0] == at else ed[0])
			out.append(_spot(func(): return Vector3(31.0 + c.x, 1.0, c.y), 2.0, 1.4, Props.who_color(by)))
		else:
			out = find("canal_v%d" % at, by)
	elif level.free_aim() and by != "": # a plank is hit from afar
		for t: Array in level.targets(by):
			if t[0] == "%s@%d" % [m.id, mv]:
				out.append(_on_wall(t[1], 0.85, Props.who_color(by)))
	else:
		var k := _knob(m, mv)
		if k:
			out.append(_part(k, Props.who_color(by if by != "" else who)))
	if by != "" and by != who: # it is the friend's turn: the friend, and what they need
		out.append(_explorer(by))
	return out


## One step is shown and no more: when you have made it, the light goes out, or one press would lead through a whole round.
## The same button once more is still the same step, and a move of your friend does not count.
func _made(state: Array, move: int, mine: bool) -> bool:
	if not _step_key.is_empty() and state != _step_key and _step_mine and move != _step_move:
		left = minf(left, 0.3)
		return true
	_step_key = state
	_step_move = move
	_step_mine = mine
	return false


## Solves a puzzle on another thread. null while it is still thinking.
func _solved(l: Logic, s: Array, key: Array) -> Variant:
	if key == _key:
		return _box[0] if _job < 0 else null
	if _job >= 0: # something older is still being worked out
		return null
	_key = key
	_box = [[]]
	var box := _box
	_job = WorkerThreadPool.add_task(func(): box[0] = l.solve(s))
	return null


## Whoever has to do something on the frog: over their seat, not over the stone on the shore.
func _rider(m: FrogPond, i: int) -> Mark:
	return _spot(func(): return m.saddles[i].place().origin if is_instance_valid(m) else Vector3.INF, 2.0, 0.6, Props.who_color(TeamLogic.FOUR[i]))


## The baby on its heap of snow; and later the place where it has to land, with whoever throws and whoever catches it.
func _tossed(m: TossField, mv: int, by: String, who: String) -> Array[Mark]:
	var out: Array[Mark] = []
	if mv < 4:
		out.append(_spot(func(): return m.mound.global_position if is_instance_valid(m) else Vector3.INF, 1.5, 0.8, Props.who_color(by)))
	elif mv >= 8:
		var c := m.t().aim(m.state.s[0], (mv - 8) / 16, (mv - 8) / 4 % 4)
		var them: String = TeamLogic.FOUR[(mv - 8) % 4]
		out.append(_spot(func(): return m.stand_at(c) if is_instance_valid(m) else Vector3.INF, 2.0, 1.0, Props.who_color(them)))
		if them != by and them != who:
			out.append(_explorer(them))
	if by != who or mv >= 4 and mv < 8:
		out.append(_explorer(by))
	return out


## Where somebody has to stand, or on whose shoulders they have to climb.
func _place(m: SpotField, mv: int, col: Color) -> Mark:
	var q := m.part_for(mv)
	return _spot(func(): return q.global_position if is_instance_valid(q) else Vector3.INF, 2.6 if q is Shoulders else 2.0, 0.75 if q is Shoulders else 1.0, col)


static func _find_knob(parts: Dictionary, m: Machine, index: int) -> Knob:
	if m.part_for(index):
		return m.part_for(index) as Knob
	for q: Part in parts.values():
		if q is Knob and q.machine == m and q.index == index:
			return q
	return null


func _knob(m: Machine, mv: int) -> Knob: ## 99 is CHECK
	return _find_knob(level.parts, m, 99 if (m is Machines.CipherWall or m is Machines2.GolemMap) and mv == m.logic().moves() - 1 else mv)


## In a fight the boss itself knows what helps next.
func _fight(who: String) -> Array[Mark]:
	var b := level.boss()
	if b == null: # the storm eagle, or wolves
		var out: Array[Mark] = []
		for t: Array in level.targets(who):
			var id: String = t[0]
			out.append(_spot(func(): return _target(who, id), 0.8, 0.0, Props.who_color(who)))
		if out.is_empty(): # nothing for your tool: is it your friend's turn?
			var other := level.other(who)
			for t: Array in level.targets(other).slice(0, 1):
				var id: String = t[0]
				return [_spot(func(): return _target(other, id), 0.8, 0.0, Props.who_color(other)), _explorer(other)]
			return find("boss", who)
		out.resize(mini(out.size(), 2))
		return out
	var mate := level.other(who)
	if b is Digmore and b.state.mode == "dig" and (level.ai == "" or level.clock - float(b.state.told) < Digmore.TELL): # only the friend knows it
		return find("mate", who)
	var lead := level.ai != "" or who == "orange"
	var out := _step(b, b.plan(who, lead), who)
	if out.is_empty() and button == "":
		out = _step(b, b.plan(mate, not lead), mate)
		button = ""
		if not out.is_empty():
			out.append(_explorer(mate))
	return out


func _target(who: String, id: String) -> Vector3:
	for t: Array in level.targets(who):
		if t[0] == id:
			return t[1]
	return Vector3.INF


## One small step of BossPlay as a mark, or as a button on the screen.
func _step(b: Boss, s: Array, who: String) -> Array[Mark]:
	var col := Props.who_color(who)
	match s[0]:
		"go", "put", "leap":
			var at: Vector3 = s[1]
			return [_spot(func(): return at, 1.7, 0.8, col)]
		"near", "hold", "press", "turn", "grab":
			if s[1] == "boss_gold":
				return find("gold", who)
			if level.parts.has(s[1]):
				return [_part(level.parts[s[1]], col)]
		"aim":
			var id: String = s[1]
			button = "gear"
			if _target(who, id) != Vector3.INF:
				return [_spot(func(): return _target(who, id), 0.8, 0.0, col)]
		"keep", "tap":
			button = "gear"
		"hop":
			button = "jump"
	return []


## On a wall where both climb block by block.
func _crag(w: Crag, who: String) -> Array[Mark]:
	var mate := level.other(who)
	if not w.on(mate):
		return find("mate", who)
	if w.moving(who) or w.moving(mate) or w.busy > 0.0 or w.state.get("won", 0) > w.state.round:
		return marks
	var l := w.pitch()
	var s: Array = w.state.s.duplicate()
	var way: Variant = _solved(l, s, [w.id, w.state.round] + s)
	if way == null or way.is_empty() or way[0] == -1:
		return []
	var i := l.early(s, way, who)
	var mv: int = way[maxi(i, 0)]
	var by := l.who(mv)
	if _made([w.id, w.state.round] + s, mv, by == who):
		return marks
	var to: int = l.step(s, mv)[w.idx(by)] if mv < 8 or mv >= 16 else w._mark(mv)
	if to < 0:
		to = s[w.idx(by)]
	var at := w.to_global(w.face_of(w.state.round, to, 0.3))
	if mv >= 8 and mv < 16 and by == who:
		button = "gear"
	var out: Array[Mark] = [_on_wall(at, 0.72, Props.who_color(by))]
	if by != who:
		out.append(_explorer(by))
	return out


## At the free walls of Eagle Cliff.
func _cliff(who: String) -> Array[Mark]:
	var c := level as Cliff
	var w := c.section()
	var b := c.balloon()
	if w == null:
		return []
	if who != w.climber() and not b.aboard(who):
		return find("balloon", who)
	if who == w.climber() and b.near(who):
		return find("wall", who)
	var s := w.now()
	var l := w.cl()
	var way: Variant = _solved(l, s, [w.id] + s)
	if way == null or way.is_empty() or way[0] == -1:
		return []
	var i := l.early(s, way, who)
	var mv: int = way[maxi(i, 0)]
	var by := l.who(mv)
	if _made([w.id] + s, mv, by == who):
		return marks
	var at := Vector3.ZERO
	var n := l.marks.length()
	if mv < n:
		at = w.mark_point(mv)
		if by == who:
			button = "gear"
	elif mv < n + l.levers.length():
		at = w.point(w.middle(l.spot_of(l.levers[mv - n])))
	elif mv < l.moves() - 1:
		at = w.point(w.middle(l.stands[mv - n - l.levers.length()])) + Vector3(0, 0.6, 0)
	else:
		at = Vector3(w.global_position.x if level.players[by].cling == null else level.players[by].global_position.x, w.ledge(), w.global_position.z)
	var out: Array[Mark] = [_on_wall(at, 0.75, Props.who_color(by))]
	if by != who:
		out.append(_explorer(by))
	return out


## Creek Crossing: which crate comes next on the lift.
func _freight(c: Creek, who: String) -> Array[Mark]:
	if c.delivered() >= 4:
		return []
	if c.parts.lift_lever.state.only == who:
		return find("lift_lever", who)
	var k: int = c.order.cfg.answer[c.delivered()]
	return find(("s%d" if level.players[who].carrying == "f%d" % k else "f%d") % k, who)


## Loose crates and weights: one that is not in its place yet, or the place of the one you carry.
func _loads(who: String) -> Array[Mark]:
	var lie: Array = [level.stage]
	for q: Part in level.parts.values():
		if q is Weight and q.get_meta("stage", -1) == level.stage:
			lie.append([q.state.at, q.state.get("on", "")])
	if lie != _want_for or lie.size() == 1: # sharing them out takes a moment, so only when something has moved
		_want_for = lie
		_want = _mind(who)._loads()
	var want := _want
	var hand: String = level.players[who].carrying
	if want.is_empty():
		return []
	if want.has(hand):
		return [_part(level.parts[want[hand]], Props.who_color(who))]
	if hand != "": # nobody needs this one
		button = "use"
		return []
	var me := level.me().global_position
	var best := ""
	for id: String in want:
		var st: Dictionary = level.parts[id].state
		if st.at == "held" or st.at == "scale" and st.on == want[id]:
			continue
		if best == "" or level.parts[id].global_position.distance_to(me) < level.parts[best].global_position.distance_to(me):
			best = id
	if best == "":
		return []
	return [_part(level.parts[best], Props.who_color(who))]


## Floodworks: the water between the two platforms, when all weights are in place.
func _water(m: Machine, _who: String) -> Array[Mark]:
	var need: int = (level as Floodworks).balance.cfg.targets[0]
	for id: String in (level.parts.pan0 as Machines.Scale).load_ids():
		need -= int((level.parts[id] as Weight).shape.substr(1))
	if m.state.s[0] == need:
		return []
	var k := _knob(m, 0 if m.state.s[0] < need else 1)
	if k == null:
		return []
	return [_part(k, _colour(k, k.only))]


## Stepping stones: one that has to hold by the numbers you two have seen.
func _stone(who: String) -> Array[Mark]:
	var mind := _mind(who)
	var f := mind._field()
	if f == null:
		return find("mate", who)
	var l := f.f()
	var s: Array = f.state.s.duplicate()
	var key: Array = [f.id] + s
	if key != _key:
		if _job >= 0:
			return []
		_key = key
		_box = [[]]
		var box := _box
		var stood := range(s.size()).filter(func(m): return s[m] == 1)
		_job = WorkerThreadPool.add_task(func(): box[0] = l.deduce(stood)[0])
	if _job >= 0:
		return []
	var w: int = l.cfg.w
	var sure: Array = _box[0].filter(func(m): return s[m] == 0 and not mind._known_way(f, func(k): return l.around(k).has(m)).is_empty())
	if sure.is_empty(): # the first column always holds and shows more numbers
		sure = range(0, s.size(), w).filter(func(m): return s[m] == 0)
	if sure.is_empty():
		return []
	var goal: int = sure.reduce(func(a, b): return a if a % w > b % w else b)
	var at := f.to_global(f.at(goal))
	return [_spot(func(): return at, 1.5, 0.95, Props.who_color(who))]


# --- How it looks -------------------------------------------------------------------------------------

func _new_mesh() -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.top_level = true
	add_child(n)
	return n


## A mesh without shadows and light, in three tones and with a dark outline, like the pictures of the menus.
static func _shape(what: String, c: Color) -> Mesh:
	var key := what + c.to_html()
	if _shapes.has(key):
		return _shapes[key]
	var b := []
	var core := [] ## only the big boxes: the rim goes round these
	var lit := c.lightened(0.45)
	var dark := c.darkened(0.24)
	var rim := 0.05
	match what:
		"arrow": # points down, its tip is at 0
			var y := 0.0
			for w: float in [0.26, 0.62, 0.98]:
				core.append([Vector3(0, y + 0.10, 0), Vector3(w, 0.20, 0.40), c])
				b.append([Vector3(-w * 0.5 + 0.055, y + 0.10, 0), Vector3(0.12, 0.202, 0.408), lit])
				b.append([Vector3(w * 0.5 - 0.045, y + 0.10, 0), Vector3(0.10, 0.202, 0.408), dark])
				y += 0.20
			core.append([Vector3(0, 0.89, 0), Vector3(0.44, 0.58, 0.40), c])
			b.append([Vector3(-0.165, 0.88, 0), Vector3(0.12, 0.56, 0.408), lit])
			b.append([Vector3(0.175, 0.88, 0), Vector3(0.10, 0.56, 0.408), dark])
			b.append([Vector3(0, 1.14, 0), Vector3(0.436, 0.11, 0.414), lit])
			b.append([Vector3(-0.35, 0.575, 0), Vector3(0.27, 0.07, 0.414), lit]) # the upper edge of the head
			b.append([Vector3(0.345, 0.575, 0), Vector3(0.27, 0.07, 0.414), lit])
			rim = 0.075
		"ring":
			for i in 10:
				var d := Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0))
				b.append([d, Vector3(0.20, 0.09, 0.20), lit if i % 2 == 0 else c])
			rim = 0.04
		"foot": # the sole of a boot, goes along -Z
			var rows := [2, 4, 4, 4, 2, 0, 3, 3]
			for i in rows.size():
				if rows[i] > 0:
					b.append([Vector3(0, 0, (i - 3.5) * 0.062), Vector3(rows[i] * 0.062, 0.05, 0.0625), lit])
			rim = 0.035
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.disable_fog = true
	var behind: StandardMaterial3D = m.duplicate() # only the far side of slightly larger boxes: a rim all round
	behind.cull_mode = BaseMaterial3D.CULL_FRONT
	var out := Vox.mesh(core + b, 0.0, m)
	var more := Vector3(rim * 2.0, rim * 2.0, -0.02) if what == "arrow" else Vector3(rim * 2.0, -0.01, rim * 2.0) # not toward you, or it would draw lines between the boxes
	var hull := Vox.mesh((core if core else b).map(func(q): return [q[0], q[1] + more, INK]), 0.0, behind)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, hull.surface_get_arrays(0))
	out.surface_set_material(out.get_surface_count() - 1, behind)
	_shapes[key] = out
	return out


## Footsteps from you toward the thing; a wave of light runs along them.
func _walk(me: Vector3, to: Vector3, grow: float) -> void:
	var p := level.me()
	var far := Vector2(to.x - me.x, to.z - me.z).length() if to != Vector3.INF else 0.0
	if far < NEAR or absf(to.y - me.y) > 1.4 or p.mount or p.cling or p.platform_id != "" or level.fighting() or machine() is Machines.Canal: # the next island is always just one crossing away
		if _steps:
			_steps.visible = false
		return
	if _path_for.distance_to(to) > 1.0 or _path_at.distance_to(me) > 2.5:
		_path_for = to
		_path_at = me
		_path = _way(me, to)
	if _steps == null:
		_steps = MultiMeshInstance3D.new()
		_steps.multimesh = MultiMesh.new()
		_steps.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_steps.multimesh.mesh = _shape("foot", Props.who_color(level.active))
		_steps.multimesh.instance_count = STEPS
		_steps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_steps.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_steps.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 100, 800))
		_steps.top_level = true
		add_child(_steps)
	_steps.visible = _path.size() > 1
	_steps.multimesh.visible_instance_count = mini(_path.size(), STEPS)
	for i in mini(_path.size(), STEPS):
		var at := _path[i]
		var d := (_path[i + 1] - at if i + 1 < _path.size() else at - _path[i - 1]) if _path.size() > 1 else Vector3.FORWARD
		d.y = 0.0
		if d.length() < 0.01:
			d = Vector3.FORWARD
		d = d.normalized()
		var side := Vector3(-d.z, 0, d.x) * (0.17 if i % 2 else -0.17)
		var wave := maxf(sin(_t * 5.0 - i * 0.75), 0.0)
		var k := grow * clampf(_t * 9.0 - i, 0.0, 1.0) * (1.0 + 0.28 * wave) * (1.0 if at.distance_to(me) > 0.8 else 0.001)
		_steps.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)).scaled(Vector3(k, 1.0, k)), at + side + Vector3(0, 0.05 + 0.08 * wave, 0)))


## The squares of the way from here to there. Empty when there is none now. open: it begins with one you can walk straight to.
func _route(from: Vector3, to: Vector3, open := false) -> Array[Vector2i]:
	if _grid == null:
		_grid = AStarGrid2D.new()
		var r := Rect2i()
		for c: Vector2i in level._way:
			r = Rect2i(c, Vector2i.ONE) if r.size == Vector2i.ZERO else r.merge(Rect2i(c, Vector2i.ONE))
		_grid.region = r
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
		_grid.fill_solid_region(r, true)
		for c: Vector2i in level._way:
			_grid.set_point_solid(c, false)
	_mark_solid()
	var a := _open_cell(from) if open else _free_cell(from, from)
	var b := _free_cell(to, from)
	return [] as Array[Vector2i] if a == Vector2i.MAX or b == Vector2i.MAX else _grid.get_id_path(a, b)


## As far as one can walk on the way there in a straight line, round posts and over bridges: that is where the hand of the
## tutorial pushes the stick. The thing itself when nothing is in between.
func toward(from: Vector3, to: Vector3) -> Vector3:
	var cells := _route(from, to, true)
	if cells.size() < 2 or _clear(from, to):
		return to
	var middle := Vector2(cells[0]) + Vector2(0.5, 0.5) # right behind a stone it goes to the middle of the free square first
	var least := 1 if middle.distance_to(Vector2(from.x, from.z)) < 0.35 else 0
	for i in range(cells.size() - 1, least - 1, -1):
		var q := Vector3(cells[i].x + 0.5, to.y, cells[i].y + 0.5)
		if i == least or _clear(from, q):
			return q
	return to


## The closest free square one can walk straight to. Between two crates the closest of all may be behind one of them.
func _open_cell(from: Vector3) -> Vector2i:
	var own := Vector2i(floori(from.x), floori(from.z))
	if _grid.is_in_boundsv(own) and not _grid.is_point_solid(own):
		return own
	var near := []
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var c := own + Vector2i(dx, dz)
			if _grid.is_in_boundsv(c) and not _grid.is_point_solid(c):
				near.append([Vector2(c.x + 0.5 - from.x, c.y + 0.5 - from.z).length(), c])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for q: Array in near:
		if _clear(from, Vector3(q[1].x + 0.5, from.y, q[1].y + 0.5)):
			return q[1]
	return near[0][1] if not near.is_empty() else Vector2i.MAX


## Can one run straight to the right from here, jump over the water and land? before: so far it is to the water
func free_run(from: Vector3, before: float, over: float) -> bool:
	if _boxes.is_empty():
		_route(from, from)
	var edge := from + Vector3(before, 0, 0)
	return _clear(from, edge, false) and _clear(edge, edge + Vector3(over, 0, 0), false)


func _clear(from: Vector3, to: Vector3, dry := true) -> bool:
	var a := Vector2(from.x, from.z)
	var d := Vector2(to.x, to.z) - a
	var side := d.normalized().orthogonal() * 0.3
	for i in range(1, ceili(d.length() / 0.3) if dry else 0):
		for s: float in [-1.0, 1.0]:
			var q := a + d * i * 0.3 / d.length() + side * s * minf(i * 0.4, 1.0) # whoever begins on the very edge has water beside him
			var c := Vector2i(floori(q.x), floori(q.y))
			if not level._way.has(c) and not _planks.has(c): # water
				return false
	for r in _boxes: # where the explorer would bump into something, except into the thing itself
		if dry and r.grow(0.15).has_point(a + d):
			continue
		var wide := r.grow(0.34)
		if wide.has_point(a): # already at it: along it and away from it is fine
			var off := a - a.clamp(r.position, r.end)
			if off != Vector2.ZERO:
				if d.normalized().dot(off.normalized()) < -0.2:
					return false
			elif from.y < level.terrain.height(a.x, a.y) + 0.25 and d.dot(r.get_center() - a) > 0.0: # who stands on top gets down on every side
				return false
			continue
		for i in 4:
			var p := wide.position + wide.size * CORNERS[i]
			var q := wide.position + wide.size * CORNERS[(i + 1) % 4]
			if Geometry2D.segment_intersects_segment(a, a + d, p, q) != null:
				return false
	return true


## Places for the feet along the ground that belongs to the way.
func _way(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var cells := _route(from, to)
	if cells.size() < 2: # there is no way there now: better no footsteps than some that end at the water
		return out
	var line := PackedVector2Array([Vector2(from.x, from.z)])
	for c in cells.slice(1):
		line.append(Vector2(c.x + 0.5, c.y + 0.5))
	for i in 2: # corners get round
		var soft := PackedVector2Array([line[0]])
		for j in line.size() - 1:
			soft.append(line[j].lerp(line[j + 1], 0.25))
			soft.append(line[j].lerp(line[j + 1], 0.75))
		soft.append(line[-1])
		line = soft
	var gone := 0.0
	var next := 1.0
	for i in line.size() - 1:
		var long := line[i].distance_to(line[i + 1])
		while gone + long >= next and out.size() < STEPS:
			var q := line[i].lerp(line[i + 1], (next - gone) / maxf(long, 0.001))
			var y := level.terrain.height(q.x, q.y) if level.on_way(Vector3(q.x, 0, q.y)) else 1.0 # on the bridge
			if absf(y - from.y) < 0.8 and q.distance_to(Vector2(to.x, to.z)) > 0.9:
				out.append(Vector3(q.x, y, q.y))
			next += GAP
		gone += long
	return out


## Signs, buttons, hedges, a sleeping animal: the feet go round everything solid. The bridge is a way while it is down.
func _mark_solid() -> void:
	for c in _shut:
		_grid.set_point_solid(c, false)
	_shut.clear()
	_boxes.clear()
	_planks.clear()
	for b: Bridge in level.parts.values().filter(func(p): return p is Bridge):
		var at := Vector2i(floori(b.position.x), floori(b.position.z))
		for x in range(at.x - 1, at.x + ceili(b.length) + 1):
			for z in range(at.y - 1, at.y + 1):
				if _grid.is_in_bounds(x, z) and not level._way.has(Vector2i(x, z)):
					_grid.set_point_solid(Vector2i(x, z), not b.state.down)
					if b.state.down:
						_planks[Vector2i(x, z)] = true
	if _solids.is_empty():
		_solids = level.find_children("*", "CollisionShape3D", true, false).filter(func(s): return not level.terrain.is_ancestor_of(s))
	for s: CollisionShape3D in _solids:
		var body := s.get_parent() as CollisionObject3D
		if s.disabled or s.shape == null or body == null or body.collision_layer & (Level.BUMP | Level.BEAST) == 0:
			continue
		var box := s.global_transform * _box_of(s.shape)
		var ground := level.terrain.height(box.get_center().x, box.get_center().z)
		if box.position.y < ground + 1.3 and box.end.y > ground + 0.3:
			_boxes.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
		for x in range(ceili(box.position.x - 0.85), floori(box.end.x - 0.15) + 1): # the middle of the square is within 35 cm of it
			for z in range(ceili(box.position.z - 0.85), floori(box.end.z - 0.15) + 1):
				var c := Vector2i(x, z)
				if not _grid.is_in_boundsv(c) or _grid.is_point_solid(c):
					continue
				var y := level.terrain.height(x + 0.5, z + 0.5)
				if box.position.y < y + 1.3 and box.end.y > y + 0.3:
					_grid.set_point_solid(c)
					_shut.append(c)


static func _box_of(s: Shape3D) -> AABB:
	var h := Vector3.ZERO
	if s is BoxShape3D:
		h = s.size * 0.5
	elif s is CylinderShape3D or s is CapsuleShape3D:
		h = Vector3(s.radius, s.height * 0.5, s.radius)
	elif s is SphereShape3D:
		h = Vector3.ONE * s.radius
	elif s is ConvexPolygonShape3D and not s.points.is_empty():
		var out := AABB(s.points[0], Vector3.ZERO)
		for p: Vector3 in s.points:
			out = out.expand(p)
		return out
	return AABB(-h, h * 2.0)


## The square metre of the way closest to a place, on the side of `near` if there are several.
func _free_cell(at: Vector3, near: Vector3) -> Vector2i:
	var c := Vector2i(floori(at.x), floori(at.z))
	var best := Vector2i.MAX
	var least := 1e9
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var q := c + Vector2i(dx, dz)
			if not _grid.is_in_boundsv(q) or _grid.is_point_solid(q):
				continue
			var d := Vector2(q.x + 0.5 - at.x, q.y + 0.5 - at.z).length() + 0.15 * Vector2(q.x + 0.5 - near.x, q.y + 0.5 - near.z).length()
			if d < least:
				least = d
				best = q
	return best
