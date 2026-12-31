class_name MeadowLogic
## Rules of Midnight Meadow, the third challenge for four. It is night, and everything is about light: whose lantern shines
## where, how large a shadow is, and who can walk on whose light.

## Seeds that tools/make_team.gd has checked: solvable, needs all four, few answers, and nobody can get into a dead end.
const SEEDS := {
	"garden1": [18, 22, 276, 324, 325, 408, 472, 476, 491, 700, 779, 938, 983, 990, 1123, 1138, 1182, 1234, 1470, 1529, 1972, 2098, 2358, 2507, 2523, 2606, 2747, 2866, 2991, 3132],
	"garden2": [10, 18, 57, 65, 70, 79, 86, 109, 129, 153, 159, 165, 167, 213, 217, 232, 242, 257, 262, 273, 275, 301, 324, 325, 353, 364, 371, 394, 415, 433, 455, 463, 519, 535, 546, 561, 573, 584, 619, 662],
	"garden3": [5, 6, 16, 18, 22, 23, 34, 35, 58, 61, 63, 95, 105, 122, 143, 162, 173, 181, 200, 215, 229, 230, 245, 251, 258, 270, 377, 386, 422, 455, 463, 475, 502, 505, 520, 528, 529, 534, 539, 562],
	"shadow1": [3, 4, 14, 27, 42, 50, 62, 74, 90, 100, 105, 123, 131, 135, 145, 161, 165, 168, 172, 174, 180, 193, 198, 200, 212, 214, 230, 231, 237, 250, 259, 267, 289, 295, 327, 340, 343, 346, 348, 365],
	"shadow2": [6, 11, 13, 23, 33, 36, 43, 45, 48, 55, 56, 57, 60, 73, 76, 84, 85, 91, 93, 95, 96, 103, 105, 116, 137, 151, 161, 165, 183, 184, 188, 190, 195, 197, 206, 207, 226, 232, 234, 235],
	"shadow3": [8, 164, 203, 205, 505, 708, 709, 740, 785, 843, 861, 910, 997, 1030, 1033, 1174, 1201, 1207, 1255, 1288, 1319, 1424, 1480, 1515, 1587, 1611, 1855, 1874, 1935, 2014, 2100, 2135, 2215, 2272, 2289, 2301, 2321, 2322, 2688, 2693],
	"shadow4": [7, 11, 13, 23, 24, 26, 31, 35, 45, 54, 55, 56, 60, 63, 70, 85, 92, 103, 105, 112, 133, 136, 141, 142, 146, 155, 156, 159, 169, 195, 214, 239, 245, 249, 251, 252, 266, 274, 275, 285],
	"beams1": [1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 17, 18, 19, 21, 22, 23, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 41, 42, 43, 45, 46, 48],
	"beams2": [9, 34, 40, 57, 70, 74, 78, 81, 118, 123, 125, 131, 136, 157, 160, 173, 187, 189, 199, 210, 212, 213, 218, 220, 231, 249, 298, 318, 331, 337, 340, 346, 347, 353, 373, 374, 380, 384, 394, 404],
	"beams3": [212, 218, 253, 342, 382, 438, 456, 590, 625, 630, 646, 782, 816, 826, 936, 975, 1031, 1032, 1053, 1058, 1072, 1076, 1125, 1138, 1202, 1242, 1298, 1300, 1313, 1370, 1374, 1417, 1471, 1491, 1543, 1590, 1616, 1757, 1758, 1759],
}


## Four who only have to stand in the right places. State: the cell of each of the four, -1 while they are somewhere else, and
## from many() on: on the shoulders of that one. Move who * (many() + 5) + where: a cell, somebody's shoulders, or away from here.
class Places extends Logic:
	var w := 5
	var h := 4
	var most := 2 ## so many answers it may have

	func many() -> int: return w * h
	func span() -> int: return many() + 5
	func start() -> Array: return [-1, -1, -1, -1]
	func moves() -> int: return span() * 4
	func who(m: int) -> String: return TeamLogic.FOUR[m / span()] if m >= 0 and m < moves() else ""
	func open_(c: int) -> bool: return c >= 0 and c < many() and not c in cfg.shut
	## May k sit on the shoulders of j at all?
	func carries(_j: int, _k: int) -> bool: return false
	func rides(s: Array, k: int) -> int: return s[k] - many() if s[k] >= many() else -1
	func rider(s: Array, j: int) -> int: return s.find(many() + j)
	func away(k: int) -> int: return k * span() + many() + 4

	func step(s: Array, m: int) -> Array:
		var k := m / span()
		var to := m % span()
		var r := s.duplicate()
		if to == many() + 4:
			r[k] = -1
			return [] if r == s else r
		if to >= many(): # up
			var j := to - many()
			if j == k or not carries(j, k) or s[k] >= many() or s[j] >= many() or rider(s, k) >= 0 or rider(s, j) >= 0:
				return []
		elif not open_(to) or to in s or s[k] >= many():
			return []
		r[k] = to
		return r

	## Every way to stand that is right.
	func answers() -> Array:
		if not cfg.has("answers"):
			cfg.answers = _answers()
		return cfg.answers

	func _answers() -> Array: return []
	func won(s: Array) -> bool: return s in answers()

	## The answer for which the fewest have to move. banned: moves that nobody makes.
	func solve(from: Array, _cap := 0, banned: Array = []) -> Array:
		var best := [-1]
		for to: Array in answers():
			var way := _way(from, to)
			if (best == [-1] or way.size() < best.size()) and not way.any(func(m): return m in banned):
				best = way
		return best

	func _way(from: Array, to: Array) -> Array:
		var way := []
		var s := from.duplicate()
		while s != to and way.size() < 24:
			var m := -1
			for k in 4: # first those who stand, then those who climb onto somebody
				if s[k] != to[k] and to[k] < many():
					m = away(k) if s[k] >= many() else (k * span() + to[k] if not to[k] in s else -1)
					if m >= 0:
						break
			for k in 4 if m < 0 else 0:
				if s[k] != to[k] and to[k] >= many():
					var j: int = to[k] - many()
					if s[k] >= many():
						m = away(k)
					elif rider(s, k) >= 0:
						m = away(rider(s, k))
					elif s[j] == to[j]:
						m = away(rider(s, j)) if rider(s, j) >= 0 else k * span() + to[k]
					if m >= 0:
						break
			for k in 4 if m < 0 else 0: # they stand in each other's places: one has to step aside
				if s[k] != to[k] and s[k] >= 0:
					m = away(k)
					break
			way.append(m)
			s = step(s, m)
		return way

	func grade() -> int:
		var n := answers().size()
		return 4 if n > 0 and n <= most else 0

	## Can everybody get to every free cell? All round the field there is room.
	func joined() -> bool:
		var seen := {}
		var queue := range(many()).filter(func(c): return open_(c) and (c % w in [0, w - 1] or c / w in [0, h - 1]))
		for c: int in queue:
			seen[c] = true
		while not queue.is_empty():
			var c: int = queue.pop_back()
			for d: Array in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var x: int = c % w + d[0]
				var y: int = c / w + d[1]
				var to := y * w + x
				if x >= 0 and x < w and y >= 0 and y < h and open_(to) and not seen.has(to):
					seen[to] = true
					queue.append(to)
		return seen.size() == range(many()).filter(open_).size()


## Lanterns in a garden at night. Everybody's lantern shines in its own way: Rusty's to the left and right, Coral's ahead and
## back, both until a bush stops it. Cobalt's shines all four ways, but only two cells far, and little Violet's all around her.
## Every moonflower wants light, the big ones that of two lanterns, and no animal that sleeps may get any.
class Garden extends Places:
	const FAR := 2 ## Cobalt
	var bushes := 4
	var flowers := 5
	var sleepers := 2
	var large := 0 ## so many of the flowers want two lanterns

	static func sized(a: int, b: int, bushes_: int, flowers_: int, sleepers_: int, large_ := 0, most_ := 2) -> Garden:
		var l := Garden.new()
		l.w = a
		l.h = b
		l.bushes = bushes_
		l.flowers = flowers_
		l.sleepers = sleepers_
		l.large = large_
		l.most = most_
		return l

	func _make() -> void:
		var c := shuffled(range(many()))
		var bush: Array = c.slice(0, bushes)
		c = c.slice(bushes)
		var stand: Array = c.slice(0, 4) # an answer first, and then flowers where its light falls
		cfg = {"w": w, "h": h, "bush": bush, "shut": bush}
		var by := {} # cell -> whose lanterns light it
		for k in 4:
			for q: int in shine(k, stand[k]):
				if not q in stand:
					by[q] = by.get(q, []) + [k]
		var bright := shuffled(by.keys())
		var bloom: Array = bright.filter(func(q): return by[q].size() >= 2).slice(0, large)
		cfg.big = bloom.duplicate()
		for k in 4: # one flower for each that nobody else can reach from there
			var own := bright.filter(func(q): return by[q] == [k])
			if not own.is_empty():
				bloom.append(own[0])
		for q: int in bright:
			if bloom.size() < flowers and not q in bloom:
				bloom.append(q)
		var dark := shuffled(range(many()).filter(func(q): return not by.has(q) and not q in stand and not q in bush))
		cfg.flower = bloom
		cfg.asleep = []
		cfg.shut = bush + bloom
		for i in mini(sleepers, dark.size()): # animals sleep where they rule out as many other answers as possible
			var others := _find(60).filter(func(s): return s != stand)
			var best: int = dark[0]
			var top := -1
			for q: int in dark:
				var n := others.filter(func(s): return q in s or range(4).any(func(k): return q in shine(k, s[k]))).size()
				if n > top:
					top = n
					best = q
			dark.erase(best)
			cfg.asleep.append(best)
			cfg.shut = bush + bloom + cfg.asleep

	## The cells that the lantern of k lights from here, without the one they stand on.
	func shine(k: int, c: int) -> Array:
		if c < 0 or c >= many():
			return []
		var out := []
		var x: int = c % w
		var y: int = c / w
		if k == 3:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if (dx or dy) and x + dx >= 0 and x + dx < w and y + dy >= 0 and y + dy < h and not (y + dy) * w + x + dx in cfg.bush:
						out.append((y + dy) * w + x + dx)
			return out
		for d: Array in [[[1, 0], [-1, 0]], [[0, 1], [0, -1]], [[1, 0], [-1, 0], [0, 1], [0, -1]]][k]:
			for i in range(1, FAR + 1 if k == 2 else 99):
				var a: int = x + d[0] * i
				var b: int = y + d[1] * i
				if a < 0 or a >= w or b < 0 or b >= h or b * w + a in cfg.bush:
					break
				out.append(b * w + a)
		return out

	func wants(i: int) -> int: return 2 if i < cfg.big.size() else 1
	## So many lanterns shine on flower i.
	func light_on(s: Array, i: int) -> int: return range(4).filter(func(k): return cfg.flower[i] in shine(k, s[k])).size()
	func _answers() -> Array: return _find(most + 1)

	## At most so many answers.
	func _find(cap: int) -> Array:
		var all := (1 << (cfg.flower as Array).size()) - 1
		var twice := (1 << (cfg.big as Array).size()) - 1 # they come first among the flowers
		var good := [] # for each of them: [cell, which flowers it lights], only where nobody wakes up
		for k in 4:
			var here := []
			for c: int in range(many()).filter(open_):
				var on := shine(k, c)
				if not on.any(func(q): return q in cfg.asleep):
					here.append([c, on.reduce(func(sum, q): return sum | (1 << cfg.flower.find(q) if q in cfg.flower else 0), 0)])
			good.append(here)
		var out := []
		for a: Array in good[0]:
			for b: Array in good[1]:
				if a[0] == b[0]:
					continue
				for c: Array in good[2]:
					if c[0] == a[0] or c[0] == b[0]:
						continue
					var one: int = a[1] | b[1] | c[1]
					var two: int = a[1] & b[1] | (a[1] | b[1]) & c[1]
					for d: Array in good[3]:
						if one | d[1] == all and (two | one & d[1]) & twice == twice and d[0] != a[0] and d[0] != b[0] and d[0] != c[0]:
							out.append([a[0], b[0], c[0], d[0]])
							if out.size() >= cap:
								return out
		return out

	func grade() -> int:
		if cfg.big.size() < large or cfg.flower.size() < flowers or cfg.asleep.size() < sleepers or not joined() or super() == 0:
			return 0
		for s: Array in answers(): # nobody's lantern may be needless
			for k in 4:
				var less := s.duplicate()
				less[k] = -1
				if range(flowers).all(func(i): return light_on(less, i) >= wants(i)):
					return 0
		return 4


## A wall of cloth, and a row of lamps in front of it. Whoever stands between them throws a shadow straight onto the wall:
## Violet one block high, Coral two, Rusty three, Cobalt four. With every row closer to the lamps it is one block higher. On
## somebody's shoulders one is as high as both together; a lighter one sits on a heavier one. All shadows together have to be
## exactly the picture on the wall, and where one stands behind the other only the higher shadow counts.
class Shadows extends Places:
	const SIZE := [3, 2, 4, 1] ## in the order of TeamLogic.FOUR
	var holes := 2
	var towers := 0 ## so many have to sit on somebody's shoulders
	var hidden := false ## somebody has to stand in the shadow of another

	static func sized(a: int, b: int, holes_: int, towers_ := 0, hidden_ := false, most_ := 2) -> Shadows:
		var l := Shadows.new()
		l.w = a
		l.h = b
		l.holes = holes_
		l.towers = towers_
		l.hidden = hidden_
		l.most = most_
		return l

	func carries(j: int, k: int) -> bool: return towers > 0 and SIZE[j] > SIZE[k]

	func _make() -> void:
		var c := shuffled(range(many()))
		cfg = {"w": w, "h": h, "shut": c.slice(0, holes)}
		c = c.slice(holes)
		var s: Array = c.slice(0, 4)
		var pairs := []
		for j in 4:
			for k in 4:
				if carries(j, k):
					pairs.append([j, k])
		var up := 0
		for p: Array in shuffled(pairs):
			if up < towers and s[p[0]] < many() and s[p[1]] < many() and rider(s, p[0]) < 0 and rider(s, p[1]) < 0:
				s[p[1]] = many() + p[0]
				up += 1
		cfg.want = heights(s)
		cfg.plan = s

	## How high the shadow is in every column.
	func heights(s: Array) -> Array:
		var out := []
		out.resize(w)
		out.fill(0)
		for k in 4:
			if s[k] < 0 or s[k] >= many():
				continue
			var x: int = s[k] % w
			out[x] = maxi(out[x], tall(s, k))
		return out

	func tall(s: Array, k: int) -> int:
		var up := rider(s, k)
		return int(SIZE[k]) + (int(SIZE[up]) if up >= 0 else 0) + int(s[k]) / w

	func _answers() -> Array:
		var out := []
		var mounts := [[-1, -1, -1, -1]] # who sits on whom
		if towers > 0:
			for a in range(-1, 4):
				for b in range(-1, 4):
					for c in range(-1, 4):
						var on := [a, b, -1, c] # nobody can carry Cobalt
						if on == mounts[0] or range(4).any(func(k): return on[k] >= 0 and (not carries(on[k], k) or on[on[k]] >= 0 or on.count(on[k]) > 1)):
							continue
						mounts.append(on)
		var open := range(many()).filter(open_)
		for on: Array in mounts:
			var s := []
			for k in 4:
				s.append(many() + int(on[k]) if on[k] >= 0 else -1)
			_place(s, 0, open, out)
			if out.size() > most:
				break
		return out

	func _place(s: Array, k: int, open: Array, out: Array) -> void:
		if out.size() > most:
			return
		if k == 4:
			if heights(s) == cfg.want:
				out.append(s.duplicate())
			return
		if s[k] >= many():
			_place(s, k + 1, open, out)
			return
		for c: int in open:
			if c in s:
				continue
			s[k] = c
			if tall(s, k) <= cfg.want[c % w]:
				_place(s, k + 1, open, out)
			s[k] = -1

	func grade() -> int:
		if not joined() or super() == 0:
			return 0
		for s: Array in answers():
			if range(4).filter(func(k): return s[k] >= many()).size() != towers:
				return 0
			var stand := range(4).filter(func(k): return s[k] < many())
			var cols := {}
			for k: int in stand:
				cols[int(s[k]) % w] = true
			if (cols.size() < stand.size()) != hidden:
				return 0
		return 4


## Islands in the dark, and bridges of light between them. Every bridge has the colour of one of the four. It is there while
## that one stands at either end of it, and carries everybody but them. So nobody can get across alone.
## State: the island of each of the four. Move who * bridges + bridge: over it, to the other end.
class Beams extends Logic:
	var cols := 2 ## of islands, between the two shores
	var rows := 2
	var lines := 8 ## so many bridges

	static func sized(a: int, b: int, n: int) -> Beams:
		var l := Beams.new()
		l.cols = a
		l.rows = b
		l.lines = n
		return l

	## 0 is the shore where they begin, then the islands column by column, and at last the other shore.
	func isles() -> int: return cols * rows + 2
	func isle(x: int, y: int) -> int: return 1 + x * rows + y
	func goal() -> int: return isles() - 1

	func _make() -> void:
		var may := []
		for y in rows:
			may.append([0, isle(0, y)])
			may.append([isle(cols - 1, y), goal()])
			for x in cols - 1:
				may.append([isle(x, y), isle(x + 1, y)])
		for x in cols:
			for y in rows - 1:
				may.append([isle(x, y), isle(x, y + 1)])
		may = shuffled(may).slice(0, lines)
		may.sort()
		var own := shuffled(range(may.size()).map(func(i): return i % 4))
		cfg = {"line": range(may.size()).map(func(i): return may[i] + [own[i]])}

	func start() -> Array: return [0, 0, 0, 0]
	func moves() -> int: return (cfg.line as Array).size() * 4
	func who(m: int) -> String: return TeamLogic.FOUR[m / cfg.line.size()] if m >= 0 and m < moves() else ""
	func won(s: Array) -> bool: return s.all(func(i): return i == goal())
	## Is there light on bridge b?
	func lit(s: Array, b: int) -> bool: return s[cfg.line[b][2]] in [cfg.line[b][0], cfg.line[b][1]]

	func step(s: Array, m: int) -> Array:
		var k: int = m / cfg.line.size()
		var l: Array = cfg.line[m % cfg.line.size()]
		if l[2] == k or not s[k] in [l[0], l[1]] or not s[l[2]] in [l[0], l[1]]:
			return []
		var r := s.duplicate()
		r[k] = l[1] if s[k] == l[0] else l[0]
		return r

	## 0: not good enough. Else how many crossings it takes.
	func grade() -> int:
		var way := solve(start())
		if way == [-1]:
			return 0
		var used := {}
		for m: int in way:
			used[cfg.line[m % cfg.line.size()][2]] = true
		if used.size() < 4: # everybody has to give light
			return 0
		var seen := {start(): []}
		var queue := [start()]
		var good := []
		while not queue.is_empty():
			var s: Array = queue.pop_back()
			if won(s):
				good.append(s)
				continue
			for m in moves():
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
