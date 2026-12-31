class_name LagoonLogic
## Rules of Lily Lagoon, the second challenge for four. Here everybody sits down: on the back of a giant frog that only moves when
## each of them does their part, or on a leaf that lies on a ball and has to be level.

## Seeds that tools/make_team.gd has checked: solvable, needs all four, and nobody can get into a dead end.
const SEEDS := {
	"frog1": [10, 16, 24, 29, 36, 37, 50, 54, 58, 66, 67, 69, 72, 94, 100, 101, 123, 124, 131, 142, 149, 151, 153, 156, 164, 171, 174, 188, 190, 196, 201, 208, 217, 223, 235, 242, 245, 248, 252, 272],
	"frog2": [4, 18, 24, 96, 143, 188, 202, 242, 256, 266, 286, 301, 325, 353, 375, 392, 393, 404, 408, 444, 453, 455, 539, 603, 617, 690, 731, 746, 760, 761, 773, 826, 894, 938, 943, 955, 995, 1005, 1018, 1043],
	"frog3": [313, 359, 407, 471, 636, 887, 1050, 1311, 1390, 1560, 1629, 1695, 1784, 1867, 1868, 1990, 2087, 2150, 2260, 2371, 2501, 2615, 2973, 3028, 3050, 3055, 3520, 3566, 3606, 4097, 4106, 4219, 4533, 4627, 4737, 4825, 4847, 5018, 5048, 5058],
	"frog4": [93, 112, 114, 143, 152, 200, 207, 232, 245, 250, 281, 297, 299, 313, 327, 353, 376, 440, 472, 487, 561, 592, 610, 617, 806, 829, 857, 862, 939, 955, 1052, 1080, 1083, 1119, 1139, 1156, 1167, 1204, 1239, 1258],
	"frog5": [88, 941, 955, 1382, 2087, 2385, 2552, 2581, 2658, 3007, 3112, 3332, 3483, 3565, 4188, 4203, 4219, 4254, 4857, 4916, 5089, 5268, 5491, 5535, 5574, 5952, 6023],
	"leaf1": [14, 29, 36, 47, 55, 57, 58, 64, 71, 73, 78, 79, 81, 86, 100, 103, 106, 110, 118, 121, 129, 133, 134, 157, 163, 166, 167, 171, 173, 180, 189, 196, 201, 206, 216, 237, 241, 242, 244, 249],
	"leaf2": [1, 10, 12, 16, 23, 25, 27, 29, 32, 33, 37, 40, 42, 43, 46, 47, 48, 49, 56, 57, 58, 59, 61, 64, 67, 69, 72, 82, 83, 84, 86, 87, 93, 98, 99, 100, 103, 104, 107, 109],
	"leaf3": [31, 72, 136, 146, 195, 243, 272, 306, 333, 386, 412, 557, 600, 609, 686, 727, 792, 877, 1121, 1218, 1286, 1450, 1492, 1494, 1524, 1605, 1846, 1919, 2001, 2210, 2220, 2262, 2273, 2314, 2390, 2407, 2613, 2712, 2725, 2835],
}


## Four on one frog. Rusty lets it hop to the next cell, Coral leap over one, Cobalt turn to the right, and Violet shoots its
## tongue straight ahead: that catches a firefly, or pulls a log closer. It needs a lily pad or a log to land on. All fireflies
## have to be caught, and at the end it sits on the flower. A pike swims in a ring: one cell after every move. When it comes up
## where the frog is, the frog gets a fright and leaps all the way back to the first pad.
## State: where the frog is, where it looks (0 east, 1 south, 2 west, 3 north), which fireflies are gone, where every log
## lies, and how far the pike has swum.
class Frog extends Logic:
	const WAYS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	const TONGUE := 4 ## so many cells it reaches
	const HOP := 0
	const LEAP := 1
	const TURN := 2
	const LICK := 3
	var w := 5
	var h := 4
	var pads := 8
	var reeds := 1
	var flies := 1
	var logs := 0
	var pike := false

	static func sized(a: int, b: int, pads_: int, reeds_: int, flies_: int, logs_ := 0, pike_ := false) -> Frog:
		var l := Frog.new()
		l.w = a
		l.h = b
		l.pads = pads_
		l.reeds = reeds_
		l.flies = flies_
		l.logs = logs_
		l.pike = pike_
		return l

	func _make() -> void:
		var first := rng.randi_range(0, h - 1) * w
		var goal := rng.randi_range(0, h - 1) * w + w - 1
		var free := shuffled(range(w * h).filter(func(c): return c != first and c != goal))
		var ring := []
		if pike:
			var x0 := rng.randi_range(1, w - 4)
			var x1 := rng.randi_range(x0 + 2, w - 2)
			var y0 := rng.randi_range(0, h - 3)
			var y1 := rng.randi_range(y0 + 1, h - 1)
			for x in range(x0, x1): ring.append(y0 * w + x)
			for y in range(y0, y1): ring.append(y * w + x1)
			for x in range(x1, x0, -1): ring.append(y1 * w + x)
			for y in range(y1, y0, -1): ring.append(y * w + x0)
			var turn := rng.randi_range(0, ring.size() - 1)
			ring = ring.slice(turn) + ring.slice(0, turn)
		var reed := free.filter(func(c): return not c in ring).slice(0, reeds)
		free = free.filter(func(c): return not c in reed)
		var pad: Array = free.slice(0, pads)
		var water: Array = free.slice(pads)
		cfg = {"w": w, "h": h, "first": first, "dir": 0, "goal": goal, "pad": pad + [first, goal], "reed": reed, "log": water.slice(0, logs), "fly": shuffled(free).slice(0, flies), "pike": ring}

	func start() -> Array: return [cfg.first, cfg.dir, 0] + cfg.log + [0]
	func moves() -> int: return 4
	func who(m: int) -> String: return TeamLogic.FOUR[m] if m >= 0 and m < 4 else ""
	func won(s: Array) -> bool: return s[0] == cfg.goal and s[2] == (1 << (cfg.fly as Array).size()) - 1

	## The cell so many steps ahead of c, -1 outside the pond.
	func ahead(c: int, dir: int, n: int) -> int:
		var x: int = c % w + WAYS[dir].x * n
		var y: int = c / w + WAYS[dir].y * n
		return y * w + x if x >= 0 and x < w and y >= 0 and y < h else -1

	func lands(s: Array, c: int) -> bool: return c >= 0 and (c in cfg.pad or c in s.slice(3, 3 + logs))

	## What the tongue would do: ["fly", number], ["log", number, where it lies then], or [] for nothing.
	func lick(s: Array) -> Array:
		for n in range(1, TONGUE + 1):
			var c := ahead(s[0], s[1], n)
			if c < 0 or c in cfg.reed:
				return []
			var f: int = cfg.fly.find(c)
			if f >= 0 and not (int(s[2]) >> f & 1):
				return ["fly", f]
			var l: int = s.slice(3, 3 + logs).find(c)
			if l >= 0:
				var to := c
				for k in range(n - 1, 0, -1):
					var q := ahead(s[0], s[1], k)
					if lands(s, q):
						break
					to = q
				return ["log", l, to] if to != c else []
		return []

	## Where the pike is, -1 without one. later: so many moves from now.
	func snout(s: Array, later := 0) -> int:
		return cfg.pike[(int(s[-1]) + later) % cfg.pike.size()] if not cfg.pike.is_empty() else -1

	## Like step, but it does not ask whether the pike would bite. [] when the frog can't do that at all.
	func tried(s: Array, m: int) -> Array:
		var r := s.duplicate()
		match m:
			HOP, LEAP:
				var to := ahead(s[0], s[1], m + 1)
				if not lands(s, to) or m == LEAP and ahead(s[0], s[1], 1) in cfg.reed:
					return []
				r[0] = to
			TURN:
				r[1] = (s[1] + 1) % 4
			LICK:
				var got := lick(s)
				if got.is_empty():
					return []
				if got[0] == "fly":
					r[2] |= 1 << got[1]
				else:
					r[3 + got[1]] = got[2]
		if not cfg.pike.is_empty():
			r[-1] = (s[-1] + 1) % cfg.pike.size()
		return r

	func bitten(r: Array) -> bool: return not r.is_empty() and snout(r) == r[0]

	func step(s: Array, m: int) -> Array:
		var r := tried(s, m)
		if bitten(r):
			r[0] = cfg.first
			r[1] = cfg.dir
		return r

	## Nobody lets it be bitten on purpose. Only when there is no other way left.
	func solve(from: Array, cap := 60000, banned: Array = []) -> Array:
		for careful: bool in [true, false]:
			var way := _search(from, cap, banned, careful)
			if way != [-1] or cfg.pike.is_empty():
				return way
		return [-1]

	func _search(from: Array, cap: int, banned: Array, careful: bool) -> Array:
		if won(from):
			return []
		var seen := {from: [null, -1]}
		var queue := [from]
		var i := 0
		while i < queue.size() and i < cap:
			var s: Array = queue[i]
			i += 1
			for m in 4:
				if m in banned:
					continue
				var n := tried(s, m)
				if n.is_empty() or careful and bitten(n):
					continue
				if bitten(n):
					n = step(s, m)
				if seen.has(n):
					continue
				seen[n] = [s, m]
				if won(n):
					var path := []
					var at: Variant = n
					while seen[at][1] >= 0:
						path.push_front(seen[at][1])
						at = seen[at][0]
					return path
				queue.append(n)
		return [-1]

	## 0: not good enough. Else how many moves it takes.
	func grade() -> int:
		if cfg.first in cfg.pike or cfg.goal in cfg.fly or solve(start()) == [-1]:
			return 0
		var seen := {start(): []}
		var queue := [start()]
		var good := []
		while not queue.is_empty():
			if seen.size() > 16000:
				return 0
			var s: Array = queue.pop_back()
			if won(s):
				good.append(s)
				continue
			for m in 4:
				var n := step(s, m)
				if n.is_empty():
					continue
				if not seen.has(n):
					seen[n] = []
					queue.append(n)
				seen[n].append(s)
		if good.is_empty():
			return 0
		var fine := {}
		while not good.is_empty():
			var s: Array = good.pop_back()
			if fine.has(s):
				continue
			fine[s] = true
			good.append_array(seen[s])
		if fine.size() != seen.size(): # somebody could get stuck
			return 0
		var way := _search(start(), 60000, [], true)
		if way == [-1]:
			return 0
		if logs > 0: # the log has to be needed...
			var s := start()
			var pulled := false
			for m: int in way:
				pulled = pulled or m == LICK and lick(s)[0] == "log"
				s = step(s, m)
			if not pulled:
				return 0
		if pike: # ...and the pike has to be in the way
			var ring: Array = cfg.pike
			cfg.pike = []
			var calm := solve(start()).size()
			cfg.pike = ring
			if calm >= way.size():
				return 0
		return way.size()


## A leaf on a ball. Everybody has a weight of their own, and there are stones on some seats. It is level when all weights hold
## the balance round the middle, to every side, and all four sit.
## State: the seat of each of the four, -1 while they stand. Move who * seats + seat: sit down there, or change over; behind
## these, one for each: stand up.
class Leaf extends Logic:
	const WEIGHT := {"orange": 3, "coral": 2, "cobalt": 4, "violet": 1}
	const SHAPES := {
		"line": [Vector2i(-3, 0), Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
		"cross": [Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, -1), Vector2i(0, 1), Vector2i(0, 2)],
		"ring": [Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, -1), Vector2i(0, 1), Vector2i(0, 2), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)],
	}
	var shape := "line"
	var stones := 1
	var most := 3 ## so many answers it may have

	static func shaped(kind: String, stones_: int, most_: int) -> Leaf:
		var l := Leaf.new()
		l.shape = kind
		l.stones = stones_
		l.most = most_
		return l

	func _make() -> void:
		var seats: Array = SHAPES[shape].duplicate()
		var at := shuffled(range(seats.size())).slice(0, stones)
		var stone := {}
		for i: int in at:
			stone[i] = rng.randi_range(1, 4)
		cfg = {"seats": seats, "stone": stone}

	func many() -> int: return cfg.seats.size()
	func start() -> Array: return [-1, -1, -1, -1]
	func moves() -> int: return many() * 4 + 4
	func who(m: int) -> String: return "" if m < 0 or m >= moves() else TeamLogic.FOUR[m / many() if m < many() * 4 else m - many() * 4]
	func won(s: Array) -> bool: return not s.has(-1) and tilt(s) == Vector2i.ZERO

	## To which side it leans, and how much.
	func tilt(s: Array) -> Vector2i:
		var sum := Vector2i.ZERO
		for i: int in cfg.stone:
			sum += cfg.seats[i] * int(cfg.stone[i])
		for k in 4:
			if s[k] >= 0:
				sum += cfg.seats[s[k]] * int(WEIGHT[TeamLogic.FOUR[k]])
		return sum

	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		if m >= many() * 4:
			r[m - many() * 4] = -1
			return [] if r == s else r
		var to := m % many()
		if cfg.stone.has(to) or to in s:
			return []
		r[m / many()] = to
		return r

	## Every way to sit so that it is level.
	func answers() -> Array:
		if cfg.has("answers"):
			return cfg.answers
		var out := []
		var free := range(many()).filter(func(i): return not cfg.stone.has(i))
		for a: int in free:
			for b: int in free:
				for c: int in free:
					if a == b or a == c or b == c:
						continue
					for d: int in free:
						if d != a and d != b and d != c and tilt([a, b, c, d]) == Vector2i.ZERO:
							out.append([a, b, c, d])
		cfg.answers = out
		return out

	## The answer for which the fewest have to change over. banned: moves that nobody makes.
	func solve(from: Array, _cap := 0, banned: Array = []) -> Array:
		var best := [-1]
		for to: Array in answers():
			var way := []
			var s := from.duplicate()
			while s != to:
				var next := -1
				for k in 4:
					if s[k] != to[k] and not to[k] in s:
						next = k * many() + to[k]
						break
				if next < 0: # they sit on each other's seats: one has to stand up
					for k in 4:
						if s[k] != to[k] and s[k] >= 0:
							next = many() * 4 + k
							break
				way.append(next)
				s = step(s, next)
			if (best == [-1] or way.size() < best.size()) and not way.any(func(m): return m in banned):
				best = way
		return best

	func grade() -> int:
		var n := answers().size()
		return 4 if n > 0 and n <= most and tilt(start()) != Vector2i.ZERO else 0
