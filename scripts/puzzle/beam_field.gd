class_name BeamField
extends Machine
## Islands in the dark and bridges of light (MeadowLogic.Beams). The rules know on which island everybody is, and nobody gets to
## another one without them: all shores are closed, and only the stones at the ends of the bridges (Pier) lead over. Its place in
## the world is the edge of the shore where it begins.

const ISLE := 5 ## metres an island is wide
const GAP := 4 ## metres of water between two

var before: Machine ## this one has to be solved first
var gliders: Array[Glider] = []
var _bands: Array = [] ## for each bridge: [the light, its core, the dots that are always there, how far it reaches, from which end]
var _lost := [0.0, 0.0, 0.0, 0.0]


func b() -> MeadowLogic.Beams: return logic() as MeadowLogic.Beams
func wide() -> int: return GAP + b().cols * (ISLE + GAP)
func row(y: int) -> float: return (y - (b().rows - 1) * 0.5) * (ISLE + GAP)
func open() -> bool: return not solved() and state.get("won", 0) <= state.round and (before == null or before.solved())
func move_time() -> float: return 0.25
func say_cell(_m: int) -> String: return "another island"


## The middle of an island, or of the place on the shore, seen from here.
func middle(i: int) -> Vector3:
	if i == 0:
		return Vector3(-2.2, 1, 0)
	if i == b().goal():
		return Vector3(wide() + 2.2, 1, 0)
	return Vector3(GAP + ISLE * 0.5 + (i - 1) / b().rows * (ISLE + GAP), 1, row((i - 1) % b().rows))


## Where bridge i ends on that side, at the edge of the water.
func tip(i: int, end: int) -> Vector3:
	var l: Array = b().cfg.line[i]
	var here := middle(l[end])
	var there := middle(l[1 - end])
	if l[end] == 0:
		return Vector3(0, 1, there.z)
	if l[end] == b().goal():
		return Vector3(wide(), 1, there.z)
	if l[1 - end] == 0:
		return here - Vector3(ISLE * 0.5, 0, 0)
	if l[1 - end] == b().goal():
		return here + Vector3(ISLE * 0.5, 0, 0)
	return here + (there - here).normalized() * ISLE * 0.5


func inward(i: int, end: int) -> Vector3: return (tip(i, end) - tip(i, 1 - end)).normalized()


## Where somebody stands who is on this island.
func home(who: String) -> Vector3:
	var k := TeamLogic.FOUR.find(who)
	return global_position + middle(state.s[k] if not solved() else b().goal()) + Vector3(0, 0.05, (k - 1.5) * 0.9)


## On which island is this? -1: on none.
func isle_at(p: Vector3) -> int:
	var d := p - global_position
	if d.x < 0.6:
		return 0
	if d.x > wide() - 0.6:
		return b().goal()
	for i in range(1, b().goal()):
		var q := middle(i)
		if maxf(absf(d.x - q.x), absf(d.z - q.z)) < ISLE * 0.5 + 0.6:
			return i
	return -1


func part_for(m: int) -> Part:
	if m < 0 or m >= b().moves():
		return null
	var k: int = m / b().cfg.line.size()
	var i: int = m % b().cfg.line.size()
	return level.parts.get("%s_%d%s" % [id, i, "a" if b().cfg.line[i][0] == state.s[k] else "b"])


func refusal() -> String:
	var p := level.usable(level.active) as Pier
	if p and p.only == level.active:
		return "Your own light does not carry you"
	return "This bridge is dark. Its colour has to stand at one end"


func shines(i: int) -> bool: return open() and b().lit(state.s, i)


func _ready() -> void:
	for i in b().cfg.line.size():
		var col := Props.who_color(TeamLogic.FOUR[b().cfg.line[i][2]])
		var from := tip(i, 0)
		var to := tip(i, 1)
		var mid := (from + to) * 0.5
		var long := from.distance_to(to)
		var n := Node3D.new()
		n.position = mid + Vector3(0, 0.02, 0)
		n.basis = Basis(Vector3.UP, atan2((to - from).x, (to - from).z)) # its Z leads from the first end to the second
		n.set_meta("optional", true)
		add_child(n)
		var dots := []
		for k in roundi(long / 0.8):
			dots.append([Vector3(0, -0.02, (k + 0.5) * 0.8 - long * 0.5), Vector3(0.22, 0.06, 0.22), col.darkened(0.15), true])
		n.add_child(Vox.node(dots, 0.0))
		var light := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(1.5, 0.05, 1.0)
		var skin := StandardMaterial3D.new()
		skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		skin.albedo_color = Color(col.lightened(0.10), 0.62)
		m.material = skin
		light.mesh = m
		n.add_child(light)
		var core := MeshInstance3D.new()
		var c := BoxMesh.new()
		c.size = Vector3(0.46, 0.09, 1.0)
		c.material = Vox.glow(col.lightened(0.25), 1.9)
		core.mesh = c
		n.add_child(core)
		for mi: MeshInstance3D in [light, core]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bands.append([light, core, long, 0.0, 0])
		for end in 2:
			var p := Pier.new()
			p.machine = self
			p.index = i
			p.end = end
			p.only = TeamLogic.FOUR[b().cfg.line[i][2]]
			level.add_part(p, "%s_%d%s" % [id, i, "ab"[end]], global_position + tip(i, end) + inward(i, end) * 0.72)
			if level is Team:
				(level as Team)._whose(p, p.only, 0.95)
	for who: String in TeamLogic.FOUR:
		var g := Glider.new()
		g.level = level
		g.machine = self
		g.carries = who
		add_child(g)
		gliders.append(g)


func _show(old: Array, instant: bool) -> void:
	if instant or old == state.s:
		return
	for k in 4:
		if old[k] == state.s[k] or level.players.get(TeamLogic.FOUR[k]) == null:
			continue
		for i in b().cfg.line.size():
			var l: Array = b().cfg.line[i]
			var from := l.slice(0, 2).find(old[k])
			if from >= 0 and l[1 - from] == state.s[k] and l[2] != k and old[l[2]] in l.slice(0, 2):
				var side := inward(i, 1 - from).cross(Vector3.UP) * (k - 1.5) * 0.62
				gliders[k].start(global_position + tip(i, from) + inward(i, from) * 0.3, global_position + tip(i, 1 - from) + inward(i, 1 - from) * 0.3,
					global_position + tip(i, 1 - from) + inward(i, 1 - from) * 2.1 + side + Vector3(0, 0.03, 0), Props.who_color(TeamLogic.FOUR[l[2]]))
				break


func _process(delta: float) -> void:
	if level.stage != get_meta("stage", -1):
		return
	for i in _bands.size():
		var q: Array = _bands[i]
		var l: Array = b().cfg.line[i]
		var on: bool = open() and b().lit(state.s, i) or gliders.any(func(g): return g._disc.visible and _under(g, i))
		if on and q[3] == 0.0:
			q[4] = 0 if state.s[l[2]] == l[0] else 1
			Sfx.play("light_on", 0.9 + 0.06 * i, -7.0, global_position + tip(i, q[4]))
		q[3] = move_toward(q[3], 1.0 if on else 0.0, delta * (3.0 if on else 2.4))
		var k := ease(q[3], 0.5)
		for n: MeshInstance3D in [q[0], q[1]]:
			n.visible = q[3] > 0.0
			n.scale.z = maxf(q[2] * k, 0.001)
			n.position.z = q[2] * (0.5 - k * 0.5) * (-1.0 if q[4] == 0 else 1.0)
		(q[1] as MeshInstance3D).scale.x = 1.0 + 0.18 * sin(level.clock * 5.0 + i)


## Is this one on its way over bridge i?
func _under(g: Glider, i: int) -> bool:
	var p := g._disc.global_position - global_position
	return Geometry3D.get_closest_point_to_segment(p, tip(i, 0), tip(i, 1)).distance_to(p) < 0.9


## Whoever got somewhere else after all, because their phone was away for a moment, goes back to where the rules see them.
func _physics_process(delta: float) -> void:
	if level.stage != get_meta("stage", -1) or not open() or not level.started or level.done:
		return
	for k in 4:
		var p: Player = level.players.get(TeamLogic.FOUR[k])
		if p == null or not p.local or p.seated() or p.frozen or isle_at(p.global_position) == state.s[k]:
			_lost[k] = 0.0
			continue
		_lost[k] += delta
		if _lost[k] > 1.2:
			_lost[k] = 0.0
			p.teleport(home(p.who))


## Does no stone here answer?
func parts_are_shut() -> bool:
	return level.crew().all(func(w): return level.parts.values().all(func(p): return not (p is Pier and p.machine == self) or p.prompt(w) == ""))
