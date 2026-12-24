class_name Puzzles
## All move-based puzzle rules. See Logic for the shared solver.


## Creek Crossing: a ferry that slides until rocks or the bank stop it.
## Orange steers east and west, Coral steers north and south.
class Slide extends Logic:
	const W := 7
	const H := 5

	func _make() -> void:
		var rocks := {}
		for i in rng.randi_range(6, 9):
			rocks[Vector2i(rng.randi_range(0, W - 1), rng.randi_range(0, H - 1))] = true
		var a := Vector2i(0, rng.randi_range(1, H - 2))
		var b := Vector2i(W - 1, rng.randi_range(0, H - 1))
		rocks.erase(a)
		rocks.erase(b)
		cfg = {"rocks": rocks.keys(), "from": a, "to": b}

	func start() -> Array: return [cfg.from.x, cfg.from.y]
	func moves() -> int: return 4
	func who(m: int) -> String: return "orange" if m < 2 else "coral"

	func step(s: Array, m: int) -> Array:
		var d: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)][m]
		var p := Vector2i(s[0], s[1])
		while true:
			var q := p + d
			if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or cfg.rocks.has(q):
				break
			p = q
		return [] if p == Vector2i(s[0], s[1]) else [p.x, p.y]

	func won(s: Array) -> bool: return s[0] == cfg.to.x and s[1] == cfg.to.y

	func grade() -> int:
		var p := solve(start())
		var t := turns(p)
		return p.size() if p != [-1] and mini(t.x, t.y) >= 3 else 0


## Weights with 1 to 5 pips on two scales; each scale must reach its number.
## With water > 0 a valve also shifts water units between the two sides.
class Scales extends Logic:
	var count := 6
	var water := 0

	func _make() -> void:
		var pips := []
		for i in count:
			pips.append(rng.randi_range(1, 6))
		var side := []
		for i in count:
			side.append(rng.randi_range(0, 2 if water == 0 else 1))
		var w := rng.randi_range(0, water)
		var sums := [w, water - w]
		if water == 0:
			sums = [0, 0]
		for i in count:
			if side[i] < 2:
				sums[side[i]] += pips[i]
		if water > 0:
			sums = [sums[0], sums[0]] if sums[0] == sums[1] else [0, 0]
		var first := (w + rng.randi_range(1, water)) % (water + 1) if water > 0 else 0
		cfg = {"pips": pips, "targets": sums, "side": side, "water": water, "w": w, "w0": first}

	func ways() -> int:
		var k := 0
		var kinds := {}
		for code in int(pow(3, count)):
			var c := code
			var s := [0, 0]
			var used := [[], []]
			var all := true
			for i in count:
				var d := c % 3
				c /= 3
				if d < 2:
					s[d] += cfg.pips[i]
					used[d].append(cfg.pips[i])
				else:
					all = false
			if water > 0 and not all:
				continue
			for w in water + 1:
				var x: int = s[0] + (w if water > 0 else 0)
				var y: int = s[1] + (water - w if water > 0 else 0)
				if x == cfg.targets[0] and y == cfg.targets[1]:
					used[0].sort()
					used[1].sort()
					kinds[[used, w]] = true
		k = kinds.size()
		return k

	func grade() -> int:
		if cfg.targets[0] < 7 or cfg.targets[1] < 7:
			return 0
		var left: int = cfg.side.count(2)
		if water == 0 and (left < 1 or left > 2 or absi(cfg.targets[0] - cfg.targets[1]) < 2):
			return 0
		if water > 0 and (cfg.side.count(0) < 2 or cfg.side.count(1) < 2):
			return 0
		var k := ways()
		return count if k >= 1 and k <= 2 else 0


## Switchworks: crates arrive in a fixed order and must leave in another. Two
## sidings hold a few crates each, last in first out.
class Stacks extends Logic:
	const N := 7
	const CAPS := [3, 2]

	func _make() -> void:
		cfg = {"arrive": shuffled(range(N))} # crate k must leave as number k
		cfg.glyph = shuffled(range(7))

	# state: next arriving, next leaving, then siding A (3 slots), siding B (2)
	func start() -> Array: return [0, 0, -1, -1, -1, -1, -1]
	func moves() -> int: return 7
	func who(m: int) -> String: return "orange" if m < 3 else "coral"

	static func siding(s: Array, k: int) -> Array:
		var r := []
		for i in CAPS[k]:
			var v: int = s[2 + i] if k == 0 else s[5 + i]
			if v >= 0:
				r.append(v)
		return r

	func step(s: Array, m: int) -> Array:
		var a := siding(s, 0)
		var b := siding(s, 1)
		var i: int = s[0]
		var o: int = s[1]
		var crate := -1
		if m < 3:
			if i >= N:
				return []
			crate = cfg.arrive[i]
			i += 1
		else:
			var src := a if m in [3, 5] else b
			if src.is_empty():
				return []
			crate = src.pop_back()
		match m:
			0, 3, 4:
				if crate != o:
					return []
				o += 1
			1, 6:
				if a.size() >= CAPS[0]:
					return []
				a.append(crate)
			2, 5:
				if b.size() >= CAPS[1]:
					return []
				b.append(crate)
		var r := [i, o]
		for k in 3: r.append(a[k] if k < a.size() else -1)
		for k in 2: r.append(b[k] if k < b.size() else -1)
		return r

	func won(s: Array) -> bool: return s[1] == N

	func grade() -> int:
		var p := solve(start())
		if p == [-1] or solve(start(), 60000, [5, 6]) != [-1]: # must need a siding swap
			return 0
		return p.size()


## Switchworks: meshed dials. Turning one also turns the ones linked to it.
class Gears extends Logic:
	const N := 6
	const M := 4

	func _make() -> void:
		var links := []
		for i in N:
			var l := [i, (i + 1) % N]
			if rng.randf() < 0.5:
				l.append((i + rng.randi_range(2, N - 1)) % N)
			links.append(l)
		var goal := []
		var first := []
		for i in N:
			goal.append(rng.randi_range(0, M - 1))
		first = goal.duplicate()
		for i in N:
			for k in rng.randi_range(0, 3): # walk back from the goal
				for d: int in links[i]:
					first[d] = (first[d] + M - 1) % M
		cfg = {"links": links, "goal": goal, "first": first}

	func start() -> Array: return cfg.first.duplicate()
	func moves() -> int: return N
	func who(m: int) -> String: return "orange" if m % 2 == 0 else "coral"

	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		for d: int in cfg.links[m]:
			r[d] = (r[d] + 1) % M
		return r

	func won(s: Array) -> bool: return s == cfg.goal

	func grade() -> int:
		var p := solve(start())
		var t := turns(p)
		return p.size() if p != [-1] and mini(t.x, t.y) >= 3 else 0


## Lighthouse Cove: turn mirrors until one beam passes every crystal and ends
## in the prism. 0 is "/", 1 is "\", 2 is edge-on and lets the light through.
class Mirrors extends Logic:
	const W := 9
	const H := 6

	func _make() -> void:
		var dirs := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
		var row := rng.randi_range(0, H - 1)
		var p := Vector2i(0, row)
		var d := 0
		var path := [p]
		var want := {}
		var visited := {p: true}
		for leg in 7:
			var most := rng.randi_range(2, 4)
			var went := 0
			while went < most:
				var q: Vector2i = p + dirs[d]
				if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or visited.has(q):
					break
				p = q
				visited[p] = true
				path.append(p)
				went += 1
			if went == 0:
				break
			if leg < 6:
				var t := 1 if rng.randf() < 0.5 else 3
				var nd: int = (d + t) % 4
				want[p] = _mirror_for(d, nd)
				d = nd
		var end: Vector2i = path[-1]
		want.erase(end)
		var free := path.filter(func(c): return not want.has(c) and c != end and c != path[0])
		var crystals := shuffled(free).slice(0, 3)
		var mirrors := want.keys()
		for c in shuffled(free): # edge-on mirrors along the path mislead
			if not crystals.has(c) and mirrors.size() < want.size() + 1:
				mirrors.append(c)
				want[c] = 2
		for i in 40:
			var c := Vector2i(rng.randi_range(1, W - 1), rng.randi_range(0, H - 1))
			if mirrors.size() < 8 and not visited.has(c) and not mirrors.has(c):
				mirrors.append(c)
				want[c] = rng.randi_range(0, 2)
		mirrors = shuffled(mirrors)
		var goal := []
		var first := []
		for c in mirrors:
			goal.append(want[c])
			first.append(rng.randi_range(0, 2))
		cfg = {"row": row, "mirrors": mirrors, "goal": goal, "first": first, "crystals": crystals, "prism": end}

	static func _mirror_for(a: int, b: int) -> int:
		return 0 if bounce(0, a) == b else 1

	## Directions: 0 east, 1 south, 2 west, 3 north.
	static func bounce(kind: int, d: int) -> int:
		if kind == 0:
			return [3, 2, 1, 0][d]
		return [1, 0, 3, 2][d] if kind == 1 else d

	func trace(s: Array) -> Array:
		var dirs := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
		var p := Vector2i(0, cfg.row)
		var d := 0
		var out := [p]
		for i in 90:
			var k: int = cfg.mirrors.find(p)
			if k >= 0:
				d = bounce(s[k], d)
			if p == cfg.prism:
				break
			p += dirs[d]
			if p.x < 0 or p.y < 0 or p.x >= W or p.y >= H:
				out.append(p)
				break
			out.append(p)
		return out

	func start() -> Array: return cfg.first.duplicate()
	func moves() -> int: return cfg.mirrors.size()
	func who(m: int) -> String: return "orange" if m % 2 == 0 else "coral"

	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		r[m] = (r[m] + 1) % 3
		return r

	func won(s: Array) -> bool:
		var t := trace(s)
		if t[-1] != cfg.prism:
			return false
		for c in cfg.crystals:
			if not t.has(c):
				return false
		return true

	## Every way the beam can win, as {mirror: setting}. Follows the light and only
	## tries the mirrors it really meets, so this stays fast.
	func routes() -> Array:
		var out := []
		_follow(Vector2i(0, cfg.row), 0, {}, {}, 0, out)
		return out

	func _follow(p: Vector2i, d: int, set_: Dictionary, lit: Dictionary, depth: int, out: Array) -> void:
		var dirs := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
		while depth < 60:
			depth += 1
			if p.x < 0 or p.y < 0 or p.x >= W or p.y >= H:
				return
			if cfg.crystals.has(p):
				lit = lit.duplicate()
				lit[p] = true
			if p == cfg.prism:
				if lit.size() == cfg.crystals.size():
					out.append(set_)
				return
			var k: int = cfg.mirrors.find(p)
			if k >= 0:
				if not set_.has(k):
					for kind in 3:
						var more := set_.duplicate()
						more[k] = kind
						var nd := bounce(kind, d)
						_follow(p + dirs[nd], nd, more, lit, depth, out)
					return
				d = bounce(set_[k], d)
			p += dirs[d]

	func solve(from: Array, _cap := 0, _banned: Array = []) -> Array:
		var best := [-1]
		for r: Dictionary in routes():
			var path := []
			for k: int in r:
				for i in posmod(r[k] - from[k], 3):
					path.append(k)
			if best == [-1] or path.size() < best.size():
				best = path
		return best

	func grade() -> int:
		if cfg.mirrors.size() < 8 or cfg.mirrors.size() > 10 or cfg.crystals.size() < 3 or won(start()): # ten buttons fit on the quay
			return 0
		var n := routes().size()
		if n < 1 or n > 2:
			return 0
		var p := solve(start())
		var t := turns(p)
		return p.size() if mini(t.x, t.y) >= 2 else 0


## Floodworks: pour between three tanks until each shows its marked level.
class Jugs extends Logic:
	const PIPES := [[0, 1], [1, 2], [2, 0], [1, 0], [2, 1], [0, 2]]

	func _make() -> void:
		var caps := shuffled([rng.randi_range(7, 10), rng.randi_range(4, 6), rng.randi_range(3, 5)])
		var big: int = caps.find(caps.max())
		var first := [0, 0, 0]
		first[big] = caps[big]
		cfg = {"caps": caps, "first": first, "goal": first}
		var seen := {first: 0} # the goal is the state furthest from the start
		var queue := [first]
		var i := 0
		while i < queue.size():
			for m in 6:
				var nx := step(queue[i], m)
				if not nx.is_empty() and not seen.has(nx):
					seen[nx] = seen[queue[i]] + 1
					queue.append(nx)
			i += 1
		cfg.goal = queue[-1]

	func start() -> Array: return cfg.first.duplicate()
	func moves() -> int: return 6
	func who(m: int) -> String: return "orange" if m % 2 == 0 else "coral" # every pouring cycle needs both

	func step(s: Array, m: int) -> Array:
		var a: int = PIPES[m][0]
		var b: int = PIPES[m][1]
		var k := mini(s[a], cfg.caps[b] - s[b])
		if k <= 0:
			return []
		var r := s.duplicate()
		r[a] -= k
		r[b] += k
		return r

	func won(s: Array) -> bool: return s == cfg.goal

	func grade() -> int:
		var p := solve(start())
		var t := turns(p)
		return p.size() if p != [-1] and mini(t.x, t.y) >= 3 else 0


## Floodworks: eight islands in two rows. Rafts need high water, stone paths
## need low water, and every valve changes several basins at once.
class Canals extends Logic:
	const EDGES := [[0, 1], [1, 2], [2, 3], [4, 5], [5, 6], [6, 7], [1, 5], [2, 6], [0, 4]]
	const BASINS := 4

	func _make() -> void:
		var edges := []
		for e: Array in EDGES:
			var open_ := e == [0, 4] # plain ground
			edges.append([e[0], e[1], -1 if open_ else rng.randi_range(0, BASINS - 1), rng.randi_range(0, 1)])
		var valves := {}
		for n in [0, 4, 1, 2, 5, 6]:
			var a := rng.randi_range(0, BASINS - 1)
			var set_ := [a]
			var b := rng.randi_range(0, BASINS - 1)
			if b != a:
				set_.append(b)
			valves[n] = set_
		var levels := []
		for i in BASINS:
			levels.append(rng.randi_range(0, 1))
		cfg = {"edges": edges, "valves": valves, "levels": levels}

	# state: orange island, coral island, four basin levels
	func start() -> Array: return [0, 4] + cfg.levels
	func moves() -> int: return (EDGES.size() + 1) * 2 # each edge or the local valve, per explorer
	func who(m: int) -> String: return "orange" if m < EDGES.size() + 1 else "coral"

	func step(s: Array, m: int) -> Array:
		var k := 0 if m < EDGES.size() + 1 else 1
		var e := m % (EDGES.size() + 1)
		var r := s.duplicate()
		if e == EDGES.size():
			if not cfg.valves.has(s[k]):
				return []
			for b: int in cfg.valves[s[k]]:
				# nobody may be standing on what moves; islands are always safe
				r[2 + b] = 1 - r[2 + b]
			return r
		var ed: Array = cfg.edges[e]
		if ed[2] >= 0 and s[2 + ed[2]] != ed[3]:
			return []
		if s[k] == ed[0]:
			r[k] = ed[1]
		elif s[k] == ed[1]:
			r[k] = ed[0]
		else:
			return []
		return r

	func won(s: Array) -> bool: return s[0] in [3, 7] and s[1] in [3, 7]

	func grade() -> int:
		var p := solve(start())
		if p == [-1]:
			return 0
		var v := [0, 0]
		for m: int in p:
			if m % (EDGES.size() + 1) == EDGES.size():
				v[0 if m <= EDGES.size() else 1] += 1
		return p.size() if mini(v[0], v[1]) >= 2 else 0


## Skyrail: rotate track tiles until the rails join the two stations.
class Tiles extends Logic:
	const W := 5
	const H := 4

	func _make() -> void:
		var best := []
		for t in 30: # a long winding route from the left edge to the right edge
			var p := Vector2i(0, rng.randi_range(0, H - 1))
			var path := [p]
			while path.size() < 18:
				var opts := []
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = p + d
					if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and not path.has(q):
						opts.append(q)
				if opts.is_empty():
					break
				p = opts[rng.randi_range(0, opts.size() - 1)]
				path.append(p)
				if p.x == W - 1 and path.size() > best.size():
					best = path.duplicate()
		var kinds := []
		var first := []
		for i in W * H:
			kinds.append(rng.randi_range(0, 1))
			first.append(rng.randi_range(0, 3))
		for i in best.size():
			var a: Vector2i = best[i - 1] if i > 0 else best[i] - Vector2i(1, 0)
			var b: Vector2i = best[i + 1] if i < best.size() - 1 else best[i] + Vector2i(1, 0)
			var straight: bool = (best[i] - a) == (b - best[i])
			kinds[best[i].y * W + best[i].x] = 0 if straight else 1
		var stops := []
		if best.size() > 6:
			stops = [best[best.size() / 3], best[best.size() * 2 / 3]]
		cfg = {"kinds": kinds, "first": first, "path": best, "in": best[0].y if best else 0, "out": best[-1].y if best else 0, "stops": stops}

	## Open sides of a tile: 0 east, 1 south, 2 west, 3 north.
	static func open(kind: int, rot: int) -> Array:
		return [rot % 4, (rot + 2) % 4] if kind == 0 else [rot % 4, (rot + 1) % 4]

	func start() -> Array: return cfg.first.duplicate()
	func moves() -> int: return W * H
	func who(m: int) -> String: return "orange" if (m % W + m / W) % 2 == 0 else "coral"

	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		r[m] = (r[m] + 1) % 4
		return r

	## Tiles the rails reach from the start, in order; ends with [99] if joined.
	func reach(s: Array) -> Array:
		var p := Vector2i(0, cfg.in)
		var from := 2
		var out := []
		for i in W * H + 1:
			var k := p.y * W + p.x
			var o := open(cfg.kinds[k], s[k])
			if not o.has(from) or out.has(k):
				break
			out.append(k)
			var d: int = o[0] if o[1] == from else o[1]
			p += [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][d]
			from = (d + 2) % 4
			if p.x == W and p.y == cfg.out:
				out.append(99)
				break
			if p.x < 0 or p.y < 0 or p.x >= W or p.y >= H:
				break
		return out

	func won(s: Array) -> bool:
		var r := reach(s)
		if r.is_empty() or r[-1] != 99:
			return false
		for c: Vector2i in cfg.stops:
			if not r.has(c.y * W + c.x):
				return false
		return true

	func goal_turns(s: Array) -> Array: # turns each route tile needs
		var out := []
		for i in cfg.path.size():
			var c: Vector2i = cfg.path[i]
			var a: Vector2i = cfg.path[i - 1] if i > 0 else c - Vector2i(1, 0)
			var b: Vector2i = cfg.path[i + 1] if i < cfg.path.size() - 1 else c + Vector2i(1, 0)
			var dirs := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
			var need := [dirs.find(a - c), dirs.find(b - c)]
			var k := c.y * W + c.x
			for t in 4:
				var o := open(cfg.kinds[k], s[k] + t)
				if o.has(need[0]) and o.has(need[1]):
					for j in t:
						out.append(k)
					break
		return out

	func solve(from: Array, _cap := 0, _banned: Array = []) -> Array: return goal_turns(from)

	func grade() -> int:
		var s := start()
		var p := goal_turns(s)
		for m: int in p:
			s = step(s, m)
		return p.size() if cfg.path.size() >= 11 and cfg.stops.size() == 2 and won(s) else 0


## Skyrail: one set of controls moves two carts on two tracks at once; Coral's
## cart mirrors east and west. Blocks stop each cart on its own.
class Carts extends Logic:
	const W := 5
	const H := 5

	func _make() -> void:
		var maps := [{}, {}]
		var a := [Vector2i(0, 4), Vector2i(4, 4)]
		var b := [Vector2i(rng.randi_range(2, 4), 0), Vector2i(rng.randi_range(0, 2), 0)]
		for k in 2:
			for i in rng.randi_range(5, 7):
				var c := Vector2i(rng.randi_range(0, W - 1), rng.randi_range(0, H - 1))
				if c != a[k] and c != b[k]:
					maps[k][c] = true
		cfg = {"blocks": [maps[0].keys(), maps[1].keys()], "from": a, "to": b}

	func start() -> Array: return [cfg.from[0].x, cfg.from[0].y, cfg.from[1].x, cfg.from[1].y]
	func moves() -> int: return 4
	func who(m: int) -> String: return "orange" if m < 2 else "coral"

	func step(s: Array, m: int) -> Array:
		var d: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)][m]
		var r := s.duplicate()
		for k in 2:
			var dd := Vector2i(-d.x, d.y) if k == 1 else d
			var q := Vector2i(s[k * 2], s[k * 2 + 1]) + dd
			if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or cfg.blocks[k].has(q):
				continue
			r[k * 2] = q.x
			r[k * 2 + 1] = q.y
		return [] if r == s else r

	func won(s: Array) -> bool:
		return Vector2i(s[0], s[1]) == cfg.to[0] and Vector2i(s[2], s[3]) == cfg.to[1]

	func grade() -> int:
		var p := solve(start())
		var t := turns(p)
		return p.size() if p != [-1] and mini(t.x, t.y) >= 4 else 0


## Skyrail: three rail switches pick one of eight platforms, but every button
## flips more than one switch.
class Switches extends Logic:
	func _make() -> void:
		var sets := shuffled([[0, 1], [1, 2], [0, 1, 2]]) if rng.randf() < 0.5 else shuffled([[0, 2], [0, 1], [0, 1, 2]])
		var platforms := shuffled(range(8)).slice(0, 5) # five stations, three dead ends
		cfg = {"sets": sets, "platforms": platforms, "first": [rng.randi_range(0, 1), rng.randi_range(0, 1), rng.randi_range(0, 1)]}

	func press(bits: Array, k: int) -> Array:
		var r := bits.duplicate()
		for i: int in cfg.sets[k]:
			r[i] = 1 - r[i]
		return r

	static func leaf(bits: Array) -> int: return bits[0] * 4 + bits[1] * 2 + bits[2]

	## Buttons that lead from one switch setting to a platform.
	func route(bits: Array, target: int) -> Array:
		for code in 8:
			var b := bits
			var out := []
			for k in 3:
				if code >> k & 1:
					b = press(b, k)
					out.append(k)
			if leaf(b) == target:
				return out
		return [-1]

	func grade() -> int:
		for a in 8:
			for t in 8:
				if route([a >> 2 & 1, a >> 1 & 1, a & 1], t) == [-1]:
					return 0
		return 5


## Lighthouse Cove: translate flashes with a code table, under a new rule each
## round. Orange sees the flashes, Coral has the table.
class Cipher extends Logic:
	const RULES := ["plain", "backwards", "twice", "both"]

	func _make() -> void:
		var rounds := []
		for i in 4:
			var table := shuffled(range(5))
			while range(5).any(func(k): return table[k] == k):
				table = shuffled(range(5))
			var seq := []
			for k in [3, 4, 4, 5][i]:
				seq.append(rng.randi_range(0, 4))
			var out := seq.map(func(v): return table[v])
			if RULES[i] in ["twice", "both"]:
				out = out.map(func(v): return table[v])
			if RULES[i] in ["backwards", "both"]:
				out.reverse()
			rounds.append({"table": table, "flash": seq, "answer": out, "rule": RULES[i]})
		cfg = {"rounds": rounds}

	func grade() -> int: return 16
