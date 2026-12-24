class_name Climb
extends Logic
## One pitch of a climbing wall for two. Rows are 7 blocks wide; the first and
## the last row are ledges. The state is [orange cell, coral cell, x], where x
## packs whatever the gear has changed. Five rules, one per challenge:
##   cliff  Orange hammers pegs in and out, Coral shoots a rope to a ring
##   falls  Orange holds a shield against falling ice, Coral freezes water
##   clock  Orange's hook pulls himself to rings and Coral to him, Coral's hammer turns wheels
##   tree   Orange's arrows open and close leaves, Coral's shield bats him over gaps
##   giant  Orange's blade bends sunlight onto crystals, Coral's hook pulls
## The same rules stand in tools/make_walls.js, which finds the walls.

const W := 7
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const RING := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1)]
const RULES := ["cliff", "falls", "clock", "tree", "giant"]
const START := [2, 4, 0]

var rule := 0
var h := 5
var n := 35
var g := "" ## all cells, bottom row first
var k := 0 ## pegs to spend, or blocks that stay frozen
var hail: Array = [] ## columns with falling ice
var ray: Array = [] ## rows with sunlight
var wh: Array = [] ## wheels: [x, y, knobs]
var nb: Array[PackedInt32Array] = []
var num := PackedInt32Array() ## which peg hole, ring, water block or colour a cell is
var rings := PackedInt32Array()
var wheel_of := PackedInt32Array()
var slot_of := PackedInt32Array()
var _best := {} ## state -> next move on a shortest way, filled once
var _lock := Mutex.new()


static func from(rule_name: String, row: Dictionary) -> Climb:
	var c := Climb.new()
	c.rule = RULES.find(rule_name)
	var ledge := "=".repeat(W)
	var rows: PackedStringArray = (ledge + "/" + row.r + "/" + ledge).split("/")
	c.h = rows.size()
	c.g = "".join(rows)
	c.n = c.g.length()
	c.k = int(row.get("k", 0))
	c.hail = row.get("hail", []).map(func(v): return int(v))
	c.ray = row.get("ray", []).map(func(v): return int(v))
	c.wh = row.get("wh", []).map(func(w): return w.map(func(v): return int(v)))
	c.cfg = {"len": int(row.get("n", 0))}
	c._index()
	return c


func _index() -> void:
	var seen := {}
	for i in n:
		var p := at(i)
		var around := PackedInt32Array()
		for d: Vector2i in DIRS:
			var q := p + d
			around.append(q.y * W + q.x if q.x >= 0 and q.y >= 0 and q.x < W and q.y < h else -1)
		nb.append(around)
		var c := g[i]
		if c in ["p", "r", "w"]:
			num.append(seen.get(c, 0))
			seen[c] = seen.get(c, 0) + 1
			if c == "r":
				rings.append(i)
		else:
			num.append("abcABC123st".find(c))
		var w := -1
		var s := -1
		if i >= W and i < n - W:
			for j in wh.size():
				var o := p - Vector2i(wh[j][0], wh[j][1])
				if absi(o.x) <= 1 and absi(o.y) <= 1:
					w = j
					s = RING.find(o)
		wheel_of.append(w)
		slot_of.append(s)


static func at(i: int) -> Vector2i: return Vector2i(i % W, i / W)
func start() -> Array: return START.duplicate()
func moves() -> int: return 18
func who(m: int) -> String: return "orange" if (m - 16 if m >= 16 else m >> 2 & 1) == 0 else "coral"
func won(s: Array) -> bool: return s[0] >= n - W and s[1] >= n - W
func ledge(i: int) -> bool: return i < W or i >= n - W


## Colour of the light stones that are out: 0, 1 or -1.
func lit(o: int, x: int) -> int:
	if x == 0:
		return -1
	var d := 2 if x == 1 else 3
	var i := nb[o][d]
	while i >= 0:
		if g[i] == "S": return 0
		if g[i] == "T": return 1
		i = nb[i][d]
	return -1


## Can a hand hold on to cell i?
func hold(o: int, x: int, i: int) -> bool:
	if i < W or i >= n - W:
		return true
	var c := g[i]
	if c == "o":
		return true
	match rule:
		0:
			if c == "p" and x >> num[i] & 1:
				return true
			var q := (x >> 12) - 1
			if q < 0:
				return false
			var d := rings[q] - i
			return d >= 0 and d <= 3 * W and d % W == 0
		1:
			if c != "w":
				return false
			var q := num[i] + 1
			return (x >> 1 & 15) == q or (x >> 5 & 15) == q or (x >> 9 & 15) == q
		2:
			if c == "r":
				return true
			var j := wheel_of[i]
			return j >= 0 and slot_of[i] >= 0 and wh[j][2] >> ((slot_of[i] - 2 * (x >> 2 * j & 3) + 16) % 8) & 1 == 1
		3:
			var q := num[i]
			if q < 0 or q > 5 or c == "r":
				return false
			return x >> q & 1 == 0 if q < 3 else x >> (q - 3) & 1 == 1
	return c == "r" or c == "s" and lit(o, x) == 0 or c == "t" and lit(o, x) == 1


## Coral stands in falling ice without a shield above her.
func hit(o: int, c: int, x: int) -> bool:
	return rule == 1 and c >= W and c < n - W and hail.has(c % W) and not (x & 1 == 1 and o % W == c % W and o > c)


func _ok(o: int, c: int, x: int) -> int:
	if o == c or not hold(o, x, o) or not hold(o, x, c) or hit(o, c, x):
		return -1
	return o | c << 6 | x << 12


## First cell from i in direction d that has one of these signs, or the friend.
func _line(i: int, d: int, far: int, signs: String, mate := -1) -> int:
	for j in far:
		i = nb[i][d]
		if i < 0 or i == mate or g[i] in signs:
			return i
	return -1


func _water_line(o: int, x: int, i: int, d: int) -> int:
	while true:
		i = nb[i][d]
		if i < 0 or g[i] == "w" and not hold(o, x, i):
			return i
	return -1


func _hook(o: int, c: int, x: int, coral: bool, d: int) -> int:
	var a := c if coral else o
	var f := o if coral else c
	var t := _line(a, d, 4, "r", f)
	if t < 0 or t == nb[a][d]:
		return -1
	if t != f:
		return _ok(o, t, x) if coral else _ok(t, c, x)
	var q := nb[a][d]
	return _ok(q, c, 0 if rule == 4 else x) if coral else _ok(o, q, x)


func can_fall(s: Array, coral: bool) -> bool: return not step(s, 17 if coral else 16).is_empty()
func _shield_up(x: int) -> bool: return rule == 1 and x & 1 == 1 or rule == 4 and x != 0


## One move on the packed state, -1 when it is not possible.
func move(s: int, m: int) -> int:
	var o := s & 63
	var c := s >> 6 & 63
	var x := s >> 12
	var w := m - 16 if m >= 16 else m >> 2 & 1
	var d := m & 3
	var me := c if w == 1 else o
	var busy := w == 0 and _shield_up(x)
	if m >= 16: # let go: down to the ledge below
		if me < W or me >= n - W or busy:
			return -1
		return _ok(o, c % W, x) if w == 1 else _ok(o % W, c, x)
	var t := nb[me][d]
	if m < 8:
		if busy or t < 0:
			return -1
		return _ok(o, t, x) if w == 1 else _ok(t, c, x)
	match rule * 2 + w:
		0:
			if t < 0 or g[t] != "p":
				return -1
			var b := 1 << num[t]
			if x & b:
				return _ok(o, c, x & ~b)
			return -1 if pegs(x) >= k else _ok(o, c, x | b)
		1:
			var q := _line(c, d, 9, "r")
			return -1 if q < 0 or (x >> 12) - 1 == num[q] else _ok(o, c, x & 4095 | num[q] + 1 << 12)
		2:
			return _ok(o, c, x ^ 1) if d == 2 else -1
		3:
			var q := _water_line(o, x, c, d)
			if q < 0:
				return -1
			var z := (x >> 5 & 15) << 1 | (num[q] + 1) << 5
			if k > 2:
				z = (x >> 5 & 15) << 1 | (x >> 9 & 15) << 5 | (num[q] + 1) << 9
			return _ok(o, c, z | x & 1)
		4:
			return _hook(o, c, x, false, d)
		5:
			var j := wheel_of[t] if t >= 0 else -1
			if j < 0 or wheel_of[c] == j:
				return -1
			var z := x & ~(3 << 2 * j) | ((x >> 2 * j) + 1 & 3) << 2 * j
			var a := o
			if wheel_of[o] == j: # he rides along
				var r: Vector2i = RING[(slot_of[o] + 2) % 8]
				a = (wh[j][1] + r.y) * W + wh[j][0] + r.x
			return _ok(a, c, z)
		6:
			var q := _line(o, d, 9, "123")
			return -1 if q < 0 else _ok(o, c, x ^ 1 << "123".find(g[q]))
		7:
			if d == 3 or t != o:
				return -1
			var q := nb[o][d]
			if q < 0 or hold(o, x, q):
				return -1
			for j in 2:
				q = nb[q][d]
				if q < 0:
					return -1
				if hold(o, x, q):
					return _ok(q, c, x)
			return -1
		8:
			return -1 if d < 2 or not ray.has(o / W) else _ok(o, c, 0 if x else d - 1)
		9:
			return _hook(o, c, x, true, d)
	return -1


func pegs(x: int) -> int:
	var c := 0
	var q := x & 4095
	while q:
		q &= q - 1
		c += 1
	return c


static func pack(s: Array) -> int: return s[0] | s[1] << 6 | s[2] << 12
static func unpack(s: int) -> Array: return [s & 63, s >> 6 & 63, s >> 12]


func step(s: Array, m: int) -> Array:
	var r := move(pack(s), m)
	return [] if r < 0 else unpack(r)


## Why a move was refused, in words for the players.
func why(s: Array, m: int) -> String:
	var o: int = s[0]
	var c: int = s[1]
	var x: int = s[2]
	var w := m - 16 if m >= 16 else m >> 2 & 1
	var me := c if w == 1 else o
	var mate: String = "Coral" if w == 0 else "Orange"
	if w == 0 and _shield_up(x) and m != 10 and m != 11:
		return "Lower your shield first" if rule == 1 else "Lower your blade first"
	if m < 8:
		var t := nb[me][m & 3]
		if t < 0:
			return ""
		if t == (o if w == 1 else c):
			return "%s hangs there" % mate
		if not hold(o, x, t):
			return "Nothing to hold on to there"
		return "Falling ice! Stay below Orange's raised shield" if w == 1 else "%s would lose hold" % mate
	if m >= 16:
		return ""
	match rule * 2 + w:
		0: return "No peg left. Pull one out first" if pegs(x) >= k else "Someone hangs on that peg"
		1: return "Someone hangs on the old rope"
		2: return "Coral still needs your shield"
		3: return "The oldest ice would melt under %s" % ("your friend" if not hold(o, x, o) else "someone")
		5: return "You can't turn the wheel you hang on"
		6: return "Those leaves carry someone"
		8: return "There is no sunlight in this row" if not ray.has(o / W) else "Coral hangs on a light stone"
	return "Nothing to catch in that line"


# --- The way up -------------------------------------------------------------------

## Explores every state once, then walks back from the top. After that any
## question "what now?" is a lookup.
func _explore() -> void:
	_lock.lock()
	if _best.is_empty():
		var first := pack(START)
		var seen := {first: true}
		var queue := PackedInt32Array([first])
		var back := {} # state -> [state before, move, ...]
		var ends := PackedInt32Array()
		var i := 0
		while i < queue.size() and queue.size() < 40000:
			var s := queue[i]
			i += 1
			if (s & 63) >= n - W and (s >> 6 & 63) >= n - W:
				ends.append(s)
				continue
			for m in 18:
				var r := move(s, m)
				if r < 0:
					continue
				if not back.has(r):
					back[r] = PackedInt32Array()
				back[r].append(s)
				back[r].append(m)
				if not seen.has(r):
					seen[r] = true
					queue.append(r)
		var best := {-1: -1}
		for e in ends:
			best[e] = -1
		i = 0
		while i < ends.size():
			var b: PackedInt32Array = back.get(ends[i], PackedInt32Array())
			for j in range(0, b.size(), 2):
				if not best.has(b[j]):
					best[b[j]] = b[j + 1]
					ends.append(b[j])
			i += 1
		cfg.states = seen.size()
		_best = best
	_lock.unlock()


func solve(from_s: Array, _cap := 0, banned: Array = []) -> Array:
	if not banned.is_empty():
		return super(from_s, 60000, banned)
	_explore()
	var s := pack(from_s)
	var out := []
	while true:
		var m: int = _best.get(s, -2)
		if m == -2:
			return [-1]
		if m == -1:
			return out
		out.append(m)
		s = move(s, m)
	return out


## Moves that bring one explorer from cell to cell while the other waits.
func path(s: Array, coral: bool, goal: int) -> Array:
	var mine := 1 if coral else 0
	var back := {s[mine]: [-1, -1]}
	var queue := [s[mine]]
	while not queue.is_empty():
		var a: int = queue.pop_front()
		if a == goal:
			var out := []
			while back[a][1] >= 0:
				out.push_front(back[a][1])
				a = back[a][0]
			return out
		var q := s.duplicate()
		q[mine] = a
		for d in 4:
			var r := step(q, d + mine * 4)
			if not r.is_empty() and not back.has(r[mine]):
				back[r[mine]] = [a, d + mine * 4]
				queue.append(r[mine])
	return [-1]


func grade() -> int:
	var p := solve(start())
	return 0 if p == [-1] else p.size()
