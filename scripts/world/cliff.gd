class_name Cliff
extends Ascent
## Challenge 9, Eagle Cliff. Orange has a hammer and two pegs, Coral a bow with
## one rope. In between, snowballs roll over planks into marked baskets.

const LAMPS := [Vector3(1.0, 1, -4.0), Vector3(22.6, 1, 6.4), Vector3(26.4, 16, -18.6), Vector3(49.6, 16, -5.6), Vector3(53.4, 16, -15.4), Vector3(76.2, 16, -5.6), Vector3(54, 46, -22.4), Vector3(80.4, 46, -30.0)]

var _eagle: Node3D
var _wings: Array[Node3D] = []
var _air := 0.0


func _init() -> void:
	rule = "cliff"
	tools = {"orange": "hammer", "coral": "bow"}
	look = {"floor": ["grass", "crag", "snow"], "cliff": "crag", "hill": "crag", "ledge": "grass", "top": "snow", "edge": "crag"}


func title() -> String: return "Eagle Cliff"
func free_aim() -> bool: return true


# --- Climbing: one on the rock, one in the balloon --------------------------------------

## Five sections, and who climbs them. After each one the two change places.
const SECTIONS := [
	["swap1", "orange", 14.5, 1, -5], ["swap2", "coral", 14.5, 7, -7],
	["swap3", "orange", 66.5, 16, -17], ["swap4", "coral", 66.5, 25, -19], ["swap5", "orange", 66.5, 34, -21]]
## Stops of the two balloons: dock, view, dock, view ... and away when it is no longer needed.
const STOPS := [
	[Vector3(9.4, 1.1, 2.6), Vector3(14.5, 3.4, 6.6), Vector3(14.5, 7.03, -3.7), Vector3(14.5, 10.6, 5.6), Vector3(14.5, 16.03, -5.7), Vector3(14.5, 3.4, 6.6)],
	[Vector3(60.0, 16.1, -8.4), Vector3(66.5, 19.8, -5.4), Vector3(66.5, 25.03, -15.7), Vector3(66.5, 28.8, -6.6), Vector3(66.5, 34.03, -17.7), Vector3(66.5, 39.2, -8.0), Vector3(66.5, 46.03, -19.7), Vector3(66.5, 28.0, -9.0)]]

var cliffs: Array[FreeWall] = []


func _cliffs(room: int) -> void:
	var mine: Array[FreeWall] = []
	for i in ([0, 1] if room == 0 else [2, 3, 4]):
		var q: Array = SECTIONS[i]
		var rows: Array = Clings.DATA[q[0]]
		var w := FreeWall.new()
		w.part_no = i + 1
		w.begin([Cling.from(rows[rng.randi_range(0, rows.size() - 1)], q[1])])
		add_part(w, "wall_%d" % (i + 1), Vector3(q[2], q[3], q[4]))
		mine.append(w)
		cliffs.append(w)
	var b := Balloon.new()
	b.sections = mine
	b.stops.assign(STOPS[0 if room == 0 else 1])
	var e := Swooper.new()
	add_part(e, "eagle_a" if room == 0 else "eagle_b", Vector3(14.5 if room == 0 else 66.5, 24 if room == 0 else 40, 4), {"mode": "away", "to": Vector3.ZERO, "hit": false})
	if room == 2:
		_boss()
	add_part(b, "balloon_a" if room == 0 else "balloon_b", Vector3.ZERO, {"stop": 0})


func basket_at(p: Vector3) -> String:
	for id: String in ["balloon_a", "balloon_b"]:
		if parts.has(id) and (parts[id] as Balloon).holds_in(p):
			return id
	return ""


## The storm eagle waits on the summit.
func _boss() -> void:
	var e := StormEagle.new()
	add_part(e, "storm", Vector3(65, 46, -26), {"mode": "away", "hp": 0, "hits": 0, "ropes": 0, "to": Vector3.ZERO})
	var p := Pack.new()
	p.area = Rect2(53.6, -30.2, 20.0, 8.4)
	p.waves = [["storm"]]
	p.call_ = "The storm eagle! Coral, tie its legs"
	p.won_ = "The storm eagle gives up. You did it!"
	add_part(p, "pack_boss", Vector3(64, 46, -26), {"on": false, "wave": 0, "done": false})


func balloon() -> Balloon: return parts["balloon_a" if stage == 0 else "balloon_b"]


var _low := {"orange": 0.0, "coral": 0.0}


## Whoever ends up below the ledge where the climb goes on, after a fall or when a
## friend comes back into the game, is brought up to it again.
func _physics_process(delta: float) -> void:
	super(delta)
	var w := section() if started and not done else null
	var foot := Vector3.INF # where the climb goes on, or the top when it is done
	if w:
		foot = w.global_position + Vector3(0, 0.1, 0.9)
	elif started and not done and stage != 1:
		var top := cliffs[1 if stage == 0 else 4]
		foot = Vector3(top.global_position.x, top.ledge() + 0.1, top.global_position.z - 2.2)
	for who: String in players:
		var p: Player = players[who]
		var lost: bool = foot != Vector3.INF and p.local and p.cling == null and p.platform_id == "" and p.is_on_floor() and p.global_position.y < foot.y - 1.6
		_low[who] = _low[who] + delta if lost else 0.0
		if _low[who] > 1.4:
			_low[who] = 0.0
			Fx.dust(self, p.global_position, 16)
			p.teleport(foot + Vector3(-3.2 if who == "orange" else 3.2, 0, 0))
			Fx.dust(self, p.global_position, 16)
			Sfx.play("leap", 0.8, 0.0, p.global_position)


## For videos and tests of the last fight: all below the summit is done.
func skip_to_boss() -> void:
	for who: String in players:
		set_state("tool_" + who, {"taken": true})
	for i in cliffs.size():
		set_state("wall_%d" % (i + 1), {"won": 1, "round": 1})
	set_state("puzzle", {"round": 3, "won": 3})
	parts.pack.state.done = true
	for k in 2:
		set_state("gate_%d" % k, {"open": true})
	parts.balloon_b.state = {"stop": 6}
	parts.balloon_b.apply({}, true)
	stage = 2
	notes.clear()
	players.orange.teleport(Vector3(63.0, 46.05, -22.8))
	players.coral.teleport(Vector3(66.5, 46.08, -19.6)) # still in the basket
	_eagle.global_position = Vector3(66, 74, -36)
	stage_changed.emit(0)
	objective_changed.emit()


## Sections open one after the other.
func section_open(w: FreeWall) -> bool:
	var i := cliffs.find(w)
	return w.get_meta("stage", -1) == stage and not w.solved() and (i in [0, 2] or cliffs[i - 1].solved())


func section() -> FreeWall:
	for w in cliffs:
		if section_open(w):
			return w
	return null


func free_walls() -> Array:
	var w := section()
	return [w] if w and players.orange.gear != "" and players.coral.gear != "" else []


func puzzle_done(_s: int) -> bool: return false # its boss is no part of this


func solved(s: int) -> bool:
	if s == 1:
		return parts.puzzle.solved()
	return cliffs.filter(func(w): return w.get_meta("stage", -1) == s).all(func(w): return w.solved()) and (s != 2 or parts.pack_boss.state.done)


func task(s: int, who: String) -> String:
	if fighting() and players[who].down:
		return "Your friend has to help you up"
	if fighting() and players[other(who)].down:
		return "Help your friend up!"
	if s == 0 and players[who].gear == "":
		return "Take your tool from the stand"
	if s == 0 and players[other(who)].gear == "":
		return "Your friend still needs a tool"
	if s == 1:
		var k := pack()
		if k == null:
			return puzzle_task()
		return "Drive the wolves away" if k.state.wave == 0 else ("Hit its head with the hammer when it runs" if who == "orange" else "Hit the crystal while it is dizzy")
	var w := section()
	if balloon().left_behind(who) and balloon().near(who):
		return "All the way in, it takes you up"
	if w == null and s == 2:
		if not fighting():
			return "Get out of the balloon, both of you"
		if parts.storm.state.mode == "enter":
			return "Something is coming out of the storm!"
		if parts.storm.state.mode in ["flee", "gone"]:
			return "You did it! The storm eagle gives up"
		if parts.storm.state.mode in ["stun", "fall"]:
			return "Hit the golden crown with the hammer" if who == "orange" else "Orange has to hit the crown now"
		return "Step out of the red ring, Coral needs time" if who == "orange" else "Shoot both of its legs"
	if w == null:
		return "Get out of the balloon"
	if who == w.climber():
		if balloon().aboard(who):
			return "This is your climb. Get out of the balloon"
		return "Climb! Your friend opens the way" if not balloon().near(who) else "This is your climb. Step away from the balloon"
	if not balloon().aboard(who):
		return "Get into the balloon to help"
	if balloon().state.stop % 2 == 0 and balloon().near(w.climber()):
		return "Your friend has to step away from the balloon"
	return "Hold %s to aim, then let go" % Gear.KINDS[players[who].gear].word


## From the basket you see the whole wall and your friend on it.
func camera_for(p: Player, x: Vector3) -> Array:
	if stage != 1 and p.platform_id == balloon().id and balloon().state.stop % 2 == 1:
		var w := balloon().section()
		var mid := w.global_position + Vector3(0, w.height() * 0.5, 0)
		var f := players[w.climber()].get_global_transform_interpolated().origin as Vector3
		var yaw := cam_yaw * 0.8
		return [x + Vector3(sin(yaw) * 5.4, 2.5, cos(yaw) * 5.4), mid.lerp(f, 0.35) + Vector3(0, 0.4, 0)]
	return super(p, x)


func _signs_low() -> void:
	Atmosphere.add(self, Vector3(-40, -40, 0), "alpine")
	Atmosphere.clouds(self, Vector3(40, 14, 10), 60.0, 8)
	add_board("b0", Vector3(6.4, 1, -3.4), "Up the cliff", "", [["One climbs, the other helps from the balloon."], ["Rough rock holds you. Smooth, dark rock does not."], ["Coral shoots a ring and a rope hangs down from it."], ["She has only one: a new rope takes the old one away."], ["Orange hits a bolt: all planks with its sign swing."], ["At every ledge you change places."]])


func _signs_tall() -> void:
	add_board("b2", Vector3(56.4, 16, -15.2), "The eagle's wall", "", [["Three cliffs, each higher than the last."], ["Shutters cover some rings and bolts. The climber"], ["opens them with the lever of the same colour."], ["Wait on rough rock before the rope is moved."], ["On the last cliff Coral has two ropes."]])


func _puzzle(at: Vector3) -> void:
	var m := Machines3.SnowRun.new()
	m.begin(["run1", "run2", "run3"].map(func(k): return Gearplay.Run.from(pick(k))))
	m.view_area = Rect2(25, -20, 26, 16)
	m.view_scale = 1.85
	m.view_pull = 0.72
	add_part(m, "puzzle", at + Vector3(0, 0, 0))
	var k := add_knob(m, "puzzle_6", at + Vector3(7.4, 0, 1.6), 6, "roll", "", "ROLL")
	k.reach = 1.6
	add_knob(m, "puzzle_r", at + Vector3(10.2, 0, 1.6), -1, "START OVER", "")
	for q: Array in [["wolf_1", "wolf", 31.0, -7.4], ["wolf_2", "wolf", 45.0, -6.8], ["ram", "ram", 47.6, -10.6]]:
		var c := Creature.new()
		c.kind = q[1]
		add_part(c, q[0], Vector3(q[2], 16, q[3]), {"mode": "away", "hp": 0, "hits": 0})
	var p := Pack.new()
	p.area = Rect2(26.2, -15.0, 24.4, 10.6)
	p.waves = [["wolf_1", "wolf_2"], ["ram"]]
	p.call_ = "Wolves! Drive them away together"
	p.calls = ["", "A stone ram! Its front is too hard"]
	add_part(p, "pack", Vector3(38.5, 16, -10), {"on": false, "wave": 0, "done": false})
	add_board("b1", at + Vector3(-9.6, 0, -2.0), "Snowball run", "", [["Every snowball must land in the basket"], ["with its own sign. The balls roll one by one."], ["A plank turns over after a ball has rolled on it!"], ["Orange hammers odd planks, Coral shoots even ones."], ["You have few strikes, so think about the next balls."]])


func climb_task(who: String) -> String:
	return "Hammer pegs for your friend" if who == "orange" else "Shoot ropes for your friend"


func puzzle_task() -> String: return "Roll every snowball into its basket"


func hint(_who: String) -> String:
	if fighting() and stage == 1:
		return "A wolf crouches with a red mark before it jumps: hit it then, or step aside." if pack().state.wave == 0 else "The front of the ram is too hard for arrows. Orange hits its head with the hammer when it runs. Then it is dizzy, and Coral hits the crystal."
	if fighting():
		return "In the air only arrows reach it. Coral ties a rope to each of its legs, and two ropes pull it down. Then Orange hits the golden crown with the hammer. Step out of the red ring, that is where it comes down."
	return ["The helper sees more than the climber. Say where the next patch of rough rock is, and wait there before the rope or the planks move.",
		"Play the first ball in your head and turn the planks it touches. Then follow the second ball. Maybe the first one already sets the way for it.",
		"Find the lever first: it opens what you need further up. Then plan back from the top. Which rope or plank is the last one?"][mini(stage, 2)]


## When everything is climbed there is nothing left to think about.
func tip(who: String) -> String:
	return objective(who) if stage == 2 and not fighting() and section() == null else super(who)


func _scenery() -> void:
	var t := terrain
	t.bare.append_array([Rect2(2.4, -5.6, 3.2, 1.3), Rect2(74.5, -17.6, 3.0, 1.3)]) # here water runs down
	for p: Array in [[10, -9, 3], [20, -9, 2], [4, -10, 2]]: # patches of snow higher up
		t.paint(p[0], p[1], p[0] + p[2], p[1] + 2, "snow")
	t.paint(25, -20, 51, -17, "snow")
	t.paint(8, -5, 21, -3, "path")
	t.paint(-3, 0, 9, 3, "path")
	t.paint(25, -14, 51, -10, "path")
	t.paint(52, -14, 62, -10, "path")


func _after_ground() -> void:
	var t := terrain
	t.water_y = -0.6
	t.add_water(Rect2(-40, -10, 160, 60), Vector3(0.4, 0, 0.3))
	Horizon.add(self, t, "alpine", 5)
	for f: Array in [[Vector3(4.0, 8.4, -4.86), 2.6, 15.0], [Vector3(76.0, 31.0, -16.86), 2.4, 30.0], [Vector3(30, 9, 4.2), 3.0, 14.0]]:
		var w := Props.waterfall(f[1], f[2])
		w.position = f[0]
		add_child(w)
		var m := Fx.mist(f[1])
		m.position = f[0] + Vector3(0, -f[2] * 0.5 + 0.3, 0.6)
		add_child(m)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var pines := [[], [], [], []] # green or snowy, and the same far away
	for i in 46:
		var x := r.randf_range(-7, 94)
		var z := r.randf_range(-36, 7)
		var h := t.height(x, z)
		if h < 1 or absf(t.height(x + 1, z) - h) > 1 or absf(t.height(x - 1, z) - h) > 1:
			continue
		if not is_nan(walk_height(x, z)) and (not free_spot(x, z, 2.4) or z > 0.0 or x > 26 and z > -16):
			continue
		var size := r.randf_range(0.8, 1.35)
		if LAMPS.any(func(q: Vector3): return Vector2(q.x - x, q.z - z).length() < 3.2 and absf(q.y - h) < 3.0): # a tree would swallow the light
			continue
		if h == high[1] and x > 11.0 and x < 25.0 and z > -16.0: # here you land and walk to the gate
			continue
		pines[int(h > 14) + (2 if z < (-23 if x < 52 else -34) else 0)].append(Transform3D(Basis(Vector3.UP, x).scaled(Vector3.ONE * size), Vector3(x, h, z)))
	for i in 4:
		Props.scatter(self, Props.pine_mesh(i % 2 == 1, i > 1), pines[i], i < 2)
	Camp.decorate(self, t, Rect2(-3, -5, 27, 13), 0.30, 17, func(x: float, z: float): return not free_spot(x, z, 1.2) or z > -0.4 and z < 3.2 and x < 9)
	lanterns(LAMPS)
	_nest(Vector3(85.5, 46, -29.0))
	_eagle = _bird()
	add_child(_eagle)
	for x: float in [40.0, 66.0]:
		var s := Fx.emitter({"size": 0.10, "once": false, "amount": 70, "life": 7.0, "speed": 0.8, "spread": 25.0, "dir": Vector3(0.6, -1, 0), "gravity": -0.2, "box": Vector3(15, 0.5, 9), "colors": [Color.WHITE], "shape": [Vector2(0, 1), Vector2(0.9, 1), Vector2(1, 0)]})
		Fx.shy(s)
		s.preprocess = 7.0
		s.position = Vector3(x, 27 if x < 50 else 56, -13 if x < 50 else -20)
		add_child(s)


func _nest(at: Vector3) -> void:
	var b := []
	for i in 22:
		var a := TAU * i / 22.0
		b.append([Vector3(cos(a) * 2.2, 0.35 + (i % 3) * 0.22, sin(a) * 1.6), Vector3(1.1, 0.22, 0.24) if i % 2 else Vector3(0.24, 0.22, 1.1), Props.WOOD.darkened((i % 4) * 0.08)])
	b.append([Vector3(0, 0.2, 0), Vector3(3.8, 0.4, 2.6), Props.WOOD_D])
	for e: Array in [[-0.8, 0.2], [0.1, -0.3], [0.9, 0.3]]:
		b.append([Vector3(e[0], 0.75, e[1]), Vector3(0.62, 0.80, 0.62), Color(0.99, 0.95, 0.84)])
		b.append([Vector3(e[0], 0.80, e[1]), Vector3(0.70, 0.40, 0.70), Color(0.72, 0.86, 0.92)])
	var n := Vox.node(b, 0.03)
	n.position = at
	add_child(n)


func _bird() -> Node3D:
	var n := Node3D.new()
	var br := Color(0.42, 0.27, 0.18)
	n.add_child(Vox.node([[Vector3(0, 0, 0), Vector3(0.9, 0.7, 1.9), br], [Vector3(0, 0.25, 1.15), Vector3(0.62, 0.6, 0.66), Color(0.98, 0.97, 0.93)], [Vector3(0, 0.12, 1.62), Vector3(0.24, 0.24, 0.36), Props.GOLD], [Vector3(0.28, 0.34, 1.32), Vector3(0.10, 0.12, 0.12), Color(0.1, 0.1, 0.1)], [Vector3(-0.28, 0.34, 1.32), Vector3(0.10, 0.12, 0.12), Color(0.1, 0.1, 0.1)], [Vector3(0, 0, -1.3), Vector3(0.9, 0.14, 0.9), Color(0.98, 0.97, 0.93)]], 0.05))
	for s: float in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(s * 0.4, 0.15, 0.1)
		w.add_child(Vox.node([[Vector3(s * 0.8, 0, 0), Vector3(1.6, 0.16, 1.2), br], [Vector3(s * 2.0, 0, -0.1), Vector3(1.0, 0.13, 0.95), br.darkened(0.12)], [Vector3(s * 2.8, 0, -0.25), Vector3(0.7, 0.10, 0.6), br.darkened(0.25)]], 0.03))
		n.add_child(w)
		_wings.append(w)
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return n


func _process(delta: float) -> void:
	super(delta)
	_air += delta
	if _eagle == null:
		return
	var c := me().global_position + Vector3(0, 10.5, -7.0) # above the climbers, never in front of them
	c.y += 24.0 * parts.storm.sky.power # from the big one it flees
	if done:
		c = Vector3(84, 50, -27)
	var a := _air * 0.42
	var to := c + Vector3(cos(a) * 13.0, sin(_air * 0.7) * 1.4, sin(a) * 4.0)
	for at: Vector3 in [to, _eagle.global_position]: # over the rock, never through it
		for x: float in [-2.0, 2.0]:
			to.y = maxf(to.y, terrain.height(at.x + x, at.z) + 2.6)
	_eagle.global_position = _eagle.global_position.lerp(to, 1.0 - exp(-1.6 * delta))
	_eagle.rotation = Vector3(0, atan2(-sin(a) * 13.0, cos(a) * 4.0), 0.25)
	var glide := maxf(sin(_air * 0.9), 0.0)
	for i in 2:
		_wings[i].rotation.z = (sin(_air * 7.0) * 0.55 * glide + 0.12) * (1.0 if i else -1.0)


func finish_look() -> void:
	Sfx.play("eagle", 1.0, 0.0, Vector3(84, 50, -27))
