class_name SeasonThings
## What belongs to a season in Season Shore: its symbol, and what one walks on over the water when it is there. The number of a season
## is that of whoever brings it (YearLogic). Every path is 1.9 metres wide, lies along Z from -1 to 1, and its upper side is at 0.

const SIGNS := [
	["...o...", ".o.o.o.", ".ooooo.", "ooooooo", ".ooooo.", "..ooo..", "...b..."],
	["..ppp..", "..ppp..", "pppyppp", "ppyyypp", "pppyppp", "..ppp..", "..ppp.."],
	["w..w..w", ".w.w.w.", "..www..", "wwwwwww", "..www..", ".w.w.w.", "w..w..w"],
	["y..y..y", "..ggg..", ".ggggg.", "ygggggy", ".ggggg.", "..ggg..", "y..y..y"],
	["ll...ll", "lll.lll", ".lllll.", "...l...", "...l...", "..ll...", "..l...."]] ## the last one: the beanstalk
const INK := {"o": Color(1.0, 0.52, 0.10), "b": Color(0.62, 0.34, 0.14), "p": Color(1.0, 0.56, 0.70), "y": Color(1.0, 0.86, 0.26), "w": Color(0.90, 0.97, 1.0), "g": Color(1.0, 0.70, 0.12), "l": Color(0.48, 0.86, 0.26)}


static func color(k: int) -> Color: return Props.who_color(TeamLogic.FOUR[k]) if k < 4 else Color(0.36, 0.76, 0.24)


## The symbol of a season. flat: it lies on something, else it looks along Z.
static func symbol(k: int, at: Vector3, size: float, flat := true, deep := 0.05) -> Array:
	var out := []
	var u := size / 7.0
	for y in 7:
		var x := 0
		while x < 7:
			var c: String = SIGNS[k][y][x]
			var n := 1
			while c != "." and x + n < 7 and SIGNS[k][y][x + n] == c:
				n += 1
			if c != ".":
				var p := Vector2((x + n * 0.5 - 3.5) * u, (y - 3.0) * u)
				out.append([at + (Vector3(p.x, 0, p.y) if flat else Vector3(p.x, -p.y, 0)), Vector3(u * n, deep, u) if flat else Vector3(u * n, u, deep), INK[c], true])
			x += n
	return out


## A tile that floats where a path will be: whose colour, and which season. broken: its path carries only one.
static func tile(k: int, broken := false) -> Array:
	var c := color(k)
	var b := [[Vector3(0, -0.05, 0), Vector3(1.10, 0.09, 1.10), c, true], [Vector3(0, -0.03, 0), Vector3(0.92, 0.09, 0.92), Color(0.13, 0.17, 0.30), false, "plain"]]
	b.append_array(symbol(k, Vector3(0, 0.03, 0), 0.74))
	if not broken:
		return b
	var out := []
	for q: Array in b: # in two halves that have slid apart
		for s: float in [-1.0, 1.0]:
			var from := maxf(q[0].x - q[1].x * 0.5, -9.0 if s < 0.0 else 0.0)
			var to := minf(q[0].x + q[1].x * 0.5, 0.0 if s < 0.0 else 9.0)
			if to - from > 0.01:
				out.append([Vector3((from + to) * 0.5 + 0.10 * s, q[0].y, q[0].z + 0.11 * s), Vector3(to - from, q[1].y, q[1].z)] + q.slice(2))
	return out


static func _rng(seed_: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r


static func path(k: int, seed_ := 1) -> Array:
	return [leaves(seed_), pads(seed_), floe(seed_), stones(seed_), vine(seed_)][k]


## Autumn: large leaves that lie on the water.
static func leaves(seed_: int) -> Array:
	var b := []
	for i in 2:
		var z := -0.52 + 1.04 * i
		var s := -1.0 if (i + seed_) % 2 == 0 else 1.0
		var c := [Color(0.96, 0.46, 0.10), Color(0.90, 0.32, 0.10)][i] as Color
		var y := -0.10 - 0.02 * i
		b.append([Vector3(0, y, z), Vector3(1.56, 0.16, 0.72), c, false, "leaf_"])
		b.append([Vector3(0.12 * s, y + 0.004, z), Vector3(1.10, 0.16, 0.98), c.lightened(0.06), false, "leaf_"])
		for q: Array in [[-0.86, -0.22], [0.86, -0.20], [-0.84, 0.20], [0.86, 0.24]]: # its teeth
			b.append([Vector3(q[0], y - 0.01, z + q[1]), Vector3(0.24, 0.13, 0.20), c.darkened(0.10), false, "leaf_"])
		b.append([Vector3(0, y + 0.085, z), Vector3(1.50, 0.03, 0.07), Color(1.0, 0.74, 0.30), false, "plain"]) # and its veins
		for x: float in [-0.42, 0.0, 0.42]:
			b.append([Vector3(x, y + 0.085, z), Vector3(0.06, 0.03, 0.60), Color(1.0, 0.70, 0.26), false, "plain"])
		b.append([Vector3(1.06 * s, y + 0.02, z), Vector3(0.36, 0.09, 0.10), Color(0.60, 0.30, 0.12), false, "wood"])
	return b


## Spring: pads of water lilies, and pink blossoms beside them.
static func pads(seed_: int) -> Array:
	var b := []
	var g := Color(0.08, 0.50, 0.46) # not like the grass
	for i in 2:
		var z := -0.52 + 1.04 * i
		b.append([Vector3(0, -0.10, z), Vector3(1.52, 0.18, 0.94), g.lightened(0.06 * i), false, "leaf_"])
		b.append([Vector3(0, -0.105, z), Vector3(1.84, 0.17, 0.62), g.lightened(0.06 * i), false, "leaf_"])
		b.append([Vector3(0, -0.02, z), Vector3(0.09, 0.05, 0.86), g.lightened(0.28), false, "plain"])
		b.append([Vector3(0, -0.02, z), Vector3(1.50, 0.05, 0.08), g.lightened(0.28), false, "plain"])
		for s: float in [-1.0, 1.0]: # their pink edge
			b.append([Vector3(0.90 * s, -0.05, z), Vector3(0.10, 0.12, 0.60), Color(1.0, 0.56, 0.70), false, "plain"])
	for i in 3: # blossoms
		var s := -1.0 if (i + seed_) % 2 == 0 else 1.0
		b.append_array(blossom(Vector3(1.10 * s, -0.16, -0.72 + 0.70 * i), 0.62 + 0.14 * (i % 2)))
	return b


static func blossom(at: Vector3, size := 0.7) -> Array:
	var b := []
	for i in 6:
		var a := TAU * i / 6.0
		b.append([at + Vector3(cos(a) * 0.24, 0.10, sin(a) * 0.24) * size, Vector3(0.24, 0.26, 0.24) * size, Color(1.0, 0.56, 0.70).lightened(0.14 * (i % 2)), false, "plain"])
	b.append([at + Vector3(0, 0.16, 0) * size, Vector3(0.24, 0.24, 0.24) * size, Color(1.0, 0.86, 0.36), false, "plain"])
	return b


## Winter: the water is frozen.
static func floe(seed_: int) -> Array:
	var r := _rng(seed_ + 3)
	var c := Color(0.62, 0.84, 1.0)
	var b := [[Vector3(0, -0.13, 0), Vector3(1.86, 0.25, 2.0), c, false, "ice"]]
	for i in 7: # snow along its edges
		var s := -1.0 if i % 2 == 0 else 1.0
		b.append([Vector3(0.80 * s, -0.01, -0.84 + 0.28 * i), Vector3(r.randf_range(0.20, 0.36), 0.05, r.randf_range(0.26, 0.44)), Color(0.95, 0.98, 1.0), false, "snow"])
	for i in 4: # and crystals in the water beside it
		var s := -1.0 if i % 2 == 0 else 1.0
		var h := r.randf_range(0.34, 0.66)
		b.append([Vector3(1.16 * s, -0.36 + h * 0.5, -0.66 + 0.44 * i), Vector3(0.22, h, 0.22), c.lightened(0.25), i == 1, "ice"])
	return b


## Summer: there is little water, and the old stones come out, with lavender round them.
static func stones(seed_: int) -> Array:
	var r := _rng(seed_ + 7)
	var b := []
	for i in 3:
		var z := -0.67 + 0.67 * i
		b.append([Vector3(r.randf_range(-0.05, 0.05), -0.20, z), Vector3(r.randf_range(1.62, 1.84), 0.38, 0.60), [Color(0.94, 0.80, 0.56), Color(0.90, 0.74, 0.52), Color(0.96, 0.84, 0.62)][i], false, "stone"])
	for i in 6:
		var s := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(1.10 * s, -0.42, -0.75 + 0.30 * i)
		b.append([at + Vector3(0, 0.20, 0), Vector3(0.07, 0.42, 0.07), Color(0.42, 0.62, 0.30), false, "plain"])
		b.append([at + Vector3(0, 0.48, 0), Vector3(0.15, 0.30, 0.15), Color(0.66, 0.42, 0.98), false, "plain"])
	return b


## The beanstalk: its large leaves make a path for every season.
static func vine(_seed: int) -> Array:
	var g := Color(0.30, 0.66, 0.22)
	var b := [[Vector3(-0.55, -0.12, 0), Vector3(0.24, 0.20, 2.06), Color(0.42, 0.52, 0.20), false, "wood"], [Vector3(0.55, -0.12, 0), Vector3(0.24, 0.20, 2.06), Color(0.42, 0.52, 0.20), false, "wood"]]
	for i in 3:
		var z := -0.66 + 0.66 * i
		b.append([Vector3(0, -0.06, z), Vector3(1.50, 0.12, 0.56), g.lightened(0.08 * (i % 2)), false, "leaf_"])
		b.append([Vector3(0, -0.065, z), Vector3(1.84, 0.11, 0.34), g.lightened(0.08 * (i % 2)), false, "leaf_"])
		b.append([Vector3(0, 0.0, z), Vector3(1.60, 0.02, 0.06), g.lightened(0.35), false, "plain"])
	return b


## Cracks: this path carries only one.
static func cracks(seed_: int) -> Array:
	var r := _rng(seed_ + 11)
	var b := []
	var dark := Color(0.10, 0.24, 0.38)
	for side: float in [-1.0, 1.0]:
		var x := 0.70 * side
		for i in 4: # a zigzag from end to end
			var z := -0.72 + 0.48 * i
			var to := side * (0.80 if i % 2 else 0.64) + r.randf_range(-0.04, 0.04)
			b.append([Vector3(x, 0.008, z), Vector3(0.07, 0.03, 0.48), dark, false, "plain"])
			b.append([Vector3((x + to) * 0.5, 0.008, z + 0.24), Vector3(absf(to - x) + 0.07, 0.03, 0.07), dark, false, "plain"])
			x = to
	return b


## The beanstalk itself, so many steps grown. It stands in the water beside its path.
static func stalk(step: int, of: int) -> Array:
	var g := Color(0.34, 0.70, 0.24)
	var b := [[Vector3(0, -0.38, 0), Vector3(0.96, 0.40, 0.96), Props.GREY_D, false, "stone"], [Vector3(0, -0.14, 0), Vector3(0.80, 0.14, 0.80), Color(0.42, 0.26, 0.16), false, "wood"]]
	var h: float = 0.34 + 2.6 * step / of
	var n := maxi(1, roundi(h / 0.34))
	for i in n: # it winds its way up
		var a := i * 0.9
		var w := lerpf(0.13 + 0.05 * step, 0.11, float(i) / n)
		b.append([Vector3(cos(a) * 0.10, -0.06 + (i + 0.5) * h / n, sin(a) * 0.10), Vector3(w, h / n + 0.06, w), g.darkened(0.15), false, "wood"])
		if i % 2 == 0 or step == 0:
			for s: float in [-1.0, 1.0]:
				var d := Vector3(cos(a + 1.2), 0, sin(a + 1.2)) * s
				b.append([Vector3(0, -0.02 + (i + 0.9) * h / n, 0) + d * (0.22 + 0.05 * step), Vector3(0.26 + 0.05 * step, 0.08, 0.26 + 0.05 * step), g.lightened(0.10 * (i % 3)), false, "leaf_"])
	if step >= of: # beans
		for i in 4:
			var a := i * 1.7
			b.append([Vector3(cos(a) * 0.34, 0.9 + 0.5 * i, sin(a) * 0.34), Vector3(0.14, 0.40, 0.14), Color(0.62, 0.86, 0.30), false, "plain"])
	return b


## A flag for the island one has to get to. side: it flies out over the water, or somebody would walk through it.
static func flag(who: String, side: float) -> Array:
	var c := Props.who_color(who)
	return [[Vector3(0, 0.75, 0), Vector3(0.10, 1.50, 0.10), Props.WOOD_D, false, "wood"], [Vector3(0, 0.05, 0), Vector3(0.30, 0.10, 0.30), Props.GREY, false, "stone"], [Vector3(0.30 * side, 1.24, 0), Vector3(0.52, 0.40, 0.05), c], [Vector3(0.62 * side, 1.22, 0.01), Vector3(0.16, 0.30, 0.05), c.darkened(0.10)]]
