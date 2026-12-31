class_name YearLogic
extends Logic
## Rules of Season Shore, the fifth challenge for four. A lake with six islands, and every path over the water is there in one season
## only. A bell brings the season of whoever rings it: Rusty autumn, Coral spring, Cobalt winter, Violet summer. So who rings is as
## important as where. Everybody has to get to the island with their flag, and all four have to be there at the same time.
## Later there is a beanstalk, which grows when its seasons come in the right order while somebody is on one of the two islands beside it, and becomes a path
## for all seasons; and cracked paths, which carry only one until a bell rings again. Whoever is stuck can always swim back to the shore.
## Places: 0 the shore all round, 1 to 3 the islands behind, 4 to 6 those in front, from left to right.
## State: where the four are, the season, how far the beanstalk is, which cracked paths are used up (bits).
## Moves: ring (who), swim (4 + who), and 8 + who * 7 + the place one walks to.

## Seeds that tools/make_team.gd has checked: solvable, and not without each of the four, the beanstalk or the cracks.
const SEEDS := {
	"year1": [11, 27, 146, 154, 259, 458, 495, 560, 662, 663, 752, 755, 923, 924, 942, 1026, 1047, 1076, 1098, 1209, 1250, 1475, 1535, 1711, 1725, 1823, 1846, 1877, 1901, 2181, 2213, 2233, 2310, 2387, 2450, 2463, 2508, 2638, 2651, 2812],
	"year2": [38, 83, 149, 202, 266, 291, 293, 303, 343, 425, 434, 438, 441, 454, 483, 494, 506, 511, 513, 519, 523, 532, 570, 627, 653, 707, 729, 762, 765, 795, 875, 900, 903, 919, 933, 980, 982, 1009, 1025, 1032],
	"year3": [9, 18, 40, 55, 119, 144, 153, 159, 163, 172, 206, 220, 224, 232, 236, 259, 280, 359, 362, 381, 394, 410, 424, 434, 436, 440, 449, 467, 471, 472, 498, 499, 501, 586, 589, 603, 606, 616, 645, 650],
	"year4": [8, 173, 397, 424, 476, 605, 856, 881, 933, 959, 1018, 1073, 1126, 1195, 1333, 1353, 1361, 1410, 1429, 1606, 1638, 1797, 1801, 1834, 1883, 1887, 1961, 1965, 1981, 2031, 2045, 2074, 2173, 2187, 2234, 2269, 2305, 2509, 2546, 2590],
	"year5": [23, 28, 31, 81, 102, 165, 179, 285, 289, 300, 340, 363, 374, 381, 389, 392, 439, 519, 566, 580, 587, 596, 604, 623, 639, 645, 662, 664, 672, 682, 704, 715, 719, 730, 762, 795, 817, 821, 826, 829],
	"year6": [124, 255, 411, 424, 564, 621, 679, 827, 1019, 1166, 1333, 1364, 1515, 1526, 1532, 1638, 5059, 5122, 5189, 5208, 5309, 5396, 5405, 5469, 5545, 5568, 5673, 5786, 6036, 6086, 6307, 6533, 6636, 6688, 6707, 6709, 10019, 10209, 10330, 10661, 10706, 10712, 10732, 10892, 10901, 10953, 10979, 11321, 11382, 11681, 11723, 15002, 15237, 15242, 15497, 15522, 15691, 15745, 15998, 16021, 16068, 16123, 16231, 16322, 16360, 16389, 16610, 16732],
}

const AUTUMN := 0 ## a season has the number of whoever brings it
const SPRING := 1
const WINTER := 2
const SUMMER := 3
const ALWAYS := 4 ## the path that the beanstalk makes
const NAMES := ["autumn", "spring", "winter", "summer"]
const NODES := 7
const SWIM := 3 ## so many steps are as good as swimming back

## Where paths can be: from, to, and on which side of `from` ("l", "r", "f" in front). From the shore it is the side of the island.
const GATES := [[1, 2, "r"], [2, 3, "r"], [4, 5, "r"], [5, 6, "r"], [1, 4, "f"], [2, 5, "f"], [3, 6, "f"], [0, 1, "l"], [0, 4, "l"], [0, 3, "r"], [0, 6, "r"], [0, 4, "f"], [0, 5, "f"], [0, 6, "f"]]

var paths := 7
var bells := 2 ## on islands. One stands on the shore as well, always
var wants := 0 ## so many seasons the beanstalk needs, 0: there is none
var thin := 0 ## so many paths are cracked
var _near := [] ## for every season, without and with the beanstalk: place -> [[to, bit of the crack], ...]
var _bit := {} ## path -> its bit, if it is cracked


static func sized(p: int, b: int, w := 0, t := 0) -> YearLogic:
	var l := YearLogic.new()
	l.paths = p
	l.bells = b
	l.wants = w
	l.thin = t
	return l


func _make() -> void:
	var gates := []
	var pairs := {}
	for g: int in shuffled(range(GATES.size())): # never two paths between the same two places
		var pair := [GATES[g][0], GATES[g][1]]
		if gates.size() < paths and not pairs.has(pair):
			pairs[pair] = true
			gates.append(g)
	gates.sort()
	var own := shuffled(range(paths).map(func(i): return i % 4))
	var vine := -1
	var care := []
	var order := []
	if wants > 0:
		var inner := range(paths).filter(func(i): return GATES[gates[i]][0] > 0)
		if not inner.is_empty():
			vine = inner[rng.randi_range(0, inner.size() - 1)]
			own[vine] = ALWAYS
			care = GATES[gates[vine]].slice(0, 2)
			order = shuffled(range(4)).slice(0, wants)
	var cracked: Array = shuffled(range(paths).filter(func(i): return i != vine)).slice(0, thin)
	cracked.sort()
	var spots := shuffled(range(1, NODES)).slice(0, bells)
	spots.sort()
	var goal := []
	for k in 4: # not more than two to one island
		var free := range(1, NODES).filter(func(n): return goal.count(n) < 2)
		goal.append(free[rng.randi_range(0, free.size() - 1)])
	cfg = {"path": range(paths).map(func(i): return [gates[i], own[i]]), "thin": cracked, "bell": [0] + spots, "goal": goal, "first": rng.randi_range(0, 3), "care": care, "vine": vine, "order": order}
	_ways()


func _ways() -> void:
	_bit = {}
	for i in cfg.thin.size():
		_bit[cfg.thin[i]] = 1 << i
	_near = []
	for season in 4:
		for grown in 2:
			var at := range(NODES).map(func(_n): return [])
			for i in cfg.path.size():
				var g: Array = GATES[cfg.path[i][0]]
				if cfg.path[i][1] == season or cfg.path[i][1] == ALWAYS and grown == 1:
					at[g[0]].append([g[1], _bit.get(i, 0)])
					at[g[1]].append([g[0], _bit.get(i, 0)])
			_near.append(at)


func start() -> Array: return [0, 0, 0, 0, cfg.first, 0, 0]
func moves() -> int: return 8 + 4 * NODES
func who(m: int) -> String: return "" if m < 0 or m >= moves() else TeamLogic.FOUR[m % 4 if m < 8 else (m - 8) / NODES]
func won(s: Array) -> bool: return range(4).all(func(k): return s[k] == cfg.goal[k])
func to_place(k: int, n: int) -> int: return 8 + k * NODES + n
func grown(s: Array) -> bool: return cfg.vine >= 0 and s[5] >= cfg.order.size()


## Is this path there now? (A cracked one that is used up is not.)
func open_(s: Array, i: int) -> bool:
	return (cfg.path[i][1] == s[4] or cfg.path[i][1] == ALWAYS and grown(s)) and not used(s, i)


func used(s: Array, i: int) -> bool: return s[6] & int(_bit.get(i, 0)) != 0


## Which path is between these two places, -1: none.
func path_between(a: int, b: int) -> int:
	for i in cfg.path.size():
		if GATES[cfg.path[i][0]].slice(0, 2) == [mini(a, b), maxi(a, b)]:
			return i
	return -1


## The beanstalk when season k comes: a step further, or it starts again.
func grows(s: Array, k: int) -> int:
	var n: int = cfg.order.size()
	if n == 0 or s[5] >= n:
		return s[5]
	if not s.slice(0, 4).any(func(p): return p in cfg.care):
		return 0
	return s[5] + 1 if cfg.order[s[5]] == k else int(cfg.order[0] == k)


func step(s: Array, m: int) -> Array:
	if m < 0 or m >= moves():
		return []
	var r := s.duplicate()
	if m < 4:
		if not s[m] in cfg.bell or s[4] == m and s[6] == 0:
			return []
		r[4] = m
		r[6] = 0
		if s[4] != m:
			r[5] = grows(s, m)
		return r
	var k := m % 4 if m < 8 else (m - 8) / NODES
	if m < 8:
		if s[k] == 0:
			return []
		r[k] = 0
		return r
	var to := (m - 8) % NODES
	for q: Array in _near[s[4] * 2 + int(grown(s))][s[k]]:
		if q[0] == to and s[6] & q[1] == 0:
			r[k] = to
			r[6] = s[6] | q[1]
			return r
	return []


## The cheapest way. The states are numbers here and not lists, or a phone would think for too long.
func solve(from: Array, _cap := 0, banned: Array = []) -> Array:
	if won(from):
		return []
	var n_plant: int = cfg.order.size() + 1
	var n_used: int = 1 << cfg.thin.size()
	var size: int = 2401 * 4 * n_plant * n_used
	var last := PackedInt32Array() # by which move one gets there...
	var back := PackedInt32Array() # ...and from where
	var cost := PackedInt32Array()
	last.resize(size)
	back.resize(size)
	cost.resize(size)
	cost.fill(1 << 20)
	var bell := range(NODES).map(func(n): return n in cfg.bell)
	var tends := range(NODES).map(func(n): return n in cfg.care)
	var no := {}
	for m: int in banned:
		no[m] = true
	var g: Array = cfg.goal
	var end: int = g[0] + 7 * (g[1] + 7 * (g[2] + 7 * g[3]))
	var full: int = cfg.order.size() if cfg.vine >= 0 else 99
	var x0: int = from[0] + 7 * (from[1] + 7 * (from[2] + 7 * from[3])) + 2401 * (from[4] + 4 * (from[5] + n_plant * from[6]))
	cost[x0] = 0
	last[x0] = -1
	var line := [[x0], [], [], []] # what is so far away, one step, two, three
	var c := 0
	const PLACE := [1, 7, 49, 343]
	while not (line[0].is_empty() and line[1].is_empty() and line[2].is_empty() and line[3].is_empty()):
		var now: Array = line[0]
		var next: Array = line[1]
		var far: Array = line[3]
		for x: int in now:
			if cost[x] < c:
				continue
			var at := x % 2401
			if at == end:
				var way := []
				while last[x] >= 0:
					way.push_front(last[x])
					x = back[x]
				return way
			var rest := x / 2401
			var season := rest % 4
			var plant := rest / 4 % n_plant
			var gone := rest / 4 / n_plant
			var near: Array = _near[season * 2 + int(plant >= full)]
			for k in 4:
				var p: int = at / PLACE[k] % 7
				for q: Array in near[p]:
					if gone & q[1]:
						continue
					var m: int = 8 + k * 7 + q[0]
					var y: int = x + (q[0] - p) * PLACE[k] + 9604 * n_plant * q[1]
					if cost[y] > c + 1 and not no.has(m):
						cost[y] = c + 1
						last[y] = m
						back[y] = x
						next.append(y)
			for k in 4:
				var p: int = at / PLACE[k] % 7
				if bell[p] and (season != k or gone != 0) and not no.has(k):
					var np := plant
					if season != k and n_plant > 1 and plant < full:
						var cared: bool = tends[at % 7] or tends[at / 7 % 7] or tends[at / 49 % 7] or tends[at / 343]
						np = 0 if not cared else plant + 1 if cfg.order[plant] == k else int(cfg.order[0] == k)
					var y := at + 2401 * (k + 4 * np)
					if cost[y] > c + 1:
						cost[y] = c + 1
						last[y] = k
						back[y] = x
						next.append(y)
				if p > 0 and not no.has(4 + k):
					var y: int = x - p * PLACE[k]
					if cost[y] > c + SWIM:
						cost[y] = c + SWIM
						last[y] = 4 + k
						back[y] = x
						far.append(y)
		line.pop_front()
		line.append([])
		c += 1
	return [-1]


## 0: not good enough. Else how often a bell has to ring.
func grade() -> int:
	if wants > 0 and cfg.vine < 0:
		return 0
	var way := solve(start())
	if way == [-1]:
		return 0
	var rings := way.filter(func(m): return m < 4)
	if way.any(func(m): return m >= 4 and m < 8) or range(4).any(func(k): return not k in rings): # nobody has to swim, everybody has to ring
		return 0
	if wants > 0: # not without the beanstalk
		var l := _twin()
		l.cfg.path[cfg.vine] = [cfg.path[cfg.vine][0], 9]
		l._ways()
		if l.solve(start()) != [-1]:
			return 0
	if thin > 0: # and the cracks have to make it harder
		var l := _twin()
		l.cfg.thin = []
		l._ways()
		var easy := l.solve(start())
		if easy.size() >= way.size() or wants == 0 and easy.filter(func(m): return m < 4).size() >= rings.size():
			return 0
	return rings.size()


func _twin() -> YearLogic:
	var l := YearLogic.sized(paths, bells, wants, thin)
	l.cfg = cfg.duplicate(true)
	return l
