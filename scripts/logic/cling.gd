class_name Cling
extends Logic
## One section of a cliff where one explorer climbs and the other helps from a
## lookout. The climber moves freely over rough rock; smooth rock gives no hold.
##   ring   (helper with the bow) a rope hangs down from it. There are only a few
##          ropes: a new one takes the oldest, never the one somebody hangs on.
##   bolt   (helper with the hammer) all planks with its sign swing: those that
##          are out go in, those that are in come out. Never under somebody.
##   lever  (climber) opens the shutters over the rings or bolts of its colour.
## State: [cell where the climber waits, rope 1, rope 2, planks swung (bits), levers
## (bits)]. The cell is -1 on the ground and -2 on the ledge above.
## Moves: hit mark n, pull lever n, climb to stand n and wait there, reach the ledge.
## Stands are the patches of rough rock (their lowest cell) and every plank.

const W := 11
const REACH := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const HOP := [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2)] ## jumps over one smooth block

var h := 6
var g := "" ## cells, bottom row first: . smooth, # rough, A-D rings, a-d bolts, 0-3 planks out, 4-7 planks in, x y levers
var kind := "bow" ## tool of the helper
var ropes := 1
var hang := 4 ## blocks a rope hangs down
var shut := {} ## ring or bolt letter -> lever that opens it
var climber := "orange"
var marks := "" ## rings or bolts in order
var levers := ""
var stands := PackedInt32Array()
var patch := {} ## rough cell -> its stand


static func from(row: Dictionary, who_climbs: String) -> Cling:
	var c := Cling.new()
	c.climber = who_climbs
	c.kind = row.kind
	c.ropes = int(row.get("ropes", 1))
	c.hang = int(row.get("hang", 4))
	c.shut = row.get("shut", {})
	var rows: PackedStringArray = (row.r as String).split("/")
	c.h = rows.size()
	c.g = "".join(rows)
	c._index()
	return c


func _index() -> void:
	marks = ""
	levers = ""
	for ch in g:
		if ch in "ABCDabcd" and not ch in marks:
			marks += ch
		elif ch in "xy":
			levers += ch
	stands.clear()
	patch.clear()
	for i in g.length():
		if g[i] in "01234567":
			stands.append(i)
		elif g[i] in "#xy" and not patch.has(i):
			stands.append(i)
			var queue := [i]
			patch[i] = i
			while not queue.is_empty():
				var c: int = queue.pop_back()
				for d: Vector2i in REACH:
					var n := cell(at(c) + d)
					if n >= 0 and g[n] in "#xy" and not patch.has(n):
						patch[n] = i
						queue.append(n)


static func at(i: int) -> Vector2i: return Vector2i(i % W, i / W)
func cell(p: Vector2i) -> int: return p.y * W + p.x if p.x >= 0 and p.x < W and p.y >= 0 and p.y < h else -1
func helper() -> String: return "coral" if climber == "orange" else "orange"
func start() -> Array: return [-1, -1, -1, 0, 0]
func moves() -> int: return marks.length() + levers.length() + stands.size() + 1
func go_move(i: int) -> int: return marks.length() + levers.length() + i
func who(m: int) -> String: return helper() if m < marks.length() else climber
func won(s: Array) -> bool: return s[0] == -2
func spot_of(ch: String) -> int: return g.find(ch)


## Is this plank out? 0-3 start out, 4-7 start folded in.
func out(i: int, s: Array) -> bool:
	var v := "01234567".find(g[i])
	return v >= 0 and (v < 4) != bool(s[3] >> (v % 4) & 1)


func roped(i: int, s: Array) -> bool:
	for k in 2:
		if s[1 + k] >= 0:
			var top := spot_of(marks[s[1 + k]])
			var d := at(top) - at(i)
			if d.x == 0 and d.y >= 0 and d.y <= hang:
				return true
	return false


func holds(i: int, s: Array) -> bool:
	return g[i] in "#xy" or out(i, s) or roped(i, s)


## Everything the climber can reach from where it is; low cells lead to the ground.
func area(s: Array) -> Dictionary:
	var seen := {}
	var queue: Array[int] = []
	var ground: bool = s[0] < 0
	if ground:
		_from_ground(seen, queue, s)
	else:
		seen[s[0]] = true
		queue.append(s[0])
	while not queue.is_empty():
		var i: int = queue.pop_back()
		if i < W * 2 and not ground:
			ground = true
			_from_ground(seen, queue, s)
		for d: Vector2i in REACH + HOP:
			var n := cell(at(i) + d)
			if n >= 0 and not seen.has(n) and holds(n, s):
				if d in HOP and holds(cell(at(i) + d / 2), s):
					continue # no need to jump
				seen[n] = true
				queue.append(n)
	return seen


## Standing on the ground, the two lowest rows are in reach.
func _from_ground(seen: Dictionary, queue: Array[int], s: Array) -> void:
	for c in W * 2:
		if not seen.has(c) and holds(c, s):
			seen[c] = true
			queue.append(c)


## Can the climber pull itself onto the ledge from here?
func tops(a: Dictionary) -> bool:
	return a.keys().any(func(i): return i >= (h - 1) * W)


## Cells to climb over from one to another, both included; [] if there is no way.
func path(s: Array, from_cell: int, goal: int) -> Array:
	var back := {from_cell: -9}
	var queue := [from_cell]
	while not queue.is_empty():
		var i: int = queue.pop_front()
		if i == goal:
			var out_ := []
			while i != -9:
				out_.push_front(i)
				i = back[i]
			return out_
		for d: Vector2i in REACH + HOP:
			var n := cell(at(i) + d)
			if n >= 0 and not back.has(n) and holds(n, s) and not (d in HOP and holds(cell(at(i) + d / 2), s)):
				back[n] = i
				queue.append(n)
	return []


func step(s: Array, m: int) -> Array:
	if won(s):
		return []
	var n := marks.length()
	var a := area(s)
	if m == moves() - 1:
		return [-2, s[1], s[2], s[3], s[4]] if tops(a) else []
	var r := s.duplicate()
	if m >= n + levers.length():
		var to := stands[m - n - levers.length()]
		if to == s[0] or patch.get(s[0], -5) == to or not a.has(to):
			return []
		r[0] = to
		return r
	if m >= n:
		var k := m - n
		if s[4] >> k & 1 or not a.has(spot_of(levers[k])):
			return []
		r[4] |= 1 << k
		r[0] = patch[spot_of(levers[k])]
		return r
	var ch := marks[m]
	if shut.has(ch) and not s[4] >> levers.find(shut[ch]) & 1:
		return []
	if kind == "bow":
		if s[1] == m or s[2] == m:
			return []
		r[1] = m
		r[2] = s[1] if ropes > 1 else -1
	else:
		r[3] ^= 1 << "abcd".find(ch)
	return r if s[0] < 0 or holds(s[0], r) else []


## Why a mark can't be hit now, for the helper.
func why(s: Array, m: int) -> String:
	var ch := marks[m]
	if shut.has(ch) and not s[4] >> levers.find(shut[ch]) & 1:
		return "The shutter is closed. Your friend can open it"
	if s[1] == m or s[2] == m:
		return "A rope hangs there already"
	return "Your friend hangs on it"


## 0 rejects. Both must be needed, more than once in the harder ones.
func grade() -> int:
	var p := solve(start(), 4000)
	if p == [-1]:
		return 0
	var mine := range(moves()).filter(func(m): return who(m) == climber)
	var theirs := range(moves()).filter(func(m): return who(m) != climber)
	return p.size() if solve(start(), 4000, theirs) == [-1] and solve(start(), 4000, mine) == [-1] else 0
