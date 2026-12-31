class_name TeamLogic
## Rules of the puzzles for four explorers (Rainbow Ruins). Every move belongs to one of the four, and no puzzle can be
## solved while one of them only stands there: `needs_all` proves it for every layout.

const FOUR := ["orange", "coral", "cobalt", "violet"]

## Seeds that tools/make_team.gd has checked: solvable, needs all four, and for the stones no way into a dead end.
const SEEDS := {
	"lamps1": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40],
	"lamps2": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40],
	"lamps3": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40],
	"roll1": [35, 48, 71, 118, 128, 180, 192, 221, 222, 241, 246, 266, 296, 360, 377, 396, 430, 449, 472, 493, 568, 607, 612, 624, 644, 683, 690, 699, 706, 733, 766, 769, 781, 796, 886, 904, 916, 941, 965, 978],
	"roll2": [1, 9, 27, 50, 87, 111, 114, 123, 132, 134, 137, 140, 184, 188, 198, 210, 217, 242, 277, 279, 281, 324, 347, 362, 390, 397, 404, 428, 462, 480, 482, 489, 518, 555, 556, 560, 583, 593, 609, 618],
	"roll3": [28, 34, 36, 62, 71, 77, 104, 156, 192, 219, 237, 269, 282, 304, 315, 350, 360, 380, 386, 392, 398, 414, 419, 441, 452, 458, 485, 512, 515, 520, 546, 556, 564, 565, 574, 585, 590, 601, 621, 629],
	"twin1": [27, 117, 149, 165, 188, 277, 280, 315, 323, 450, 460, 603, 800, 827, 850, 853, 953, 1029, 1038, 1192, 1374, 1598, 1624, 1669, 1760, 1799, 1838, 1917, 1918, 1928, 1936, 1978, 2036, 2041, 2066, 2089, 2209, 2253, 2311, 2316],
	"twin2": [24, 128, 302, 384, 397, 556, 796, 958, 1058, 1059, 1291, 1616, 2006, 2317, 2519, 2649, 2870, 3070, 3107, 3582, 3589, 3769, 3929],
}


## Is there no way without one of the four?
static func needs_all(l: Logic) -> bool:
	for who: String in FOUR:
		if l.solve(l.start(), 60000, range(l.moves()).filter(func(m): return l.who(m) == who)) != [-1]:
			return false
	return true


## A floor of lamps. Whoever steps on a tile of their colour switches lamps, each in their own way: Rusty this one and those
## left and right of it, Coral this one and those above and below, Cobalt the whole cross, and little Violet only this one.
## The layouts are chosen so that there is exactly one set of tiles that lights them all.
class Lamps extends Logic:
	const REACH := {
		"orange": [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0)],
		"coral": [Vector2i.ZERO, Vector2i(0, 1), Vector2i(0, -1)],
		"cobalt": [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)],
		"violet": [Vector2i.ZERO],
	}
	var w := 3
	var h := 3
	var many := 4 ## so many tiles have to be stepped on
	var _basis := {} ## highest lamp -> [lamps, tiles that make them]

	static func sized(a: int, b: int, n: int) -> Lamps:
		var l := Lamps.new()
		l.w = a
		l.h = b
		l.many = n
		return l

	func _make() -> void:
		var own := []
		for tries in 500:
			own = shuffled(range(w * h).map(func(i): return FOUR[i % 4]))
			cfg = {"w": w, "h": h, "own": own, "masks": range(w * h).map(func(m): return _mask(own[m], m))}
			if _solvable():
				break
		var press := []
		for who: String in FOUR: # one of each colour...
			press.append(shuffled(range(w * h).filter(func(m): return own[m] == who))[0])
		for m: int in shuffled(range(w * h)): # ...and then any
			if press.size() < many and not m in press:
				press.append(m)
		var s := []
		s.resize(w * h)
		s.fill(1)
		for m: int in press:
			s = step(s, m)
		cfg.first = s

	func _mask(who: String, m: int) -> int:
		var out := 0
		for d: Vector2i in REACH[who]:
			var x := m % w + d.x
			var y := m / w + d.y
			if x >= 0 and x < w and y >= 0 and y < h:
				out |= 1 << (y * w + x)
		return out

	## Can the tiles make every pattern there is? Then every pattern has exactly one answer.
	func _solvable() -> bool:
		_basis = {}
		for m in w * h:
			var v: Array = _reduce(cfg.masks[m], 1 << m)
			if v[0] == 0:
				return false
			_basis[_top(v[0])] = v
		return true

	static func _top(v: int) -> int:
		var t := -1
		while v > 0:
			v >>= 1
			t += 1
		return t

	func _reduce(v: int, by: int) -> Array:
		for t in range(w * h - 1, -1, -1):
			if v >> t & 1 and _basis.has(t):
				v ^= _basis[t][0]
				by ^= _basis[t][1]
		return [v, by]

	func start() -> Array: return cfg.first.duplicate()
	func moves() -> int: return w * h
	func who(m: int) -> String: return cfg.own[m] if m >= 0 and m < cfg.own.size() else ""
	func won(s: Array) -> bool: return not s.has(0)

	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		for k in w * h:
			if cfg.masks[m] >> k & 1:
				r[k] = 1 - r[k]
		return r

	func solve(from: Array, _cap := 0, banned: Array = []) -> Array:
		var dark := 0
		for k in w * h:
			dark |= int(from[k] == 0) << k
		var by: int = _reduce(dark, 0)[1]
		var out := range(w * h).filter(func(m): return by >> m & 1)
		return [-1] if out.any(func(m): return m in banned) else out


## Stones on a smooth floor. Whoever is pushed rolls until a rock, the edge or the other stone stops it. Each of the four can
## push in one direction only. Gems on the way have to be picked up, and at the end every stone lies on a green field.
class Stones extends Logic:
	const WAYS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)] ## east, west, north, south
	var w := 6
	var h := 5
	var rocks := 5
	var gems := 0
	var stones := 1

	static func sized(a: int, b: int, r: int, g := 0, n := 1) -> Stones:
		var l := Stones.new()
		l.w = a
		l.h = b
		l.rocks = r
		l.gems = g
		l.stones = n
		return l

	func _make() -> void:
		var free := shuffled(range(w * h))
		var rock: Array = free.slice(0, rocks)
		free = free.slice(rocks)
		cfg = {"w": w, "h": h, "rock": rock, "first": free.slice(0, stones), "goal": free.slice(stones, stones * 2), "gem": free.slice(stones * 2, stones * 2 + gems)}

	## Where every stone lies, and at the end which gems are gone, as one number.
	func start() -> Array: return cfg.first + [0]
	func moves() -> int: return 4
	func who(m: int) -> String: return FOUR[m] if m >= 0 and m < 4 else ""

	func won(s: Array) -> bool:
		return s[-1] == (1 << (cfg.gem as Array).size()) - 1 and range(stones).all(func(i): return s[i] in cfg.goal)

	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		var d: Vector2i = WAYS[m]
		var order := range(stones) # the one in front goes first
		order.sort_custom(func(a, b): return (r[a] % w) * d.x + (r[a] / w) * d.y > (r[b] % w) * d.x + (r[b] / w) * d.y)
		for i: int in order:
			while true:
				var x: int = r[i] % w + d.x
				var y: int = r[i] / w + d.y
				var to := y * w + x
				if x < 0 or x >= w or y < 0 or y >= h or to in cfg.rock or to in r.slice(0, stones):
					break
				r[i] = to
				var g: int = cfg.gem.find(to)
				if g >= 0:
					r[-1] |= 1 << g
		return [] if r == s else r

	## 0: not good enough. Else how many pushes it takes.
	func grade() -> int:
		var way := solve(start())
		if way == [-1] or won(start()):
			return 0
		# every state one can get into, and from which of them the goal can still be reached
		var seen := {start(): []}
		var queue := [start()]
		var good := []
		while not queue.is_empty():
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
		var fine := {}
		while not good.is_empty():
			var s: Array = good.pop_back()
			if fine.has(s):
				continue
			fine[s] = true
			good.append_array(seen[s])
		return way.size() if fine.size() == seen.size() else 0
