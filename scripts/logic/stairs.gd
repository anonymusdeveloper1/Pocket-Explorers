class_name Stairs
extends Logic
## The stones in front of Grum. Light on a crystal lifts all stones with its sign, each to a height
## of its own. Coral can jump up by one height, to a stone next to hers. A way leads from the floor
## to the highest stone, the one beside his chest. Orange decides which crystal is lit.
## A state is [stone on which Coral stands or -1, sign that is lit or -1].
## Moves 0 and 1: light this sign. Moves from 2 on: hop to stone m - 2.

## Where the stones of a way may lie, the lowest first: column (0 beside him, 2 outside) and row
## (0 behind, 1 in front). Low ones lie in front, so nothing hides behind a high one.
const WAYS := [
	[["11", "00"], ["01", "00"]],
	[["21", "10", "00"], ["11", "10", "00"], ["01", "10", "00"], ["21", "11", "00"], ["01", "11", "00"], ["11", "01", "00"]],
	[["11", "20", "10", "00"], ["21", "20", "10", "00"], ["01", "11", "10", "00"], ["21", "11", "10", "00"], ["11", "21", "10", "00"], ["11", "01", "10", "00"]]]
const COL := [2.5, 4.9, 7.3] ## metres to his left and right
const ROW := [0.0, 2.4] ## and toward you
const SIDE := 1.9 ## how wide a stone is
const REACH := [5.0, 4.4, 3.7] ## the widest gap that somebody very good could jump: down, level, one step up
## Which signs follow each other: change it; one change and once not; two changes and once not.
const SIGNS := [["01"], ["001", "011"], ["0010", "0110", "0100"]]


## The stones of a round, 0 to 2. Each one is [side -1 left or 1 right, column, row, height, sign].
static func draw(round_: int, r: RandomNumberGenerator) -> Array:
	for t in 60:
		var l := Stairs.new()
		l.cfg = {"stones": _try(round_, r), "top": round_ + 2}
		if l.fine(round_):
			return l.cfg.stones
	return [] # tools/boss_rules/giant.gd checks that this never happens


static func _try(round_: int, r: RandomNumberGenerator) -> Array:
	var side := -1 if r.randf() < 0.5 else 1
	var out := _way(round_, side, r)
	if round_ == 0: # both sides lead up to him
		return out + _way(round_, -side, r)
	var other := _way(round_, -side, r)
	if round_ == 1: # the other side is a good step shorter
		return out + other.slice(0, 2)
	var gone := r.randi_range(1, 2) # there a height is missing in the middle
	other.remove_at(gone)
	for t in 20: # and a second low one lies beside it
		var q := [-side, r.randi_range(1, 2), 1, 1, r.randi_range(0, 1)]
		if not other.any(func(o): return o[1] == q[1] and o[2] == q[2]):
			other.append(q)
			break
	return out + other


static func _way(round_: int, side: int, r: RandomNumberGenerator) -> Array:
	var way: Array = WAYS[round_][r.randi_range(0, WAYS[round_].size() - 1)]
	var signs: String = SIGNS[round_][r.randi_range(0, SIGNS[round_].size() - 1)]
	var flip := r.randi_range(0, 1)
	var out := []
	for i in way.size():
		out.append([side, int(way[i][0]), int(way[i][1]), i + 1, int(signs[i]) ^ flip])
	return out


## One way of the right length and never one with a single sign, also when somebody jumps over a wide
## gap or across in front of him.
func fine(round_: int) -> bool:
	cfg["far"] = true
	var ok := _fine(round_)
	cfg.erase("far")
	return ok and _fine(round_) and (round_ == 0 or solve(start(), 60000, _of_side(stones()[solve(start())[-1] - 2][0])) == [-1])


func _fine(round_: int) -> bool:
	var w := solve(start())
	if w.size() != [4, 5, 7][round_]: # hops, and how often the light has to change
		return false
	for only in 2:
		if solve(start(), 60000, [only]) != [-1]:
			return false
	return true


func _of_side(side: int) -> Array: return range(stones().size()).filter(func(i): return stones()[i][0] == side).map(func(i): return i + 2)
func stones() -> Array: return cfg.stones
func start() -> Array: return [-1, -1]
func moves() -> int: return 2 + stones().size()
func who(m: int) -> String: return "orange" if m < 2 else "coral"


## Can Coral hop from stone a (-1: from the floor) to stone b when both are up?
func near(a: int, b: int) -> bool:
	var t: Array = stones()[b]
	if a < 0:
		return t[3] == 1
	var f: Array = stones()[a]
	if cfg.get("far", false) and a != b and t[3] - f[3] <= 1:
		var gap := Vector2(maxf(absf(f[0] * COL[f[1]] - t[0] * COL[t[1]]) - SIDE, 0.0), maxf(absf(ROW[f[2]] - ROW[t[2]]) - SIDE, 0.0))
		return gap.length() < REACH[clampi(t[3] - f[3] + 1, 0, 2)]
	return a != b and f[0] == t[0] and absi(f[1] - t[1]) <= 1 and absi(f[2] - t[2]) <= 1 and t[3] - f[3] <= 1


## The stone beside his chest.
func chest(i: int) -> bool: return i >= 0 and stones()[i][3] == cfg.top and stones()[i][1] == 0 and stones()[i][2] == 0


func step(s: Array, m: int) -> Array:
	if m < 2:
		return [] if s[1] == m else [s[0], m]
	return [m - 2, s[1]] if stones()[m - 2][4] == s[1] and near(s[0], m - 2) else []


func won(s: Array) -> bool: return chest(s[0])


## All ways up from where she stands (-1: the floor), each a list of stones.
func ways(at: int) -> Array:
	if chest(at):
		return [[]]
	var out := []
	for b in stones().size():
		if near(at, b) and stones()[b][3] == (stones()[at][3] if at >= 0 else 0) + 1:
			for rest: Array in ways(b):
				out.append([b] + rest)
	return out
