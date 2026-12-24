class_name Puzzles2
## Rules for Glow Grove, Crystal Mine and the Star Observatory.


static func checker(m: int, w: int) -> String:
	return "orange" if (m % w + m / w) % 2 == 0 else "coral"


## Touching a mushroom flips it and its four neighbours. Light them all.
class Lights extends Logic:
	var w := 3
	var h := 3

	static func sized(a: int, b: int) -> Lights:
		var l := Lights.new()
		l.w = a
		l.h = b
		return l

	func _make() -> void:
		var s := []
		s.resize(w * h)
		s.fill(1)
		cfg = {"w": w, "h": h, "first": s}
		for m in shuffled(range(w * h)).slice(0, rng.randi_range(3, w * h / 2 + 1)):
			s = step(s, m)
		cfg.first = s

	func start() -> Array: return cfg.first.duplicate()
	func moves() -> int: return w * h
	func who(m: int) -> String: return Puzzles2.checker(m, w)

	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		var x := m % w
		var y := m / w
		for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if x + d.x >= 0 and x + d.x < w and y + d.y >= 0 and y + d.y < h:
				var k := (y + d.y) * w + x + d.x
				r[k] = 1 - r[k]
		return r

	func won(s: Array) -> bool: return not s.has(0)

	## Choose the first row freely; every later press is then forced.
	func solve(from: Array, _cap := 0, _b: Array = []) -> Array:
		var best := [-1]
		for code in 1 << w:
			var s := from
			var out := []
			for m in w * h:
				var hit: bool = (code >> m & 1) == 1 if m < w else s[m - w] == 0
				if hit:
					s = step(s, m)
					out.append(m)
			if won(s) and (best == [-1] or out.size() < best.size()):
				best = out
		return best

	func grade() -> int:
		var p := solve(start())
		var t := turns(p)
		return p.size() if p != [-1] and mini(t.x, t.y) >= 1 else 0


## Stepping stones. Some are loose. A stone you stand on tells how many of its
## eight neighbours are loose, so the way over can be worked out.
class Stones extends Logic:
	var w := 6
	var h := 4

	static func sized(a: int, b: int) -> Stones:
		var l := Stones.new()
		l.w = a
		l.h = b
		return l

	func _make() -> void:
		var loose := []
		loose.resize(w * h)
		loose.fill(0)
		for y in h:
			for x in range(1, w - 1):
				loose[y * w + x] = 1 if rng.randf() < 0.40 else 0
		cfg = {"w": w, "h": h, "loose": loose}

	func around(m: int) -> Array:
		var out := []
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var x: int = m % w + dx
				var y: int = m / w + dy
				if (dx or dy) and x >= 0 and y >= 0 and x < w and y < h:
					out.append(y * w + x)
		return out

	func beside(m: int) -> Array:
		return around(m).filter(func(k): return k % w == m % w or k / w == m / w)

	func number(m: int) -> int:
		return around(m).reduce(func(a, k): return a + cfg.loose[k], 0)

	## Stones that can be proven solid from the ones stood on, and proven loose.
	func deduce(stood: Array) -> Array:
		var edge := []
		for m: int in stood:
			for k: int in around(m):
				if not stood.has(k) and not edge.has(k):
					edge.append(k)
		if edge.size() > 13:
			return [[], []]
		var can_be := []
		can_be.resize(edge.size())
		can_be.fill(0)
		for code in 1 << edge.size():
			var ok := true
			for m: int in stood:
				var n := 0
				for k: int in around(m):
					var i := edge.find(k)
					if i >= 0:
						n += code >> i & 1
				if n != number(m):
					ok = false
					break
			if ok:
				for i in edge.size():
					can_be[i] |= 2 if code >> i & 1 else 1
		var good := []
		var bad := []
		for i in edge.size():
			if can_be[i] == 1: good.append(edge[i])
			elif can_be[i] == 2: bad.append(edge[i])
		return [good, bad]

	## Shortest dry way between two stones over solid ones (or over `only`).
	func way(from: int, goal: Callable, only: Array = []) -> Array:
		var back := {from: -1}
		var queue := [from]
		while not queue.is_empty():
			var m: int = queue.pop_front()
			if goal.call(m):
				var out := []
				while m != -1:
					out.push_front(m)
					m = back[m]
				return out
			for k: int in beside(m):
				if not back.has(k) and cfg.loose[k] == 0 and (only.is_empty() or only.has(k)):
					back[k] = m
					queue.append(k)
		return []

	func grade() -> int:
		var stood := range(h).map(func(y): return y * w)
		var rounds := 0
		for turn in 30:
			if stood.any(func(m): return m % w == w - 1):
				var p := way(stood[0], func(m): return m % w == w - 1)
				return rounds if cfg.loose.count(1) >= w * h / 5 and p.size() > w else 0
			var fresh: Array = deduce(stood)[0].filter(func(k): return beside(k).any(func(q): return stood.has(q)))
			if fresh.is_empty():
				return 0 # would need a guess
			stood.append_array(fresh)
			rounds += 1
		return 0


## Log slices on three stumps: never a larger slice on a smaller one.
class Stumps extends Logic:
	const WAYS := [[0, 1], [1, 2], [2, 0], [1, 0], [2, 1], [0, 2]]
	var n := 3

	static func sized(k: int) -> Stumps:
		var l := Stumps.new()
		l.n = k
		return l

	func _make() -> void:
		var s := []
		for i in n:
			s.append(0 if n < 5 and rng.randf() < 2.0 else rng.randi_range(0, 2))
		cfg = {"n": n, "first": s}
		if rng.randf() < 0.5 and n > 3:
			for i in n:
				s[i] = rng.randi_range(0, 2)

	func start() -> Array: return cfg.first.duplicate()
	func moves() -> int: return 6
	func who(m: int) -> String: return "orange" if m % 2 == 0 else "coral"

	func step(s: Array, m: int) -> Array:
		var a := s.find(WAYS[m][0]) # index 0 is the smallest slice
		var b := s.find(WAYS[m][1])
		if a < 0 or b >= 0 and b < a:
			return []
		var r := s.duplicate()
		r[a] = WAYS[m][1]
		return r

	func won(s: Array) -> bool: return s.count(2) == n

	func grade() -> int:
		var p := solve(start())
		var t := turns(p)
		return p.size() if p != [-1] and mini(t.x, t.y) >= 2 else 0


## Heavy slabs that only slide along their own length. Free the gold one.
## Orange moves the ones lying east-west, Coral those lying north-south.
class Slabs extends Logic:
	const N := 6

	## Layouts come ready-made: [[x, y, length, 0 east-west or 1 north-south], ...]
	static func from(rows: Array) -> Slabs:
		var l := Slabs.new()
		l.cfg = {"slabs": rows}
		return l

	func start() -> Array: return cfg.slabs.map(func(b): return b[1] if b[3] else b[0])
	func moves() -> int: return cfg.slabs.size() * 2
	func who(m: int) -> String: return "" if m / 2 >= cfg.slabs.size() else ("coral" if cfg.slabs[m / 2][3] else "orange")

	func cells(s: Array, k: int) -> Array:
		var b: Array = cfg.slabs[k]
		return range(b[2]).map(func(i): return Vector2i(b[0], s[k] + i) if b[3] else Vector2i(s[k] + i, b[1]))

	func step(s: Array, m: int) -> Array:
		var k := m / 2
		var b: Array = cfg.slabs[k]
		var to: int = s[k] + (1 if m % 2 else -1)
		if to < 0 or to + b[2] > N:
			return []
		var lead: int = to + b[2] - 1 if m % 2 else to
		var x: int = b[0] if b[3] else lead
		var y: int = lead if b[3] else b[1]
		for j in s.size():
			if j == k:
				continue
			var q: Array = cfg.slabs[j]
			if q[3]:
				if x == q[0] and y >= s[j] and y < s[j] + q[2]:
					return []
			elif y == q[1] and x >= s[j] and x < s[j] + q[2]:
				return []
		var r := s.duplicate()
		r[k] = to
		return r

	func won(s: Array) -> bool: return s[0] == N - 2

	func solve(from_s: Array, cap := 60000, _b: Array = []) -> Array:
		if won(from_s):
			return []
		var n := from_s.size()
		var mask := [] # mask[slab][position]
		for k in n:
			var row := []
			for p in N - cfg.slabs[k][2] + 1:
				var s := from_s.duplicate()
				s[k] = p
				var bits := 0
				for c: Vector2i in cells(s, k):
					bits |= 1 << (c.y * N + c.x)
				row.append(bits)
			mask.append(row)
		var first := 0
		for k in n:
			first |= from_s[k] << (k * 3)
		var seen := {first: 0}
		var queue := PackedInt64Array([first])
		var back := PackedInt32Array([-1])
		var by := PackedByteArray([0])
		var i := 0
		while i < queue.size() and i < cap:
			var q := queue[i]
			var full := 0
			for k in n:
				full |= mask[k][q >> (k * 3) & 7]
			for k in n:
				var p := q >> (k * 3) & 7
				var rest: int = full & ~mask[k][p]
				for d in 2:
					var t := p + (1 if d else -1)
					if t < 0 or t >= mask[k].size() or rest & mask[k][t]:
						continue
					var nx := q & ~(7 << (k * 3)) | t << (k * 3)
					if seen.has(nx):
						continue
					seen[nx] = 1
					queue.append(nx)
					back.append(i)
					by.append(k * 2 + d)
					if k == 0 and t == N - 2:
						var path := []
						var j := queue.size() - 1
						while j > 0:
							path.push_front(by[j])
							j = back[j]
						return path
			i += 1
		return [-1]


## A stone golem follows a short list of commands, several times over.
class Golem extends Logic:
	const DIRS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	const W := 7
	const H := 5
	var n := 4
	var loops := 2

	static func sized(slots: int, times: int) -> Golem:
		var l := Golem.new()
		l.n = slots
		l.loops = times
		return l

	func _make() -> void:
		var prog := []
		for i in n:
			prog.append([0, 0, 1, 2][rng.randi_range(0, 3)])
		var at := Vector2i(rng.randi_range(0, W - 1), rng.randi_range(0, H - 1))
		cfg = {"n": n, "loops": loops, "from": at, "dir": rng.randi_range(0, 3), "blocks": [], "goal": Vector2i(-9, -9)}
		var path := run(prog)
		cfg.goal = path[-1][0]
		var used := path.map(func(p): return p[0])
		for i in rng.randi_range(5, 10):
			var c := Vector2i(rng.randi_range(0, W - 1), rng.randi_range(0, H - 1))
			if not used.has(c) and not cfg.blocks.has(c):
				cfg.blocks.append(c)
		cfg.prog = prog

	## Every pose of one run: [cell, direction, bumped].
	func run(prog: Array) -> Array:
		var p: Vector2i = cfg.from
		var d: int = cfg.dir
		var out := [[p, d, false]]
		for t in loops:
			for c: int in prog:
				var bump := false
				if c == 0:
					var q: Vector2i = p + DIRS[d]
					if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or cfg.blocks.has(q):
						bump = true
					else:
						p = q
				else:
					d = (d + (3 if c == 1 else 1)) % 4
				out.append([p, d, bump])
				if bump:
					return out
				if p == cfg.goal:
					return out
		return out

	func reaches(prog: Array) -> bool: return run(prog)[-1][0] == cfg.goal and not run(prog)[-1][2]

	# state: commands, number of runs, arrived
	func start() -> Array:
		var a := []
		a.resize(n)
		a.fill(0)
		return a + [0, 0]
	func moves() -> int: return n + 1
	func who(m: int) -> String: return "" if m >= n else ("orange" if m % 2 == 0 else "coral")
	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		if m < n:
			r[m] = (r[m] + 1) % 3
			r[n + 1] = 0
		else:
			r[n] += 1
			r[n + 1] = 1 if reaches(s.slice(0, n)) else 0
		return r
	func won(s: Array) -> bool: return s[n + 1] == 1

	func answers() -> Array:
		var out := []
		for code in int(pow(3, n)):
			var c := code
			var p := []
			for i in n:
				p.append(c % 3)
				c /= 3
			if reaches(p):
				out.append(p)
		return out

	func solve(from_s: Array, _cap := 0, _b: Array = []) -> Array:
		var best := [-1]
		for a: Array in answers():
			var out := []
			for i in n:
				for k in posmod(a[i] - from_s[i], 3):
					out.append(i)
			if best == [-1] or out.size() < best.size():
				best = out
		return best + [n] if best != [-1] else best

	func grade() -> int:
		if cfg.goal == cfg.from or run(cfg.prog)[-1][2]:
			return 0
		var far := absi(cfg.goal.x - cfg.from.x) + absi(cfg.goal.y - cfg.from.y)
		var a := answers()
		if far < 4 or a.is_empty() or a.size() > maxi(2, int(pow(3, n) * 0.02)):
			return 0
		var best: int = a.map(func(p): return run(p).size()).min()
		return best if cfg.blocks.size() >= 5 else 0


## A hidden picture. Numbers tell the lengths of the glowing groups in each row
## and column. Orange knows the rows, Coral the columns.
class Picture extends Logic:
	var w := 5
	var h := 5

	static func sized(a: int, b: int) -> Picture:
		var l := Picture.new()
		l.w = a
		l.h = b
		return l

	static func groups(line: Array) -> Array:
		var out := []
		var k := 0
		for v: int in line + [0]:
			if v == 1:
				k += 1
			elif k > 0:
				out.append(k)
				k = 0
		return out if out else [0]

	func _make() -> void:
		var a := []
		for i in w * h:
			a.append(1 if rng.randf() < 0.56 else 0)
		cfg = {"w": w, "h": h, "answer": a}
		cfg.rows = range(h).map(func(y): return groups(a.slice(y * w, y * w + w)))
		cfg.cols = range(w).map(func(x): return groups(range(h).map(func(y): return a[y * w + x])))

	func _lines(size: int, want: Array) -> Array:
		var out := []
		for code in 1 << size:
			var l := range(size).map(func(i): return code >> i & 1)
			if groups(l) == want:
				out.append(l)
		return out

	## Solves like a person would: only what a single line proves. 0 if stuck.
	func line_solve() -> int:
		var g := []
		g.resize(w * h)
		g.fill(-1)
		for pass_ in 20:
			var changed := false
			for k in w + h:
				var idx: Array = range(w).map(func(x): return k * w + x) if k < h else range(h).map(func(y): return y * w + k - h)
				var fits := _lines(idx.size(), cfg.rows[k] if k < h else cfg.cols[k - h]).filter(func(l): return range(idx.size()).all(func(i): return g[idx[i]] < 0 or g[idx[i]] == l[i]))
				for i in idx.size():
					if g[idx[i]] < 0 and fits.size() > 0 and fits.all(func(l): return l[i] == fits[0][i]):
						g[idx[i]] = fits[0][i]
						changed = true
			if not g.has(-1):
				return pass_ + 1
			if not changed:
				return 0
		return 0

	# 0 dark, 1 glowing, 2 crossed out (a note for yourself)
	func start() -> Array:
		var a := []
		a.resize(w * h)
		a.fill(0)
		return a
	func moves() -> int: return w * h
	func who(m: int) -> String: return Puzzles2.checker(m, w)
	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		r[m] = (r[m] + 1) % 3
		return r
	func won(s: Array) -> bool:
		for i in s.size():
			if (s[i] == 1) != (cfg.answer[i] == 1):
				return false
		return true
	func solve(from: Array, _cap := 0, _b: Array = []) -> Array:
		var out := []
		for i in from.size():
			if cfg.answer[i] == 1:
				for k in posmod(1 - from[i], 3): out.append(i)
			elif from[i] == 1:
				out.append(i)
		return out
	func grade() -> int:
		var full: int = cfg.rows.filter(func(r): return r[0] >= w).size() + cfg.cols.filter(func(c): return c[0] >= h).size()
		return line_solve() if full <= 1 and not cfg.rows.has([0]) and not cfg.cols.has([0]) else 0


## Every symbol once per row, column (and 2x2 block). Each explorer sees only
## half of the fixed symbols.
class Grid extends Logic:
	var n := 4
	var blocks := true
	var keep := 7

	static func sized(size: int, with_blocks: bool, givens: int) -> Grid:
		var l := Grid.new()
		l.n = size
		l.blocks = with_blocks
		l.keep = givens
		return l

	func _fits(a: Array, i: int, v: int) -> bool:
		for k in n:
			if a[i / n * n + k] == v and i / n * n + k != i or a[k * n + i % n] == v and k * n + i % n != i:
				return false
		if blocks:
			var bx := i % n / 2 * 2
			var by := i / n / 2 * 2
			for k in 4:
				var j := (by + k / 2) * n + bx + k % 2
				if j != i and a[j] == v:
					return false
		return true

	func _fill(a: Array, i: int) -> bool:
		if i == n * n:
			return true
		for v in shuffled(range(n)):
			if _fits(a, i, v):
				a[i] = v
				if _fill(a, i + 1):
					return true
				a[i] = -1
		return false

	func count(a: Array, cap := 2) -> int:
		var best := -1
		var opts := []
		for i in n * n: # the most restricted empty cell first
			if a[i] < 0:
				var o := range(n).filter(func(v): return _fits(a, i, v))
				if best < 0 or o.size() < opts.size():
					best = i
					opts = o
		if best < 0:
			return 1
		var k := 0
		for v: int in opts:
			a[best] = v
			k += count(a, cap)
			a[best] = -1
			if k >= cap:
				break
		return k

	func _make() -> void:
		var a := []
		a.resize(n * n)
		a.fill(-1)
		_fill(a, 0)
		var given := a.duplicate()
		var left := n * n
		for i in shuffled(range(n * n)):
			if left <= keep:
				break
			var v: int = given[i]
			given[i] = -1
			if count(given.duplicate()) != 1:
				given[i] = v
			else:
				left -= 1
		var owner := {}
		var k := 0
		for i in shuffled(range(n * n)):
			if given[i] >= 0:
				owner[i] = "orange" if k % 2 == 0 else "coral"
				k += 1
		cfg = {"n": n, "answer": a, "given": given, "owner": owner, "left": left}

	func start() -> Array: return cfg.given.duplicate()
	func moves() -> int: return n * n
	func who(m: int) -> String: return Puzzles2.checker(m, n)
	func step(s: Array, m: int) -> Array:
		if cfg.given[m] >= 0:
			return []
		var r := s.duplicate()
		r[m] = r[m] + 1 if r[m] < n - 1 else -1
		return r
	func won(s: Array) -> bool: return s == cfg.answer
	func solve(from: Array, _cap := 0, _b: Array = []) -> Array:
		var out := []
		for i in from.size():
			for k in posmod(cfg.answer[i] - from[i], n + 1): out.append(i)
		return out
	func grade() -> int:
		return n * n - cfg.left if cfg.left <= keep else 0


## Join the stars with one unbroken line that uses every link exactly once.
class OneLine extends Logic:
	const W := 5
	const H := 3
	var links := 8

	static func sized(k: int) -> OneLine:
		var l := OneLine.new()
		l.links = k
		return l

	func _make() -> void:
		var spots := shuffled(range(W * H)).slice(0, clampi(links / 2 + 2, 5, 9))
		var all := []
		for i in spots.size():
			for j in range(i + 1, spots.size()):
				var a := Vector2i(spots[i] % W, spots[i] / W)
				var b := Vector2i(spots[j] % W, spots[j] / W)
				var d := (a - b).abs()
				if maxi(d.x, d.y) == 1 or mini(d.x, d.y) == 1 and maxi(d.x, d.y) == 2:
					all.append([i, j])
		cfg = {"spots": spots, "edges": shuffled(all).slice(0, links)}

	func start() -> Array: return [-1, 0] # current star, links used (as bits)
	func moves() -> int: return cfg.spots.size()
	func who(m: int) -> String: return "orange" if m % 2 == 0 else "coral"
	func step(s: Array, m: int) -> Array:
		if s[0] < 0:
			return [m, 0]
		for i in cfg.edges.size():
			var e: Array = cfg.edges[i]
			if not s[1] >> i & 1 and (e[0] == s[0] and e[1] == m or e[1] == s[0] and e[0] == m):
				return [m, s[1] | 1 << i]
		return []
	func won(s: Array) -> bool: return s[1] == (1 << cfg.edges.size()) - 1

	func _dfs(s: Array, dead: Dictionary) -> Array:
		if won(s):
			return []
		if dead.has(s):
			return [-1]
		for m in moves():
			var q := step(s, m)
			if not q.is_empty():
				var r := _dfs(q, dead)
				if r != [-1]:
					return [m] + r
		dead[s] = true
		return [-1]

	func solve(from: Array, _cap := 0, _b: Array = []) -> Array: return _dfs(from, {})

	func grade() -> int:
		if cfg.edges.size() < links:
			return 0
		var deg := {}
		for e: Array in cfg.edges:
			for v: int in e:
				deg[v] = deg.get(v, 0) + 1
		if deg.size() < cfg.spots.size() or deg.values().filter(func(v): return v % 2 == 1).size() != 2 or deg.values().min() < 2 and links > 8:
			return 0
		if solve(start()) == [-1]:
			return 0
		var ok := 0 # how often does walking at random work out?
		for t in 200:
			var s := [rng.randi_range(0, moves() - 1), 0]
			while true:
				var o := range(moves()).filter(func(m): return not step(s, m).is_empty())
				if o.is_empty():
					break
				s = step(s, o[rng.randi_range(0, o.size() - 1)])
			ok += 1 if won(s) else 0
		return links if ok <= 36 else 0


## Two rings of beads that cross in two places. Turning one ring also carries
## the shared beads. Orange turns the left ring, Coral the right one.
class Rings extends Logic:
	const LEFT := [1, 2, 3, 4, 5, 0]
	const RIGHT := [1, 6, 7, 8, 3, 9]
	const GOAL := [0, 2, 0, 2, 0, 0, 1, 1, 1, 1]
	var lo := 5
	var hi := 6

	static func sized(a: int, b: int) -> Rings:
		var l := Rings.new()
		l.lo = a
		l.hi = b
		return l

	func _make() -> void:
		var seen := {GOAL: 0} # walk outward from the finished picture
		var queue := [GOAL]
		var pick := []
		var i := 0
		while i < queue.size():
			var s: Array = queue[i]
			i += 1
			if seen[s] >= lo and seen[s] <= hi:
				pick.append(s)
			for m in 4:
				var q := step(s, m)
				if not seen.has(q):
					seen[q] = seen[s] + 1
					queue.append(q)
		cfg = {"first": pick[rng.randi_range(0, pick.size() - 1)], "deepest": seen[queue[-1]]}

	func start() -> Array: return cfg.first.duplicate()
	func moves() -> int: return 4
	func who(m: int) -> String: return "orange" if m < 2 else "coral"
	func step(s: Array, m: int) -> Array:
		var ring: Array = LEFT if m < 2 else RIGHT
		var r := s.duplicate()
		for k in 6:
			r[ring[(k + (1 if m % 2 == 0 else 5)) % 6]] = s[ring[k]]
		return r
	func won(s: Array) -> bool: return s == GOAL
	func grade() -> int:
		var p := solve(start())
		var t := turns(p)
		return p.size() if mini(t.x, t.y) >= 2 else 0
