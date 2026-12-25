class_name Puffs
extends Logic
## The flower rings while Shroomshell lies at them (Glow Grove). Two blossoms full of sleep travel
## with the two rings; one has to come to rest under her head, the other under her tail. Places and
## turns are those of Puzzles2.Rings: 0 and 1 turn the left ring (Orange), 2 and 3 the right one
## (Coral). Only the left ring reaches her head and only the right ring her tail, so nobody can do
## it alone. State: the place of the first blossom and of the second one.

const HEAD := 0 ## the place under her head
const TAIL := 6 ## the place under her tail
var alike := false ## round one: the two blossoms are the same, so each may lie at either end
var _known := {} ## every placing -> how many turns it is away from the goal
static var _next := []


## Draws a start that takes `turns` turns. All 90 placings are worked out here in a moment, so this
## needs no bank. Left out are starts that one ring could solve, starts with a blossom at her head or
## tail already, and for the last round those that don't go to and fro between the two at least twice.
func deal(r: RandomNumberGenerator, turns: int, same: bool) -> Puffs:
	alike = same
	_known = {}
	var far := known()
	var good := far.keys().filter(func(s): return far[s] == turns and not s.has(HEAD) and not s.has(TAIL) and not alone(s) and (turns < 5 or _swaps(s, far, "") > 1))
	good.sort() # the order must be the same on both phones
	cfg = {"first": good[r.randi_range(0, good.size() - 1)], "choice": good.size()}
	return self


func start() -> Array: return cfg.first.duplicate()
func moves() -> int: return 4
func who(m: int) -> String: return "orange" if m < 2 else "coral"
func won(s: Array) -> bool: return s == [HEAD, TAIL] or alike and s == [TAIL, HEAD]


func step(s: Array, m: int) -> Array:
	if _next.is_empty(): # once: where every turn takes every place
		for q in 4:
			var ring: Array = Puzzles2.Rings.LEFT if q < 2 else Puzzles2.Rings.RIGHT
			_next.append(range(10).map(func(p): return ring[(ring.find(p) + (1 if q % 2 == 0 else 5)) % 6] if ring.has(p) else p))
	return [_next[m][s[0]], _next[m][s[1]]]


## What lies under her head or her tail: 0 a grey bud, 1 the right blossom, 2 the wrong one.
func under(s: Array, place: int) -> int:
	var b := s.find(place)
	return 0 if b < 0 else (1 if alike or b == (0 if place == HEAD else 1) else 2)


## Could one explorer do it from here, without the friend's ring?
func alone(s: Array) -> bool:
	for ring in 2:
		var a := s
		for k in 6:
			if won(a):
				return true
			a = step(a, ring * 2)
	return false


## After every third failed try the blossoms begin one turn closer, as long as both are needed.
func begin_at(fails: int) -> Array:
	var s := start()
	for k in fails / 3:
		var n := step(s, solve(s)[0])
		if alone(n):
			break
		s = n
	return s


## The turns that bring it closer.
func best(s: Array) -> Array:
	return range(4).filter(func(m): return known()[step(s, m)] < known()[s])


## All distances are known, so there is nothing to search.
func solve(from: Array, cap := 60000, banned: Array = []) -> Array:
	if not banned.is_empty():
		return super(from, cap, banned)
	var way := []
	var s := from
	while known()[s] > 0:
		way.append(best(s)[0])
		s = step(s, way[-1])
	return way


## Every placing and how many turns it is away from the goal, worked out once.
func known() -> Dictionary:
	if not _known.is_empty():
		return _known
	var queue := [[HEAD, TAIL], [TAIL, HEAD]] if alike else [[HEAD, TAIL]]
	var far := _known
	for g: Array in queue:
		far[g] = 0
	var i := 0
	while i < queue.size():
		var s: Array = queue[i]
		i += 1
		for m in 4:
			var n := step(s, m)
			if not far.has(n):
				far[n] = far[s] + 1
				queue.append(n)
	return far


## How often the turn has to change between the two, on the way with the fewest changes.
func _swaps(s: Array, far: Dictionary, last: String) -> int:
	if far[s] == 0:
		return 0
	var best := 99
	for m in 4:
		var n := step(s, m)
		if far[n] == far[s] - 1:
			best = mini(best, _swaps(n, far, who(m)) + int(last != "" and last != who(m)))
	return best
