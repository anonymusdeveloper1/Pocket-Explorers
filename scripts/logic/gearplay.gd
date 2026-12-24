class_name Gearplay
## Rules of the five puzzles on the ground where the gear works from a distance.
## tools/make_walls.js finds the layouts with the same rules.


static func side(k: int) -> String: return "orange" if k == 0 else "coral"


## Snowball run: three rows of planks (1, 2, 3). A ball follows the way each
## plank leans and turns every plank it passes. Shots are limited, so think
## about the balls that come after this one.
class Run extends Logic:
	static func from(row: Dictionary) -> Run:
		var r := Run.new()
		r.cfg = row
		return r

	static func plank(r: int, i: int) -> int: return r * (r + 1) / 2 + i

	## [basket, planks after the ball, [planks it touched]]
	static func roll(bits: int) -> Array:
		var i := 0
		var way := []
		for r in 3:
			var p := plank(r, i)
			way.append(p)
			var d := bits >> p & 1
			bits ^= 1 << p
			i += d
		return [i, bits, way]

	# state: planks, balls home, shots of Orange, shots of Coral, tries
	func start() -> Array: return [int(cfg.f), 0, int(cfg.o), int(cfg.c), 0]
	func moves() -> int: return 7
	func who(m: int) -> String: return "" if m == 6 else Gearplay.side(m % 2)
	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		if m < 6:
			var w := 2 + m % 2
			if s[w] < 1:
				return []
			r[0] = s[0] ^ 1 << m
			r[w] -= 1
			return r
		var b := roll(s[0])
		if b[0] == int(cfg.t[s[1]]):
			return [b[1], s[1] + 1, s[2], s[3], s[4]]
		r = start() # the wrong basket: everything back
		r[4] = s[4] + 1
		return r
	func won(s: Array) -> bool: return s[1] >= cfg.t.size()
	func solve(from_s: Array, _cap := 0, banned: Array = []) -> Array:
		var seen := {from_s.slice(0, 4): true}
		var queue := [[from_s.slice(0, 4) + [0], []]]
		var i := 0
		while i < queue.size():
			var q: Array = queue[i]
			i += 1
			if won(q[0]):
				return q[1]
			for m in 7:
				var r := [] if banned.has(m) else step(q[0], m)
				if r.is_empty() or r[4] > 0 or seen.has(r.slice(0, 4)):
					continue
				seen[r.slice(0, 4)] = true
				queue.append([r, q[1] + [m]])
		return [-1]


## Brass weights slide until something stops them. Pads stand on all four sides:
## Orange's hook pulls the nearest weight of that line toward him, Coral's hammer
## knocks it away from her. The gold weight must stop on the plate.
class Heavy extends Logic:
	var size := 5

	static func from(row: Dictionary) -> Heavy:
		var r := Heavy.new()
		r.size = int(row.n)
		r.cfg = {"posts": row.p.map(func(v): return int(v)), "first": row.b.map(func(v): return int(v)), "goal": int(row.g)}
		return r

	func start() -> Array: return cfg.first.duplicate()
	func moves() -> int: return size * 4
	func who(m: int) -> String: return Gearplay.side((m / size + m) % 2)
	func way(m: int) -> Vector2i: return [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][m / size]

	## First cell behind a pad.
	func edge(m: int) -> Vector2i:
		var k := m % size
		return [Vector2i(0, k), Vector2i(size - 1, k), Vector2i(k, 0), Vector2i(k, size - 1)][m / size]

	func inside(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < size and c.y < size
	func id(c: Vector2i) -> int: return c.y * size + c.x

	## Which weight this pad would move, or -1.
	func target(s: Array, m: int) -> int:
		var c := edge(m)
		while inside(c):
			if cfg.posts.has(id(c)):
				return -1
			var w := s.find(id(c))
			if w >= 0:
				return w
			c += way(m)
		return -1

	func step(s: Array, m: int) -> Array:
		var w := target(s, m)
		if w < 0:
			return []
		var d := way(m) * (-1 if who(m) == "orange" else 1)
		var c := Vector2i(s[w] % size, s[w] / size)
		var from_c := c
		while inside(c + d) and not cfg.posts.has(id(c + d)) and not s.has(id(c + d)):
			c += d
		if c == from_c:
			return []
		var r := s.duplicate()
		r[w] = id(c)
		return r

	func won(s: Array) -> bool: return s[0] == cfg.goal

	## The plain weights are all alike, so states that only swap them are the same.
	func solve(from_s: Array, cap := 60000, banned: Array = []) -> Array:
		if won(from_s):
			return []
		var seen := {_same(from_s): true}
		var states := [from_s]
		var back := PackedInt32Array([-1])
		var by := PackedInt32Array([-1])
		var i := 0
		while i < states.size() and i < cap:
			for m in moves():
				var r := [] if banned.has(m) else step(states[i], m)
				if r.is_empty():
					continue
				var key := _same(r)
				if seen.has(key):
					continue
				seen[key] = true
				states.append(r)
				back.append(i)
				by.append(m)
				if won(r):
					var out := []
					var j := states.size() - 1
					while j > 0:
						out.push_front(by[j])
						j = back[j]
					return out
			i += 1
		return [-1]

	func _same(s: Array) -> Array:
		var a := s.slice(1)
		a.sort()
		return [s[0]] + a


## Totem of face stones, lowest first. Orange's blade cuts the top two or three
## off and they land upside down. Coral's hook pulls the lowest one or two out
## and drops them on top.
class Totem extends Logic:
	static func from(row: Dictionary) -> Totem:
		var r := Totem.new()
		r.cfg = {"first": row.s.map(func(v): return int(v))}
		return r

	func start() -> Array: return cfg.first.duplicate()
	func moves() -> int: return 4
	func who(m: int) -> String: return Gearplay.side(m / 2)
	func step(s: Array, m: int) -> Array:
		if m < 2:
			var top := s.slice(-(m + 2))
			top.reverse()
			return s.slice(0, s.size() - m - 2) + top
		return s.slice(m - 1) + s.slice(0, m - 1)
	func won(s: Array) -> bool: return range(s.size()).all(func(i): return s[i] == i)


## Hollow trunks full of nuts. Orange shoots the top nut of a trunk loose, Coral
## catches it on her shield and bats it onto its own colour or into an empty trunk.
class Nuts extends Logic:
	var trunks := 4
	var deep := 3

	static func from(row: Dictionary) -> Nuts:
		var r := Nuts.new()
		r.trunks = row.t.size()
		r.deep = int(row.c)
		r.cfg = {"t": row.t.map(func(t): return t.map(func(v): return int(v)))}
		return r

	# state: every trunk from the bottom up (-1 empty), nut on the shield, where it came from
	func start() -> Array:
		var a := []
		for t: Array in cfg.t:
			for i in deep:
				a.append(t[i] if i < t.size() else -1)
		return a + [-1, -1]
	func moves() -> int: return trunks * 2
	func who(m: int) -> String: return "orange" if m < trunks else "coral"

	func top(s: Array, t: int) -> int: ## how many nuts are in trunk t
		var c := 0
		while c < deep and s[t * deep + c] >= 0:
			c += 1
		return c

	func full(s: Array, t: int) -> bool:
		return top(s, t) == deep and range(deep).all(func(i): return s[t * deep + i] == s[t * deep])

	func step(s: Array, m: int) -> Array:
		var held: int = s[-2]
		var r := s.duplicate()
		var t := m % trunks
		var c := top(s, t)
		if m < trunks:
			if held >= 0 or c == 0 or full(s, t):
				return []
			r[-2] = s[t * deep + c - 1]
			r[-1] = t
			r[t * deep + c - 1] = -1
			return r
		if held < 0 or c >= deep or not (t == s[-1] or c == 0 or s[t * deep + c - 1] == held):
			return []
		r[t * deep + c] = held
		r[-2] = -1
		r[-1] = -1
		return r

	func won(s: Array) -> bool:
		return s[-2] < 0 and range(trunks).all(func(t): return top(s, t) == 0 or full(s, t))


## Frost picture. Coral freezes a whole line, Orange's shield shatters one. The
## last one to cross a tile decides, so work the picture backwards.
class Frost extends Logic:
	var w := 4
	var h := 4

	static func from(row: Dictionary) -> Frost:
		var r := Frost.new()
		r.w = int(row.w)
		r.h = int(row.h)
		r.cfg = {"goal": Array((row.g as String).split("")).map(func(v): return int(v))}
		return r

	func start() -> Array:
		var a := []
		a.resize(w * h)
		a.fill(0)
		return a
	func moves() -> int: return (w + h) * 2 # line * 2, +1 to shatter it
	func who(m: int) -> String: return "coral" if m % 2 == 0 else "orange"
	func cells(l: int) -> Array:
		return range(w).map(func(x): return l * w + x) if l < h else range(h).map(func(y): return y * w + l - h)
	func step(s: Array, m: int) -> Array:
		var r := s.duplicate()
		for c: int in cells(m / 2):
			r[c] = 1 - m % 2
		return [] if r == s else r
	func won(s: Array) -> bool: return s == cfg.goal

	## Peels the picture: a line that shows only one kind can have been the last.
	func solve(from_s: Array, _cap := 0, _b: Array = []) -> Array:
		var a: Array = cfg.goal.duplicate()
		var out := []
		while true:
			if range(a.size()).all(func(i): return a[i] < 0 or a[i] == from_s[i]):
				var s := from_s # leave out moves that would change nothing
				var plan := []
				for m: int in out:
					var r := step(s, m)
					if not r.is_empty():
						plan.append(m)
						s = r
				return plan
			var hit := false
			for l in w + h:
				var seen := {}
				for c: int in cells(l):
					if a[c] >= 0:
						seen[a[c]] = true
				if seen.size() == 1:
					out.push_front(l * 2 + 1 - int(seen.keys()[0]))
					for c: int in cells(l):
						a[c] = -1
					hit = true
					break
			if not hit:
				return [-1]
		return [-1]
